#!/usr/bin/env python3
"""Generate the compact Bold oracle using a system HarfBuzz library.
Run from the repository root. No runtime native dependency is introduced.
"""
import ctypes as c
from ctypes.util import find_library
import hashlib
import json
from pathlib import Path

FONT = Path("assets/fonts/Battambang-Bold.ttf")
OUTPUT = Path("test/fixtures/khmer_bold_oracle.json")
FIELDS = ["glyph_id", "cluster", "x_advance", "y_advance", "x_offset", "y_offset"]
CORPORA = ["khmer_golden_fixtures.json", "khmer_stress_corpus.json"]
library = find_library("harfbuzz")
if not library:
    raise SystemExit("Install HarfBuzz to regenerate the bold fixtures.")
hb = c.CDLL(library)


def bind(name, result, *args):
    function = getattr(hb, "hb_" + name)
    function.restype = result
    function.argtypes = args
    return function


P, U, I = c.c_void_p, c.c_uint, c.c_int


class GlyphInfo(c.Structure):
    _fields_ = [(name, U) for name in ["codepoint", "mask", "cluster", "var1", "var2"]]


class GlyphPosition(c.Structure):
    _fields_ = [(name, I) for name in FIELDS[2:] + ["var"]]


blob = bind("blob_create_from_file", P, c.c_char_p)(str(FONT).encode())
face = bind("face_create", P, P, U)(blob, 0)
font = bind("font_create", P, P)(face)
bind("ot_font_set_funcs", None, P)(font)
new_buffer = bind("buffer_create", P)
destroy_buffer = bind("buffer_destroy", None, P)
add = bind("buffer_add_utf16", None, P, c.POINTER(c.c_uint16), I, U, I)
direction = bind("buffer_set_direction", None, P, I)
script = bind("buffer_set_script", None, P, U)
tag = bind("tag_from_string", U, c.c_char_p, I)(b"Khmr", -1)
language = bind("buffer_set_language", None, P, P)
km = bind("language_from_string", P, c.c_char_p, I)(b"km", -1)
shape = bind("shape", None, P, P, P, U)
infos = bind("buffer_get_glyph_infos", c.POINTER(GlyphInfo), P, c.POINTER(U))
positions = bind("buffer_get_glyph_positions", c.POINTER(GlyphPosition), P, c.POINTER(U))

header = {
    "harfbuzz_version": bind("version_string", c.c_char_p)().decode(),
    "font_sha256": hashlib.sha256(FONT.read_bytes()).hexdigest(),
    "font_file": FONT.name,
    "script": "Khmr",
    "direction": "ltr",
    "language": "km",
    "cluster_encoding": "UTF-16",
    "glyph_fields": FIELDS,
    "source": "google/fonts@4f5dbdb58/ofl/battambang/Battambang-Bold.ttf",
}
rows = []
for corpus in CORPORA:
    for fixture in json.loads((OUTPUT.parent / corpus).read_text())["fixtures"]:
        text = fixture["text"]
        raw = text.encode("utf-16-le")
        units = (c.c_uint16 * (len(raw) // 2)).from_buffer_copy(raw)
        buffer = new_buffer()
        try:
            add(buffer, units, len(units), 0, len(units))
            direction(buffer, 4)  # HB_DIRECTION_LTR
            script(buffer, tag)
            language(buffer, km)
            shape(font, buffer, None, 0)
            count = U()
            gi, gp = infos(buffer, c.byref(count)), positions(buffer, c.byref(count))
            glyphs = [
                [gi[i].codepoint, gi[i].cluster]
                + [getattr(gp[i], key) for key in FIELDS[2:]]
                for i in range(count.value)
            ]
            rows.append([fixture["id"], text, glyphs])
        finally:
            destroy_buffer(buffer)

for kind, pointer in [("font", font), ("face", face), ("blob", blob)]:
    bind(kind + "_destroy", None, P)(pointer)

with OUTPUT.open("w", encoding="utf-8") as out:
    out.write('{"oracle": ' + json.dumps(header) + ',\n"fixtures": [\n')
    for i, row in enumerate(rows):
        out.write(json.dumps(row, ensure_ascii=False, separators=(",", ":")))
        out.write(",\n" if i + 1 < len(rows) else "\n")
    out.write("]}\n")
print(f"Generated {len(rows)} fixtures with HarfBuzz {header['harfbuzz_version']}.")
