import 'dart:convert';

import 'package:arcadelingo/data/words/words_seed_loader.dart';
import 'package:arcadelingo/domain/core/result.dart';
import 'package:arcadelingo/domain/review/review_contract.dart';
import 'package:arcadelingo/domain/review/study_course.dart';
import 'package:arcadelingo/domain/review/word_labels.dart';
import 'package:flutter/services.dart';

/// Opens the selected course and only fills levels that need more cards.
/// The shared translations are decoded once and no other deck is expanded.
class CourseSeedCatalogue {
  CourseSeedCatalogue({AssetBundle? bundle}) : _assets = bundle ?? rootBundle;

  static const cardsPerLevel = 500;

  final AssetBundle _assets;
  final _shared = <CefrLevel, Future<List<_Concept>>>{};

  Future<Result<List<ReviewItem>>> load(StudyCourse course) async {
    if (!StudyCourse.isSupported(course)) {
      return Err(Failure('Неизвестный курс: ${course.id}'));
    }
    final legacy = await _existing(course);
    if (legacy is! Ok<List<ReviewItem>>) return legacy;
    final levels = StudyCourse.levelsFor(course);
    final byLevel = <CefrLevel, List<ReviewItem>>{
      for (final level in levels) level: [],
    };
    final spellings = <String>{};
    for (final item in legacy.value) {
      byLevel[item.word.level]?.add(item);
      spellings.add(_spelling(item.word.text, course));
    }
    try {
      for (final level in levels) {
        final before = byLevel[level]!;
        if (before.length >= cardsPerLevel) continue;
        final ideas = await _shared.putIfAbsent(level, () => _readLevel(level));
        final added = _additionalWords(course, level, before, ideas, spellings);
        if (before.length + added.length < cardsPerLevel) {
          return Err(Failure('Неполный словарь ${course.id} /${level.name}'));
        }
        before.addAll(_withChoices(before, added));
      }
    } on FormatException catch (error) {
      return Err(Failure('Словарь ${course.id}: ${error.message}'));
    }
    return Ok([for (final level in levels) ...byLevel[level]!]);
  }

  Future<Result<List<ReviewItem>>> _existing(StudyCourse course) {
    return switch (course.id) {
      'ru-en' => loadWordsSeed(bundle: _assets),
      'ru-es' => loadSpanishSeed(bundle: _assets),
      'es-en' => loadEnglishA1FromSpanishSeed(bundle: _assets),
      'en-es' => loadSpanishFromEnglishSeed(bundle: _assets),
      _ when course.translationLanguage == 'tr' => loadTurkishSourceSeed(
        course,
        bundle: _assets,
      ),
      _ when StudyCourse.kazakhCourses.any((c) => c.id == course.id) =>
        loadKazakhSeed(course, bundle: _assets),
      _ when StudyCourse.germanCourses.any((c) => c.id == course.id) =>
        loadGermanSeed(course, bundle: _assets),
      _ when StudyCourse.multilingualCourses.any((c) => c.id == course.id) =>
        loadMultilingualSeed(course, bundle: _assets),
      _ => Future.value(const Ok([])),
    };
  }

  Future<List<_Concept>> _readLevel(CefrLevel level) async {
    final raw = jsonDecode(
      await _assets.loadString('assets/world_vocabulary/${level.name}.json'),
    );
    if (raw is! List) throw FormatException('Уровень ${level.name} повреждён');
    return [
      for (final entry in raw)
        if (entry case [
          final String id,
          final String part,
          final Map<String, dynamic> forms,
        ])
          (id: id, part: part, forms: forms)
        else
          throw FormatException('Неполная запись ${level.name}'),
    ];
  }

  List<Word> _additionalWords(
    StudyCourse course,
    CefrLevel level,
    List<ReviewItem> existing,
    List<_Concept> concepts,
    Set<String> spellings,
  ) {
    final meanings = {
      for (final item in existing) normalizedWordLabel(item.word.translation),
    };
    final words = <Word>[];
    for (final concept in concepts) {
      final target = concept.forms[course.studyLanguage];
      final source = concept.forms[course.translationLanguage];
      if (target is! List ||
          source is! List ||
          target.isEmpty ||
          source.isEmpty) {
        continue;
      }
      final text = target.first;
      final translation = source.first;
      if (text is! String ||
          translation is! String ||
          text.isEmpty ||
          translation.isEmpty) {
        throw FormatException('Пустой перевод карточки ${concept.id}');
      }
      final spelling = _spelling(text, course);
      final meaning = normalizedWordLabel(translation);
      if (spellings.contains(spelling) || !meanings.add(meaning)) continue;
      spellings.add(spelling);
      words.add(
        Word(
          id: 'world_${level.name}_${concept.id}',
          text: text,
          translation: translation,
          level: level,
          partOfSpeech: concept.part,
          article: _optional(target, 1),
          reading: _optional(target, 2),
        ),
      );
      if (words.length + existing.length == cardsPerLevel) break;
    }
    return words;
  }
}

typedef _Concept = ({String id, String part, Map<String, dynamic> forms});

String _spelling(String text, StudyCourse course) =>
    normalizedCourseSpelling(text, studyLanguage: course.studyLanguage);

String? _optional(List<dynamic> fields, int index) {
  if (fields.length <= index) return null;
  final value = fields[index];
  if (value is! String) throw const FormatException('Некорректная подсказка');
  return value.isEmpty ? null : value;
}

List<ReviewItem> _withChoices(List<ReviewItem> existing, List<Word> added) {
  final choices = [
    for (final word in [...existing.map((item) => item.word), ...added])
      (word: word, meanings: translationMeanings(word.translation)),
  ];
  final byPart = <String?, List<int>>{};
  for (final (i, choice) in choices.indexed) {
    byPart.putIfAbsent(choice.word.partOfSpeech, () => []).add(i);
  }
  return [
    for (final (i, word) in added.indexed)
      ReviewItem(
        word: word,
        distractors: _distractors(
          i + existing.length,
          choices,
          byPart[word.partOfSpeech]!,
        ),
      ),
  ];
}

List<String> _distractors(
  int index,
  List<({Word word, Set<String> meanings})> choices,
  List<int> preferred,
) {
  final used = {...choices[index].meanings};
  final answers = <String>[];
  void take(int offset, List<int>? candidates) {
    final count = candidates?.length ?? choices.length;
    for (var step = 0; step < count && answers.length < 3; step++) {
      final position = (offset + step) % count;
      final candidate = choices[candidates?[position] ?? position];
      if (candidate.meanings.any(used.contains)) continue;
      used.addAll(candidate.meanings);
      answers.add(candidate.word.translation);
    }
  }

  take(index * 7 + 3, preferred);
  take(index * 7 + 13, null);
  return answers;
}
