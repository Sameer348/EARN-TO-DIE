import 'dart:io';
import 'package:dead_throttle/app.dart';
import 'package:dead_throttle/game/catalog.dart';
import 'package:dead_throttle/game/save.dart';
import 'package:dead_throttle/legal.dart';
import 'package:dead_throttle/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'support/fonts.dart';

void main() {
  setUpAll(loadFonts);
  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<Game> open(WidgetTester t, Save s, [Size size = const Size(780, 360)]) async {
    t.view.physicalSize = size;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final g = Game(s, audio: false);
    await t.pumpWidget(DeadThrottle(game: g));
    await t.pump(const Duration(seconds: 1));
    return g;
  }

  Future<void> settle(WidgetTester t) async {
    for (var i = 0; i < 8; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
  }

  for (final size in [const Size(568, 320), const Size(932, 430), const Size(1376, 1032)]) {
    testWidgets('every screen fits $size', (t) async {
      await open(t, Save()..seenHelp = true..cash = 99999999..stars.fillRange(0, 19, 3), size);
      await t.tap(find.bySemanticsLabel('Next vehicle'));
      await settle(t);
      await t.tap(find.bySemanticsLabel('Previous vehicle'));
      await settle(t);
      await t.tap(find.text('Drive'));
      await settle(t);
      expect(find.text('Road to the harbour'), findsOneWidget);
      await t.tap(find.text('GO'));
      await settle(t);
      expect(find.text('GAS'), findsOneWidget);
      await t.tap(find.bySemanticsLabel('Pause'));
      await settle(t);
      await t.tap(find.text('End run and keep cash'));
      for (var i = 0; i < 40; i++) {
        await t.pump(const Duration(milliseconds: 50));
      }
      expect(find.text('Run ended'), findsOneWidget);
      await t.tap(find.text('Garage'));
      await settle(t);
      expect(find.text('Engine'), findsOneWidget);
    });
  }

  testWidgets('buying a part spends cash and is stored', (t) async {
    final g = await open(t, Save()..cash = 500);
    await t.tap(find.text('Engine'));
    await settle(t);
    expect(g.save.ups[0][0], 1);
    expect(g.save.cash, 500 - upgradeCost(cars[0], 0));
    final raw = (await SharedPreferences.getInstance()).getString('save');
    expect(Save.decode(raw).cash, g.save.cash);
  });

  testWidgets('gas pedal drives the car and letting go stops the fuel burn', (t) async {
    await open(t, Save()..seenHelp = true);
    await t.tap(find.text('Drive'));
    await settle(t);
    await t.tap(find.text('GO'));
    await settle(t);
    final p = await t.startGesture(t.getCenter(find.text('GAS')));
    for (var i = 0; i < 60; i++) {
      await t.pump(const Duration(milliseconds: 33));
    }
    final fuel = find.bySemanticsLabel(RegExp(r'^Fuel \d+ percent'));
    final a = t.getSemantics(fuel).label;
    expect(a, isNot('Fuel 100 percent'));
    await p.up();
    for (var i = 0; i < 20; i++) {
      await t.pump(const Duration(milliseconds: 33));
    }
    expect(t.getSemantics(fuel).label, a);
    await t.tap(find.bySemanticsLabel('Pause'));
    await settle(t);
  });

  testWidgets('first run explains the controls once', (t) async {
    final g = await open(t, Save());
    await t.tap(find.text('Drive'));
    await settle(t);
    await t.tap(find.text('GO'));
    await settle(t);
    expect(find.text('How to play'), findsOneWidget);
    await t.tap(find.text('Got it'));
    await settle(t);
    expect(g.save.seenHelp, isTrue);
  });

  testWidgets('privacy policy and terms open from settings; reset asks first', (t) async {
    final g = await open(t, Save()..cash = 77, const Size(900, 700));
    await t.tap(find.bySemanticsLabel('Settings'));
    await settle(t);
    for (final (name, body) in [('Privacy Policy', privacyPolicy), ('Terms of Service', termsOfService)]) {
      await t.tap(find.text(name));
      await settle(t);
      expect(find.text(body.first.$2), findsOneWidget);
      await t.tap(find.bySemanticsLabel('Back').last);
      await settle(t);
    }
    await t.scrollUntilVisible(find.text('Reset progress'), 100, scrollable: find.byType(Scrollable).last);
    await t.tap(find.text('Reset progress'));
    await settle(t);
    await t.tap(find.text('Keep progress'));
    await settle(t);
    expect(g.save.cash, 77);
    await t.tap(find.text('Reset progress'));
    await settle(t);
    await t.tap(find.text('Reset'));
    await settle(t);
    expect(g.save.cash, 0);
  });

  test('the app asks for no permissions, as the privacy policy says', () {
    final m = File('android/app/src/main/AndroidManifest.xml').readAsStringSync();
    expect(RegExp(r'<uses-permission(?![^>]*tools:node="remove")').hasMatch(m), isFalse);
  });
}
