import 'package:arcadelingo/domain/ports/word_speech.dart';
import 'package:arcadelingo/domain/review/review_contract.dart';
import 'package:arcadelingo/domain/review/study_course.dart';
import 'package:arcadelingo/features/learning/arcade_lesson_screen.dart';
import 'package:arcadelingo/ui/word_pronunciation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _open(
  WidgetTester tester,
  List<Word> words, {
  bool phrases = false,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      home: ArcadeLessonScreen(
        words: words,
        course: const StudyCourse(
          id: 'ru-fr',
          studyLanguage: 'fr',
          translationLanguage: 'ru',
        ),
        level: CefrLevel.a1,
        startWithRecall: true,
        phrases: phrases,
        speech: const NoopWordSpeech(),
        onComplete: () {},
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('An alias or its other sense cannot appear as a wrong answer', (
    tester,
  ) async {
    await _open(tester, const [
      Word(id: '1', text: 'clé', translation: 'ключ; ключик'),
      Word(id: '2', text: 'clef', translation: 'тональность'),
      Word(id: '3', text: 'clef', translation: 'ключ'),
    ]);
    expect(find.widgetWithText(OutlinedButton, 'clef'), findsNothing);
  });

  testWidgets('Similar whole phrases keep distinct meanings around commas', (
    tester,
  ) async {
    const orders = [
      Word(
        id: '1',
        text: 'Un café, sans sucre.',
        translation: 'Кофе, без сахара.',
      ),
      Word(
        id: '2',
        text: 'Un café, sans lait.',
        translation: 'Кофе, без молока.',
      ),
    ];
    await _open(tester, orders, phrases: true);
    expect(
      find.widgetWithText(OutlinedButton, 'Un café, sans lait.'),
      findsOneWidget,
    );
  });

  testWidgets(
    'A correct retry still lets the player hear both words in the pair',
    (tester) async {
      await _open(tester, const [
        Word(id: '1', text: 'clé', translation: 'ключ'),
        Word(id: '2', text: 'nuage', translation: 'облако'),
      ]);
      await tester.tap(find.widgetWithText(OutlinedButton, 'clé'));
      await tester.pumpAndSettle();
      expect(
        tester
            .widgetList<WordPronunciation>(find.byType(WordPronunciation))
            .map((voice) => voice.text),
        ['clé', 'nuage'],
      );
    },
  );
}
