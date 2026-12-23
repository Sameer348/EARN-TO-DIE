import 'dart:math';
import 'package:dead_throttle/game/catalog.dart';
import 'package:dead_throttle/game/save.dart';
import 'package:dead_throttle/game/world.dart';

/// Plays with only the three buttons a player has.
void drive(World w) {
  final c = w.car, i = w.input;
  final air = !c.grounded;
  i.gas = true;
  i.brake = false;
  final boss = w.boss;
  final gap = boss == null || boss.dead ? 99.0 : boss.x - c.x;
  if (air) {
    i.gas = c.a < -.15 && c.w < 1;
    i.brake = c.a > .35 && c.w > -1;
  } else if (c.a - atan(w.track.slope(c.x)) > .45) {
    i.gas = false;
  } else if (boss != null && gap < 9 && c.vx < 3) {
    // Back away for a run-up.
    i.gas = false;
    i.brake = true;
  }
  i.nitro = !air && i.gas && (c.vx < 9 || w.fuel <= 0 || (gap < 25 && gap > 6)) && cos(c.a) > .8;
}

RunResult play(World w, {double maxTime = 240}) {
  while (w.result == null) {
    drive(w);
    w.step();
    w.events.clear();
    if (w.time > maxTime) w.finish(EndReason.quit);
  }
  return w.result!;
}

/// Greedy shopper: next car when affordable, otherwise the cheapest useful part.
void shop(Save s) {
  while (true) {
    final next = s.owned.reduce(max) + 1;
    if (next < cars.length && s.buyCar(next)) continue;
    final ups = Up.values.toList()..sort((a, b) => s.ups[s.car][a.index].compareTo(s.ups[s.car][b.index]));
    if (next < cars.length && s.ups[s.car].reduce(min) >= 3) return; // save up
    if (!s.buyUp(ups.first)) return;
  }
}
