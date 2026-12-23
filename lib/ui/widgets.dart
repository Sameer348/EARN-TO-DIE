import 'package:flutter/material.dart';
import '../app.dart';
import '../game/art.dart' show ink, hazard;

export '../game/art.dart' show ink, hazard, goo;

const bone = Color(0xFFF1E8D6);
const muted = Color(0xFFB9AD9A);
const panel = Color(0xF0211C19);
const edge = Color(0xFF54483D);
const danger = Color(0xFFD83A20);
const easeOut = Cubic(.23, 1, .32, 1);

TextStyle type(double size, [Color c = bone, FontWeight w = FontWeight.w600]) =>
    TextStyle(fontFamily: 'Oswald', fontSize: size, height: 1.2, color: c, fontWeight: w, fontFeatures: const [FontFeature.tabularFigures()]);

final gameTheme = ThemeData(
  brightness: Brightness.dark,
  fontFamily: 'Oswald',
  scaffoldBackgroundColor: ink,
  colorScheme: const ColorScheme.dark(primary: hazard, surface: Color(0xFF211C19), onSurface: bone, error: danger),
  pageTransitionsTheme: const PageTransitionsTheme(builders: {
    TargetPlatform.android: FadeForwardsPageTransitionsBuilder(backgroundColor: ink),
    TargetPlatform.iOS: FadeForwardsPageTransitionsBuilder(backgroundColor: ink),
  }),
);

String money(int v) {
  if (v >= 1000000) return '\$${(v / 1000000).toStringAsFixed(2)}M';
  final s = '$v', b = StringBuffer('\$');
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write(',');
    b.write(s[i]);
  }
  return '$b';
}

/// Every tappable thing: shrinks on press, clicks, buzzes, reads aloud.
class Press extends StatefulWidget {
  const Press({super.key, required this.label, required this.onTap, required this.child, this.sound = 'click'});
  final String label;
  final VoidCallback? onTap;
  final Widget child;
  final String sound;
  @override
  State<Press> createState() => _PressState();
}

class _PressState extends State<Press> {
  bool _down = false, _focus = false;

  void _go() {
    final g = GameScope.of(context);
    g.sfx.play(widget.sound, vol: .7);
    g.buzz();
    widget.onTap!();
  }

  @override
  Widget build(BuildContext context) {
    final on = widget.onTap != null;
    return Semantics(
      button: true,
      enabled: on,
      label: widget.label,
      onTap: on ? _go : null,
      excludeSemantics: true,
      child: FocusableActionDetector(
        enabled: on,
        onShowFocusHighlight: (f) => setState(() => _focus = f),
        actions: {ActivateIntent: CallbackAction<ActivateIntent>(onInvoke: (_) => _go())},
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: on ? (_) => setState(() => _down = true) : null,
          onTapCancel: () => setState(() => _down = false),
          onTapUp: (_) => setState(() => _down = false),
          onTap: on ? _go : null,
          child: AnimatedScale(
            scale: _down ? .96 : 1,
            duration: const Duration(milliseconds: 130),
            curve: easeOut,
            child: DecoratedBox(
              position: DecorationPosition.foreground,
              decoration: BoxDecoration(border: _focus ? Border.all(color: Colors.white, width: 3) : null),
              child: widget.child,
            ),
          ),
        ),
      ),
    );
  }
}

/// Road-sign plate with cut corners.
class Plate extends StatelessWidget {
  const Plate({super.key, required this.child, this.color = panel, this.border = edge, this.pad = const EdgeInsets.all(12), this.cut = 8});
  final Widget child;
  final Color color, border;
  final EdgeInsets pad;
  final double cut;
  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: ShapeDecoration(
            color: color, shape: BeveledRectangleBorder(borderRadius: BorderRadius.circular(cut), side: BorderSide(color: border, width: 2))),
        child: Padding(padding: pad, child: child),
      );
}

class SignButton extends StatelessWidget {
  const SignButton(this.text, {super.key, required this.onTap, this.icon, this.color = hazard, this.size = 20, this.sound = 'click', this.label});
  final String text;
  final String? label;
  final VoidCallback? onTap;
  final IconData? icon;
  final Color color;
  final double size;
  final String sound;
  @override
  Widget build(BuildContext context) {
    final on = onTap != null, fg = color.computeLuminance() > .3 ? ink : bone;
    return Press(
      label: label ?? text,
      onTap: onTap,
      sound: sound,
      child: Opacity(
        opacity: on ? 1 : .45,
        child: Plate(
          color: color,
          border: ink,
          pad: EdgeInsets.symmetric(horizontal: size * .9, vertical: size * .42),
          child: Row(mainAxisSize: MainAxisSize.min, mainAxisAlignment: MainAxisAlignment.center, children: [
            if (icon != null) Padding(padding: const EdgeInsets.only(right: 6), child: Icon(icon, size: size * 1.2, color: fg)),
            Flexible(child: FittedBox(fit: BoxFit.scaleDown, child: Text(text, style: type(size, fg)))),
          ]),
        ),
      ),
    );
  }
}

class IconPlate extends StatelessWidget {
  const IconPlate(this.icon, this.label, {super.key, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => Press(
        label: label,
        onTap: onTap,
        child: SizedBox.square(
            dimension: 48,
            child: Plate(pad: EdgeInsets.zero, child: Icon(icon, color: onTap == null ? edge : bone, size: 26))),
      );
}

class CashPlate extends StatelessWidget {
  const CashPlate(this.cash, {super.key});
  final int cash;
  @override
  Widget build(BuildContext context) => Semantics(
        label: 'Cash ${money(cash)}',
        excludeSemantics: true,
        child: Plate(
          pad: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          child: TweenAnimationBuilder<double>(
            tween: Tween(end: cash.toDouble()),
            duration: const Duration(milliseconds: 450),
            curve: easeOut,
            builder: (_, v, _) => Text(money(v.round()), style: type(22, hazard)),
          ),
        ),
      );
}

class Stars extends StatelessWidget {
  const Stars(this.n, {super.key, this.size = 18});
  final int n;
  final double size;
  @override
  Widget build(BuildContext context) => Semantics(
        label: '$n of 3 stars',
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          for (var i = 0; i < 3; i++) Icon(i < n ? Icons.star_rounded : Icons.star_outline_rounded, size: size, color: i < n ? hazard : muted),
        ]),
      );
}

Future<T?> showPlate<T>(BuildContext context, Widget child, {bool dismissible = true}) => showGeneralDialog<T>(
      context: context,
      barrierDismissible: dismissible,
      barrierLabel: 'Close',
      barrierColor: const Color(0xAA0D0B0A),
      transitionDuration: const Duration(milliseconds: 220),
      transitionBuilder: (c, a, _, w) {
        final v = CurvedAnimation(parent: a, curve: easeOut);
        return FadeTransition(
            opacity: v,
            child: MediaQuery.disableAnimationsOf(c) ? w : ScaleTransition(scale: Tween(begin: .95, end: 1.0).animate(v), child: w));
      },
      pageBuilder: (_, _, _) => SafeArea(
          child: Center(
              child: Padding(
                  padding: const EdgeInsets.all(12), child: Material(type: MaterialType.transparency, child: child)))),
    );
