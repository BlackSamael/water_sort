import 'dart:collection';

import 'game_state.dart';

class PourMove {
  const PourMove(this.from, this.to);
  final int from;
  final int to;
}

class _Node {
  _Node(this.tubes, this.path);
  final List<List<Liquid>> tubes;
  final List<PourMove> path;
}

class Solver {
  const Solver({this.nodeCap = 200000});
  final int nodeCap;

  List<PourMove>? solve(GameState state) {
    final initial = state.tubes.map((tube) => tube.liquids.toList()).toList();
    final queue = Queue<_Node>()..add(_Node(initial, const []));
    final visited = <String>{_key(initial)};
    var expanded = 0;

    while (queue.isNotEmpty) {
      if (expanded >= nodeCap) return null;
      final node = queue.removeFirst();
      expanded++;
      if (_won(node.tubes)) return node.path;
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
          final next = node.tubes.map((tube) => tube.toList()).toList();
          final colour = next[from].last;
          while (next[from].isNotEmpty && next[from].last == colour &&
              next[to].length < Tube.capacity) {
            next[from].removeLast();
            next[to].add(colour);
          }
          final key = _key(next);
          if (!visited.add(key)) continue;
          queue.add(_Node(next, [...node.path, PourMove(from, to)]));
        }
      }
    }
    return null;
  }

  static bool _won(List<List<Liquid>> tubes) => tubes.every((tube) =>
      tube.isEmpty || (tube.length == Tube.capacity && tube.every((liquid) => liquid == tube.first)));

  static bool _isComplete(List<Liquid> tube) =>
      tube.length == Tube.capacity && tube.every((liquid) => liquid == tube.first);

  static String _key(List<List<Liquid>> tubes) {
    final parts = tubes.map((tube) => tube.map((liquid) => liquid.index).join()).toList()..sort();
    return parts.join('|');
  }
}
