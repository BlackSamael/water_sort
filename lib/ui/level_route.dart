import 'package:material_ui/material_ui.dart';

import 'play_screen.dart';

Widget buildLevelScreen({
  required BuildContext context,
  required int level,
  required VoidCallback onSolved,
  required VoidCallback onExit,
}) {
  return PlayScreen(level: level, onSolved: onSolved, onExit: onExit);
}
