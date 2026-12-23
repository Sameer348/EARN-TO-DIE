// Builds the privacy, terms and support pages from the in-app text. Run: dart run tool/make_site.dart
import 'dart:convert';
import 'dart:io';
import 'package:dead_throttle/legal.dart';

const issues = 'https://github.com/Sameer348/EARN-TO-DIE/issues';

String page(String title, String desc, String body) => '''<!doctype html>
<html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>$title | Dead Throttle</title><meta name="description" content="$desc"><link rel="icon" href="icon.png"><link rel="stylesheet" href="style.css"></head>
<body class="doc"><header><a class="plate" href="./"><b>DEAD</b> THROTTLE</a></header><main>
<h1>$title</h1>
$body
</main><footer><a href="./">Home</a><a href="privacy.html">Privacy Policy</a><a href="terms.html">Terms of Service</a><a href="support.html">Support</a></footer></body></html>
''';

String sections(List<(String, String)> l) => [
      '<p class="date">Effective $effective</p>',
      for (final (h, p) in l)
        '<h2>$h</h2><p>${htmlEscape.convert(p).replaceAll('github.com/Sameer348/EARN-TO-DIE/issues', '<a href="$issues">github.com/Sameer348/EARN-TO-DIE/issues</a>')}</p>',
    ].join('\n');

void main() {
  void w(String f, String s) => File('docs/$f').writeAsStringSync(s);
  w('privacy.html', page('Privacy Policy', 'Dead Throttle collects no personal data.', sections(privacyPolicy)));
  w('terms.html', page('Terms of Service', 'Terms for playing Dead Throttle.', sections(termsOfService)));
  w('support.html', page('Support', 'Get help with Dead Throttle.', '''<h2>Report a problem</h2><p>Tell us your phone model, the stage you were on and what happened: <a href="$issues">open an issue on GitHub</a>. A free GitHub account is needed. Messages there are public, so please leave out personal details.</p>
<h2>I run out of fuel too soon</h2><p>Buy the fuel tank upgrade first and pick up the red cans on the road. Cash from failed runs is always kept.</p>
<h2>My car keeps getting wrecked</h2><p>Armor protects the hull and makes ramming stronger. Slow cars get clawed, so keep your speed up.</p>
<h2>I lost my progress</h2><p>Progress is stored only on your device. If the game was uninstalled or its data was cleared, it cannot be restored.</p>'''));
}
