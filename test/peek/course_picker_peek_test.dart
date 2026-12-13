@Tags(['peek'])
library;

import 'dart:convert';

import 'package:arcadelingo/app/app.dart';
import 'package:arcadelingo/app/app_ports.dart';
import 'package:arcadelingo/app/app_views.dart';
import 'package:arcadelingo/app/courses.dart';
import 'package:arcadelingo/data/settings/settings_prefs_store.dart';
import 'package:arcadelingo/data/words/words_seed_loader.dart';
import 'package:arcadelingo/domain/core/result.dart';
import 'package:arcadelingo/domain/ports/answer_log.dart';
import 'package:arcadelingo/domain/review/review_contract.dart';
import 'package:arcadelingo/domain/review/study_course.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/course_actions.dart';
import '../support/in_memory_stores.dart';
import 'peek_harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Map<StudyCourse, List<ReviewItem>> turkishDecks;
  setUpAll(() async {
    turkishDecks = {
      for (final course in StudyCourse.turkishSourceCourses)
        course:
            (await loadTurkishSourceSeed(course) as Ok<List<ReviewItem>>).value,
    };
  });
  for (final brightness in Brightness.values) {
    testWidgets('course sheet and catalogue with flags in ${brightness.name}', (
      tester,
    ) async {
      tester.view.physicalSize = peekPhysicalSize;
      tester.view.devicePixelRatio = peekDevicePixelRatio;
      addTearDown(tester.view.reset);
      SharedPreferences.setMockInitialValues({
        'reminder_settings': jsonEncode({
          'version': 2,
          'enabled': false,
          'hour': 20,
          'minute': 0,
          'interfaceLanguage': 'ru',
          'theme': brightness.name,
          'courseId': 'ru-es',
          'recentCourseIds': ['ru-es', 'ru-ja', 'en-de'],
          'courseLevels': {'ru-es': 'b1', 'ru-ja': 'a1', 'en-de': 'a2'},
        }),
      });
      final prefs = await SharedPreferences.getInstance();
      final items = [
        for (final level in CefrLevel.values.where((l) => l != CefrLevel.c2))
          ReviewItem(
            word: Word(
              id: level.name,
              text: 'día',
              translation: 'день',
              level: level,
            ),
          ),
      ];
      await tester.pumpWidget(
        WordarcadeApp(
          ports: AppPorts(
            cards: InMemoryCardStore(),
            streaks: InMemoryStreakStore(),
            settings: SettingsPrefsStore(prefs),
          ),
          seed: Ok(items),
          catalogue: CourseCatalogue(
            courses: StudyCourse.allCourses,
            levelsFor: StudyCourse.levelsFor,
            open: (_) async => const Err(Failure('Preview only')),
          ),
          additionalDecks: [
            for (final course in [
              StudyCourse.spanishFromRussian,
              StudyCourse.spanishFromEnglish,
              StudyCourse.englishFromSpanish,
              ...StudyCourse.kazakhCourses,
              ...StudyCourse.germanCourses,
              ...StudyCourse.multilingualCourses,
            ])
              CourseDeck(
                course: course,
                items: items,
                cards: InMemoryCardStore(),
                streaks: InMemoryStreakStore(),
                answers: const NoopAnswerLog(),
              ),
            for (final entry in turkishDecks.entries)
              CourseDeck(
                course: entry.key,
                items: entry.value,
                cards: InMemoryCardStore(),
                streaks: InMemoryStreakStore(),
                answers: const NoopAnswerLog(),
              ),
          ],
        ),
      );
      await tester.pumpAndSettle();
      await tester.runAsync(() async {
        final context = tester.element(find.byType(PlayView));
        await Future.wait([
          for (final id in [
            'ru',
            'es',
            'gb',
            'de',
            'fr',
            'cn',
            'sa',
            'kr',
            'jp',
            'tr',
            'kz',
          ])
            precacheImage(AssetImage('assets/images/flags/$id.png'), context),
        ]);
      });
      Future<void> tap(Key key) async {
        final found = find.byKey(key);
        await tester.ensureVisible(found);
        await tester.tap(found);
        await tester.pumpAndSettle();
      }

      await tap(AppKeys.course);
      await peek(tester, 'course_picker_home_${brightness.name}');
      await tap(const ValueKey('course.add'));
      await tap(const ValueKey('course.ru-ja'));
      await tap(const ValueKey('course.level.b2'));
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      await peek(tester, 'course_picker_add_${brightness.name}');
      tester.view.physicalSize = Size(
        peekPhysicalSize.width,
        peekPhysicalSize.height + 240,
      );
      await tester.pumpAndSettle();
      await chooseCatalogueSource(tester, 'tr');
      await tap(const ValueKey('course.tr-en'));
      await tap(const ValueKey('course.level.c2'));
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      await peek(tester, 'course_picker_from_turkish_${brightness.name}');
      await chooseCatalogueSource(tester, 'ja');
      await tap(const ValueKey('course.ja-de'));
      await tap(const ValueKey('course.level.c1'));
      await tester.pumpAndSettle();
      await peek(tester, 'course_picker_all_languages_${brightness.name}');
    });
  }
}
