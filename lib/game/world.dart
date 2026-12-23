import 'dart:math';
import 'car.dart';
import 'catalog.dart';
import 'track.dart';

enum Ev { kill, hit, explode, shot, acid, pickup, crate, air, flip, combo, recover, bossHit, bossDown, slam, land, scrape, end }

/// Something the view and the speakers should react to. [v] is a size or an amount.
class Event {
  Event(this.kind, this.x, this.y, {this.v = 0, this.foe, this.text});
  final Ev kind;
  final double x, y, v;
  final Foe? foe;
  final String? text;
}

class Enemy {
  Enemy(this.kind, this.x, this.y, this.deck, this.hp, this.seed) : maxHp = hp;
  final Foe kind;
  final Deck? deck;
  final double maxHp;
  final int seed;
  double x, y, hp, vx = 0, vy = 0, t = 0, cool = 0, hurt = 0;

  /// Boss slam wind-up, 0 when idle.
  double wind = 0;
  bool dead = false;
  FoeSpec get s => foes[kind]!;
}

class Item {
  Item(this.kind, this.x, this.y);
  final Prop kind;
  double x, y, hp = 6, vx = 0, vy = 0, rot = 0, cool = 0;
  bool gone = false;
}

class Acid {
  Acid(this.x, this.y, this.vx, this.vy);
  double x, y, vx, vy;
}

class Bullet {
  Bullet(this.x, this.y, this.tx, this.ty);
  final double x, y, tx, ty;
  double life = .07;
}

enum EndReason { finished, wrecked, outOfFuel, quit }

class RunResult {
  RunResult(this.reason, this.distance, this.kills, this.totalFoes, this.flips, this.bestCombo, this.killCash,
      this.stuntCash, this.lootCash, this.roadCash, this.bonus, this.stars);
  final EndReason reason;
  final double distance;
  final int kills, totalFoes, flips, bestCombo, killCash, stuntCash, lootCash, roadCash, bonus, stars;
  bool get finished => reason == EndReason.finished;
  int get total => killCash + stuntCash + lootCash + roadCash + bonus;
}

class Input {
  bool gas = false, brake = false, nitro = false;
}

class World {
  World(this.stage, this.stats)
      : track = Track(stage),
        fuel = stats.fuel,
        hull = stats.hull,
        nitro = stats.nitro * .6 {
    car = Car(stats, 0, track.height(0) + stats.spec.r + stats.spec.clear + stats.spec.h * .32);
    _spawnTo(120);
    if (stage.hasBoss) {
      final x = stage.length - 22;
      boss = Enemy(Foe.boss, x, track.height(x), null, stage.bossHp, stage.index);
      enemies.add(boss!);
    }
  }
  static const dt = 1 / 120;
  final Stage stage;
  final CarStats stats;
  final Track track;
  final input = Input();
  late final Car car;
  Enemy? boss;
  final enemies = <Enemy>[];
  final items = <Item>[];
  final acids = <Acid>[];
  final bullets = <Bullet>[];
  final events = <Event>[];
  final _rng = Random(5);
  int _foeAt = 0, _propAt = 0;

  double fuel, hull, nitro, time = 0, maxX = 0;
  int kills = 0, combo = 0, bestCombo = 0, flips = 0;
  double comboLeft = 0;
  double _killCash = 0, _stunt = 0, _loot = 0;
  double _air = 0, _airSpin = 0, _groundT = 0, _stuck = 0, _dry = 0, _gun = 0, _lastA = 0;
  RunResult? result;
  bool boosting = false;

  double get cashFactor => regions[track.regionAt(maxX)].cash;
  double get _roadCash => maxX * .35 * cashFactor;
  int get cash => (_killCash + _stunt + _loot + _roadCash).round();
  int get multiplier => 1 + min(combo ~/ 15, 3);
  double get progress => stage.endless ? 0 : (maxX / stage.length).clamp(0, 1);

