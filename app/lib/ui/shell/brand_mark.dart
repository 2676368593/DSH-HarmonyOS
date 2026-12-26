import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../../state/app_info.dart';
import '../theme/theme.dart';
/// The DSHOS mark: a glass tile with a white D and a spark of light.
///
/// Replaces the previous fish-tail lockup painting, while keeping the public
/// [BrandMark]/[BrandLockup] API. Drawn from DSHOS「晨雾流光」tokens: an aurora
/// blue → violet glass tile, one 1px rim, a white D and a light sparkle.
/// The launcher icon files are independent and keep their own artwork.
///
/// - By default the coloured tile. It reads on both light and dark pages.
/// - [color]: the flat D + sparkle only (for a quiet footer or a white mark).
/// - [tile]: the same glass tile (splash, about, update).
class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.size = 28, this.color, this.tile = false});

  /// Height of the glyph (its width is [aspect] × this), or the side of the tile when
  /// [tile] is true.
  final double size;

  /// A flat tint instead of the colour glyph. Ignored on a tile.
  final Color? color;

  /// Draw the launcher tile (splash, about, update).
  final bool tile;

  /// Width / height of the mark. DSHOS's mark is a square glass tile.
  static const aspect = 1.0;

  /// The glyph's visual centre, the area centroid of its ink, as fractions of its
  /// width and height from the top left. A little below the box's centre: the body
  /// carries the weight.
  static const visualCentre = Offset(0.5, 0.5);

  /// How far to move a glyph of height [size] so its visual centre, not its box,
  /// sits on the centre of the space it is centred in.
  static Offset opticalShift(double size) =>
      Offset((0.5 - visualCentre.dx) * size * aspect, (0.5 - visualCentre.dy) * size);

  @override
  Widget build(BuildContext context) {
    final style = tile
        ? _Style.tile
        : color != null
        ? _Style.mono
        : Theme.of(context).brightness == Brightness.dark
        ? _Style.dark
        : _Style.light;
    return Semantics(
      label: AppInfo.wordmark,
      image: true,
      child: CustomPaint(
        size: tile ? Size.square(size) : Size(size * aspect, size),
        painter: _BrandPainter(style, color),
      ),
    );
  }
}

enum _Style { light, dark, mono, tile }

class _BrandPainter extends CustomPainter {
  const _BrandPainter(this.style, this.color);

  final _Style style;
  final Color? color;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.shortestSide / 48.0;
    canvas.save();
    canvas.scale(scale);
    const tile = Rect.fromLTWH(0, 0, 48, 48);
    final rounded = Path()
      ..addRRect(RRect.fromRectAndRadius(
        const Rect.fromLTWH(1.2, 1.2, 45.6, 45.6),
        const Radius.circular(15),
      ));
    if (style == _Style.mono) {
      _paintD(canvas, color ?? const Color(0xFFFFFFFF), 1.0);
      _paintSpark(canvas, color ?? const Color(0xFFFFFFFF));
    } else {
      canvas.drawPath(
        rounded,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF7AD2FF), Color(0xFF4A80FF), Color(0xFF8067FF)],
            stops: [0.0, 0.42, 1.0],
          ).createShader(tile),
      );
      canvas.drawPath(
        rounded,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..shader = const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xCCFFFFFF), Color(0x33FFFFFF), Color(0x44FFFFFF)],
          ).createShader(tile),
      );
      _paintD(canvas, const Color(0xFFFFFFFF), 1.0);
      _paintSpark(canvas, const Color(0xFFFFFFFF));
    }
    canvas.restore();
  }

  static void _paintD(Canvas canvas, Color color, double opacity) {
    final stroke = Paint()
      ..color = color.withValues(alpha: opacity)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawLine(const Offset(13.6, 13.6), const Offset(13.6, 34.4), stroke);
    final bowl = Path()
      ..moveTo(13.6, 13.6)
      ..lineTo(20.8, 13.6)
      ..cubicTo(28.6, 13.6, 33.2, 17.9, 33.2, 24.0)
      ..cubicTo(33.2, 30.1, 28.6, 34.4, 20.8, 34.4)
      ..lineTo(13.6, 34.4);
    canvas.drawPath(bowl, stroke);
  }

  static void _paintSpark(Canvas canvas, Color color) {
    final star = Path()
      ..moveTo(38.5, 8.7)
      ..lineTo(39.75, 11.8)
      ..lineTo(42.85, 13.05)
      ..lineTo(39.75, 14.3)
      ..lineTo(38.5, 17.4)
      ..lineTo(37.25, 14.3)
      ..lineTo(34.15, 13.05)
      ..lineTo(37.25, 11.8)
      ..close();
    canvas.drawPath(star, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_BrandPainter old) => old.style != style || old.color != color;
}

