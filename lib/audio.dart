import 'dart:math';
import 'package:flutter_soloud/flutter_soloud.dart';

/// Sound is optional: any failure leaves the game silent but playable.
class Audio {
  final _so = SoLoud.instance;
  final _src = <String, AudioSource>{};
  final _last = <String, DateTime>{};
  final _rng = Random();
  bool sound = true, _music = true, _ready = false;
  String? _track;
  SoundHandle? _musicH, _engine, _boost;

  static const _names = [
    'engine', 'boost', 'splat0', 'splat1', 'splat2', 'crunch', 'crate', 'explode', 'gun', 'slam', 'acid', 'click',
    'cash', 'pickup', 'upgrade', 'stunt', 'win', 'lose', 'music_drive', 'music_garage',
  ];

  Future<void> init() async {
    try {
      await _so.init();
      for (final n in _names) {
        _src[n] = await _so.loadAsset('assets/audio/$n.wav');
      }
      _ready = true;
      _startMusic();
    } catch (_) {}
  }

  void _try(void Function() f) {
    if (!_ready) return;
    try {
      f();
    } catch (_) {}
  }

  /// [gap] stops the same sound from stacking up in a crowd.
  void play(String n, {double vol = 1, int gap = 45}) {
    if (!sound) return;
    final now = DateTime.now(), l = _last[n];
    if (l != null && now.difference(l).inMilliseconds < gap) return;
    _last[n] = now;
    _try(() => _so.setRelativePlaySpeed(_so.play(_src[n]!, volume: vol), .94 + _rng.nextDouble() * .12));
  }

  void splat(double vol) => play('splat${_rng.nextInt(3)}', vol: vol, gap: 30);

  set music(bool on) {
    if (on == _music) return;
    _music = on;
    _startMusic();
  }

  void track(String? n) {
    if (_track == n) return;
    _track = n;
    _startMusic();
  }

  void _startMusic() => _try(() {
        if (_musicH != null) _so.stop(_musicH!);
        _musicH = _music && _track != null ? _so.play(_src[_track]!, volume: .34, looping: true) : null;
      });

  /// Called every frame of a run. [rev] is 0..1.
  void engine(double rev, bool gas, bool boost) => _try(() {
        if (!sound) return stopEngine();
        _engine ??= _so.play(_src['engine']!, volume: 0, looping: true);
        _boost ??= _so.play(_src['boost']!, volume: 0, looping: true);
        _so.setRelativePlaySpeed(_engine!, .7 + rev * 1.7);
        _so.setVolume(_engine!, gas ? .42 : .22);
        _so.setVolume(_boost!, boost ? .6 : 0);
      });

  void stopEngine() => _try(() {
        for (final h in [_engine, _boost]) {
          if (h != null) _so.stop(h);
        }
        _engine = _boost = null;
      });

  /// Silences music while the app is in the background.
  void pause(bool p) => _try(() {
        if (_musicH != null) _so.setPause(_musicH!, p);
        if (p) stopEngine();
      });
}
