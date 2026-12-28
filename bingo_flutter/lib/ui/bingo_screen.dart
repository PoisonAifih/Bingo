import 'dart:async';
import 'dart:math' as math;

import 'package:bingo_caller/caller/app_language.dart';
import 'package:bingo_caller/caller/language_caller.dart';
import 'package:bingo_caller/game/bingo_game.dart';
import 'package:bingo_caller/settings/settings.dart';
import 'package:bingo_caller/ui/bingo_ball.dart';
import 'package:bingo_caller/ui/bingo_board.dart';
import 'package:bingo_caller/ui/bingo_dialogs.dart';
import 'package:bingo_caller/update/app_updater.dart';
import 'package:material_ui/material_ui.dart';

class BingoScreen extends StatefulWidget {
  const BingoScreen({
    super.key,
    required this.game,
    required this.caller,
    required this.settings,
    this.updater,
  });

  final BingoGame game;
  final LanguageCaller caller;
  final Settings settings;
  final AppUpdater? updater;

  @override
  State<BingoScreen> createState() => _BingoScreenState();
}

class _BingoScreenState extends State<BingoScreen> with WidgetsBindingObserver {
  late AppLanguage _language;

  @override
  void initState() {
    super.initState();
    _language = widget.caller.language;
    WidgetsBinding.instance.addObserver(this);
    widget.game.addListener(_offerUpdate);
    widget.updater?.addListener(_offerUpdate);
    unawaited(widget.updater?.check());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.game.removeListener(_offerUpdate);
    widget.updater?.removeListener(_offerUpdate);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      widget.game.stop();
    } else if (state == AppLifecycleState.resumed) {
      unawaited(widget.updater?.check());
    }
  }

  /// Installing closes the app, so this waits until no game is in progress and
  /// no other dialog is open.
  Future<void> _offerUpdate() async {
    final AppUpdater? updater = widget.updater;
    final UpdateOffer? offer = updater?.offer;
    final GameStatus status = widget.game.status;
    if (updater == null ||
        offer == null ||
        !mounted ||
        (status != GameStatus.ready && status != GameStatus.finished) ||
        ModalRoute.of(context)?.isCurrent == false) {
      return;
    }
    final bool accepted = await showUpdateDialog(
      context: context,
      offer: offer,
      text: _language.text,
    );
    if (accepted) {
      unawaited(updater.accept());
    } else {
      updater.dismiss();
    }
  }

  Future<void> _onStartPressed() async {
    if (widget.game.seconds == 0) {
      await showSetTimerDialog(context: context, text: _language.text);
      unawaited(_offerUpdate());
      return;
    }
    widget.game.start();
  }

  Future<void> _onTimerPressed() async {
    final int? picked = await showTimerDialog(
      context: context,
      initialSeconds: widget.game.seconds,
      text: _language.text,
    );
    if (!mounted) {
      return;
    }
    if (picked != null) {
      widget.game.setSeconds(picked);
      unawaited(widget.settings.setSeconds(picked));
    }
    unawaited(_offerUpdate());
  }

  void _onLanguageSelected(AppLanguage next) {
    if (next.code == _language.code) {
      return;
    }
    setState(() => _language = next);
    widget.caller.language = next;
    unawaited(widget.settings.setLanguageCode(next.code));
  }

  Future<void> _onHistoryPressed() async {
    await showHistoryDialog(
      context: context,
      mostCalled: widget.game.mostCalled(),
      text: _language.text,
    );
    unawaited(_offerUpdate());
  }

  String? _statusMessage(AppText text) {
    if (widget.game.status == GameStatus.finished) {
      return text.gameOver;
    }
    if (widget.caller.voiceMissing.value) {
      return text.voiceMissing;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final Listenable listenable = Listenable.merge(<Listenable>[
      widget.game,
      widget.caller.voiceMissing,
    ]);

    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          Image.asset(
            'assets/images/white_wall.jpg',
            fit: BoxFit.cover,
          ),
          SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 600),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 6,
                  ),
                  child: ListenableBuilder(
                    listenable: listenable,
                    builder: (BuildContext context, Widget? _) {
                      return LayoutBuilder(
                        builder: (
                          BuildContext context,
                          BoxConstraints constraints,
                        ) {
                          final double height = constraints.maxHeight;
                          final double width = constraints.maxWidth;
                          const double gap = 6;
                          final double buttonsHeight =
                              math.max(48.0, height * 0.07);
                          final double statusFontSize =
                              math.max(44.0, height * 0.05) * 0.42;
                          final double minBoardHeight = height * 0.50;
                          final double maxBallsHeight = math.max(
                            60.0,
                            height -
                                buttonsHeight * 2 -
                                minBoardHeight -
                                gap * 3,
                          );
                          final double ballsHeight = math.min(
                            width * 0.42,
                            maxBallsHeight,
                          );

                          final AppText text = _language.text;
                          final GameStatus status = widget.game.status;
                          final bool canStart = status != GameStatus.running &&
                              status != GameStatus.finished;
                          final bool canStop = status == GameStatus.running;

                          return Column(
                            children: <Widget>[
                              SizedBox(
                                height: buttonsHeight,
                                child: Row(
                                  children: <Widget>[
                                    Expanded(
                                      child: BoxButton(
                                        key: const ValueKey<String>(
                                            'btn-start'),
                                        label: text.start,
                                        height: buttonsHeight,
                                        onPressed:
                                            canStart ? _onStartPressed : null,
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Expanded(
                                      child: BoxButton(
                                        key: const ValueKey<String>(
                                            'btn-timer'),
                                        label: text.timer,
                                        height: buttonsHeight,
                                        onPressed: _onTimerPressed,
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Expanded(
                                      child: BoxButton(
                                        key:
                                            const ValueKey<String>('btn-stop'),
                                        label: text.stop,
                                        height: buttonsHeight,
                                        onPressed:
                                            canStop ? widget.game.stop : null,
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Expanded(
                                      child: BoxButton(
                                        key: const ValueKey<String>(
                                            'btn-reset'),
                                        label: text.reset,
                                        height: buttonsHeight,
                                        onPressed: widget.game.reset,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: gap),
                              SizedBox(
                                height: ballsHeight,
                                child: BallsArea(
                                  current: widget.game.current,
                                  previous: widget.game.previous,
                                  statusMessage: _statusMessage(text),
                                  statusFontSize: statusFontSize,
                                ),
                              ),
                              const SizedBox(height: gap),
                              Expanded(
                                child: BingoBoard(
                                  calledNumbers: widget.game.called,
                                ),
                              ),
                              const SizedBox(height: gap),
                              SizedBox(
                                height: buttonsHeight,
                                child: Row(
                                  children: <Widget>[
                                    Expanded(
                                      child: BoxButton(
                                        key: const ValueKey<String>(
                                            'btn-history'),
                                        label: text.history,
                                        height: buttonsHeight,
                                        onPressed: _onHistoryPressed,
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Expanded(
                                      child: _LanguageSwitch(
                                        current: _language,
                                        height: buttonsHeight,
                                        onSelected: _onLanguageSelected,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          );
                        },
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LanguageSwitch extends StatelessWidget {
  const _LanguageSwitch({
    required this.current,
    required this.height,
    required this.onSelected,
  });

  final AppLanguage current;
  final double height;
  final ValueChanged<AppLanguage> onSelected;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<AppLanguage>(
      key: const ValueKey<String>('btn-language'),
      tooltip: current.text.language,
      onSelected: onSelected,
      itemBuilder: (BuildContext context) {
        return appLanguages
            .map(
              (AppLanguage lang) => PopupMenuItem<AppLanguage>(
                value: lang,
                child: Text(
                  lang.name,
                  style: const TextStyle(
                    fontFamily: kBodyFont,
                    color: kInkColor,
                  ),
                ),
              ),
            )
            .toList();
      },
      child: Semantics(
        button: true,
        label: current.text.language,
        excludeSemantics: true,
        // Looks like a BoxButton; the menu handles the tap.
        child: Container(
          height: height,
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border.all(color: Colors.black, width: 3),
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              current.name,
              style: TextStyle(
                fontFamily: kBodyFont,
                fontSize: height * kButtonTextScale,
                height: 1.0,
                color: kInkColor,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
