import 'dart:convert';
import 'dart:io';

void main(List<String> args) {
  if (args.contains('--moul')) {
    final bytes = File('assets/fonts/Moul-Regular.ttf').readAsBytesSync();
    final encoded = base64Encode(bytes);
    final buffer = StringBuffer()
      ..writeln('// GENERATED CODE - DO NOT MODIFY BY HAND')
      ..writeln('// Audited Moul-Regular.ttf from danhhong/Moul 9bd37b4c.')
      ..writeln()
      ..writeln("import 'dart:convert';")
      ..writeln("import 'dart:typed_data';")
      ..writeln("import 'font_binary_validator.dart';")
      ..writeln()
      ..writeln('Uint8List? _cachedMoulBytes;')
      ..writeln()
      ..writeln('Uint8List getBundledMoulBytes() {')
      ..writeln('  if (_cachedMoulBytes != null) return _cachedMoulBytes!;')
      ..writeln('  final decoded = base64Decode(_kMoulBase64);')
      ..writeln('  FontBinaryValidator.verifyMoul(decoded);')
      ..writeln('  _cachedMoulBytes = decoded;')
      ..writeln('  return decoded;')
      ..writeln('}')
      ..writeln()
      ..writeln('const String _kMoulBase64 =');
    for (var i = 0; i < encoded.length; i += 80) {
      final end = i + 80 < encoded.length ? i + 80 : encoded.length;
      buffer.writeln(
        "    '${encoded.substring(i, end)}'${end == encoded.length ? ';' : ''}",
      );
    }
    File('lib/src/font/moul_font_data.dart')
        .writeAsStringSync(buffer.toString());
    return;
  }
  final bold = args.contains('--bold');
  final face = bold ? 'Bold' : 'Regular';
  final suffix = bold ? 'Bold' : '';
  final output = bold ? 'battambang_bold_font_data' : 'battambang_font_data';
  final fontFile = File('assets/fonts/Battambang-$face.ttf');
  final bytes = fontFile.readAsBytesSync();
  final b64 = base64Encode(bytes);

  final buffer = StringBuffer();
  buffer.writeln('// GENERATED CODE - DO NOT MODIFY BY HAND');
  buffer.writeln(
    '// Bundled Battambang-$face.ttf font binary encoded in pure Dart.',
  );
  buffer.writeln();
  buffer.writeln("import 'dart:convert';");
  buffer.writeln("import 'dart:typed_data';");
  buffer.writeln("import 'font_binary_validator.dart';");
  buffer.writeln();
  buffer.writeln('Uint8List? _cachedBattambang${suffix}Bytes;');
  buffer.writeln();
  buffer.writeln(
    '/// Returns the bundled Battambang-$face font bytes as a [Uint8List].',
  );
  buffer.writeln(
    '/// Decoded on-demand once and cached in memory with SHA-256 validation.',
  );
  buffer.writeln('Uint8List getBundledBattambang${suffix}Bytes() {');
  buffer.writeln(
    '  if (_cachedBattambang${suffix}Bytes != null) return _cachedBattambang${suffix}Bytes!;',
  );
  buffer.writeln(
    '  final decoded = base64Decode(_kBattambang${suffix}Base64);',
  );
  buffer.writeln('  FontBinaryValidator.verifySupportedFont(');
  buffer.writeln('    decoded,');
  buffer.writeln('    expectedFace: BattambangFace.${face.toLowerCase()},');
  buffer.writeln('  );');
  buffer.writeln('  _cachedBattambang${suffix}Bytes = decoded;');
  buffer.writeln('  return decoded;');
  buffer.writeln('}');
  buffer.writeln();
  buffer.writeln('const String _kBattambang${suffix}Base64 =');
  // Write in 80-char chunks for clean source formatting
  const chunkSize = 80;
  for (int i = 0; i < b64.length; i += chunkSize) {
    final end = (i + chunkSize < b64.length) ? i + chunkSize : b64.length;
    final chunk = b64.substring(i, end);
    if (end < b64.length) {
      buffer.writeln("    '$chunk'");
    } else {
      buffer.writeln("    '$chunk';");
    }
  }

  File('lib/src/font/$output.dart').writeAsStringSync(buffer.toString());
  print(
    'Generated lib/src/font/$output.dart successfully (${bytes.length} bytes -> ${b64.length} chars).',
  );
}
