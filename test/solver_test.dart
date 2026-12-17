import 'package:flutter_test/flutter_test.dart';
import 'package:water_sort/game/game_state.dart';
import 'package:water_sort/game/solver.dart';

void main() {
  test('solver returns a legal solution for a small mixed board', () {
    final game = GameState([
      Tube([Liquid.red, Liquid.red, Liquid.blue, Liquid.blue]),
      Tube([Liquid.blue, Liquid.blue, Liquid.red, Liquid.red]),
      Tube(),
      Tube(),
    ]);

    final solution = const Solver().solve(game);
    expect(solution, isNotNull);

    for (final move in solution!) {
      expect(game.canPour(move.from, move.to), isTrue);
      expect(game.pour(move.from, move.to).unitsMoved, greaterThan(0));
    }
    expect(game.isWon, isTrue);
  });

  test('solver does not move a completed tube', () {
    final game = GameState([
      Tube(List.filled(Tube.capacity, Liquid.red)),
      Tube([Liquid.blue, Liquid.blue]),
      Tube([Liquid.blue, Liquid.blue]),
      Tube(),
    ]);

    final solution = const Solver().solve(game);
    expect(solution, isNotNull);
    expect(solution!.every((move) => move.from != 0), isTrue);
    expect(game.canPour(0, 2), isFalse);
  });
}
