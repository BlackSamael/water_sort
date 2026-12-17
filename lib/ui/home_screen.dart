import 'package:material_ui/material_ui.dart';

import '../progress/progress_store.dart';
import 'level_launcher.dart';
import 'level_select_screen.dart';

/// First screen in the app: title, Play, and the way into level select.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  ProgressStore? _progress;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final progress = await ProgressStore.load();
    if (!mounted) return;
    setState(() => _progress = progress);
  }

  Future<void> _play(int level) async {
    final progress = _progress;
    if (progress == null) return;
    await openLevel(context, progress, level);
    await _load();
  }

  Future<void> _openLevelSelect() async {
    final progress = _progress;
    if (progress == null) return;
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (context) => LevelSelectScreen(progress: progress),
      ),
    );
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final progress = _progress;
    final theme = Theme.of(context);

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Water Sort',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.displaySmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    progress == null
                        ? 'Loading your progress'
                        : '${progress.completedCount} of ${ProgressStore.levelCount} levels solved',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 40),
                  SizedBox(
                    height: 56,
                    child: FilledButton(
                      onPressed: progress == null
                          ? null
                          : () => _play(progress.continueLevel),
                      child: Text('Play  ·  Level ${progress?.continueLevel ?? 1}'),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 56,
                    child: OutlinedButton(
                      onPressed: progress == null ? null : _openLevelSelect,
                      child: const Text('Level select'),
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
}
