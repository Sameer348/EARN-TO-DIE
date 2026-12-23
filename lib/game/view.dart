import 'dart:math';
import 'dart:ui' as ui;
import 'package:flutter/animation.dart';
import 'package:flutter/painting.dart';
import 'art.dart';
import 'car.dart';
import 'catalog.dart';
import 'scenery.dart';
import 'track.dart';
import 'world.dart';

enum Fx { goo, gib, smoke, spark, fire, dust, chunk, ring, text }

class Particle {
  Particle(this.kind, this.x, this.y, this.vx, this.vy, this.size, this.max, this.color, [this.text]);
  final Fx kind;
  double x, y, vx, vy, age = 0, rot = 0;
  final double size, max;
  final Color color;
  final TextPainter? text;
}

/// Camera, particles and drawing for one run. Never changes the simulation.
class GameView {
  GameView(this.world, {required this.shake});
  final World world;
  final bool shake;
  final parts = <Particle>[];
  final sprites = ZombieSprites();
  final backdrop = Backdrop();
  final _rng = Random();
  double camX = 0, camY = 0, tall = 11, _quake = 0, t = 0, mess = 0, aim = 0;
  double _smoke = 0;

  double _r(double a, double b) => a + _rng.nextDouble() * (b - a);

  void _add(Fx k, double x, double y, double vx, double vy, double size, double life, Color c, [TextPainter? text]) {
    if (parts.length > 380) parts.removeAt(0);
    parts.add(Particle(k, x, y, vx, vy, size, life, c, text));
  }

  void say(String s, double x, double y, Color c, [double size = .8]) {
    final p = TextPainter(
        text: TextSpan(
            text: s,
            style: TextStyle(
                fontFamily: 'Oswald', fontWeight: FontWeight.w600, fontSize: 40, color: c,
                shadows: const [Shadow(color: ink, blurRadius: 1, offset: Offset(2, 3)), Shadow(color: ink, blurRadius: 6)])),
        textDirection: TextDirection.ltr)
      ..layout();
    _add(Fx.text, x, y, 0, 1.5, size, 1.2, c, p);
  }

