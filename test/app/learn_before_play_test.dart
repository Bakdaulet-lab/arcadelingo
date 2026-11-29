import 'package:arcadelingo/app/app.dart';
import 'package:arcadelingo/app/app_ports.dart';
import 'package:arcadelingo/app/app_views.dart';
import 'package:arcadelingo/app/games.dart';
import 'package:arcadelingo/domain/core/result.dart';
import 'package:arcadelingo/domain/ports/familiar_material_store.dart';
import 'package:arcadelingo/domain/review/review_contract.dart';
import 'package:arcadelingo/features/learning/arcade_lesson_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/in_memory_stores.dart';

void main() {
  testWidgets(
    'Play teaches once, shares the trio across arcades and remembers a mix-up',
    (tester) async {
      final material = MemoryFamiliarMaterialStore();
      final cards = InMemoryCardStore();
      final streaks = InMemoryStreakStore();
      final items = [
        for (final (i, text)
            in ['key', 'cloud', 'table', 'book', 'chair', 'cat'].indexed)
          ReviewItem(
            word: Word(
              id: text,
              text: text,
              translation:
                  ['ключ', 'облако', 'стол', 'книга', 'стул', 'кот'][i],
            ),
            distractors: const ['чужое слово'],
          ),
        const ReviewItem(
          word: Word(
            id: 'foreign',
            text: 'foreign',
            translation: 'другой уровень',
            level: CefrLevel.c2,
          ),
        ),
      ];
      late GameLaunch launch;
      final games = [
        for (final id in ['space_word', 'word_maze'])
          GameEntry(
            id: id,
            title: id,
            build: (game) {
              launch = game;
              return Scaffold(
                body: TextButton(
                  onPressed: game.onExit,
                  child: const Text('Exit'),
                ),
              );
            },
          ),
      ];
      Future<void> tap(Finder finder) async {
        await tester.ensureVisible(finder);
        await tester.tap(finder);
        await tester.pumpAndSettle();
      }

      Widget app() => WordarcadeApp(
        ports: AppPorts(
          cards: cards,
          streaks: streaks,
          familiarMaterial: material,
        ),
        now: () => DateTime(2026, 11, 29),
        games: games,
        seed: Ok(items),
      );
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      await tap(find.byKey(AppKeys.play));
      final lesson = tester.widget<ArcadeLessonScreen>(
        find.byType(ArcadeLessonScreen),
      );
      expect(lesson.words.map((w) => w.id), ['key', 'cloud', 'table']);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(material.load(CefrLevel.a1), isEmpty);
      await tap(find.byKey(AppKeys.play));
      await tap(find.byKey(ArcadeLessonKeys.next));
      await tap(find.byKey(ArcadeLessonKeys.next));
      await tap(find.byKey(ArcadeLessonKeys.check));
      await tap(find.text('key'));
      await tap(find.byKey(ArcadeLessonKeys.finish));
      expect(cards.saves, isEmpty);
      expect(streaks.saves, isEmpty);
      expect(material.load(CefrLevel.a1), {'key', 'cloud', 'table'});
      expect(launch.vocabulary.map((w) => w.id), ['key', 'cloud', 'table']);
      final target = launch.session.nextItem()!;
      expect(target.distractors.toSet(), {'облако', 'стол'});
      launch.session.report(
        const ReviewOutcome.untimed(
          correct: false,
          responseTime: Duration(seconds: 1),
          selectedAnswer: 'cloud',
        ),
      );
      launch.onRoundOver();
      await tester.pumpAndSettle();
      await tap(find.text('Exit'));
      expect(material.pendingPair(CefrLevel.a1), (
        target: 'key',
        picked: 'cloud',
      ));
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      expect(find.text('Играть со знакомыми'), findsOneWidget);
      expect(find.text('Выучить ещё 3'), findsOneWidget);
      await tap(find.text('Лабиринт'));
      await tap(find.byKey(AppKeys.play));
      final retry = tester.widget<ArcadeLessonScreen>(
        find.byType(ArcadeLessonScreen),
      );
      expect(retry.startWithRecall, isTrue);
      expect(retry.words.map((w) => w.id), ['key', 'cloud']);
      await tap(find.text('key'));
      await tap(find.byKey(ArcadeLessonKeys.finish));
      expect(material.pendingPair(CefrLevel.a1), isNull);
      expect(launch.vocabulary.map((w) => w.id), ['key', 'cloud', 'table']);
      await tap(find.text('Exit'));
      await tap(find.byKey(AppKeys.learn));
      expect(
        tester
            .widget<ArcadeLessonScreen>(find.byType(ArcadeLessonScreen))
            .words
            .map((w) => w.id),
        ['book', 'chair', 'cat'],
      );
    },
  );
}