  void _spawnTo(double x) {
    if (stage.endless) track.ensure(x + 100);
    // Crowds overlap on ramps with bridges, so spawns are only roughly sorted.
    while (_foeAt < track.foeSpawns.length && track.foeSpawns[_foeAt].x < x + 40) {
      final f = track.foeSpawns[_foeAt++];
      final hard = stage.endless ? 1 + f.x / 2500 : 1 + stage.region * .35;
      final hp = foes[f.kind]!.hp * (f.kind == Foe.brute ? hard : 1);
      enemies.add(Enemy(f.kind, f.x, f.deck?.y ?? track.height(f.x), f.deck, hp, _foeAt));
    }
    while (_propAt < track.props.length && track.props[_propAt].x < x + 40) {
      final p = track.props[_propAt++];
      items.add(Item(p.kind, p.x, max(p.y, track.height(p.x))));
    }
  }

  void step() {
    if (result != null) return;
    time += dt;
    final region = regions[track.regionAt(car.x)];
    final hasFuel = fuel > 0;
    final gas = input.gas && hasFuel ? 1.0 : 0.0;
    boosting = input.nitro && nitro > 0;
    if (gas > 0) fuel = max(0, fuel - dt);
    if (input.brake && hasFuel) fuel = max(0, fuel - dt * .3);
    if (boosting) nitro = max(0, nitro - dt);
    car.step(dt, track,
        gas: gas, brake: input.brake && (hasFuel || car.vx > .6), boost: boosting, mu: region.mu, drag: region.drag);
    if (car.x < -20) {
      car.x = -20;
      car.vx = max(0, car.vx);
    }
    final b = boss;
    if (b != null && !b.dead && car.x > b.x - 1.5) {
      // Nobody jumps over or slips past a living boss: it swats the car back.
      car.x = b.x - 1.5;
      if (car.vx > b.vx + 3) {
        events.add(Event(Ev.bossHit, b.x - 1.5, car.y, v: 3));
        car.vx = -5;
      }
    }
    if (car.x > stage.length + 30) {
      // A boss can be shoved this far, but the road ends here.
      car.x = stage.length + 30;
      car.vx = min(0, car.vx);
    }
    maxX = max(maxX, car.x);
    _spawnTo(car.x + 60);
    _ground();
    _shoot();
    _enemies();
    _items();
    _acid();
    if (comboLeft > 0 && (comboLeft -= dt) <= 0) combo = 0;
    for (final b in bullets) {
      b.life -= dt;
    }
    bullets.removeWhere((b) => b.life <= 0);
    _checkEnd();
  }

  void _ground() {
    if (car.impact > 7) {
      final d = (car.impact - 7) * 1.6;
      events.add(Event(Ev.land, car.x, car.y, v: car.impact));
      damage(d);
    } else if (car.scraping && car.speed > 4 && _rng.nextDouble() < .15) {
      events.add(Event(Ev.scrape, car.x, car.y - stats.spec.h / 2));
    }
    if (!car.grounded && !car.scraping) {
      if (_air == 0) {
        _airSpin = 0;
        _lastA = car.a;
      }
      _air += dt;
      _airSpin += car.a - _lastA;
      _lastA = car.a;
      _groundT = 0;
    } else if (_air > 0) {
      if (car.scraping && cos(car.a) < .3) {
        _air = 0; // crashed: no stunt pay
      } else if ((_groundT += dt) > .12) {
        final n = (_airSpin.abs() / (2 * pi) + .2).floor();
        if (n > 0) {
          flips += n;
          _stunt += 45 * n * n * cashFactor;
          nitro = min(stats.nitro, nitro + .5 * n);
          events.add(Event(Ev.flip, car.x, car.y, v: n.toDouble(), text: n > 1 ? '$n FLIPS' : (_airSpin > 0 ? 'BACKFLIP' : 'FRONT FLIP')));
        } else if (_air > 1.1) {
          _stunt += 14 * _air * cashFactor;
          events.add(Event(Ev.air, car.x, car.y, v: _air, text: 'BIG AIR'));
        }
        _air = 0;
      }
    }
    // Put a flipped car back on its wheels instead of ending the run.
    if (cos(car.a) < .4 && car.speed < 2.5) {
      if ((_stuck += dt) > 1.1) {
        _stuck = 0;
        car
          ..a = 0
          ..w = 0
          ..vx = 0
          ..vy = 0
          ..y = track.floor(car.x, car.y + 1) + stats.spec.h + stats.spec.r + .4;
        events.add(Event(Ev.recover, car.x, car.y, text: 'BACK ON WHEELS'));
        damage(stats.hull * .08);
      }
    } else {
      _stuck = 0;
    }
  }

