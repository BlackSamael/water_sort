enum Liquid { red, blue, green, yellow, purple, orange, cyan, pink }

class Tube {
  static const int capacity = 4;

  Tube([Iterable<Liquid> liquids = const []]) : _liquids = List.of(liquids) {
    if (_liquids.length > capacity) {
      throw ArgumentError('A tube cannot contain more than $capacity units.');
    }
  }

  final List<Liquid> _liquids;

  List<Liquid> get liquids => List.unmodifiable(_liquids);
  bool get isEmpty => _liquids.isEmpty;
  bool get isFull => _liquids.length == capacity;
  bool get isComplete => isFull && _liquids.every((liquid) => liquid == _liquids.first);
  Liquid? get top => isEmpty ? null : _liquids.last;

  int get topColourRun {
    final colour = top;
    if (colour == null) return 0;
    var count = 0;
    for (var i = _liquids.length - 1; i >= 0 && _liquids[i] == colour; i--) {
      count++;
    }
    return count;
  }

  int get topColorRun => topColourRun;

  Tube _copy() => Tube(_liquids);
}

class PourResult {
  const PourResult({required this.unitsMoved});

  final int unitsMoved;
}

class _Snapshot {
  _Snapshot(List<Tube> tubes, this.moves)
      : tubes = List.unmodifiable(tubes.map((tube) => tube._copy()));

  final List<Tube> tubes;
  final int moves;
}

class GameState {
  GameState(List<Tube> tubes, {this.moves = 0})
      : tubes = tubes.map((tube) => tube._copy()).toList();

  final List<Tube> tubes;
  int moves;
  final List<_Snapshot> _history = [];

  bool get canUndo => _history.isNotEmpty;

  bool canPour(int from, int to) {
    if (from < 0 || from >= tubes.length || to < 0 || to >= tubes.length) {
      return false;
    }
    if (from == to) return false;
    final source = tubes[from];
    final target = tubes[to];
    return !source.isEmpty &&
        !source.isComplete &&
        !target.isFull &&
        (target.isEmpty || target.top == source.top);
  }

  PourResult pour(int from, int to) {
    if (!canPour(from, to)) return const PourResult(unitsMoved: 0);

    _history.add(_Snapshot(tubes, moves));
    final source = tubes[from];
    final target = tubes[to];
    final colour = source.top!;
    final units = source.topColourRun;
    var moved = 0;
    while (moved < units && !target.isFull && source.top == colour) {
      source._liquids.removeLast();
      target._liquids.add(colour);
      moved++;
    }
    moves++;
    return PourResult(unitsMoved: moved);
  }

  bool get isWon => tubes.every((tube) => tube.isEmpty || tube.isComplete);

  bool undo() {
    if (_history.isEmpty) return false;
    final snapshot = _history.removeLast();
    tubes
      ..clear()
      ..addAll(snapshot.tubes.map((tube) => tube._copy()));
    moves = snapshot.moves;
    return true;
  }

  void restart() {
    if (_history.isEmpty) return;
    final initial = _history.first;
    tubes
      ..clear()
      ..addAll(initial.tubes.map((tube) => tube._copy()));
    moves = initial.moves;
    _history.clear();
  }
}
