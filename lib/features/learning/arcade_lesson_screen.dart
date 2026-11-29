import 'dart:async';
import 'dart:math';

import 'package:arcadelingo/domain/ports/word_speech.dart';
import 'package:arcadelingo/domain/review/review_contract.dart';
import 'package:arcadelingo/domain/review/study_course.dart';
import 'package:arcadelingo/domain/review/word_labels.dart';
import 'package:arcadelingo/ui/app_strings.dart';
import 'package:arcadelingo/ui/arcade_answer_feedback.dart';
import 'package:arcadelingo/ui/arcade_page.dart';
import 'package:arcadelingo/ui/arcade_panel.dart';
import 'package:arcadelingo/ui/theme.dart';
import 'package:arcadelingo/ui/word_pronunciation.dart';
import 'package:flutter/material.dart';

abstract final class ArcadeLessonKeys {
  static const screen = Key('arcadeLesson.screen');
  static const card = Key('arcadeLesson.card');
  static const flip = Key('arcadeLesson.flip');
  static const next = Key('arcadeLesson.next');
  static const check = Key('arcadeLesson.check');
  static const hint = Key('arcadeLesson.hint');
  static const finish = Key('arcadeLesson.finish');
  static Key choice(int index) => ValueKey('arcadeLesson.choice.$index');
}

/// A short, untimed encounter with the exact material used by the next arcade.
class ArcadeLessonScreen extends StatefulWidget {
  ArcadeLessonScreen({
    required List<Word> words,
    required this.course,
    required this.level,
    required this.speech,
    required this.onComplete,
    this.phrases = false,
    this.startWithRecall = false,
    this.autoSpeak = true,
    this.completionLabel,
    super.key,
  }) : words = List.unmodifiable(words) {
    if (words.isEmpty ||
        words.length > 3 ||
        words.any((w) => w.level != level)) {
      throw ArgumentError.value(
        words,
        'words',
        'Expected 1–3 cards at the selected level',
      );
    }
  }

  final List<Word> words;
  final StudyCourse course;
  final CefrLevel level;
  final WordSpeech speech;
  final VoidCallback onComplete;
  final bool phrases;
  final bool startWithRecall;
  final bool autoSpeak;
  final String? completionLabel;

  @override
  State<ArcadeLessonScreen> createState() => _ArcadeLessonScreenState();
}

class _ArcadeLessonScreenState extends State<ArcadeLessonScreen> {
  int _index = 0;
  bool _hidden = false;
  bool _hint = false;
  bool _leaving = false;
  late bool _recalling = widget.startWithRecall;
  Word? _answer;
  Word get _target => widget.words.first;
  bool get _pairRecall =>
      widget.startWithRecall && widget.words.length == 2 && !widget.phrases;
  late final _choices = _quizChoices();
  final _scroll = ScrollController();

  List<Word> _quizChoices() {
    String spelling(Word word) => normalizedCourseSpelling(
      word.headword,
      studyLanguage: widget.course.studyLanguage,
    );
    Set<String> meanings(Word word) {
      final gloss = normalizedCourseSpelling(
        word.translation,
        studyLanguage: widget.course.translationLanguage,
      );
      // Punctuation separates senses in a glossary, but clauses in an order.
      return widget.phrases ? {gloss} : translationMeanings(gloss);
    }

    final accepted = meanings(_target);
    // Exclude every spelling that has a correct sense, even when its other
    // (incorrect) sense was encountered first.
    final forms = {
      spelling(_target),
      for (final word in widget.words)
        if (meanings(word).any(accepted.contains)) spelling(word),
    };
    return [
      _target,
      for (final word in widget.words.skip(1))
        if (forms.add(spelling(word))) word,
    ]..shuffle(Random());
  }

  void _advance() {
    if (_recalling) return;
    setState(() {
      if (_index == widget.words.length - 1) {
        _recalling = true;
      } else {
        _index++;
        _hidden = false;
      }
    });
    _scroll.jumpTo(0);
  }

  void _respond(Word answer) {
    if (_answer != null) return;
    if (_pairRecall) unawaited(widget.speech.stop());
    setState(() => _answer = answer);
    _scroll.jumpTo(0);
  }

