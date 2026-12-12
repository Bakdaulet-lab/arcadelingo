import 'package:arcadelingo/app/app_views.dart';
import 'package:arcadelingo/domain/core/result.dart';
import 'package:arcadelingo/domain/log/answer_record.dart';
import 'package:arcadelingo/domain/settings/app_settings.dart';
import 'package:arcadelingo/domain/srs/leitner.dart';
import 'package:arcadelingo/domain/srs/review_grade.dart';
import 'package:arcadelingo/domain/streak/streak.dart';
import 'package:arcadelingo/features/learning/arcade_lesson_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/dashboard.dart';
import '../support/in_memory_answer_log.dart';

void main() {
  testWidgets(
    'dictionary separates mastered and active cards without an answer log',
    (tester) async {
      final now = DateTime(2026, 12, 13);
      await openDashboard(
        tester,
        cards: {
          'key': LeitnerCard(box: 5, due: now),
          'table': LeitnerCard(box: 2, due: now),
        },
      );
      await tester.tap(find.byKey(const Key('nav.words')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Выучено'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('key')), findsOneWidget);
      expect(find.byKey(const ValueKey('table')), findsNothing);
      await tester.tap(find.text('Изучаю'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('table')), findsOneWidget);
      expect(find.byKey(const ValueKey('key')), findsNothing);
    },
  );

  testWidgets(
    'today counts distinct level words and restores the latest arcade',
    (tester) async {
      final now = DateTime(2026, 12, 12, 12);
      final log = InMemoryAnswerLog();
      for (final id in ['table', 'key', 'key', 'other-level']) {
        final time =
            id == 'table' ? now.subtract(const Duration(days: 1)) : now;
        await log.append(
          AnswerRecord(
            wordId: id,
            at: time,
            localDay: StreakDay.of(time),
            grade: ReviewGrade.good,
            correct: true,
            responseTime: Duration.zero,
            timeLimit: const Duration(seconds: 5),
            hintsUsed: 0,
            gameId: id == 'other-level' ? 'snake' : 'match_three',
            sessionId: 'test',
          ),
        );
      }
      await openDashboard(
        tester,
        log: log,
        cards: {
          'key': LeitnerCard(box: 2, due: now.add(const Duration(days: 1))),
          'table': LeitnerCard(box: 1, due: now),
          'other-level': LeitnerCard(box: 1, due: now),
        },
      );
      expect(find.text('1 из 10 слов'), findsOneWidget);
      expect(find.text('Три в ряд'), findsOneWidget);
      expect(find.text('Пора повторить · 1'), findsOneWidget);
      await tester.tap(find.byKey(AppKeys.play));
      await tester.pump(const Duration(milliseconds: 450));
      expect(find.byType(ArcadeLessonScreen), findsNothing);
      expect(find.byKey(AppKeys.play).hitTestable(), findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'compact width and large accessibility type keep all tabs reachable',
    (tester) async {
      await openDashboard(tester);
      tester.view.physicalSize = const Size(320, 568);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      await tester.pumpAndSettle();
      for (final tab in ['games', 'words', 'profile', 'home']) {
        await tester.tap(find.byKey(Key('nav.$tab')));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }
    },
  );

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
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      await tap(const Key('nav.home'));
      expect(find.text('Ниндзя-слэш'), findsOneWidget);
      await tap(AppKeys.play);
      expect(find.byType(ArcadeLessonScreen), findsOneWidget);
    },
  );
}
