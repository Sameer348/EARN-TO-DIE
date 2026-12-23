import 'dart:math';
import 'dart:ui';
import 'catalog.dart';
import 'track.dart';
import 'world.dart';

/// Code-drawn art. Local space is metres with y pointing down.

const ink = Color(0xFF17130F);
const hazard = Color(0xFFFFC21A);
const goo = Color(0xFF9BD13C);

final _outline = Paint()
  ..style = PaintingStyle.stroke
  ..strokeWidth = .07
  ..strokeJoin = StrokeJoin.round
  ..strokeCap = StrokeCap.round
  ..color = ink;

Path poly(List<double> p, {bool close = true}) {
  final path = Path()..moveTo(p[0], p[1]);
  for (var i = 2; i < p.length; i += 2) {
    path.lineTo(p[i], p[i + 1]);
  }
  if (close) path.close();
  return path;
}

Color shade(Color c, double k) => k < 0 ? Color.lerp(c, const Color(0xFF120E14), -k)! : Color.lerp(c, const Color(0xFFFFF3DC), k)!;

/// Fills with a top-lit gradient and inks the edge.
void solid(Canvas c, Path p, Color col, {double lit = .22, bool edge = true}) {
  final b = p.getBounds();
  c.drawPath(
      p,
      Paint()
        ..shader = Gradient.linear(b.topCenter, b.bottomCenter, [shade(col, lit), col, shade(col, -.38)], const [0, .42, 1]));
  if (edge) c.drawPath(p, _outline);
}

void fill(Canvas c, Path p, Color col) => c.drawPath(p, Paint()..color = col);

void line(Canvas c, List<double> p, double w, Color col) => c.drawPath(
    poly(p, close: false),
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = w
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = col);

void limb(Canvas c, List<double> p, double w, Color col) {
  line(c, p, w + .1, ink);
  line(c, p, w, col);
}

Path rrect(double l, double t, double r, double b, double rad) =>
    Path()..addRRect(RRect.fromLTRBR(l, t, r, b, Radius.circular(rad)));
Path disc(double x, double y, double r) => Path()..addOval(Rect.fromCircle(center: Offset(x, y), radius: r));

void glow(Canvas c, double x, double y, double r, Color col) => c.drawCircle(
    Offset(x, y),
    r,
    Paint()
      ..blendMode = BlendMode.plus
      ..shader = Gradient.radial(Offset(x, y), r, [col, col.withValues(alpha: 0)]));

// ---------------------------------------------------------------- vehicles

const _paint = [
  Color(0xFFB4552D), Color(0xFFE0912A), Color(0xFF3E7C74), Color(0xFFE9E1CF), Color(0xFFF2B01E), Color(0xFF8E2323),
];

void drawWheel(Canvas c, double r, double spin, int tyres, int car) {
  if (tyres >= 3) {
    // Studs show the tyre upgrade.
    for (var i = 0; i < 10; i++) {
      final a = spin + i * pi / 5;
      line(c, [cos(a) * r * .8, sin(a) * r * .8, cos(a) * r * 1.09, sin(a) * r * 1.09], .07, const Color(0xFFC9CCD0));
    }
  }
  c.drawCircle(Offset.zero, r, Paint()..color = ink);
  c.drawCircle(Offset.zero, r * .9, Paint()..color = const Color(0xFF34302F));
  c.save();
  c.rotate(spin);
  final lug = Paint()
    ..color = ink
    ..strokeWidth = .05;
  for (var i = 0; i < 12; i++) {
    final a = i * pi / 6;
    c.drawLine(Offset(cos(a) * r * .74, sin(a) * r * .74), Offset(cos(a) * r, sin(a) * r), lug);
  }
  solid(c, disc(0, 0, r * .56), car == 5 || car == 3 ? const Color(0xFFB9BEC4) : const Color(0xFF8D8478));
  for (var i = 0; i < 5; i++) {
    final a = i * 2 * pi / 5;
    c.drawCircle(Offset(cos(a) * r * .33, sin(a) * r * .33), r * .09, Paint()..color = ink);
  }
  c.drawCircle(Offset.zero, r * .12, Paint()..color = const Color(0xFFE8E0D0));
  c.restore();
}

