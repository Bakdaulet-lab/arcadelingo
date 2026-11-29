import 'package:arcadelingo/app/app_views.dart';
import 'package:arcadelingo/app/courses.dart';
import 'package:arcadelingo/domain/review/review_contract.dart';
import 'package:arcadelingo/features/games/claw_machine/claw_machine_game.dart';
import 'package:arcadelingo/features/games/falling_words/falling_words_run.dart';
import 'package:arcadelingo/features/games/ninja_slash/ninja_run.dart';
import 'package:arcadelingo/features/learning/arcade_lesson_screen.dart';
import 'package:arcadelingo/ui/word_pronunciation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'claw_actions.dart';

/// Finish the real A1 introduction, then answer the same three cards in the
/// selected game. Spanish is shared, but every translation is course-specific.
Future<Set<String>> playSpanishLessonRound(
  WidgetTester tester,
  CourseDeck deck, {
  required String gameTitle,
  required String gameId,
  required List<String> translations,
  required String missingVoiceMessage,
  required String foreignAnswer,
}) async {
  const words = ['hola', 'madre', 'niño'];
  Future<void> tap(Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  await tap(find.text(gameTitle));
  await tap(find.byKey(AppKeys.play));
  final lesson = tester.widget<ArcadeLessonScreen>(
    find.byType(ArcadeLessonScreen),
  );
  expect(lesson.course.id, deck.course.id);
  expect(lesson.level, CefrLevel.a1);
  expect(lesson.words.map((w) => w.text), words);
  expect(lesson.words.map((w) => w.translation), translations);
  final ids = lesson.words.map((w) => w.id).toSet();
  for (final (i, word) in words.indexed) {
    expect(find.text(word), findsOneWidget);
    expect(find.text(translations[i]), findsOneWidget);
    if (i == 2 && gameId == 'claw_machine') {
      await tap(find.byKey(WordPronunciation.buttonKey));
      expect(
        tester.widget<Text>(find.byKey(WordPronunciation.messageKey)).data,
        contains(missingVoiceMessage),
      );
    }
    await tap(
      find.byKey(i == 2 ? ArcadeLessonKeys.check : ArcadeLessonKeys.next),
    );
  }
  await tap(find.text(words.first));
  final finish = find.byKey(ArcadeLessonKeys.finish);
  await tester.ensureVisible(finish);
  await tester.tap(finish);
  await tester.pump();
  await tester.runAsync(() => Future<void>.delayed(Duration.zero));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 350));
  expect(deck.familiarMaterial!.load(CefrLevel.a1), ids);
  for (final (i, word) in words.indexed) {
    if (gameId == 'claw_machine') {
      expect(find.text(translations[i]), findsOneWidget);
      expect(find.text(foreignAnswer), findsNothing);
      await spellWithClaw(tester, word);
      await tapClaw(tester, ClawKeys.next);
    } else {
      final ninja = gameId == 'ninja_slash';
      await tester.pump(
        ninja ? NinjaRun.windUpTime : FallingWordsRun.windUpTime,
      );
      await tester.pump(const Duration(milliseconds: 850));
      expect(find.text(word), findsOneWidget);
      expect(find.text(foreignAnswer), findsNothing);
      for (final option in translations) {
        expect(find.text(option), findsOneWidget);
      }
      final answer = find.text(translations[i]);
      if (ninja) {
        final center = tester.getCenter(answer);
        final slash = await tester.startGesture(center - const Offset(30, 0));
        await slash.moveTo(center + const Offset(30, 0));
        await slash.up();
      } else {
        await tester.tap(answer);
      }
      await tester.pump();
      await tester.pump(
        ninja ? NinjaRun.correctReveal : FallingWordsRun.correctReveal,
      );
    }
  }
  return ids;
}
