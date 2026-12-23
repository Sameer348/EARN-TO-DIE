import 'dart:math';
import 'package:flutter/material.dart';
import '../app.dart';
import '../game/catalog.dart';
import '../game/scenery.dart';
import 'drive.dart';
import 'widgets.dart';

class MapScreen extends StatefulWidget {
  const MapScreen({super.key});
  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  ScrollController? _scroll;

  @override
  void dispose() {
    _scroll?.dispose();
    super.dispose();
  }

  void _go(Stage s) => Navigator.push(context, MaterialPageRoute(builder: (_) => DriveScreen(stage: s)));

  @override
  Widget build(BuildContext context) {
    final s = GameScope.of(context).save;
    return Scaffold(
      body: SafeArea(
        minimum: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        child: Column(children: [
          Row(children: [
            IconPlate(Icons.arrow_back, 'Back to garage', onTap: () => Navigator.pop(context)),
            const SizedBox(width: 14),
            Semantics(header: true, child: Text('Road to the harbour', style: type(24))),
            const Spacer(),
            CashPlate(s.cash),
          ]),
          const SizedBox(height: 10),
          Expanded(
            child: LayoutBuilder(builder: (context, box) {
              final w = min(330.0, box.maxWidth * .46);
              // Open on the region being played.
              _scroll ??= ScrollController(
                  initialScrollOffset: max(0, min((s.unlocked ~/ stagesPerRegion - .4) * (w + 12), 6 * (w + 12) - 12 - box.maxWidth)));
              return ListView(controller: _scroll, scrollDirection: Axis.horizontal, children: [
                for (var r = 0; r < regions.length; r++)
                  Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: SizedBox(width: w, child: _RegionCard(r, s.stars, s.unlocked, _go)),
                  ),
                SizedBox(width: w, child: _endless(s.endlessOpen, s.bestEndless)),
              ]);
            }),
          ),
        ]),
      ),
    );
  }

  Widget _endless(bool open, int best) => Plate(
        pad: EdgeInsets.zero,
        child: ClipRect(
          child: CustomPaint(
            painter: const _Sky(1, 900),
            child: Container(
              color: const Color(0x66000000),
              padding: const EdgeInsets.all(16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Endless Road', style: type(24)),
                Text(open ? 'All regions, one tank at a time. How far can you get?' : 'Beat ${regions[0].bossName} in Dustbowl to open this road.',
                    style: type(16, bone, FontWeight.w500)),
                const Spacer(),
                if (best > 0) Text('Best: $best m', style: type(20, hazard)),
                const SizedBox(height: 8),
                SignButton(open ? 'Drive' : 'Locked', icon: open ? Icons.all_inclusive : Icons.lock, onTap: open ? () => _go(Stage.endless()) : null),
              ]),
            ),
          ),
        ),
      );
}

class _Sky extends CustomPainter {
  const _Sky(this.region, this.at);
  final int region;
  final double at;
  @override
  void paint(Canvas c, Size z) {
    c.clipRect(Offset.zero & z);
    Backdrop().paint(c, z, region, at, 0, 0);
  }

  @override
  bool shouldRepaint(_Sky o) => o.region != region;
}

class _RegionCard extends StatelessWidget {
  const _RegionCard(this.region, this.stars, this.unlocked, this.go);
  final int region, unlocked;
  final List<int> stars;
  final void Function(Stage) go;

  @override
  Widget build(BuildContext context) {
    final r = regions[region], open = unlocked >= region * stagesPerRegion;
    return Plate(
      pad: EdgeInsets.zero,
      child: ClipRect(
        child: RepaintBoundary(
          child: CustomPaint(
            painter: _Sky(region, 120),
            child: Container(
              padding: const EdgeInsets.all(14),
              color: open ? const Color(0x55100C0A) : const Color(0xBB100C0A),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('${region + 1}. ${r.name}', style: type(24)),
                Text(r.blurb, style: type(15, bone, FontWeight.w500)),
                const Spacer(),
                Row(children: [
                  for (var i = 0; i < stagesPerRegion; i++) ...[
                    if (i > 0) const SizedBox(width: 8),
                    Expanded(child: _node(region * stagesPerRegion + i)),
                  ],
                ]),
              ]),
            ),
          ),
        ),
      ),
    );
  }

  Widget _node(int i) {
    final st = Stage(i), open = i <= unlocked, now = i == unlocked && stars[i] == 0;
    return Press(
      label: '${st.title}${st.hasBoss ? ', boss ${st.r.bossName}' : ''}. ${open ? '${stars[i]} of 3 stars' : 'Locked'}',
      onTap: open ? () => go(st) : null,
      child: Plate(
        color: now ? hazard : (open ? panel : const Color(0xCC1B1613)),
        border: now ? ink : (st.hasBoss && open ? danger : edge),
        pad: const EdgeInsets.symmetric(vertical: 8, horizontal: 2),
        child: SizedBox(
          height: 58,
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            if (!open)
              const Icon(Icons.lock, color: muted, size: 24)
            else
              Text(st.hasBoss ? 'BOSS' : '${st.step + 1}', style: type(st.hasBoss ? 19 : 24, now ? ink : bone)),
            const SizedBox(height: 4),
            if (open) now ? Text('GO', style: type(16, ink)) : FittedBox(child: Stars(stars[i], size: 17)),
          ]),
        ),
      ),
    );
  }
}
