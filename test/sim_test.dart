import 'dart:math';
import 'package:dead_throttle/game/catalog.dart';
import 'package:dead_throttle/game/save.dart';
import 'package:dead_throttle/game/track.dart';
import 'package:dead_throttle/game/world.dart';
import 'package:flutter_test/flutter_test.dart';

World make({int stage = 0, int car = 0, List<int> lv = const [0, 0, 0, 0, 0, 0], bool empty = true}) {
  final w = World(stage < 0 ? Stage.endless() : Stage(stage), CarStats(cars[car], lv));
  if (empty) {
    w.enemies.clear();
    w.items.clear();
    w.track.foeSpawns.clear();
    w.track.props.clear();
  }
  return w;
}

void run(World w, double secs) {
  for (var i = 0; i < secs / World.dt && w.result == null; i++) {
    w.step();
  }
}

void main() {
  group('track', () {
    test('same stage gives the same road, and it starts flat', () {
      final a = Track(Stage(5)), b = Track(Stage(5));
      for (var x = 0.0; x < 700; x += 7) {
        expect(a.height(x), b.height(x));
      }
      expect(a.height(0).abs(), lessThan(.05));
      expect(a.foeSpawns.length, b.foeSpawns.length);
    });
    test('no stage has an unclimbable wall outside ramp drops', () {
      for (var i = 0; i < stageCount; i++) {
        final t = Track(Stage(i));
        for (var x = 0.0; x < Stage(i).length; x += .5) {
          expect(t.slope(x), lessThan(1.25), reason: 'stage $i at $x');
          // Cars must be able to start again on any hill, even on ice.
          expect((t.base(x + 1.2) - t.base(x - 1.2)) / 2.4, lessThan(.6), reason: 'stage $i at $x');
        }
      }
    });
    test('bridges pass the player from below and hold from above', () {
      final t = [for (var i = 0; i < stageCount; i++) Track(Stage(i))].firstWhere((t) => t.decks.isNotEmpty);
      final d = t.decks.first, x = (d.x0 + d.x1) / 2;
      expect(t.floor(x, d.y + 1), d.y);
      expect(t.floor(x, d.y - 1), t.height(x));
    });
    test('endless road keeps growing', () {
      final t = Track(Stage.endless());
      final n = t.foeSpawns.length;
      t.ensure(3000);
      expect(t.foeSpawns.length, greaterThan(n));
      expect(t.foeSpawns.last.x, greaterThan(2900));
    });
  });

  group('car', () {
    test('every car settles on its wheels and drives off', () {
      for (var i = 0; i < cars.length; i++) {
        final w = make(car: i);
        run(w, 2);
        expect(w.car.speed, lessThan(.1), reason: cars[i].name);
        expect(w.car.wheels.every((x) => x.grounded), isTrue);
        w.input.gas = true;
        run(w, 3);
        expect(w.car.vx, greaterThan(8), reason: cars[i].name);
        expect(w.car.a.abs(), lessThan(.6));
      }
    });
    test('upside down car is put back on its wheels for a price', () {
      final w = make();
      w.car
        ..y += 1
        ..a = pi;
      run(w, 5);
      expect(cos(w.car.a), greaterThan(.9));
      expect(w.hull, lessThan(w.stats.hull));
      expect(w.hull, greaterThan(0));
    });
    test('a held gas pedal can backflip off a high jump, and it pays', () {
      final w = make(car: 1);
      w.car
        ..y += 14
        ..vx = 15;
      w.input.gas = true;
      while (w.car.a < 2 * pi - .3 && w.car.y > w.track.height(w.car.x) + 1.5) {
        w.step();
      }
      w.input.gas = false;
      final before = w.cash;
      run(w, 1.5);
      expect(w.flips, 1);
      expect(w.cash, greaterThan(before + 40));
    });
  });

  group('combat', () {
    Enemy put(World w, Foe k, double x) {
      final e = Enemy(k, x, w.track.height(x), null, foes[k]!.hp, 1);
      w.enemies.add(e);
      return e;
    }

    test('a fast car kills a walker and gets paid; a parked one gets clawed', () {
      final w = make();
      final e = put(w, Foe.walker, 8);
      w.car.vx = 12;
      run(w, 1);
      expect(e.dead, isTrue);
      expect(w.kills, 1);
      final p = make();
      put(p, Foe.walker, 3);
      run(p, 6);
      expect(p.hull, lessThan(p.stats.hull));
      expect(p.kills, 0);
    });
    test('the gun kills on its own', () {
      final w = make(lv: [0, 0, 0, 0, 1, 0]);
      final e = put(w, Foe.walker, 12);
      run(w, 2);
      expect(e.dead, isTrue);
    });
    test('barrels chain through a crowd', () {
      final w = make();
      for (var i = 0; i < 5; i++) {
        put(w, Foe.walker, 40.0 + i);
      }
      w.items.add(Item(Prop.barrel, 44, w.track.height(44)));
      w.explode(41, w.track.height(41) + .5, 4, 12);
      expect(w.kills, 5);
      expect(w.items.single.gone, isTrue);
    });
    test('quick kills raise the multiplier, a pause drops it', () {
      final w = make();
      for (var i = 0; i < 16; i++) {
        put(w, Foe.walker, 40);
      }
      w.explode(40, w.track.height(40) + 1, 5, 20);
      expect(w.multiplier, 2);
      run(w, 3);
      expect(w.multiplier, 1);
    });
    test('brutes cannot pin a car that keeps its foot down', () {
      final w = make(stage: 11, car: 3);
      put(w, Foe.brute, 3.6);
      put(w, Foe.brute, 4.2);
      w.input.gas = true;
      run(w, 9);
      expect(w.car.x, greaterThan(20));
      expect(w.hull, greaterThan(0));
    });
  });

  group('ending', () {
    test('an empty tank ends the run and still pays', () {
      final w = make();
      w.car.vx = 10;
      w.fuel = 0;
      run(w, 60);
      expect(w.result!.reason, EndReason.outOfFuel);
      expect(w.result!.stars, 0);
      expect(w.result!.total, greaterThan(0));
    });
    test('a wrecked hull ends the run', () {
      final w = make()..damage(1e6);
      run(w, 1);
      expect(w.result!.reason, EndReason.wrecked);
    });
    test('a living boss keeps the finish closed', () {
      final w = World(Stage(3), CarStats(cars[5], List.filled(6, 5)));
      expect(w.boss, isNotNull);
      w.car.x = w.stage.length + 200;
      w.step();
      expect(w.car.x, lessThan(w.boss!.x), reason: 'swatted back in front of the boss');
      expect(w.result, isNull);
      w.car.x = w.stage.length + 1;
      w.boss!.dead = true;
      w.step();
      expect(w.result!.finished, isTrue);
    });
    test('jumping at a boss with gas held never traps the car behind it', () {
      for (var i = stagesPerRegion - 1; i < stageCount; i += stagesPerRegion) {
        final w = World(Stage(i), CarStats(cars[5], List.filled(6, 5)));
        w.car
          ..x = w.boss!.x - 14
          ..y = w.track.height(w.boss!.x - 14) + 9
          ..vx = 24
          ..vy = 6;
        w.input.gas = true;
        for (var t = 0; t < 120 * 60 && w.result == null; t++) {
          w.input.nitro = t % 240 < 120;
          w.step();
          w.events.clear();
          if (!w.boss!.dead) expect(w.car.x, lessThan(w.boss!.x));
        }
        expect(w.result?.finished, isTrue, reason: 'stage $i ended with ${w.result?.reason}, boss hp ${w.boss!.hp}');
      }
    });
  });

  group('save', () {
    test('survives a round trip', () {
      final s = Save()
        ..cash = 4000
        ..buyCar(1)
        ..buyUp(Up.gun)
        ..sound = false;
      s.stars[0] = 3;
      final r = Save.decode(s.encode());
      expect(r.encode(), s.encode());
      expect(r.unlocked, 1);
    });
    test('bad or hostile data falls back instead of crashing', () {
      for (final raw in [null, '', '{', '[]', '7', '{"cash":"x","ups":[1,[99,-4,"a"]],"stars":[9,-1],"car":77,"owned":[50,"2"],"best":[null]}']) {
        final s = Save.decode(raw);
        expect(s.car, 0);
        expect(s.ups[1].every((v) => v >= 0 && v <= maxUp), isTrue);
        expect(s.stars.every((v) => v >= 0 && v <= 3), isTrue);
      }
    });
    test('cannot overspend, over-upgrade or buy twice', () {
      final s = Save()..cash = 100;
      expect(s.buyUp(Up.engine), isFalse);
      expect(s.buyCar(1), isFalse);
      s.cash = 1 << 30;
      for (var i = 0; i < maxUp; i++) {
        expect(s.buyUp(Up.engine), isTrue);
      }
      expect(s.buyUp(Up.engine), isFalse);
      expect(s.buyCar(1), isTrue);
      expect(s.buyCar(1), isFalse);
    });
    test('reset clears progress and keeps settings', () {
      final s = Save()
        ..cash = 9
        ..music = false
        ..reset();
      expect(s.cash, 0);
      expect(s.music, isFalse);
    });
  });
}
