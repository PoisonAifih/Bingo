import 'dart:math' as math;

import 'package:bingo_caller/game/bingo_game.dart';
import 'package:material_ui/material_ui.dart';

const Color kInkColor = Color(0xFF323232);
const String kBodyFont = 'ExcelsiorComics';
const String kBigBallLetterFont = 'BaksoSapi';

class BingoBall extends StatelessWidget {
  const BingoBall({
    super.key,
    required this.number,
    required this.diameter,
    required this.isBig,
  });

  final int number;
  final double diameter;
  final bool isBig;

  @override
  Widget build(BuildContext context) {
    final String letter = letterFor(number);
    final String asset = isBig
        ? 'assets/images/$letter.png'
        : 'assets/images/past.png';
    final double imageWidth = diameter * (900 / 700);
    final double imageHeight = diameter * (779 / 700);
    final double discSize = diameter * (360 / 700);
    final double letterSize = diameter * (isBig ? 0.24 : 0.34);
    final double numberSize = diameter * 0.62;

    final Widget ball = SizedBox(
      width: imageWidth,
      height: imageHeight,
      child: Stack(
        alignment: Alignment.center,
        children: <Widget>[
          Image.asset(
            asset,
            width: imageWidth,
            height: imageHeight,
            fit: BoxFit.fill,
          ),
          SizedBox(
            width: discSize,
            height: discSize,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text(
                    letter,
                    textScaler: TextScaler.noScaling,
                    style: TextStyle(
                      fontFamily: isBig ? kBigBallLetterFont : kBodyFont,
                      fontSize: letterSize,
                      height: 0.6,
                      color: kInkColor,
                    ),
                  ),
                  Text(
                    '$number',
                    textScaler: TextScaler.noScaling,
                    style: TextStyle(
                      fontFamily: kBodyFont,
                      fontSize: numberSize,
                      height: 0.6,
                      color: kInkColor,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );

    if (!isBig) {
      return ExcludeSemantics(child: ball);
    }

    return Semantics(
      label: '$letter $number',
      liveRegion: true,
      excludeSemantics: true,
      child: ball,
    );
  }
}

class BallsArea extends StatelessWidget {
  const BallsArea({
    super.key,
    required this.current,
    required this.previous,
    this.statusMessage,
    this.statusFontSize = 18,
  });

  final int? current;
  final List<int> previous;
  final String? statusMessage;
  final double statusFontSize;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double width = constraints.maxWidth;
        final double height = constraints.maxHeight;
        final double bigDiameter = math.min(width * 0.39, height * 0.92);
        final double smallDiameter = math.min(width * 0.19, height * 0.44);

        final List<Offset> smallCenters = <Offset>[
          Offset(width * 0.59, height * 0.25),
          Offset(width * 0.86, height * 0.25),
          Offset(width * 0.59, height * 0.75),
          Offset(width * 0.86, height * 0.75),
        ];

        Widget placeBall({
          required Offset center,
          required double diameter,
          required Widget child,
        }) {
          final double imgW = diameter * (900 / 700);
          final double imgH = diameter * (779 / 700);
          return Positioned(
            left: center.dx - imgW / 2,
            top: center.dy - imgH / 2,
            width: imgW,
            height: imgH,
            child: child,
          );
        }

        return Stack(
          clipBehavior: Clip.none,
          children: <Widget>[
            if (current != null)
              placeBall(
                center: Offset(width * 0.22, height * 0.5),
                diameter: bigDiameter,
                child: BingoBall(
                  key: const ValueKey<String>('big-ball'),
                  number: current!,
                  diameter: bigDiameter,
                  isBig: true,
                ),
              ),
            for (int i = 0; i < math.min(previous.length, 4); i++)
              placeBall(
                center: smallCenters[i],
                diameter: smallDiameter,
                child: BingoBall(
                  key: ValueKey<String>('small-ball-$i'),
                  number: previous[i],
                  diameter: smallDiameter,
                  isBig: false,
                ),
              ),
            if (statusMessage != null)
              Positioned(
                left: 8,
                right: 8,
                bottom: 0,
                child: Center(
                  child: Container(
                    key: const ValueKey<String>('status-banner'),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xF0FFF8E7),
                      border: Border.all(color: kInkColor, width: 2),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        statusMessage!,
                        maxLines: 1,
                        style: TextStyle(
                          fontFamily: kBodyFont,
                          fontSize: statusFontSize,
                          height: 1.1,
                          color: kInkColor,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
