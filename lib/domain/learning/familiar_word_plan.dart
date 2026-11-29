import '../review/review_contract.dart';
import 'custom_review_items.dart';

class FamiliarWordPlan {
  FamiliarWordPlan._(this._deck, this.level, this._knownIds, this.nextWords);

  /// Existing SRS records are evidence of earlier play, even before the first
  /// version that saved introductions separately. Ignore retired IDs and words
  /// from other levels. The caller supplies exactly one course.
  factory FamiliarWordPlan.build({
    required Iterable<ReviewItem> items,
    required CefrLevel level,
    required Iterable<String> familiarIds,
    Iterable<String> reviewedIds = const [],
  }) {
    final familiar = {...familiarIds, ...reviewedIds};
    final deck = <String, ReviewItem>{};
    final known = <String>[];
    final next = <Word>[];
    for (final item in items) {
      final word = item.word;
      if (word.level != level || deck.containsKey(word.id)) continue;
      deck[word.id] = item;
      if (familiar.contains(word.id)) {
        known.add(word.id);
      } else if (next.length < lessonSize) {
        next.add(word);
      }
    }
    return FamiliarWordPlan._(deck, level, known, List.unmodifiable(next));
  }

  static const lessonSize = 3;
  final CefrLevel level;
  final Map<String, ReviewItem> _deck;
  final List<String> _knownIds;
  final List<Word> nextWords;
  bool get hasKnownWords => _knownIds.isNotEmpty;

  // Only a launched game needs its distractors. Reading the home actions
  // does not build choices for a whole course.
  late final List<ReviewItem> knownItems = _items(_knownIds);
  late final List<ReviewItem> lessonItems =
      nextWords.isEmpty
          ? const []
          : _items([
            for (final word in nextWords) word.id,
            ..._knownIds.take(lessonSize - nextWords.length),
          ]);

  List<ReviewItem> _items(Iterable<String> ids) => List.unmodifiable(
    buildWordSetReviewItems(
      vocabulary: _deck.values.map((item) => item.word),
      wordIds: ids,
      level: level,
      preferredChoices: (word) => _deck[word.id]!.distractors,
    ),
  );
}
