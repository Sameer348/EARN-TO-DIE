// Renders real screens for the store. OUT=<dir> SIZE=play|iphone|ipad|small flutter test tool/shots/shots_test.dart
import 'dart:io';
import 'dart:ui' as ui;
import 'package:dead_throttle/app.dart';
import 'package:dead_throttle/game/catalog.dart';
import 'package:dead_throttle/game/save.dart';
import 'package:dead_throttle/game/view.dart';
import 'package:dead_throttle/game/world.dart';
import 'package:dead_throttle/ui/drive.dart';
import 'package:dead_throttle/ui/garage.dart';
import 'package:dead_throttle/ui/map.dart';
import 'package:dead_throttle/ui/settings.dart';
import 'package:dead_throttle/ui/widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import '../../test/support/bot.dart';
import '../../test/support/fonts.dart';

const sizes = {
  'play': (Size(1920, 1080), 2.5),
  'iphone': (Size(2868, 1320), 3.0),
  'ipad': (Size(2752, 2064), 2.0),
  'small': (Size(1136, 640), 2.0),
};

Save rich(int stage, int car, List<int> lv, int cash) => Save()
  ..seenHelp = true
  ..cash = cash
  ..owned = {for (var i = 0; i <= car; i++) i}
  ..car = car
  ..ups[car] = lv
  ..stars = [for (var i = 0; i < stageCount; i++) i < stage ? (i % 4 == 2 ? 2 : 3) : 0]
  ..best = [for (var i = 0; i < stageCount; i++) i == stage ? 480.0 : 0]
  ..bestEndless = 1840;

/// Lets the bot play until [when], keeping the view in step.
void Function(World, GameView) until(bool Function(World) when) => (w, v) {
      var n = 0;
      while (w.result == null && !(w.time > 3 && when(w))) {
        drive(w);
        w.step();
        w.events.forEach(v.onEvent);
        w.events.clear();
        if (++n % 2 == 0) v.update(1 / 60);
      }
    };

void main() {
  final name = Platform.environment['SIZE'] ?? 'play', out = Directory('${Platform.environment['OUT']}/$name')..createSync(recursive: true);
  setUpAll(loadFonts);

  void shot(String file, Save save, Widget Function() screen) => testWidgets(file, (t) async {
        final (px, dpr) = sizes[name]!;
        t.view.physicalSize = px;
        t.view.devicePixelRatio = dpr;
        addTearDown(t.view.reset);
        final key = GlobalKey();
        await t.pumpWidget(RepaintBoundary(
            key: key,
            child: GameScope(game: Game(save, audio: false), child: MaterialApp(debugShowCheckedModeBanner: false, theme: gameTheme, home: screen()))));
        await t.pump(const Duration(seconds: 1));
        final img = (key.currentContext!.findRenderObject()! as RenderRepaintBoundary).toImageSync(pixelRatio: dpr);
        await t.runAsync(() async {
          final b = await img.toByteData(format: ui.ImageByteFormat.png);
          File('${out.path}/$file.png').writeAsBytesSync(b!.buffer.asUint8List());
        });
      });

  Widget Function() run(int stage, bool Function(World) when) => () => DriveScreen(stage: stage < 0 ? Stage.endless() : Stage(stage), demo: until(when));
  bool splat(World w) => w.combo >= 5 && w.comboLeft > 2.36 && w.car.grounded;

  shot('garage', rich(6, 2, [3, 2, 3, 4, 3, 2], 8450), GarageScreen.new);
  shot('garage_new', Save(), GarageScreen.new);
  shot('garage_locked', rich(3, 0, [3, 2, 3, 2, 3, 2], 1450)..car = 0, GarageScreen.new);
  shot('map', rich(6, 2, [3, 2, 3, 4, 3, 2], 8450), MapScreen.new);
  shot('desert', rich(1, 0, [3, 3, 3, 3, 1, 2], 900), run(1, splat));
  shot('jump', rich(2, 1, [3, 3, 3, 3, 2, 3], 900), run(2, (w) => !w.car.grounded && w.car.y - w.track.height(w.car.x) > 3.2));
  shot('city', rich(5, 2, [4, 3, 3, 4, 4, 3], 900), run(5, splat));
  shot('snow', rich(9, 3, [4, 3, 3, 4, 4, 3], 900), run(9, splat));
  shot('marsh', rich(13, 4, [4, 3, 3, 4, 4, 3], 900), run(13, splat));
  shot('harbour', rich(17, 5, [4, 4, 4, 5, 5, 4], 900), run(17, splat));
  shot('boss', rich(3, 1, [5, 3, 5, 5, 3, 3], 900), run(3, (w) => w.boss!.x - w.car.x < 9 && w.boss!.wind > .1));
  shot('nitro', rich(7, 2, [5, 4, 4, 5, 3, 4], 900), run(7, (w) => w.boosting && w.nitro < 1.5));
  shot('results', rich(1, 1, [4, 3, 4, 5, 4, 3], 900), run(1, (w) => false));
  shot('settings', Save(), SettingsScreen.new);
  shot('help', Save(), () => const Scaffold(body: Center(child: HowToPlay())));
}
