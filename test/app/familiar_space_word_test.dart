import 'package:arcadelingo/app/app.dart';
import 'package:arcadelingo/app/app_ports.dart';
import 'package:arcadelingo/app/app_views.dart';
import 'package:arcadelingo/app/courses.dart';
import 'package:arcadelingo/app/games.dart';
import 'package:arcadelingo/domain/core/result.dart';
import 'package:arcadelingo/domain/ports/familiar_material_store.dart';
import 'package:arcadelingo/domain/review/review_contract.dart';
import 'package:arcadelingo/domain/review/study_course.dart';
import 'package:arcadelingo/features/games/space_word/space_field.dart';
import 'package:arcadelingo/features/games/space_word/space_flight.dart';
import 'package:arcadelingo/features/games/space_word/space_word_game.dart';
import 'package:arcadelingo/features/learning/arcade_lesson_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/course_actions.dart';
import '../support/in_memory_answer_log.dart';
import '../support/in_memory_stores.dart';
import '../support/space_actions.dart';

Future<void> _tap(WidgetTester tester, Key key) async {
  final finder = find.byKey(key);
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
  await tester.pump();
}

void main() {
  for (final endless in [false, true]) {
    testWidgets(
      'Space Word ${endless ? 'continuous' : 'classic'} flies with the lesson vocabulary',
      (tester) async {
        tester.view.physicalSize = const Size(360, 780);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        const course = StudyCourse.spanishFromRussian;
        const level = CefrLevel.a1;
        const pairs = {'llave': 'ключ', 'nube': 'облако', 'mesa': 'стол'};
        final material = MemoryFamiliarMaterialStore();
        final otherCourse = MemoryFamiliarMaterialStore();
        await otherCourse.introduce(level, ['libro']);
        await material.introduce(CefrLevel.b1, ['libro']);
        final answers = InMemoryAnswerLog();
        final otherAnswers = InMemoryAnswerLog();
        await tester.pumpWidget(
          WordarcadeApp(
            games: [spaceWordEntry],
            now: () => DateTime(2026, 11, 29),
            ports: AppPorts(
              cards: InMemoryCardStore(),
              streaks: InMemoryStreakStore(),
              familiarMaterial: otherCourse,
              answers: otherAnswers,
            ),
            seed: const Ok([
              ReviewItem(
                word: Word(id: 'libro', text: 'book', translation: 'книга'),
              ),
            ]),
            additionalDecks: [
              CourseDeck(
                course: course,
                cards: InMemoryCardStore(),
                streaks: InMemoryStreakStore(),
                answers: answers,
                familiarMaterial: material,
                items: [
                  for (final entry in {...pairs, 'libro': 'книга'}.entries)
                    ReviewItem(
                      word: Word(
                        id: entry.key,
                        text: entry.key,
                        translation: entry.value,
                      ),
                      distractors: const ['постороннее слово'],
                    ),
                  const ReviewItem(
                    word: Word(
                      id: 'tormenta',
                      text: 'tormenta',
                      translation: 'буря',
                      level: CefrLevel.b1,
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
        await tester.pumpAndSettle();
        await chooseCourse(tester, course.id);
        if (endless) {
          await _tap(tester, AppKeys.challenge);
          await _tap(tester, const Key('challenge.start'));
        } else {
          await _tap(tester, AppKeys.play);
        }
        final lesson = tester.widget<ArcadeLessonScreen>(
          find.byType(ArcadeLessonScreen),
        );
        expect(lesson.course, course);
        expect(lesson.level, level);
        expect(lesson.words.map((word) => word.text), pairs.keys.toList());
        await _tap(tester, ArcadeLessonKeys.next);
        await _tap(tester, ArcadeLessonKeys.next);
        await _tap(tester, ArcadeLessonKeys.check);
        await tester.tap(find.text('llave'));
        await tester.pump();
        await _tap(tester, ArcadeLessonKeys.finish);
        expect(material.load(level), pairs.keys.toSet());
        await _tap(tester, SpaceWordKeys.start);
        final game = tester.widget<SpaceWordGame>(find.byType(SpaceWordGame));
        expect(game.continuous, endless);
        expect(game.course, course);
        expect(game.level, level);
        expect(
          game.vocabulary.map((word) => word.text),
          unorderedEquals(pairs.keys),
        );
        final waves = endless ? 7 : 3;
        for (var wave = 0; wave < waves; wave++) {
          expect(find.byType(ArcadeLessonScreen), findsNothing);
          final prompt =
              tester.widget<Text>(find.byKey(SpaceWordKeys.prompt)).data!;
          final target =
              pairs.entries.singleWhere((pair) => pair.value == prompt).key;
          final field = tester.widget<SpaceField>(find.byType(SpaceField));
          expect(field.labels, unorderedEquals(pairs.keys));
          if (wave == 0) {
            // Exercise steering, firing and the projectile collision in the real field.
            await shootSpaceWord(tester, target);
          } else {
            // Advance subsequent waves deterministically, including a mistaken shot.
            final picked =
                endless && wave == 3
                    ? field.labels.indexWhere((word) => word != target)
                    : field.labels.indexOf(target);
            field.onEvent(FlightEvent(picked));
            await tester.pump(const Duration(seconds: 1));
            await tester.pump();
          }
          expect(answers.records, hasLength(wave + 1));
          expect(answers.records.last.wordId, target);
        }
        expect(otherAnswers.records, isEmpty);
        expect(otherCourse.load(level), {'libro'});
        expect(material.load(CefrLevel.b1), {'libro'});
        expect(material.load(level), pairs.keys.toSet());
        if (endless) {
          expect(find.byKey(SpaceWordKeys.summary), findsNothing);
          expect(find.text('08 / ∞'), findsOneWidget);
          expect(
            answers.records.where((record) => !record.correct),
            hasLength(1),
          );
          await tester.binding.handlePopRoute();
          await tester.pump();
        }
        expect(find.byKey(SpaceWordKeys.summary), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
