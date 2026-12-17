import 'dart:collection';

import 'game_state.dart';

class PourMove {
  const PourMove(this.from, this.to);
  final int from;
  final int to;
}

class _Node {
  _Node(this.tubes, {this.parent, this.move});
  final List<List<Liquid>> tubes;
  final _Node? parent;
  final PourMove? move;
}

class Solver {
  const Solver({this.nodeCap = 200000});
  final int nodeCap;

  List<PourMove>? solve(GameState state) {
    final initial = state.tubes.map((tube) => tube.liquids.toList()).toList();
    final root = _Node(initial);
    final queue = Queue<_Node>()..add(root);
    final visited = <String>{_key(initial)};
    var expanded = 0;

    while (queue.isNotEmpty) {
      if (expanded >= nodeCap) return null;
      final node = queue.removeFirst();
      expanded++;
      if (_won(node.tubes)) return _pathTo(node);
      for (var from = 0; from < node.tubes.length; from++) {
        final source = node.tubes[from];
        if (source.isEmpty || _isComplete(source)) continue;
        for (var to = 0; to < node.tubes.length; to++) {
          if (from == to) {
            continue;
          }
          final target = node.tubes[to];
          if (target.length == Tube.capacity ||
              (target.isNotEmpty && target.last != source.last)) {
            continue;
          }
          if (target.isEmpty && source.length == 1) {
            continue;
          }
          final colour = source.last;
          final run = _topRun(source);
          final units = run < Tube.capacity - target.length
              ? run
              : Tube.capacity - target.length;
          final next = List<List<Liquid>>.of(node.tubes);
          next[from] = source.sublist(0, source.length - units);
          next[to] = [
            ...target,
            ...List<Liquid>.filled(units, colour),
          ];
          final key = _key(next);
          if (!visited.add(key)) continue;
          queue.add(_Node(
            next,
            parent: node,
            move: PourMove(from, to),
          ));
        }
      }
    }
    return null;
  }

  static bool _won(List<List<Liquid>> tubes) => tubes.every((tube) =>
      tube.isEmpty || (tube.length == Tube.capacity && tube.every((liquid) => liquid == tube.first)));

  static bool _isComplete(List<Liquid> tube) =>
      tube.length == Tube.capacity && tube.every((liquid) => liquid == tube.first);

  static int _topRun(List<Liquid> tube) {
    final top = tube.last;
    var count = 1;
    for (var i = tube.length - 2; i >= 0 && tube[i] == top; i--) {
      count++;
    }
    return count;
  }

  static List<PourMove> _pathTo(_Node node) {
    final path = <PourMove>[];
    for (var current = node; current.move != null; current = current.parent!) {
      path.add(current.move!);
    }
    return path.reversed.toList(growable: false);
  }

  static String _key(List<List<Liquid>> tubes) {
    final parts = tubes.map((tube) => tube.map((liquid) => liquid.index).join()).toList()..sort();
    return parts.join('|');
  }
}

/// Isolate-friendly hint entry point. It accepts and returns primitive lists so
/// UI code can keep search work off the main isolate.
List<int>? solveNextPour(List<List<int>> tubeContents) {
  final tubes = tubeContents
      .map((tube) => Tube(tube.map((index) => Liquid.values[index])))
      .toList(growable: false);
  final solution = const Solver().solve(GameState(tubes));
  if (solution == null || solution.isEmpty) return null;
  return [solution.first.from, solution.first.to];
}