  void onEvent(Event e) {
    final c = world.car;
    switch (e.kind) {
      case Ev.kill:
        mess = min(1, mess + .03);
        final n = e.foe == Foe.brute ? 16 : 8;
        for (var i = 0; i < n; i++) {
          _add(Fx.goo, e.x, e.y + _r(-.5, .6), c.vx * .5 + _r(-3, 7), _r(1, 9), _r(.06, .2), _r(.5, 1), i.isEven ? goo : const Color(0xFF6E9E2A));
        }
        for (var i = 0; i < 4; i++) {
          _add(Fx.gib, e.x, e.y, c.vx * .7 + _r(-2, 8), _r(3, 11), _r(.14, .3) * (e.foe == Foe.brute ? 1.7 : 1), _r(.9, 1.5),
              const [Color(0xFF8FA868), Color(0xFFA6462F), Color(0xFF3E4652), Color(0xFFD0A23E)][i]);
        }
      case Ev.explode:
        _quake = max(_quake, .5);
        _add(Fx.ring, e.x, e.y, 0, 0, e.v, .35, const Color(0xFFFFE2A0));
        for (var i = 0; i < 16; i++) {
          final a = _r(0, 2 * pi), v = _r(2, 11);
          _add(Fx.fire, e.x, e.y, cos(a) * v, sin(a) * v + 2, _r(.4, 1), _r(.3, .7), i.isEven ? const Color(0xFFFFC21A) : const Color(0xFFFF6A2A));
        }
        for (var i = 0; i < 7; i++) {
          _add(Fx.smoke, e.x + _r(-1, 1), e.y + _r(0, 1), _r(-1, 1), _r(1, 3), _r(.6, 1.2), _r(.8, 1.5), const Color(0xFF2A2523));
        }
      case Ev.crate:
        final wreck = e.v > 1;
        for (var i = 0; i < (wreck ? 14 : 7); i++) {
          _add(Fx.chunk, e.x + _r(-.4, .4), e.y + _r(-.3, .5), c.vx * .6 + _r(-3, 6), _r(2, 8), _r(.12, .34), _r(.7, 1.3),
              wreck ? const Color(0xFF5B4A44) : const Color(0xFFA9743F));
        }
      case Ev.hit || Ev.bossHit:
        _quake = max(_quake, .1 * e.v);
        for (var i = 0; i < 4 * e.v; i++) {
          _add(Fx.spark, e.x, e.y, _r(-8, 6), _r(1, 8), .05, _r(.2, .5), const Color(0xFFFFE27A));
        }
        if (e.v >= 2 && _rng.nextDouble() < .6) {
          _add(Fx.chunk, e.x, e.y, _r(-6, 2), _r(4, 9), .3, 1.4, const Color(0xFF7C7F82));
        }
      case Ev.slam:
        _quake = .6;
        for (var i = 0; i < 14; i++) {
          _add(Fx.dust, e.x + _r(-2, 2), e.y, _r(-7, 7), _r(1, 5), _r(.4, .9), _r(.5, 1), const Color(0xFFBFA58A));
        }
      case Ev.bossDown:
        _quake = 1;
        for (var i = 0; i < 60; i++) {
          _add(Fx.goo, e.x + _r(-1.2, 1.2), e.y + _r(-1, 2), _r(-12, 12), _r(2, 15), _r(.1, .36), _r(.8, 1.6), i.isEven ? goo : const Color(0xFF6E9E2A));
        }
        _add(Fx.ring, e.x, e.y, 0, 0, 9, .6, goo);
        say(e.text!, e.x - 3, e.y + 3, hazard, 1.3);
      case Ev.land:
        _quake = max(_quake, min(.5, e.v * .03));
        for (var i = 0; i < 8; i++) {
          _add(Fx.dust, e.x + _r(-1.5, 1.5), e.y - 1, _r(-4, 4), _r(1, 3), _r(.3, .7), .7, const Color(0xFFBFA58A));
        }
      case Ev.scrape:
        _add(Fx.spark, e.x + _r(-1, 1), e.y, _r(-6, 0), _r(1, 5), .05, .4, const Color(0xFFFFE27A));
      case Ev.pickup:
        say(e.text!, e.x, e.y + .8, e.v > 0 ? const Color(0xFFFFFFFF) : hazard, e.v > 0 ? .9 : .6);
      case Ev.flip || Ev.air:
        say(e.text!, e.x, e.y + 3, hazard, 1.15);
      case Ev.combo:
        say('COMBO ${e.text}', e.x, e.y + 1, goo, 1);
      case Ev.recover:
        say(e.text!, e.x, e.y + 2, const Color(0xFFF1E8D6), .8);
      case Ev.shot:
        if (world.bullets.isNotEmpty) {
          final b = world.bullets.last;
          aim = -atan2(b.ty - b.y, b.tx - b.x) + c.a;
        }
      case Ev.acid || Ev.end:
        break;
    }
  }

