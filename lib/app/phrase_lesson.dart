import 'package:arcadelingo/domain/ports/familiar_material_store.dart';
import 'package:arcadelingo/domain/ports/word_speech.dart';
import 'package:arcadelingo/domain/review/review_contract.dart';
import 'package:arcadelingo/domain/review/study_course.dart';
import 'package:arcadelingo/features/learning/arcade_lesson_screen.dart';
import 'package:arcadelingo/ui/app_strings.dart';
import 'package:flutter/material.dart';

/// Selects the actual tickets that the player will receive after the lesson.
/// Returning to the arcade partway through a lesson leaves the set untouched.
Future<List<T>?> preparePhraseGame<T>({
  required BuildContext context,
  required StudyCourse course,
  required CefrLevel level,
  required String gameId,
  required String title,
  required List<T> orders,
  required String Function(T) phrase,
  required String Function(T) translation,
  required int roundSize,
  required FamiliarMaterialStore material,
  required WordSpeech speech,
  required bool autoSpeak,
}) async {
  if (orders.isEmpty) return null;
  final navigator = Navigator.of(context);
  final s = context.strings;
  String id(T order) =>
      'phrase.${course.id}.${level.name}.$gameId.${phrase(order)}';
  final known = material.load(level);
  final familiar =
      orders
          .where((order) => known.contains(id(order)))
          .take(roundSize)
          .toList();
  final fresh =
      orders.where((order) => !known.contains(id(order))).take(3).toList();
  if (fresh.isEmpty) return familiar;
  if (familiar.isNotEmpty) {
    final learn = await showDialog<bool>(
      context: context,
      builder:
          (context) => AlertDialog(
            title: Text(title),
            actions: [
              TextButton(
                key: const Key('phrase.learn-more'),
                onPressed: () => Navigator.of(context).pop(true),
                child: Text(s.learnMore(fresh.length)),
              ),
              FilledButton(
                key: const Key('phrase.play-familiar'),
                onPressed: () => Navigator.of(context).pop(false),
                child: Text(s.playFamiliar(phrases: true)),
              ),
            ],
          ),
    );
    if (!context.mounted || learn == null) return null;
    if (!learn) return familiar;
  }
  final completed = await navigator.push<bool>(
    MaterialPageRoute(
      builder:
          (context) => ArcadeLessonScreen(
            words: [
              for (final order in fresh)
                Word(
                  id: id(order),
                  text: phrase(order),
                  translation: translation(order),
                  level: level,
                ),
            ],
            course: course,
            level: level,
            speech: speech,
            autoSpeak: autoSpeak,
            phrases: true,
            onComplete: () => Navigator.of(context).pop(true),
          ),
    ),
  );
  if (completed != true || !context.mounted) return null;
  if (!await material.introduce(level, fresh.map(id))) {
    if (context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(s.lessonSaveFailed)));
    }
    return null;
  }
  return [...fresh, ...familiar].take(3).toList();
}