void _glass(Canvas c, List<double> p, double broken, [Offset? driver]) {
  final path = poly(p);
  solid(c, path, const Color(0xFF274750), lit: .3);
  final b = path.getBounds();
  c.save();
  c.clipPath(path);
  if (driver != null) _driver(c, driver.dx, driver.dy);
  fill(c, poly([b.left + b.width * .2, b.bottom, b.left + b.width * .5, b.top, b.left + b.width * .68, b.top, b.left + b.width * .38, b.bottom]),
      const Color(0x33E8FFFF));
  if (broken > .45) {
    final o = b.center;
    for (var i = 0; i < 6; i++) {
      final a = i * 1.05 + .3;
      line(c, [o.dx, o.dy, o.dx + cos(a) * b.width * .5, o.dy + sin(a) * b.height * .6], .025, const Color(0xCCE8FFFF));
    }
  }
  c.restore();
  if (driver != null) c.drawPath(path, _outline);
}

void _driver(Canvas c, double x, double y) {
  solid(c, rrect(x - .2, y + .16, x + .2, y + .6, .1), const Color(0xFF5B4636));
  solid(c, disc(x, y, .19), const Color(0xFFD9A071));
  fill(c, Path()..addArc(Rect.fromCircle(center: Offset(x, y - .02), radius: .21), pi, pi), const Color(0xFFC4451C));
  line(c, [x + .05, y - .03, x + .34, y - .02], .06, const Color(0xFFC4451C));
}

void _rust(Canvas c, Path body, int seed, double wear) {
  final b = body.getBounds(), rng = Random(seed);
  c.save();
  c.clipPath(body);
  final n = 4 + (wear * 12).round();
  for (var i = 0; i < n; i++) {
    final x = b.left + rng.nextDouble() * b.width, y = b.top + b.height * (.35 + rng.nextDouble() * .65);
    final s = .06 + rng.nextDouble() * .14;
    fill(c, poly([x - s, y, x - s * .3, y - s * .7, x + s * .9, y - s * .3, x + s * 1.2, y + s * .5, x, y + s * .6]),
        Color.lerp(const Color(0x887A3B1C), const Color(0xCC241A17), wear)!);
  }
  if (wear > .3) {
    for (var i = 0; i < (wear * 9).round(); i++) {
      final x = b.left + rng.nextDouble() * b.width, y = b.top + b.height * (.4 + rng.nextDouble() * .5);
      line(c, [x, y, x + .35, y + .08], .03, const Color(0x99F1E8D6));
    }
  }
  c.restore();
}

