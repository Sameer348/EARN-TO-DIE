import 'dart:math';
import 'catalog.dart';
import 'track.dart';

class Wheel {
  Wheel(this.lx);
  final double lx;
  double drop = 0, spin = 0, x = 0, y = 0;
  bool grounded = false;
}

/// Rigid body on two sprung wheels, integrated per unit of mass.
class Car {
  Car(this.s, this.x, this.y)
      : wheels = [Wheel(-s.spec.base / 2), Wheel(s.spec.base / 2)];
  final CarStats s;
  final List<Wheel> wheels;
  double x, y, vx = 0, vy = 0;

  /// Angle, counter-clockwise, so positive lifts the nose.
  double a = 0, w = 0;
  bool scraping = false;

  /// Seconds since anything touched the road.
  double air = 0;

  /// Hardest body hit against the ground in the last step, m/s.
  double impact = 0;

  static const gravity = 11.0, _k = 52.0, _c = 5.2;

  bool get grounded => wheels.any((w) => w.grounded);
  double get speed => sqrt(vx * vx + vy * vy);

  (double, double) world(double lx, double ly) =>
      (x + lx * cos(a) - ly * sin(a), y + lx * sin(a) + ly * cos(a));

  void step(double dt, Track t, {required double gas, required bool brake, required bool boost, required double mu, required double drag}) {
    final spec = s.spec;
    var fx = 0.0, fy = -gravity, tq = 0.0;
    final inertia = (spec.len * spec.len + spec.h * spec.h) / 12 * 1.15;
    final ca = cos(a), sa = sin(a);
    final rest = spec.clear;

    void force(double rx, double ry, double x, double y, [double arm = 1]) {
      fx += x;
      fy += y;
      tq += rx * y - ry * x * arm;
    }

    for (final wh in wheels) {
      final (mx, my) = world(wh.lx, -spec.h * .32);
      wh.grounded = false;
      var comp = 0.0;
      final cx = mx + sa * rest, cy = my - ca * rest;
      if (ca > .35) {
        final depth = t.wheelFloor(cx, spec.r, y) - cy;
        if (depth > 0) {
          comp = min(depth, rest);
          final onDeck = t.deckUnder(cx, y) != null && t.floor(cx, y) > t.height(cx);
          final sl = onDeck ? 0.0 : t.slope(cx).clamp(-1.4, 1.4);
          final l = sqrt(1 + sl * sl), nx = -sl / l, ny = 1 / l;
          final rx = cx - x, ry = cy - y;
          final pvx = vx - w * ry, pvy = vy + w * rx;
          final vn = pvx * nx + pvy * ny, vt = pvx * ny - pvy * nx;
          var n = _k * depth - _c * vn;
          if (depth > rest) n += 260 * (depth - rest);
          if (n > 0) {
            wh.grounded = true;
            var drive = 0.0;
            if (brake) {
              drive = vt > .6 ? -7.5 : -s.accel * .45 * (1 + vt / 6).clamp(0, 1);
            } else {
              drive = gas * s.accel * max(0, 1 - pow(max(vt, 0) / s.top, 2));
            }
            drive = drive / 2 - drag * .5 * vt.sign * min(1, vt.abs()) - .004 * vt * vt.abs();
            final lim = mu * s.grip * n;
            drive = drive.clamp(-lim, lim);
            force(rx, ry, nx * n, ny * n);
            force(rx, ry, ny * drive, -nx * drive, .4);
          }
          wh.spin += vt / spec.r * dt;
        }
      }
      if (!wh.grounded) wh.spin += (gas * 28 - (brake ? 14 : 0)) * dt;
      wh.drop += ((rest - comp) - wh.drop) * min(1, dt * 30);
      final (wx, wy) = world(wh.lx, -spec.h * .32 - wh.drop);
      wh.x = wx;
      wh.y = wy;
    }

    scraping = false;
    impact = 0;
    final hl = spec.len / 2, hh = spec.h / 2;
    for (final (lx, ly) in [(-hl, -hh * .5), (hl, -hh * .5), (-hl * .7, hh), (hl * .45, hh)]) {
      final (px, py) = world(lx, ly);
      final depth = t.floor(px, y) - py;
      if (depth <= 0) continue;
      scraping = true;
      final rx = px - x, ry = py - y;
      final pvx = vx - w * ry, pvy = vy + w * rx;
      impact = max(impact, -pvy);
      final n = max(0.0, 90 * depth - 7 * pvy);
      force(rx, ry, -pvx.sign * min(n * .3, pvx.abs() * 3), n);
    }

    if (boost) {
      fx += ca * s.nitroAccel;
      fy += sa * s.nitroAccel;
    }
    var spin = tq / inertia;
    if (grounded || scraping) {
      air = 0;
    } else {
      air += dt;
      // Short hops level themselves out; only a real jump hands over the tilt.
      final tilt = ((air - .3) / .25).clamp(0.0, 1.0);
      if (gas > 0 && !brake) spin += 11.5 * tilt;
      if (brake) spin -= 11.5 * tilt;
      spin -= w * (1.3 + 3 * (1 - tilt)) + sin(a) * (gas == 0 && !brake ? 4 : 6 * (1 - tilt));
    }
    vx += fx * dt;
    vy += fy * dt;
    w = (w + spin * dt).clamp(-9.0, 9.0);
    x += vx * dt;
    y += vy * dt;
    a += w * dt;
  }
}
