import 'dart:math';

import 'package:arcadelingo/domain/review/review_contract.dart';
import 'package:arcadelingo/domain/session/leitner_review_session.dart';
import 'package:arcadelingo/features/games/snake/snake_field.dart';
import 'package:arcadelingo/features/games/snake/snake_run.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('the head carries its incoming motion into a turn', (
    tester,
  ) async {
    const word = Word(id: 'sun', text: 'sun', translation: 'солнце');
    final run = SnakeRun(
      LeitnerReviewSession.start(
        cards: {},
        items: const [ReviewItem(word: word)],
        target: 1,
        now: () => DateTime.utc(2026),
        onCardsChanged: (_) {},
      ),
      const [word],
      Random(1),
    );
    run.steer(SnakeDirection.up);
    run.start();
    run.step(Duration.zero);
    final motion = ValueNotifier(0.0);
    addTearDown(motion.dispose);
    await tester.pumpWidget(
      MaterialApp(home: SnakeField(run: run, motion: motion, onTurn: null)),
    );
    final layers = tester.renderObjectList<RenderCustomPaint>(
      find.descendant(
        of: find.byType(SnakeField),
        matching: find.byType(CustomPaint),
      ),
    );
    motion.value = .01;
    final snake = layers.singleWhere((layer) => layer.debugNeedsPaint);
    Offset headAt(double t) {
      motion.value = t;
      final canvas = TestRecordingCanvas();
      snake.painter!.paint(canvas, const Size.square(320));
      final calls = canvas.invocations.map((record) => record.invocation);
      final position = calls.lastWhere((call) => call.memberName == #translate);
      return Offset(
        position.positionalArguments[0] as double,
        position.positionalArguments[1] as double,
      );
    }

    final start = headAt(0);
    final firstFrame = headAt(.02) - start;
    // A right-to-up turn enters the bend with the old tangent, then leaves
    // on the new tangent. A straight interpolation jerks upwards instantly.
    expect(firstFrame.dx, greaterThan(firstFrame.dy.abs()));
    final halfway = headAt(.5);
    expect(halfway.dy, lessThan(start.dy));
    expect((headAt(1) - start).distance, closeTo(20, .001));
    final lastFrame = headAt(1) - headAt(.98);
    expect(lastFrame.dx.abs(), lessThan(-lastFrame.dy * .1));
  });
}
