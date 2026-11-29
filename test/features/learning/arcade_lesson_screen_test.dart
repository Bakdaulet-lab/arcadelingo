import 'package:arcadelingo/domain/ports/word_speech.dart';
import 'package:arcadelingo/domain/review/review_contract.dart';
import 'package:arcadelingo/domain/review/study_course.dart';
import 'package:arcadelingo/features/learning/arcade_lesson_screen.dart';
import 'package:arcadelingo/ui/theme.dart';
import 'package:arcadelingo/ui/word_pronunciation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const words = [
  Word(id: 'key', text: 'llave', translation: 'ключ'),
  Word(id: 'cloud', text: 'nube', translation: 'облако'),
  Word(id: 'table', text: 'mesa', translation: 'стол'),
];

class _Voice extends NoopWordSpeech {
  final spoken = <String>[];

  @override
  Future<SpeechResult> speak(String text) async {
    spoken.add(text);
    return SpeechResult.completed;
  }
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Every card precedes the single recall and completion', (
    tester,
  ) async {
    final voice = _Voice();
    var completed = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: wordarcadeTheme(),
        home: ArcadeLessonScreen(
          words: words,
          course: StudyCourse.spanishFromRussian,
          level: CefrLevel.a1,
          speech: voice,
          onComplete: () => completed++,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(voice.spoken, ['llave']);
    expect(find.text('llave'), findsOneWidget);
    expect(find.text('ключ'), findsOneWidget);
    await _tap(tester, find.byKey(ArcadeLessonKeys.flip));
    expect(find.text('llave'), findsNothing);
    expect(find.text('ключ'), findsOneWidget);
    await _tap(tester, find.byKey(WordPronunciation.buttonKey));
    expect(voice.spoken, ['llave', 'llave']);
    await _tap(tester, find.byKey(ArcadeLessonKeys.flip));
    await _tap(tester, find.byKey(ArcadeLessonKeys.next));
    expect(find.text('nube'), findsOneWidget);
    await _tap(tester, find.byKey(ArcadeLessonKeys.next));
    expect(find.text('mesa'), findsOneWidget);
    await _tap(tester, find.byKey(ArcadeLessonKeys.check));
    expect(completed, 0);
    expect(find.text('ключ'), findsOneWidget);
    await _tap(tester, find.byKey(ArcadeLessonKeys.hint));
    expect(find.text('l…'), findsOneWidget);
    await _tap(tester, find.widgetWithText(OutlinedButton, 'nube'));
    expect(find.text('llave'), findsOneWidget);
    expect(find.text('nube'), findsOneWidget);
    expect(find.text('облако'), findsOneWidget);
    expect(completed, 0);
    await _tap(tester, find.byKey(ArcadeLessonKeys.finish));
    await tester.tap(find.byKey(ArcadeLessonKeys.finish));
    await tester.pumpAndSettle();
    expect(completed, 1);
  });

  testWidgets(
    'A remembered pair opens at the question and speaks both answers',
    (tester) async {
      final voice = _Voice();
      await tester.pumpWidget(
        MaterialApp(
          home: ArcadeLessonScreen(
            words: words.take(2).toList(),
            course: StudyCourse.spanishFromRussian,
            level: CefrLevel.a1,
            speech: voice,
            startWithRecall: true,
            completionLabel: 'К результатам',
            onComplete: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(voice.spoken, isEmpty);
      await _tap(tester, find.widgetWithText(OutlinedButton, 'nube'));
      final voices = find.byType(WordPronunciation);
      expect(voices, findsNWidgets(2));
      for (final index in [0, 1]) {
        await _tap(
          tester,
          find.descendant(
            of: voices.at(index),
            matching: find.byKey(WordPronunciation.buttonKey),
          ),
        );
      }
      expect(voice.spoken, ['llave', 'nube']);
      expect(find.text('К результатам'), findsOneWidget);
    },
  );

  testWidgets('A single long phrase works at 320 dp and double font size', (
    tester,
  ) async {
    const phrase = 'Un café con leche, sin azúcar, para llevar, por favor.';
    await tester.binding.setSurfaceSize(const Size(320, 550));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        theme: wordarcadeTheme(brightness: Brightness.light),
        builder:
            (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: const TextScaler.linear(2)),
              child: child!,
            ),
        home: ArcadeLessonScreen(
          words: const [
            Word(
              id: 'coffee',
              text: phrase,
              translation: 'Кофе с молоком, без сахара, с собой, пожалуйста.',
            ),
          ],
          course: StudyCourse.spanishFromRussian,
          level: CefrLevel.a1,
          speech: const NoopWordSpeech(),
          phrases: true,
          onComplete: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    final text = tester.widget<Text>(find.text(phrase));
    expect(text.maxLines, isNull);
    expect(text.softWrap, isNot(false));
    await _tap(tester, find.byKey(ArcadeLessonKeys.check));
    await _tap(tester, find.byKey(ArcadeLessonKeys.choice(0)));
    expect(find.byKey(ArcadeLessonKeys.finish), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
