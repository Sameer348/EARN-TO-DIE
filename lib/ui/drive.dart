import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import '../app.dart';
import '../game/catalog.dart';
import '../game/save.dart';
import '../game/view.dart';
import '../game/world.dart';
import 'settings.dart';
import 'widgets.dart';

class DriveScreen extends StatefulWidget {
  const DriveScreen({super.key, required this.stage, this.demo});
  final Stage stage;

  /// Prepares a scene for store screenshots; the clock then stays stopped.
  final void Function(World, GameView)? demo;
  @override
  State<DriveScreen> createState() => _DriveScreenState();
}

class _DriveScreenState extends State<DriveScreen> with SingleTickerProviderStateMixin {
  late Game g;
  World? _w;
  GameView? _view;
  late final Ticker _ticker = createTicker(_tick);
  late final _life = AppLifecycleListener(onInactive: _autoPause);
  final _frame = ValueNotifier(0);
  Duration _last = Duration.zero;
  double _acc = 0, _slow = 0, _after = 0;
  bool _paused = false, _booked = false, _record = false;
  World get w => _w!;

  /// Next stage replaces this screen before it is disposed, so only the last one out changes the music.
  static int _open = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    g = GameScope.of(context);
    if (_w != null) return;
    _life;
    _open++;
    _start();
    g.sfx.track('music_drive');
    if (widget.demo != null) {
      widget.demo!(w, _view!);
      if (w.result != null) _after = 2;
      return;
    }
    if (!g.save.seenHelp) {
      _paused = true;
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        await showPlate(context, const HowToPlay());
        if (!mounted) return;
        g.change((s) => s.seenHelp = true);
        _resume();
      });
    } else {
      _ticker.start();
    }
  }

  void _start() {
    _view?.dispose();
    _w = World(widget.stage, g.save.stats);
    _view = GameView(w, shake: g.save.shake && !MediaQuery.disableAnimationsOf(context))..camY = w.car.y;
    _booked = false;
    _after = _acc = _slow = 0;
    _last = Duration.zero;
  }

  void _restart() {
    setState(_start);
    if (_ticker.isActive) _ticker.stop();
    _resume();
  }

  void _resume() {
    _last = Duration.zero;
    setState(() => _paused = false);
    if (!_ticker.isActive) _ticker.start();
  }

  void _autoPause() {
    if (_ticker.isActive && !_paused && w.result == null) _pause();
  }

  @override
  void dispose() {
    _life.dispose();
    _ticker.dispose();
    _view?.dispose();
    _frame.dispose();
    g.sfx.stopEngine();
    if (--_open == 0) g.sfx.track('music_garage');
    super.dispose();
  }

  void _tick(Duration now) {
    final real = _last == Duration.zero ? 0.0 : (now - _last).inMicroseconds / 1e6;
    _last = now;
    // A long hitch slows the game instead of jumping it forward.
    var dt = min(real, .05);
    if (_slow > 0) {
      _slow -= dt;
      dt *= .3;
    }
    _acc += dt;
    while (_acc >= World.dt) {
      _acc -= World.dt;
      w.step();
      for (final e in w.events) {
        _view!.onEvent(e);
        _sound(e);
      }
      w.events.clear();
    }
    _view!.update(dt);
    final c = w.car;
    if (w.result == null) {
      g.sfx.engine((c.vx.abs() / w.stats.top).clamp(0, 1.2), w.input.gas && w.fuel > 0, w.boosting);
    } else {
      g.sfx.stopEngine();
      _after += real;
      if (!_booked) {
        _booked = true;
        g.change((s) => _record = s.apply(w.stage, w.result!));
        g.sfx.play(w.result!.finished ? 'win' : 'lose');
      }
      if (_after > 1.1) {
        _ticker.stop();
        setState(() {});
      }
    }
    _frame.value++;
  }

  void _sound(Event e) {
    final s = g.sfx;
    switch (e.kind) {
      case Ev.kill:
        s.splat(.75);
      case Ev.explode:
        s.play('explode');
        g.buzz(true);
      case Ev.hit:
        if (e.v >= 1) s.play('crunch', vol: min(1, .3 * e.v), gap: 90);
        if (e.v >= 2) g.buzz(true);
      case Ev.bossHit:
        s.play('crunch');
        g.buzz(true);
      case Ev.bossDown:
        _slow = .9;
        s.play('explode');
        s.splat(1);
        g.buzz(true);
      case Ev.slam:
        s.play('slam');
        g.buzz(true);
      case Ev.shot:
        s.play('gun', vol: .3);
      case Ev.acid:
        s.play('acid', vol: .6);
      case Ev.crate:
        s.play(e.v > 1 ? 'crunch' : 'crate');
      case Ev.pickup:
        s.play(e.v > 0 ? 'pickup' : 'cash', vol: .7);
      case Ev.flip || Ev.air || Ev.combo:
        s.play('stunt', vol: .6);
      case Ev.land:
        s.play('crunch', vol: .5);
      case Ev.recover || Ev.scrape || Ev.end:
        break;
    }
  }

  Future<void> _pause() async {
    if (_paused || w.result != null) return;
    _paused = true;
    _ticker.stop();
    g.sfx.stopEngine();
    w.input
      ..gas = false
      ..brake = false
      ..nitro = false;
    final act = await showPlate<String>(context, const _PauseMenu(), dismissible: false);
    if (!mounted) return;
    if (act == 'end') w.finish(EndReason.quit);
    _resume();
  }

  KeyEventResult _key(FocusNode n, KeyEvent e) {
    final on = e is! KeyUpEvent, i = w.input;
    switch (e.logicalKey) {
      case LogicalKeyboardKey.arrowRight || LogicalKeyboardKey.keyD:
        i.gas = on;
      case LogicalKeyboardKey.arrowLeft || LogicalKeyboardKey.keyA:
        i.brake = on;
      case LogicalKeyboardKey.arrowUp || LogicalKeyboardKey.space:
        i.nitro = on;
      default:
        return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final r = w.result, done = r != null && _after > 1.1;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (did, _) {
        if (did) return;
        done ? Navigator.pop(context) : _pause();
      },
      child: Focus(
        autofocus: true,
        onKeyEvent: _key,
        child: Scaffold(
          body: Stack(children: [
            Positioned.fill(
              child: Semantics(
                  label: 'Road',
                  child: RepaintBoundary(child: CustomPaint(painter: _GamePainter(_view!, _frame)))),
            ),
            if (!done)
              SafeArea(
                minimum: const EdgeInsets.all(12),
                child: Stack(children: [
                  Positioned.fill(
                    child: IgnorePointer(
                      child: ListenableBuilder(listenable: _frame, builder: (_, _) => _Hud(w, g.save)),
                    ),
                  ),
                  Align(alignment: Alignment.topRight, child: IconPlate(Icons.pause, 'Pause', onTap: _pause)),
                  Align(
                      alignment: Alignment.bottomLeft,
                      child: _Pedal('Brake', Icons.keyboard_double_arrow_left, const Size(104, 92), const Color(0xFFC23B22), (v) => w.input.brake = v)),
                  Align(
                    alignment: Alignment.bottomRight,
                    child: Row(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.end, children: [
                      _Pedal('Nitro', Icons.bolt, const Size(84, 76), const Color(0xFF2F8FD8), (v) => w.input.nitro = v),
                      const SizedBox(width: 14),
                      _Pedal('Gas', Icons.keyboard_double_arrow_right, const Size(112, 100), const Color(0xFF3E8F4E), (v) => w.input.gas = v),
                    ]),
                  ),
                ]),
              ),
            if (done)
              Positioned.fill(
                child: _Results(
                  r: r,
                  stage: w.stage,
                  record: _record,
                  onRetry: _restart,
                  onGarage: () => Navigator.popUntil(context, (r) => r.isFirst),
                  onNext: r.finished && !w.stage.endless && w.stage.index < stageCount - 1
                      ? () => Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => DriveScreen(stage: Stage(w.stage.index + 1))))
                      : null,
                ),
              ),
          ]),
        ),
      ),
    );
  }
}

