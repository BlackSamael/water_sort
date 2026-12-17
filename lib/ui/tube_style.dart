import 'package:material_ui/material_ui.dart';

/// A cool grey-blue, so the glass reads as glass rather than as a grey panel.
const Color _glassEdge = Color(0xFF23414D);
const Color _glassTint = Color(0xFF46697A);

/// Colours and proportions for one tube.
///
/// The defaults give a tube a glass body on either theme: an outline, a faint
/// inner tint, a specular stripe, a mouth ellipse and a soft shadow. Nothing
/// here touches the game rules, so any value can change without affecting state.

@immutable
class TubeStyle {
  const TubeStyle({
    required this.edge,
    required this.tintTop,
    required this.tintBottom,
    required this.specular,
    required this.specularSoft,
    required this.shadow,
    required this.shadowContact,
    required this.rim,
    required this.meniscus,
    required this.selectedRing,
    this.aspect = 2.85,
    this.maxWidth = 64,
    this.gapFactor = 0.40,
    this.rowGapFactor = 0.26,
    this.showSelection = true,
  });

  /// Defaults for the theme the app is running in.
  factory TubeStyle.fromTheme(ThemeData theme) {
    if (theme.brightness == Brightness.dark) {
      return TubeStyle(
        edge: Colors.white.withValues(alpha: 0.34),
        tintTop: Colors.white.withValues(alpha: 0.03),
        tintBottom: Colors.white.withValues(alpha: 0.09),
        specular: Colors.white.withValues(alpha: 0.20),
        specularSoft: Colors.white.withValues(alpha: 0.07),
        shadow: Colors.black.withValues(alpha: 0.45),
        shadowContact: Colors.black.withValues(alpha: 0.30),
        rim: Colors.white.withValues(alpha: 0.40),
        meniscus: Colors.white.withValues(alpha: 0.34),
        selectedRing: theme.colorScheme.primary,
      );
    }
    return TubeStyle(
      edge: _glassEdge.withValues(alpha: 0.31),
      tintTop: _glassTint.withValues(alpha: 0.05),
      tintBottom: _glassTint.withValues(alpha: 0.13),
      specular: Colors.white.withValues(alpha: 0.65),
      specularSoft: Colors.white.withValues(alpha: 0.25),
      shadow: Colors.black.withValues(alpha: 0.10),
      shadowContact: Colors.black.withValues(alpha: 0.12),
      rim: _glassEdge.withValues(alpha: 0.27),
      meniscus: Colors.white.withValues(alpha: 0.45),
      selectedRing: theme.colorScheme.primary,
    );
  }

  /// Outline of the glass.
  final Color edge;

  /// Inner tint at the mouth and at the base. The pair is what makes an empty
  /// tube read as a volume instead of a gap.
  final Color tintTop;
  final Color tintBottom;

  /// The bright stripe down the left of the glass, and the softer one on the
  /// right. Both are drawn over the liquid as well as over an empty tube.
  final Color specular;
  final Color specularSoft;

  /// Blurred drop shadow behind the tube, and the tighter contact shadow under
  /// it.
  final Color shadow;
  final Color shadowContact;

  /// The ellipse at the mouth that reads as the opening.
  final Color rim;

  /// The line across the top of the liquid.
  final Color meniscus;

  /// Ring drawn around the selected tube.
  final Color selectedRing;

  /// Height as a multiple of width. A water-sort tube is tall and narrow.
  final double aspect;

  /// Widest a tube is allowed to get on a large screen.
  final double maxWidth;

  /// Horizontal gap and row gap, both as a fraction of tube width.
  final double gapFactor;
  final double rowGapFactor;

  /// Set false if your own board already marks the selected tube.
  final bool showSelection;
}

/// Pixel geometry for one tube box.
///
/// The board and the painter both ask this object, so the stream and the tubes
/// cannot drift apart.
class TubeGeometry {
  TubeGeometry({
    required this.size,
    required this.capacity,
    required this.style,
  });

  final Size size;
  final int capacity;
  final TubeStyle style;

  double get width => size.width;
  double get height => size.height;

  /// Glass thickness: the gap between the outer outline and the liquid area.
  double get wall => (width * 0.075).clamp(2.0, 4.5).toDouble();

  double get topRadius => width * 0.17;
  double get bottomRadius => width * 0.46;

  Rect get outerRect => Rect.fromLTWH(0, 0, width, height);

  RRect get outer => RRect.fromRectAndCorners(
        outerRect,
        topLeft: Radius.circular(topRadius),
        topRight: Radius.circular(topRadius),
        bottomLeft: Radius.circular(bottomRadius),
        bottomRight: Radius.circular(bottomRadius),
      );

  RRect get inner => RRect.fromRectAndCorners(
        outerRect.deflate(wall),
        topLeft: Radius.circular(topRadius * 0.6),
        topRight: Radius.circular(topRadius * 0.6),
        bottomLeft: Radius.circular(bottomRadius * 0.85),
        bottomRight: Radius.circular(bottomRadius * 0.85),
      );

  /// Height of one colour unit.
  double get unitHeight => inner.height / (capacity < 1 ? 1 : capacity);

  double get innerBottom => inner.bottom;

  /// Where the top of the liquid sits for a level in units. Fractional levels
  /// are what the pour animation feeds it.
  double levelToY(double level) {
    final maxLevel = capacity < 1 ? 1.0 : capacity.toDouble();
    final capped = level.clamp(0.0, maxLevel).toDouble();
    return innerBottom - unitHeight * capped;
  }

  /// Centre of the tube mouth, where a stream starts and ends.
  Offset get mouth => Offset(width / 2, wall + topRadius * 0.35);
}
