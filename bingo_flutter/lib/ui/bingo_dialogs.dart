import 'dart:math' as math;

import 'package:bingo_caller/caller/app_language.dart';
import 'package:bingo_caller/game/bingo_game.dart';
import 'package:bingo_caller/ui/bingo_ball.dart';
import 'package:bingo_caller/update/app_updater.dart';
import 'package:material_ui/material_ui.dart';

/// Button text size as a share of the button's height.
const double kButtonTextScale = 0.95;

class BoxButton extends StatelessWidget {
  const BoxButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.height,
  });

  final String label;
  final VoidCallback? onPressed;
  final double? height;

  @override
  Widget build(BuildContext context) {
    final bool enabled = onPressed != null;
    final Color borderColor = enabled ? Colors.black : const Color(0xFF9E9E9E);
    final Color bgColor = enabled ? Colors.white : const Color(0xFFE0E0E0);
    final Color textColor = enabled ? kInkColor : const Color(0xFF888888);
    final double fontSize = (height ?? 48) * kButtonTextScale;

    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      excludeSemantics: true,
      child: SizedBox(
        height: height,
        child: Material(
          color: bgColor,
          child: InkWell(
            onTap: onPressed,
            child: Container(
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
              decoration: BoxDecoration(
                border: Border.all(color: borderColor, width: 3),
              ),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  maxLines: 1,
                  style: TextStyle(
                    fontFamily: kBodyFont,
                    fontSize: fontSize,
                    height: 1.0,
                    color: textColor,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

Future<int?> showTimerDialog({
  required BuildContext context,
  required int initialSeconds,
  required AppText text,
}) {
  return showDialog<int>(
    context: context,
    barrierDismissible: true,
    builder: (BuildContext context) => _TimerDialog(
      initialSeconds: initialSeconds,
      text: text,
    ),
  );
}

class _TimerDialog extends StatefulWidget {
  const _TimerDialog({
    required this.initialSeconds,
    required this.text,
  });

  final int initialSeconds;
  final AppText text;

  @override
  State<_TimerDialog> createState() => _TimerDialogState();
}

class _TimerDialogState extends State<_TimerDialog> {
  late int _seconds;

  @override
  void initState() {
    super.initState();
    _seconds = widget.initialSeconds.clamp(0, 60);
  }

  @override
  Widget build(BuildContext context) {
    const double aspect = 747 / 739;

    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.all(20),
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          final double maxW = math.min(constraints.maxWidth, 340);
          final double maxH = math.min(constraints.maxHeight, 340);
          double width = maxW;
          double height = width / aspect;
          if (height > maxH) {
            height = maxH;
            width = height * aspect;
          }
          final double closeFontSize = math.max(28.0, height * 0.11);
          final double okHeight = math.max(48.0, height * 0.16);

          return Center(
            child: SizedBox(
              width: width,
              height: height,
              child: Stack(
                children: <Widget>[
                  Positioned.fill(
                    child: Image.asset(
                      'assets/images/timer.png',
                      fit: BoxFit.fill,
                    ),
                  ),
                  Column(
                    children: <Widget>[
                      SizedBox(
                        height: height * 0.24,
                        child: Align(
                          alignment: Alignment.centerRight,
                          child: Padding(
                            padding: const EdgeInsets.only(right: 12),
                            child: Semantics(
                              button: true,
                              label: 'Close',
                              excludeSemantics: true,
                              child: InkResponse(
                                key: const ValueKey<String>('timer-close'),
                                onTap: () => Navigator.of(context).pop(),
                                radius: 24,
                                child: Padding(
                                  padding: const EdgeInsets.all(6),
                                  child: Text(
                                    'X',
                                    textScaler: TextScaler.noScaling,
                                    style: TextStyle(
                                      fontFamily: kBodyFont,
                                      fontSize: closeFontSize,
                                      height: 1.0,
                                      color: kInkColor,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                            children: <Widget>[
                              Flexible(
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    '$_seconds ${widget.text.seconds}',
                                    key: const ValueKey<String>('timer-value'),
                                    style: const TextStyle(
                                      fontFamily: kBodyFont,
                                      fontSize: 40,
                                      color: kInkColor,
                                    ),
                                  ),
                                ),
                              ),
                              Slider(
                                key: const ValueKey<String>('timer-slider'),
                                value: _seconds.toDouble(),
                                min: 0,
                                max: 60,
                                divisions: 60,
                                activeColor: kInkColor,
                                inactiveColor: const Color(0xFFBDBDBD),
                                onChanged: (double value) {
                                  setState(() => _seconds = value.round());
                                },
                              ),
                              SizedBox(
                                width: width * 0.45,
                                child: BoxButton(
                                  key: const ValueKey<String>('timer-ok'),
                                  label: widget.text.ok,
                                  height: okHeight,
                                  onPressed: () =>
                                      Navigator.of(context).pop(_seconds),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

Future<void> showSetTimerDialog({
  required BuildContext context,
  required AppText text,
}) {
  return showDialog<void>(
    context: context,
    barrierDismissible: true,
    builder: (BuildContext context) => _PaperDialog(
      key: const ValueKey<String>('set-timer-dialog'),
      message: text.setTimerFirst,
      messageKey: const ValueKey<String>('set-timer-message'),
      buttons: <Widget>[
        BoxButton(
          key: const ValueKey<String>('set-timer-ok'),
          label: text.ok,
          height: 48,
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
    ),
  );
}

/// The numbers called most over the last five games.
Future<void> showHistoryDialog({
  required BuildContext context,
  required List<({int number, int count})> mostCalled,
  required AppText text,
}) {
  final String message = mostCalled.isEmpty
      ? text.mostCalledEmpty
      : <String>[
          '${text.mostCalled}:',
          for (final (:int number, :int count) in mostCalled)
            '${letterFor(number)}$number ×$count',
        ].join('\n');
  return showDialog<void>(
    context: context,
    barrierDismissible: true,
    builder: (BuildContext context) => _PaperDialog(
      key: const ValueKey<String>('history-dialog'),
      message: message,
      messageKey: const ValueKey<String>('most-called-text'),
      buttons: <Widget>[
        BoxButton(
          key: const ValueKey<String>('history-ok'),
          label: text.ok,
          height: 48,
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
    ),
  );
}

/// The language the user picked, or null when they closed it.
Future<AppLanguage?> showLanguageDialog({
  required BuildContext context,
  required AppLanguage current,
}) {
  return showDialog<AppLanguage>(
    context: context,
    barrierDismissible: true,
    builder: (BuildContext context) => _PaperDialog(
      key: const ValueKey<String>('language-dialog'),
      message: current.text.language,
      stacked: true,
      buttons: <Widget>[
        for (final AppLanguage lang in appLanguages)
          BoxButton(
            key: ValueKey<String>('language-${lang.code}'),
            label: lang.name,
            height: 64,
            onPressed: () => Navigator.of(context).pop(lang),
          ),
      ],
    ),
  );
}

/// True when the user wants to go on with the update.
Future<bool> showUpdateDialog({
  required BuildContext context,
  required UpdateOffer offer,
  required AppText text,
}) async {
  final (String title, String action) = switch (offer.stage) {
    UpdateStage.askDownload => (text.updateAvailable, text.download),
    UpdateStage.failed => (text.updateFailed, text.retry),
    UpdateStage.ready => (text.updateReady, text.install),
  };
  final String details = offer.stage == UpdateStage.askDownload
      ? '${offer.version} (${offer.megabytes} MB)'
      : offer.version;

  final bool? accepted = await showDialog<bool>(
    context: context,
    barrierDismissible: true,
    builder: (BuildContext context) => _PaperDialog(
      key: const ValueKey<String>('update-dialog'),
      message: '$title\n$details',
      buttons: <Widget>[
        BoxButton(
          key: const ValueKey<String>('update-later'),
          label: text.later,
          height: 48,
          onPressed: () => Navigator.of(context).pop(false),
        ),
        BoxButton(
          key: const ValueKey<String>('update-accept'),
          label: action,
          height: 48,
          onPressed: () => Navigator.of(context).pop(true),
        ),
      ],
    ),
  );
  return accepted ?? false;
}

class _PaperDialog extends StatelessWidget {
  const _PaperDialog({
    super.key,
    required this.message,
    this.messageKey,
    this.stacked = false,
    required this.buttons,
  });

  final String message;
  final Key? messageKey;

  /// One full-width button per line instead of side by side.
  final bool stacked;
  final List<Widget> buttons;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.all(24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 340),
        child: Stack(
          children: <Widget>[
            Positioned.fill(
              child: Image.asset(
                'assets/images/titlepaper.png',
                fit: BoxFit.fill,
              ),
            ),
            SizedBox(
              width: double.infinity,
              child: Padding(
                // The paper's torn edge and shadow need more room below.
                padding: const EdgeInsets.fromLTRB(24, 32, 24, 56),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Flexible(
                      child: SingleChildScrollView(
                        child: Text(
                          message,
                          key: messageKey,
                          textAlign: TextAlign.center,
                          // Already large; keep the list on small screens.
                          textScaler: MediaQuery.textScalerOf(context)
                              .clamp(maxScaleFactor: 1.05),
                          style: const TextStyle(
                            fontFamily: kBodyFont,
                            fontSize: 50,
                            height: 1.0,
                            color: kInkColor,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    if (stacked)
                      Column(spacing: 10, children: buttons)
                    else
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        spacing: 12,
                        children: <Widget>[
                          for (final Widget button in buttons)
                            Flexible(child: SizedBox(width: 120, child: button)),
                        ],
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