  void damage(double d) => hull = max(0, hull - d);

  (double, double) get muzzle => car.world(-stats.spec.len * .05, stats.spec.h * .5 + .45);

  void _shoot() {
    _gun -= dt;
    if (stats.gunDps == 0 || _gun > 0) return;
    final (mx, my) = muzzle;
    Enemy? best;
    for (final e in enemies) {
      if (e.dead) continue;
      final dx = e.x - mx;
      if (dx < 1.5 || dx > 17 || (e.y - my).abs() > dx * .8 + 1) continue;
      if (best == null || dx < best.x - mx) best = e;
    }
    if (best == null) return;
    const every = .16;
    _gun = every;
    final ty = best.y + best.s.h * .65;
    bullets.add(Bullet(mx, my, best.x, ty));
    events.add(Event(Ev.shot, mx, my));
    _hurt(best, stats.gunDps * every, 3);
  }

  void _hurt(Enemy e, double d, double push) {
    if (e.dead) return;
    e.hp -= d;
    e.hurt = .12;
    if (e.hp <= 0) _kill(e, push);
  }

  void _kill(Enemy e, double push) {
    e.dead = true;
    kills++;
    combo++;
    bestCombo = max(bestCombo, combo);
    comboLeft = 2.4;
    _killCash += e.s.cash * cashFactor * multiplier * (e.kind == Foe.boss ? 1 / multiplier : 1);
    nitro = min(stats.nitro, nitro + .045);
    if (combo % 15 == 0 && combo <= 45) events.add(Event(Ev.combo, e.x, e.y + 2, v: multiplier.toDouble(), text: 'x$multiplier'));
    if (e.kind == Foe.boss) {
      events.add(Event(Ev.bossDown, e.x, e.y + 2, foe: e.kind, text: '${regions[stage.region].bossName.toUpperCase()} DOWN'));
    } else {
      events.add(Event(Ev.kill, e.x, e.y + e.s.h / 2, v: push, foe: e.kind));
    }
    if (e.kind == Foe.bloater) explode(e.x, e.y + 1, 4.2, 6);
  }

  void explode(double x, double y, double radius, double power) {
    events.add(Event(Ev.explode, x, y, v: radius));
    for (final e in [...enemies]) {
      final d = sqrt(pow(e.x - x, 2) + pow(e.y + e.s.h / 2 - y, 2));
      if (d < radius) _hurt(e, power * (1.4 - d / radius), 9);
    }
    for (final i in [...items]) {
      if (i.gone || (i.kind != Prop.barrel && i.kind != Prop.crate)) continue;
      if ((i.x - x).abs() < radius && (i.y - y).abs() < radius) _break(i);
    }
    final dx = car.x - x, dy = car.y - y, d = sqrt(dx * dx + dy * dy);
    if (d < radius + 1) {
      final k = 1 - d / (radius + 1);
      damage(power * k * 1.6 / stats.ram);
      car.vy += 5.5 * k * min(1, 1500 / stats.spec.mass + .3);
      car.w += (dx >= 0 ? -1 : 1) * 1.6 * k;
    }
  }

  void _break(Item i) {
    i.gone = true;
    if (i.kind == Prop.barrel) {
      explode(i.x, i.y + .5, 5.5, 12);
    } else {
      _loot += 5 * cashFactor;
      events.add(Event(Ev.crate, i.x, i.y + .5, v: i.kind == Prop.wreck ? 2 : 1));
    }
  }

  bool _touches(double x, double y, double w, double h) {
    final dx = x - car.x, dy = y - car.y, c = cos(car.a), s = sin(car.a);
    final lx = dx * c + dy * s, ly = -dx * s + dy * c;
    return lx.abs() < stats.spec.len / 2 + w / 2 && ly.abs() < stats.spec.h / 2 + stats.spec.clear + h / 2;
  }

