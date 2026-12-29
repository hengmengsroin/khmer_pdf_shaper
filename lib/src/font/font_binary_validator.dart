import 'dart:typed_data';
import 'package:crypto/crypto.dart';

/// Exception thrown when attempting to parse or shape with an unsupported font artifact.
class UnsupportedFontException implements Exception {
  final String message;
  final String? expectedHash;
  final String? actualHash;

  UnsupportedFontException(this.message, {this.expectedHash, this.actualHash});

  @override
  String toString() {
    if (expectedHash != null && actualHash != null) {
      return 'UnsupportedFontException: $message\nExpected SHA-256: $expectedHash\nActual SHA-256:   $actualHash';
    }
    return 'UnsupportedFontException: $message';
  }
}

/// The two audited bundled font faces.
enum BattambangFace { regular, bold }

/// Font binary validator enforcing the exact frozen Battambang font artifacts.
class FontBinaryValidator {
  FontBinaryValidator._();

  /// Frozen SHA-256 hash for bundled Battambang-Regular.ttf.
  static const String battambangRegularSha256 =
      'c7d867c7d4e8371f23678bd12cd1700cab1e4e37ec2860eb439766142b240bd9';

  /// Frozen SHA-256 of the official Battambang-Bold.ttf (version 8.002).
  static const String battambangBoldSha256 =
      '4cd10f7a56a7d9d1fb4184b2219821f8ad6f425be290243ef73c4ef3a80c86ff';

  /// Exact unmodified Siemreap Regular v8.00 from the designer's OFL revision.
  static const String siemreapRegularSha256 =
      'e6582234923d0274ddad612c74ffb8795f33bfe31ca58381b9713913f47a6c7b';

  static const String siemreapBoldSha256 =
      'c30449b67a5cc6fba9d8d67912c88bd3b6f464dda1c89aa745ed126f090246d4';

  /// Exact Moul Regular v8.001 artifact from the original OFL author.
  static const String moulRegularSha256 =
      '49831474ee7dd3035ef02a1933c6882d8c15e1e950e8afd7e799cc5aa61f623a';

  static void verifyMoul(Uint8List bytes) {
    final actual = sha256.convert(bytes).toString();
    if (actual != moulRegularSha256) {
      throw UnsupportedFontException(
        'Unsupported Moul Regular artifact.',
        expectedHash: moulRegularSha256,
        actualHash: actual,
      );
    }
  }

  /// Separate allowlist: legacy Battambang validation remains unchanged.
  static void verifySiemreap(Uint8List bytes, {required bool bold}) {
    final actual = sha256.convert(bytes).toString();
    final expected = bold ? siemreapBoldSha256 : siemreapRegularSha256;
    if (actual != expected) {
      throw UnsupportedFontException(
          'Unsupported Siemreap ${bold ? 'Bold' : 'Regular'} artifact.',
          expectedHash: expected,
          actualHash: actual);
    }
  }

  /// Verifies that [bytes] matches an exact supported Battambang font artifact.
  /// Throws [UnsupportedFontException] if the hash does not match or bytes are empty.
  static void verifySupportedFont(
    Uint8List bytes, {
    BattambangFace? expectedFace,
  }) {
    final face = identifySupportedFont(bytes);
    if (expectedFace != null && face != expectedFace) {
      throw UnsupportedFontException(
        'Font face mismatch: expected ${expectedFace.name}, got ${face.name}.',
        expectedHash: expectedFace == BattambangFace.bold
            ? battambangBoldSha256
            : battambangRegularSha256,
        actualHash: face == BattambangFace.bold
            ? battambangBoldSha256
            : battambangRegularSha256,
      );
    }
  }

  /// Identifies the audited face, rejecting unknown or corrupted binaries.
  static BattambangFace identifySupportedFont(Uint8List bytes) {
    if (bytes.isEmpty) {
      throw UnsupportedFontException('Font byte buffer is empty.');
    }
    final digest = sha256.convert(bytes);
    final hash = digest.toString().toLowerCase();
    if (hash == battambangRegularSha256) return BattambangFace.regular;
    if (hash == battambangBoldSha256) return BattambangFace.bold;
    throw UnsupportedFontException(
      'Font binary validation failed. Mismatching font bytes cannot be processed by this frozen shaper.',
      expectedHash: '$battambangRegularSha256 or $battambangBoldSha256',
      actualHash: hash,
    );
  }
}
