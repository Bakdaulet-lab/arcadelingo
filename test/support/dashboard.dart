import 'package:arcadelingo/app/app.dart';
import 'package:arcadelingo/app/app_ports.dart';
import 'package:arcadelingo/app/courses.dart';
import 'package:arcadelingo/data/challenges/challenge_prefs_store.dart';
import 'package:arcadelingo/data/dictionary/custom_words_prefs_store.dart';
import 'package:arcadelingo/data/dictionary/familiar_material_prefs_store.dart';
import 'package:arcadelingo/data/dictionary/favorites_prefs_store.dart';
import 'package:arcadelingo/data/dictionary/word_sets_prefs_store.dart';
import 'package:arcadelingo/data/settings/settings_prefs_store.dart';
import 'package:arcadelingo/domain/core/result.dart';
import 'package:arcadelingo/domain/review/review_contract.dart';
import 'package:arcadelingo/domain/review/study_course.dart';
import 'package:arcadelingo/domain/srs/leitner.dart';
import 'package:arcadelingo/domain/streak/streak.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'in_memory_answer_log.dart';
import 'in_memory_stores.dart';

Future<SettingsPrefsStore> openDashboard(
  WidgetTester tester, {
  InMemoryAnswerLog? log,
  Map<String, LeitnerCard>? cards,
}) async {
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
        cards: InMemoryCardStore(cards),
        answers: log ?? InMemoryAnswerLog(),
        streaks: InMemoryStreakStore(
          StreakState(current: 24, best: 24, lastDay: StreakDay.of(now)),
        ),
        settings: settings,
        favorites: FavoritesPrefsStore(prefs),
        challengeRecords: ChallengePrefsStore(prefs),
        customWords: CustomWordsPrefsStore(prefs, courseId: 'ru-en'),
        wordSets: WordSetsPrefsStore(prefs, courseId: 'ru-en'),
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
