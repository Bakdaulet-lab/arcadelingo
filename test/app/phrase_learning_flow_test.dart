import 'package:arcadelingo/app/app.dart';
import 'package:arcadelingo/app/app_ports.dart';
import 'package:arcadelingo/app/app_views.dart';
import 'package:arcadelingo/domain/candy_delivery/candy_orders.dart';
import 'package:arcadelingo/domain/core/result.dart';
import 'package:arcadelingo/domain/events/app_event.dart';
import 'package:arcadelingo/domain/kitchen/kitchen_shift.dart';
import 'package:arcadelingo/domain/ports/familiar_material_store.dart';
import 'package:arcadelingo/domain/review/review_contract.dart';
import 'package:arcadelingo/domain/review/study_course.dart';
import 'package:arcadelingo/features/games/candy_delivery/candy_delivery_game.dart';
import 'package:arcadelingo/features/games/order_kitchen/order_kitchen_game.dart';
import 'package:arcadelingo/features/learning/arcade_lesson_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/in_memory_event_log.dart';
import '../support/in_memory_stores.dart';

Future<void> tap(WidgetTester tester, Key key) async {
  final control = find.byKey(key);
  await tester.ensureVisible(control);
  await tester.tap(control);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 600));
}

void main() {
  for (final kitchen in [true, false]) {
    testWidgets(
      '${kitchen ? 'Kitchen' : 'Candy'} teaches full phrases, remembers them and replays only those orders',
      (tester) async {
        tester.platformDispatcher.accessibilityFeaturesTestValue =
            const FakeAccessibilityFeatures(disableAnimations: true);
        addTearDown(
          tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
        );
        final familiar = MemoryFamiliarMaterialStore();
        final events = InMemoryEventLog();
        final icon = kitchen ? AppKeys.orderKitchen : AppKeys.candyDelivery;
        await tester.pumpWidget(
          WordarcadeApp(
            now: () => DateTime(2026, 11, 12),
            seed: const Ok([
              ReviewItem(
                word: Word(id: 'w', text: 'book', translation: 'книга'),
              ),
            ]),
            ports: AppPorts(
              cards: InMemoryCardStore(),
              streaks: InMemoryStreakStore(),
              events: events,
              familiarMaterial: familiar,
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tap(tester, icon);
        ArcadeLessonScreen lesson() =>
            tester.widget(find.byType(ArcadeLessonScreen));
        expect(lesson().phrases, isTrue);
        expect(lesson().course, StudyCourse.englishFromRussian);
        final words = lesson().words;
        expect(words.map((w) => w.id).toSet(), hasLength(3));
        expect(
          words.map((w) => w.translation),
          everyElement(matches(RegExp('[А-Яа-яЁё]'))),
        );
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(familiar.load(CefrLevel.a1), isEmpty);
        expect(events.kinds, isNot(contains(AppEventKind.roundStart)));

        await tap(tester, icon);
        lesson().onComplete();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 600));
        final introduced = words.map((word) => word.id).toSet();
        expect(familiar.load(CefrLevel.a1), introduced);
        expect(familiar.load(CefrLevel.a2), isEmpty);
        final knownPhrases = words.map((word) => word.text).toSet();
        if (kitchen) {
          final game = tester.widget<OrderKitchenGame>(
            find.byType(OrderKitchenGame),
          );
          final orders = game.practiceOrders!;
          expect(
            orders.map((KitchenOrder o) => o.phrase('en')),
            unorderedEquals(knownPhrases),
          );
          for (final order in orders) {
            expect(find.text(order.phrase('en')), findsOneWidget);
            for (final ingredient in order.ingredients) {
              await tap(tester, Key('kitchen.ingredient.${ingredient.name}'));
            }
            await tap(tester, const Key('kitchen.serve'));
            await tap(tester, const Key('kitchen.next'));
          }
          await tap(tester, const Key('kitchen.replay'));
        } else {
          final game = tester.widget<CandyDeliveryGame>(
            find.byType(CandyDeliveryGame),
          );
          final orders = game.practiceOrders!;
          expect(
            orders.map((CandyOrder o) => o.phrase),
            unorderedEquals(knownPhrases),
          );
          for (final (i, order) in orders.indexed) {
            expect(find.text(order.phrase), findsOneWidget);
            await tap(
              tester,
              Key('candy.aim.${order.rabbits.indexOf(order.target)}'),
            );
            await tap(tester, const Key('candy.cut'));
            await tap(
              tester,
              Key(i == orders.length - 1 ? 'candy.replay' : 'candy.next'),
            );
          }
        }
        expect(find.byType(ArcadeLessonScreen), findsNothing);
        expect(
          knownPhrases.where((p) => find.text(p).evaluate().isNotEmpty),
          hasLength(1),
        );
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        await tap(tester, icon);
        await tap(tester, const Key('phrase.play-familiar'));
        expect(find.byType(ArcadeLessonScreen), findsNothing);
        expect(
          knownPhrases.where((p) => find.text(p).evaluate().isNotEmpty),
          hasLength(1),
        );
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        await tap(tester, icon);
        await tap(tester, const Key('phrase.learn-more'));
        final next = lesson().words.map((w) => w.id).toSet();
        expect(next, hasLength(3));
        expect(next.intersection(introduced), isEmpty);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