  Future<void> _finish() async {
    if (_leaving || _answer == null) return;
    setState(() => _leaving = true);
    await widget.speech.stop();
    if (mounted && ModalRoute.of(context)?.isCurrent == true) {
      widget.onComplete();
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Widget _voice(Word word, {bool automatic = false}) => WordPronunciation(
    key: ValueKey(word.id),
    text: word.headword,
    speech: widget.speech,
    studyLanguage: widget.course.studyLanguage,
    enabled: !_leaving,
    autoPlay: automatic && widget.autoSpeak,
  );

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final word = widget.words[_index];
    final last = _index == widget.words.length - 1;
    final answer = _answer;
    final reduced = MediaQuery.disableAnimationsOf(context);
    final correct = answer?.id == _target.id;
    final comparison =
        correct && widget.startWithRecall && widget.words.length == 2
            ? widget.words.last
            : (correct ? null : answer);
    final studyDirection =
        widget.course.studyLanguage == 'ar' ? TextDirection.rtl : null;

    return ArcadePage(
      title:
          _recalling
              ? strings.lessonQuickCheck
              : strings.lessonTitle(phrases: widget.phrases),
      child: SingleChildScrollView(
        key: ArcadeLessonKeys.screen,
        controller: _scroll,
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '${strings.courseName(widget.course)} · ${widget.level.name.toUpperCase()}',
              style: theme.textTheme.labelLarge?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 12),
            if (!widget.startWithRecall) ...[
              Row(
                children: [
                  for (int i = 0; i <= widget.words.length; i++) ...[
                    if (i > 0) const SizedBox(width: 5),
                    Expanded(
                      child: Container(
                        height: 4,
                        decoration: BoxDecoration(
                          color:
                              i <= (_recalling ? widget.words.length : _index)
                                  ? colors.primary
                                  : colors.outlineVariant,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 22),
            ],
            if (!_recalling) ...[
              ArcadePanel(
                key: ArcadeLessonKeys.card,
                accent: colors.primary,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.style_outlined,
                              size: 19,
                              color: colors.primary,
                            ),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                strings.languageName(
                                  widget.course.studyLanguage,
                                ),
                                style: theme.textTheme.labelLarge?.copyWith(
                                  color: colors.primary,
                                ),
                              ),
                            ),
                          ],
                        ),
                        Semantics(
                          liveRegion: true,
                          child: Text(
                            '${_index + 1} / ${widget.words.length}',
                            style: theme.textTheme.labelLarge,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    AnimatedSwitcher(
                      duration:
                          reduced
                              ? Duration.zero
                              : const Duration(milliseconds: 160),
                      child: Align(
                        key: ValueKey((word.id, _hidden)),
                        alignment: AlignmentDirectional.centerStart,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (!_hidden) ...[
                              _Headword(word: word, direction: studyDirection),
                              const SizedBox(height: 10),
                            ],
                            Text(
                              word.translation,
                              style:
                                  _hidden
                                      ? theme.textTheme.headlineMedium
                                      : theme.textTheme.titleLarge?.copyWith(
                                        color: colors.onSurfaceVariant,
                                      ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: TextButton.icon(
                        key: ArcadeLessonKeys.flip,
                        onPressed: () => setState(() => _hidden = !_hidden),
                        icon: Icon(
                          _hidden
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                          size: 18,
                        ),
                        label: Text(strings.lessonFlip(hidden: _hidden)),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              _voice(word, automatic: true),
              const SizedBox(height: 12),
              FilledButton.icon(
                key: last ? ArcadeLessonKeys.check : ArcadeLessonKeys.next,
                onPressed: _advance,
                icon: Icon(
                  last
                      ? Icons.psychology_outlined
                      : Icons.arrow_forward_rounded,
                ),
                label: Text(last ? strings.lessonQuickCheck : strings.next),
              ),
            ] else if (answer == null) ...[
              ArcadePanel(
                accent: colors.primary,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      strings.recallPrompt(widget.course.studyLanguage),
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      _target.translation,
                      style: withWeight(
                        theme.textTheme.headlineMedium!,
                        FontWeight.bold,
                      ),
                    ),
                    if (_hint) ...[
                      const SizedBox(height: 16),
                      Semantics(
                        liveRegion: true,
                        child: Text(
                          '${_target.text.trim().characters.take(1)}…',
                          textDirection: studyDirection,
                          style: theme.textTheme.titleLarge?.copyWith(
                            color: colors.primary,
                          ),
                        ),
                      ),
                    ] else
                      TextButton.icon(
                        key: ArcadeLessonKeys.hint,
                        onPressed: () => setState(() => _hint = true),
                        icon: const Icon(
                          Icons.lightbulb_outline_rounded,
                          size: 18,
                        ),
                        label: Text(strings.hint),
                      ),
                  ],
                ),
              ),
              if (_pairRecall) ...[
                const SizedBox(height: 12),
                WordPronunciation(
                  text: _target.headword,
                  secondText: widget.words.last.headword,
                  studyLanguage: widget.course.studyLanguage,
                  speech: widget.speech,
                ),
              ],
              const SizedBox(height: 14),
              for (final (i, choice) in _choices.indexed)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: OutlinedButton(
                    key: ArcadeLessonKeys.choice(i),
                    onPressed: () => _respond(choice),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 50),
                    ),
                    child: Text(
                      _choices.length == 1
                          ? strings.lessonFlip(hidden: true)
                          : choice.headword,
                      textDirection:
                          _choices.length == 1 ? null : studyDirection,
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
            ] else ...[
              ArcadeAnswerFeedback(
                correct: correct,
                child: ArcadePanel(
                  accent: correct ? colors.primary : colors.tertiary,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        correct && _choices.length > 1
                            ? strings.correct
                            : strings.lessonCorrectAnswer,
                        style: theme.textTheme.titleSmall?.copyWith(
                          color: colors.primary,
                        ),
                      ),
                      const SizedBox(height: 12),
                      _Headword(word: _target, direction: studyDirection),
                      const SizedBox(height: 4),
                      Text(
                        _target.translation,
                        style: theme.textTheme.titleMedium,
                      ),
                      const SizedBox(height: 12),
                      _voice(_target),
                      if (comparison != null) ...[
                        const Divider(height: 28),
                        Text(
                          correct ? strings.lessonCompare : strings.yourAnswer,
                          style: theme.textTheme.labelLarge?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          comparison.headword,
                          textDirection: studyDirection,
                          style: theme.textTheme.titleLarge,
                        ),
                        Text(
                          comparison.translation,
                          style: theme.textTheme.bodyLarge,
                        ),
                        const SizedBox(height: 12),
                        _voice(comparison),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 18),
              FilledButton.icon(
                key: ArcadeLessonKeys.finish,
                onPressed: _leaving ? null : _finish,
                icon: const Icon(Icons.arrow_forward_rounded),
                label: Text(widget.completionLabel ?? strings.startGame),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Headword extends StatelessWidget {
  const _Headword({required this.word, required this.direction});
  final Word word;
  final TextDirection? direction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(
            word.headword,
            textDirection: direction,
            style: withWeight(theme.textTheme.headlineMedium!, FontWeight.bold),
          ),
        ),
        if (word.reading case final reading?) ...[
          const SizedBox(height: 4),
          Text(
            reading,
            style: theme.textTheme.titleMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ],
    );
  }
}
