import 'package:arcadelingo/app/card_reports_view.dart';
import 'package:arcadelingo/domain/ports/card_report_store.dart';
import 'package:arcadelingo/domain/review/review_contract.dart';
import 'package:arcadelingo/domain/review/study_course.dart';
import 'package:arcadelingo/ui/app_strings.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

class _Saved implements CardReportStore {
  _Saved(this.report);
  final CardReport report;
  @override
  List<CardReport> load(CefrLevel level) => [report];
  @override
  Future<bool> save(CardReport report) => throw StateError('Read-only view');
}

void main() {
  for (final (tag, title, localTitle) in [
    ('ru', 'Здесь два значения', 'Скопировать заметку'),
    ('en', 'This word has two meanings', 'Copy note'),
    ('es', 'Hay dos significados', 'Copiar nota'),
    ('kk', 'Екі мағынасы бар', 'Жазбаны көшіру'),
  ]) {
    testWidgets(
      'Saved evidence is readable and copied in $tag at 320 dp and 200% type',
      (tester) async {
        tester.view.physicalSize = const Size(320, 600);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        final report = CardReport(
          courseId: 'ru-en',
          level: CefrLevel.b1,
          gameId: 'falling_words',
          wordId: 'light_id',
          wordText: 'light',
          translation: 'свет',
          selectedAnswer: 'лёгкий',
          choices: ['легко поднимаемый одной рукой предмет', 'лёгкий', 'свет'],
          suggestedMeaning: 'имеющий небольшой вес',
          createdAt: DateTime.utc(2026, 11, 30, 9),
        );
        await tester.pumpWidget(
          MaterialApp(
            locale: Locale(tag),
            supportedLocales: [Locale(tag)],
            localizationsDelegates: const [
              AppStrings.delegate,
              ...GlobalMaterialLocalizations.delegates,
            ],
            builder:
                (context, child) => MediaQuery(
                  data: MediaQuery.of(
                    context,
                  ).copyWith(textScaler: const TextScaler.linear(2)),
                  child: child!,
                ),
            home: CardReportForm(
              course: StudyCourse.englishFromRussian,
              store: _Saved(report),
              question: report,
              saved: true,
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text(title), findsOneWidget);
        await tester.scrollUntilVisible(
          find.byKey(CardReportKeys.copy),
          320,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text(localTitle), findsOneWidget);
        final messenger = tester.binding.defaultBinaryMessenger;
        String? copied;
        messenger.setMockMethodCallHandler(SystemChannels.platform, (
          call,
        ) async {
          if (call.method == 'Clipboard.setData') {
            copied =
                (call.arguments as Map<Object?, Object?>)['text'] as String?;
          }
          return null;
        });
        addTearDown(
          () =>
              messenger.setMockMethodCallHandler(SystemChannels.platform, null),
        );
        await tester.tap(find.byKey(CardReportKeys.copy));
        await tester.pump();
        for (final expected in [
          report.courseId,
          'B1',
          report.gameId,
          report.wordId,
          report.createdAt.toIso8601String(),
          report.wordText,
          report.translation,
          ...report.choices,
          report.suggestedMeaning!,
        ]) {
          expect(copied, contains(expected));
        }
        expect(tester.takeException(), isNull);
      },
    );
  }
}
