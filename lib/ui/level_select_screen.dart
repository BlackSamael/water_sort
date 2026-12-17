import 'package:material_ui/material_ui.dart';

import '../progress/progress_store.dart';
import 'level_launcher.dart';

/// Grid of every level: locked, unlocked or complete, from saved progress.
class LevelSelectScreen extends StatefulWidget {
  const LevelSelectScreen({super.key, required this.progress});

  final ProgressStore progress;

  @override
  State<LevelSelectScreen> createState() => _LevelSelectScreenState();
}

class _LevelSelectScreenState extends State<LevelSelectScreen> {
  Future<void> _open(int level) async {
    await openLevel(context, widget.progress, level);
    if (!mounted) return;
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Levels')),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final columns = constraints.maxWidth < 360 ? 4 : 5;
            return GridView.builder(
              padding: const EdgeInsets.all(16),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: columns,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 1,
              ),
              itemCount: ProgressStore.levelCount,
              itemBuilder: (context, index) {
                final level = index + 1;
                final complete = widget.progress.isCompleted(level);
                final unlocked = widget.progress.isUnlocked(level);
                return _LevelTile(
                  level: level,
                  complete: complete,
                  unlocked: unlocked,
                  onTap: unlocked ? () => _open(level) : null,
                  theme: theme,
                );
              },
            );
          },
        ),
      ),
    );
  }
}

class _LevelTile extends StatelessWidget {
  const _LevelTile({
    required this.level,
    required this.complete,
    required this.unlocked,
    required this.onTap,
    required this.theme,
  });

  final int level;
  final bool complete;
  final bool unlocked;
  final VoidCallback? onTap;
  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    final primary = theme.colorScheme.primary;
    final muted = theme.colorScheme.onSurfaceVariant;

    final Color background = complete
        ? primary
        : unlocked
            ? theme.colorScheme.surface
            : theme.colorScheme.surfaceContainerHighest;

    final Color foreground = complete
        ? theme.colorScheme.onPrimary
        : unlocked
            ? primary
            : muted.withValues(alpha: 0.6);

    return Semantics(
      button: unlocked,
      label: unlocked
          ? (complete ? 'Level $level, complete' : 'Level $level, unlocked')
          : 'Level $level, locked',
      child: Material(
        color: background,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: unlocked && !complete
                    ? primary.withValues(alpha: 0.6)
                    : Colors.transparent,
                width: 1,
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  '$level',
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: foreground,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Icon(
                  complete
                      ? Icons.check_rounded
                      : unlocked
                          ? Icons.play_arrow_rounded
                          : Icons.lock_outline_rounded,
                  size: 16,
                  color: foreground,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