/// Draws the body around its centre. [hurt] runs 0..1 as the hull fails, [mess] is goo on the nose.
void drawBody(Canvas c, int id, List<int> lv, {double hurt = 0, double mess = 0, double aim = 0, double t = 0}) {
  final s = cars[id], L = s.len / 2, H = s.h / 2, col = _paint[id];
  final sill = H * .9;
  // Fuel cans and nitro bottle ride behind the body.
  if (lv[2] > 0) {
    for (var i = 0; i < (lv[2] + 1) ~/ 2; i++) {
      final x = -L - .12, y = sill - .62 - i * .42;
      solid(c, rrect(x - .2, y, x + .16, y + .4, .05), const Color(0xFFC23B22));
      line(c, [x - .12, y + .08, x + .08, y + .3], .04, const Color(0xFFF1E8D6));
    }
  }
  late final Path body;
  switch (id) {
    case 0:
      body = poly([-L, .1, -L + .1, -.1, -L + .42, -H, .3, -H, .92, -.1, L - .22, .0, L, .16, L - .02, sill, -L + .04, sill]);
      solid(c, body, col);
      _glass(c, [-1.32, -.5, -.72, -.5, -.72, -.1, -1.52, -.1], hurt);
      _glass(c, [-.58, -.5, .24, -.5, .68, -.1, -.58, -.1], hurt, const Offset(.02, -.24));
      line(c, [-.65, -.08, -.65, sill - .05], .035, ink);
      line(c, [.72, -.05, .72, .4], .035, ink);
      line(c, [-.5, .08, -.28, .08], .05, ink);
      fill(c, poly([-L + .06, .2, L - .02, .24, L - .02, .33, -L + .05, .29]), const Color(0xCCF1E8D6));
      // Roof rack with a mattress and a spare.
      line(c, [-1.3, -H - .1, .1, -H - .1], .06, ink);
      solid(c, rrect(-1.2, -H - .33, -.1, -H - .12, .08), const Color(0xFF7D8A6A));
    case 1:
      body = poly([-L, .05, -L + .3, -.12, .5, -.1, L - .35, .02, L, .22, L - .25, sill, -L + .25, sill]);
      _driver(c, -.25, -.36);
      for (final p in [
        [-1.35, -.1, -.95, -H - .1, .2, -H - .1, .85, -.08],
        [-.95, -H - .1, -.6, -.1],
        [.2, -H - .1, .3, -.1]
      ]) {
        limb(c, p.cast<double>(), .07, const Color(0xFF5B5F63));
      }
      solid(c, body, col);
      fill(c, poly([.2, -.05, .7, -.05, .3, sill - .08, -.2, sill - .08]), const Color(0xDD17130F));
      solid(c, rrect(-L - .1, -.42, -L + .55, -.02, .06), const Color(0xFF6F6A64));
      line(c, [-L + .05, -.4, -L - .15, -.75], .09, const Color(0xFF9A9DA0));
      fill(c, disc(-.75, .16, .17), const Color(0xFFF1E8D6));
      line(c, [-.79, .08, -.72, .08, -.72, .25], .05, ink);
    case 2:
      body = poly([-L, -.15, -.55, -.15, -.45, -H, .75, -H, 1.25, -.12, L - .15, -.06, L, .1, L, sill, -L, sill]);
      solid(c, body, col);
      solid(c, rrect(-L + .05, -.35, -.62, -.08, .04), shade(col, -.25));
      // Farm load: boards and hay.
      solid(c, rrect(-L + .25, -.62, -1.35, -.32, .06), const Color(0xFFD8AE4E));
      _glass(c, [-.28, -.58, .32, -.58, .32, -.12, -.36, -.12], hurt, const Offset(.08, -.28));
      _glass(c, [.45, -.58, .72, -.58, 1.08, -.12, .45, -.12], hurt);
      line(c, [.38, -.1, .38, sill - .05], .035, ink);
      line(c, [-.45, -.1, -.45, sill - .05], .035, ink);
      fill(c, poly([-L + .03, .18, L, .18, L, .3, -L + .03, .3]), const Color(0xFFF1E8D6));
    case 3:
      body = poly([-L, -H + .15, -L + .15, -H, 1.0, -H, 1.35, -H + .15, 1.85, -.05, L - .1, .1, L, .3, L, sill, -L, sill]);
      solid(c, body, col);
      _glass(c, [.55, -.72, 1.12, -.72, 1.62, -.05, .55, -.05], hurt, const Offset(.88, -.3));
      fill(c, poly([-L + .04, .12, L - .06, .16, L, .34, -L + .04, .34]), const Color(0xFFC4351F));
      line(c, [-2.2, -.28, -1.75, -.28, -1.6, -.5, -1.38, .02, -1.2, -.62, -1.02, -.28, -.65, -.28], .1, const Color(0xFF2F6276));
      line(c, [.42, -H + .1, .42, sill - .06], .035, ink);
      line(c, [-.45, -H + .1, -.45, sill - .06], .035, ink);
      final on = (t * 3).floor().isEven;
      solid(c, rrect(.1, -H - .2, .42, -H, .06), on ? const Color(0xFFFF4D3A) : const Color(0xFF7A2018));
      solid(c, rrect(.46, -H - .2, .78, -H, .06), on ? const Color(0xFF23406B) : const Color(0xFF5AA0FF));
    case 4:
      body = poly([-L, -H + .2, -L + .2, -H, 2.0, -H, 2.25, -H + .2, 2.45, -.1, L - .1, .05, L, .25, L, sill, -L, sill]);
      solid(c, body, col);
      for (var i = 0; i < 5; i++) {
        final x = -3.45 + i * .95;
        if (i == 1 || i == 3) {
          solid(c, rrect(x, -.8, x + .8, -.2, .04), const Color(0xFF8A6A45)); // boarded up
          line(c, [x + .05, -.5, x + .75, -.5], .04, ink);
        } else {
          _glass(c, [x, -.8, x + .8, -.8, x + .8, -.2, x, -.2], hurt);
        }
      }
      _glass(c, [1.4, -.8, 1.95, -.8, 2.25, -.15, 1.4, -.15], hurt, const Offset(1.7, -.38));
      for (final y in [.05, .32]) {
        fill(c, poly([-L + .04, y, L - .1, y, L - .05, y + .09, -L + .04, y + .09]), ink);
      }
      solid(c, rrect(-2.4, -H - .22, -.6, -H - .02, .06), const Color(0xFF6E6257));
    default:
      body = poly([-L + .1, .2, -.25, .2, -.2, -H, 1.55, -H, 1.85, -.3, L - .25, -.22, L, 0, L, sill, -L + .1, sill]);
      // Armoured trailer hump behind the cab.
      final box = poly([-L, -H + .35, -.45, -H + .15, -.45, .35, -L, .35]);
      solid(c, box, const Color(0xFF55504C));
      for (var i = 0; i < 4; i++) {
        line(c, [-L + .45 + i * .8, -H + .4, -L + .45 + i * .8, .3], .05, ink);
      }
      solid(c, body, col);
      _glass(c, [.7, -.95, 1.42, -.95, 1.66, -.32, .7, -.32], hurt, const Offset(1.05, -.56));
      line(c, [.52, -H + .1, .52, sill - .06], .04, ink);
      solid(c, rrect(-.5, -H - .75, -.28, .1, .06), const Color(0xFFB9BEC4));
      solid(c, rrect(-.18, -H - .55, .02, .1, .06), const Color(0xFFB9BEC4));
      fill(c, poly([1.95, .1, L - .05, .16, L - .05, .28, 1.95, .24]), hazard);
      fill(c, poly([.8, .1, 1.7, .1, 1.7, .22, .8, .22]), hazard);
  }
  _rust(c, body, id + 3, hurt);
  c.drawPath(body, _outline);

  // Wheel arches.
  final ay = s.h * .32 + s.clear * .55;
  c.save();
  c.clipPath(rrect(-L, -H, L, sill + .02, .01));
  for (final x in [-s.base / 2, s.base / 2]) {
    fill(c, disc(x, ay, s.r + .13), ink);
  }
  c.restore();

  // Lamps and bumpers. Bumpers fall off as the hull fails.
  solid(c, rrect(L - .2, sill - .52, L + .02, sill - .3, .05), const Color(0xFFFFE9A8));
  solid(c, rrect(-L - .02, sill - .5, -L + .1, sill - .28, .03), const Color(0xFFD9301C));
  if (hurt < .4) solid(c, rrect(L - .3, sill - .16, L + .12, sill + .04, .05), const Color(0xFF7C7F82));
  if (hurt < .6) solid(c, rrect(-L - .1, sill - .16, -L + .3, sill + .04, .05), const Color(0xFF7C7F82));

  // Engine upgrade: a blower through the bonnet.
  if (lv[0] >= 2) {
    final x = id == 1 ? -L + .2 : L - .75, y = id == 1 ? -.42 : (id == 5 ? -.3 : (id == 4 ? 0.0 : -.06));
    solid(c, rrect(x - .24, y - .24, x + .24, y + .04, .04), const Color(0xFFB9BEC4));
    if (lv[0] >= 4) solid(c, poly([x - .17, y - .5, x + .27, y - .5, x + .19, y - .24, x - .17, y - .24]), const Color(0xFFC4351F));
  }
  // Armor upgrade: ram plate, then spikes, then side plates.
  final ar = lv[3];
  if (ar >= 4) {
    solid(c, rrect(-s.base / 2 + s.r + .2, sill - .42, s.base / 2 - s.r - .2, sill + .06, .03), const Color(0xFF6A6E73));
    for (var x = -s.base / 2 + s.r + .32; x < s.base / 2 - s.r - .25; x += .28) {
      fill(c, disc(x, sill - .32, .035), ink);
    }
  }
  if (ar >= 1) {
    final top = sill - .35 - ar * .1;
    if (ar >= 3) {
      for (var i = 0; i < 3; i++) {
        final y = top + .1 + i * (sill - top) / 3.4;
        solid(c, poly([L + .2, y - .08, L + .62, y + .02, L + .22, y + .12]), const Color(0xFFD5D8DB));
      }
    }
    solid(c, poly([L + .02, top, L + .24, top + .1, L + .34, sill + .16, L + .06, sill + .16]), const Color(0xFF82868B));
    c.save();
    c.clipPath(poly([L + .05, top + .1, L + .22, top + .16, L + .31, sill + .12, L + .08, sill + .12]));
    for (var y = top - .2; y < sill + .4; y += .26) {
      line(c, [L - .1, y + .2, L + .5, y - .1], .09, hazard);
    }
    c.restore();
  }
  // Nitro bottle.
  if (lv[5] >= 1) {
    final n = lv[5] >= 4 ? 2 : 1;
    for (var i = 0; i < n; i++) {
      solid(c, rrect(-L - .28, sill - .24 - i * .24, -L + .5, sill - .04 - i * .24, .09), const Color(0xFF2F8FD8));
      solid(c, poly([-L - .28, sill - .2 - i * .24, -L - .46, sill - .27 - i * .24, -L - .46, sill - .01 - i * .24, -L - .28, sill - .08 - i * .24]),
          const Color(0xFF55585C));
    }
  }
  // Roof gun.
  if (lv[4] >= 1) {
    final gx = -s.len * .05, gy = -H - .45;
    solid(c, poly([gx - .22, -H + .04, gx - .1, gy, gx + .1, gy, gx + .22, -H + .04]), const Color(0xFF55585C));
    c.save();
    c.translate(gx, gy);
    c.rotate(aim);
    final len = .8 + lv[4] * .08;
    for (var i = 0; i < (lv[4] >= 3 ? 2 : 1); i++) {
      solid(c, rrect(0, -.1 + i * .13, len, .0 + i * .13, .03), const Color(0xFF3B3E42));
    }
    solid(c, rrect(-.32, -.17, .26, .15, .06), const Color(0xFF7B6A3A));
    c.restore();
  }
  if (mess > 0) {
    final rng = Random(9);
    c.save();
    c.clipPath(rrect(-L - .2, -H - .2, L + .4, sill + .2, .1));
    for (var i = 0; i < mess * 26; i++) {
      final x = L + .25 - pow(rng.nextDouble(), 1.6) * s.len * .75, y = -H * .4 + rng.nextDouble() * s.h * .75;
      final r = .04 + rng.nextDouble() * .1;
      fill(c, disc(x, y, r), i.isEven ? goo : const Color(0xFF6E9E2A));
      if (i % 3 == 0) line(c, [x, y, x - .02, y + r * 3], r * .7, const Color(0xFF6E9E2A));
    }
    c.restore();
  }
}

