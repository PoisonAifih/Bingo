import 'dart:math' as math;

import 'package:bingo_caller/caller/app_language.dart';
import 'package:bingo_caller/ui/bingo_ball.dart';
import 'package:material_ui/material_ui.dart';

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
    final double fontSize = (height ?? 48) * 0.40;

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
                                      fontSize: 32,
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
    builder: (BuildContext context) {
      return Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        insetPadding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 340),
          child: SizedBox(
            width: double.infinity,
            child: Stack(
              key: const ValueKey<String>('set-timer-dialog'),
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
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: <Widget>[
                        Text(
                          text.setTimerFirst,
                          key: const ValueKey<String>('set-timer-message'),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontFamily: kBodyFont,
                            fontSize: 24,
                            color: kInkColor,
                          ),
                        ),
                        const SizedBox(height: 20),
                        SizedBox(
                          width: 120,
                          child: BoxButton(
                            key: const ValueKey<String>('set-timer-ok'),
                            label: text.ok,
                            height: 48,
                            onPressed: () => Navigator.of(context).pop(),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}