  /// Ramming something too heavy to break: both sides keep some speed.
  double _bounce(double mass, double s) {
    final k = mass / (mass + stats.spec.mass);
    car.vx -= s * k * 1.35;
    return s * (1 - k) * 1.35;
  }

  void _enemies() {
    for (final e in [...enemies]) {
      if (e.dead) continue;
      if (e.kind != Foe.boss && e.x < car.x - 45) {
        e.dead = true;
        continue;
      }
      if (e.x > car.x + 45) continue;
      e.t += dt;
      e.cool -= dt;
      e.hurt -= dt;
      final dx = car.x - e.x, near = dx.abs() < (e.kind == Foe.runner ? 30 : 22);
      final target = near ? dx.sign * e.s.speed : 0.0;
      e.vx += (target - e.vx) * min(1, dt * 4);
      if (e.wind <= 0) e.x += e.vx * dt;
      final d = e.deck;
      if (d != null && e.x > d.x0 && e.x < d.x1) {
        e.y = d.y;
      } else {
        final g = track.height(e.x);
        if (e.y > g + .05) {
          e.vy -= Car.gravity * dt;
          e.y = max(g, e.y + e.vy * dt);
        } else {
          e.y = g;
          e.vy = 0;
        }
      }
      if (e.kind == Foe.spitter && e.cool <= 0 && dx < -5 && dx > -19) {
        e.cool = 2.4;
        final aim = dx + car.vx * .7, tt = .95;
        acids.add(Acid(e.x, e.y + 1.5, aim / tt, (car.y - e.y - 1.5) / tt + 4.9 * tt));
        events.add(Event(Ev.acid, e.x, e.y + 1.5));
      }
      if (e.kind == Foe.boss) _bossMove(e);
      if (!_touches(e.x, e.y + e.s.h / 2, e.s.w, e.s.h)) continue;
      final ahead = dx < 0 ? 1.0 : -1.0;
      final s = (car.vx - e.vx) * ahead + max(0, -car.vy) * .5;
      final light = e.s.mass < 300;
      if (light) {
        final dmg = s * sqrt(stats.spec.mass / 900) * stats.ram;
        if (dmg >= e.hp) {
          car.vx *= 1 - e.s.mass / (e.s.mass + stats.spec.mass) * .34 / stats.ram;
          damage(.38 * (1 + stage.region * 2.1) / stats.ram);
          _hurt(e, dmg, car.speed);
        } else {
          // Too slow: they hang on and claw at the hull.
          if (e.cool <= 0) {
            e.cool = .5;
            damage(1.6 * (1 + stage.region * .5));
            events.add(Event(Ev.hit, e.x, e.y + 1, v: 1));
          }
          if (s > 0) car.vx -= car.vx * dt * 1.6 * 70 / sqrt(stats.spec.mass * 5);
          e.x += (car.vx * dt).clamp(-.1, .1);
        }
      } else if (e.cool <= 0 && s > 1) {
        e.cool = .3;
        final dmg = s * stats.spec.mass / 900 * stats.ram * .9;
        final alive = dmg < e.hp;
        events.add(Event(e.kind == Foe.boss ? Ev.bossHit : Ev.hit, car.x + ahead * stats.spec.len / 2, car.y, v: 2 + s / 5));
        if (alive) {
          e.vx = _bounce(e.s.mass, s) * ahead;
          damage(min(s * .5, 7) / stats.ram * (1 + stage.region * .2));
        } else {
          car.vx *= .8;
        }
        _hurt(e, dmg, car.speed);
      } else if (!e.dead) {
        // In contact: they share momentum, so the engine shoves it along and grinds it down.
        if (s > 0) {
          final m = stats.spec.mass, v = (car.vx * m + e.vx * e.s.mass) / (m + e.s.mass);
          car.vx = v;
          e.vx = v;
          _hurt(e, 3.5 * m / 900 * stats.ram * dt, car.speed);
        }
        if (e.kind == Foe.brute && e.cool <= -.7) {
          e.cool = .3;
          damage(3.0 * (1 + stage.region * .4));
          events.add(Event(Ev.hit, e.x, e.y + 1.5, v: 1.5));
        }
      }
    }
    enemies.removeWhere((e) => e.dead);
  }

