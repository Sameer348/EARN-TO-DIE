import 'dart:convert';
import 'catalog.dart';
import 'world.dart';

/// Everything the player owns. Stored as one JSON string on the device.
class Save {
  int cash = 0, car = 0, bestEndless = 0, lastStage = 0;
  Set<int> owned = {0};
  List<List<int>> ups = [for (final _ in cars) List.filled(Up.values.length, 0)];
  List<int> stars = List.filled(stageCount, 0);
  List<double> best = List.filled(stageCount, 0);
  bool sound = true, music = true, haptics = true, shake = true, seenHelp = false;

  int get unlocked {
    final i = stars.indexOf(0);
    return i < 0 ? stageCount - 1 : i;
  }

  bool get endlessOpen => stars[stagesPerRegion - 1] > 0;
  int get totalStars => stars.fold(0, (a, b) => a + b);
  CarStats get stats => CarStats(cars[car], [...ups[car]]);

  bool buyCar(int i) {
    if (owned.contains(i) || cash < cars[i].price) return false;
    cash -= cars[i].price;
    owned.add(i);
    car = i;
    return true;
  }

  bool buyUp(Up u) {
    final lv = ups[car][u.index];
    if (lv >= maxUp) return false;
    final cost = upgradeCost(cars[car], lv);
    if (cash < cost) return false;
    cash -= cost;
    ups[car][u.index]++;
    return true;
  }

  /// Books a finished run. Returns true when it set a new best distance.
  bool apply(Stage s, RunResult r) {
    cash += r.total;
    if (s.endless) {
      final d = r.distance.round();
      if (d <= bestEndless) return false;
      bestEndless = d;
      return true;
    }
    if (r.stars > stars[s.index]) stars[s.index] = r.stars;
    if (r.distance <= best[s.index]) return false;
    best[s.index] = r.distance;
    return true;
  }

  /// Clears progress and keeps the player's settings.
  void reset() {
    final n = Save();
    cash = n.cash;
    car = n.car;
    bestEndless = n.bestEndless;
    lastStage = n.lastStage;
    owned = n.owned;
    ups = n.ups;
    stars = n.stars;
    best = n.best;
  }

  String encode() => jsonEncode({
        'cash': cash, 'car': car, 'endless': bestEndless, 'last': lastStage, 'owned': owned.toList(), 'ups': ups,
        'stars': stars, 'best': best, 'sound': sound, 'music': music, 'haptics': haptics, 'shake': shake, 'help': seenHelp,
      });

  /// Reads a save, ignoring any field that is missing or out of range.
  static Save decode(String? raw) {
    final s = Save();
    Object? j;
    try {
      j = raw == null ? null : jsonDecode(raw);
    } on FormatException {
      return s;
    }
    if (j is! Map) return s;
    int n(Object? v, int hi) => v is num && v.isFinite ? v.toInt().clamp(0, hi) : 0;
    bool b(Object? v, bool d) => v is bool ? v : d;
    final owned = j['owned'], ups = j['ups'], stars = j['stars'], best = j['best'];
    s.cash = n(j['cash'], 1 << 40);
    s.bestEndless = n(j['endless'], 1 << 30);
    if (owned is List) s.owned.addAll(owned.whereType<int>().where((i) => i >= 0 && i < cars.length));
    if (ups is List) {
      for (var c = 0; c < ups.length && c < cars.length; c++) {
        final row = ups[c];
        if (row is! List) continue;
        for (var u = 0; u < row.length && u < Up.values.length; u++) {
          s.ups[c][u] = n(row[u], maxUp);
        }
      }
    }
    if (stars is List) {
      for (var i = 0; i < stars.length && i < stageCount; i++) {
        s.stars[i] = n(stars[i], 3);
      }
    }
    if (best is List) {
      for (var i = 0; i < best.length && i < stageCount; i++) {
        s.best[i] = n(best[i], 100000).toDouble();
      }
    }
    final car = n(j['car'], cars.length - 1);
    s.car = s.owned.contains(car) ? car : 0;
    s.lastStage = n(j['last'], s.unlocked);
    s.sound = b(j['sound'], true);
    s.music = b(j['music'], true);
    s.haptics = b(j['haptics'], true);
    s.shake = b(j['shake'], true);
    s.seenHelp = b(j['help'], false);
    return s;
  }
}
