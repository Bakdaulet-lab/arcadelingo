import 'package:arcadelingo/app/app.dart';
import 'package:arcadelingo/app/app_ports.dart';
import 'package:arcadelingo/app/app_views.dart';
import 'package:arcadelingo/app/card_reports_view.dart';
import 'package:arcadelingo/app/courses.dart';
import 'package:arcadelingo/data/dictionary/card_report_prefs_store.dart';
import 'package:arcadelingo/domain/core/result.dart';
import 'package:arcadelingo/domain/review/review_contract.dart';
import 'package:arcadelingo/domain/review/study_course.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/course_actions.dart';
import '../support/in_memory_answer_log.dart';
import '../support/in_memory_stores.dart';

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Finder _buttons(String prefix) => find.byWidgetPredicate(
  (w) =>
      w is OutlinedButton &&
      w.key is ValueKey<String> &&
      (w.key! as ValueKey<String>).value.startsWith('recall.$prefix.'),
);

List<String> _labels(WidgetTester tester, Finder buttons) =>
    tester
        .widgetList<OutlinedButton>(buttons)
        .map((button) => (button.child! as Text).data!)
        .toList();

void main() {
  for (final korean in [false, true]) {
    testWidgets(
      'recall reports the submitted tiles and spelling choices in ${korean ? 'Korean' : 'English'}',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        const english = [
          Word(id: 'day', text: 'Monday', translation: 'понедельник'),
          Word(id: 'month', text: 'May', translation: 'май'),
        ];
        const hangul = [
          Word(id: 'night', text: '밤', translation: 'ночь'),
          Word(id: 'day', text: '낮', translation: 'день'),
        ];
        final course =
            korean
                ? StudyCourse.multilingualCourses.firstWhere(
                  (c) => c.id == 'ru-ko',
                )
                : StudyCourse.englishFromRussian;
        final words = korean ? hangul : english;
        final tilesInOrder = korean ? ['ㅂㅏㅁ', 'ㄴㅏㅈ'] : ['Monday', 'May'];
        SharedPreferences.setMockInitialValues({});
        final store = CardReportPrefsStore(
          await SharedPreferences.getInstance(),
          courseId: course.id,
        );
        await tester.pumpWidget(
          WordarcadeApp(
            ports: AppPorts(
              cards: InMemoryCardStore(),
              streaks: InMemoryStreakStore(),
              answers: InMemoryAnswerLog(),
              cardReports: korean ? null : store,
            ),
            seed: Ok([for (final w in english) ReviewItem(word: w)]),
            additionalDecks: [
              if (korean)
                CourseDeck(
                  course: course,
                  items: [for (final w in words) ReviewItem(word: w)],
                  cards: InMemoryCardStore(),
                  streaks: InMemoryStreakStore(),
                  answers: InMemoryAnswerLog(),
                  cardReports: store,
                ),
            ],
            now: () => DateTime.utc(2026, 11, 30),
          ),
        );
        await tester.pumpAndSettle();
        if (korean) await chooseCourse(tester, course.id);
        await _tap(tester, find.byKey(AppKeys.recall));
        final first = words.indexWhere(
          (word) => find.text(word.translation).evaluate().isNotEmpty,
        );
        expect(first, isNonNegative);
        final other = 1 - first;

        await _tap(tester, find.byKey(const Key('recall.spell')));
        final rack = _buttons('tile');
        final seenTiles = _labels(tester, rack);
        final sequence = tilesInOrder[first];
        expect(seenTiles, unorderedEquals(sequence.split('')));
        for (final glyph in sequence.split('')) {
          await _tap(
            tester,
            find.descendant(of: rack, matching: find.text(glyph)),
          );
        }
        await _tap(tester, find.byKey(const Key('recall.check')));
        await _tap(tester, find.byKey(const Key('recall.next')));
        expect(find.text(words[other].translation), findsOneWidget);
        await _tap(tester, find.byKey(const Key('recall.options')));
        final options = _buttons('choice');
        final seenChoices = _labels(tester, options);
        expect(seenChoices, unorderedEquals(words.map((word) => word.text)));
        final wrong = words[first].text;
        await _tap(
          tester,
          find.descendant(of: options, matching: find.text(wrong)),
        );
        await _tap(tester, find.byKey(const Key('recall.next')));

        expect(find.byKey(const Key('recall.summary')), findsOneWidget);
        await _tap(tester, find.text('Проверить карточку'));
        for (final (i, word, labels, picked) in [
          (0, words[first], seenTiles, sequence),
          (1, words[other], seenChoices, wrong),
        ]) {
          await _tap(tester, find.byKey(CardReportKeys.roundItem(i)));
          final form = tester.widget<CardReportForm>(
            find.byType(CardReportForm),
          );
          expect(form.question.gameId, 'active_recall');
          expect(form.question.courseId, course.id);
          expect(form.question.wordId, word.id);
          expect(form.question.translation, word.translation);
          expect(form.question.choices, labels);
          expect(form.question.selectedAnswer, picked);
          await _tap(tester, find.byKey(CardReportKeys.submit));
          expect(
            store.load(CefrLevel.a1).any(form.question.sameQuestion),
            isTrue,
          );
          await tester.binding.handlePopRoute();
          await tester.pumpAndSettle();
        }
      },
    );
  }
}
