import 'package:arcadelingo/app/app.dart';
import 'package:arcadelingo/app/app_ports.dart';
import 'package:arcadelingo/data/settings/settings_prefs_store.dart';
import 'package:arcadelingo/domain/core/result.dart';
import 'package:arcadelingo/domain/review/review_contract.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/in_memory_stores.dart';

void main() {
  testWidgets(
    'home remembers the course level across a restart and validates it against the deck',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final ports = AppPorts(
        cards: InMemoryCardStore(),
        streaks: InMemoryStreakStore(),
        settings: SettingsPrefsStore(prefs),
      );
      const first = ReviewItem(
        word: Word(id: '1', text: 'cup', translation: 'чашка'),
      );
      const second = ReviewItem(
        word: Word(
          id: '2',
          text: 'refuse',
          translation: 'отказывать',
          level: CefrLevel.b1,
        ),
      );
      Future<void> launch(List<ReviewItem> items) async {
        await tester.pumpWidget(const SizedBox());
        await tester.pumpWidget(WordarcadeApp(ports: ports, seed: Ok(items)));
        await tester.pumpAndSettle();
      }

      Finder chip(String label) => find.widgetWithText(ChoiceChip, label);
      await launch([first, second]);
      await tester.ensureVisible(chip('B1'));
      await tester.tap(chip('B1'));
      await tester.pumpAndSettle();
      await launch([first, second]);
      expect(tester.widget<ChoiceChip>(chip('B1')).selected, isTrue);
      await launch([first]);
      expect(tester.widget<ChoiceChip>(chip('A1')).selected, isTrue);
    },
  );
}