  void update(double dt) {
    t += dt;
    final c = world.car;
    final want = 9.6 + min(c.speed, 32) * .11 + c.s.spec.len * .18 + (world.boss != null && !world.boss!.dead && world.boss!.x - c.x < 30 ? 1.5 : 0);
    tall += (want - tall) * min(1, dt * 1.6);
    camX = c.x;
    final look = c.y + .6;
    camY += (look - camY) * min(1, dt * 7);
    _quake = max(0, _quake - dt * 1.7);

    final hurt = 1 - world.hull / world.stats.hull;
    final (bx, by) = c.world(-c.s.spec.len / 2 - .4, -c.s.spec.h * .3);
    final (nx, ny) = c.world(c.s.spec.len * .32, c.s.spec.h * .2);
    if (world.boosting) {
      for (var i = 0; i < 2; i++) {
        _add(Fx.fire, bx, by, c.vx - cos(c.a) * _r(9, 15), c.vy - sin(c.a) * 12 + _r(-1, 1), _r(.25, .5), _r(.12, .25),
            i == 0 ? const Color(0xFF6FC8FF) : const Color(0xFFFFFFFF));
      }
    }
    if ((_smoke -= dt) < 0) {
      _smoke = .07;
      if (hurt > .5) _add(Fx.smoke, nx, ny, c.vx * .5, _r(1, 2.4), _r(.3, .6), 1, hurt > .75 ? const Color(0xFF1D1917) : const Color(0xFF6B6460));
      if (hurt > .78) _add(Fx.fire, nx, ny, c.vx * .85, _r(1, 3), _r(.25, .45), .3, const Color(0xFFFF8A2A));
      for (final w in c.wheels) {
        if (w.grounded && c.speed > 5) {
          _add(Fx.dust, w.x, w.y - c.s.spec.r * .9, c.vx * .25, _r(.4, 1.6), _r(.2, .45), .6, looks[world.track.regionAt(c.x)].cap);
        }
      }
    }
    for (final p in parts) {
      p.age += dt;
      if (p.kind == Fx.ring) continue;
      final heavy = p.kind == Fx.goo || p.kind == Fx.gib || p.kind == Fx.chunk || p.kind == Fx.spark;
      if (heavy) {
        p.vy -= Car.gravity * 1.3 * dt;
        p.rot += p.vx * dt * 1.4;
        final g = world.track.height(p.x);
        if (p.y < g && p.vy < 0) {
          p.y = g;
          p.vy *= -.3;
          p.vx *= .5;
        }
      } else if (p.kind != Fx.text) {
        p.vx *= 1 - 2 * dt;
        p.vy *= 1 - 2 * dt;
      }
      p.x += p.vx * dt;
      p.y += p.vy * dt;
    }
    parts.removeWhere((p) => p.age >= p.max);
  }

  void paint(Canvas c, Size z) {
    final region = world.track.regionAt(world.car.x), k = looks[region];
    // Tall enough for jumps, and never less than 19 m of road.
    final width = max(19.0, tall * z.width / z.height);
    final ppm = z.width / width, viewH = z.height / ppm;
    backdrop.paint(c, z, region, camX, camY, t);
    c.save();
    c.scale(ppm);
    if (shake && _quake > 0) c.translate(sin(t * 71) * _quake * .35, cos(t * 83) * _quake * .35);
    // Car sits left of centre; the road ahead gets the space.
    final x0 = camX - width * .33, x1 = x0 + width;
    c.translate(-x0, camY + viewH * .585);
    _decor(c, region, k, x0, x1);
    _decks(c, x0, x1);
    _ground(c, k, x0, x1, camY - viewH);
    _finish(c, x1);
    for (final i in world.items) {
      if (i.x < x0 - 3 || i.x > x1 + 3) continue;
      c.save();
      c.translate(i.x, -i.y);
      if (i.kind == Prop.wreck) c.rotate(-atan(world.track.slope(i.x)));
      drawProp(c, i.kind, t + i.x);
      c.restore();
    }
    for (final e in world.enemies) {
      if (e.x < x0 - 3 || e.x > x1 + 4) continue;
      c.save();
      c.translate(e.x, -e.y);
      if (e.kind == Foe.boss) {
        if (e.wind > 0) glow(c, -2.6, -.2, 3.2 * (1 - e.wind / .85) + .5, const Color(0x88FF5030));
        if (world.car.x > e.x) c.scale(-1, 1);
        drawZombie(c, e.kind, e.t * 3, e.seed, wind: e.wind > 0 ? 1 - e.wind / .85 : max(0, (-e.wind - 1.5) / .3));
      } else {
        sprites.draw(c, e, world.car.x > e.x);
      }
      c.restore();
    }
    _car(c);
    for (final a in world.acids) {
      glow(c, a.x, -a.y, .7, const Color(0x88C6E05A));
      fill(c, disc(a.x, -a.y, .2), const Color(0xFFD9F06A));
    }
    for (final b in world.bullets) {
      final f = 1 - b.life / .07;
      line(c, [b.x + (b.tx - b.x) * f * .6, -(b.y + (b.ty - b.y) * f * .6), b.tx, -b.ty], .06, const Color(0xDDFFF0B0));
      glow(c, b.x + .9, -b.y, .8, const Color(0xBBFFC24A));
    }
    _particles(c);
    c.restore();
    _weather(c, z, region, ppm);
  }

