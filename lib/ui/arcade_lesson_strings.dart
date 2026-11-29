part of 'app_strings.dart';

extension ArcadeLessonStrings on AppStrings {
  String get lessonListenBoth => _text(
    en: 'Listen to both words',
    ru: 'Послушать оба слова',
    es: 'Escuchar las dos palabras',
    kk: 'Екі сөзді де тыңдау',
  );

  String lessonTitle({bool phrases = false}) => _text(
    en: phrases ? 'Phrases before play' : 'Words before play',
    ru: phrases ? 'Фразы перед игрой' : 'Слова перед игрой',
    es: phrases ? 'Frases antes de jugar' : 'Palabras antes de jugar',
    kk: phrases ? 'Ойын алдындағы тіркестер' : 'Ойын алдындағы сөздер',
  );

  String playFamiliar({bool phrases = false}) => _text(
    en: phrases ? 'Play with familiar phrases' : 'Play with familiar words',
    ru: phrases ? 'Играть со знакомыми фразами' : 'Играть со знакомыми',
    es: phrases ? 'Jugar con frases conocidas' : 'Jugar con palabras conocidas',
    kk: phrases ? 'Таныс тіркестермен ойнау' : 'Таныс сөздермен ойнау',
  );

  String learnMore(int count) => _text(
    en: 'Learn $count more',
    ru: 'Выучить ещё $count',
    es: 'Aprender $count más',
    kk: 'Тағы $count үйрену',
  );

  String get lessonSaveFailed => _text(
    en: 'Couldn’t save this lesson. Please try again.',
    ru: 'Не удалось сохранить урок. Попробуй ещё раз.',
    es: 'No se ha podido guardar la lección. Inténtalo de nuevo.',
    kk: 'Сабақ сақталмады. Қайталап көр.',
  );

  String get lessonQuickCheck => _text(
    en: 'Quick check',
    ru: 'Короткая проверка',
    es: 'Repaso rápido',
    kk: 'Қысқа тексеру',
  );

  String lessonFlip({required bool hidden}) =>
      hidden
          ? _text(
            en: 'Show answer',
            ru: 'Показать ответ',
            es: 'Ver respuesta',
            kk: 'Жауапты көрсету',
          )
          : _text(
            en: 'Hide answer',
            ru: 'Скрыть ответ',
            es: 'Ocultar respuesta',
            kk: 'Жауапты жасыру',
          );

  String get lessonCorrectAnswer => _text(
    en: 'Correct answer',
    ru: 'Правильный ответ',
    es: 'Respuesta correcta',
    kk: 'Дұрыс жауап',
  );

  String get lessonCompare => _text(
    en: 'Compare with',
    ru: 'Сравни с этим словом',
    es: 'Compara con',
    kk: 'Осы сөзбен салыстыр',
  );
}
