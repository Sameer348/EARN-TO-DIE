import 'dart:math';
import 'dart:ui';
import 'art.dart';

/// Colours and shapes of each region.
class Look {
  const Look(this.sky, this.far, this.mid, this.near, this.ground, this.deep, this.road, this.cap, this.sun, this.sunAt, this.haze);
  final List<Color> sky;
  final Color far, mid, near, ground, deep, road, cap, sun, haze;
  final Offset sunAt;
}

const looks = [
  Look([Color(0xFF3B2347), Color(0xFFC2523A), Color(0xFFF9BC62)], Color(0xFFB0524A), Color(0xFF7E3A44), Color(0xFF4F2736),
      Color(0xFF9C5D36), Color(0xFF3E2220), Color(0xFF463B38), Color(0xFFD98F4E), Color(0xFFFFE3A0), Offset(.7, .5), Color(0x66F9A45C)),
  Look([Color(0xFF0C1626), Color(0xFF1F4A60), Color(0xFFDB8650)], Color(0xFF2C5265), Color(0xFF1D384A), Color(0xFF122332),
      Color(0xFF49505A), Color(0xFF1B1E24), Color(0xFF2F333A), Color(0xFF7D8791), Color(0xFFFFC98A), Offset(.25, .62), Color(0x44E08A4F)),
  Look([Color(0xFF45688A), Color(0xFF93B4C9), Color(0xFFEAF1F1)], Color(0xFFA9C3D3), Color(0xFF7C9DB3), Color(0xFF4B6B82),
      Color(0xFFC7DAE5), Color(0xFF55738B), Color(0xFF5A6873), Color(0xFFFFFFFF), Color(0xFFFFFFFF), Offset(.6, .34), Color(0x77FFFFFF)),
  Look([Color(0xFF0D1C1A), Color(0xFF2B5638), Color(0xFFC3D65C)], Color(0xFF4C7A40), Color(0xFF2C5234), Color(0xFF173226),
      Color(0xFF4C4A2B), Color(0xFF15180F), Color(0xFF3A3726), Color(0xFF7FA03A), Color(0xFFF0F7A0), Offset(.5, .44), Color(0x66A8D050)),
  Look([Color(0xFF080B18), Color(0xFF2A2F55), Color(0xFFC4524C)], Color(0xFF3E3A5C), Color(0xFF282845), Color(0xFF16172B),
      Color(0xFF50545F), Color(0xFF171820), Color(0xFF2B2D36), Color(0xFF8A90A0), Color(0xFFFFD9C0), Offset(.8, .3), Color(0x44C4524C)),
];

/// One repeating skyline, in units where 1 is the screen height.
class _Layer {
  _Layer(this.path, this.lights);
  final Path path;
  final Path lights;
}

const _tile = 3.0;

class Backdrop {
  final _cache = <int, List<_Layer>>{};

