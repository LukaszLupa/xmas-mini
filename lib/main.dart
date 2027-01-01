import 'dart:async';

import 'package:flame/game.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'game.dart';
import 'privacy.dart';
import 'sound.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  unawaited(Sound.init());
  runApp(GameApp(ChristmasGame()));
}

class GameApp extends StatelessWidget {
  const GameApp(this.game, {super.key});

  final ChristmasGame game;

  @override
  Widget build(BuildContext context) => WidgetsApp(
    title: 'Świąteczna Przygoda',
    color: const Color(0xFFBFE3F5),
    debugShowCheckedModeBanner: false,
    pageRouteBuilder: <T>(settings, builder) => PageRouteBuilder<T>(
      settings: settings,
      pageBuilder: (context, _, _) => builder(context),
    ),
    // canPop: false keeps the system back gesture from closing the game.
    // It works only inside a route, hence home instead of builder.
    home: PopScope(
      canPop: false,
      onPopInvokedWithResult: (_, _) => game.closePrivacy(),
      // Raw pointers instead of Flame's gestures: a resting palm must never
      // turn a drag into a two-finger gesture.
      child: Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown: (e) => game.pointerDown(e.pointer, e.localPosition),
        onPointerMove: (e) => game.pointerMove(e.pointer, e.localPosition),
        onPointerUp: (e) => game.pointerUp(e.pointer),
        onPointerCancel: (e) => game.pointerUp(e.pointer),
        child: GameWidget(
          game: game,
          overlayBuilderMap: {
            PrivacyOverlay.id: (_, ChristmasGame game) =>
                PrivacyOverlay(onClose: game.closePrivacy),
          },
        ),
      ),
    ),
  );
}
