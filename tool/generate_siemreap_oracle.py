"""Test-only native HarfBuzz oracle; no runtime Python or native dependency.

Run from repo root. The bundled canonical font is exact-hash validated first.
Outputs a compact, reproducible fixture for full glyph/cluster/position parity.
"""
import ctypes as C
from ctypes.util import find_library
import hashlib
import json
import sys
from pathlib import Path

BOLD = '--bold' in sys.argv
FACE = 'Bold' if BOLD else 'Regular'
FONT = Path(f'assets/fonts/Siemreap-{FACE}.ttf')
HASH = ('c30449b67a5cc6fba9d8d67912c88bd3b6f464dda1c89aa745ed126f090246d4' if BOLD else 'e6582234923d0274ddad612c74ffb8795f33bfe31ca58381b9713913f47a6c7b')
assert hashlib.sha256(FONT.read_bytes()).hexdigest() == HASH
H = C.CDLL(find_library('harfbuzz'))
P, U, I, S = C.c_void_p, C.c_uint, C.c_int, C.c_char_p

def fn(name, args, ret):
    f = getattr(H, name)
    f.argtypes = args
    f.restype = ret
    return f

class Info(C.Structure):
    _fields_ = [('gid', U), ('mask', U), ('cluster', U), ('var1', U), ('var2', U)]

class Pos(C.Structure):
    _fields_ = [('xa', I), ('ya', I), ('xo', I), ('yo', I), ('var', U)]

blob = fn('hb_blob_create_from_file', [S], P)(str(FONT).encode())
face = fn('hb_face_create', [P, U], P)(blob, 0)
font = fn('hb_font_create', [P], P)(face)
fn('hb_ot_font_set_funcs', [P], None)(font)
script = fn('hb_script_from_string', [S, I], U)(b'Khmr', 4)
lang = fn('hb_language_from_string', [S, I], P)(b'km', 2)
version = fn('hb_version_string', [], S)().decode()

def shape(text):
    b = fn('hb_buffer_create', [], P)()
    try:
        encoded = text.encode('utf-16-le')
        units = (C.c_uint16 * (len(encoded) // 2)).from_buffer_copy(encoded)
        fn('hb_buffer_add_utf16', [P, P, I, U, I], None)(b, units, len(units), 0, len(units))
        fn('hb_buffer_set_direction', [P, I], None)(b, 4)
        fn('hb_buffer_set_script', [P, U], None)(b, script)
        fn('hb_buffer_set_language', [P, P], None)(b, lang)
        fn('hb_buffer_set_cluster_level', [P, U], None)(b, 0)
        assert fn('hb_shape_full', [P, P, P, U, P], C.c_int)(font, b, None, 0, (S*2)(b'ot', None))
        count = U()
        info = fn('hb_buffer_get_glyph_infos', [P, C.POINTER(U)], C.POINTER(Info))(b, C.byref(count))
        pos = fn('hb_buffer_get_glyph_positions', [P, C.POINTER(U)], C.POINTER(Pos))(b, C.byref(count))
        return [[info[i].gid, info[i].cluster, pos[i].xa, pos[i].ya, pos[i].xo, pos[i].yo] for i in range(count.value)]
    finally:
        fn('hb_buffer_destroy', [P], None)(b)

cases = []
# This face lacks dotted circle and selected obsolete Khmer symbols. Explicit
# rejection expected for these frozen corpus inputs, never a fake oracle pass.
reject = {'្ក','្','ា','េ','ំ','៍','េក','កាិុ','ក្្ក','ក្\u200c្ក','ក\u200cេ','៰៱៲៳៴៵៶៷៸៹'}
for name in ['khmer_golden_fixtures', 'khmer_stress_corpus']:
    source = json.loads(Path('test/fixtures', name + '.json').read_text())
    for row in source['fixtures']:
        text = row['text']
        cases.append({'text': text, 'glyphs': shape(text), 'reject': text in reject})
fn('hb_font_destroy', [P], None)(font)
fn('hb_face_destroy', [P], None)(face)
fn('hb_blob_destroy', [P], None)(blob)
Path(f'test/fixtures/siemreap_{FACE.lower()}_oracle.json').write_text(
    json.dumps({'harfbuzz': version, 'sha256': HASH, 'fixtures': cases}, ensure_ascii=False, separators=(',', ':'))+'\n')
print('oracle', version, len(cases), 'expected rejects', sum(x['reject'] for x in cases))
