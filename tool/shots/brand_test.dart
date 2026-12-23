// Icon layers and feature graphic. OUT=<dir> flutter test tool/shots/brand_test.dart
import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;
import 'package:dead_throttle/game/art.dart';
import 'package:dead_throttle/game/catalog.dart';
import 'package:dead_throttle/game/scenery.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import '../../test/support/fonts.dart';

void _sky(Canvas c, Size z, Offset sun, double r) {
  c.drawRect(Offset.zero & z, Paint()..shader = ui.Gradient.linear(Offset.zero, Offset(0, z.height), looks[0].sky, const [0, .5, 1]));
  // Sun rays point at the crash.
  for (var i = 0; i < 18; i++) {
    final a = i * pi / 9;
    c.drawPath(
        poly([sun.dx, sun.dy, sun.dx + cos(a) * 2000, sun.dy + sin(a) * 2000, sun.dx + cos(a + .17) * 2000, sun.dy + sin(a + .17) * 2000]),
        Paint()..color = const Color(0x22FFE3A0));
  }
  c.drawCircle(sun, r, Paint()..color = const Color(0xFFFFE3A0));
}

void _splash(Canvas c, double x, double y, int n, double spread) {
  final rng = Random(12);
  for (var i = 0; i < n; i++) {
    final a = rng.nextDouble() * 2.4 - 2.2, d = .5 + rng.nextDouble() * spread, r = .06 + rng.nextDouble() * .17;
    c.drawCircle(Offset(x + cos(a) * d, y + sin(a) * d), r + .06, Paint()..color = ink);
    c.drawCircle(Offset(x + cos(a) * d, y + sin(a) * d), r, Paint()..color = i.isEven ? goo : const Color(0xFF6E9E2A));
  }
}

/// Car mid-leap with a zombie going over the bonnet. Origin at the car's centre.
void _scene(Canvas c, int car, List<int> lv) {
  c.save();
  c.rotate(-.2);
  drawParkedCar(c, car, lv);
  c.restore();
  final nose = cars[car].len / 2;
  _splash(c, nose + .1, -1.1, 15, 1.5);
  c.save();
  c.translate(nose + 1.15, -1.3);
  c.rotate(.75);
  c.scale(1.12);
  drawZombie(c, Foe.walker, 1.1, 3);
  c.restore();
}

void main() {
  setUpAll(loadFonts);
  Future<void> save(WidgetTester t, String name, int w, int h, void Function(Canvas) draw) async {
    final r = ui.PictureRecorder();
    draw(Canvas(r));
    await t.runAsync(() async {
      final b = await (await r.endRecording().toImage(w, h)).toByteData(format: ui.ImageByteFormat.png);
      File('${Platform.environment['OUT']}/$name.png').writeAsBytesSync(b!.buffer.asUint8List());
    });
  }

  /// The nose of the car bursting in from the left under one big zombie. Drawn for a 1024 square.
  void hero(Canvas c) {
    c.save();
    c.translate(215, 690);
    c.rotate(-.16);
    c.scale(285);
    drawParkedCar(c, 0, [0, 0, 0, 3, 0, 0]);
    c.restore();
    c.save();
    c.translate(560, 450);
    c.scale(290);
    _splash(c, .2, .1, 13, .75);
    c.restore();
    c.save();
    c.translate(575, 604);
    c.rotate(.42);
    c.scale(268);
    drawZombie(c, Foe.walker, 1.1, 1);
    c.restore();
  }

  testWidgets('brand', (t) async {
    const z = Size(1024, 1024);
    await save(t, 'icon_bg', 1024, 1024, (c) => _sky(c, z, const Offset(560, 470), 300));
    await save(t, 'icon_fg', 1024, 1024, (c) {
      c.translate(512, 512);
      c.scale(.74);
      c.translate(-512, -512);
      hero(c);
    });
    await save(t, 'icon', 1024, 1024, (c) {
      _sky(c, z, const Offset(600, 430), 360);
      c.drawPath(poly([0, 900, 1024, 760, 1024, 1024, 0, 1024]), Paint()..color = const Color(0xFF3E2220));
      c.drawPath(
          poly([0, 900, 1024, 760], close: false),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 34
            ..color = ink);
      hero(c);
    });
    await save(t, 'feature', 1024, 500, (c) {
      const f = Size(1024, 500);
      Backdrop().paint(c, f, 0, 60, 0, 0);
      c.drawPath(poly([0, 455, 400, 440, 1024, 395, 1024, 500, 0, 500]), Paint()..color = const Color(0xFF3E2220));
      c.drawPath(
          poly([0, 455, 400, 440, 1024, 395], close: false),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 16
            ..color = ink);
      for (final (i, x) in [(1, 905.0), (4, 975.0)]) {
        c.save();
        c.translate(x, 402);
        c.scale(52);
        drawZombie(c, Foe.walker, i * 1.3, i);
        c.restore();
      }
      c.save();
      c.translate(655, 325);
      c.scale(66);
      _scene(c, 2, [4, 3, 3, 5, 4, 4]);
      c.restore();
      TextPainter line(String s, double size, Color col) => TextPainter(
          text: TextSpan(text: s, style: TextStyle(fontFamily: 'Oswald', fontWeight: FontWeight.w600, fontSize: size, height: 1.05, color: col)),
          textDirection: TextDirection.ltr)
        ..layout();
      c.save();
      c.translate(36, 62);
      c.rotate(-.035);
      final a = line('DEAD', 104, const Color(0xFFD83A20)), b = line('THROTTLE', 104, ink);
      final plate = Path()..addRRect(RRect.fromRectAndRadius(Rect.fromLTWH(0, 0, b.width + 44, 236), const Radius.circular(14)));
      c.drawPath(plate, Paint()..color = hazard);
      c.drawPath(
          plate,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 9
            ..color = ink);
      a.paint(c, const Offset(22, 6));
      b.paint(c, const Offset(22, 112));
      c.restore();
    });
  });
}