class _GamePainter extends CustomPainter {
  _GamePainter(this.view, Listenable tick) : super(repaint: tick);
  final GameView view;
  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    view.paint(canvas, size);
  }

  @override
  bool shouldRepaint(_GamePainter o) => o.view != view;
}

/// A pedal follows the finger that pressed it, so two thumbs never fight.
class _Pedal extends StatefulWidget {
  const _Pedal(this.name, this.icon, this.size, this.color, this.set);
  final String name;
  final IconData icon;
  final Size size;
  final Color color;
  final ValueChanged<bool> set;
  @override
  State<_Pedal> createState() => _PedalState();
}

class _PedalState extends State<_Pedal> {
  int _fingers = 0;
  void _down(int d) {
    setState(() => _fingers = max(0, _fingers + d));
    widget.set(_fingers > 0);
  }

  @override
  Widget build(BuildContext context) {
    final on = _fingers > 0;
    return Semantics(
      button: true,
      label: widget.name,
      excludeSemantics: true,
      child: Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown: (_) => _down(1),
        onPointerUp: (_) => _down(-1),
        onPointerCancel: (_) => _down(-1),
        child: SizedBox.fromSize(
          size: widget.size,
          child: AnimatedScale(
            scale: on ? .95 : 1,
            duration: const Duration(milliseconds: 90),
            curve: easeOut,
            child: Plate(
              cut: 14,
              color: widget.color.withValues(alpha: on ? 1 : .72),
              border: on ? bone : ink,
              pad: const EdgeInsets.all(4),
              child: Center(
                child: FittedBox(
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Icon(widget.icon, size: 40, color: bone),
                    Text(widget.name.toUpperCase(), style: type(16)),
                  ]),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Hud extends StatelessWidget {
  const _Hud(this.w, this.save);
  final World w;
  final Save save;

  Widget _gauge(IconData i, String name, double v, Color c, {String? warn}) {
    final low = v < .25;
    return Semantics(
      container: true,
      label: '$name ${(v * 100).round()} percent',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 5),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(i, size: 20, color: low ? const Color(0xFFFF8066) : bone, shadows: const [Shadow(blurRadius: 4)]),
          const SizedBox(width: 6),
          Container(
            width: 120,
            height: 15,
            padding: const EdgeInsets.all(2.5),
            color: const Color(0xDD17130F),
            alignment: Alignment.centerLeft,
            child: FractionallySizedBox(widthFactor: v.clamp(0, 1), heightFactor: 1, child: ColoredBox(color: low ? danger : c)),
          ),
          if (warn != null && low) Padding(padding: const EdgeInsets.only(left: 6), child: Text(warn, style: _on(15, const Color(0xFFFF9A80)))),
        ]),
      ),
    );
  }

  static TextStyle _on(double s, Color c) =>
      type(s, c).copyWith(shadows: const [Shadow(blurRadius: 4), Shadow(offset: Offset(1, 2))]);

  @override
  Widget build(BuildContext context) {
    final st = w.stage, boss = w.boss;
    final fight = boss != null && !boss.dead && boss.x - w.car.x < 34;
    final mid = min(230.0, MediaQuery.sizeOf(context).width * .28);
    return Stack(children: [
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _gauge(Icons.local_gas_station, 'Fuel', w.fuel / w.stats.fuel, hazard, warn: w.fuel <= 0 ? 'EMPTY' : 'LOW'),
        _gauge(Icons.shield, 'Hull', w.hull / w.stats.hull, goo),
        _gauge(Icons.bolt, 'Nitro', w.nitro / w.stats.nitro, const Color(0xFF6FC8FF)),
      ]),
      Align(
        alignment: Alignment.topCenter,
        child: Padding(
          padding: const EdgeInsets.only(left: 60),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            if (fight) ...[
              Text(regions[st.region].bossName.toUpperCase(), style: _on(17, bone)),
              Container(
                width: mid,
                height: 14,
                padding: const EdgeInsets.all(2.5),
                color: const Color(0xDD17130F),
                alignment: Alignment.centerLeft,
                child: FractionallySizedBox(widthFactor: (boss.hp / boss.maxHp).clamp(0, 1), heightFactor: 1, child: const ColoredBox(color: danger)),
              ),
            ] else if (st.endless)
              Text('${w.maxX.round()} m', style: _on(28, bone))
            else
              SizedBox(
                width: mid,
                height: 30,
                child: CustomPaint(painter: _Progress(w.progress, save.best[st.index] / st.length, st.hasBoss)),
              ),
            if (w.combo >= 3)
              Text('${w.combo} kills${w.multiplier > 1 ? '  x${w.multiplier}' : ''}', style: _on(22, w.multiplier > 1 ? goo : bone)),
          ]),
        ),
      ),
      Align(
        alignment: Alignment.topRight,
        child: Padding(padding: const EdgeInsets.only(right: 60, top: 6), child: Text(money(w.cash), style: _on(24, hazard))),
      ),
    ]);
  }
}

