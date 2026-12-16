import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../game/game_state.dart';
import '../game/level_generator.dart';
import '../game/solver.dart';
import '../progress/progress_store.dart';
import 'level_launcher.dart';
import 'tube_widget.dart';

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
  int? _selected;
  int? _shaking;
  AnimationController? _pourController;
  int? _pourFrom;
  int? _pourTo;
  int _pourUnits = 0;
  Liquid? _pourColour;
  bool _inputBlocked = false;
  bool _reportedSolved = false;
  bool? _reduceMotionOverride;
  AnimationController? _hintController;
  Timer? _hintTimer;
  int? _hintFrom;
  int? _hintTo;
  late final AnimationController _shakeController = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 350),
  )..addStatusListener((status) {
      if (status == AnimationStatus.completed) setState(() => _shaking = null);
    });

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
    _shakeController.dispose();
    _pourController?.dispose();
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
    if (_inputBlocked) return;
    setState(() {
      if (_selected == null) {
        if (!_game.tubes[index].isEmpty) _selected = index;
        return;
      }
      if (_selected == index) {
        _selected = null;
        return;
      }
      final source = _selected!;
      if (_game.canPour(source, index)) {
        _startPour(source, index);
      } else {
        _shaking = source;
        _shakeController.forward(from: 0);
      }
    });
  }

  void _startPour(int from, int to) {
    final moved = _game.tubes[from].topColourRun;
    final colour = _game.tubes[from].top!;
    final reduceMotion = _reduceMotionOverride ?? MediaQuery.of(context).disableAnimations;
    setState(() {
      _inputBlocked = true;
      _selected = null;
      _pourFrom = from;
      _pourTo = to;
      _pourUnits = moved;
      _pourColour = colour;
    });
    if (reduceMotion) {
      _finishPour(from, to);
      return;
    }
    final controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 180));
    _pourController = controller;
    controller.addListener(() => setState(() {}));
    controller.addStatusListener((status) {
      if (status == AnimationStatus.completed) _finishPour(from, to);
    });
    controller.forward();
  }

  void _finishPour(int from, int to) {
    if (!mounted) return;
    final wasFull = _game.tubes[to].isFull;
    final result = _game.pour(from, to);
    final isFull = _game.tubes[to].isFull;
    HapticFeedback.selectionClick();
    if (!wasFull && isFull) HapticFeedback.lightImpact();
    final solved = _game.isWon;
    setState(() {
      _inputBlocked = false;
      _pourFrom = null;
      _pourTo = null;
      _pourController?.dispose();
      _pourController = null;
    });
    if (result.unitsMoved > 0 && solved) _showWinDialog();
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
      await openLevel(context, progress, widget.level + 1);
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
    if (_inputBlocked || !_game.canUndo) return;
    setState(() {
      _game.undo();
      _selected = null;
    });
  }

  void _hint() {
    if (_inputBlocked) return;
    final solution = const Solver().solve(_game);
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
              onPressed: !_inputBlocked && _game.canUndo ? _undo : null,
              icon: const Icon(Icons.undo), label: const Text('Undo'),
            ),
            TextButton.icon(
              style: TextButton.styleFrom(minimumSize: const Size(96, 48)),
              onPressed: _inputBlocked ? null : _confirmRestart,
              icon: const Icon(Icons.refresh), label: const Text('Restart'),
            ),
            TextButton.icon(
              style: TextButton.styleFrom(minimumSize: const Size(88, 48)),
              onPressed: _inputBlocked ? null : _hint,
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
          Expanded(child: LayoutBuilder(builder: (context, constraints) {
          final count = _game.tubes.length;
          final columns = count <= 4 ? count : 4;
          final rows = (count / columns).ceil();
          const gap = 16.0;
          final width = ((constraints.maxWidth - (columns - 1) * gap - 32) / columns).clamp(48.0, 56.0);
          final height = (constraints.maxHeight - (rows - 1) * gap - 40) / rows;
          final tubeHeight = height.clamp(100.0, 170.0);
          return Center(
            child: Wrap(
              alignment: WrapAlignment.center,
              spacing: gap,
              runSpacing: gap,
              children: [
                for (var i = 0; i < count; i++) _buildTube(i, width, tubeHeight),
              ],
            ),
          );
        })),
        ]),
      );

  Widget _buildTube(int index, double width, double height) {
    final tube = _game.tubes[index];
    final selected = _selected == index;
    final top = tube.top?.name;
    final contents = tube.liquids.length;
    final label = 'Tube ${index + 1}, ${top ?? 'empty'} on top, $contents of ${Tube.capacity}';
    final shake = _shaking == index
        ? Tween<double>(begin: 0, end: 1).animate(CurvedAnimation(
            parent: _shakeController,
            curve: Curves.elasticIn,
          ))
        : null;
    final progress = _pourController?.value ?? 0.0;
    final draining = _pourFrom == index ? _pourUnits * progress : 0.0;
    final filling = _pourTo == index ? _pourUnits * progress : 0.0;
    final tilt = _pourFrom == index
        ? (_pourTo != null && _pourTo! > index ? 0.2094395 : -0.2094395)
        : 0.0;
    return Semantics(
      label: label,
      button: true,
      child: GestureDetector(
        onTap: () => _tapTube(index),
        child: AnimatedOpacity(
          duration: const Duration(milliseconds: 180),
          opacity: _selected != null && !selected ? .7 : 1,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            transform: Matrix4.translationValues(0, selected ? -12 : 0, 0),
            width: mathMax(width, 48),
            height: height + (selected ? 12 : 0),
            alignment: Alignment.bottomCenter,
            child: AnimatedBuilder(
              animation: _hintController ?? const AlwaysStoppedAnimation<double>(0),
              builder: (context, child) => Opacity(
                opacity: (_hintFrom == index || _hintTo == index)
                    ? .55 + .45 * (_hintController?.value ?? 0)
                    : 1,
                child: child,
              ),
              child: Transform.rotate(
              angle: tilt * progress,
              alignment: Alignment.topCenter,
              child: shake == null
                ? TubeWidget(tube: tube, width: width, height: height, drainUnits: draining,
                    fillUnits: filling, fillColour: filling > 0 ? _pourColour : null)
                : AnimatedBuilder(
                    animation: shake,
                    child: TubeWidget(tube: tube, width: width, height: height, drainUnits: draining,
                        fillUnits: filling, fillColour: filling > 0 ? _pourColour : null),
                    builder: (context, child) => Transform.translate(
                      offset: Offset(8 * (1 - shake.value) * (shake.value > .5 ? -1 : 1), 0),
                      child: child,
                    ),
                  ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

double mathMax(double a, double b) => a > b ? a : b;