  void _car(Canvas c) {
    final car = world.car, id = cars.indexOf(car.s.spec);
    // Soft contact shadow.
    final g = world.track.floor(car.x, car.y), hgt = (car.y - g).clamp(0.0, 8.0);
    c.drawOval(Rect.fromCenter(center: Offset(car.x, -g + .04), width: car.s.spec.len * (1.1 - hgt * .07), height: .3),
        Paint()..color = ink.withValues(alpha: .4 * (1 - hgt / 8)));
    for (final w in car.wheels) {
      c.save();
      c.translate(w.x, -w.y);
      drawWheel(c, car.s.spec.r, w.spin, car.s.lv[1], id);
      c.restore();
    }
    c.save();
    c.translate(car.x, -car.y);
    c.rotate(-car.a);
    // Headlight beam in the dark regions.
    final r = world.track.regionAt(car.x);
    if (r == 1 || r == 3 || r == 4) {
      final nose = Offset(car.s.spec.len / 2, car.s.spec.h * .22);
      c.drawPath(
          poly([nose.dx, nose.dy - .05, nose.dx + 11, nose.dy - 1.4, nose.dx + 11, nose.dy + 2.2, nose.dx, nose.dy + .1]),
          Paint()
            ..blendMode = BlendMode.plus
            ..shader = ui.Gradient.linear(nose, nose + const Offset(11, 0), [const Color(0x55FFE9A8), const Color(0x00FFE9A8)]));
    }
    drawBody(c, id, car.s.lv, hurt: 1 - world.hull / world.stats.hull, mess: mess, aim: aim, t: t);
    c.restore();
    // Wheels again in front of the arches, clipped by nothing: they are the nearest thing.
    for (final w in car.wheels) {
      c.save();
      c.translate(w.x, -w.y);
      drawWheel(c, car.s.spec.r, w.spin, car.s.lv[1], id);
      c.restore();
    }
  }

  void _ground(Canvas c, Look k, double x0, double x1, double bottom) {
    final tr = world.track;
    final top = <double>[];
    for (var x = (x0 * 2).floor() / 2 - .5; x < x1 + 1; x += .25) {
      top
        ..add(x)
        ..add(-tr.height(x));
    }
    final low = -bottom + 6;
    final body = poly([...top, x1 + 1, low, x0 - 1, low]);
    var hi = 1e9;
    for (var i = 1; i < top.length; i += 2) {
      hi = min(hi, top[i]);
    }
    c.drawPath(body, Paint()..shader = ui.Gradient.linear(Offset(0, hi), Offset(0, hi + 9), [k.ground, k.deep]));
    c.save();
    c.clipPath(body);
    // Buried rocks, pipes and bones.
    for (var i = (x0 / 2.3).floor() - 1; i * 2.3 < x1 + 2; i++) {
      final r = Random(i * 31 + 7), x = i * 2.3 + r.nextDouble() * 1.6, y = -tr.height(x) + 1.3 + r.nextDouble() * 4.5;
      final s = .18 + r.nextDouble() * .5, col = Color.lerp(k.ground, k.deep, r.nextDouble() * .7 + .1)!;
      if (i % 9 == 0) {
        line(c, [x - .3, y, x + .3, y + .1], .1, const Color(0x99F1E8D6));
        for (final o in [-.32, .32]) {
          fill(c, disc(x + o, y - .04 + o * .16, .09), const Color(0x99F1E8D6));
        }
      } else {
        fill(c, poly([x - s, y, x - s * .5, y - s * .55, x + s * .4, y - s * .6, x + s, y - s * .1, x + s * .5, y + s * .45, x - s * .6, y + s * .4]), shade(col, i.isEven ? .1 : -.25));
      }
    }
    Path band(double dy) => poly(top, close: false).shift(Offset(0, dy));
    Paint st(double w, Color col) => Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = w
      ..strokeJoin = StrokeJoin.round
      ..color = col;
    c.drawPath(band(.62), st(.22, shade(k.ground, -.3)));
    c.drawPath(band(.24), st(.6, k.road));
    c.drawPath(band(.03), st(.13, k.cap));
    // Cracks and painted dashes in the road edge.
    for (var i = (x0 / 3).floor(); i * 3 < x1 + 1; i++) {
      final x = i * 3.0, y = -tr.height(x), sl = -tr.slope(x);
      line(c, [x, y + .3, x + 1.1, y + .3 + sl * 1.1], .07, const Color(0x66F1E8D6));
      final r = Random(i);
      line(c, [x + 1.8, y + sl * 1.8 + .12, x + 1.7 + r.nextDouble() * .3, y + sl * 1.8 + .5], .04, ink);
    }
    c.restore();
    c.drawPath(poly(top, close: false), st(.06, ink));
    // Ramps get a plank and steel face.
    for (final r in tr.ramps) {
      if (r.x + r.len < x0 || r.x > x1) continue;
      final p = <double>[];
      for (var x = r.x; x <= r.x + r.len - .25; x += .5) {
        p
          ..add(x)
          ..add(-tr.height(x));
      }
      final ex = r.x + r.len - .1, ey = -tr.height(r.x + r.len - .25);
      p
        ..add(ex)
        ..add(ey);
      final under = [
        for (var x = r.x + r.len; x > r.x; x -= .5) ...[min(x, ex), -tr.base(x) + .12]
      ];
      solid(c, poly([...p, ...under]), const Color(0xFF6B4A33), lit: .05);
      line(c, p, .22, ink);
      line(c, p, .13, hazard);
      for (var i = 0; i + 3 < p.length; i += 4) {
        line(c, [p[i], p[i + 1], p[i + 2], p[i + 3]], .13, ink);
      }
      limb(c, [ex - .3, ey + .2, ex - .3, ey + r.h], .14, const Color(0xFF82868B));
      limb(c, [ex - 2.4, ey + 1.1, ex - .3, ey + r.h - .1], .1, const Color(0xFF82868B));
    }
  }

