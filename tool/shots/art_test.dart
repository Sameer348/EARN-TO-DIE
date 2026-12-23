// Contact sheet of all art. OUT=<dir> flutter test tool/shots/art_test.dart
import 'dart:io';
import 'dart:ui';
import 'package:dead_throttle/game/art.dart';
import 'package:dead_throttle/game/catalog.dart';
import 'package:dead_throttle/game/track.dart';
import 'package:flutter_test/flutter_test.dart';

void main() => testWidgets('sheet', (t) async {
      final r = PictureRecorder(), c = Canvas(r);
      c.drawPaint(Paint()..color = const Color(0xFFC08A5A));
      c.scale(75);
      for (var i = 0; i < 6; i++) {
        for (var j = 0; j < 2; j++) {
          c.save();
          c.translate(4.5 + (i % 3) * 8.6, 2 + (i ~/ 3) * 3.6 + j * 7.6);
          drawParkedCar(c, i, j == 0 ? [0, 0, 0, 0, 0, 0] : [5, 5, 5, 5, 5, 5]);
          c.restore();
        }
      }
      for (var i = 0; i < 12; i++) {
        c.save();
        c.translate(1.2 + i * 1.9, 18.6);
        drawZombie(c, Foe.values[i % 5], i * .9, i);
        c.restore();
      }
      c.save();
      c.translate(25, 18.6);
      drawZombie(c, Foe.boss, 1, 1);
      c.restore();
      for (final p in Prop.values) {
        c.save();
        c.translate(2.5 + p.index * 3, 21);
        drawProp(c, p, 0);
        c.restore();
      }
      final img = await t.runAsync(() => r.endRecording().toImage(2050, 1620));
      final b = await t.runAsync(() => img!.toByteData(format: ImageByteFormat.png));
      File('${Platform.environment['OUT']}/art.png').writeAsBytesSync(b!.buffer.asUint8List());
    });
