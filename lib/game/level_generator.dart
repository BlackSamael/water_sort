import 'dart:math';

import 'game_state.dart';

class ReverseMove {
  const ReverseMove({required this.from, required this.to, required this.units});

  final int from;
  final int to;
  final int units;
}

class GeneratedLevel {
  GeneratedLevel({required this.level, required this.state, required this.reverseMoves});

  final int level;
  final GameState state;
  final List<ReverseMove> reverseMoves;
}

class LevelGenerator {
  static const int maxLevel = 100;

  LevelGenerator(int seed) : _random = Random(seed);

  final Random _random;
  String? _previousKey;

  GeneratedLevel generate(int level) {
    if (level < 1 || level > maxLevel) {
      throw RangeError.range(level, 1, maxLevel, 'level');
    }
    final colourCount = level <= 5 ? 4 : (level - 1) ~/ 5 + 4;
    final colours = Liquid.values.take(colourCount).toList();
    final poursPerColour = 5 + (level - 1) ~/ 4;
    final attempts = 200;

    for (var attempt = 0; attempt < attempts; attempt++) {
      final contents = [
        for (final colour in colours) List<Liquid>.filled(Tube.capacity, colour, growable: true),
        <Liquid>[],
        <Liquid>[],
      ];
      final moves = <ReverseMove>[];
      final targetMoves = colours.length * poursPerColour;
      var tries = 0;
      while (moves.length < targetMoves && tries++ < targetMoves * 30) {
        final sources = [for (var i = 0; i < contents.length; i++) if (contents[i].isNotEmpty) i];
        if (sources.isEmpty) break;
        final from = sources[_random.nextInt(sources.length)];
        final destinations = [
          for (var i = 0; i < contents.length; i++)
            if (i != from && contents[i].length < Tube.capacity) i,
        ];
        if (destinations.isEmpty) continue;
        final to = destinations[_random.nextInt(destinations.length)];
        final source = contents[from];
        var run = 1;
        while (run < source.length && source[source.length - run - 1] == source.last) {
          run++;
        }
        final target = contents[to];
        final colour = source.last;
        // Keep the destination's existing top colour separate from the moved
        // run. Then the reverse pour moves exactly these units back, even when
        // the source had more units of the same colour underneath.
        if (target.isNotEmpty && target.last == colour) continue;
        final maxUnits = min(run, Tube.capacity - target.length);
        if (maxUnits < 1) continue;
        final units = 1 + _random.nextInt(maxUnits);
        // The inverse pour must not start from a tube that would already be
        // complete, because complete tubes are locked during play.
        if (target.isEmpty && units == Tube.capacity) continue;
        if (units > Tube.capacity - target.length) continue;
        for (var unit = 0; unit < units; unit++) {
          source.removeLast();
          contents[to].add(colour);
        }
        moves.add(ReverseMove(from: from, to: to, units: units));
      }

      final tubes = contents.map(Tube.new).toList();
      final key = _key(tubes);
      final rejected = tubes.any((tube) => tube.isFull && tube.liquids.every((c) => c == tube.top)) ||
          GameState(tubes).isWon || key == _previousKey;
      if (rejected) continue;
      _previousKey = key;
      return GeneratedLevel(
        level: level,
        state: GameState(tubes),
        reverseMoves: List.unmodifiable(moves),
      );
    }
    throw StateError('Could not generate a distinct level $level.');
  }

  static String _key(List<Tube> tubes) =>
      (tubes.map((tube) => tube.liquids.map((liquid) => liquid.index).join()).toList()..sort()).join('|');
}
