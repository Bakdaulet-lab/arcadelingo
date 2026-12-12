import 'package:arcadelingo/app/app_views.dart';
import 'package:arcadelingo/app/dictionary_view.dart';
import 'package:arcadelingo/app/games.dart';
import 'package:arcadelingo/domain/challenges/challenge_session.dart';
import 'package:arcadelingo/ui/app_strings.dart';
import 'package:arcadelingo/ui/home_ritual_card.dart';
import 'package:arcadelingo/ui/language_flag.dart';
import 'package:arcadelingo/ui/ritual_labels.dart';
import 'package:arcadelingo/ui/streak_campfire.dart';
import 'package:arcadelingo/ui/streak_flame.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

enum _Tab { home, games, words, profile }

class SimpleHome extends StatefulWidget {
  const SimpleHome({
    required this.actions,
    required this.game,
    required this.todayCount,
    required this.newCount,
    required this.dueCount,
    required this.learningCount,
    required this.learnedCount,
    required this.hasKnown,
    required this.onContinue,
    required this.onNew,
    required this.onReview,
    required this.onGame,
    required this.onMode,
    required this.hasRecords,
    required this.onTheme,
    required this.onDictionary,
    required this.showPersonal,
    required this.onConfusions,
    required this.onSets,
    super.key,
  });

  static const goal = 10;
  final PlayView actions;
  final GameEntry game;
  final int todayCount;
  final int newCount;
  final int dueCount;
  final int learnedCount;
  final int learningCount;
  final bool hasKnown;
  final VoidCallback onContinue;
  final VoidCallback onNew;
  final VoidCallback onReview;
  final ValueChanged<GameEntry> onGame;
  final ValueChanged<GameEntry> onMode;
  final bool hasRecords;
  final VoidCallback? onTheme;
  final ValueChanged<DictionaryFilter>? onDictionary;
  final bool showPersonal;
  final VoidCallback onConfusions;
  final VoidCallback? onSets;

  @override
  State<SimpleHome> createState() => _SimpleHomeState();
}

class _SimpleHomeState extends State<SimpleHome> {
  _Tab _tab = _Tab.home;
  PlayView get actions => widget.actions;
  AppStrings get strings => context.strings;
  ColorScheme get colors => Theme.of(context).colorScheme;
  bool get paper => Theme.of(context).brightness == Brightness.light;
  void _select(_Tab tab) => setState(() => _tab = tab);

