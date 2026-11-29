import 'package:arcadelingo/domain/learning/familiar_word_plan.dart';
import 'package:arcadelingo/domain/review/review_contract.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'keeps curated alternatives when familiar and varies fallback choices',
    () {
      final items = [
        for (var i = 0; i < 10; i++)
          ReviewItem(
            word: Word(id: '$i', text: 'word $i', translation: 'meaning $i'),
            distractors: i == 2 ? ['unseen', 'meaning 7', 'meaning 4'] : [],
          ),
      ];
      final plan = FamiliarWordPlan.build(
        items: items,
        level: CefrLevel.a1,
        familiarIds: [for (var i = 0; i < 8; i++) '$i'],
      );
      final known = plan.knownItems;
      expect(known[2].distractors.take(2), ['meaning 7', 'meaning 4']);
      expect(known[4].distractors, isNot(equals(known[6].distractors)));
      for (final item in known) {
        expect(item.distractors, hasLength(3));
        expect(item.distractors, isNot(contains(item.word.translation)));
        expect(
          item.distractors,
          everyElement(isIn(known.map((i) => i.word.translation))),
        );
      }
    },
  );
}
