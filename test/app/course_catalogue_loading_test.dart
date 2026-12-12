import 'dart:async';

import 'package:arcadelingo/app/app.dart';
import 'package:arcadelingo/app/app_ports.dart';
import 'package:arcadelingo/app/app_views.dart';
import 'package:arcadelingo/app/courses.dart';
import 'package:arcadelingo/data/settings/settings_prefs_store.dart';
import 'package:arcadelingo/domain/core/result.dart';
import 'package:arcadelingo/domain/review/review_contract.dart';
import 'package:arcadelingo/domain/review/study_course.dart';
import 'package:arcadelingo/domain/settings/app_settings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/course_actions.dart';
import '../support/in_memory_answer_log.dart';
import '../support/in_memory_stores.dart';

void main() {
  testWidgets(
    'opens only the chosen dictionary and persists it after loading',
    (tester) async {
      tester.view.physicalSize = const Size(430, 860);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      SharedPreferences.setMockInitialValues({});
      final settings = SettingsPrefsStore(
        await SharedPreferences.getInstance(),
      );
      final target = StudyCourse.allCourses.singleWhere((c) => c.id == 'de-ja');
      final requests = <String>[];
      final outcomes = <Completer<Result<CourseDeck>>>[];
      const word = Word(
        id: 'b2_item',
        text: '進歩',
        translation: 'Fortschritt',
        level: CefrLevel.b2,
      );
      await tester.pumpWidget(
        WordarcadeApp(
          ports: AppPorts(
            cards: InMemoryCardStore(),
            streaks: InMemoryStreakStore(),
            settings: settings,
          ),
          seed: const Ok([
            ReviewItem(
              word: Word(id: 'seed', text: 'tree', translation: 'дерево'),
            ),
          ]),
          catalogue: CourseCatalogue(
            courses: StudyCourse.allCourses,
            levelsFor: StudyCourse.levelsFor,
            open: (course) {
              requests.add(course.id);
              final result = Completer<Result<CourseDeck>>();
              outcomes.add(result);
              return result.future;
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(requests, isEmpty);
      await openCourseCatalogue(tester, 'de');
      expect(requests, isEmpty);
      await applyCourse(tester, target.id, level: CefrLevel.b2);
      expect(requests, [target.id]);
      expect((settings.load() as Ok<AppSettings>).value.courseId, 'ru-en');

      outcomes.first.complete(const Err(Failure('dictionary unavailable')));
      await tester.pumpAndSettle();
      expect((settings.load() as Ok<AppSettings>).value.courseId, 'ru-en');
      await openCourseCatalogue(tester, 'de');
      await applyCourse(tester, target.id, level: CefrLevel.b2);
      outcomes.last.complete(
        Ok(
          CourseDeck(
            course: target,
            items: const [ReviewItem(word: word)],
            cards: InMemoryCardStore(),
            streaks: InMemoryStreakStore(),
            answers: InMemoryAnswerLog(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final saved = (settings.load() as Ok<AppSettings>).value;
      expect(saved.courseId, target.id);
      expect(saved.courseLevels[target.id], CefrLevel.b2);
      final home = tester.widget<HomeScreen>(find.byType(HomeScreen));
      expect(home.course.id, target.id);
      expect(home.items.single.word, word);
      expect(find.byKey(AppKeys.course), findsOneWidget);
      expect(requests, [target.id, target.id]);
    },
  );
}