  void paint(Canvas c, Size z, int region, double camX, double camY, double t) {
    final k = looks[region];
    c.drawRect(
        Offset.zero & z,
        Paint()..shader = Gradient.linear(Offset.zero, Offset(0, z.height * .82), k.sky, const [0, .5, 1]));
    final sun = Offset(k.sunAt.dx * z.width, k.sunAt.dy * z.height);
    glow(c, sun.dx, sun.dy, z.height * .55, k.sun.withValues(alpha: .38));
    c.drawCircle(sun, z.height * .075, Paint()..color = k.sun.withValues(alpha: .95));
    if (region == 1 || region == 4) {
      final star = Paint()..color = const Color(0x99FFFFFF);
      final rng = Random(3);
      for (var i = 0; i < 40; i++) {
        c.drawCircle(Offset(rng.nextDouble() * z.width, rng.nextDouble() * z.height * .35), rng.nextDouble() * 1.1 + .3, star);
      }
    }
    _clouds(c, z, k, camX, t);
    final layers = _cache[region] ??= [for (var i = 0; i < 3; i++) _build(region, i)];
    final cols = [k.far, k.mid, k.near];
    for (var i = 0; i < 3; i++) {
      final par = const [.0025, .007, .016][i];
      final off = (camX * par) % _tile;
      final base = z.height * const [.70, .77, .86][i] + camY * const [.3, .8, 1.8][i];
      c.save();
      c.translate(-off * z.height, base);
      c.scale(z.height);
      final p = Paint()
        ..shader = Gradient.linear(const Offset(0, -.45), const Offset(0, .1), [cols[i], Color.lerp(cols[i], k.sky[2], .35 - i * .1)!]);
      final n = (z.width / z.height / _tile).ceil() + 1;
      for (var j = 0; j < n; j++) {
        c.drawPath(layers[i].path, p);
        c.drawPath(layers[i].lights, Paint()..color = Color(region == 2 ? 0xDDF5FAFC : 0xCCFFC96A));
        c.translate(_tile, 0);
      }
      c.restore();
    }
    c.drawRect(Rect.fromLTRB(0, z.height * .5, z.width, z.height),
        Paint()..shader = Gradient.linear(Offset(0, z.height * .5), Offset(0, z.height), [k.haze.withValues(alpha: 0), k.haze]));
  }

