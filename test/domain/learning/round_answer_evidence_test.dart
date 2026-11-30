import 'dart:math';

import 'package:arcadelingo/domain/learning/mistake_review_observer.dart';
import 'package:arcadelingo/domain/review/review_contract.dart';
import 'package:arcadelingo/domain/session/observed_session.dart';
import 'package:arcadelingo/features/games/claw_machine/claw_machine_run.dart';
import 'package:arcadelingo/features/games/falling_words/falling_words_run.dart';
import 'package:arcadelingo/features/games/ninja_slash/ninja_run.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fake_review_session.dart';

const _light = ReviewItem(
  word: Word(id: 'light', text: 'light', translation: 'свет'),
  distractors: ['лампа', 'тень', 'лёгкий', 'луч'],
);

void main() {
  test('Ninja records only the three labels on that flight in lane order', () {
    final session = FakeReviewSession([_light]);
    final run = NinjaRun(session: session, random: Random(42))..start();
    final labels = List.of(run.options);
    run.slice(1, _answerTime);
    final outcome = session.reports.single.outcome;
    expect(labels, hasLength(3));
    expect(outcome.displayedChoices, labels);
    expect(outcome.displayedAnswer, labels[1]);
  });

  test('a word that timed out keeps its options without claiming a choice', () {
    final session = FakeReviewSession([_light]);
    final run = FallingWordsRun(session: session, random: Random(4))..start();
    final labels = List.of(run.options);
    run.timeout();
    expect(session.reports.single.outcome.displayedChoices, labels);
    expect(session.reports.single.outcome.displayedAnswer, isNull);
  });

  test('claw keeps the selectable letters at the first incorrect grab', () {
    final session = FakeReviewSession([_light]);
    final run = ClawMachineRun(session, Random(29))..advance();
    void correct() => run.grab(
      run.stacks.indexWhere((s) => s.last == run.slots[run.collected]),
      _answerTime,
    );
    correct();
    final available = [for (final s in run.stacks) s.last];
    final index = available.indexWhere((s) => s != run.slots[run.collected]);
    expect(index, greaterThanOrEqualTo(0));
    run.grab(index, _answerTime);
    while (!run.solved) {
      correct();
    }
    final outcome = session.reports.single.outcome;
    expect(outcome.displayedChoices, available);
    expect(outcome.displayedAnswer, available[index]);
    expect(outcome.selectedAnswer, 'L${available[index]}');
  });

  test(
    'round review keeps one concrete attempt per word and skips abandon',
    () {
      const moon = ReviewItem(
        word: Word(id: 'moon', text: 'moon', translation: 'луна'),
      );
      const dark = ReviewItem(
        word: Word(id: 'dark', text: 'dark', translation: 'тьма'),
      );
      const otherLevel = ReviewItem(
        word: Word(
          id: 'beam',
          text: 'beam',
          translation: 'луч',
          level: CefrLevel.b2,
        ),
      );
      final observer = MistakeReviewObserver(level: CefrLevel.a1);
      final now = DateTime.utc(2026, 11, 30);
      final session = ObservedSession(
        inner: FakeReviewSession([
          moon,
          _light,
          _light,
          _light,
          dark,
          otherLevel,
        ]),
        observers: [observer],
        now: () => now,
        gameId: 'test',
        sessionId: 'round',
      );
      void answer(bool right, List<String> labels) {
        session.nextItem();
        session.report(
          ReviewOutcome.untimed(
            correct: right,
            responseTime: _answerTime,
            displayedChoices: labels,
            selectedAnswer: labels.firstOrNull,
          ),
        );
      }

      answer(true, ['луна']);
      answer(true, ['свет', 'луч']);
      final before = observer.reviewed;
      answer(false, ['луч', 'свет']);
      answer(false, ['лёгкий', 'свет']);
      answer(false, []);
      answer(true, ['луч']);
      final reviewed = observer.reviewed;
      expect(reviewed.map((e) => e.item.word.id), ['moon', 'light']);
      expect(before.last.outcome.correct, isTrue);
      expect(reviewed.last.outcome.displayedAnswer, 'луч');
      expect(reviewed.last.outcome.displayedChoices, ['луч', 'свет']);
      expect(reviewed.last.at, now);
      expect(() => reviewed.clear(), throwsUnsupportedError);
    },
  );
}

const _answerTime = Duration(seconds: 1);
