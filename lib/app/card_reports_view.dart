import 'package:arcadelingo/app/games.dart';
import 'package:arcadelingo/domain/ports/card_report_store.dart';
import 'package:arcadelingo/domain/review/review_contract.dart';
import 'package:arcadelingo/domain/review/study_course.dart';
import 'package:arcadelingo/ui/app_strings.dart';
import 'package:arcadelingo/ui/arcade_page.dart';
import 'package:arcadelingo/ui/arcade_panel.dart';
import 'package:arcadelingo/ui/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

abstract final class CardReportKeys {
  static Key roundItem(int index) => ValueKey('cardReport.round.$index');
  static Key savedItem(int index) => ValueKey('cardReport.saved.$index');
  static const suggestion = Key('cardReport.suggestion');
  static const submit = Key('cardReport.submit');
  static const saved = Key('cardReport.saved');
  static const error = Key('cardReport.error');
  static const copy = Key('cardReport.copy');
}

class RoundCardReportsScreen extends StatelessWidget {
  const RoundCardReportsScreen({
    required this.course,
    required this.level,
    required this.questions,
    required this.store,
    super.key,
  });
  final StudyCourse course;
  final CefrLevel level;
  final List<CardReport> questions;
  final CardReportStore store;

  @override
  Widget build(BuildContext context) => _ReportList(
    course: course,
    level: level,
    store: store,
    questions: questions,
  );
}

class SavedCardReportsScreen extends StatelessWidget {
  const SavedCardReportsScreen({
    required this.course,
    required this.level,
    required this.store,
    super.key,
  });
  final StudyCourse course;
  final CefrLevel level;
  final CardReportStore store;

  @override
  Widget build(BuildContext context) =>
      _ReportList(course: course, level: level, store: store);
}

String _courseLabel(AppStrings s, StudyCourse course, CefrLevel level) =>
    '${s.courseName(course)} · ${level.name.toUpperCase()}';

String _gameLabel(AppStrings s, String id) {
  if (id == 'active_recall') return s.activeRecall;
  return wordarcadeGames
          .where((game) => game.id == id)
          .firstOrNull
          ?.titleFor(s) ??
      id;
}

String _dateLabel(BuildContext context, CardReport report) {
  final time = report.createdAt.toLocal();
  final local = MaterialLocalizations.of(context);
  return '${local.formatMediumDate(time)} · ${local.formatTimeOfDay(TimeOfDay.fromDateTime(time), alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context))}';
}

class _ReportList extends StatefulWidget {
  const _ReportList({
    required this.course,
    required this.level,
    required this.store,
    this.questions,
  });
  final StudyCourse course;
  final CefrLevel level;
  final CardReportStore store;
  final List<CardReport>? questions;
  @override
  State<_ReportList> createState() => _ReportListState();
}