  void _clouds(Canvas c, Size z, Look k, double camX, double t) {
    final rng = Random(11);
    final p = Paint()..color = Color.lerp(k.sky[1], k.sun, .35)!.withValues(alpha: .28);
    final span = z.width + z.height;
    for (var i = 0; i < 7; i++) {
      final w = z.height * (.3 + rng.nextDouble() * .5), y = z.height * (.08 + rng.nextDouble() * .34);
      final x = (rng.nextDouble() * span - camX * .8 - t * (3 + i)) % span - z.height * .5;
      c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x, y, w, w * .05), Radius.circular(w)), p);
      c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x + w * .2, y - w * .035, w * .5, w * .05), Radius.circular(w)), p);
    }
  }

  _Layer _build(int region, int depth) {
    final rng = Random(region * 10 + depth);
    double r(double a, double b) => a + rng.nextDouble() * (b - a);
    final p = Path()..addRect(const Rect.fromLTRB(0, 0, _tile + .002, 1.2));
    final l = Path();
    void box(double x, double y, double w, double h) => p.addRect(Rect.fromLTWH(x, y - h, w, h + .02));
    void tri(double x, double w, double h) => p.addPath(poly([x, .01, x + w * .5, -h, x + w, .01]), Offset.zero);
    final near = depth == 2;
    switch (region) {
      case 0: // mesas, then pylons and pumps
        for (var x = .05; x < _tile - .5; x += r(.4, .8)) {
          final w = r(.25, .55), h = r(.08, .26) * (1 - depth * .25);
          p.addPath(poly([x, .01, x + w * .14, -h * .5, x + w * .2, -h, x + w * .78, -h * .97, x + w * .86, -h * .45, x + w, .01]), Offset.zero);
        }
        if (depth > 0) {
          for (var x = .2; x < _tile; x += .75) {
            final h = near ? .3 : .17;
            p.addPath(poly([x - .035, 0, x - .006, -h, x + .006, -h, x + .035, 0, x + .024, 0, x, -h * .7, x - .024, 0]), Offset.zero);
            box(x - .05, -h * .82, .1, .006);
            box(x - .035, -h * .93, .07, .006);
          }
        }
      case 1: // towers with bitten tops and a few lit windows
        for (var x = 0.0; x < _tile - .12;) {
          final w = min(r(.08, .2), _tile - x), h = r(.16, .52) * (1 - depth * .22);
          final a = r(0, .05), b = r(0, .07);
          p.addPath(poly([x, .01, x, -h + a, x + w * .3, -h, x + w * .5, -h + b, x + w * .75, -h + b * .3, x + w, -h + a + b, x + w, .01]), Offset.zero);
          for (var yy = -h + .1; yy < -.03; yy += .028) {
            for (var xx = x + .015; xx < x + w - .02; xx += .026) {
              if (rng.nextDouble() < .1) l.addRect(Rect.fromLTWH(xx, yy, .011, .013));
            }
          }
          x += w + r(-.01, .04);
        }
      case 2: // peaks with snow caps, then pines
        if (near) {
          for (var x = 0.0; x < _tile - .1; x += r(.05, .13)) {
            final h = r(.12, .26);
            for (var i = 0; i < 3; i++) {
              p.addPath(poly([x, -h * i * .27, x + .045, -h * (.45 + i * .27), x + .09, -h * i * .27]), Offset.zero);
            }
          }
        } else {
          for (var x = -.05; x < _tile - .6; x += r(.25, .45)) {
            final w = r(.5, .85), h = r(.22, .5) * (1 - depth * .3);
            tri(x, w, h);
            l.addPath(poly([x + w * .5, -h, x + w * .37, -h * .74, x + w * .44, -h * .8, x + w * .5, -h * .7, x + w * .57, -h * .79, x + w * .64, -h * .72]), Offset.zero);
          }
        }
      case 3: // refinery, then dead trees
        if (depth == 0) {
          for (var x = .05; x < _tile - .3; x += r(.2, .45)) {
            final h = r(.15, .4);
            box(x, 0, .035, h);
            box(x + .06, 0, r(.08, .2), h * .4);
            if (rng.nextBool()) l.addOval(Rect.fromCircle(center: Offset(x + .017, -h - .008), radius: .009));
          }
        } else {
          for (var x = .1; x < _tile - .15; x += r(.14, .34)) {
            final h = r(.16, .32) * (near ? 1.15 : .8);
            p.addPath(
                poly([x - .014, .01, x - .006, -h * .55, x - .07, -h * .8, x - .003, -h * .66, x + .005, -h, x + .012, -h * .62, x + .08, -h * .88, x + .02, -h * .5, x + .018, .01]),
                Offset.zero);
          }
        }
      default: // cranes, container stacks, the ship
        if (depth == 0) {
          p.addPath(poly([1.1, .01, 1.0, -.12, 1.9, -.12, 1.98, -.17, 1.9, .01]), Offset.zero);
          box(1.12, -.11, .2, .13);
          box(1.2, -.23, .05, .08);
          for (var i = 0; i < 9; i++) {
            l.addRect(Rect.fromLTWH(1.05 + i * .09, -.085, .012, .01));
          }
        }
        for (var x = .1; x < _tile - .3; x += r(.3, .7)) {
          final h = r(.3, .5) * (1 - depth * .15);
          if (depth < 2) {
            box(x, 0, .014, h);
            box(x + .09, 0, .014, h);
            box(x - .14, -h, .34, .016);
            box(x - .1, -h + .1, .003, .1);
          }
          for (var i = 0; i < 3; i++) {
            for (var j = 0; j < 3 - i; j++) {
              if (rng.nextDouble() < .7) box(x + .13 + j * .1 + i * .03, -i * .04, .096, .038);
            }
          }
        }
    }
    return _Layer(p, l);
  }
}

