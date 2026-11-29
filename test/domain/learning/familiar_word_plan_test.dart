import 'package:arcadelingo/domain/learning/familiar_word_plan.dart';
import 'package:arcadelingo/domain/review/review_contract.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  ReviewItem item(String id, [CefrLevel level = CefrLevel.a1]) => ReviewItem(
    word: Word(id: id, text: id, translation: 'meaning $id', level: level),
    distractors: const ['never shown'],
  );
  List<String> ids(List<ReviewItem> cards) =>
      cards.map((card) => card.word.id).toList();
  final deck = [
    item('other-level', CefrLevel.b1),
    for (final id in ['a', 'b', 'c', 'c', 'd', 'e', 'f']) item(id),
  ];

  test('initial lesson and all answer choices use only the first three', () {
    final plan = FamiliarWordPlan.build(
      items: deck,
      level: CefrLevel.a1,
      familiarIds: {},
    );
    expect(plan.knownItems, isEmpty);
    expect(plan.nextWords.map((word) => word.id), ['a', 'b', 'c']);
    expect(ids(plan.lessonItems), ['a', 'b', 'c']);
    for (final card in plan.lessonItems) {
      expect(
        card.distractors.toSet(),
        {'meaning a', 'meaning b', 'meaning c'}..remove(card.word.translation),
      );
    }
  });

  test(
    'answers from previous versions are known and stale IDs are ignored',
    () {
      final plan = FamiliarWordPlan.build(
        items: deck,
        level: CefrLevel.a1,
        familiarIds: {'b', 'removed'},
        reviewedIds: ['a', 'other-level', 'a'],
      );
      expect(ids(plan.knownItems), ['a', 'b']);
      expect(plan.knownItems.first.distractors, ['meaning b']);
      expect(ids(plan.lessonItems), ['c', 'd', 'e']);
      expect(plan.nextWords.map((word) => word.id), ['c', 'd', 'e']);
    },
  );

  test('last lesson fills spare game choices only with familiar words', () {
    final plan = FamiliarWordPlan.build(
      items: deck,
      level: CefrLevel.a1,
      familiarIds: {'a', 'b', 'c', 'd', 'e'},
    );
    expect(plan.nextWords.map((word) => word.id), ['f']);
    expect(ids(plan.lessonItems), ['f', 'a', 'b']);
    final complete = FamiliarWordPlan.build(
      items: deck,
      level: CefrLevel.a1,
      familiarIds: ids(deck),
    );
    expect(complete.lessonItems, isEmpty);
    expect(complete.nextWords, isEmpty);
  });
}
