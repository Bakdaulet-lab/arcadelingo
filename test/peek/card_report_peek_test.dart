@Tags(['peek'])
library;

import 'dart:async';

import 'package:arcadelingo/app/card_reports_view.dart';
import 'package:arcadelingo/domain/ports/card_report_store.dart';
import 'package:arcadelingo/domain/review/review_contract.dart';
import 'package:arcadelingo/domain/review/study_course.dart';
import 'package:arcadelingo/ui/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/bundled_fonts.dart';
import 'peek_harness.dart';

class _Reports implements CardReportStore {
  final notes = <CardReport>[];
  @override
  List<CardReport> load(CefrLevel level) => notes;
  @override
  Future<bool> save(CardReport report) async {
    notes.add(report);
    return true;
  }
}

void main() {
  setUpAll(loadBundledFonts);
  for (final brightness in Brightness.values) {
    testWidgets('Disputed answer and saved note in ${brightness.name}', (
      tester,
    ) async {
      final store = _Reports();
      final reported = CardReport(
        courseId: 'ru-en',
        level: CefrLevel.a1,
        gameId: 'falling_words',
        wordId: 'en_light',
        wordText: 'light',
        translation: 'свет',
        choices: ['лёгкий', 'свет', 'тёплый'],
        selectedAnswer: 'лёгкий',
        createdAt: DateTime(2026, 11, 30, 13),
      );
      await pumpPeek(tester, const Scaffold());
      unawaited(
        tester
            .state<NavigatorState>(find.byType(Navigator))
            .push<void>(
              MaterialPageRoute(
                builder:
                    (_) => Theme(
                      data: wordarcadeTheme(
                        brightness: brightness,
                        platform: TargetPlatform.android,
                      ),
                      child: CardReportForm(
                        course: StudyCourse.englishFromRussian,
                        question: reported,
                        store: store,
                      ),
                    ),
              ),
            ),
      );
      await tester.pumpAndSettle();
      await peek(tester, 'card_report_${brightness.name}');
      await tester.enterText(find.byKey(CardReportKeys.suggestion), 'лёгкий');
      await tester.ensureVisible(find.byKey(CardReportKeys.submit));
      await tester.tap(find.byKey(CardReportKeys.submit));
      await tester.pumpAndSettle();
      await peek(tester, 'card_report_saved_${brightness.name}');
    });
  }
}
