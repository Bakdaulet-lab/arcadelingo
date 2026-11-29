import 'dart:async';

import 'package:arcadelingo/domain/ports/word_speech.dart';
import 'package:arcadelingo/domain/review/review_contract.dart';
import 'package:arcadelingo/domain/review/study_course.dart';
import 'package:arcadelingo/features/learning/arcade_lesson_screen.dart';
import 'package:arcadelingo/ui/word_pronunciation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _Voice implements WordSpeech {
  final words = <String>[];
  final playing = <Completer<SpeechResult>>[];
  int stops = 0;

  @override
  Future<SpeechResult> speak(String text) {
    words.add(text);
    final result = Completer<SpeechResult>();
    playing.add(result);
    return result.future;
  }

  // The device may deliver a stale completion even after being stopped.
  @override
  Future<void> stop() async {
    stops++;
  }
}

Future<_Voice> _open(WidgetTester tester) async {
  final voice = _Voice();
  await tester.pumpWidget(
    MaterialApp(
      home: Builder(
        builder:
            (context) => TextButton(
              onPressed:
                  () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder:
                          (_) => ArcadeLessonScreen(
                            words: const [
                              Word(
                                id: 'key',
                                text: 'llave',
                                translation: 'ключ',
                              ),
                              Word(
                                id: 'cloud',
                                text: 'nube',
                                translation: 'облако',
                              ),
                            ],
                            course: StudyCourse.spanishFromRussian,
                            level: CefrLevel.a1,
                            startWithRecall: true,
                            autoSpeak: false,
                            speech: voice,
                            onComplete: () {},
                          ),
                    ),
                  ),
              child: const Text('open'),
            ),
      ),
    ),
  );
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
  return voice;
}

Future<void> _play(WidgetTester tester) async {
  await tester.tap(find.text('Послушать оба слова'));
  await tester.pump();
}

void main() {
  testWidgets(
    'A replay replaces the pair in flight; the second waits for the first',
    (tester) async {
      final voice = await _open(tester);
      await _play(tester);
      expect(voice.words, ['llave']);
      await _play(tester);
      voice.playing[0].complete(SpeechResult.completed);
      await tester.pump();
      expect(voice.words, ['llave', 'llave']);
      voice.playing[1].complete(SpeechResult.completed);
      await tester.pump();
      expect(voice.words, ['llave', 'llave', 'nube']);
      voice.playing[2].complete(SpeechResult.unavailable);
      await tester.pump();
      expect(find.byKey(WordPronunciation.messageKey), findsOneWidget);
      await tester.tap(find.widgetWithText(OutlinedButton, 'llave'));
      await tester.pumpAndSettle();
      expect(find.byKey(ArcadeLessonKeys.finish), findsOneWidget);
    },
  );

  for (final interrupt in ['answer', 'back', 'background']) {
    testWidgets(
      'A late first completion after $interrupt never starts the second word',
      (tester) async {
        final voice = await _open(tester);
        await _play(tester);
        expect(voice.words, ['llave']);
        final stops = voice.stops;
        switch (interrupt) {
          case 'answer':
            await tester.tap(find.widgetWithText(OutlinedButton, 'nube'));
          case 'back':
            await tester.pageBack();
          case 'background':
            tester.binding.handleAppLifecycleStateChanged(
              AppLifecycleState.paused,
            );
            addTearDown(
              () => tester.binding.handleAppLifecycleStateChanged(
                AppLifecycleState.resumed,
              ),
            );
        }
        await tester.pump();
        expect(voice.stops, greaterThan(stops));
        voice.playing.first.complete(SpeechResult.completed);
        await tester.pumpAndSettle();
        expect(voice.words, ['llave']);
      },
    );
  }
}
