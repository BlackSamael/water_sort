import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'pour_move.dart';
import 'tube_painter.dart';
import 'tube_style.dart';

/// Starts pours on a [TubeBoard] and reports whether one is running.
///
/// Hold one of these next to your game state. Your tap handler asks
/// [isPouring] and returns early while it is true.
class TubeBoardController {
  TubeBoardState? _state;

  /// True from the moment [animatePour] is called until the move settles.
  bool get isPouring => _state?.isPouring ?? false;

  /// Plays a pour. Calling it while one is running does nothing, so two
  /// animations can never stack.
  void animatePour(PourMove move) => _state?.animatePour(move);
}

/// The row of tubes, with the pour animation.
///
/// Draws whatever is in [tubes]; it owns no game state. When [controller] is
/// given a [PourMove], it renders the two tubes involved at the levels in
/// between their old and new ones, and draws the stream between them.
class TubeBoard extends StatefulWidget {
  const TubeBoard({
    super.key,
    required this.tubes,
    required this.capacity,
    required this.controller,
    this.selectedIndex,
    this.onTubeTap,
    this.onSettled,
    this.style,
    this.tubesPerRow,
  });

  /// Every tube, each list bottom-first: index 0 is the unit at the base.
  /// If your model is top-first, reverse each list where you build this.
  final List<List<Color>> tubes;

  /// Units a full tube holds.
  final int capacity;

  final TubeBoardController controller;

  /// Highlighted tube, or null.
  final int? selectedIndex;

  final void Function(int index)? onTubeTap;

  /// Called once a pour has finished animating. Put your win check here if you
  /// want the dialog to wait for the liquid to land.
  final VoidCallback? onSettled;

  final TubeStyle? style;

  /// Tubes per row. Left null, the board uses one row up to five tubes and
  /// splits anything larger into two balanced rows.
  final int? tubesPerRow;

  @override
  State<TubeBoard> createState() => TubeBoardState();
}

