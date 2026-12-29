"""Generate compact Dart dictionary from ICU release-77-1 khmerdict.txt."""
import base64
import hashlib
import pathlib
import sys
import textwrap

source = pathlib.Path(sys.argv[1]).read_bytes()
words = sorted({
    line.strip() for line in source.decode('utf-8-sig').splitlines()
    if line.strip() and not line.strip().startswith('#')
})
buf = bytearray()
prev = ''
for word in words:
    prefix = 0
    while prefix < min(len(prev), len(word)) and prev[prefix] == word[prefix]:
        prefix += 1
    suffix = word[prefix:]
    buf.extend([prefix, len(suffix)])
    for c in suffix:
        code = ord(c)
        if not (0x1780 <= code <= 0x17FF or code in (0x200C, 0x200D)):
            raise ValueError(f'Unsupported dictionary character U+{code:04X}')
        buf.append({0x200C: 128, 0x200D: 129}.get(code, code - 0x1780))
    prev = word
encoded = base64.b64encode(buf).decode('ascii')
pathlib.Path('lib/src/layout/icu_khmer_dictionary_data.dart').write_text(
    '// Generated from ICU release-77-1 khmerdict.txt. Do not edit.\n'
    '// Unicode License V3; see THIRD_PARTY_NOTICES.md and doc/ICU-LICENSE.txt.\n'
    '// Source SHA-256: ' + hashlib.sha256(source).hexdigest() + '\n'
    'const icuKhmerWordCount = ' + str(len(words)) + ';\n'
    'const icuKhmerEncoded =\n' +
    '\n'.join("    '" + line + "'" for line in textwrap.wrap(encoded, width=100)) +
    ';\n', encoding='utf-8')
