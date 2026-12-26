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