class TubeBoardState extends State<TubeBoard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  PourMove? _move;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    widget.controller._state = this;
  }

  @override
  void didUpdateWidget(covariant TubeBoard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      if (oldWidget.controller._state == this) {
        oldWidget.controller._state = null;
      }
      widget.controller._state = this;
    }
  }

  @override
  void dispose() {
    if (widget.controller._state == this) widget.controller._state = null;
    _controller.dispose();
    super.dispose();
  }

  bool get isPouring => _controller.isAnimating;

  void animatePour(PourMove move) {
    if (_controller.isAnimating) return;
    _move = move;
    _controller.duration = move.duration;
    _controller.forward(from: 0).whenComplete(() {
      if (!mounted) return;
      setState(() => _move = null);
      widget.onSettled?.call();
    });
  }

  /// 0 to 1 across the window in which liquid moves.
  double _flow(double p) {
    final span = PourPhases.flowEnd - PourPhases.flowStart;
    final raw =
        ((p - PourPhases.flowStart) / span).clamp(0.0, 1.0).toDouble();
    return Curves.easeOutCubic.transform(raw);
  }

  /// The level to draw for tube [index]: the real one, or a point between the
  /// old and the new one while a pour is running.
  double _levelFor(int index, PourMove? move, double p) {
    final settled = widget.tubes[index].length.toDouble();
    if (move == null) return settled;
    if (index == move.from) {
      return settled + move.units - move.units * _flow(p);
    }
    if (index == move.to) {
      return settled - move.units + move.units * _flow(p);
    }
    return settled;
  }

  /// The colours to draw for tube [index]. The source keeps the colour that is
  /// leaving on top of it until the move ends.
  List<Color> _unitsFor(int index, PourMove? move) {
    final units = widget.tubes[index];
    if (move == null || index != move.from) return units;
    return <Color>[
      ...units,
      for (var i = 0; i < move.units; i++) move.color,
    ];
  }

  List<List<int>> _rows(int count) {
    final perRow = widget.tubesPerRow;
    if (perRow != null && perRow > 0 && perRow < count) {
      final rows = <List<int>>[];
      for (var start = 0; start < count; start += perRow) {
        final end = math.min(start + perRow, count);
        rows.add(List<int>.generate(end - start, (i) => start + i));
      }
      return rows;
    }
    if (count <= 5) return [List<int>.generate(count, (i) => i)];
    final first = (count + 1) ~/ 2;
    return [
      List<int>.generate(first, (i) => i),
      List<int>.generate(count - first, (i) => first + i),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final style = widget.style ?? TubeStyle.fromTheme(Theme.of(context));
    final rows = _rows(widget.tubes.length);
    final maxColumns = rows.fold<int>(1, (m, row) => math.max(m, row.length));

    return LayoutBuilder(
      builder: (context, constraints) {
        final byWidth = constraints.maxWidth.isFinite
            ? constraints.maxWidth /
                (maxColumns + style.gapFactor * (maxColumns - 1))
            : style.maxWidth;
        final byHeight = constraints.maxHeight.isFinite
            ? constraints.maxHeight /
                (rows.length * style.aspect +
                    style.rowGapFactor * (rows.length - 1))
            : style.maxWidth;
        final tubeWidth =
            math.min(style.maxWidth, math.min(byWidth, byHeight));
        final tubeHeight = tubeWidth * style.aspect;
        final gap = tubeWidth * style.gapFactor;
        final rowGap = tubeWidth * style.rowGapFactor;
        final boardWidth = maxColumns * tubeWidth + gap * (maxColumns - 1);
        final boardHeight =
            rows.length * tubeHeight + rowGap * (rows.length - 1);

        return Center(
          child: SizedBox(
            width: boardWidth,
            height: boardHeight,
            child: AnimatedBuilder(
              animation: _controller,
              builder: (context, _) {
                final p = _controller.value;
                final move = _move;
                final mouths = <int, Offset>{};
                final tubes = <Widget>[];

                var index = 0;
                for (var r = 0; r < rows.length; r++) {
                  final columns = rows[r].length;
                  final rowWidth =
                      columns * tubeWidth + gap * (columns - 1);
                  final startX = (boardWidth - rowWidth) / 2;
                  final top = r * (tubeHeight + rowGap);

                  for (var c = 0; c < columns; c++) {
                    final left = startX + c * (tubeWidth + gap);
                    final i = index++;
                    mouths[i] = Offset(
                      left + tubeWidth / 2,
                      top + tubeWidth * 0.08,
                    );
                    tubes.add(
                      Positioned(
                        left: left,
                        top: top,
                        width: tubeWidth,
                        height: tubeHeight,
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: widget.onTubeTap == null
                              ? null
                              : () => widget.onTubeTap!(i),
                          child: Transform.scale(
                            scale: widget.selectedIndex == i ? 1.05 : 1.0,
                            alignment: Alignment.bottomCenter,
                            child: CustomPaint(
                              size: Size(tubeWidth, tubeHeight),
                              painter: TubePainter(
                                units: _unitsFor(i, move),
                                level: _levelFor(i, move, p),
                                capacity: widget.capacity,
                                style: style,
                                selected: widget.selectedIndex == i,
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  }
                }

                return Stack(
                  clipBehavior: Clip.none,
                  children: [
                    if (move != null && mouths[move.from] != null &&
                        mouths[move.to] != null)
                      Positioned.fill(
                        child: CustomPaint(
                          painter: PourStreamPainter(
                            color: move.color,
                            progress: p,
                            from: mouths[move.from]!,
                            to: mouths[move.to]!,
                            thickness: tubeWidth *
                                0.11 *
                                (1 + 0.18 * (move.units - 1)),
                          ),
                        ),
                      ),
                    ...tubes,
                  ],
                );
              },
            ),
          ),
        );
      },
    );
  }
}

/// The arc of colour between two tubes.
///
/// It runs from the source mouth to the destination mouth over
/// [PourPhases.travelEnd], stays whole while the levels change, then retracts
/// from the source end. Drawn behind the tubes, so it disappears into the one
/// it is filling.
class PourStreamPainter extends CustomPainter {
  PourStreamPainter({
    required this.color,
    required this.progress,
    required this.from,
    required this.to,
    required this.thickness,
  });

  final Color color;
  final double progress;
  final Offset from;
  final Offset to;
  final double thickness;

  @override
  void paint(Canvas canvas, Size size) {
    final lift = 22 + (to.dx - from.dx).abs() * 0.26;
    final control = Offset(
      (from.dx + to.dx) / 2,
      math.min(from.dy, to.dy) - lift,
    );
    final path = Path()
      ..moveTo(from.dx, from.dy)
      ..quadraticBezierTo(control.dx, control.dy, to.dx, to.dy);

    final metric = path.computeMetrics().first;
    final length = metric.length;
    if (length <= 0) return;

    final head = Curves.easeOutCubic
        .transform((progress / PourPhases.travelEnd).clamp(0.0, 1.0).toDouble());
    final tail = ((progress - PourPhases.tailStart) /
            (1 - PourPhases.tailStart))
        .clamp(0.0, 1.0)
        .toDouble();

    final startDistance = length * tail;
    final endDistance = length * head;
    if (head <= 0 || endDistance <= startDistance) return;

    final segment = metric.extractPath(startDistance, endDistance);

    canvas.drawPath(
      segment,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = thickness
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.drawPath(
      segment,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.22)
        ..style = PaintingStyle.stroke
        ..strokeWidth = thickness * 0.34
        ..strokeCap = StrokeCap.round,
    );

    final tip = metric.getTangentForOffset(endDistance)?.position;
    if (tip != null && head < 1) {
      canvas.drawCircle(
        tip,
        thickness * 0.62,
        Paint()..color = color,
      );
      canvas.drawCircle(
        tip,
        thickness * 0.28,
        Paint()..color = Colors.white.withValues(alpha: 0.55),
      );
    }
  }

  @override
  bool shouldRepaint(covariant PourStreamPainter old) =>
      old.progress != progress ||
      old.color != color ||
      old.from != from ||
      old.to != to ||
      old.thickness != thickness;
}
