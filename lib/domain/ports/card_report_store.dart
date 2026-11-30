import '../review/review_contract.dart';

/// Evidence as it appeared during play, even if the dictionary changes later.
class CardReport {
  CardReport({
    required this.courseId,
    required this.level,
    required this.gameId,
    required this.wordId,
    required this.wordText,
    required this.translation,
    required Iterable<String> choices,
    required this.createdAt,
    this.selectedAnswer,
    String? suggestedMeaning,
  }) : choices = List.unmodifiable(choices),
       suggestedMeaning = _optionalMeaning(suggestedMeaning);

  final String courseId;
  final CefrLevel level;
  final String gameId;
  final String wordId;
  final String wordText;
  final String translation;
  final List<String> choices;
  final DateTime createdAt;
  final String? selectedAnswer;
  final String? suggestedMeaning;

  static String? _optionalMeaning(String? text) {
    final trimmed = text?.trim();
    return trimmed == null || trimmed.isEmpty ? null : trimmed;
  }

  CardReport withSuggestion(String? value) => CardReport(
    courseId: courseId,
    level: level,
    gameId: gameId,
    wordId: wordId,
    wordText: wordText,
    translation: translation,
    choices: choices,
    createdAt: createdAt,
    selectedAnswer: selectedAnswer,
    suggestedMeaning: value,
  );

  bool sameQuestion(CardReport other) {
    if (courseId != other.courseId ||
        level != other.level ||
        gameId != other.gameId ||
        wordId != other.wordId ||
        wordText != other.wordText ||
        translation != other.translation ||
        selectedAnswer != other.selectedAnswer ||
        choices.length != other.choices.length) {
      return false;
    }
    for (var i = 0; i < choices.length; i++) {
      if (choices[i] != other.choices[i]) return false;
    }
    return true;
  }
}

/// Saved reports for one course. Duplicate submissions are idempotent.
abstract interface class CardReportStore {
  List<CardReport> load(CefrLevel level);
  Future<bool> save(CardReport report);
}
