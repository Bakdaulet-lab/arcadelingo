import 'dart:async';

import 'package:arcadelingo/features/games/candy_delivery/candy_field.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final direction in [-1.0, 1.0]) {
    testWidgets('holding a tilt of $direction steers the actual delivery', (
      tester,
    ) async {
      final sensor = StreamController<double>.broadcast(sync: true);
      addTearDown(sensor.close);
      final field = GlobalKey<CandyFieldState>();
      final landings = <int?>[];
      await tester.pumpWidget(
        MaterialApp(
          home: CandyField(
            key: field,
            rabbits: const [0, 1, 2],
            reducedMotion: false,
            aim: 0,
            tilt: sensor.stream,
            onLand: landings.add,
          ),
        ),
      );
      expect(sensor.hasListener, isTrue);
      sensor.add(direction * .48);
      await tester.pump(const Duration(seconds: 2));
      field.currentState!.cut();
      expect(sensor.hasListener, isFalse);
      sensor.add(-direction);
      await tester.pump(const Duration(seconds: 2));
      expect(landings, [direction < 0 ? 0 : 2]);
    });
  }

  testWidgets(
    'a hidden, background or reduced-motion field releases the sensor',
    (tester) async {
      final sensor = StreamController<double>.broadcast(sync: true);
      addTearDown(sensor.close);
      final field = GlobalKey<CandyFieldState>();
      Widget board({bool reduced = false, bool visible = true}) => MaterialApp(
        home: TickerMode(
          enabled: visible,
          child: CandyField(
            key: field,
            rabbits: const [0, 1, 2],
            reducedMotion: reduced,
            aim: 0,
            tilt: sensor.stream,
            onLand: (_) {},
          ),
        ),
      );
      await tester.pumpWidget(board());
      expect(sensor.hasListener, isTrue);
      await tester.pumpWidget(board(visible: false));
      expect(sensor.hasListener, isFalse);
      await tester.pumpWidget(board());
      expect(sensor.hasListener, isTrue);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      expect(sensor.hasListener, isFalse);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      expect(sensor.hasListener, isTrue);
      await tester.pumpWidget(board(reduced: true));
      expect(sensor.hasListener, isFalse);
      await tester.pumpWidget(board());
      await tester.pumpWidget(const SizedBox());
      expect(sensor.hasListener, isFalse);
    },
  );
}
