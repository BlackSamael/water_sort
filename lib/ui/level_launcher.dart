import 'package:material_ui/material_ui.dart';

import '../progress/progress_store.dart';
import 'level_route.dart';

/// Opens one level and records the win when the game reports it.
///
/// Home and the level grid both call this, so a solved level unlocks the next
/// one from either route.
Future<void> openLevel(
  BuildContext context,
  ProgressStore progress,
  int level, {
  bool replaceCurrent = false,
}) async {
  if (!progress.isUnlocked(level)) return;

  final route = MaterialPageRoute<void>(
    builder: (routeContext) => buildLevelScreen(
      context: routeContext,
      level: level,
      onSolved: () {
        progress.markCompleted(level);
      },
      onExit: () {
        Navigator.of(routeContext).maybePop();
      },
    ),
  );
  final navigator = Navigator.of(context);
  if (replaceCurrent) {
    await navigator.pushReplacement<void, void>(route);
  } else {
    await navigator.push<void>(route);
  }
}
