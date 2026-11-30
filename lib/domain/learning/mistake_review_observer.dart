import '../review/review_contract.dart';
import '../session/observed_session.dart';

/// Ошибки одной партии для спокойного разбора после игры.
///
/// Существующая ObservedSession вызывает наблюдателя после принятия ответа.
/// Здесь нет повторного report(), изменения карточек или начисления очков:
/// чтение разбора не становится ещё одной попыткой в истории обучения.
class MistakeReviewObserver implements ReviewObserver {
  MistakeReviewObserver({required this.level});

  final CefrLevel level;
  final List<Word> _mistakes = [];
  final Map<String, ReviewOutcome> _outcomes = {};
  final Map<String, ReviewEvent> _reviewed = {};

  /// One answered question per word, in encounter order, even in endless play.
  /// Prefer the first mistaken attempt when the same word is revisited.
  List<ReviewEvent> get reviewed => List.unmodifiable(_reviewed.values);

  /// Неизменяемый снимок в порядке первых ошибок. Даже если слово затем
  /// отвечено верно, оно остаётся доступным для разбора этого раунда.
  List<Word> get mistakes => List.unmodifiable(_mistakes);

  /// Детали первой ошибки на каждое слово этой партии.
  Map<String, ReviewOutcome> get outcomes => Map.unmodifiable(_outcomes);

  @override
  void onAnswer(ReviewEvent event) {
    final word = event.item.word;
    if (word.level != level) return;
    if (event.outcome.displayedChoices.isNotEmpty) {
      final previous = _reviewed[word.id];
      if (previous == null ||
          (previous.outcome.correct && !event.outcome.correct)) {
        _reviewed[word.id] = event;
      }
    }
    if (event.outcome.correct) return;
    if (_outcomes.containsKey(word.id)) return;
    _outcomes[word.id] = event.outcome;
    _mistakes.add(word);
  }
}
