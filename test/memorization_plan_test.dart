import 'package:flutter_test/flutter_test.dart';
import 'package:tajweed/features/memorization/data/memorization_plan.dart';

void main() {
  group('MemorizationPlan', () {
    test('intervals are the Leitner ladder', () {
      expect(MemorizationPlan.intervalsDays, [1, 3, 7, 14, 30]);
    });

    test('successful review advances by the box interval', () {
      final from = DateTime(2026, 12, 7);
      expect(MemorizationPlan.nextReview(from, 0, true),
          from.add(const Duration(days: 1)));
      expect(MemorizationPlan.nextReview(from, 2, true),
          from.add(const Duration(days: 7)));
      expect(MemorizationPlan.nextReview(from, 4, true),
          from.add(const Duration(days: 30)));
    });

    test('failed review returns tomorrow regardless of box', () {
      final from = DateTime(2026, 12, 7);
      expect(MemorizationPlan.nextReview(from, 4, false),
          from.add(const Duration(days: 1)));
    });

    test('progress is clamped 0..100', () {
      expect(MemorizationPlan.progress(0, 6236), 0);
      expect(MemorizationPlan.progress(6236, 6236), 100);
      expect(MemorizationPlan.progress(7000, 6236), 100);
      expect(MemorizationPlan.progress(5, 0), 0);
    });
  });
}
