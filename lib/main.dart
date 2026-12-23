import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'app.dart';
import 'store.dart';
import 'ui/garage.dart';
import 'ui/widgets.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks(['Oswald font'], await rootBundle.loadString('assets/fonts/OFL.txt'));
  });
  await SystemChrome.setPreferredOrientations([DeviceOrientation.landscapeLeft, DeviceOrientation.landscapeRight]);
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  runApp(DeadThrottle(game: Game(await loadSave())));
}

class DeadThrottle extends StatefulWidget {
  const DeadThrottle({super.key, required this.game});
  final Game game;
  @override
  State<DeadThrottle> createState() => _DeadThrottleState();
}

class _DeadThrottleState extends State<DeadThrottle> {
  late final _life = AppLifecycleListener(
      onHide: () => widget.game.sfx.pause(true), onShow: () => widget.game.sfx.pause(false));

  @override
  void initState() {
    super.initState();
    _life;
  }

  @override
  void dispose() {
    _life.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => GameScope(
        game: widget.game,
        child: MaterialApp(
          title: 'Dead Throttle',
          debugShowCheckedModeBanner: false,
          theme: gameTheme,
          builder: (c, child) => MediaQuery.withClampedTextScaling(maxScaleFactor: 1.2, child: child!),
          home: const GarageScreen(),
        ),
      );
}