class _ReportListState extends State<_ReportList> {
  Future<void> _open(CardReport question) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder:
            (_) => CardReportForm(
              course: widget.course,
              store: widget.store,
              question: question,
              saved: widget.questions == null,
            ),
      ),
    );
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final s = context.strings;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final queue = widget.questions == null;
    final saved = widget.store.load(widget.level);
    final reports =
        (widget.questions ?? saved)
            .where(
              (r) => r.courseId == widget.course.id && r.level == widget.level,
            )
            .toList();
    return ArcadePage(
      title: queue ? s.savedCardReports : s.checkRoundCard,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
        itemCount: reports.length + 1,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (context, i) {
          if (i == 0) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  _courseLabel(s, widget.course, widget.level),
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: colors.primary,
                  ),
                ),
                if (!queue)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Text(
                      s.chooseCardToReport,
                      style: theme.textTheme.bodyLarge,
                    ),
                  ),
                if (queue && reports.isEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 24),
                    child: ArcadePanel(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(Icons.bookmarks_outlined, color: colors.primary),
                          const SizedBox(height: 12),
                          Text(
                            s.noCardReports,
                            style: theme.textTheme.titleLarge,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            s.noCardReportsHint,
                            style: theme.textTheme.bodyMedium,
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            );
          }
          final report = reports[i - 1];
          final marked = queue || saved.any(report.sameQuestion);
          final radius = BorderRadius.circular(
            theme.brightness == Brightness.light ? 12 : 20,
          );
          return Material(
            color: colors.surfaceContainerLow,
            shape: RoundedRectangleBorder(
              borderRadius: radius,
              side: BorderSide(color: colors.outlineVariant),
            ),
            child: InkWell(
              key:
                  queue
                      ? CardReportKeys.savedItem(i - 1)
                      : CardReportKeys.roundItem(i - 1),
              borderRadius: radius,
              onTap: () => _open(report),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Icon(
                      marked ? Icons.bookmark_rounded : Icons.style_outlined,
                      color: marked ? colors.primary : colors.onSurfaceVariant,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            report.wordText,
                            style: theme.textTheme.titleMedium,
                            textDirection:
                                widget.course.studyLanguage == 'ar'
                                    ? TextDirection.rtl
                                    : null,
                          ),
                          Text(
                            report.translation,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            queue
                                ? '${_gameLabel(s, report.gameId)} · ${_dateLabel(context, report)}'
                                : '${s.yourAnswer} · ${report.selectedAnswer ?? s.reportNoChoice}',
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Icon(
                      Icons.chevron_right_rounded,
                      color: colors.onSurfaceVariant,
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class CardReportForm extends StatefulWidget {
  const CardReportForm({
    required this.course,
    required this.question,
    required this.store,
    this.saved = false,
    super.key,
  });
  final StudyCourse course;
  final CardReport question;
  final CardReportStore store;
  final bool saved;
  @override
  State<CardReportForm> createState() => _CardReportFormState();
}

class _CardReportFormState extends State<CardReportForm> {
  final _suggestion = TextEditingController();
  CardReport? _saved;
  bool _busy = false;
  bool _error = false;

  @override
  void initState() {
    super.initState();
    _saved =
        widget.saved
            ? widget.question
            : widget.store
                .load(widget.question.level)
                .where(widget.question.sameQuestion)
                .firstOrNull;
  }

  @override
  void dispose() {
    _suggestion.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy || _saved != null) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _busy = true;
      _error = false;
    });
    final text = _suggestion.text.trim();
    final report = widget.question.withSuggestion(text.isEmpty ? null : text);
    final success = await widget.store.save(report);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = !success;
      if (success) _saved = report;
    });
  }

  Future<void> _copy(CardReport r) async {
    final s = context.strings;
    final lines = [
      '${_courseLabel(s, widget.course, r.level)} · ${r.courseId}',
      '${_gameLabel(s, r.gameId)} · ${r.gameId}',
      r.createdAt.toUtc().toIso8601String(),
      '${r.wordText} — ${r.translation}',
      'ID · ${r.wordId}',
      if (r.choices.isNotEmpty) ...[
        s.reportChoices,
        ...r.choices.map((c) => '• $c'),
      ],
      '${s.yourAnswer} · ${r.selectedAnswer ?? s.reportNoChoice}',
      if (r.suggestedMeaning != null)
        '${s.reportSuggestion} · ${r.suggestedMeaning}',
    ];
    final messenger = ScaffoldMessenger.of(context);
    try {
      await Clipboard.setData(ClipboardData(text: lines.join('\n')));
      if (mounted) {
        messenger.showSnackBar(SnackBar(content: Text(s.cardReportCopied)));
      }
    } on PlatformException {
      if (mounted) {
        messenger.showSnackBar(SnackBar(content: Text(s.cardReportCopyError)));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.strings;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final report = _saved ?? widget.question;
    final saved = _saved != null;
    return ArcadePage(
      title: s.twoMeanings,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 28),
        children: [
          Text(
            _courseLabel(s, widget.course, report.level),
            style: theme.textTheme.labelLarge?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 14),
          ArcadePanel(
            accent: colors.primary,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(Icons.style_outlined, color: colors.primary, size: 18),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _gameLabel(s, report.gameId),
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: colors.primary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  report.wordText,
                  textDirection:
                      widget.course.studyLanguage == 'ar'
                          ? TextDirection.rtl
                          : null,
                  style: withWeight(
                    theme.textTheme.headlineMedium!,
                    FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  s.reportCardMeaning,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
                Text(report.translation, style: theme.textTheme.titleLarge),
              ],
            ),
          ),
          if (report.choices.isNotEmpty) ...[
            const SizedBox(height: 20),
            Text(s.reportChoices, style: theme.textTheme.titleSmall),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final choice in report.choices)
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: colors.surfaceContainerLow,
                      border: Border.all(color: colors.outlineVariant),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      child: Text(choice, style: theme.textTheme.bodyMedium),
                    ),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 12),
          Text(
            s.yourAnswer,
            style: theme.textTheme.labelMedium?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
          Text(
            report.selectedAnswer ?? s.reportNoChoice,
            style: theme.textTheme.bodyLarge,
          ),
          const Divider(height: 32),
          if (saved) ...[
            if (report.suggestedMeaning case final String suggestion) ...[
              Text(
                s.reportSuggestion,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
              Text(suggestion, style: theme.textTheme.titleMedium),
              const SizedBox(height: 16),
            ],
            Semantics(
              liveRegion: true,
              child: Row(
                key: CardReportKeys.saved,
                children: [
                  Icon(Icons.bookmark_added_outlined, color: colors.primary),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      s.cardReportSaved,
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: colors.primary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 6),
            Text(s.cardReportLocal, style: theme.textTheme.bodySmall),
            ExpansionTile(
              tilePadding: EdgeInsets.zero,
              title: Text(s.reportDetails, style: theme.textTheme.labelLarge),
              expandedAlignment: Alignment.centerLeft,
              children: [
                SelectableText(
                  '${report.courseId} · ${report.level.name.toUpperCase()}\n${report.gameId} · ${report.wordId}\n${report.createdAt.toUtc().toIso8601String()}',
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              key: CardReportKeys.copy,
              onPressed: () => _copy(report),
              icon: const Icon(Icons.copy_rounded),
              label: Text(s.copyCardReport),
            ),
          ] else ...[
            TextField(
              key: CardReportKeys.suggestion,
              controller: _suggestion,
              readOnly: _busy,
              minLines: 1,
              maxLines: 3,
              decoration: InputDecoration(
                labelText: s.reportSuggestionField,
                border: const OutlineInputBorder(),
              ),
            ),
            if (_error)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Semantics(
                  liveRegion: true,
                  child: Text(
                    s.cardReportSaveError,
                    key: CardReportKeys.error,
                    style: TextStyle(color: colors.error),
                  ),
                ),
              ),
            const SizedBox(height: 16),
            FilledButton.icon(
              key: CardReportKeys.submit,
              onPressed: _busy ? null : _submit,
              icon:
                  _busy
                      ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                      : const Icon(Icons.bookmark_add_outlined),
              label: Text(s.saveCardReport),
            ),
            const SizedBox(height: 8),
            Text(
              s.cardReportLocal,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