/// The glyph and a wordmark on one line.
///
/// Everything follows the word's size (0.95 × [height] by default, times the app's
/// text scale):
/// - the glyph is [glyphScale] × the word's size tall;
/// - its visual centre ([BrandMark.visualCentre]) sits on the centre of the word's
///   main band: the x-height for a lowercase word (「dsh-go」), the cap height for
///   capitals (「DSH」);
/// - [gapScale] × the word's size separates the glyph's ink from the word.
class BrandLockup extends StatelessWidget {
  const BrandLockup({
    super.key,
    this.height = 20,
    this.fontSize,
    this.label = AppInfo.wordmark,
    this.color,
    this.glyphColor,
    this.word,
  });

  /// The lockup's size; the word is set at 0.95 × this unless [fontSize] is given.
  final double height;

  /// The word's size, overriding the one derived from [height].
  final double? fontSize;

  final String label;

  /// The word's colour (default: onSurface).
  final Color? color;

  /// A flat glyph tint instead of the colour glyph.
  final Color? glyphColor;

  /// Drawn in place of [label] at the word's size (the drawer's online count);
  /// the glyph still centres on [label]'s band.
  final Widget? word;

  /// Glyph height / word size.
  static const glyphScale = 1.25;

  /// Gap between the glyph and the word / word size.
  static const gapScale = 0.36;

  /// x-height and cap height of the system sans, in ems (Roboto: 1082 and 1456 of
  /// 2048 units).
  static const xHeight = 0.528;
  static const capHeight = 0.711;

  /// Height above the baseline of the line the glyph centres on, for [label] set at
  /// [size].
  static double centreRise(String label, double size) =>
      (label.contains(RegExp('[a-z]')) ? xHeight : capHeight) * size / 2;

  /// Where the word starts, from the lockup's left edge, for a word drawn at [size]
  /// (after text scaling): glyph width + gap.
  static double wordInset(double size) => size * glyphScale * BrandMark.aspect + size * gapScale;

  double get _size => fontSize ?? height * 0.95;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    // The word's drawn size: the glyph and the gap scale with the text.
    final drawn = MediaQuery.textScalerOf(context).scale(_size);
    final glyph = drawn * glyphScale;
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        _GlyphBaseline(
          // A baseline this far below the glyph's top puts its visual centre on the
          // word's x-height (or cap-height) centre when the row aligns baselines.
          baseline: glyph * BrandMark.visualCentre.dy + centreRise(label, drawn),
          child: BrandMark(size: glyph, color: glyphColor),
        ),
        SizedBox(width: drawn * gapScale),
        word ??
            Text(
              label,
              style: AppType.wordmark(size: _size, color: color ?? scheme.onSurface),
            ),
      ],
    );
  }
}

/// Reports [baseline] as its child's alphabetic baseline.
class _GlyphBaseline extends SingleChildRenderObjectWidget {
  const _GlyphBaseline({required this.baseline, required super.child});

  final double baseline;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderGlyphBaseline(baseline);

  @override
  void updateRenderObject(BuildContext context, _RenderGlyphBaseline renderObject) {
    renderObject.baseline = baseline;
  }
}

class _RenderGlyphBaseline extends RenderProxyBox {
  _RenderGlyphBaseline(this._baseline);

  double _baseline;

  set baseline(double value) {
    if (value == _baseline) return;
    _baseline = value;
    markNeedsLayout();
  }

  @override
  double? computeDistanceToActualBaseline(TextBaseline baseline) => _baseline;

  @override
  double? computeDryBaseline(BoxConstraints constraints, TextBaseline baseline) => _baseline;
}
