import 'dart:async';

import 'package:arcadelingo/app/card_reports_view.dart';
import 'package:arcadelingo/domain/ports/card_report_store.dart';
import 'package:arcadelingo/domain/review/review_contract.dart';
import 'package:arcadelingo/domain/review/study_course.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const _course = StudyCourse.englishFromRussian;

CardReport question({
  String id = 'light',
  String word = 'light',
  String meaning = 'свет',
  String? selected = 'лампа',
  String course = 'ru-en',
  CefrLevel level = CefrLevel.a1,
}) => CardReport(
  courseId: course,
  level: level,
  gameId: 'ninja_slash',
  wordId: id,
  wordText: word,
  translation: meaning,
  choices: ['лампа', meaning, 'вес'],
  selectedAnswer: selected,
  createdAt: DateTime.utc(2026, 11, 30, 8),
);

class _Store implements CardReportStore {
  final reports = <CardReport>[];
  Completer<bool>? pending;
  var calls = 0;
  @override
  List<CardReport> load(CefrLevel level) => reports;
  @override
  Future<bool> save(CardReport report) async {
    calls++;
    final success = await (pending?.future ?? Future.value(true));
    if (success) reports.add(report);
    return success;
  }
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'Both successful and missed questions can be inspected; a failed save keeps the suggestion for retry',
    (tester) async {
      final store = _Store();
      await tester.pumpWidget(
        MaterialApp(
          home: RoundCardReportsScreen(
            course: _course,
            level: CefrLevel.a1,
            store: store,
            questions: [
              question(),
              question(
                id: 'board',
                word: 'board',
                meaning: 'доска',
                selected: 'доска',
              ),
            ],
          ),
        ),
      );
      expect(find.text('light'), findsOneWidget);
      expect(find.text('board'), findsOneWidget);
      await _tap(tester, find.text('light'));
      await tester.enterText(
        find.byKey(CardReportKeys.suggestion),
        '  лёгкий  ',
      );
      final submit = find.byKey(CardReportKeys.submit);
      store.pending = Completer<bool>();
      await tester.ensureVisible(submit);
      await tester.tap(submit);
      await tester.pump();
      await tester.tap(submit);
      expect(store.calls, 1);
      store.pending!.complete(false);
      await tester.pumpAndSettle();
      expect(find.byKey(CardReportKeys.error), findsOneWidget);
      expect(
        tester
            .widget<TextField>(find.byKey(CardReportKeys.suggestion))
            .controller!
            .text,
        '  лёгкий  ',
      );
      store.pending = null;
      await _tap(tester, submit);
      final report = store.reports.single;
      expect(report.suggestedMeaning, 'лёгкий');
      expect(report.choices, ['лампа', 'свет', 'вес']);
      expect(report.selectedAnswer, 'лампа');
      expect(find.byKey(CardReportKeys.saved), findsOneWidget);
      expect(submit, findsNothing);
      await _tap(tester, find.byType(BackButton));
      await _tap(tester, find.text('light'));
      expect(find.text('лёгкий'), findsOneWidget);
      expect(find.byKey(CardReportKeys.saved), findsOneWidget);
      expect(store.calls, 2);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'The offline queue only displays the chosen course and level, with original evidence',
    (tester) async {
      final store = _Store();
      store.reports.addAll([
        question().withSuggestion('лёгкий'),
        question(id: 'foreign', word: 'foreign', course: 'es-en'),
        question(id: 'upper', word: 'upper', level: CefrLevel.b2),
      ]);
      await tester.pumpWidget(
        MaterialApp(
          home: SavedCardReportsScreen(
            course: _course,
            level: CefrLevel.a1,
            store: store,
          ),
        ),
      );
      expect(find.text('foreign'), findsNothing);
      expect(find.text('upper'), findsNothing);
      await _tap(tester, find.text('light'));
      expect(find.text('лёгкий'), findsOneWidget);
      expect(find.text('вес'), findsOneWidget);
      expect(find.text('лампа'), findsAtLeastNWidgets(1));
      expect(find.byKey(CardReportKeys.suggestion), findsNothing);
      expect(store.calls, 0);
    },
  );

  testWidgets('No suggestion or selected answer is required', (tester) async {
    final store = _Store();
    await tester.pumpWidget(
      MaterialApp(
        home: CardReportForm(
          course: _course,
          question: question(selected: null),
          store: store,
        ),
      ),
    );
    await _tap(tester, find.byKey(CardReportKeys.submit));
    expect(store.reports.single.suggestedMeaning, isNull);
    expect(store.reports.single.selectedAnswer, isNull);
  });
}
