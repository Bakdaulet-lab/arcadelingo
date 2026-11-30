import 'package:arcadelingo/app/app.dart';
import 'package:arcadelingo/app/app_ports.dart';
import 'package:arcadelingo/app/app_views.dart';
import 'package:arcadelingo/app/card_reports_view.dart';
import 'package:arcadelingo/app/games.dart';
import 'package:arcadelingo/domain/core/result.dart';
import 'package:arcadelingo/domain/ports/card_report_store.dart';
import 'package:arcadelingo/domain/review/review_contract.dart';
import 'package:arcadelingo/features/games/falling_words/falling_words_run.dart';
import 'package:arcadelingo/features/games/falling_words/falling_words_views.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/in_memory_answer_log.dart';
import '../support/in_memory_stores.dart';

class _Reports implements CardReportStore {
  final reports = <CardReport>[];
  @override
  List<CardReport> load(CefrLevel level) =>
      reports.where((report) => report.level == level).toList();
  @override
  Future<bool> save(CardReport report) async {
    reports.add(report);
    return true;
  }
}

void main() {
  for (final correct in [true, false]) {
    testWidgets(
      'Report a ${correct ? 'correct' : 'missed'} word from a real round',
      (tester) async {
        final store = _Reports();
        final answers = InMemoryAnswerLog();
        final cards = InMemoryCardStore();
        final streaks = InMemoryStreakStore();
        await tester.pumpWidget(
          WordarcadeApp(
            ports: AppPorts(
              cards: cards,
              streaks: streaks,
              answers: answers,
              cardReports: store,
            ),
            games: const [fallingWordsEntry],
            now: () => DateTime(2026, 11, 30, 10),
            seed: const Ok([
              ReviewItem(
                word: Word(id: 'light', text: 'light', translation: 'свет'),
                distractors: ['стол', 'книга', 'дождь', 'снег'],
              ),
            ]),
          ),
        );
        await tester.pumpAndSettle();
        Future<void> tap(Finder finder) async {
          await tester.ensureVisible(finder);
          await tester.tap(finder);
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 400));
        }

        await tap(find.byKey(AppKeys.play));
        await tester.pump(FallingWordsRun.windUpTime);
        await tester.pump(const Duration(seconds: 1));
        final choices =
            tester
                .widgetList<AnswerButton>(find.byType(AnswerButton))
                .map((button) => button.label)
                .toList();
        expect(
          choices,
          unorderedEquals(['свет', 'стол', 'книга', 'дождь', 'снег']),
        );
        final picked =
            correct ? 'свет' : choices.firstWhere((choice) => choice != 'свет');
        await tap(find.text(picked));
        await tester.pump(const Duration(seconds: 1));
        expect(find.byKey(FallingWordsKeys.summary), findsOneWidget);
        final oldCards = cards.saves.length;
        final oldStreak = streaks.saves.length;
        if (correct) {
          await tap(find.text('Проверить карточку'));
          await tap(find.byKey(CardReportKeys.roundItem(0)));
        } else {
          await tap(find.byKey(const Key('game.review_mistakes')));
          await tap(find.text('Здесь два значения'));
        }
        await tester.enterText(find.byKey(CardReportKeys.suggestion), 'лёгкий');
        await tap(find.byKey(CardReportKeys.submit));
        await tester.pumpAndSettle();
        final report = store.reports.single;
        expect(report.choices, choices);
        expect(report.wordId, 'light');
        expect(report.wordText, 'light');
        expect(report.translation, 'свет');
        expect(report.selectedAnswer, picked);
        expect(report.suggestedMeaning, 'лёгкий');
        expect(report.courseId, 'ru-en');
        expect(report.level, CefrLevel.a1);
        expect(report.gameId, fallingWordsEntry.id);
        expect(answers.records.single.correct, correct);
        expect(cards.saves.length, oldCards);
        expect(streaks.saves.length, oldStreak);
        final nav = tester.state<NavigatorState>(find.byType(Navigator));
        nav.popUntil((route) => route.isFirst);
        await tester.pumpAndSettle();
        await tap(find.byKey(AppKeys.progress));
        await tap(find.text('Спорные карточки'));
        expect(find.byKey(CardReportKeys.savedItem(0)), findsOneWidget);
      },
    );
  }
}