class _Progress extends CustomPainter {
  const _Progress(this.v, this.best, this.boss);
  final double v, best;
  final bool boss;
  @override
  void paint(Canvas c, Size z) {
    final y = z.height / 2 + 4;
    c.drawLine(Offset(0, y), Offset(z.width, y), Paint()..color = const Color(0xDD17130F)..strokeWidth = 9);
    c.drawLine(Offset(2, y), Offset(2 + (z.width - 4) * v, y), Paint()..color = hazard..strokeWidth = 4);
    if (best > 0 && best < 1) {
      final x = z.width * best;
      c.drawLine(Offset(x, y + 5), Offset(x, y - 13), Paint()..color = bone..strokeWidth = 2);
      c.drawPath(Path()..addPolygon([Offset(x, y - 13), Offset(x + 10, y - 9), Offset(x, y - 5)], true), Paint()..color = goo);
    }
    c.drawCircle(Offset(z.width, y), 8, Paint()..color = ink);
    c.drawCircle(Offset(z.width, y), 5.5, Paint()..color = boss ? danger : goo);
    c.drawCircle(Offset(z.width * v, y), 8, Paint()..color = ink);
    c.drawCircle(Offset(z.width * v, y), 5.5, Paint()..color = hazard);
  }

  @override
  bool shouldRepaint(_Progress o) => o.v != v;
}

