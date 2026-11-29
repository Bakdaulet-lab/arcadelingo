import 'package:arcadelingo/app/course_picker.dart';
import 'package:arcadelingo/domain/review/review_contract.dart';
import 'package:arcadelingo/domain/review/study_course.dart';
import 'package:arcadelingo/ui/app_strings.dart';
import 'package:arcadelingo/ui/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

const _current = StudyCourse.spanishFromRussian;
const _recent = StudyCourse.germanFromKazakh;
const _courses = [_current, _recent, StudyCourse.englishFromSpanish];

Future<void> _open(
  WidgetTester tester, {
  String locale = 'ru',
  ValueChanged<StudyCourse>? onReadLevels,
  required ValueChanged<({StudyCourse course, CefrLevel level})?> receive,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(320, 570);
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: wordarcadeTheme(),
      locale: Locale(locale),
      supportedLocales: const [
        Locale('ru'),
        Locale('en'),
        Locale('es'),
        Locale('kk'),
      ],
      localizationsDelegates: const [
        AppStrings.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      home: Scaffold(
        body: Builder(
          builder:
              (c) => TextButton(
                onPressed:
                    () async => receive(
                      await showCoursePicker(
                        c,
                        current: _current,
                        currentLevel: CefrLevel.b1,
                        courses: _courses,
                        recentIds: [
                          _current.id,
                          'obsolete',
                          _recent.id,
                          _recent.id,
                        ],
                        levelsFor: (course) {
                          onReadLevels?.call(course);
                          return course.id == 'es-en'
                              ? [CefrLevel.a1]
                              : [CefrLevel.a1, CefrLevel.b1];
                        },
                        lastLevelFor:
                            (course) =>
                                course.id == _recent.id ? CefrLevel.b1 : null,
                      ),
                    ),
                child: const Text('Open'),
              ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('Open'));
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, String key) async {
  final finder = find.byKey(ValueKey(key)).hitTestable();
  if (finder.evaluate().isEmpty) {
    await tester.ensureVisible(find.byKey(ValueKey(key)).last);
  }
  await tester.tap(find.byKey(ValueKey(key)).hitTestable().last);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('system Back from the catalogue returns to recent courses', (
    tester,
  ) async {
    var closed = false;
    await _open(tester, receive: (_) => closed = true);
    await _tap(tester, 'course.add');
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(closed, isFalse);
    expect(find.byKey(const ValueKey('course.add')), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(closed, isTrue);
  });
  testWidgets('a picker reads each deck at most once', (tester) async {
    final reads = <String>[];
    await _open(
      tester,
      receive: (_) {},
      onReadLevels: (course) => reads.add(course.id),
    );
    expect(reads, isNot(contains('es-en')));
    await _tap(tester, 'course.add');
    await _tap(tester, 'course.ru-es');
    await _tap(tester, 'course.level.b1');
    expect(reads, unorderedEquals(_courses.map((c) => c.id)));
  });
  for (final language in ['ru', 'en', 'es', 'kk']) {
    testWidgets('recent course has its last level in $language', (
      tester,
    ) async {
      ({StudyCourse course, CefrLevel level})? result;
      await _open(tester, locale: language, receive: (pair) => result = pair);
      expect(find.byKey(const ValueKey('course.kk-de')), findsOneWidget);
      expect(find.byKey(const ValueKey('course.es-en')), findsNothing);
      await _tap(tester, 'course.kk-de');
      expect(result?.course.id, 'kk-de');
      expect(result?.level, CefrLevel.b1);
    });
  }

  testWidgets(
    'a narrow picker filters directions, clears obsolete choices and limits levels',
    (tester) async {
      ({StudyCourse course, CefrLevel level})? result;
      await _open(tester, receive: (pair) => result = pair);
      await _tap(tester, 'course.add');
      await _tap(tester, 'course.ru-es');
      expect(find.byKey(const ValueKey('course.level.b1')), findsOneWidget);
      await _tap(tester, 'course.source');
      await _tap(tester, 'course.source.es');
      expect(find.byKey(const ValueKey('course.ru-es')), findsNothing);
      expect(find.byKey(const ValueKey('course.level.b1')), findsNothing);
      final search = find.byKey(const ValueKey('course.search'));
      await tester.enterText(search, 'яяяя');
      await tester.pump();
      expect(find.byKey(const ValueKey('course.es-en')), findsNothing);
      await tester.enterText(search, 'Англ');
      await tester.pump();
      await _tap(tester, 'course.es-en');
      expect(find.byKey(const ValueKey('course.level.b1')), findsNothing);
      await _tap(tester, 'course.level.a1');
      await _tap(tester, 'course.apply');
      expect(result?.course.id, 'es-en');
      expect(result?.level, CefrLevel.a1);
      expect(tester.takeException(), isNull);
    },
  );
}