  @override
  Widget build(BuildContext context) {
    final pageKey = ValueKey((_tab, actions.course?.id, actions.selectedLevel));
    final destinations = [
      (Icons.home_rounded, strings.homeTab),
      (Icons.sports_esports_rounded, strings.games),
      (Icons.menu_book_rounded, strings.wordsTab),
      (Icons.person_rounded, strings.profileTab),
    ];
    final content = switch (_tab) {
      _Tab.home => _home(),
      _Tab.games => _games(),
      _Tab.words => _words(),
      _Tab.profile => _profile(),
    };
    return PopScope(
      canPop: _tab == _Tab.home,
      onPopInvokedWithResult: (popped, result) {
        if (!popped) _select(_Tab.home);
      },
      child: Scaffold(
        bottomNavigationBar: Material(
          color: colors.surface,
          child: SafeArea(
            top: false,
            child: Row(
              children: [
                for (final tab in _Tab.values)
                  Expanded(
                    child: MediaQuery.withClampedTextScaling(
                      maxScaleFactor: 1.25,
                      child: Semantics(
                        selected: tab == _tab,
                        button: true,
                        child: InkWell(
                          key: Key('nav.${tab.name}'),
                          onTap: () => _select(tab),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              vertical: 10,
                              horizontal: 2,
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  destinations[tab.index].$1,
                                  color:
                                      tab == _tab
                                          ? colors.primary
                                          : colors.onSurfaceVariant,
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  destinations[tab.index].$2,
                                  textAlign: TextAlign.center,
                                  style: Theme.of(
                                    context,
                                  ).textTheme.labelMedium!.copyWith(
                                    color:
                                        tab == _tab
                                            ? colors.primary
                                            : colors.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        body: SafeArea(
          bottom: false,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Column(
                children: [
                  _header(),
                  Expanded(
                    child: AnimatedSwitcher(
                      layoutBuilder:
                          (current, previous) => Stack(
                            alignment: Alignment.topCenter,
                            fit: StackFit.expand,
                            children: [
                              for (final child in previous)
                                IgnorePointer(child: child),
                              if (current != null) current,
                            ],
                          ),
                      duration:
                          MediaQuery.disableAnimationsOf(context)
                              ? Duration.zero
                              : const Duration(milliseconds: 220),
                      transitionBuilder:
                          (child, animation) => FadeTransition(
                            opacity: animation,
                            child: SlideTransition(
                              position: Tween(
                                begin: const Offset(0, .025),
                                end: Offset.zero,
                              ).animate(animation),
                              child: child,
                            ),
                          ),
                      child: SingleChildScrollView(
                        key: pageKey,
                        padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          spacing: 16,
                          children: content,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _header() {
    final tag = actions.course!.studyLanguage;
    final ritual = actions.ritual;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
      child: Row(
        children: [
          Expanded(
            child: Align(
              alignment: Alignment.centerLeft,
              child: Material(
                color:
                    paper
                        ? colors.surfaceContainerHigh
                        : const Color(0xff201c2e),
                borderRadius: BorderRadius.circular(16),
                child: InkWell(
                  key: AppKeys.course,
                  onTap: actions.onCourseSelected,
                  borderRadius: BorderRadius.circular(16),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: 13,
                      horizontal: 10,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        LanguageFlag(tag),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            '${strings.languageName(tag)} · ${actions.selectedLevel!.name.toUpperCase()}',
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                        ),
                        const Icon(Icons.expand_more_rounded, size: 20),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 4),
          if (ritual != null && MediaQuery.textScalerOf(context).scale(16) < 24)
            TextButton(
              onPressed: () => _select(_Tab.profile),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  StreakCampfire(
                    days: ritual.days,
                    tier: flameTier(ritual.days),
                    mood: flameMood(ritual),
                    size: const Size(30, 32),
                  ),
                  Text(
                    '${ritual.days}',
                    style: TextStyle(
                      color:
                          paper
                              ? const Color(0xffac4618)
                              : const Color(0xffffb66d),
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          if (widget.onTheme != null)
            IconButton(
              key: const Key('home.theme'),
              tooltip: paper ? strings.darkTheme : strings.lightTheme,
              icon: Icon(
                paper ? Icons.dark_mode_outlined : Icons.light_mode_outlined,
              ),
              onPressed: widget.onTheme,
            ),
        ],
      ),
    );
  }

  Widget _title(String label) => Text(
    label,
    style: Theme.of(
      context,
    ).textTheme.headlineSmall!.copyWith(fontWeight: FontWeight.bold),
  );
  Widget _panel(List<Widget> children) => Material(
    color: paper ? colors.surfaceContainerHigh : const Color(0xff201c2e),
    clipBehavior: Clip.antiAlias,
    borderRadius: BorderRadius.circular(22),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    ),
  );
  Widget _row(
    IconData icon,
    String label,
    VoidCallback? tap, {
    Key? key,
    int? count,
  }) => ListTile(
    key: key,
    leading: Icon(icon, color: colors.primary),
    title: Text(label),
    trailing: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (count != null) Text('$count'),
        if (tap != null) const Icon(Icons.chevron_right_rounded, size: 20),
      ],
    ),
    onTap: tap,
  );

  List<Widget> _home() {
    final ritual = actions.ritual;
    final caption =
        ritual == null ? null : ritualStreakLabel(ritual, strings: strings);
    const goal = SimpleHome.goal;
    final subtitle =
        widget.dueCount > 0
            ? '${strings.homeReview} · ${widget.dueCount}'
            : widget.newCount > 0 &&
                (!widget.hasKnown || widget.todayCount < goal)
            ? '${strings.homeNew} · ${widget.newCount}'
            : widget.hasKnown
            ? strings.playFamiliar()
            : strings.play;
    return [
      Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 8,
        children: [
          _title(strings.homeToday),
          Text(
            strings.homeGoal(widget.todayCount, goal),
            style: TextStyle(
              color: colors.primary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
      Row(
        spacing: 4,
        children: [
          for (var i = 0; i < goal; i++)
            Expanded(
              child: Container(
                height: 7,
                decoration: BoxDecoration(
                  color:
                      i < widget.todayCount
                          ? colors.primary
                          : colors.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(6),
                ),
              ),
            ),
        ],
      ),
      _panel([
        if (ritual != null)
          InkWell(
            onTap: () => _select(_Tab.profile),
            child: Stack(
              children: [
                AspectRatio(
                  aspectRatio: 12 / 5,
                  child:
                      ritual.days == 0
                          ? Image.asset(
                            'assets/streak_valley/${Theme.of(context).brightness.name}/land_1.webp',
                            fit: BoxFit.cover,
                            filterQuality: FilterQuality.none,
                          )
                          : StreakCampfire(
                            days: ritual.days,
                            tier: flameTier(ritual.days),
                            mood: flameMood(ritual),
                            landscape: true,
                          ),
                ),
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: const Color(0xd51b1528),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      child: Text(
                        caption == null
                            ? strings.startStreak
                            : '${ritual.days} $caption',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 14,
            children: [
              Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: SizedBox.square(
                      dimension: 50,
                      child: _art(widget.game),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.game.titleFor(strings),
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        Text(
                          subtitle,
                          style: Theme.of(context).textTheme.bodyMedium!
                              .copyWith(color: colors.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              FilledButton.icon(
                key: AppKeys.play,
                onPressed: actions.onPlay == null ? null : widget.onContinue,
                style: FilledButton.styleFrom(
                  minimumSize: const Size(0, 54),
                  textStyle: Theme.of(context).textTheme.titleMedium!.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                icon: const Icon(Icons.play_arrow_rounded, size: 24),
                label: Text(strings.homeContinue),
              ),
            ],
          ),
        ),
      ]),
      _panel([
        if (widget.newCount > 0)
          _row(
            Icons.auto_awesome_outlined,
            strings.homeNew,
            widget.onNew,
            key: AppKeys.learn,
            count: widget.newCount,
          ),
        if (widget.newCount > 0)
          const Divider(height: 1, indent: 16, endIndent: 16),
        if (widget.dueCount > 0)
          _row(
            Icons.refresh_rounded,
            strings.homeReview,
            widget.onReview,
            count: widget.dueCount,
          )
        else if (widget.hasKnown)
          _row(
            Icons.sports_esports_outlined,
            strings.playFamiliar(),
            actions.onPlay,
          )
        else
          _row(
            Icons.grid_view_rounded,
            strings.chooseGame,
            () => _select(_Tab.games),
          ),
      ]),
    ];
  }

  Widget _art(GameEntry game) =>
      game.artwork == null
          ? const Icon(Icons.sports_esports_outlined)
          : Image.asset(
            game.artwork!,
            bundle: rootBundle,
            fit: BoxFit.cover,
            alignment: Alignment.centerRight,
            cacheWidth: 480,
          );

  Widget _cover(GameEntry game) {
    final continuous = game.challenge == ArcadeChallenge.continuous;
    return _panel([
      InkWell(
        key: ValueKey('cover.${game.id}'),
        onTap: actions.onPlay == null ? null : () => widget.onGame(game),
        child: Column(
          children: [
            AspectRatio(aspectRatio: 1.65, child: _art(game)),
            Padding(
              padding: const EdgeInsets.all(10),
              child: Text(
                game.titleFor(strings),
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleSmall,
              ),
            ),
          ],
        ),
      ),
      if (game.challenge != null && (continuous || widget.hasRecords))
        TextButton(
          onPressed: () => widget.onMode(game),
          child: Text(
            continuous ? strings.continuousMode : strings.challenge,
            textAlign: TextAlign.center,
          ),
        ),
    ]);
  }

  List<Widget> _games() => [
    _title(strings.games),
    LayoutBuilder(
      builder: (context, box) {
        final pair =
            box.maxWidth >= 300 &&
            MediaQuery.textScalerOf(context).scale(16) <= 22;
        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            for (final game in actions.games)
              SizedBox(
                width: pair ? (box.maxWidth - 12) / 2 : box.maxWidth,
                child: _cover(game),
              ),
          ],
        );
      },
    ),
    _panel([
      if (actions.onCandyDelivery != null)
        _row(
          Icons.cake_outlined,
          strings.candyDelivery,
          actions.onCandyDelivery,
          key: AppKeys.candyDelivery,
        ),
      if (actions.onOrderKitchen != null)
        _row(
          Icons.restaurant,
          strings.orderKitchen,
          actions.onOrderKitchen,
          key: AppKeys.orderKitchen,
        ),
      if (actions.onStories != null)
        _row(
          Icons.auto_stories_outlined,
          strings.situationStories,
          actions.onStories,
          key: AppKeys.stories,
        ),
      if (actions.onListening != null)
        _row(
          Icons.headphones,
          strings.listeningMode,
          actions.onListening,
          key: AppKeys.listening,
        ),
      if (actions.onDailyWord != null)
        _row(
          Icons.calendar_today_outlined,
          strings.dailyWord,
          actions.onDailyWord,
          key: AppKeys.dailyWord,
        ),
    ]),
  ];

  List<Widget> _words() {
    final open = widget.onDictionary;
    return [
      _title(strings.wordsTab),
      if (open != null)
        _panel([
          _row(
            Icons.school_outlined,
            strings.studyingWords,
            () => open(DictionaryFilter.learning),
            count: widget.learningCount,
          ),
          _row(
            Icons.check_circle_outline,
            strings.learned,
            () => open(DictionaryFilter.learned),
            count: widget.learnedCount,
          ),
          _row(
            Icons.history,
            strings.recentWords,
            () => open(DictionaryFilter.recent),
          ),
          _row(
            Icons.favorite_outline,
            strings.favorites,
            () => open(DictionaryFilter.favorites),
          ),
          if (widget.showPersonal)
            _row(
              Icons.edit_outlined,
              strings.customWords,
              () => open(DictionaryFilter.personal),
            ),
          _row(
            Icons.error_outline,
            strings.oftenMissed,
            () => open(DictionaryFilter.difficult),
          ),
          if (widget.onSets != null)
            _row(
              Icons.collections_bookmark_outlined,
              strings.wordSets,
              widget.onSets,
            ),
        ]),
      _panel([
        if (widget.dueCount > 0)
          _row(
            Icons.refresh_rounded,
            strings.homeReview,
            widget.onReview,
            count: widget.dueCount,
          ),
        _row(
          Icons.swap_horiz_rounded,
          strings.confusedWords,
          widget.onConfusions,
        ),
        _row(
          Icons.psychology_outlined,
          strings.activeRecall,
          actions.onRecall,
          key: AppKeys.recall,
        ),
      ]),
      if (widget.newCount > 0)
        FilledButton.icon(
          onPressed: widget.onNew,
          icon: const Icon(Icons.auto_awesome),
          label: Text(strings.learnMore(widget.newCount)),
        ),
    ];
  }

  List<Widget> _profile() => [
    _title(strings.profileTab),
    if (actions.ritual case final ritual?)
      HomeRitualCard(ritual: ritual, week: actions.week),
    _panel([
      _row(
        Icons.insights_rounded,
        strings.progress,
        actions.onProgress,
        key: AppKeys.progress,
      ),
      _row(
        Icons.translate_rounded,
        strings.myCourses,
        actions.onCourseSelected,
      ),
      _row(
        Icons.settings_outlined,
        strings.settings,
        actions.onSettings,
        key: AppKeys.settings,
      ),
      _row(
        Icons.info_outline,
        strings.sources,
        actions.onSources,
        key: AppKeys.sources,
      ),
    ]),
  ];
}