  void _decks(Canvas c, double x0, double x1) {
    for (final Deck d in world.track.decks) {
      if (d.x1 < x0 || d.x0 > x1) continue;
      for (var x = d.x0 + 2.5; x < d.x1; x += 9) {
        limb(c, [x, -d.y + .4, x, -world.track.height(x) + .4], .45, const Color(0xFF5E6268));
        limb(c, [x, -d.y + 1.4, x + 1.5, -d.y + .5], .16, const Color(0xFF5E6268));
        limb(c, [x, -d.y + 1.4, x - 1.5, -d.y + .5], .16, const Color(0xFF5E6268));
      }
      solid(c, poly([d.x0, -d.y, d.x1, -d.y, d.x1 - .3, -d.y + .55, d.x0 + .3, -d.y + .55]), const Color(0xFF7A7F86));
      line(c, [d.x0 + .1, -d.y + .05, d.x1 - .1, -d.y + .05], .1, const Color(0xFFC9CCD0));
      for (var x = d.x0 + 1; x < d.x1 - .5; x += 2.4) {
        line(c, [x, -d.y + .3, x + 1, -d.y + .3], .08, hazard);
      }
    }
  }

  void _decor(Canvas c, int region, Look k, double x0, double x1) {
    for (var i = (x0 / 13).floor() - 1; i * 13 < x1 + 6; i++) {
      final x = i * 13.0 + (i * 37 % 7);
      if (world.track.ramps.any((r) => x > r.x - 2 && x < r.x + r.len + 3)) continue;
      c.save();
      c.translate(x, -world.track.height(x) + .15);
      drawDecor(c, region, i, k);
      c.restore();
    }
  }

  void _finish(Canvas c, double x1) {
    final x = world.stage.length;
    if (world.stage.endless || x > x1 + 6) return;
    final y = -world.track.height(x);
    limb(c, [x, y, x, y - 6], .26, const Color(0xFF82868B));
    limb(c, [x + 5, y, x + 5, y - 6], .26, const Color(0xFF82868B));
    solid(c, rrect(x - .4, y - 6.9, x + 5.4, y - 5.5, .1), const Color(0xFF2E7D55));
    final p = TextPainter(
        text: const TextSpan(text: 'SAFE HOUSE', style: TextStyle(fontFamily: 'Oswald', fontWeight: FontWeight.w600, fontSize: 40, color: Color(0xFFF1E8D6))),
        textDirection: TextDirection.ltr)
      ..layout();
    c.save();
    c.translate(x + 2.5, y - 6.2);
    c.scale(.02);
    p.paint(c, Offset(-p.width / 2, -p.height / 2));
    c.restore();
    p.dispose();
  }

