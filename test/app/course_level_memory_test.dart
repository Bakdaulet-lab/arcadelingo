import 'package:arcadelingo/app/app.dart';
import 'package:arcadelingo/app/app_ports.dart';
import 'package:arcadelingo/app/app_views.dart';
import 'package:arcadelingo/app/courses.dart';
import 'package:arcadelingo/data/settings/settings_prefs_store.dart';
import 'package:arcadelingo/domain/core/result.dart';
import 'package:arcadelingo/domain/ports/answer_log.dart';
import 'package:arcadelingo/domain/review/review_contract.dart';
import 'package:arcadelingo/domain/review/study_course.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/in_memory_stores.dart';

void main() {
  testWidgets(
    'recent directions restore their own levels in one tap after restarting',
    (tester) async {
      SharedPreferences.setMockInitialValues({
        'reminder_settings':
            '{"version":2,"enabled":false,"hour":20,"minute":0,"interfaceLanguage":"es"}',
      });
      final prefs = await SharedPreferences.getInstance();
      final ports = AppPorts(
        cards: InMemoryCardStore(),
        streaks: InMemoryStreakStore(),
        settings: SettingsPrefsStore(prefs),
      );
      List<ReviewItem> items(List<CefrLevel> levels) => [
        for (final l in levels)
          ReviewItem(
            word: Word(id: l.name, text: l.name, translation: l.name, level: l),
          ),
      ];
      final app = WordarcadeApp(
        ports: ports,
        seed: Ok(items([CefrLevel.a1, CefrLevel.b1])),
        additionalDecks: [
          CourseDeck(
            course: StudyCourse.spanishFromRussian,
            items: items([CefrLevel.a1, CefrLevel.c1]),
            cards: InMemoryCardStore(),
            streaks: InMemoryStreakStore(),
            answers: const NoopAnswerLog(),
          ),
        ],
      );
      Future<void> tap(Finder finder) async {
        await tester.ensureVisible(finder);
        await tester.tap(finder);
        await tester.pumpAndSettle();
      }

      Finder key(String id) => find.byKey(ValueKey(id));
      void expectHome(String id, CefrLevel level) {
        final home = tester.widget<PlayView>(find.byType(PlayView));
        expect(home.course?.id, id);
        expect(home.selectedLevel, level);
        expect(
          Localizations.localeOf(
            tester.element(find.byType(PlayView)),
          ).languageCode,
          'es',
        );
      }

      await tester.pumpWidget(app);
      await tester.pumpAndSettle();
      await tap(find.widgetWithText(ChoiceChip, 'B1'));
      await tap(key('app.course'));
      await tap(key('course.add'));
      await tap(key('course.ru-es'));
      await tap(key('course.level.c1'));
      await tap(key('course.apply'));
      expectHome('ru-es', CefrLevel.c1);
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(app);
      await tester.pumpAndSettle();
      expectHome('ru-es', CefrLevel.c1);
      await tap(key('app.course'));
      await tap(key('course.ru-en'));
      expectHome('ru-en', CefrLevel.b1);
      await tap(key('app.course'));
      await tap(key('course.ru-es'));
      expectHome('ru-es', CefrLevel.c1);
    },
  );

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
