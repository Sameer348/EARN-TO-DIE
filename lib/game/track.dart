import 'dart:math';
import 'catalog.dart';

class Ramp {
  Ramp(this.x, this.len, this.h);
  final double x, len, h;
}

/// A bridge you land on from above; from below you pass through it.
class Deck {
  Deck(this.x0, this.x1, this.y);
  final double x0, x1, y;
}

enum Prop { crate, barrel, wreck, fuel, repair, cash }

class PropSpawn {
  PropSpawn(this.kind, this.x, this.y);
  final Prop kind;
  final double x, y;
}

class FoeSpawn {
  FoeSpawn(this.kind, this.x, this.deck);
  final Foe kind;
  final double x;
  final Deck? deck;
}

/// Seeded road. Grows on demand so Endless Road never runs out.
class Track {
  Track(this.stage) : _rng = Random(stage.seed) {
    _phase = _rng.nextInt(1 << 20);
    ensure(stage.endless ? 400 : stage.length + 80);
  }
  final Stage stage;
  final Random _rng;
  late final int _phase;
  static const _cell = .25;
  static const startX = -30.0;
  final _h = <double>[];
  final ramps = <Ramp>[];
  final decks = <Deck>[];
  final props = <PropSpawn>[];
  final foeSpawns = <FoeSpawn>[];
  double _cursor = 34;
  int _sinceFuel = 0;

  int regionAt(double x) =>
      stage.endless ? (max(0, x) ~/ 600) % regions.length : stage.region;

  double _noise(double x, int salt) {
    final i = x.floor();
    double v(int n) {
      var z = (n * 374761393 + salt * 668265263 + _phase * 1442695041) & 0x7fffffff;
      z = ((z ^ (z >> 13)) * 1274126177) & 0x7fffffff;
      return ((z ^ (z >> 16)) & 0xffff) / 65535 * 2 - 1;
    }

    final f = x - i, u = f * f * f * (f * (f * 6 - 15) + 10);
    return v(i) + (v(i + 1) - v(i)) * u;
  }

  double _mixRegion(double x, double Function(Region) f) {
    if (!stage.endless) return f(stage.r);
    // Blend over the last 60 m of a region so hills never step.
    final a = f(regions[regionAt(x)]), t = ((max(0, x) % 600) - 540) / 60;
    return t <= 0 ? a : a + (f(regions[regionAt(x + 60)]) - a) * t;
  }

  /// Road height as it would be without ramps.
  double base(double x) {
    final ease = ((x - 12) / 60).clamp(0.0, 1.0);
    final end = stage.endless ? 1.0 : ((stage.length + 5 - x) / 50).clamp(0.0, 1.0);
    final k = ease * (.25 + .75 * end);
    final amp = _mixRegion(x, (r) => r.amp) * (1 + stage.step * .05);
    final rough = _mixRegion(x, (r) => r.rough);
    return k * (amp * _noise(x / 46, 1) + amp * .2 * _noise(x / 17, 2) + rough * _noise(x / 4.2, 3));
  }

  /// Road height without decks.
  double height(double x) {
    final f = (x - startX) / _cell;
    if (f <= 0) return _h.first;
    final i = f.floor();
    if (i >= _h.length - 1) return _h.last;
    return _h[i] + (_h[i + 1] - _h[i]) * (f - i);
  }

  double slope(double x) => (height(x + .2) - height(x - .2)) / .4;

  /// Lowest allowed centre height for a wheel of radius [r] at [x].
  double wheelFloor(double x, double r, double carY) {
    var y = -1e9;
    for (var i = -2; i <= 2; i++) {
      final dx = i * r * .45;
      y = max(y, height(x + dx) + sqrt(r * r - dx * dx));
    }
    final d = deckUnder(x, carY);
    return d == null ? y : max(y, d.y + r);
  }

  Deck? deckUnder(double x, double y) {
    for (final d in decks) {
      if (x >= d.x0 && x <= d.x1 && y > d.y + .15) return d;
    }
    return null;
  }

  double floor(double x, double y) => max(height(x), deckUnder(x, y)?.y ?? -1e9);

