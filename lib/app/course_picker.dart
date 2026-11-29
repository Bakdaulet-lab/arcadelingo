import 'package:arcadelingo/domain/review/review_contract.dart';
import 'package:arcadelingo/domain/review/study_course.dart';
import 'package:arcadelingo/ui/app_strings.dart';
import 'package:arcadelingo/ui/language_flag.dart';
import 'package:arcadelingo/ui/theme.dart';
import 'package:flutter/material.dart';

typedef CourseChoice = ({StudyCourse course, CefrLevel level});

Future<CourseChoice?> showCoursePicker(
  BuildContext context, {
  required StudyCourse current,
  required CefrLevel currentLevel,
  required List<StudyCourse> courses,
  required List<String> recentIds,
  required List<CefrLevel> Function(StudyCourse) levelsFor,
  required CefrLevel? Function(StudyCourse) lastLevelFor,
}) => showModalBottomSheet<CourseChoice>(
  context: context,
  useSafeArea: true,
  isScrollControlled: true,
  showDragHandle: true,
  constraints: const BoxConstraints(maxWidth: 480),
  backgroundColor: Theme.of(context).colorScheme.surface,
  builder:
      (_) => _CoursePicker(
        current: current,
        currentLevel: currentLevel,
        courses: courses,
        recentIds: recentIds,
        levelsFor: levelsFor,
        lastLevelFor: lastLevelFor,
      ),
);

class _CoursePicker extends StatefulWidget {
  const _CoursePicker({
    required this.current,
    required this.currentLevel,
    required this.courses,
    required this.recentIds,
    required this.levelsFor,
    required this.lastLevelFor,
  });
  final StudyCourse current;
  final CefrLevel currentLevel;
  final List<StudyCourse> courses;
  final List<String> recentIds;
  final List<CefrLevel> Function(StudyCourse) levelsFor;
  final CefrLevel? Function(StudyCourse) lastLevelFor;

  @override
  State<_CoursePicker> createState() => _CoursePickerState();
}

class _CoursePickerState extends State<_CoursePicker> {
  final _search = TextEditingController();
  final _levels = <String, List<CefrLevel>>{};
  late final _byId = {for (final course in widget.courses) course.id: course};
  List<CefrLevel> _levelsFor(StudyCourse course) =>
      _levels.putIfAbsent(course.id, () => widget.levelsFor(course));
  late final List<StudyCourse> _available = [
    for (final course in widget.courses)
      if (_levelsFor(course).isNotEmpty) course,
  ];
  late final _sources = _available.map((c) => c.translationLanguage).toSet();
  late String _source;
  StudyCourse? _target;
  CefrLevel? _level;
  bool _adding = false;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  CefrLevel _startingLevel(StudyCourse course) {
    final levels = _levelsFor(course);
    final previous =
        course.id == widget.current.id
            ? widget.currentLevel
            : widget.lastLevelFor(course);
    return previous != null && levels.contains(previous)
        ? previous
        : levels.first;
  }

  void _startAdding({StudyCourse? target}) {
    setState(() {
      _adding = true;
      _target = target;
      _source =
          target?.translationLanguage ??
          (_sources.contains(widget.current.translationLanguage)
              ? widget.current.translationLanguage
              : _sources.first);
      _level = target == null ? null : _startingLevel(target);
      _search.clear();
    });
  }

  void _pickTarget(StudyCourse course) {
    FocusScope.of(context).unfocus();
    setState(() {
      _target = course;
      _level = _startingLevel(course);
      _search.clear();
    });
  }

  void _return(StudyCourse course, CefrLevel level) {
    Navigator.pop(context, (course: course, level: level));
  }

