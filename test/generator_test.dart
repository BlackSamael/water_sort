import 'package:flutter_test/flutter_test.dart';
import 'package:water_sort/game/level_generator.dart';

void main() {
  test('levels through 100 are solvable by reversing their recorded pours', () {
    for (var seed = 1; seed <= 50; seed++) {
      for (var level = 1; level <= LevelGenerator.maxLevel; level++) {
        final generated = LevelGenerator(seed).generate(level);
        final state = generated.state;
        final reason = 'seed=$seed level=$level';

        expect(state.isWon, isFalse, reason: reason);
        expect(state.tubes.any((tube) => tube.isComplete), isFalse, reason: reason);

        for (var index = generated.reverseMoves.length - 1; index >= 0; index--) {
          final reverse = generated.reverseMoves[index];
          final moveReason = '$reason reverseIndex=$index '
              'source=${state.tubes[reverse.to].liquids} '
              'target=${state.tubes[reverse.from].liquids}';
          expect(state.canPour(reverse.to, reverse.from), isTrue, reason: moveReason);
          expect(
            state.pour(reverse.to, reverse.from).unitsMoved,
            reverse.units,
            reason: moveReason,
          );
        }
        expect(state.isWon, isTrue, reason: reason);
      }
    }
  });
}
