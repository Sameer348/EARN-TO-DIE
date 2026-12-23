import 'dart:convert';
import 'package:flutter/services.dart';

/// Real fonts, so layout checks measure real text.
Future<void> loadFonts() async {
  for (final f in jsonDecode(await rootBundle.loadString('FontManifest.json')) as List) {
    final l = FontLoader(f['family'] as String);
    for (final a in f['fonts'] as List) {
      l.addFont(rootBundle.load(a['asset'] as String));
    }
    await l.load();
  }
}
