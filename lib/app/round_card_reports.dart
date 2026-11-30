import 'package:arcadelingo/app/card_reports_view.dart';
import 'package:arcadelingo/domain/learning/mistake_review_observer.dart';
import 'package:arcadelingo/domain/ports/card_report_store.dart';
import 'package:arcadelingo/domain/review/review_contract.dart';
import 'package:arcadelingo/domain/review/study_course.dart';
import 'package:arcadelingo/domain/session/observed_session.dart';
import 'package:arcadelingo/ui/round_card_report_action.dart';
import 'package:flutter/material.dart';

/// Captures the course at launch. A report uses the same attempt as the
/// mistake review, even when the question returned later in the round.
class RoundCardReports {
  const RoundCardReports({
    required this.course,
    required this.level,
    required this.observer,
    required this.store,
  });

  final StudyCourse course;
  final CefrLevel level;
  final MistakeReviewObserver observer;
  final CardReportStore? store;

  CardReport _question(ReviewEvent event) => CardReport(
    courseId: course.id,
    level: level,
    gameId: event.gameId,
    wordId: event.item.word.id,
    wordText: event.item.word.text,
    translation: event.item.word.translation,
    choices: event.outcome.displayedChoices,
    selectedAnswer: event.outcome.displayedAnswer,
    createdAt: event.at,
  );

  MaterialPageRoute<void> route({required WidgetBuilder builder}) {
    final reports = store;
    if (reports == null) return MaterialPageRoute<void>(builder: builder);
    return MaterialPageRoute<void>(
      builder:
          (context) => RoundCardReportScope(
            action: () {
              final reviewed = observer.reviewed;
              if (reviewed.isEmpty) return null;
              return () => Navigator.of(context).push<void>(
                MaterialPageRoute(
                  builder:
                      (_) => RoundCardReportsScreen(
                        course: course,
                        level: level,
                        store: reports,
                        questions: reviewed.map(_question).toList(),
                      ),
                ),
              );
            },
            child: builder(context),
          ),
    );
  }

  Map<String, Future<void> Function()> mistakeActions(BuildContext context) {
    final reports = store;
    if (reports == null) return const {};
    return {
      for (final event in observer.reviewed)
        if (!event.outcome.correct)
          event.item.word.id:
              () => Navigator.of(context).push<void>(
                MaterialPageRoute(
                  builder:
                      (_) => CardReportForm(
                        course: course,
                        question: _question(event),
                        store: reports,
                      ),
                ),
              ),
    };
  }
}
