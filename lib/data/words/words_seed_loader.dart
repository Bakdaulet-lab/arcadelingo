/// Загрузка сида слов из бандла приложения.
///
/// Читает словари и объединяет карточки каждого курса в памяти.
/// Отсутствие ассета — `FlutterError` из `loadString`: это дефект сборки
/// (файл не зарегистрирован в `pubspec.yaml`), а не битые данные, и в
/// [Failure] он не заворачивается.
library;

import 'dart:convert';

import 'package:arcadelingo/data/words/words_seed_codec.dart';
import 'package:arcadelingo/domain/core/result.dart';
import 'package:arcadelingo/domain/review/review_contract.dart';
import 'package:arcadelingo/domain/review/study_course.dart';
import 'package:flutter/services.dart';

/// Пути ассетов, зарегистрированные в `pubspec.yaml`.
const String wordsSeedAssetPath = 'assets/words_seed.json';
const String wordsC1AssetPath = 'assets/words_c1.json';
const String wordsC2AssetPath = 'assets/words_c2.json';
const String wordsSpanishA1AssetPath = 'assets/words_es_a1.json';
const String wordsSpanishA2AssetPath = 'assets/words_es_a2.json';
const String wordsSpanishB1AssetPath = 'assets/words_es_b1.json';
const String wordsSpanishB2AssetPath = 'assets/words_es_b2.json';
const String wordsSpanishC1AssetPath = 'assets/words_es_c1.json';
const String wordsSpanishA1FromEnglishAssetPath = 'assets/words_es_a1_en.json';
const String wordsSpanishA2FromEnglishAssetPath = 'assets/words_es_a2_en.json';
const String wordsSpanishB1FromEnglishAssetPath = 'assets/words_es_b1_en.json';
const String wordsSpanishB2FromEnglishAssetPath = 'assets/words_es_b2_en.json';
const String wordsSpanishC1FromEnglishAssetPath = 'assets/words_es_c1_en.json';
const String wordsEnglishA1FromSpanishAssetPath = 'assets/words_en_a1_es.json';

/// Сид из [bundle] (по умолчанию [rootBundle]) → единицы показа.
///
/// [bundle] подменяется в тестах и при смене источника контента (Трек К5).
Future<Result<List<ReviewItem>>> loadWordsSeed({AssetBundle? bundle}) async {
  final assets = bundle ?? rootBundle;
  final base = parseWordsSeed(await assets.loadString(wordsSeedAssetPath));
  if (base is! Ok<List<ReviewItem>>) return base;

  final items = [...base.value];
  final ids = {for (final item in base.value) item.word.id};
  for (final (path, level) in const [
    (wordsC1AssetPath, CefrLevel.c1),
    (wordsC2AssetPath, CefrLevel.c2),
  ]) {
    switch (parseWordsSeed(await assets.loadString(path))) {
      case Ok(:final value):
        for (final item in value) {
          final word = item.word;
          if (word.level != level) {
            return Err(
              Failure(
                '$path: уровень слова «${word.id}» не ${level.name.toUpperCase()}',
              ),
            );
          }
          if (!ids.add(word.id)) {
            return Err(Failure('$path: повторяется id слова «${word.id}»'));
          }
        }
        items.addAll(value);
      case Err(:final failure):
        return Err(Failure('$path: ${failure.message}'));
    }
  }

  return Ok(items);
}

Future<Result<List<ReviewItem>>> loadSpanishSeed({AssetBundle? bundle}) {
  const sources = [
    (wordsSpanishA1AssetPath, CefrLevel.a1),
    (wordsSpanishA2AssetPath, CefrLevel.a2),
    (wordsSpanishB1AssetPath, CefrLevel.b1),
    (wordsSpanishB2AssetPath, CefrLevel.b2),
    (wordsSpanishC1AssetPath, CefrLevel.c1),
  ];
  return _loadLeveledSeed(sources, bundle);
}

Future<Result<List<ReviewItem>>> loadEnglishA1FromSpanishSeed({
  AssetBundle? bundle,
}) => _loadLevelSeed(wordsEnglishA1FromSpanishAssetPath, CefrLevel.a1, bundle);

Future<Result<List<ReviewItem>>> loadSpanishFromEnglishSeed({
  AssetBundle? bundle,
}) {
  const sources = [
    (wordsSpanishA1FromEnglishAssetPath, CefrLevel.a1),
    (wordsSpanishA2FromEnglishAssetPath, CefrLevel.a2),
    (wordsSpanishB1FromEnglishAssetPath, CefrLevel.b1),
    (wordsSpanishB2FromEnglishAssetPath, CefrLevel.b2),
    (wordsSpanishC1FromEnglishAssetPath, CefrLevel.c1),
  ];
  return _loadLeveledSeed(sources, bundle);
}

Future<Result<List<ReviewItem>>> loadKazakhSeed(
  StudyCourse course, {
  AssetBundle? bundle,
}) async {
  final study = course.studyLanguage;
  if (!StudyCourse.kazakhCourses.any(
    (entry) =>
        entry.id == course.id &&
        entry.studyLanguage == study &&
        entry.translationLanguage == course.translationLanguage,
  )) {
    return Err(Failure('Неизвестное направление с казахского: ${course.id}'));
  }
  final sources = [
    for (final level in CefrLevel.values)
      if (level != CefrLevel.c2)
        ('assets/words_kk_$study/${level.name}.json', level),
  ];
  return _loadLeveledSeed(sources, bundle);
}

