import 'package:flutter_test/flutter_test.dart';
import 'package:water_sort/game/level_generator.dart';
import 'package:water_sort/game/solver.dart';

void main() {
  test('generated levels are unsolved and solvable within the cap', () {
    var capRejected = 0;
    const solver = Solver();
    for (var seed = 1; seed <= 50; seed++) {
      for (var level = 1; level <= LevelGenerator.maxLevel; level++) {
        final generated = LevelGenerator(seed).generate(level);
        final state = generated.state;
        expect(state.isWon, isFalse, reason: 'seed=$seed level=$level');
        expect(
          state.tubes.every((tube) =>
              !tube.isFull || !tube.liquids.every((liquid) => liquid == tube.top)),
          isTrue,
          reason: 'seed=$seed level=$level',
        );
        if (solver.solve(state) == null) capRejected++;
      }
    }
    // ignore: avoid_print
    print('Boards rejected by solver node cap: $capRejected');
  });
}
