import 'package:flutter_test/flutter_test.dart';
import 'package:water_sort/game/game_state.dart';

void main() {
  test('pours a top colour run into a matching tube', () {
    final game = GameState([Tube([Liquid.red, Liquid.blue]), Tube([Liquid.blue])]);
    expect(game.pour(0, 1).unitsMoved, 1);
    expect(game.tubes[0].liquids, [Liquid.red]);
    expect(game.tubes[1].liquids, [Liquid.blue, Liquid.blue]);
    expect(game.moves, 1);
  });

  test('pours into an empty tube', () {
    final game = GameState([Tube([Liquid.green, Liquid.green]), Tube()]);
    expect(game.pour(0, 1).unitsMoved, 2);
    expect(game.tubes[1].liquids, [Liquid.green, Liquid.green]);
  });

  test('refuses different colours', () {
    final game = GameState([Tube([Liquid.red]), Tube([Liquid.blue])]);
    expect(game.canPour(0, 1), isFalse);
    expect(game.pour(0, 1).unitsMoved, 0);
  });

  test('refuses pouring from an empty tube', () {
    final game = GameState([Tube(), Tube()]);
    expect(game.pour(0, 1).unitsMoved, 0);
  });

  test('refuses pouring into a full tube', () {
    final game = GameState([Tube([Liquid.red]), Tube(List.filled(4, Liquid.red))]);
    expect(game.pour(0, 1).unitsMoved, 0);
  });

  test('refuses pouring from a completed tube into an empty tube', () {
    final game = GameState([
      Tube(List.filled(Tube.capacity, Liquid.red)),
      Tube(),
    ]);

    expect(game.tubes.first.isComplete, isTrue);
    expect(game.canPour(0, 1), isFalse);
    expect(game.pour(0, 1).unitsMoved, 0);
    expect(game.moves, 0);
  });

  test('partially pours when only two spaces remain', () {
    final game = GameState([
      Tube([Liquid.red, Liquid.blue, Liquid.blue, Liquid.blue]),
      Tube([Liquid.blue, Liquid.blue]),
    ]);
    expect(game.pour(0, 1).unitsMoved, 2);
    expect(game.tubes[0].liquids, [Liquid.red, Liquid.blue]);
    expect(game.tubes[1].isFull, isTrue);
  });

  test('undo restores tubes and move count', () {
    final game = GameState([Tube([Liquid.red, Liquid.red]), Tube()]);
    final before = game.tubes.map((tube) => tube.liquids).toList();
    game.pour(0, 1);
    expect(game.undo(), isTrue);
    expect(game.tubes.map((tube) => tube.liquids), before);
    expect(game.moves, 0);
  });

  test('undo on empty history returns false', () {
    expect(GameState([Tube()]).undo(), isFalse);
  });

  test('detects solved and unsolved boards', () {
    expect(GameState([Tube(), Tube(List.filled(4, Liquid.red))]).isWon, isTrue);
    expect(GameState([Tube([Liquid.red, Liquid.red]), Tube()]).isWon, isFalse);
  });
}
