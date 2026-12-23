import 'package:dead_throttle/game/catalog.dart';
import 'package:dead_throttle/game/save.dart';
import 'package:dead_throttle/game/world.dart';
import 'package:flutter_test/flutter_test.dart';
import 'support/bot.dart';

void main() {
  test('the whole campaign can be finished on earned cash alone', () {
    final s = Save();
    for (var i = 0; i < stageCount; i++) {
      var tries = 0;
      while (s.stars[i] == 0) {
        expect(++tries, lessThan(10), reason: 'stuck on ${Stage(i).title}');
        shop(s);
        final w = World(Stage(i), s.stats);
        s.apply(w.stage, play(w));
      }
    }
    expect(s.unlocked, stageCount - 1);
  }, timeout: const Timeout(Duration(minutes: 3)));

  test('endless road ends and crosses regions with a strong car', () {
    final w = World(Stage.endless(), CarStats(cars[5], List.filled(6, maxUp)));
    final r = play(w);
    expect(r.distance, greaterThan(700));
    expect(r.reason, isNot(EndReason.finished));
  });
}
