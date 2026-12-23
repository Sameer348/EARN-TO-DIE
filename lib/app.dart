import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'audio.dart';
import 'game/save.dart';
import 'store.dart';

/// The save and the speakers, shared by every screen.
class Game extends ChangeNotifier {
  Game(this.save, {bool audio = true}) {
    if (audio) sfx.init();
    applySettings();
  }
  final Save save;
  final sfx = Audio();

  void applySettings() {
    sfx.sound = save.sound;
    sfx.music = save.music;
  }

  /// Changes the save, writes it and redraws listeners.
  void change(void Function(Save) f) {
    f(save);
    storeSave(save);
    notifyListeners();
  }

  void buzz([bool strong = false]) {
    if (!save.haptics) return;
    strong ? HapticFeedback.heavyImpact() : HapticFeedback.lightImpact();
  }
}

class GameScope extends InheritedNotifier<Game> {
  const GameScope({super.key, required Game game, required super.child}) : super(notifier: game);
  static Game of(BuildContext c) => c.dependOnInheritedWidgetOfExactType<GameScope>()!.notifier!;
}
