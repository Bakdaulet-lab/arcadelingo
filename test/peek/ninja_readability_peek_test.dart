@Tags(['peek'])
library;

import 'package:arcadelingo/domain/review/review_contract.dart';
import 'package:arcadelingo/features/games/ninja_slash/ninja_run.dart';
import 'package:arcadelingo/features/games/ninja_slash/ninja_slash_game.dart';
import 'package:arcadelingo/features/games/ninja_slash/ninja_slash_views.dart';
import 'package:arcadelingo/ui/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fake_review_session.dart';
import 'peek_harness.dart';

void main() {
  for (final brightness in Brightness.values) {
    testWidgets('blade follows through a slice in ${brightness.name}', (
      tester,
    ) async {
      tester.view.physicalSize = peekPhysicalSize;
      tester.view.devicePixelRatio = peekDevicePixelRatio;
      addTearDown(tester.view.reset);
      const word = Word(id: 'cat', text: 'cat', translation: 'кот');
      await tester.pumpWidget(
        MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: wordarcadeTheme(
            brightness: brightness,
            platform: TargetPlatform.android,
          ),
          home: NinjaSlashGame(
            session: FakeReviewSession(const [
              ReviewItem(word: word, distractors: ['кит', 'пёс']),
            ]),
            seed: 3,
            onExit: () {},
            onPlayAgain: () {},
          ),
        ),
      );
      await tester.pump(NinjaRun.windUpTime);
      await tester.pump(const Duration(milliseconds: 1600));
      final objects =
          tester.widget<NinjaField>(find.byType(NinjaField)).objects;
      final index = objects.indexWhere(
        (item) => item.label == word.translation,
      );
      final at = tester.getCenter(find.byKey(NinjaKeys.objectAt(index)));
      var frame = 0;
      Future<void> capture() async {
        await peek(
          tester,
          'ninja_motion/${brightness.name}/${(frame++).toString().padLeft(2, '0')}',
        );
      }

      await capture();
      final finger = await tester.startGesture(at + const Offset(-25, 95));
      await finger.moveTo(at + const Offset(-24, 55));
      await tester.pump(const Duration(milliseconds: 24));
      await capture();
      await finger.moveTo(at);
      await tester.pump(const Duration(milliseconds: 32));
      await capture();
      await finger.moveTo(at + const Offset(13, -36));
      await tester.pump(const Duration(milliseconds: 32));
      await capture();
      await finger.moveTo(at + const Offset(38, -88));
      await finger.up();
      await tester.pump(const Duration(milliseconds: 24));
      expect(find.byType(SlicedObject), findsOneWidget);
      await peek(tester, 'ninja_${brightness.name}_cut');
      for (var i = 0; i < 12; i++) {
        await capture();
        await tester.pump(const Duration(milliseconds: 24));
      }
    });
    testWidgets('long ninja labels in ${brightness.name}', (tester) async {
      tester.view.physicalSize = peekPhysicalSize;
      tester.view.devicePixelRatio = peekDevicePixelRatio;
      addTearDown(tester.view.reset);
      const samples = [
        ReviewItem(
          word: Word(
            id: 'vocational',
            text: 'vocational',
            translation: 'профессионально-технический',
          ),
          distractors: ['общеобразовательный', 'дошкольный', 'любительский'],
        ),
        ReviewItem(
          word: Word(
            id: 'pertinent',
            text: 'pertinent',
            translation: 'непосредственно связанный с вопросом',
          ),
          distractors: [
            'не имеющий отношения к теме',
            'противоречащий себе',
            'преждевременно высказанный',
          ],
        ),
      ];
      for (final item in samples) {
        await tester.pumpWidget(
          MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: wordarcadeTheme(
              brightness: brightness,
              platform: TargetPlatform.android,
            ),
            home: NinjaSlashGame(
              key: ValueKey(item.word.id),
              session: FakeReviewSession([item]),
              seed: 3,
              onPlayAgain: () {},
              onExit: () {},
            ),
          ),
        );
        await tester.pump(NinjaRun.windUpTime);
        await tester.pump(const Duration(milliseconds: 1750));
        await peek(tester, 'ninja_${item.word.id}_${brightness.name}');
      }
    });
  }
}
