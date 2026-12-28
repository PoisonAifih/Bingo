import 'package:material_ui/material_ui.dart';

class BingoBoard extends StatelessWidget {
  const BingoBoard({
    super.key,
    required this.calledNumbers,
  });

  static const double _aspectRatio = 706 / 961;
  static const double _gridLeft = 0.0071;
  static const double _gridRight = 0.9929;
  static const double _gridTop = 0.0687;
  static const double _gridBottom = 0.9937;

  final List<int> calledNumbers;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        double width = constraints.maxWidth;
        double height = width / _aspectRatio;
        if (height > constraints.maxHeight) {
          height = constraints.maxHeight;
          width = height * _aspectRatio;
        }

        final double colWidth = (_gridRight - _gridLeft) * width / 5;
        final double rowHeight = (_gridBottom - _gridTop) * height / 15;
        final double markDiameter = rowHeight * 0.88;

        return Center(
          child: SizedBox(
            width: width,
            height: height,
            child: Stack(
              children: <Widget>[
                Image.asset(
                  'assets/images/bingo.png',
                  key: const ValueKey<String>('bingo-board-image'),
                  width: width,
                  height: height,
                  fit: BoxFit.fill,
                ),
                for (final int number in calledNumbers)
                  _buildMark(
                    number: number,
                    boardWidth: width,
                    boardHeight: height,
                    colWidth: colWidth,
                    rowHeight: rowHeight,
                    diameter: markDiameter,
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildMark({
    required int number,
    required double boardWidth,
    required double boardHeight,
    required double colWidth,
    required double rowHeight,
    required double diameter,
  }) {
    final int col = (number - 1) ~/ 15;
    final int row = (number - 1) % 15;
    final double centerX = _gridLeft * boardWidth + (col + 0.5) * colWidth;
    final double centerY = _gridTop * boardHeight + (row + 0.5) * rowHeight;

    return Positioned(
      left: centerX - diameter / 2,
      top: centerY - diameter / 2,
      width: diameter,
      height: diameter,
      child: IgnorePointer(
        child: Opacity(
          opacity: 0.65,
          child: Image.asset(
            'assets/images/redbutton.png',
            key: ValueKey<String>('board-mark-$number'),
            width: diameter,
            height: diameter,
            cacheWidth: 128,
            fit: BoxFit.contain,
          ),
        ),
      ),
    );
  }
}
