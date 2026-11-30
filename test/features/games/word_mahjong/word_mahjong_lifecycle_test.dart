import 'dart:async';

import 'package:arcadelingo/domain/review/review_contract.dart';
import 'package:arcadelingo/features/games/word_mahjong/word_mahjong_game.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _SinglePair implements BoardReviewSession {
  final reports = <ReviewOutcome>[];
  @override
  List<ReviewItem> get remainingItems =>
      isFinished
          ? const []
          : const [
            ReviewItem(
              word: Word(id: 'moon', text: 'moon', translation: 'луна'),
            ),
          ];
  @override
  int get total => 1;
  @override
  int get answered => reports.length;
  @override
  bool get isFinished => reports.isNotEmpty;
  @override
  void reportPair(ReviewItem item, ReviewOutcome outcome) =>
      reports.add(outcome);
  @override
  ReviewItem? nextItem() => throw UnsupportedError('pair board');
  @override
  void report(ReviewOutcome outcome) => throw UnsupportedError('pair board');
}

void main() {
  for (final covered in [false, true]) {
    testWidgets(
      'only visible reading and transition time counts (covered=$covered)',
      (tester) async {
        final nav = GlobalKey<NavigatorState>();
        final session = _SinglePair();
        var finished = 0;
        await tester.pumpWidget(
          MaterialApp(
            navigatorKey: nav,
            home: WordMahjongGame(
              session: session,
              onExit: () {},
              onPlayAgain: () {},
              onRoundOver: () => finished++,
            ),
          ),
        );

        Future<void> changeVisibility(bool visible) async {
          if (covered) {
            if (visible) {
              nav.currentState!.pop();
            } else {
              unawaited(
                nav.currentState!.push<void>(
                  PageRouteBuilder<void>(
                    transitionDuration: Duration.zero,
                    reverseTransitionDuration: Duration.zero,
                    pageBuilder: (_, __, ___) => const Scaffold(),
                  ),
                ),
              );
            }
          } else {
            tester.binding.handleAppLifecycleStateChanged(
              visible ? AppLifecycleState.resumed : AppLifecycleState.inactive,
            );
          }
          await tester.pump();
        }

        await tester.pump(const Duration(milliseconds: 400));
        await tester.tap(find.text('moon'));
        await tester.pump();
        await changeVisibility(false);
        await tester.pump(const Duration(seconds: 8));
        await changeVisibility(true);
        await tester.pump(const Duration(milliseconds: 200));
        await tester.tap(find.text('луна'));
        await tester.pump();
        expect(finished, 1);
        expect(session.reports.single.displayedChoices, ['луна']);

        await tester.pump(const Duration(milliseconds: 90));
        double tileOpacity() =>
            tester
                .widget<FadeTransition>(
                  find
                      .descendant(
                        of: find.byKey(WordMahjongKeys.tile(0)),
                        matching: find.byType(FadeTransition),
                      )
                      .first,
                )
                .opacity
                .value;
        final beforePause = tileOpacity();
        expect(beforePause, inExclusiveRange(0, 1));
        await changeVisibility(false);
        await tester.pump(const Duration(seconds: 8));
        final summary = find.byKey(
          WordMahjongKeys.summary,
          skipOffstage: false,
        );
        expect(
          summary,
          findsNothing,
          reason: 'The next deal must wait for a visible board.',
        );
        await changeVisibility(true);
        expect(tileOpacity(), closeTo(beforePause, .001));
        await tester.pump(const Duration(milliseconds: 119));
        expect(summary, findsNothing);
        await tester.pump(const Duration(milliseconds: 1));
        expect(summary, findsOneWidget);
        expect(finished, 1);
        expect(
          session.reports.single.responseTime,
          const Duration(milliseconds: 600),
        );
      },
    );
  }
}
