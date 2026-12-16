import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'tube_style.dart';

/// Draws one tube, in this order: shadow, glass body, liquid, glass detail.
///
/// The order matters. The tint and the outline go down first so an empty tube
/// is a container; the liquid is clipped to the inside of the glass; the rim,
/// the specular stripes and the outline are painted again over the liquid, so a
/// full tube still looks like liquid inside glass.
class TubePainter extends CustomPainter {
  TubePainter({
    required this.units,
    required this.level,
    required this.capacity,
    required this.style,
    this.selected = false,
  });

  /// Colours bottom-first. During a pour the last entry is the colour still
  /// arriving, drawn only up to [level].
  final List<Color> units;

  /// Liquid height in units. Fractional while a pour is animating.
  final double level;

  final int capacity;
  final TubeStyle style;
  final bool selected;

  @override
  void paint(Canvas canvas, Size size) {
    final g = TubeGeometry(size: size, capacity: capacity, style: style);
    _paintShadow(canvas, g);
    _paintGlassBody(canvas, g);
    _paintLiquid(canvas, g);
    _paintGlassDetail(canvas, g);
    if (selected && style.showSelection) {
      _paintSelection(canvas, g);
    }
  }

  void _paintShadow(Canvas canvas, TubeGeometry g) {
    final contact = Rect.fromCenter(
      center: Offset(g.width / 2, g.height - g.width * 0.05),
      width: g.width * 0.88,
      height: g.width * 0.22,
    );
    canvas.drawOval(
      contact,
      Paint()
        ..color = style.shadowContact
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, g.width * 0.08),
    );
    // Faded towards the top so it reads as a shadow cast downward rather than
    // a panel behind the tube.
    canvas.drawRRect(
      g.outer.inflate(2).shift(Offset(0, g.height * 0.008)),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [style.shadow.withValues(alpha: 0.0), style.shadow],
        ).createShader(g.outerRect)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, g.width * 0.07),
    );
  }

  void _paintGlassBody(Canvas canvas, TubeGeometry g) {
    canvas.drawRRect(
      g.outer,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [style.tintTop, style.tintBottom],
        ).createShader(g.outerRect),
    );
  }

  void _paintLiquid(Canvas canvas, TubeGeometry g) {
    if (level <= 0.001 || units.isEmpty) return;

    final top = g.levelToY(level);
    final unit = g.unitHeight;
    final bottom = g.innerBottom;

    canvas.save();
    canvas.clipRRect(g.inner);

    for (var i = 0; i < units.length; i++) {
      final unitBottom = bottom - unit * i;
      final unitTop = unitBottom - unit;
      if (unitBottom <= top) continue;

      final visibleTop = math.max(unitTop, top);
      final rect = Rect.fromLTRB(
        g.inner.left,
        visibleTop,
        g.inner.right,
        unitBottom,
      );
      if (rect.height <= 0) continue;

      final color = units[i];
      canvas.drawRect(
        rect,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color.lerp(color, Colors.white, 0.16)!,
              color,
              Color.lerp(color, Colors.black, 0.12)!,
            ],
            stops: const [0.0, 0.42, 1.0],
          ).createShader(rect),
      );

      // A faint line where two settled colours meet, so a stack reads as units.
      if (unitTop > top + 0.5) {
        canvas.drawLine(
          Offset(g.inner.left, unitTop),
          Offset(g.inner.right, unitTop),
          Paint()
            ..color = Colors.white.withValues(alpha: 0.12)
            ..strokeWidth = 1,
        );
      }
    }

    canvas.restore();

    // The surface of the liquid, which is the line that moves during a pour.
    final surface = Rect.fromLTRB(
      g.inner.left + 0.5,
      top - 1,
      g.inner.right - 0.5,
      top + 1,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(surface, const Radius.circular(2)),
      Paint()..color = style.meniscus,
    );
  }

  void _paintGlassDetail(Canvas canvas, TubeGeometry g) {
    // Inner wall, so the liquid sits inside something.
    canvas.drawRRect(
      g.inner,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8
        ..color = style.edge,
    );

    // Outer outline.
    canvas.drawRRect(
      g.outer.deflate(0.8),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8
        ..color = style.edge,
    );

    // The mouth: an ellipse that reads as an opening from above.
    final mouth = Rect.fromCenter(
      center: Offset(g.width / 2, g.wall + g.topRadius * 0.30),
      width: g.inner.width,
      height: g.width * 0.13,
    );
    canvas.drawOval(mouth, Paint()..color = style.tintBottom);
    canvas.drawOval(
      mouth,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = style.rim,
    );

    // Specular stripe down the left of the glass.
    final stripe = Rect.fromLTWH(
      g.width * 0.15,
      g.height * 0.13,
      g.width * 0.07,
      g.height * 0.73,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(stripe, Radius.circular(stripe.width)),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            style.specular,
            style.specularSoft,
            style.specular.withValues(alpha: 0.0),
          ],
          stops: const [0.0, 0.55, 1.0],
        ).createShader(stripe),
    );

    // A softer second highlight on the right edge.
    final back = Rect.fromLTWH(
      g.width * 0.78,
      g.height * 0.18,
      g.width * 0.035,
      g.height * 0.60,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(back, Radius.circular(back.width)),
      Paint()..color = style.specularSoft,
    );

    // Glass thickness catching light along the base.
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(g.width / 2, g.height - g.wall * 1.6),
        width: g.inner.width * 0.62,
        height: g.width * 0.10,
      ),
      Paint()..color = style.specularSoft,
    );
  }

  void _paintSelection(Canvas canvas, TubeGeometry g) {
    canvas.drawRRect(
      g.outer.inflate(3),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = style.selectedRing.withValues(alpha: 0.8),
    );
  }

  @override
  bool shouldRepaint(covariant TubePainter old) =>
      old.level != level ||
      old.selected != selected ||
      old.capacity != capacity ||
      old.style != style ||
      old.units.length != units.length ||
      !identical(old.units, units);
}
