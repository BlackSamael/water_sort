import 'package:flutter/material.dart';

import 'play_screen.dart';

/// The only file in this flow that knows about your game screen.
///
/// Adapt the body to your PlayScreen's constructor. The contract is:
/// start the game at [level], call [onSolved] when the level is solved, and
/// call [onExit] when the player wants to go back to Home.
Widget buildLevelScreen({
  required BuildContext context,
  required int level,
  required VoidCallback onSolved,
  required VoidCallback onExit,
}) {
  return PlayScreen(level: level, onSolved: onSolved, onExit: onExit);
}
