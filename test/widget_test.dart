import 'package:flutter_test/flutter_test.dart';

import 'package:tajweed/app.dart';
import 'package:tajweed/core/db/app_database.dart';
import 'package:tajweed/core/services/preferences_service.dart';

/// Smoke test for the real app root (Phase 1).
///
/// The app class is [TajweedApp] (see lib/app.dart) — there is no
/// `MyApp`. The test pumps the app with fresh, uninitialised services:
/// the home screen degrades gracefully (no reading position yet) and
/// the reader shows its real error state, so no platform plugin is
/// needed to build the widget tree.
void main() {
  testWidgets('TajweedApp builds home with bottom navigation',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      TajweedApp(prefs: PreferencesService(), db: AppDatabase()),
    );
    await tester.pump();

    expect(find.text('تجويد'), findsWidgets);
    expect(find.text('الرئيسية'), findsOneWidget);
    expect(find.text('المصحف'), findsOneWidget);
    expect(find.text('التسميع'), findsOneWidget);
    expect(find.text('مكتبتي'), findsOneWidget);
    expect(find.text('المزيد'), findsOneWidget);
  });
}
