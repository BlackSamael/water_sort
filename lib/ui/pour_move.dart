import 'dart:ui' show Color;

/// One pour, described for the board's animation only.
///
/// Your rules have already run and the tubes already hold the new state when
/// this is handed to the board. The board needs the four facts below to draw
/// the move; it never changes a tube itself.
class PourMove {
  const PourMove({
    required this.from,
    required this.to,
    required this.units,
    required this.color,
  });

  /// Index of the tube the liquid leaves.
  final int from;

  /// Index of the tube the liquid arrives in.
  final int to;

  /// How many units move. Two or more is the multi-unit case.
  final int units;

  /// Colour on the move, which is the colour that sat on top of the source.
  final Color color;

  /// Short and snappy: 300 ms for one unit, 80 ms more for each extra unit,
  /// never longer than 560 ms.
  Duration get duration {
    final extra = (units - 1).clamp(0, 4).toInt();
    final ms = 300 + extra * 80;
    return Duration(milliseconds: ms > 560 ? 560 : ms);
  }
}

/// Where each part of the move happens, as fractions of [PourMove.duration].
///
/// The head of the stream reaches the destination at [travelEnd]. Liquid starts
/// leaving the source slightly before that so the two ends overlap, and the
/// levels settle at [flowEnd]. The tail of the stream retracts over the last
/// stretch, which reads as the pour ending rather than stopping.
class PourPhases {
  const PourPhases._();

  static const double travelEnd = 0.30;
  static const double flowStart = 0.18;
  static const double flowEnd = 0.92;
  static const double tailStart = 0.80;
}
