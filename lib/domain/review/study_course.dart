import 'review_contract.dart';

/// Стабильный идентификатор курса и направление словаря.
class StudyCourse {
  const StudyCourse({
    required this.id,
    required this.studyLanguage,
    required this.translationLanguage,
  });

  static const englishFromRussianId = 'ru-en';
  static const englishFromRussian = StudyCourse(
    id: englishFromRussianId,
    studyLanguage: 'en',
    translationLanguage: 'ru',
  );

  static const spanishFromRussian = StudyCourse(
    id: 'ru-es',
    studyLanguage: 'es',
    translationLanguage: 'ru',
  );

  static const englishFromSpanish = StudyCourse(
    id: 'es-en',
    studyLanguage: 'en',
    translationLanguage: 'es',
  );

  static const spanishFromEnglish = StudyCourse(
    id: 'en-es',
    studyLanguage: 'es',
    translationLanguage: 'en',
  );
  static const russianFromKazakh = StudyCourse(
    id: 'kk-ru',
    studyLanguage: 'ru',
    translationLanguage: 'kk',
  );
  static const englishFromKazakh = StudyCourse(
    id: 'kk-en',
    studyLanguage: 'en',
    translationLanguage: 'kk',
  );
  static const spanishFromKazakh = StudyCourse(
    id: 'kk-es',
    studyLanguage: 'es',
    translationLanguage: 'kk',
  );
  static const kazakhCourses = [
    russianFromKazakh,
    englishFromKazakh,
    spanishFromKazakh,
  ];

  static const germanFromRussian = StudyCourse(
    id: 'ru-de',
    studyLanguage: 'de',
    translationLanguage: 'ru',
  );
  static const germanFromEnglish = StudyCourse(
    id: 'en-de',
    studyLanguage: 'de',
    translationLanguage: 'en',
  );
  static const germanFromSpanish = StudyCourse(
    id: 'es-de',
    studyLanguage: 'de',
    translationLanguage: 'es',
  );
  static const germanFromKazakh = StudyCourse(
    id: 'kk-de',
    studyLanguage: 'de',
    translationLanguage: 'kk',
  );
  static const germanCourses = [
    germanFromRussian,
    germanFromEnglish,
    germanFromSpanish,
    germanFromKazakh,
  ];

  static final multilingualCourses = List<StudyCourse>.unmodifiable([
    for (final study in ['fr', 'zh', 'ar', 'ko', 'ja', 'tr'])
      for (final bridge in ['ru', 'en', 'es', 'kk'])
        StudyCourse(
          id: '$bridge-$study',
          studyLanguage: study,
          translationLanguage: bridge,
        ),
  ]);

  static const turkishSourceLanguages = [
    'en',
    'ru',
    'es',
    'kk',
    'de',
    'fr',
    'zh',
    'ar',
    'ko',
    'ja',
  ];

  static final turkishSourceCourses = List<StudyCourse>.unmodifiable([
    for (final study in turkishSourceLanguages)
      StudyCourse(
        id: 'tr-$study',
        studyLanguage: study,
        translationLanguage: 'tr',
      ),
  ]);

  static const languages = [...turkishSourceLanguages, 'tr'];

  static final allCourses = List<StudyCourse>.unmodifiable([
    for (final source in languages)
      for (final study in languages)
        if (source != study)
          StudyCourse(
            id: '$source-$study',
            studyLanguage: study,
            translationLanguage: source,
          ),
  ]);

  static bool isSupported(StudyCourse course) =>
      course.id == '${course.translationLanguage}-${course.studyLanguage}' &&
      course.studyLanguage != course.translationLanguage &&
      languages.contains(course.studyLanguage) &&
      languages.contains(course.translationLanguage);

  static List<CefrLevel> levelsFor(StudyCourse course) => [
    for (final level in CefrLevel.values)
      if (level != CefrLevel.c2 || const {'ru-en', 'tr-en'}.contains(course.id))
        level,
  ];

  final String id;
  final String studyLanguage;
  final String translationLanguage;
}
