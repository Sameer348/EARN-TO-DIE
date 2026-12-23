import 'dart:math';
import 'package:flutter/material.dart';
import '../app.dart';
import '../game/art.dart';
import '../game/catalog.dart';
import '../game/save.dart';
import 'map.dart';
import 'settings.dart';
import 'widgets.dart';

const _icons = {
  Up.engine: Icons.speed,
  Up.tyres: Icons.trip_origin,
  Up.tank: Icons.local_gas_station,
  Up.armor: Icons.shield,
  Up.gun: Icons.my_location,
  Up.nitro: Icons.bolt,
};

class GarageScreen extends StatefulWidget {
  const GarageScreen({super.key});
  @override
  State<GarageScreen> createState() => _GarageScreenState();
}

class _GarageScreenState extends State<GarageScreen> with TickerProviderStateMixin {
  int? _shown;
  int _dir = 1;
  late final _slide = AnimationController(vsync: this, duration: const Duration(milliseconds: 320), value: 1);
  late final _bounce = AnimationController(vsync: this, duration: const Duration(milliseconds: 420), value: 1);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final g = GameScope.of(context);
    _shown ??= g.save.car;
    g.sfx.track('music_garage');
  }

  @override
  void dispose() {
    _slide.dispose();
    _bounce.dispose();
    super.dispose();
  }

  void _browse(int d) {
    final n = _shown! + d;
    if (n < 0 || n >= cars.length) return;
    setState(() {
      _shown = n;
      _dir = d;
    });
    final g = GameScope.of(context);
    if (g.save.owned.contains(n)) g.change((s) => s.car = n);
    _slide.forward(from: MediaQuery.disableAnimationsOf(context) ? 1 : 0);
  }

  void _buyCar() {
    final g = GameScope.of(context);
    g.change((s) => s.buyCar(_shown!));
    g.sfx.play('upgrade');
    g.buzz(true);
    _bounce.forward(from: 0);
  }

  void _buyUp(Up u) {
    final g = GameScope.of(context);
    var ok = false;
    g.change((s) => ok = s.buyUp(u));
    if (!ok) return;
    g.sfx.play('upgrade');
    g.buzz(true);
    _bounce.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    final g = GameScope.of(context), s = g.save;
    final id = _shown!, spec = cars[id], owned = s.owned.contains(id);
    return Scaffold(
      body: LayoutBuilder(builder: (context, box) {
        final short = box.maxHeight < 380;
        final cards = short ? 82.0 : 100.0;
        final floor = box.maxHeight * .925 - cards - max(8.0, MediaQuery.paddingOf(context).bottom);
        return Stack(children: [
          Positioned.fill(
            child: AnimatedBuilder(
              animation: Listenable.merge([_slide, _bounce]),
              builder: (_, _) => CustomPaint(painter: _GaragePainter(id, s.ups[id], owned, _slide.value, _dir, _bounce.value, short, floor)),
            ),
          ),
          SafeArea(
            minimum: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: Column(children: [
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Logo(size: 30),
                const Spacer(),
                Plate(
                  pad: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    const Icon(Icons.star_rounded, color: hazard, size: 22),
                    const SizedBox(width: 4),
                    Text('${s.totalStars}/${stageCount * 3}', style: type(18)),
                  ]),
                ),
                const SizedBox(width: 8),
                CashPlate(s.cash),
                const SizedBox(width: 8),
                IconPlate(Icons.settings, 'Settings', onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsScreen()))),
              ]),
              Expanded(
                child: Row(children: [
                  IconPlate(Icons.chevron_left, 'Previous vehicle', onTap: id > 0 ? () => _browse(-1) : null),
                  const SizedBox(width: 12),
                  _CarCard(spec, owned ? s.ups[id] : List.filled(6, 0), short),
                  const Spacer(),
                  if (owned)
                    Align(alignment: Alignment.topRight, child: SignButton('Drive', icon: Icons.play_arrow_rounded, size: short ? 24 : 28, onTap: () {
                      Navigator.push(context, MaterialPageRoute(builder: (_) => const MapScreen()));
                    }))
                  else
                    Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                      SignButton('Buy ${money(spec.price)}', size: 22, onTap: s.cash >= spec.price ? _buyCar : null),
                      if (s.cash < spec.price)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text('${money(spec.price - s.cash)} more needed', style: type(15)),
                        ),
                    ]),
                  const SizedBox(width: 12),
                  IconPlate(Icons.chevron_right, 'Next vehicle', onTap: id < cars.length - 1 ? () => _browse(1) : null),
                ]),
              ),
              SizedBox(
                height: cards,
                child: Row(children: [
                  for (final u in Up.values) ...[
                    if (u.index > 0) const SizedBox(width: 8),
                    Expanded(child: _UpCard(u, s, id, owned, short, () => _buyUp(u))),
                  ],
                ]),
              ),
            ]),
          ),
        ]);
      }),
    );
  }
}