Future<Result<List<ReviewItem>>> loadGermanSeed(
  StudyCourse course, {
  AssetBundle? bundle,
}) => _loadTargetLanguageSeed(course, StudyCourse.germanCourses, bundle);

Future<Result<List<ReviewItem>>> loadMultilingualSeed(
  StudyCourse course, {
  AssetBundle? bundle,
}) => _loadTargetLanguageSeed(course, StudyCourse.multilingualCourses, bundle);

/// The ten A1 decks share independently edited translations of the same concepts.
Future<Result<List<ReviewItem>>> loadTurkishSourceSeed(
  StudyCourse course, {
  AssetBundle? bundle,
}) async {
  final study = course.studyLanguage;
  if (course.id != 'tr-$study' ||
      course.translationLanguage != 'tr' ||
      !StudyCourse.turkishSourceLanguages.contains(study)) {
    return Err(Failure('Неизвестное направление с турецкого: ${course.id}'));
  }
  final source = await (bundle ?? rootBundle).loadString(
    'assets/words_from_turkish_a1.tsv',
  );
  final lines = const LineSplitter().convert(source);
  if (lines.isEmpty) return const Err(Failure('Пустой словарь с турецкого'));
  final columns = lines.first.split('\t');
  final wordColumn = columns.indexOf(study);
  final articleColumn = columns.indexOf('${study}_article');
  final reading = switch (study) {
    'ja' => 'kana',
    'zh' => 'pinyin',
    _ => '',
  };
  final readingColumn = columns.indexOf(reading);
  final textColumn = columns.indexOf('tr');
  if (wordColumn < 0 ||
      textColumn < 0 ||
      columns.take(3).join('/') != 'topic/type/id') {
    return const Err(Failure('Неполный заголовок словаря с турецкого'));
  }

  final topics = <String, List<Word>>{};
  final ids = <String>{};
  final translations = <String>{};
  final headwords = <String>{};
  for (final line in lines.skip(1)) {
    final cells = line.split('\t').map((text) => text.trim()).toList();
    if (cells.length != columns.length ||
        cells.take(3).any((value) => value.isEmpty) ||
        cells[textColumn].isEmpty ||
        cells[wordColumn].isEmpty) {
      return Err(Failure('Неполная карточка курса ${course.id}'));
    }
    String? optional(int column) =>
        column < 0 || cells[column].isEmpty ? null : cells[column];
    final word = Word(
      id: '${study}_tr_a1_${cells[2]}',
      text: cells[wordColumn],
      translation: cells[textColumn],
      partOfSpeech: cells[1],
      article: optional(articleColumn),
      reading: optional(readingColumn),
    );
    if (!ids.add(word.id) ||
        !headwords.add(word.text) ||
        !translations.add(word.translation)) {
      return Err(Failure('Повторная карточка ${word.id} в курсе ${course.id}'));
    }
    topics.putIfAbsent(cells[0], () => []).add(word);
  }
  if (topics.isEmpty || topics.values.any((words) => words.length < 4)) {
    return Err(Failure('В курсе ${course.id} мало вариантов для вопроса'));
  }
  return Ok([
    for (final words in topics.values)
      for (final (i, word) in words.indexed)
        ReviewItem(
          word: word,
          distractors: [
            for (var offset = 1; offset <= 3; offset++)
              words[(i + offset) % words.length].translation,
          ],
        ),
  ]);
}

Future<Result<List<ReviewItem>>> _loadTargetLanguageSeed(
  StudyCourse course,
  List<StudyCourse> available,
  AssetBundle? bundle,
) async {
  final study = course.studyLanguage;
  final bridge = course.translationLanguage;
  if (!available.any(
    (entry) =>
        entry.id == course.id &&
        entry.studyLanguage == study &&
        entry.translationLanguage == bridge,
  )) {
    return Err(Failure('Неизвестный курс: ${course.id}'));
  }
  final sources = [
    for (final level in CefrLevel.values)
      if (level != CefrLevel.c2)
        ('assets/words_${study}_$bridge/${level.name}.json', level),
  ];
  return _loadLeveledSeed(sources, bundle);
}

Future<Result<List<ReviewItem>>> _loadLeveledSeed(
  List<(String, CefrLevel)> sources,
  AssetBundle? bundle,
) async {
  final ids = <String>{};
  final items = <ReviewItem>[];
  for (final (path, level) in sources) {
    final loaded = await _loadLevelSeed(path, level, bundle);
    if (loaded is! Ok<List<ReviewItem>>) return loaded;
    for (final item in loaded.value) {
      if (!ids.add(item.word.id)) {
        return Err(Failure('$path: повторяется id «${item.word.id}»'));
      }
      items.add(item);
    }
  }
  return Ok(items);
}

Future<Result<List<ReviewItem>>> _loadLevelSeed(
  String path,
  CefrLevel level,
  AssetBundle? bundle,
) async {
  final source = await (bundle ?? rootBundle).loadString(path);
  final name = path.split('/').last;
  return switch (parseWordsSeed(source)) {
    Ok(:final value)
        when value.isNotEmpty &&
            value.every((item) => item.word.level == level) =>
      Ok(value),
    Ok() => Err(
      Failure('$name: ожидаются карточки ${level.name.toUpperCase()}'),
    ),
    Err(:final failure) => Err(Failure('$name: ${failure.message}')),
  };
}