  /// Builds the road up to [x]. Features are placed first so ramps shape the heights.
  void ensure(double x) {
    final limit = stage.endless ? x + 200 : stage.length - (stage.hasBoss ? 60 : 14);
    while (_cursor < min(x + 120, limit)) {
      _feature(limit);
    }
    if (stage.hasBoss && !props.any((p) => p.x == limit + 6)) {
      // A boss fight always starts with something in the tank.
      _prop(Prop.fuel, limit + 6);
      _prop(Prop.repair, limit + 9);
    }
    while (startX + _h.length * _cell < x) {
      final px = startX + _h.length * _cell;
      var y = base(px);
      for (final r in ramps.reversed) {
        if (px >= r.x && px <= r.x + r.len) {
          final t = (px - r.x) / r.len;
          y += r.h * t * t * (1.6 - .6 * t);
        }
        if (r.x + r.len < px - 60) break;
      }
      _h.add(y);
    }
  }

  void _prop(Prop p, double x, [double? y]) => props.add(PropSpawn(p, x, y ?? base(x)));

  void _crowd(double x, double len, {Deck? deck}) {
    final r = regions[regionAt(x)];
    final hard = 1 + (stage.endless ? min(x / 2500, 1.6) : stage.step * .16);
    final n = (len * .36 * r.density * hard).round();
    final total = r.mix.reduce((a, b) => a + b);
    for (var i = 0; i < n; i++) {
      var pick = _rng.nextInt(total), k = 0;
      while (pick >= r.mix[k]) {
        pick -= r.mix[k++];
      }
      foeSpawns.add(FoeSpawn(Foe.values[k], x + _rng.nextDouble() * len, deck));
    }
  }

  void _feature(double limit) {
    final x = _cursor;
    final room = limit - x;
    _sinceFuel++;
    if (_sinceFuel > 7 && room > 10) {
      _sinceFuel = 0;
      _prop(Prop.fuel, x + 5);
      if (_rng.nextDouble() < .4) _prop(Prop.repair, x + 8);
      _cursor += 14;
      return;
    }
    switch (_rng.nextInt(10)) {
      case 0 || 1 when room > 90: // ramp to a bridge with loot
        final ramp = Ramp(x + 4, 13, 3.0);
        final x0 = ramp.x + ramp.len + 5, len = 30 + _rng.nextDouble() * 24;
        var y = base(ramp.x + ramp.len) + ramp.h - .4;
        for (var i = 0.0; i <= len; i += 2) {
          y = max(y, base(x0 + i) + 3.7);
        }
        // Too tall to reach from this ramp: keep the jump, skip the bridge.
        final ok = y <= base(ramp.x + ramp.len) + ramp.h + 1.3;
        ramps.add(ramp);
        if (ok) {
          final d = Deck(x0, x0 + len, y);
          decks.add(d);
          for (var i = 6.0; i < len - 3; i += 4) {
            _prop(Prop.cash, x0 + i, y);
          }
          if (_rng.nextBool()) _prop(Prop.fuel, x0 + len - 3, y);
          _crowd(x0 + 8, len - 12, deck: d);
          _crowd(x0, len);
        }
        _cursor = ok ? x0 + len + 10 : x0 + 16;
      case 2 || 3 when room > 40: // plain jump over a crowd
        final ramp = Ramp(x + 3, 9 + _rng.nextDouble() * 3, 1.7 + _rng.nextDouble() * .9);
        ramps.add(ramp);
        final end = ramp.x + ramp.len;
        _crowd(end + 1, 14);
        for (var i = 0; i < 4; i++) {
          _prop(Prop.cash, end + 3 + i * 2.6, base(end) + ramp.h + 1.3 + (i == 1 || i == 2 ? .5 : 0));
        }
        _cursor = end + 24;
      case 4: // crates
        final n = 2 + _rng.nextInt(3);
        for (var i = 0; i < n; i++) {
          _prop(Prop.crate, x + 4 + i * 1.1);
          if (i > 0) _prop(Prop.crate, x + 3.5 + i * 1.1, base(x + 4 + i * 1.1) + 1);
        }
        _crowd(x + 9, 10);
        _cursor += 24;
      case 5: // barrels inside a crowd
        _crowd(x + 2, 18);
        _prop(Prop.barrel, x + 7);
        _prop(Prop.barrel, x + 8);
        if (_rng.nextBool()) _prop(Prop.barrel, x + 15);
        _cursor += 26;
      case 6: // a dead car on the road
        _prop(Prop.wreck, x + 8);
        _crowd(x + 12, 12);
        _cursor += 28;
      default:
        final len = 16 + _rng.nextDouble() * 16;
        _crowd(x, len);
        _cursor += len + 4 + _rng.nextDouble() * 8;
    }
  }
}
