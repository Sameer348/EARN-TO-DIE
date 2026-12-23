import 'package:flutter/material.dart';
import '../app.dart';
import '../game/save.dart';
import '../legal.dart';
import 'widgets.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final g = GameScope.of(context), s = g.save;
    Widget toggle(String name, String help, bool v, void Function(Save, bool) set) => SwitchListTile(
          title: Text(name, style: type(18)),
          subtitle: Text(help, style: type(14, muted, FontWeight.w500)),
          value: v,
          activeThumbColor: hazard,
          onChanged: (on) {
            g.change((s) => set(s, on));
            g.applySettings();
          },
        );
    Widget link(IconData i, String name, VoidCallback go, {Color c = bone}) => ListTile(
        leading: Icon(i, color: c), title: Text(name, style: type(18, c)), trailing: const Icon(Icons.chevron_right, color: muted), onTap: go);
    void open(Widget w) => Navigator.push(context, MaterialPageRoute(builder: (_) => w));
    return _Page(title: 'Settings', children: [
      toggle('Sound effects', 'Engine, crashes and guns', s.sound, (s, v) => s.sound = v),
      toggle('Music', 'Garage and road tracks', s.music, (s, v) => s.music = v),
      toggle('Vibration', 'Taps and heavy hits', s.haptics, (s, v) => s.haptics = v),
      toggle('Screen shake', 'Turn off if motion bothers you', s.shake, (s, v) => s.shake = v),
      const Divider(color: edge),
      link(Icons.sports_esports, 'How to play', () => showPlate(context, const HowToPlay())),
      link(Icons.privacy_tip_outlined, 'Privacy Policy', () => open(const DocScreen('Privacy Policy', privacyPolicy))),
      link(Icons.gavel, 'Terms of Service', () => open(const DocScreen('Terms of Service', termsOfService))),
      link(Icons.description_outlined, 'Open-source licences',
          () => showLicensePage(context: context, applicationName: 'Dead Throttle', applicationVersion: '1.0.0')),
      link(Icons.delete_outline, 'Reset progress', () => _reset(context, g), c: const Color(0xFFFF8066)),
    ]);
  }

  Future<void> _reset(BuildContext context, Game g) async {
    final yes = await showPlate<bool>(
        context,
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Plate(
            pad: const EdgeInsets.all(20),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text('Reset all progress?', style: type(24)),
              const SizedBox(height: 6),
              Text('Your cash, vehicles, upgrades and stars will be deleted. This cannot be undone.',
                  textAlign: TextAlign.center, style: type(16, muted, FontWeight.w500)),
              const SizedBox(height: 16),
              Wrap(spacing: 12, runSpacing: 8, children: [
                Builder(builder: (c) => SignButton('Keep progress', onTap: () => Navigator.pop(c, false))),
                Builder(builder: (c) => SignButton('Reset', color: danger, onTap: () => Navigator.pop(c, true))),
              ]),
            ]),
          ),
        ));
    if (yes == true) g.change((s) => s.reset());
  }
}

class DocScreen extends StatelessWidget {
  const DocScreen(this.title, this.body, {super.key});
  final String title;
  final List<(String, String)> body;
  @override
  Widget build(BuildContext context) => _Page(title: title, children: [
        Text('Effective $effective', style: type(14, muted, FontWeight.w500)),
        for (final (h, p) in body) ...[
          const SizedBox(height: 16),
          Semantics(header: true, child: Text(h, style: type(19, hazard))),
          const SizedBox(height: 4),
          SelectableText(p, style: type(16, bone, FontWeight.w500).copyWith(height: 1.5)),
        ],
        const SizedBox(height: 24),
      ]);
}

class _Page extends StatelessWidget {
  const _Page({required this.title, required this.children});
  final String title;
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
              child: Row(children: [
                IconPlate(Icons.arrow_back, 'Back', onTap: () => Navigator.pop(context)),
                const SizedBox(width: 14),
                Semantics(header: true, child: Text(title, style: type(26))),
              ]),
            ),
            Expanded(
              child: Center(
                child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 680),
                    child: ListView(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4), children: children)),
              ),
            ),
          ]),
        ),
      );
}

class HowToPlay extends StatelessWidget {
  const HowToPlay({super.key});
  @override
  Widget build(BuildContext context) {
    Widget row(IconData i, String h, String p) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: Row(children: [
            Icon(i, color: hazard, size: 28),
            const SizedBox(width: 14),
            Expanded(
                child: Text.rich(TextSpan(children: [
              TextSpan(text: '$h  ', style: type(17)),
              TextSpan(text: p, style: type(16, muted, FontWeight.w500)),
            ]))),
          ]),
        );
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 560),
      child: Plate(
        pad: const EdgeInsets.fromLTRB(22, 14, 22, 14),
        child: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text('How to play', style: type(24)),
            const SizedBox(height: 6),
            row(Icons.speed, 'Gas and brake', 'Hold to drive. In the air, gas lifts the nose and brake drops it.'),
            row(Icons.bolt, 'Nitro', 'A burst of speed. Kills and flips refill it.'),
            row(Icons.directions_car, 'Hit hard', 'Fast cars splatter zombies. Slow cars get clawed.'),
            row(Icons.my_location, 'Roof gun', 'Fires by itself once you buy it.'),
            row(Icons.build, 'Spend it', 'You keep the cash from every run, even a bad one.'),
            const SizedBox(height: 8),
            SignButton('Got it', onTap: () => Navigator.pop(context)),
          ]),
        ),
      ),
    );
  }
}
