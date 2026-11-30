import 'package:flutter_test/flutter_test.dart';
import 'package:tajweed/features/recitation/engine/models.dart';
import 'package:tajweed/features/recitation/engine/word_diff.dart';

void main() {
  final engine = WordDiffEngine();

  test('identical recitation has no diff', () {
    expect(engine.diff(['بسم', 'الله'], ['بسم', 'الله']), isEmpty);
  });

  test('deletion is detected', () {
    final diffs = engine.diff(['بسم', 'الله', 'الرحمن'], ['بسم', 'الرحمن']);
    expect(diffs.length, 1);
    expect(diffs.first.kind, DiffKind.deletion);
    expect(diffs.first.expected, 'الله');
  });

  test('addition is detected', () {
    final diffs = engine.diff(['بسم', 'الله'], ['بسم', 'الله', 'الرحمن']);
    expect(diffs.length, 1);
    expect(diffs.first.kind, DiffKind.addition);
    expect(diffs.first.heard, 'الرحمن');
  });

  test('adjacent deletion+addition becomes a substitution', () {
    final diffs = engine.diff(['قال', 'الله'], ['قال', 'رب']);
    expect(diffs.length, 1);
    expect(diffs.first.kind, DiffKind.substitution);
    expect(diffs.first.expected, 'الله');
    expect(diffs.first.heard, 'رب');
  });

  test('a word heard in the wrong place is a reorder, not an addition', () {
    final diffs = engine.diff(['أ', 'ب', 'ج'], ['ب', 'أ', 'ج']);
    expect(diffs.any((d) => d.kind == DiffKind.reorder), isTrue);
    expect(diffs.any((d) => d.kind == DiffKind.addition), isFalse);
  });

  test('an immediately repeated word is a repetition', () {
    final diffs = engine.diff(['الله', 'أكبر'], ['الله', 'الله', 'أكبر']);
    expect(diffs.any((d) => d.kind == DiffKind.repetition), isTrue);
  });

  test('normalization ignores tashkeel differences', () {
    final diffs = engine.diff(['الْحَمْدُ'], ['الحمد']);
    expect(diffs, isEmpty);
  });
}
