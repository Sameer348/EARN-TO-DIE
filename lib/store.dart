import 'package:shared_preferences/shared_preferences.dart';
import 'game/save.dart';

const _key = 'save';

Future<Save> loadSave() async {
  try {
    return Save.decode((await SharedPreferences.getInstance()).getString(_key));
  } catch (_) {
    return Save(); // storage unavailable: play on without it
  }
}

Future<void> storeSave(Save s) async {
  try {
    await (await SharedPreferences.getInstance()).setString(_key, s.encode());
  } catch (_) {}
}