void drawParkedCar(Canvas c, int id, List<int> lv, {double t = 0}) {
  final s = cars[id];
  drawBody(c, id, lv, t: t);
  for (final x in [-s.base / 2, s.base / 2]) {
    c.save();
    c.translate(x, s.h * .32 + s.clear * .62);
    drawWheel(c, s.r, x, lv[1], id);
    c.restore();
  }
}

// ----------------------------------------------------------------- zombies

const _skins = [Color(0xFF8FA868), Color(0xFF7E9C7A), Color(0xFFA0A86A), Color(0xFF7F9A93)];
const _shirts = [Color(0xFFA6462F), Color(0xFF4B6C8C), Color(0xFFD0A23E), Color(0xFF6C4F78), Color(0xFFD8CDB8), Color(0xFF3F6B52)];
const _pants = [Color(0xFF3E4652), Color(0xFF57432F), Color(0xFF2F3B3A)];

/// Feet at the origin, facing left. [ph] is the walk phase in radians.
void drawZombie(Canvas c, Foe k, double ph, int seed, {double wind = 0}) {
  final skin = _skins[seed % 4], shirt = _shirts[seed % 6], pants = _pants[seed % 3];
  final s = sin(ph), co = cos(ph);
  void eye(double x, double y, double r, [Color col = const Color(0xFFFFE27A)]) {
    fill(c, disc(x, y, r * 1.5), ink);
    fill(c, disc(x, y, r), col);
  }

  switch (k) {
    case Foe.walker || Foe.runner || Foe.spitter:
      final run = k == Foe.runner, lean = run ? -.34 : -.12;
      final stride = run ? .42 : .22;
      final hip = -.82;
      limb(c, [.02, hip, .1 - s * stride * .6, -.42, .06 - s * stride, -.02], .16, shade(pants, -.3));
      limb(c, [lean * 1.5, -1.32, lean - .32, -1.2 - co * .05, lean - .62, -1.3 + s * .05], .1, shade(skin, -.3));
      limb(c, [-.02, hip, -.05 + s * stride * .6, -.42, -.06 + s * stride, -.02], .17, pants);
      solid(c, poly([-.2 + lean, -1.44, .2 + lean, -1.42, .22, hip + .08, .1, hip - .02, .02, hip + .12, -.1, hip, -.2, hip + .1]), shirt);
      fill(c, poly([-.1 + lean * .5, -1.12, .06 + lean * .5, -1.18, .02, -.98]), const Color(0xFF6E9E2A));
      // Head
      c.save();
      c.translate(lean * 1.5 - .02, -1.6);
      c.rotate(s * .08 - .05);
      if (k == Foe.spitter) {
        solid(c, disc(.0, .16, .22), const Color(0xFFC6E05A)); // acid sac
      }
      solid(c, rrect(-.22, -.22, .2, .16, .14), skin);
      solid(c, rrect(-.2, .1 + s.abs() * .03, .06, .22 + s.abs() * .05, .05), shade(skin, -.2));
      fill(c, poly([-.2, .08, .04, .08, .02, .13, -.18, .14]), ink);
      eye(-.12, -.05, .045);
      eye(.03, -.04, .035);
      if (seed % 3 == 0) {
        fill(c, poly([-.2, -.2, -.05, -.34, .18, -.26, .22, -.08, .08, -.17]), const Color(0xFF3B2A20));
      } else if (seed % 3 == 1) {
        solid(c, poly([-.36, -.16, -.2, -.3, .16, -.3, .22, -.16]), shirt);
      } else {
        fill(c, disc(.1, -.16, .07), const Color(0xFFB4627A));
      }
      c.restore();
      limb(c, [lean + .04, -1.34, lean - .28, -1.12 + s * .05, lean - .66, -1.18 - s * .07], .11, skin);
      if (run) line(c, [lean - .1, -1.4, lean + .1, -1.1], .06, const Color(0xFFC4351F));
    case Foe.bloater:
      limb(c, [.15, -.6, .18 - s * .12, -.02], .2, shade(pants, -.3));
      limb(c, [-.12, -.6, -.14 + s * .12, -.02], .2, pants);
      final puff = 1 + s * .03;
      solid(c, Path()..addOval(Rect.fromCenter(center: const Offset(0, -1.0), width: 1.15 * puff, height: 1.15)), const Color(0xFFA9C24A));
      fill(c, poly([-.5, -1.25, .5, -1.28, .56, -1.02, .3, -1.12, .1, -1.0, -.2, -1.14, -.56, -1.0]), shirt);
      for (final (x, y, r) in [(-.25, -.85, .1), (.12, -.72, .13), (.3, -.95, .07), (-.05, -.6, .07)]) {
        fill(c, disc(x, y, r), const Color(0xFFE4F28A));
        fill(c, disc(x, y, r * .5), const Color(0xFF7FA32B));
      }
      solid(c, rrect(-.3, -1.86, .1, -1.48, .15), skin);
      fill(c, poly([-.28, -1.6, 0, -1.6, -.02, -1.54, -.25, -1.53]), ink);
      eye(-.19, -1.71, .045);
      eye(-.04, -1.7, .035);
      limb(c, [-.42, -1.25, -.66, -1.0 + s * .05, -.86, -1.08], .13, skin);
    case Foe.brute:
      limb(c, [.25, -.95, .3 - s * .2, -.05], .32, shade(pants, -.3));
      limb(c, [-.2, -.95, -.22 + s * .2, -.05], .34, pants);
      limb(c, [.3, -2.0, .55, -1.4, .5 + s * .1, -.9], .26, shade(skin, -.3));
      solid(c, poly([-.62, -2.2, .1, -2.42, .62, -2.1, .46, -.95, -.4, -.9]), skin);
      // Road signs and tyres as armour.
      solid(c, poly([-.66, -2.0, -.05, -2.1, .02, -1.3, -.55, -1.2]), hazard);
      line(c, [-.5, -1.85, -.14, -1.42], .1, ink);
      line(c, [-.14, -1.9, -.44, -1.42], .1, ink);
      solid(c, rrect(-.52, -2.72, -.08, -2.22, .14), skin);
      solid(c, rrect(-.56, -2.8, -.04, -2.56, .1), const Color(0xFF6A6E73));
      eye(-.4, -2.47, .05, const Color(0xFFFF7A3A));
      eye(-.22, -2.46, .04, const Color(0xFFFF7A3A));
      limb(c, [-.42, -2.05, -.85, -1.6, -.95 - s * .08, -1.05], .3, skin);
      solid(c, disc(-.96 - s * .08, -.98, .24), shade(skin, -.1));
    case Foe.boss:
      final up = wind; // 0..1 arms raised
      limb(c, [.5, -1.6, .6 - s * .25, -.1], .6, shade(pants, -.3));
      limb(c, [-.4, -1.6, -.45 + s * .25, -.1], .64, pants);
      limb(c, [.7, -3.5, 1.2, -2.7 - up * 1.4, 1.0, -1.7 - up * 3], .5, shade(skin, -.35));
      solid(c, poly([-1.25, -3.9, .0, -4.25, 1.2, -3.7, .95, -1.6, -.85, -1.5]), skin);
      solid(c, poly([-1.1, -2.6, 1.05, -2.55, .95, -1.6, -.85, -1.5]), _shirts[seed % 6]);
      // Chain of licence plates.
      for (var i = 0; i < 4; i++) {
        c.save();
        c.translate(-.9 + i * .52, -2.75 + (i == 1 || i == 2 ? .16 : 0));
        c.rotate(-.2 + i * .13);
        solid(c, rrect(-.24, -.13, .24, .13, .03), i.isEven ? const Color(0xFFF1E8D6) : hazard);
        line(c, [-.14, 0, .14, 0], .07, ink);
        c.restore();
      }
      solid(c, rrect(-1.0, -4.75, .0, -3.85, .28), skin);
      solid(c, poly([-1.08, -4.05 + up * .1, -.1, -4.05 + up * .1, -.2, -3.65 + up * .12, -.95, -3.62 + up * .12]), const Color(0xFF82868B));
      for (var i = 0; i < 4; i++) {
        fill(c, poly([-1.0 + i * .22, -4.03, -.88 + i * .22, -4.03, -.94 + i * .22, -3.88]), const Color(0xFFF1E8D6));
      }
      eye(-.8, -4.38, .1, const Color(0xFFFF4D2A));
      eye(-.42, -4.36, .08, const Color(0xFFFF4D2A));
      solid(c, poly([-1.02, -4.6, -.5, -5.0, .05, -4.62, -.1, -4.5, -.9, -4.52]), const Color(0xFF55504C));
      limb(c, [-.85, -3.45, -1.5, -2.8 - up * 1.5, -1.55, -1.7 - up * 3.2], .56, skin);
      solid(c, disc(-1.56, -1.6 - up * 3.3, .46), shade(skin, -.1));
      for (var i = 0; i < 3; i++) {
        final y = -1.75 - up * 3.3 + i * .17;
        solid(c, poly([-1.95, y - .06, -2.25, y + .02, -1.95, y + .1]), const Color(0xFFD5D8DB));
      }
  }
}

