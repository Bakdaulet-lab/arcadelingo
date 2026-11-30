part of 'app_strings.dart';

extension CardReportStrings on AppStrings {
  String get twoMeanings => _text(
    en: 'This word has two meanings',
    ru: 'Здесь два значения',
    es: 'Hay dos significados',
    kk: 'Екі мағынасы бар',
  );
  String get checkRoundCard => _text(
    en: 'Review a card',
    ru: 'Проверить карточку',
    es: 'Revisar una tarjeta',
    kk: 'Карточканы тексеру',
  );
  String get savedCardReports => _text(
    en: 'Flagged cards',
    ru: 'Спорные карточки',
    es: 'Tarjetas marcadas',
    kk: 'Белгіленген карточкалар',
  );
  String get chooseCardToReport => _text(
    en: 'Choose a word you would translate another way.',
    ru: 'Выбери слово, для которого подходит ещё один перевод.',
    es: 'Elige una palabra que también se pueda traducir de otra forma.',
    kk: 'Басқаша аударуға болатын сөзді таңда.',
  );
  String get reportCardMeaning => _text(
    en: 'Translation on the card',
    ru: 'Перевод на карточке',
    es: 'Traducción de la tarjeta',
    kk: 'Карточкадағы аударма',
  );
  String get reportChoices => _text(
    en: 'Options in the game',
    ru: 'Варианты в игре',
    es: 'Opciones del juego',
    kk: 'Ойындағы нұсқалар',
  );
  String get reportNoChoice => _text(
    en: 'No answer selected',
    ru: 'Ответ не выбран',
    es: 'Sin respuesta',
    kk: 'Жауап таңдалмады',
  );
  String get reportSuggestionField => _text(
    en: 'Another translation (optional)',
    ru: 'Другой перевод (необязательно)',
    es: 'Otra traducción (opcional)',
    kk: 'Басқа аударма (міндетті емес)',
  );
  String get reportSuggestion => _text(
    en: 'Your translation',
    ru: 'Твой перевод',
    es: 'Tu traducción',
    kk: 'Сенің аудармаң',
  );
  String get saveCardReport => _text(
    en: 'Save for review',
    ru: 'Сохранить для проверки',
    es: 'Guardar para revisar',
    kk: 'Тексеруге сақтау',
  );
  String get cardReportSaved => _text(
    en: 'Saved for review',
    ru: 'Сохранено для проверки',
    es: 'Guardada para revisar',
    kk: 'Тексеруге сақталды',
  );
  String get cardReportLocal => _text(
    en: 'You can find this note in Progress on this device.',
    ru: 'Заметку можно найти в разделе «Прогресс» на этом устройстве.',
    es: 'Encontrarás esta nota en Progreso en este dispositivo.',
    kk: 'Жазба осы құрылғыдағы «Ілгерілеу» бөлімінде сақталады.',
  );
  String get cardReportSaveError => _text(
    en: 'Saving failed. Try again.',
    ru: 'Не удалось сохранить. Попробуй ещё раз.',
    es: 'No se pudo guardar. Vuelve a intentarlo.',
    kk: 'Сақтау мүмкін болмады. Қайталап көр.',
  );
  String get noCardReports => _text(
    en: 'No flagged cards yet',
    ru: 'Пока нет спорных карточек',
    es: 'Todavía no hay tarjetas marcadas',
    kk: 'Белгіленген карточкалар әзірге жоқ',
  );
  String get noCardReportsHint => _text(
    en:
        'After a round, choose “Review a card” to save a word and its answer options here.',
    ru:
        'После партии нажми «Проверить карточку», чтобы сохранить здесь слово и варианты ответа.',
    es:
        'Al terminar una partida, pulsa «Revisar una tarjeta» para guardar aquí la palabra y sus opciones.',
    kk:
        'Ойыннан кейін «Карточканы тексеру» түймесін бассаң, сөзді жауап нұсқаларымен бірге осы жерге сақтай аласың.',
  );
  String get copyCardReport => _text(
    en: 'Copy note',
    ru: 'Скопировать заметку',
    es: 'Copiar nota',
    kk: 'Жазбаны көшіру',
  );
  String get reportDetails => _text(
    en: 'Card details',
    ru: 'Данные карточки',
    es: 'Datos de la tarjeta',
    kk: 'Карточка деректері',
  );
  String get cardReportCopied => _text(
    en: 'Note copied',
    ru: 'Заметка скопирована',
    es: 'Nota copiada',
    kk: 'Жазба көшірілді',
  );
  String get cardReportCopyError => _text(
    en: 'Couldn’t copy this note.',
    ru: 'Не удалось скопировать заметку.',
    es: 'No se pudo copiar la nota.',
    kk: 'Жазбаны көшіру мүмкін болмады.',
  );
}