  void _particles(Canvas c) {
    for (final p in parts) {
      final f = p.age / p.max, o = Offset(p.x, -p.y);
      switch (p.kind) {
        case Fx.smoke || Fx.dust:
          c.drawCircle(o, p.size * (.6 + f * 1.5), Paint()..color = p.color.withValues(alpha: (1 - f) * .4));
        case Fx.fire:
          c.drawCircle(o, p.size * (1 - f * .7), Paint()..color = p.color.withValues(alpha: (1 - f) * .9));
        case Fx.goo:
          c.drawCircle(o, p.size * (1 - f * .4), Paint()..color = p.color);
        case Fx.spark:
          line(c, [p.x, -p.y, p.x - p.vx * .035, -p.y + p.vy * .035], p.size, p.color.withValues(alpha: 1 - f));
        case Fx.ring:
          c.drawCircle(
              o,
              p.size * (.3 + .7 * Curves.easeOut.transform(f)),
              Paint()
                ..style = PaintingStyle.stroke
                ..strokeWidth = .5 * (1 - f)
                ..color = p.color.withValues(alpha: 1 - f));
        case Fx.gib || Fx.chunk:
          c.save();
          c.translate(p.x, -p.y);
          c.rotate(p.rot);
          final s = p.size;
          final path = p.kind == Fx.gib ? rrect(-s, -s * .45, s, s * .45, s * .4) : poly([-s, -s * .3, s * .8, -s * .5, s, s * .3, -s * .7, s * .4]);
          c.drawPath(path, Paint()..color = p.color.withValues(alpha: min(1, (1 - f) * 3)));
          c.drawPath(
              path,
              Paint()
                ..style = PaintingStyle.stroke
                ..strokeWidth = .05
                ..color = ink.withValues(alpha: min(1, (1 - f) * 3)));
          c.restore();
        case Fx.text:
          final tp = p.text!, pop = p.age < .12 ? .8 + p.age / .12 * .2 : 1.0;
          if (f > .75 && !p.vy.isNaN) p.vy = 4;
          c.save();
          c.translate(p.x, -p.y);
          c.scale(p.size / 40 * pop);
          tp.paint(c, Offset(-tp.width / 2, -tp.height / 2));
          c.restore();
      }
    }
  }

  void _weather(Canvas c, Size z, int region, double ppm) {
    if (region == 1) return;
    final rng = Random(region), slide = camX * ppm;
    final n = const [16, 0, 70, 30, 80][region];
    for (var i = 0; i < n; i++) {
      final sx = rng.nextDouble(), sy = rng.nextDouble(), d = .5 + rng.nextDouble() * .7;
      double wrap(double v, double m) => v % m;
      switch (region) {
        case 0:
          final o = Offset(wrap(sx * z.width - slide * d - t * 30, z.width), wrap(sy * z.height + sin(t + i) * 12, z.height));
          c.drawCircle(o, d * 1.6, Paint()..color = const Color(0x55FFE0A8));
        case 2:
          final o = Offset(wrap(sx * z.width - slide * d - t * 40, z.width), wrap(sy * z.height + t * 70 * d, z.height));
          c.drawCircle(o, d * 2.4, Paint()..color = const Color(0xCCFFFFFF));
        case 3:
          final o = Offset(wrap(sx * z.width - slide * d, z.width), wrap(sy * z.height - t * 18 * d, z.height));
          c.drawCircle(o, d * 5, Paint()..color = const Color(0x22D8FF70));
          c.drawCircle(o, d * 1.7, Paint()..color = const Color(0xAAE4FF8A));
        default:
          final o = Offset(wrap(sx * z.width - slide * d - t * 200, z.width), wrap(sy * z.height + t * 900 * d, z.height));
          c.drawLine(o, o + const Offset(-5, 20), Paint()
            ..strokeWidth = 1.1
            ..color = const Color(0x55BFD0F0));
      }
    }
  }

  void dispose() {
    sprites.dispose();
    for (final p in parts) {
      p.text?.dispose();
    }
  }
}
