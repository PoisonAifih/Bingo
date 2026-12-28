import 'dart:async';

import 'package:bingo_caller/caller/app_language.dart';
import 'package:bingo_caller/caller/language_caller.dart';
import 'package:bingo_caller/caller/speech.dart';
import 'package:bingo_caller/game/bingo_game.dart';
import 'package:bingo_caller/settings/settings.dart';
import 'package:bingo_caller/ui/bingo_ball.dart';
import 'package:bingo_caller/ui/bingo_screen.dart';
import 'package:bingo_caller/update/app_updater.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final Settings settings = await Settings.load();
  final TtsSpeechEngine speech = TtsSpeechEngine();
  final AssetClipPlayer player = AssetClipPlayer();
  final LanguageCaller caller = LanguageCaller(
    speech: speech,
    player: player,
    language: languageFor(settings.languageCode),
  );
  final BingoGame game = BingoGame(
    caller: caller,
    seconds: settings.seconds,
  );

  // iPhones only allow updates through Apple, and a debug build is signed with
  // another key, so only the real Android app updates itself.
  final AppUpdater? updater =
      kReleaseMode && defaultTargetPlatform == TargetPlatform.android
          ? AppUpdater(
              device: AndroidUpdateDevice(),
              source: HttpReleaseSource(),
            )
          : null;

  runApp(
    BingoApp(
      game: game,
      caller: caller,
      settings: settings,
      updater: updater,
      onAwakeChanged: (bool awake) {
        try {
          unawaited(
            WakelockPlus.toggle(enable: awake).catchError(
              (Object _, StackTrace _) {},
            ),
          );
        } catch (_) {}
      },
      onDispose: () {
        game.dispose();
        caller.dispose();
        updater?.dispose();
        unawaited(player.dispose());
      },
    ),
  );
}

class BingoApp extends StatefulWidget {
  const BingoApp({
    super.key,
    required this.game,
    required this.caller,
    required this.settings,
    this.updater,
    this.onAwakeChanged,
    this.onDispose,
  });

  final BingoGame game;
  final LanguageCaller caller;
  final Settings settings;
  final AppUpdater? updater;
  final void Function(bool awake)? onAwakeChanged;
  final VoidCallback? onDispose;

  @override
  State<BingoApp> createState() => _BingoAppState();
}

class _BingoAppState extends State<BingoApp> {
  bool _awake = false;

  @override
  void initState() {
    super.initState();
    widget.game.addListener(_syncAwake);
    _syncAwake();
  }

  void _syncAwake() {
    final bool shouldBeAwake = widget.game.status == GameStatus.running;
    if (shouldBeAwake != _awake) {
      _awake = shouldBeAwake;
      widget.onAwakeChanged?.call(_awake);
    }
  }

  @override
  void dispose() {
    widget.game.removeListener(_syncAwake);
    if (_awake) {
      _awake = false;
      widget.onAwakeChanged?.call(false);
    }
    widget.onDispose?.call();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        fontFamily: kBodyFont,
      ),
      home: BingoScreen(
        game: widget.game,
        caller: widget.caller,
        settings: widget.settings,
        updater: widget.updater,
      ),
    );
  }
}