class Logo extends StatelessWidget {
  const Logo({super.key, required this.size});
  final double size;
  @override
  Widget build(BuildContext context) => Semantics(
        label: 'Dead Throttle',
        excludeSemantics: true,
        child: Transform.rotate(
          angle: -.03,
          child: Plate(
            color: hazard,
            border: ink,
            pad: EdgeInsets.symmetric(horizontal: size * .4, vertical: size * .08),
            child: Text.rich(TextSpan(children: [
              TextSpan(text: 'DEAD ', style: type(size, danger)),
              TextSpan(text: 'THROTTLE', style: type(size, ink)),
            ])),
          ),
        ),
      );
}

class _CarCard extends StatelessWidget {
  const _CarCard(this.spec, this.lv, this.short);
  final bool short;
  final CarSpec spec;
  final List<int> lv;
  @override
  Widget build(BuildContext context) {
    final st = CarStats(spec, lv);
    Widget bar(String n, double v) => Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Row(children: [
            SizedBox(width: 50, child: Text(n, style: type(14, muted, FontWeight.w500))),
            Expanded(
              child: ClipRect(
                child: SizedBox(
                  height: 8,
                  child: ColoredBox(
                    color: const Color(0xFF3A322C),
                    child: AnimatedFractionallySizedBox(
                        duration: const Duration(milliseconds: 260),
                        curve: easeOut,
                        alignment: Alignment.centerLeft,
                        widthFactor: v.clamp(.04, 1.0),
                        child: const ColoredBox(color: hazard)),
                  ),
                ),
              ),
            ),
          ]),
        );
    return SizedBox(
      width: short ? 166 : 208,
      child: Plate(
        pad: EdgeInsets.all(short ? 8 : 12),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          FittedBox(child: Text(spec.name, style: type(22))),
          if (!short) Text(spec.blurb, maxLines: 2, overflow: TextOverflow.ellipsis, style: type(13, muted, FontWeight.w500)),
          bar('Speed', st.top / 34),
          bar('Ram', sqrt(spec.mass * st.ram / 12600)),
          bar('Hull', sqrt(st.hull / 1440)),
          bar('Tank', st.fuel / 60),
        ]),
      ),
    );
  }
}

class _UpCard extends StatelessWidget {
  const _UpCard(this.u, this.s, this.car, this.owned, this.short, this.onBuy);
  final Up u;
  final Save s;
  final int car;
  final bool owned, short;
  final VoidCallback onBuy;
  @override
  Widget build(BuildContext context) {
    final lv = s.ups[car][u.index], full = lv >= maxUp;
    final cost = full ? 0 : upgradeCost(cars[car], lv), can = owned && !full && s.cash >= cost;
    return Tooltip(
      message: upHelp[u]!,
      child: Press(
        label: '${upName[u]}, level $lv of $maxUp. ${upHelp[u]}. ${full ? 'Maxed' : 'Costs ${money(cost)}'}',
        onTap: can ? onBuy : null,
        child: Plate(
          pad: EdgeInsets.symmetric(horizontal: 8, vertical: short ? 5 : 8),
          border: can ? hazard : edge,
          child: Column(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            FittedBox(
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(_icons[u], size: 20, color: can ? hazard : muted),
                const SizedBox(width: 5),
                Text(upName[u]!, style: type(16)),
              ]),
            ),
            Row(children: [
              for (var i = 0; i < maxUp; i++)
                Expanded(
                    child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        height: 7,
                        margin: const EdgeInsets.symmetric(horizontal: 1.5),
                        color: i < lv ? hazard : const Color(0xFF443A32))),
            ]),
            FittedBox(child: Text(full ? 'MAX' : money(cost), style: type(17, full ? goo : (can ? bone : muted)))),
          ]),
        ),
      ),
    );
  }
}

class _GaragePainter extends CustomPainter {
  _GaragePainter(this.id, this.lv, this.owned, this.slide, this.dir, this.bounce, this.short, this.floor);