  void _bossMove(Enemy e) {
    final gap = (car.x - e.x).abs() - stats.spec.len / 2 - e.s.w / 2;
    if (e.wind > 0) {
      e.wind -= dt;
      if (e.wind <= 0) {
        e.wind = -1.8;
        events.add(Event(Ev.slam, e.x - 2.5, e.y));
        if (gap < 3.2) {
          damage(9.0 * (1 + stage.region * 1.1));
          car.vx = (car.x < e.x ? -1 : 1) * 7.0;
          car.vy += 3;
        }
      }
    } else if (e.wind < 0) {
      e.wind = min(0, e.wind + dt);
    } else if (gap < 3) {
      e.wind = .85;
    }
  }

  void _items() {
    for (final i in [...items]) {
      if (i.gone || (i.x - car.x).abs() > 12) continue;
      i.cool -= dt;
      switch (i.kind) {
        case Prop.fuel || Prop.repair || Prop.cash:
          if (!_touches(i.x, i.y + .5, 1, 1.1)) continue;
          i.gone = true;
          final what = switch (i.kind) {
            Prop.fuel => 'FUEL',
            Prop.repair => 'REPAIR',
            _ => '+\$${(12 * cashFactor).round()}',
          };
          if (i.kind == Prop.fuel) fuel = min(stats.fuel, fuel + stats.fuel * .3);
          if (i.kind == Prop.repair) hull = min(stats.hull, hull + stats.hull * .3);
          if (i.kind == Prop.cash) _loot += 12 * cashFactor;
          events.add(Event(Ev.pickup, i.x, i.y + 1, v: i.kind == Prop.cash ? 0 : 1, text: what));
        case Prop.crate || Prop.barrel || Prop.wreck:
          final big = i.kind == Prop.wreck;
          if (!_touches(i.x, i.y + .5, big ? 3.4 : .9, big ? 1.1 : 1)) continue;
          final s = (car.vx - i.vx) * (i.x > car.x ? 1 : -1);
          if (i.cool > 0) continue;
          if (big && i.x < car.x + 1) continue; // already on top of it
          if (big) {
            i.cool = .35;
            i.hp -= max(0, s) * stats.spec.mass / 900 * stats.ram * .7;
            if (i.hp <= 0) {
              car.vx *= .82;
              _break(i);
            } else if (s > 0) {
              i.x += _bounce(700, s) * .08;
              damage(min(s * .35, 5));
              events.add(Event(Ev.hit, i.x - 1.6, i.y + .7, v: 2));
            }
          } else {
            car.vx *= .97;
            _break(i);
          }
      }
    }
    items.removeWhere((i) => i.gone || i.x < car.x - 45);
  }

  void _acid() {
    for (final p in acids) {
      p.vy -= 9.8 * dt;
      p.x += p.vx * dt;
      p.y += p.vy * dt;
      if (_touches(p.x, p.y, .3, .3)) {
        damage(4.0 * (1 + stage.region * .4) / stats.ram);
        events.add(Event(Ev.hit, p.x, p.y, v: .5));
        p.y = -1e9;
      }
    }
    acids.removeWhere((p) => p.y < track.height(p.x));
  }

  void _checkEnd() {
    if (hull <= 0) return finish(EndReason.wrecked);
    if (!stage.endless && car.x >= stage.length && (boss == null || boss!.dead)) return finish(EndReason.finished);
    if (fuel <= 0 && car.speed < 1.2 && !boosting) {
      if ((_dry += dt) > 1.6) finish(EndReason.outOfFuel);
    } else {
      _dry = 0;
    }
  }

  void finish(EndReason why) {
    if (result != null) return;
    final done = why == EndReason.finished;
    final foesTotal = track.foeSpawns.length + (boss == null ? 0 : 1);
    final stars = !done ? 0 : 1 + (kills >= foesTotal * .6 ? 1 : 0) + (hull >= stats.hull * .5 ? 1 : 0);
    result = RunResult(why, maxX, kills, foesTotal, flips, bestCombo, _killCash.round(), _stunt.round(), _loot.round(),
        _roadCash.round(), done ? stage.finishBonus : 0, stars);
    events.add(Event(Ev.end, car.x, car.y, v: done ? 1 : 0));
  }
}
