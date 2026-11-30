import '../../../core/utils/arabic_text.dart';
import 'models.dart';

/// Word-level diff between the expected Quran text and the heard
/// transcript (already normalized). Pure text comparison — it says
/// NOTHING about audio quality; a diff entry is only as reliable as
/// the transcript that produced it (see [RecitationAnalyzer]).
///
/// Detects: deletion, addition, substitution, reorder (a word heard in
/// the wrong place), repetition (a word heard twice without intent).
/// Repetition is context-sensitive: in [SessionMode.repeated] the caller
/// should treat repetitions as teaching repeats, not errors.
class WordDiffEngine {
  List<WordDiff> diff(List<String> expected, List<String> heard) {
    final e = expected.map(ArabicText.normalize).toList();
    final h = heard.map(ArabicText.normalize).toList();
    final n = e.length, m = h.length;
    // LCS table.
    final dp = List.generate(n + 1, (_) => List.filled(m + 1, 0));
    for (var i = n - 1; i >= 0; i--) {
      for (var j = m - 1; j >= 0; j--) {
        dp[i][j] = e[i] == h[j]
            ? dp[i + 1][j + 1] + 1
            : (dp[i + 1][j] > dp[i][j + 1] ? dp[i + 1][j] : dp[i][j + 1]);
      }
    }
    final out = <WordDiff>[];
    var i = 0, j = 0;
    final matchedExpected = <int>{};
    final matchedHeard = <int>{};
    while (i < n && j < m) {
      if (e[i] == h[j]) {
        matchedExpected.add(i);
        matchedHeard.add(j);
        i++;
        j++;
      } else if (dp[i + 1][j] >= dp[i][j + 1]) {
        out.add(
          WordDiff(
            kind: DiffKind.deletion,
            expected: expected[i],
            expectedIndex: i,
          ),
        );
        i++;
      } else {
        out.add(
          WordDiff(kind: DiffKind.addition, heard: heard[j], heardIndex: j),
        );
        j++;
      }
    }
    while (i < n) {
      out.add(
        WordDiff(
          kind: DiffKind.deletion,
          expected: expected[i],
          expectedIndex: i,
        ),
      );
      i++;
    }
    while (j < m) {
      out.add(
        WordDiff(kind: DiffKind.addition, heard: heard[j], heardIndex: j),
      );
      j++;
    }
    return _refine(out, e, h, matchedExpected, matchedHeard);
  }

  List<WordDiff> _refine(
    List<WordDiff> raw,
    List<String> e,
    List<String> h,
    Set<int> matchedE,
    Set<int> matchedH,
  ) {
    // Pair a deletion immediately followed by an addition as a
    // substitution when the words are adjacent in both sequences.
    final refined = <WordDiff>[];
    for (var k = 0; k < raw.length; k++) {
      final d = raw[k];
      if (d.kind == DiffKind.deletion &&
          k + 1 < raw.length &&
          raw[k + 1].kind == DiffKind.addition) {
        // Same word deleted then added = moved (reorder), not substituted.
        if (d.expected != null &&
            raw[k + 1].heard != null &&
            ArabicText.normalize(d.expected!) ==
                ArabicText.normalize(raw[k + 1].heard!)) {
          refined.add(
            WordDiff(
              kind: DiffKind.reorder,
              expected: d.expected,
              heard: raw[k + 1].heard,
              expectedIndex: d.expectedIndex,
              heardIndex: raw[k + 1].heardIndex,
            ),
          );
          k++;
          continue;
        }
        refined.add(
          WordDiff(
            kind: DiffKind.substitution,
            expected: d.expected,
            heard: raw[k + 1].heard,
            expectedIndex: d.expectedIndex,
            heardIndex: raw[k + 1].heardIndex,
          ),
        );
        k++;
        continue;
      }
      // An "added" word that exists elsewhere in the expected text is
      // more likely a reorder (or a repeat) than a foreign addition.
      if (d.kind == DiffKind.addition && d.heard != null) {
        // An immediately repeated heard word is a repetition, not an
        // addition: compare with the previous heard word.
        final hi = d.heardIndex;
        if (hi != null && hi > 0 && hi < h.length && h[hi] == h[hi - 1]) {
          refined.add(
            WordDiff(
              kind: DiffKind.repetition,
              heard: d.heard,
              heardIndex: d.heardIndex,
            ),
          );
          continue;
        }
        final norm = ArabicText.normalize(d.heard!);
        final elsewhere = e.indexOf(norm);
        if (elsewhere >= 0 && !matchedE.contains(elsewhere)) {
          refined.add(
            WordDiff(
              kind: DiffKind.reorder,
              heard: d.heard,
              expected: e[elsewhere],
              heardIndex: d.heardIndex,
              expectedIndex: elsewhere,
            ),
          );
          continue;
        }
      }
      refined.add(d);
    }
    return refined;
  }
}
