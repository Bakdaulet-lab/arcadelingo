@Tags(['peek'])
library;

import 'package:arcadelingo/app/games.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/campfire_artwork.dart';
import '../support/dashboard.dart';
import 'peek_harness.dart';

void main() {
  testWidgets('four navigation destinations in both themes', (tester) async {
    await openDashboard(tester);
    final context = tester.element(find.byType(Scaffold).first);
    for (final brightness in Brightness.values) {
      await warmCampfire(tester, context, 24, brightness);
    }
    await tester.runAsync(() async {
      await Future.wait([
        precacheImage(const AssetImage('assets/images/flags/gb.png'), context),
        for (final game in wordarcadeGames)
          precacheImage(
            ResizeImage(
              AssetImage(game.artwork!, bundle: rootBundle),
              width: 480,
            ),
            context,
          ),
      ]);
    });
    await tester.pumpAndSettle();
    for (final theme in ['dark', 'light']) {
      if (theme == 'light') {
        await tester.tap(find.byKey(const Key('home.theme')));
        await tester.pumpAndSettle();
      }
      for (final tab in ['home', 'games', 'words', 'profile']) {
        await tester.tap(find.byKey(Key('nav.$tab')));
        await tester.pumpAndSettle();
        await peek(tester, 'simple_${theme}_$tab');
      }
    }
  });
}
