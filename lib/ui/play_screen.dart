import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../game/game_state.dart';
import '../game/level_generator.dart';
import '../game/solver.dart' as solver;
import '../progress/progress_store.dart';
import 'level_launcher.dart';
import 'palette.dart';
import 'pour_move.dart' as board;
import 'tube_board.dart';

class PlayScreen extends StatefulWidget {
  const PlayScreen({
    super.key,
    this.level = 1,
    this.seed = 1,
    this.onSolved,
    this.onExit,
  });

  final int level;
  final int seed;
  final VoidCallback? onSolved;
  final VoidCallback? onExit;

  @override
  State<PlayScreen> createState() => _PlayScreenState();
}

class _PlayScreenState extends State<PlayScreen> with TickerProviderStateMixin {
  late GameState _game;
  final TubeBoardController _boardController = TubeBoardController();
  int? _selected;
  bool _reportedSolved = false;
  bool? _reduceMotionOverride;
  AnimationController? _hintController;
  Timer? _hintTimer;
  int? _hintFrom;
  int? _hintTo;
  @override
  void initState() {
    super.initState();
    _game = LevelGenerator(widget.seed).generate(widget.level).state;
    _recordReachedLevel();
  }

  Future<void> _recordReachedLevel() async {
    final prefs = await SharedPreferences.getInstance();
    final furthest = prefs.getInt('furthestLevel') ?? 1;
    if (widget.level > furthest) await prefs.setInt('furthestLevel', widget.level);
  }

  @override
  void dispose() {
    _hintController?.dispose();
    _hintTimer?.cancel();
    super.dispose();
  }

  Future<void> _confirmRestart() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Restart level?'),
        content: const Text('Your current moves will be lost.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Restart')),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      setState(() {
        _game = LevelGenerator(widget.seed).generate(widget.level).state;
        _selected = null;
        _reportedSolved = false;
      });
    }
  }

  void _tapTube(int index) {
    if (_boardController.isPouring) return;
    setState(() {
      if (_selected == null) {
        if (!_game.tubes[index].isEmpty && !_game.tubes[index].isComplete) {
          _selected = index;
        }
        return;
      }
      if (_selected == index) {
        _selected = null;
        return;
      }
      final source = _selected!;
      if (_game.canPour(source, index)) {
        final colour = _game.tubes[source].top!;
        final result = _game.pour(source, index);
        if (result.unitsMoved > 0) {
          _selected = null;
          HapticFeedback.selectionClick();
          if (_game.tubes[index].isFull) HapticFeedback.lightImpact();
          _boardController.animatePour(board.PourMove(
            from: source,
            to: index,
            units: result.unitsMoved,
            color: liquidPalette[colour]!,
          ));
        }
      } else {
        _selected = source;
      }
    });
  }

  void _onPourSettled() {
    if (_game.isWon) _showWinDialog();
  }

  Future<void> _showWinDialog() async {
    if (!_reportedSolved) {
      _reportedSolved = true;
      widget.onSolved?.call();
    }
    final choice = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: Text('Solved in ${_game.moves} moves'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Replay')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Next level')),
        ],
      ),
    );
    if (!mounted) return;
    if (choice == true) {
      final progress = await ProgressStore.load();
      if (!mounted) return;
      // The route's onSolved callback intentionally has a synchronous
      // signature. Await the idempotent write here before openLevel checks
      // that the next level is unlocked.
      await progress.markCompleted(widget.level);
      if (!mounted) return;
      await openLevel(
        context,
        progress,
        widget.level + 1,
        replaceCurrent: true,
      );
      return;
    }
    if (!mounted) return;
    setState(() {
      _game = LevelGenerator(widget.seed).generate(widget.level).state;
      _selected = null;
      _reportedSolved = false;
    });
  }

  void _undo() {
    if (_boardController.isPouring || !_game.canUndo) return;
    setState(() {
      _game.undo();
      _selected = null;
    });
  }

  void _hint() {
    if (_boardController.isPouring) return;
    final solution = const solver.Solver().solve(_game);
    if (solution == null || solution.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No hint for this board')),
      );
      return;
    }
    _hintTimer?.cancel();
    _hintController?.dispose();
    final move = solution.first;
    final controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 450));
    _hintController = controller;
    setState(() {
      _hintFrom = move.from;
      _hintTo = move.to;
    });
    controller.repeat(reverse: true);
    _hintTimer = Timer(const Duration(seconds: 2), () {
      if (!mounted) return;
      setState(() {
        _hintFrom = null;
        _hintTo = null;
        _hintController?.dispose();
        _hintController = null;
      });
    });
  }

  Future<void> _showSettings() async {
    final platformDefault = MediaQuery.of(context).disableAnimations;
    _reduceMotionOverride ??= platformDefault;
    await showModalBottomSheet<void>(
      context: context,
      builder: (context) => StatefulBuilder(builder: (context, setSheetState) => SafeArea(
        child: SwitchListTile(
          title: const Text('Reduce motion'),
          value: _reduceMotionOverride ?? platformDefault,
          onChanged: (value) {
            setState(() => _reduceMotionOverride = value);
            setSheetState(() {});
          },
        ),
      )),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          leading: IconButton(
            tooltip: 'Back',
            onPressed: widget.onExit ?? () => Navigator.of(context).maybePop(),
            icon: const Icon(Icons.arrow_back),
          ),
          title: const Text('Water Sort'),
          actions: [
            Center(child: Text('Moves: ${_game.moves}')),
            IconButton(
              tooltip: 'Settings',
              onPressed: _showSettings,
              icon: const Icon(Icons.settings),
            ),
          ],
        ),
        bottomNavigationBar: SafeArea(child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
            TextButton.icon(
              style: TextButton.styleFrom(minimumSize: const Size(88, 48)),
              onPressed: !_boardController.isPouring && _game.canUndo ? _undo : null,
              icon: const Icon(Icons.undo), label: const Text('Undo'),
            ),
            TextButton.icon(
              style: TextButton.styleFrom(minimumSize: const Size(96, 48)),
              onPressed: _boardController.isPouring ? null : _confirmRestart,
              icon: const Icon(Icons.refresh), label: const Text('Restart'),
            ),
            TextButton.icon(
              style: TextButton.styleFrom(minimumSize: const Size(88, 48)),
              onPressed: _boardController.isPouring ? null : _hint,
              icon: const Icon(Icons.lightbulb_outline), label: const Text('Hint'),
            ),
          ]),
        )),
        body: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.secondaryContainer,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Text('Level ${widget.level}', style: Theme.of(context).textTheme.labelLarge),
              ),
            ),
          ),
          const Divider(height: 1, thickness: 1),
          Expanded(
            child: AnimatedBuilder(
              animation: _hintController ?? const AlwaysStoppedAnimation<double>(0),
              builder: (context, _) {
                final hintSelection = _hintController == null
                    ? null
                    : (_hintController!.value < 0.5 ? _hintFrom : _hintTo);
                final boardTubes = _game.tubes
                    .map((tube) => tube.liquids
                        .map((liquid) => liquidPalette[liquid]!)
                        .toList(growable: false))
                    .toList(growable: false);
                return TubeBoard(
                  tubes: boardTubes,
                  capacity: Tube.capacity,
                  controller: _boardController,
                  selectedIndex: _selected ?? hintSelection,
                  onTubeTap: _tapTube,
                  onSettled: _onPourSettled,
                  tubesPerRow: _game.tubes.length > 5 ? 4 : null,
                );
              },
            ),
          ),
        ]),
      );
}
