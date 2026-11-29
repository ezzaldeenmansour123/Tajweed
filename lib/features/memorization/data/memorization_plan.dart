/// Memorization plan + spaced review scheduling (Leitner-style).
/// Intervals in days after each successful review: 1, 3, 7, 14, 30.
/// A failed review resets the interval to 1 day.
class MemorizationPlan {
  MemorizationPlan({required this.dailyAyahs, required this.reviewTimeMinutes});
  int dailyAyahs;
  int reviewTimeMinutes;

  static const List<int> intervalsDays = [1, 3, 7, 14, 30];

  static DateTime nextReview(DateTime from, int box, bool success) {
    if (!success) return from.add(const Duration(days: 1));
    final idx = (box).clamp(0, intervalsDays.length - 1);
    return from.add(Duration(days: intervalsDays[idx]));
  }

  static double progress(int memorizedAyahs, int totalAyahs) =>
      totalAyahs == 0 ? 0 : (memorizedAyahs / totalAyahs * 100).clamp(0, 100);
}