/// Things standing beside the road. Base at the origin.
void drawDecor(Canvas c, int region, int cell, Look k) {
  final v = cell.abs() * 7 % 5, col = Color.lerp(k.near, k.ground, .35)!;
  switch (region) {
    case 0:
      if (v < 2) {
        limb(c, [0, .2, 0, -3.1], .42, const Color(0xFF5F7040));
        limb(c, [0, -1.3, .8, -1.4, .85, -2.3], .3, const Color(0xFF5F7040));
        if (v == 0) limb(c, [0, -1.8, -.7, -1.9, -.72, -2.6], .28, const Color(0xFF5F7040));
      } else if (v == 2) {
        _sign(c, const Color(0xFF3E6B57));
      } else {
        _pole(c, const Color(0xFF6A4A35));
      }
    case 1:
      if (v < 3) {
        limb(c, [0, .2, 0, -4.8, .3, -5.1, 1.3, -5.1], .12, const Color(0xFF5A626C));
        if (v == 0) {
          glow(c, 1.2, -4.9, 2.6, const Color(0x66FFC46A));
          fill(c, poly([.9, -5.0, 1.5, -5.0, 1.4, -4.85, 1.0, -4.85]), const Color(0xFFFFE9B0));
        }
      } else if (v == 3) {
        _sign(c, const Color(0xFF2F5F8F));
      } else {
        solid(c, poly([-1.4, .1, -1.1, -.9, 1.1, -.9, 1.4, .1]), const Color(0xFF8D9198));
        line(c, [-.9, -.45, .9, -.45], .16, const Color(0xFFC4351F));
      }
    case 2:
      if (v < 4) {
        limb(c, [0, .2, 0, -.8], .22, const Color(0xFF4A372B));
        for (var i = 0; i < 3; i++) {
          final w = 1.3 - i * .32, y = -.6 - i * 1.0;
          solid(c, poly([-w, y, 0, y - 1.7, w, y]), const Color(0xFF3F6259));
          fill(c, poly([-w * .5, y - .85, 0, y - 1.7, w * .5, y - .85, w * .2, y - .7, 0, y - .95, -w * .25, y - .7]), const Color(0xEEFFFFFF));
        }
      } else {
        _sign(c, const Color(0xFFB4552D));
      }
    case 3:
      if (v < 3) {
        limb(c, [0, .2, .1, -1.8, -.2, -3.4], .3, col);
        limb(c, [.08, -1.5, 1.0, -2.6], .16, col);
        limb(c, [0, -2.3, -.95, -3.1], .14, col);
      } else if (v == 3) {
        solid(c, rrect(-.9, -2.2, .9, .1, .2), const Color(0xFF7A7F4A));
        fill(c, poly([0, -1.7, .5, -.8, -.5, -.8]), hazard);
        line(c, [0, -1.4, 0, -1.1], .1, ink);
      } else {
        _sign(c, const Color(0xFF6B5A2E));
      }
    default:
      if (v < 3) {
        final cc = [const Color(0xFF9A3B2C), const Color(0xFF2F6276), const Color(0xFFB9862C)][v];
        solid(c, rrect(-2.6, -2.1, 2.6, .1, .04), cc);
        for (var i = 0; i < 9; i++) {
          line(c, [-2.3 + i * .57, -1.95, -2.3 + i * .57, -.05], .06, shade(cc, -.35));
        }
      } else {
        limb(c, [0, .2, 0, -5.0], .13, const Color(0xFF5A6070));
        glow(c, 0, -5.0, 2.8, const Color(0x55FFB080));
        fill(c, rrect(-.6, -5.15, .6, -4.95, .04), const Color(0xFFFFE2C8));
      }
  }
}

void _pole(Canvas c, Color col) {
  limb(c, [0, .2, 0, -5.2], .15, col);
  limb(c, [-.9, -4.7, .9, -4.7], .12, col);
  for (final x in [-.75, .75]) {
    fill(c, disc(x, -4.88, .1), const Color(0xFFE8E0D0));
  }
}

void _sign(Canvas c, Color col) {
  limb(c, [-.7, .2, -.7, -2.2], .12, const Color(0xFF6A6E73));
  limb(c, [.7, .2, .7, -2.2], .12, const Color(0xFF6A6E73));
  c.save();
  c.translate(0, -2.5);
  c.rotate(-.05);
  solid(c, rrect(-1.4, -.7, 1.4, .6, .1), col);
  line(c, [-1.0, -.3, .5, -.3], .13, const Color(0xCCF1E8D6));
  line(c, [-1.0, .1, .1, .1], .13, const Color(0xCCF1E8D6));
  line(c, [.6, .1, 1.05, .1, .85, -.12], .1, const Color(0xCCF1E8D6));
  c.restore();
}