class _PauseMenu extends StatelessWidget {
  const _PauseMenu();
  @override
  Widget build(BuildContext context) => PopScope(
        canPop: false,
        child: IntrinsicWidth(
          child: Plate(
            pad: const EdgeInsets.all(22),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Text('Paused', textAlign: TextAlign.center, style: type(28)),
              const SizedBox(height: 14),
              SignButton('Keep driving', icon: Icons.play_arrow_rounded, onTap: () => Navigator.pop(context)),
              const SizedBox(height: 10),
              SignButton('End run and keep cash', color: const Color(0xFF5B4A3D), onTap: () => Navigator.pop(context, 'end')),
            ]),
          ),
        ),
      );
}

class _Results extends StatelessWidget {
  const _Results({required this.r, required this.stage, required this.record, required this.onRetry, required this.onGarage, this.onNext});
  final RunResult r;
  final Stage stage;
  final bool record;
  final VoidCallback onRetry, onGarage;
  final VoidCallback? onNext;

  @override
  Widget build(BuildContext context) {
    final last = r.finished && stage.index == stageCount - 1;
    final title = last
        ? 'You made it to the ship'
        : switch (r.reason) {
            EndReason.finished => 'Safe house reached',
            EndReason.wrecked => 'Wrecked',
            EndReason.outOfFuel => 'Out of fuel',
            EndReason.quit => 'Run ended',
          };
    final sub = r.finished
        ? '${r.kills} of ${r.totalFoes} zombies, best combo ${r.bestCombo}'
        : stage.endless
            ? '${r.distance.round()} m${record ? '. New best!' : ''}'
            : '${r.distance.round()} of ${stage.length.round()} m${record ? '. Furthest yet!' : ''}';
    final rows = [
      ('Zombies', r.killCash),
      ('Distance', r.roadCash),
      if (r.stuntCash > 0) ('Stunts', r.stuntCash),
      if (r.lootCash > 0) ('Loot', r.lootCash),
      if (r.bonus > 0) ('Safe house', r.bonus),
    ];
    return ColoredBox(
      color: const Color(0x99100C0A),
      child: SafeArea(
        minimum: const EdgeInsets.all(10),
        child: Center(
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: MediaQuery.disableAnimationsOf(context) ? 1 : 0, end: 1),
            duration: const Duration(milliseconds: 280),
            curve: easeOut,
            builder: (_, v, child) => Opacity(opacity: v, child: Transform.scale(scale: .95 + .05 * v, child: child)),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: SizedBox(
                width: 560,
                child: Plate(
                  pad: const EdgeInsets.fromLTRB(24, 16, 24, 18),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Row(children: [
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(title, style: type(28, r.finished ? goo : bone)),
                          Text(sub, style: type(16, muted, FontWeight.w500)),
                        ]),
                      ),
                      if (!stage.endless) Stars(r.stars, size: 38),
                    ]),
                    const SizedBox(height: 8),
                    for (final (n, v) in rows)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 1.5),
                        child: Row(children: [Text(n, style: type(17, bone, FontWeight.w500)), const Spacer(), Text(money(v), style: type(17))]),
                      ),
                    const Divider(color: edge, height: 14),
                    Row(children: [
                      Text('Earned', style: type(22)),
                      const Spacer(),
                      TweenAnimationBuilder<double>(
                        tween: Tween(begin: 0, end: r.total.toDouble()),
                        duration: const Duration(milliseconds: 700),
                        curve: easeOut,
                        builder: (_, v, _) => Text(money(v.round()), style: type(28, hazard)),
                      ),
                    ]),
                    const SizedBox(height: 12),
                    Row(children: [
                      Expanded(child: SignButton('Garage', icon: Icons.build, color: onNext == null ? hazard : const Color(0xFF5B4A3D), onTap: onGarage)),
                      const SizedBox(width: 12),
                      Expanded(child: SignButton('Retry', icon: Icons.replay, color: const Color(0xFF5B4A3D), onTap: onRetry)),
                      if (onNext != null) ...[
                        const SizedBox(width: 12),
                        Expanded(child: SignButton('Next', icon: Icons.arrow_forward, onTap: onNext)),
                      ],
                    ]),
                  ]),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
