@Tags(['peek'])
library;

import 'dart:async';

import 'package:arcadelingo/domain/ports/word_speech.dart';
import 'package:arcadelingo/domain/review/review_contract.dart';
import 'package:arcadelingo/domain/review/study_course.dart';
import 'package:arcadelingo/features/learning/arcade_lesson_screen.dart';
import 'package:arcadelingo/ui/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/bundled_fonts.dart';
import 'peek_harness.dart';

void main() {
  setUpAll(loadBundledFonts);
  for (final brightness in Brightness.values) {
    testWidgets('Before-play cards and recall, ${brightness.name}', (
      tester,
    ) async {
      await pumpPeek(tester, const Scaffold());
      unawaited(
        tester
            .state<NavigatorState>(find.byType(Navigator))
            .push(
              MaterialPageRoute<void>(
                builder:
                    (context) => Theme(
                      data: wordarcadeTheme(
                        brightness: brightness,
                        platform: TargetPlatform.android,
                      ),
                      child: ArcadeLessonScreen(
                        course: StudyCourse.spanishFromRussian,
                        level: CefrLevel.a1,
                        words: const [
                          Word(id: 'llave', text: 'llave', translation: 'ключ'),
                          Word(id: 'nube', text: 'nube', translation: 'облако'),
                          Word(id: 'mesa', text: 'mesa', translation: 'стол'),
                        ],
                        autoSpeak: false,
                        speech: const NoopWordSpeech(),
                        onComplete: () {},
                      ),
                    ),
              ),
            ),
      );
      await tester.pumpAndSettle();
      await peek(tester, 'arcade_lesson_${brightness.name}');
      for (final key in [
        ArcadeLessonKeys.next,
        ArcadeLessonKeys.next,
        ArcadeLessonKeys.check,
      ]) {
        await tester.tap(find.byKey(key));
        await tester.pumpAndSettle();
      }
      await peek(tester, 'arcade_lesson_recall_${brightness.name}');
    });
  }
}
