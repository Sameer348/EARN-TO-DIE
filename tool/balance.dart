// Prints how a bot gets through the campaign. Run: dart run tool/balance.dart
// ignore_for_file: avoid_print, avoid_relative_lib_imports
import 'package:dead_throttle/game/catalog.dart';
import 'package:dead_throttle/game/save.dart';
import 'package:dead_throttle/game/world.dart';
import '../test/support/bot.dart';

void main() {
  final s = Save();
  var time = 0.0, total = 0;
  for (var i = 0; i < stageCount; i++) {
    final log = <String>[];
    for (var n = 0; n < 25 && s.stars[i] == 0; n++) {
      shop(s);
      final w = World(Stage(i), s.stats);
      final r = play(w);
      s.apply(w.stage, r);
      time += w.time;
      total++;
      log.add('${r.reason.name.substring(0, 2)}${(w.progress * 100).round()}%\$${r.total}k${r.kills}/${r.totalFoes}f${r.flips}');
    }
    print('$i ${Stage(i).length.round()}m car${s.car}${s.ups[s.car]} \$${s.cash} *${s.stars[i]}: ${log.join(' ')}');
    if (s.stars[i] == 0) break;
  }
  print('runs $total, ${(time / 60).round()} min');
}