  void _backToRecent() {
    FocusScope.of(context).unfocus();
    setState(() => _adding = false);
  }

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    final type = Theme.of(context).textTheme;
    final insets = MediaQuery.viewInsetsOf(context);
    return PopScope<CourseChoice>(
      canPop: !_adding,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _adding) _backToRecent();
      },
      child: Padding(
        padding: EdgeInsets.only(bottom: insets.bottom),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            key: ValueKey(_adding),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    if (_adding) BackButton(onPressed: _backToRecent),
                    Expanded(
                      child: Semantics(
                        header: true,
                        child: Text(
                          _adding ? strings.addCourse : strings.myCourses,
                          style: withWeight(
                            type.headlineSmall!,
                            FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                    CloseButton(onPressed: () => Navigator.pop(context)),
                  ],
                ),
                const SizedBox(height: 12),
                if (_adding) ..._catalogue(context) else ..._home(context),
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _home(BuildContext context) {
    final strings = context.strings;
    final recent = <StudyCourse>[
      for (final id in widget.recentIds.toSet())
        if (id != widget.current.id)
          if (_byId[id] case final course?)
            if (_levelsFor(course).isNotEmpty) course,
    ];
    final current = widget.current;
    final colors = Theme.of(context).colorScheme;
    final type = Theme.of(context).textTheme;
    return [
      Material(
        color: Color.alphaBlend(
          colors.primary.withValues(alpha: .13),
          colors.surface,
        ),
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          key: const ValueKey('course.current'),
          borderRadius: BorderRadius.circular(16),
          onTap:
              !_byId.containsKey(current.id) || _levelsFor(current).isEmpty
                  ? null
                  : () => _startAdding(target: current),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  strings.currentCourse,
                  style: type.labelLarge?.copyWith(color: colors.primary),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 10,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      current.translationLanguage.toUpperCase(),
                      style: withWeight(
                        type.headlineMedium!,
                        FontWeight.bold,
                      ).copyWith(color: colors.primary),
                    ),
                    Icon(
                      Icons.arrow_right_alt_rounded,
                      size: 28,
                      color: colors.primary,
                    ),
                    Text(
                      current.studyLanguage.toUpperCase(),
                      style: withWeight(
                        type.headlineMedium!,
                        FontWeight.bold,
                      ).copyWith(color: colors.primary),
                    ),
                    DecoratedBox(
                      decoration: BoxDecoration(
                        color: colors.primary,
                        borderRadius: BorderRadius.circular(7),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        child: Text(
                          widget.currentLevel.name.toUpperCase(),
                          style: type.labelLarge?.copyWith(
                            color: colors.onPrimary,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 7),
                _direction(context, current),
              ],
            ),
          ),
        ),
      ),
      if (recent.isNotEmpty) ...[
        _heading(context, strings.recentCourses),
        for (final course in recent)
          ListTile(
            key: ValueKey('course.${course.id}'),
            contentPadding: EdgeInsets.zero,
            title: _language(context, course.studyLanguage),
            subtitle: Padding(
              padding: const EdgeInsets.only(top: 4),
              child: _direction(context, course),
            ),
            trailing: Text(
              '${_startingLevel(course).name.toUpperCase()} ›',
              style: type.labelLarge,
            ),
            onTap: () => _return(course, _startingLevel(course)),
          ),
      ],
      const SizedBox(height: 16),
      FilledButton.icon(
        key: const ValueKey('course.add'),
        onPressed:
            widget.courses.any((c) => _levelsFor(c).isNotEmpty)
                ? () => _startAdding()
                : null,
        icon: const Icon(Icons.add_rounded),
        label: Text(strings.addCourse),
      ),
    ];
  }

  List<Widget> _catalogue(BuildContext context) {
    final strings = context.strings;
    final query = _search.text.trim().toLowerCase();
    final candidates = _available.where(
      (course) =>
          course.translationLanguage == _source &&
          (strings
                  .languageName(course.studyLanguage)
                  .toLowerCase()
                  .contains(query) ||
              course.studyLanguage.toLowerCase().startsWith(query)),
    );
    return [
      _heading(context, strings.courseSourceLabel, first: true),
      PopupMenuButton<String>(
        key: const ValueKey('course.source'),
        tooltip: strings.courseSourceLabel,
        initialValue: _source,
        onSelected: (source) {
          if (_source == source) return;
          setState(() {
            _source = source;
            _target = null;
            _level = null;
            _search.clear();
          });
        },
        itemBuilder:
            (context) => [
              for (final tag in _sources)
                PopupMenuItem(
                  value: tag,
                  key: ValueKey('course.source.$tag'),
                  child: _language(context, tag),
                ),
            ],
        child: InputDecorator(
          decoration: InputDecoration(
            isDense: true,
            filled: true,
            suffixIcon: const Icon(Icons.expand_more_rounded),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          ),
          child: KeyedSubtree(
            key: ValueKey('course.selected-source.$_source'),
            child: _language(context, _source),
          ),
        ),
      ),
      _heading(context, strings.courseTargetLabel),
      TextField(
        key: const ValueKey('course.search'),
        controller: _search,
        decoration: InputDecoration(
          prefixIcon: const Icon(Icons.search_rounded),
          labelText: strings.findLanguage,
          filled: true,
          isDense: true,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        ),
        onChanged:
            (_) => setState(() {
              _target = null;
              _level = null;
            }),
      ),
      const SizedBox(height: 8),
      if (candidates.isEmpty)
        Semantics(liveRegion: true, child: Text(strings.languageNotFound))
      else
        Wrap(
          spacing: 7,
          runSpacing: 2,
          children: [
            for (final course in candidates)
              _choice(
                key: ValueKey('course.${course.id}'),
                avatar: LanguageFlag(course.studyLanguage),
                label: strings.languageName(course.studyLanguage),
                selected: _target?.id == course.id,
                onTap: () => _pickTarget(course),
              ),
          ],
        ),
      if (_target case final target?) ...[
        _heading(context, strings.pickerLevel),
        Wrap(
          spacing: 7,
          runSpacing: 2,
          children: [
            for (final level in _levelsFor(target))
              _choice(
                key: ValueKey('course.level.${level.name}'),
                label: level.name.toUpperCase(),
                selected: _level == level,
                onTap: () => setState(() => _level = level),
              ),
          ],
        ),
      ],
      const SizedBox(height: 16),
      FilledButton(
        key: const ValueKey('course.apply'),
        onPressed:
            _target != null && _level != null
                ? () => _return(_target!, _level!)
                : null,
        child: Text(strings.applyCourse),
      ),
    ];
  }

  Widget _choice({
    required Key key,
    required String label,
    required bool selected,
    required VoidCallback onTap,
    Widget? avatar,
  }) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return ChoiceChip(
      key: key,
      label: Text(label),
      avatar: avatar,
      selected: selected,
      selectedColor: Color.alphaBlend(
        colors.primary.withValues(alpha: .13),
        colors.surface,
      ),
      side: BorderSide(
        color: selected ? colors.primary : colors.outlineVariant,
        width: selected ? 1.6 : 1,
      ),
      labelStyle:
          selected
              ? withWeight(
                theme.textTheme.labelLarge!,
                FontWeight.bold,
              ).copyWith(color: colors.primary)
              : null,
      showCheckmark: false,
      onSelected: (_) => onTap(),
    );
  }

  Widget _heading(BuildContext context, String text, {bool first = false}) =>
      Padding(
        padding: EdgeInsets.only(top: first ? 0 : 16, bottom: 5),
        child: Text(text, style: Theme.of(context).textTheme.titleSmall),
      );

  Widget _language(BuildContext context, String tag) => Wrap(
    spacing: 6,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: [LanguageFlag(tag), Text(context.strings.languageName(tag))],
  );

  Widget _direction(BuildContext context, StudyCourse course) => Wrap(
    spacing: 6,
    runSpacing: 3,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: [
      _language(context, course.translationLanguage),
      const Icon(Icons.arrow_right_alt_rounded, size: 16),
      _language(context, course.studyLanguage),
    ],
  );
}