/// Small enemies are drawn once per pose and reused, which keeps crowds cheap.
class ZombieSprites {
  static const _px = 88.0, _frames = 10, _w = 2.6, _h = 3.1;
  final _cache = <int, Image>{};
  final _p = Paint()..filterQuality = FilterQuality.medium;

  void draw(Canvas c, Enemy e, bool right) {
    final speed = switch (e.kind) { Foe.runner => 11.0, Foe.brute => 4.0, _ => 5.0 };
    final frame = ((e.t * speed + e.seed) / (2 * pi) * _frames).floor() % _frames;
    final skin = e.seed % 12, key = e.kind.index * 1000 + skin * 20 + frame;
    final img = _cache[key] ??= _render(e.kind, frame, skin);
    c.save();
    if (right) c.scale(-1, 1);
    _p.colorFilter = e.hurt > 0 ? const ColorFilter.mode(Color(0xAAFFFFFF), BlendMode.srcATop) : null;
    c.drawImageRect(img, Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble()),
        const Rect.fromLTWH(-_w * .55, -_h + .1, _w, _h), _p);
    c.restore();
  }

  Image _render(Foe k, int frame, int seed) {
    final r = PictureRecorder();
    final c = Canvas(r)
      ..scale(_px)
      ..translate(_w * .55, _h - .1);
    drawZombie(c, k, frame / _frames * 2 * pi, seed);
    final pic = r.endRecording();
    final img = pic.toImageSync((_w * _px).round(), (_h * _px).round());
    pic.dispose();
    return img;
  }

  void dispose() {
    for (final i in _cache.values) {
      i.dispose();
    }
  }
}

