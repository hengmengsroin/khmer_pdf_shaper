import 'dart:convert';

import 'icu_khmer_dictionary_data.dart';
import 'khmer_layout_model.dart';
import 'khmer_layout_token.dart';

/// Optional dictionary-based wrapping. Words are matched only at boundaries
/// of already shaped clusters. Unrecognized text retains cluster-safe wrapping.
class KhmerWordDictionary {
  final Set<String> _words;
  final int _maxLength;

  factory KhmerWordDictionary(Iterable<String> words) {
    final entries = words
        .map((word) => word.trim())
        .where((word) => word.isNotEmpty)
        .toSet();
    final max = entries.fold(
      0,
      (int size, String word) => word.length > size ? word.length : size,
    );
    return KhmerWordDictionary._(Set.unmodifiable(entries), max);
  }

  KhmerWordDictionary._(this._words, this._maxLength);

  /// Full Unicode ICU Khmer word list (release 77.1), decoded lazily.
  /// The dictionary is optional so existing layouts and startup stay unchanged.
  static final icu = KhmerWordDictionary(_decodeIcuWords());

  /// Number of unique dictionary words.
  int get length => _words.length;

  static Iterable<String> _decodeIcuWords() sync* {
    final bytes = base64Decode(icuKhmerEncoded);
    var previous = '';
    var offset = 0;
    var count = 0;
    while (offset < bytes.length) {
      final prefix = bytes[offset++];
      final suffixLength = bytes[offset++];
      final suffix = bytes
          .sublist(offset, offset + suffixLength)
          .map(
            (code) => code == 128
                ? 0x200C
                : code == 129
                ? 0x200D
                : code + 0x1780,
          );
      previous = previous.substring(0, prefix) + String.fromCharCodes(suffix);
      offset += suffixLength;
      count++;
      yield previous;
    }
    if (count != icuKhmerWordCount) {
      throw StateError('ICU Khmer dictionary data count mismatch.');
    }
  }

  /// Marks only complete word endpoints. Dynamic programming maximizes
  /// dictionary coverage, then prefers fewer words for ambiguous compounds.
  List<KhmerLayoutCluster> preferWordBreaks(List<KhmerLayoutCluster> input) {
    final result = List<KhmerLayoutCluster>.of(input);
    var start = 0;
    while (start < input.length) {
      if (input[start].type != KhmerLayoutTokenType.khmer) {
        start++;
        continue;
      }
      var end = start + 1;
      while (end < input.length &&
          input[end].type == KhmerLayoutTokenType.khmer) {
        end++;
      }
      final length = end - start;
      final coverage = List<int>.filled(length + 1, 0);
      final counts = List<int>.filled(length + 1, 0);
      final next = List<int>.filled(length, 0);
      final known = List<bool>.filled(length, false);
      for (var i = length - 1; i >= 0; i--) {
        next[i] = i + 1;
        coverage[i] = coverage[i + 1];
        counts[i] = counts[i + 1];
        final word = StringBuffer();
        for (var j = i; j < length; j++) {
          word.write(input[start + j].text);
          if (word.length > _maxLength) break;
          if (!_words.contains(word.toString())) continue;
          final matched = j - i + 1 + coverage[j + 1];
          final count = 1 + counts[j + 1];
          if (matched > coverage[i] ||
              (matched == coverage[i] && count <= counts[i])) {
            coverage[i] = matched;
            counts[i] = count;
            next[i] = j + 1;
            known[i] = true;
          }
        }
      }
      for (var i = 0; i < length; i = next[i]) {
        if (known[i] && next[i] < length) {
          final index = start + next[i] - 1;
          result[index] = result[index].withBreakOpportunity();
        }
      }
      start = end;
    }
    return result;
  }
}
