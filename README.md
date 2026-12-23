# Dead Throttle: Zombie Car Game

Offline 2D zombie driving game for Android and iOS, made with Flutter. Ram the horde, earn cash, upgrade six vehicles and reach the last ship. No ads, purchases, accounts, permissions or data collection.

![Feature graphic](store/feature_graphic_1024x500.png)

- Website: https://sameer348.github.io/EARN-TO-DIE/
- [Privacy Policy](docs/privacy.html), [Terms](docs/terms.html), [Store listing](store/STORE_LISTING.md), [Spec](SPEC.md)

## Run
```bash
flutter pub get
flutter run
```
Keyboard: right arrow gas, left arrow brake, up arrow nitro.

## Code
- `lib/game/` rules in plain Dart: `catalog` (all tuning), `track`, `car`, `world`, `save`
- `lib/game/` drawing: `art`, `scenery`, `view`. All art is drawn in code.
- `lib/ui/` screens, `lib/legal.dart` the policy text used by the app and the website

## Test
```bash
flutter test
```
`campaign_test` plays all 20 stages with a bot that uses only the three buttons and spends only what it earned. After changing `catalog.dart`, run `dart run tool/balance.dart` to see the curve.

## Rebuild assets
```bash
python3 tool/make_audio.py
OUT=build/shots flutter test tool/shots/brand_test.dart
SIZE=play OUT=build/shots flutter test tool/shots/shots_test.dart
python3 tool/make_icons.py build/shots
python3 tool/make_store_shots.py build/shots play
dart run tool/make_site.dart
```

## Release
Signing is read from `android/key.properties` (git-ignored). Then `flutter build appbundle`.

## Credits
Oswald font: SIL Open Font License (`assets/fonts/OFL.txt`). All other art, sound and code are original to this project.
