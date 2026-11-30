import 'package:arcadelingo/ui/app_strings.dart';
import 'package:flutter/material.dart';

/// Games share one results action. Resolve it when results are rendered,
/// after the session has recorded the questions that were actually played.
class RoundCardReportScope extends InheritedWidget {
  const RoundCardReportScope({
    required this.action,
    required super.child,
    super.key,
  });

  final VoidCallback? Function() action;

  @override
  bool updateShouldNotify(RoundCardReportScope oldWidget) =>
      action != oldWidget.action;
}

class RoundCardReportAction extends StatelessWidget {
  const RoundCardReportAction({super.key});

  @override
  Widget build(BuildContext context) {
    final onPressed =
        context
            .dependOnInheritedWidgetOfExactType<RoundCardReportScope>()
            ?.action();
    if (onPressed == null) return const SizedBox.shrink();
    return TextButton.icon(
      key: const Key('game.check_card'),
      onPressed: onPressed,
      icon: const Icon(Icons.flag_outlined, size: 18),
      label: Text(context.strings.checkRoundCard, textAlign: TextAlign.center),
    );
  }
}