  /// Where wall meets concrete, just above the upgrade cards.
  final double floor;
  final int id, dir;
  final List<int> lv;
  final bool owned, short;
  final double slide, bounce;

  @override
  void paint(Canvas c, Size z) {
    // Corrugated wall, lit from one hanging lamp.
    c.drawRect(Offset.zero & z, Paint()..color = const Color(0xFF3B302B));
    final rib = Paint()..color = const Color(0xFF332924);
    for (var x = 0.0; x < z.width; x += 26) {
      c.drawRect(Rect.fromLTWH(x, 0, 11, floor), rib);
    }
    // Roll-up door open on the desert.
    final dw = z.width * .5, door = Rect.fromLTWH((z.width - dw) / 2 + z.width * .1, z.height * .12, dw, floor - z.height * .12);
    c.drawRect(
        door,
        Paint()
          ..shader = const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF6B2F45), Color(0xFFC2523A), Color(0xFFF9BC62)])
              .createShader(door));
    c.save();
    c.clipRect(door);
    glow(c, door.center.dx + dw * .2, floor - z.height * .16, z.height * .4, const Color(0x88FFE3A0));
    c.drawCircle(Offset(door.center.dx + dw * .2, floor - z.height * .16), z.height * .065, Paint()..color = const Color(0xFFFFE9B5));
    final h = z.height;
    c.drawPath(
        poly([door.left, floor, door.left, floor - h * .1, door.left + dw * .12, floor - h * .19, door.left + dw * .3, floor - h * .185, door.left + dw * .4, floor - h * .08, door.left + dw * .62, floor - h * .07, door.left + dw * .72, floor - h * .13, door.left + dw * .9, floor - h * .125, door.right, floor - h * .06, door.right, floor]),
        Paint()..color = const Color(0xFF8C3F42));
    c.drawPath(poly([door.left, floor, door.left, floor - h * .05, door.left + dw * .5, floor - h * .03, door.right, floor - h * .05, door.right, floor]),
        Paint()..color = const Color(0xFF5A2A35));
    for (var i = 0; i < 4; i++) {
      c.save();
      c.translate(door.left + dw * (.08 + i * .27), floor - h * .015);
      c.scale(h * .034);
      drawZombie(c, i == 2 ? Foe.bloater : Foe.walker, i * 1.7, i + 3);
      c.restore();
    }
    c.restore();
    c.drawRect(
        door,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 9
          ..color = ink);
    for (var i = 0; i < 3; i++) {
      c.drawRect(Rect.fromLTWH(door.left, door.top + i * 9, dw, 7), Paint()..color = const Color(0xFF75685C));
    }
    // Concrete floor with a hazard strip and light spill.
    final f = Rect.fromLTRB(0, floor, z.width, z.height);
    c.drawRect(f, Paint()..shader = const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF6A5A4D), Color(0xFF2A221E)]).createShader(f));
    c.drawPath(poly([door.left, floor, door.right, floor, door.right + 90, z.height, door.left - 90, z.height]), Paint()..color = const Color(0x33F9BC62));
    for (var x = 0.0; x < z.width; x += 34) {
      c.drawPath(poly([x, floor, x + 17, floor, x + 9, floor + 7, x - 8, floor + 7]), Paint()..color = hazard);
    }

    final spec = cars[id];
    final px = min(z.width * .33 / spec.len, z.height * .30 / (spec.h + .7)).clamp(20.0, 110.0);
    final e = easeOut.transform(slide);
    final low = spec.h * .32 + spec.clear * .62 + spec.r;
    final drop = sin(min(1, bounce) * pi * 3) * (1 - bounce) * .09;
    c.save();
    c.translate(z.width * .61 + (1 - e) * dir * z.width * .6, floor + z.height * .055);
    c.scale(px);
    c.drawOval(Rect.fromCenter(center: const Offset(0, 0), width: spec.len * 1.15, height: .4), Paint()..color = const Color(0x88120E0C));
    c.translate(0, -low + drop);
    if (!owned) {
      c.saveLayer(null, Paint()..colorFilter = const ColorFilter.mode(Color(0x99120E0C), BlendMode.srcATop));
    }
    drawParkedCar(c, id, lv);
    if (!owned) c.restore();
    c.restore();
  }

  @override
  bool shouldRepaint(_GaragePainter o) => true;
}
