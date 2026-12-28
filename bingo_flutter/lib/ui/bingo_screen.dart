import 'dart:async';
import 'dart:math' as math;

import 'package:bingo_caller/caller/app_language.dart';
import 'package:bingo_caller/caller/language_caller.dart';
import 'package:bingo_caller/game/bingo_game.dart';
import 'package:bingo_caller/settings/settings.dart';
import 'package:bingo_caller/ui/bingo_ball.dart';
import 'package:bingo_caller/ui/bingo_board.dart';
import 'package:bingo_caller/ui/bingo_dialogs.dart';
import 'package:material_ui/material_ui.dart';

class BingoScreen extends StatefulWidget {
  const BingoScreen({
    super.key,
    required this.game,
    required this.caller,
    required this.settings,
  });

  final BingoGame game;
  final LanguageCaller caller;
  final Settings settings;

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
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      widget.game.stop();
    }
  }

  Future<void> _onStartPressed() async {
    if (widget.game.seconds == 0) {
      await showSetTimerDialog(context: context, text: _language.text);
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
    if (picked == null || !mounted) {
      return;
    }
    widget.game.setSeconds(picked);
    unawaited(widget.settings.setSeconds(picked));
  }

  void _onLanguageSelected(AppLanguage next) {
    if (next.code == _language.code) {
      return;
    }
    setState(() => _language = next);
    widget.caller.language = next;
    unawaited(widget.settings.setLanguageCode(next.code));
  }

  String _mostCalledLine(AppText text) {
    final List<({int number, int count})> top = widget.game.mostCalled();
    if (top.isEmpty) {
      return text.mostCalledEmpty;
    }
    final String items = top
        .map((({int number, int count}) e) =>
            '${letterFor(e.number)}${e.number} ×${e.count}')
        .join('  ');
    return '${text.mostCalled}: $items';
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
                          final double infoRowHeight =
                              math.max(44.0, height * 0.05);
                          final double infoFontSize = infoRowHeight * 0.42;
                          final double minBoardHeight = height * 0.50;
                          final double maxBallsHeight = math.max(
                            60.0,
                            height -
                                buttonsHeight -
                                infoRowHeight -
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
                                  statusFontSize: infoFontSize,
                                ),
                              ),
                              const SizedBox(height: gap),
                              SizedBox(
                                height: infoRowHeight,
                                child: Row(
                                  children: <Widget>[
                                    Expanded(
                                      child: Align(
                                        alignment: Alignment.centerLeft,
                                        child: FittedBox(
                                          fit: BoxFit.scaleDown,
                                          alignment: Alignment.centerLeft,
                                          child: Text(
                                            _mostCalledLine(text),
                                            key: const ValueKey<String>(
                                                'most-called-text'),
                                            maxLines: 1,
                                            style: TextStyle(
                                              fontFamily: kBodyFont,
                                              fontSize: infoFontSize,
                                              height: 1.1,
                                              color: kInkColor,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    _LanguageSwitch(
                                      current: _language,
                                      height: infoRowHeight,
                                      fontSize: infoFontSize,
                                      onSelected: _onLanguageSelected,
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: gap),
                              Expanded(
                                child: BingoBoard(
                                  calledNumbers: widget.game.called,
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
    required this.fontSize,
    required this.onSelected,
  });

  final AppLanguage current;
  final double height;
  final double fontSize;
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
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minWidth: 44,
            minHeight: math.max(44.0, height),
          ),
          child: Container(
            height: height,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border.all(color: Colors.black, width: 2),
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                current.code.toUpperCase(),
                style: TextStyle(
                  fontFamily: kBodyFont,
                  fontSize: fontSize,
                  color: kInkColor,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