// ------------------------------------------------------------------- props

/// Bottom centre at the origin.
void drawProp(Canvas c, Prop p, double t) {
  switch (p) {
    case Prop.crate:
      solid(c, rrect(-.48, -.96, .48, 0, .04), const Color(0xFFA9743F));
      line(c, [-.4, -.86, .4, -.1], .1, const Color(0xFF7C4F28));
      line(c, [-.46, -.66, .46, -.66], .035, ink);
      line(c, [-.46, -.32, .46, -.32], .035, ink);
    case Prop.barrel:
      solid(c, rrect(-.36, -1.05, .36, 0, .08), const Color(0xFFC4351F));
      fill(c, rrect(-.33, -.72, .33, -.36, 0), hazard);
      fill(c, poly([-.04, -.7, .14, -.7, .03, -.56, .13, -.56, -.1, -.38, -.02, -.52, -.12, -.52]), ink);
      line(c, [-.34, -.86, .34, -.86], .04, ink);
      line(c, [-.34, -.2, .34, -.2], .04, ink);
    case Prop.wreck:
      final b = poly([-1.7, -.35, -1.55, -.75, -.95, -.82, -.6, -1.25, .6, -1.22, 1.0, -.78, 1.65, -.65, 1.72, -.2, -1.7, -.15]);
      solid(c, b, const Color(0xFF5B4A44));
      fill(c, poly([-.55, -1.12, .0, -1.12, .0, -.8, -.8, -.8]), ink);
      fill(c, poly([.12, -1.12, .52, -1.1, .82, -.78, .12, -.8]), ink);
      _rust(c, b, 4, .8);
      for (final x in [-1.05, 1.05]) {
        solid(c, disc(x, -.25, .3), const Color(0xFF34302F));
      }
    case Prop.fuel:
      final y = -.35 + sin(t * 3) * .07;
      glow(c, 0, y - .3, 1.1, const Color(0x55FF6A3A));
      solid(c, rrect(-.36, y - .75, .36, y + .1, .08), const Color(0xFFD83A20));
      solid(c, rrect(.06, y - .95, .3, y - .75, .03), const Color(0xFF55585C));
      line(c, [-.28, y - .88, -.02, y - .88], .09, ink);
      line(c, [-.2, y - .55, .2, y - .1], .09, const Color(0xFFF1E8D6));
      line(c, [.2, y - .55, -.2, y - .1], .09, const Color(0xFFF1E8D6));
    case Prop.repair:
      final y = -.35 + sin(t * 3) * .07;
      glow(c, 0, y - .3, 1.1, const Color(0x5560E0A0));
      solid(c, rrect(-.45, y - .6, .45, y + .1, .08), const Color(0xFF2E9C6A));
      line(c, [-.18, y - .6, -.18, y - .75, .18, y - .75, .18, y - .6], .07, ink);
      line(c, [-.17, y - .06, .12, y - .35], .13, const Color(0xFFF1E8D6)); // wrench
      line(c, [.06, y - .48, .1, y - .33, .26, y - .3], .1, const Color(0xFFF1E8D6));
    case Prop.cash:
      final y = -.45 + sin(t * 4) * .06, k = cos(t * 3).abs() * .7 + .3;
      c.save();
      c.translate(0, y);
      c.scale(k, 1);
      solid(c, disc(0, 0, .36), hazard);
      c.drawCircle(
          Offset.zero,
          .25,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = .05
            ..color = const Color(0xFFB4770A));
      line(c, [.1, -.1, -.06, -.13, -.1, -.04, .1, .04, .06, .13, -.1, .1], .055, const Color(0xFF7A4E06));
      line(c, [0, -.18, 0, .18], .045, const Color(0xFF7A4E06));
      c.restore();
  }
}
