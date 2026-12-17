import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:water_sort/progress/progress_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('starts at level one with no completed levels', () async {
    final progress = await ProgressStore.load();

    expect(progress.continueLevel, 1);
    expect(progress.completedCount, 0);
    expect(progress.isUnlocked(1), isTrue);
    expect(progress.isUnlocked(2), isFalse);
  });

  test('migrates the previous furthest-level key', () async {
    SharedPreferences.setMockInitialValues({'furthestLevel': 7});

    final progress = await ProgressStore.load();

    expect(progress.continueLevel, 7);
    expect(progress.isUnlocked(7), isTrue);
    expect(progress.isUnlocked(8), isFalse);
  });

  test('completing a level unlocks the next level and persists completion', () async {
    final progress = await ProgressStore.load();
    await progress.markCompleted(1);
    final reloaded = await ProgressStore.load();

    expect(reloaded.continueLevel, 2);
    expect(reloaded.isCompleted(1), isTrue);
    expect(reloaded.isUnlocked(2), isTrue);
  });

  test('caps progress at the final level', () async {
    SharedPreferences.setMockInitialValues({
      'ws_unlocked_level': ProgressStore.levelCount - 1,
    });
    final progress = await ProgressStore.load();
    await progress.markCompleted(ProgressStore.levelCount);

    expect(progress.continueLevel, ProgressStore.levelCount);
    expect(progress.isUnlocked(ProgressStore.levelCount + 1), isFalse);
  });
}
