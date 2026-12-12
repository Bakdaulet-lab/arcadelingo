import 'package:arcadelingo/app/app.dart';
import 'package:arcadelingo/app/app_ports.dart';
import 'package:arcadelingo/app/app_views.dart';
import 'package:arcadelingo/app/courses.dart';
import 'package:arcadelingo/data/dictionary/familiar_material_prefs_store.dart';
import 'package:arcadelingo/data/dictionary/favorites_prefs_store.dart';
import 'package:arcadelingo/data/settings/settings_prefs_store.dart';
import 'package:arcadelingo/domain/core/result.dart';
import 'package:arcadelingo/domain/review/review_contract.dart';
import 'package:arcadelingo/domain/review/study_course.dart';
import 'package:arcadelingo/domain/settings/app_settings.dart';
import 'package:arcadelingo/domain/streak/streak.dart';
import 'package:arcadelingo/features/learning/arcade_lesson_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/in_memory_stores.dart';

Future<SettingsPrefsStore> openDashboard(WidgetTester tester) async {
  tester.view.physicalSize = const Size(360, 780);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  final settings = SettingsPrefsStore(prefs);
  final now = DateTime(2026, 12, 12, 12);
  await tester.pumpWidget(
    WordarcadeApp(
      now: () => now,
      ports: AppPorts(
        cards: InMemoryCardStore(),
        streaks: InMemoryStreakStore(
          StreakState(current: 24, best: 24, lastDay: StreakDay.of(now)),
        ),
        settings: settings,
        favorites: FavoritesPrefsStore(prefs),
        familiarMaterial: FamiliarMaterialPrefsStore(prefs, courseId: 'ru-en'),
      ),
      seed: Ok([
        for (final pair in [
          ('key', 'ключ'),
          ('cloud', 'облако'),
          ('table', 'стол'),
        ])
          ReviewItem(
            word: Word(id: pair.$1, text: pair.$1, translation: pair.$2),
          ),
      ]),
      catalogue: CourseCatalogue(
        courses: StudyCourse.allCourses,
        levelsFor: StudyCourse.levelsFor,
        open: (_) async => const Err(Failure('Unavailable')),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return settings;
}

void main() {
  testWidgets(
    'catalogue navigation, direct game, lesson and saved appearance',
    (tester) async {
      final settings = await openDashboard(tester);
      Future<void> tap(Key key) async {
        await tester.tap(find.byKey(key));
        await tester.pumpAndSettle();
      }

      expect(find.text('Продолжить'), findsOneWidget);
      await tap(const Key('nav.words'));
      expect(find.text('Избранное'), findsOneWidget);
      await tap(const Key('nav.profile'));
      expect(find.byKey(AppKeys.settings), findsOneWidget);
      await tap(const Key('home.theme'));
      expect((settings.load() as Ok<AppSettings>).value.theme, AppTheme.light);
      await tap(const Key('nav.games'));
      await tap(const ValueKey('cover.ninja_slash'));
      expect(find.byType(ArcadeLessonScreen), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tap(const Key('nav.home'));
      expect(find.text('Ниндзя-слэш'), findsOneWidget);
      await tap(AppKeys.play);
      expect(find.byType(ArcadeLessonScreen), findsOneWidget);
    },
  );
}
