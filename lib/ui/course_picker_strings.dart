part of 'app_strings.dart';

extension CoursePickerStrings on AppStrings {
  String get myCourses => _text(
    en: 'My courses',
    ru: 'Мои курсы',
    es: 'Mis cursos',
    kk: 'Курстарым',
  );
  String get currentCourse => _text(
    en: 'Current course',
    ru: 'Текущий курс',
    es: 'Curso actual',
    kk: 'Қазіргі курс',
  );
  String get recentCourses => _text(
    en: 'Recently played',
    ru: 'Недавно играли',
    es: 'Cursos recientes',
    kk: 'Соңғы курстар',
  );
  String get addCourse => _text(
    en: 'Add a course',
    ru: 'Добавить курс',
    es: 'Añadir un curso',
    kk: 'Курс қосу',
  );
  String get courseSourceLabel =>
      _text(en: 'I speak', ru: 'Я знаю', es: 'Hablo', kk: 'Мен білетін тіл');
  String get courseTargetLabel => _text(
    en: 'I want to learn',
    ru: 'Хочу учить',
    es: 'Quiero aprender',
    kk: 'Үйренгім келетін тіл',
  );
  String get findLanguage => _text(
    en: 'Search languages',
    ru: 'Найти язык',
    es: 'Buscar un idioma',
    kk: 'Тілді іздеу',
  );
  String get languageNotFound => _text(
    en: 'No languages found',
    ru: 'Язык не найден',
    es: 'No se encontraron idiomas',
    kk: 'Тіл табылмады',
  );
  String get applyCourse => _text(
    en: 'Select course',
    ru: 'Выбрать курс',
    es: 'Seleccionar curso',
    kk: 'Курсты таңдау',
  );
  String get pickerLevel =>
      _text(en: 'Level', ru: 'Уровень', es: 'Nivel', kk: 'Деңгей');
}
