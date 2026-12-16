import 'package:material_ui/material_ui.dart';

import '../game/game_state.dart';
import 'palette.dart';

class TubeWidget extends StatelessWidget {
  const TubeWidget({super.key, required this.tube, this.width = 56, this.height = 170,
    this.drainUnits = 0, this.fillUnits = 0, this.fillColour});

  final Tube tube;
  final double width;
  final double height;
  final double drainUnits;
  final double fillUnits;
  final Liquid? fillColour;

  @override
  Widget build(BuildContext context) => CustomPaint(
        size: Size(width, height),
        painter: _TubePainter(tube, drainUnits: drainUnits, fillUnits: fillUnits, fillColour: fillColour),
      );
}

class _TubePainter extends CustomPainter {
  _TubePainter(Tube tube, {required this.drainUnits, required this.fillUnits, required this.fillColour})
      : liquids = tube.liquids;
  final List<Liquid> liquids;
  final double drainUnits;
  final double fillUnits;
  final Liquid? fillColour;

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = Offset.zero & size;
    final glass = RRect.fromRectAndRadius(bounds.deflate(.5), const Radius.circular(24));
    canvas.save();
    canvas.clipRRect(glass);
    final contents = liquids;
    final innerLeft = 2.0;
    final innerWidth = size.width - 4;
    final slotHeight = (size.height - 4) / Tube.capacity;
    for (var slot = 0; slot < Tube.capacity; slot++) {
      final index = slot;
      final sourceSlot = index < contents.length ? index : -1;
      final isAdded = sourceSlot < 0 && index < contents.length + fillUnits.ceil() && fillColour != null;
      if (sourceSlot < 0 && !isAdded) continue;
      final unitProgress = sourceSlot >= 0
          ? (contents.length - drainUnits - index).clamp(0.0, 1.0)
          : (fillUnits - (index - contents.length)).clamp(0.0, 1.0);
      if (unitProgress <= 0) continue;
      final top = size.height - 2 - (slot + 1) * slotHeight;
      final color = sourceSlot >= 0 ? contents[index] : fillColour!;
      final fillTopDown = sourceSlot < 0;
      canvas.drawRect(
        Rect.fromLTWH(
          innerLeft,
          top + (fillTopDown ? 0 : slotHeight * (1 - unitProgress)),
          innerWidth,
          slotHeight * unitProgress,
        ),
        Paint()..color = liquidPalette[color]!,
      );
      if (slot > 0 && sourceSlot > 0 && contents[index] != contents[index - 1]) {
        canvas.drawRect(Rect.fromLTWH(innerLeft, top - 1.5, innerWidth, 3),
            Paint()..color = Colors.white.withValues(alpha: .92));
      }
    }
    canvas.drawRect(
      Rect.fromLTWH(size.width * .22, 0, size.width * .12, size.height),
      Paint()..color = Colors.white.withValues(alpha: .14),
    );
    canvas.restore();
    final complete = liquids.length == Tube.capacity && liquids.every((liquid) => liquid == liquids.first);
    canvas.drawRRect(glass, Paint()
      ..color = complete ? Colors.teal.withValues(alpha: .8) : Colors.white.withValues(alpha: .9)
      ..style = PaintingStyle.stroke
      ..strokeWidth = complete ? 1.5 : 1);
  }

  @override
  bool shouldRepaint(covariant _TubePainter oldDelegate) {
    if (oldDelegate.liquids.length != liquids.length) return true;
    for (var i = 0; i < liquids.length; i++) {
      if (oldDelegate.liquids[i] != liquids[i]) return true;
    }
    return oldDelegate.drainUnits != drainUnits || oldDelegate.fillUnits != fillUnits ||
        oldDelegate.fillColour != fillColour;
  }
}
