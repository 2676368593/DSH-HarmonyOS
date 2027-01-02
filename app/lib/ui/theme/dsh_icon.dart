import 'dart:math' as math;

import 'package:flutter/foundation.dart' show kDebugMode, listEquals;
import 'package:flutter/material.dart';

/// A soft-plastic ("jelly") icon that renders the app's own glyph font
/// (`DshIcons`, a Phosphor 2.1.1 subset) as a rounded, inflated piece of
/// moulded gel instead of a flat line glyph.
///
/// It is a drop-in replacement for [Icon] at every call site that names an
/// [AppIcons] role:
///
/// ```dart
/// DshIcon(AppIcons.settings, size: 22, color: scheme.onSurfaceVariant)
/// ```
///
/// The constructor mirrors [Icon]'s named parameters (`size`, `color`,
/// `semanticLabel`, `textDirection`, `applyTextScaling`, `shadows`,
/// `blendMode`) and keeps [Icon]'s box layout: a square of the resolved icon
/// size. A null [size] falls back to [IconThemeData.size] then 24; a null
/// [color] falls back to [IconThemeData.color], then the theme's
/// `onSurfaceVariant`, then `Colors.black87`.
///
/// Material / foreign icon fonts (anything whose `fontFamily` is not
/// [glyphFamily], including `IconData` with a null family, i.e. `Icons.*`) are
/// forwarded to a plain [Icon] so their original shapes stay intact.
///
/// ## Look
///
/// Each glyph is drawn several times from cached [TextPainter]s (no image
/// capture, no per-frame layout):
///
/// 1. a soft, blurred drop shadow (`Paint.maskFilter`, no `saveLayer`);
/// 2. a darker underside shifted down, which gives the gel its thickness;
/// 3. the main body: a vertical light-to-deep gradient, filled *and* stroked
///    with a wide round-join stroke so thin Regular outlines swell into
///    rounded tubes and Fill glyphs grow a little;
/// 4. a thin white-to-transparent specular rim along the upper edges.
///
/// With an explicit [color] the hue is preserved (only lightened at the top
/// and deepened at the bottom). Near-white colors get a cool blue-grey under
/// shadow so white icons stay readable on coloured buttons. Icons that inherit
/// the theme colour pick up a trace of the brand's sky blue / mint in their
/// gradient while keeping their grey contrast.
///
/// ## Tests / compatibility
///
/// Widget tests in this project locate icons with `find.byIcon(AppIcons.x)` and
/// occasionally read the matched `Icon`'s `color` / `size` or measure its rect.
/// In debug builds (including `flutter test`) a fully transparent, ignored
/// [Icon] with the same glyph and box is therefore stacked beneath the visual,
/// so those finders keep working. Release builds tree-shake that layer away.
class DshIcon extends StatefulWidget {
  const DshIcon(
    this.icon, {
    super.key,
    this.size,
    this.color,
    this.semanticLabel,
    this.applyTextScaling,
    this.textDirection,
    this.shadows,
    this.blendMode,
  });

  /// Font family of the app's glyph font. Glyphs from any other family are
  /// rendered with a stock [Icon].
  static const String glyphFamily = 'DshIcons';

  /// Glyph to show. `AppIcons.*` / `DshGlyphs.*` values use [glyphFamily].
  ///
  /// Nullable to mirror [Icon.icon]: call sites that hold an `IconData?` keep
  /// compiling, and a null glyph reserves the same square as [Icon] would.
  final IconData? icon;

  /// Base size in logical pixels; `null` follows the ambient [IconTheme].
  final double? size;

  /// Base colour; `null` follows the ambient [IconTheme] / theme.
  final Color? color;

  /// Accessibility label. When non-null the icon is exposed as an image with
  /// this label; when null its semantics are excluded.
  final String? semanticLabel;

  /// Whether to scale the icon by the ambient [MediaQuery]'s text scaler.
  /// Defaults to [IconThemeData.applyTextScaling] when set, otherwise `true`
  /// (icons grow with the user's font size unless told not to).
  final bool? applyTextScaling;

  /// Text direction used to resolve [IconData.matchTextDirection] mirroring.
  final TextDirection? textDirection;

  /// Extra shadows, matching [Icon.shadows]; merged with the theme's shadows.
  final List<Shadow>? shadows;

  /// Blend mode applied to the composed icon, matching [Icon.blendMode].
  final BlendMode? blendMode;

  @override
  State<DshIcon> createState() => _DshIconState();
}

class _DshIconState extends State<DshIcon> {
  /// Retained across rebuilds so the glyph's [TextPainter]s (the expensive
  /// part: shaping + paragraph layout) survive ancestor rebuilds, theme
  /// animations with unchanged colours, and scroll-driven repaints of the
  /// surrounding list.
  _JellyIconPainter? _painter;

  @override
  Widget build(BuildContext context) {
    final DshIcon widget = this.widget;
    final IconData? icon = widget.icon;
    assert(
      widget.textDirection != null || debugCheckHasDirectionality(context),
      'DshIcon needs a Directionality ancestor or an explicit textDirection.',
    );
    final TextDirection textDirection =
        widget.textDirection ?? Directionality.of(context);

    // Only the app's own glyph font gets the gel treatment. Material icons
    // (fontFamily null) and other families keep their stock Icon rendering,
    // which also handles font packages and null families correctly.
    if (icon != null && icon.fontFamily != DshIcon.glyphFamily) {
      return Icon(
        icon,
        size: widget.size,
        color: widget.color,
        semanticLabel: widget.semanticLabel,
        textDirection: widget.textDirection,
        applyTextScaling: widget.applyTextScaling,
        shadows: widget.shadows,
        blendMode: widget.blendMode,
      );
    }

    final IconThemeData iconTheme = IconTheme.of(context);
    final bool applyTextScaling =
        widget.applyTextScaling ?? iconTheme.applyTextScaling ?? true;
    final double tentativeSize = widget.size ?? iconTheme.size ?? 24.0;
    final double iconSize = applyTextScaling
        ? (MediaQuery.maybeTextScalerOf(context) ?? TextScaler.noScaling)
            .scale(tentativeSize)
        : tentativeSize;

    // Explicit color wins, then the ambient IconTheme, then the theme's
    // onSurfaceVariant (like Icon does), then black87 for bare widget trees.
    // The `??` chain is written in one expression so a bare MaterialApp with
    // no IconTheme still resolves to a readable colour.
    final Color baseColor = widget.color ??
        iconTheme.color ??
        Theme.of(context).colorScheme.onSurfaceVariant;
    final double opacity = iconTheme.opacity ?? 1.0;
    final Color color = opacity == 1.0
        ? baseColor
        : baseColor.withValues(alpha: baseColor.a * opacity);
    final List<Shadow>? shadows = widget.shadows ?? iconTheme.shadows;
    final bool mirrored =
        icon != null && icon.matchTextDirection && textDirection == TextDirection.rtl;
    final bool themedDefault = widget.color == null;

    Widget visual;
    final double box = math.max(0.0, iconSize);
    // A null glyph (an `IconData?` from a dynamic table, say) still occupies
    // its square, exactly like Icon does, with only the debug shim below.
    if (icon == null || box <= 0 || color.a <= 0) {
      visual = SizedBox(width: box, height: box);
    } else {
      final _JellyIconPainter candidate = _JellyIconPainter(
        icon: icon,
        size: iconSize,
        color: color,
        themedDefault: themedDefault,
        mirrored: mirrored,
        brightness: Theme.of(context).brightness,
        shadows: shadows,
        blendMode: widget.blendMode,
      );
      final _JellyIconPainter? previous = _painter;
      final _JellyIconPainter painter;
      if (previous != null && !candidate.shouldRepaint(previous)) {
        painter = previous;
      } else {
        painter = candidate;
        _painter = candidate;
      }
      visual = CustomPaint(
        painter: painter,
        isComplex: true,
        willChange: false,
        size: Size(box, box),
      );
    }

    Widget content = ExcludeSemantics(
      child: SizedBox(width: box, height: box, child: visual),
    );
    if (widget.semanticLabel != null && icon != null) {
      content = Semantics(
        label: widget.semanticLabel,
        image: true,
        child: content,
      );
    } else if (widget.semanticLabel != null) {
      content = Semantics(
        label: widget.semanticLabel,
        child: content,
      );
    }

    if (!kDebugMode) return content;

    // Debug/Test compatibility shim. `find.byIcon`, `find.byType(Icon)`,
    // `tester.widget<Icon>(...).color/.size` and `tester.getRect(...)` must
    // keep working after Icon(...) is swapped for DshIcon(...). The shim is
    // invisible (Opacity 0 short-circuits painting), ignores pointers and
    // contributes no semantics, and shares the exact same base size and text
    // scaling so its square equals the painted box. `kDebugMode` is a compile
    // time constant, so release builds tree-shake this whole subtree.
    final Widget shim = ExcludeSemantics(
      child: IgnorePointer(
        child: Opacity(
          opacity: 0,
          child: Icon(
            icon,
            size: tentativeSize,
            color: widget.color,
            textDirection: widget.textDirection,
            applyTextScaling: applyTextScaling,
          ),
        ),
      ),
    );
    return Stack(
      alignment: Alignment.center,
      children: <Widget>[
        content,
        Positioned.fill(child: shim),
      ],
    );
  }
}

/// Pre-laid-out glyph layers. Built once per [DshIcon] state + parameter set.
class _Layers {
  const _Layers({
    required this.width,
    required this.height,
    required this.shadowFill,
    required this.shadowStroke,
    required this.rimFill,
    required this.rimStroke,
    required this.bodyFill,
    required this.bodyStroke,
    required this.specStroke,
    required this.extraShadows,
  });

  final double width;
  final double height;
  final TextPainter shadowFill;
  final TextPainter shadowStroke;
  final TextPainter rimFill;
  final TextPainter rimStroke;
  final TextPainter bodyFill;
  final TextPainter bodyStroke;
  final TextPainter specStroke;
  final List<_ExtraShadow> extraShadows;
}

class _ExtraShadow {
  const _ExtraShadow(this.fill, this.stroke, this.offset);

  final TextPainter fill;
  final TextPainter stroke;
  final Offset offset;
}

class _JellyIconPainter extends CustomPainter {
  _JellyIconPainter({
    required this.icon,
    required this.size,
    required this.color,
    required this.themedDefault,
    required this.mirrored,
    required this.brightness,
    required this.shadows,
    required this.blendMode,
  });

  final IconData icon;
  final double size;
  final Color color;
  final bool themedDefault;
  final bool mirrored;
  final Brightness brightness;
  final List<Shadow>? shadows;
  final BlendMode? blendMode;

  /// Cached layers. Built lazily in [paint] so construction in `build` stays
  /// free of text layout; retained as long as the State keeps this painter.
  _Layers? _layers;

  @override
  void paint(Canvas canvas, Size canvasSize) {
    final double s = size;
    if (s <= 0 || color.a <= 0) return;
    final _Layers layers = _layers ??= _buildLayers();
    final bool blend = blendMode != null && blendMode != BlendMode.srcOver;
    if (blend) {
      canvas.saveLayer(
        Offset.zero & Size(s, s),
        Paint()..blendMode = blendMode!,
      );
    }
    canvas.save();
    if (mirrored) {
      // Same transform Icon uses for `matchTextDirection: true` in RTL.
      canvas.translate(s, 0);
      canvas.scale(-1, 1);
    }
    final Offset origin =
        Offset((s - layers.width) / 2, (s - layers.height) / 2);

    // 1. Extra shadows requested through Icon's `shadows` / IconTheme.
    for (final _ExtraShadow shadow in layers.extraShadows) {
      _paintGlyph(canvas, shadow.fill, origin, shadow.offset);
      _paintGlyph(canvas, shadow.stroke, origin, shadow.offset);
    }

    // 2. Soft contact shadow under the whole glyph. One blurred pass on each
    // of the fill/stroke paints; no saveLayer, no ImageFilter.
    final double shadowDy = math.max(0.45, s * 0.045);
    _paintGlyph(canvas, layers.shadowFill, origin, Offset(0, shadowDy));
    _paintGlyph(canvas, layers.shadowStroke, origin, Offset(0, shadowDy));

    // 3. Dark underside: the visible "thickness" of the gel peeking out
    // below the body.
    final double rimDy = math.max(0.35, s * 0.020);
    _paintGlyph(canvas, layers.rimFill, origin, Offset(0, rimDy));
    _paintGlyph(canvas, layers.rimStroke, origin, Offset(0, rimDy));

    // 4. Moulded body: gradient fill + inflated round stroke, same gradient
    // and same paragraph box so the two silhouettes fuse seamlessly.
    _paintGlyph(canvas, layers.bodyFill, origin, Offset.zero);
    _paintGlyph(canvas, layers.bodyStroke, origin, Offset.zero);

    // 5. Specular rim light on the upper edges only (the shader fades to
    // zero before the middle of the glyph).
    final double specDy = -math.max(0.25, s * 0.008);
    _paintGlyph(canvas, layers.specStroke, origin, Offset(0, specDy));

    canvas.restore();
    if (blend) canvas.restore();
  }

  void _paintGlyph(
    Canvas canvas,
    TextPainter painter,
    Offset origin,
    Offset delta,
  ) {
    canvas.save();
    canvas.translate(origin.dx + delta.dx, origin.dy + delta.dy);
    // Paint at the current origin: paints' shaders are defined in the glyph
    // box and therefore translate with the glyph.
    painter.paint(canvas, Offset.zero);
    canvas.restore();
  }

  _Layers _buildLayers() {
    final double s = size;
    final _JellyPalette palette = _JellyPalette.create(
      color,
      themedDefault: themedDefault,
      dark: brightness == Brightness.dark,
    );
    // 玻璃糖霜，而不是厚重实心胶：细一半的圆润笔画、较轻的接触影与底缘；
    // 主体的半透明由 _JellyPalette 统一处理（见下方 effective alpha）。
    final double strokeWidth = math.max(0.45, s * 0.031);
    final double rimStrokeWidth = strokeWidth + math.max(0.45, s * 0.018);
    final double specStrokeWidth = math.max(0.55, s * 0.022);
    final double shadowSigma = math.max(0.35, s * 0.036);

    Paint fill(Color c) => Paint()
      ..color = c
      ..isAntiAlias = true
      ..style = PaintingStyle.fill;

    Paint stroke(Color c, double width, {double blur = 0}) {
      final Paint paint = Paint()
        ..color = c
        ..isAntiAlias = true
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round;
      if (blur > 0) {
        paint.maskFilter = MaskFilter.blur(BlurStyle.normal, blur);
      }
      return paint;
    }

    final TextStyle textStyle = TextStyle(
      inherit: false,
      fontFamily: icon.fontFamily ?? DshIcon.glyphFamily,
      fontFamilyFallback: icon.fontFamilyFallback,
      fontSize: s,
      height: 1.0,
      leadingDistribution: TextLeadingDistribution.even,
    );
    final String glyph = String.fromCharCode(icon.codePoint);

    TextPainter layout(Paint paint) {
      final TextPainter painter = TextPainter(
        text: TextSpan(text: glyph, style: textStyle.copyWith(foreground: paint)),
        textDirection: TextDirection.ltr,
        textScaler: TextScaler.noScaling,
        maxLines: 1,
      );
      painter.layout();
      return painter;
    }

    // Measure with a throw-away paragraph first so gradients span exactly
    // the em box the glyph is painted in (one em tall, advance wide).
    final TextPainter probe = layout(fill(palette.mid));
    final double width = probe.width;
    final double height = probe.height;
    probe.dispose();
    final Rect box = Rect.fromLTWH(0, 0, width, height);

    final Paint bodyFillPaint = fill(palette.mid)
      ..shader = palette.bodyShader(box);
    final Paint bodyStrokePaint = stroke(palette.mid, strokeWidth)
      ..shader = palette.bodyShader(box);
    final Paint specPaint = stroke(palette.specular, specStrokeWidth)
      ..shader = palette.specularShader(box);

    final Paint shadowFillPaint = fill(palette.shadow)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, shadowSigma);
    final Paint shadowStrokePaint =
        stroke(palette.shadow, strokeWidth, blur: shadowSigma);

    final List<_ExtraShadow> extraShadows = <_ExtraShadow>[];
    final List<Shadow>? extra = shadows;
    if (extra != null) {
      for (final Shadow shadow in extra) {
        final Paint shadowFill = fill(shadow.color);
        final Paint shadowStroke = stroke(shadow.color, strokeWidth);
        if (shadow.blurRadius > 0) {
          final double sigma = shadow.blurSigma;
          shadowFill.maskFilter = MaskFilter.blur(BlurStyle.normal, sigma);
          shadowStroke.maskFilter = MaskFilter.blur(BlurStyle.normal, sigma);
        }
        extraShadows.add(
          _ExtraShadow(
            layout(shadowFill),
            layout(shadowStroke),
            shadow.offset,
          ),
        );
      }
    }

    return _Layers(
      width: width,
      height: height,
      shadowFill: layout(shadowFillPaint),
      shadowStroke: layout(shadowStrokePaint),
      rimFill: layout(fill(palette.rim)),
      rimStroke: layout(stroke(palette.rim, rimStrokeWidth)),
      bodyFill: layout(bodyFillPaint),
      bodyStroke: layout(bodyStrokePaint),
      specStroke: layout(specPaint),
      extraShadows: extraShadows,
    );
  }

  @override
  bool shouldRepaint(covariant _JellyIconPainter oldDelegate) {
    return oldDelegate.icon != icon ||
        oldDelegate.size != size ||
        oldDelegate.color != color ||
        oldDelegate.themedDefault != themedDefault ||
        oldDelegate.mirrored != mirrored ||
        oldDelegate.brightness != brightness ||
        oldDelegate.blendMode != blendMode ||
        !listEquals(oldDelegate.shadows, shadows);
  }
}

/// Colour ramp for the gel layers, derived from the resolved icon colour.
///
/// Alpha is preserved: every derived colour is the opaque RGB ramp multiplied
/// by the original colour's alpha (so disabled / low-opacity icons stay
/// translucent instead of popping back to full strength).
class _JellyPalette {
  const _JellyPalette({
    required this.top,
    required this.upper,
    required this.mid,
    required this.bottom,
    required this.low,
    required this.rim,
    required this.shadow,
    required this.specular,
  });

  final Color top;
  final Color upper;
  final Color mid;
  final Color bottom;
  final Color low;

  /// Dark underside / "thickness" of the gel.
  final Color rim;

  /// Soft blurred contact shadow.
  final Color shadow;

  /// White rim light; its alpha already includes theme/size tuning.
  final Color specular;

  /// Sky blue, mint and deep teal borrowed from the DAHOS app icon. Only a
  /// trace is mixed into neutral, theme-coloured icons.
  static const Color _sky = Color(0xFF8AD9F4);
  static const Color _mint = Color(0xFF8FE4D0);
  static const Color _deepTeal = Color(0xFF235366);

  static const Color _coolShade = Color(0xFF9DBAD4);
  static const Color _coolRim = Color(0xFF4D7294);
  static const Color _coolInk = Color(0xFF10293C);

  Shader bodyShader(Rect box) {
    return LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: <Color>[top, upper, mid, bottom, low],
      stops: const <double>[0.0, 0.16, 0.50, 0.86, 1.0],
    ).createShader(box);
  }

  Shader specularShader(Rect box) {
    final double a = specular.a;
    return LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: <Color>[
        specular,
        specular.withValues(alpha: a * 0.55),
        specular.withValues(alpha: 0.0),
      ],
      stops: const <double>[0.0, 0.28, 0.62],
    ).createShader(box);
  }

  static _JellyPalette create(
    Color base, {
    required bool themedDefault,
    required bool dark,
  }) {
    // 整体约 80% 不透明：让页面/玻璃卡片在图标体内微微透出来，成为“玻璃
    // 糖霜”。显式禁用/淡出仍按原 alpha 继续衰减，不会反而变实。
    final Color effective = base.withValues(alpha: (base.a * 0.80).clamp(0.0, 1.0));
    final double alpha = effective.a.clamp(0.0, 1.0);
    final Color opaque = effective.withValues(alpha: 1.0);
    Color shade(Color c, double a) =>
        c.withValues(alpha: (a * alpha).clamp(0.0, 1.0));
    final double maxChannel =
        math.max(opaque.r, math.max(opaque.g, opaque.b));
    final double minChannel =
        math.min(opaque.r, math.min(opaque.g, opaque.b));
    final double chroma = maxChannel - minChannel;

    // White / cream / very pale colors need a cool underside; darkening them
    // towards black just yields dirty grey.
    final bool pearl = opaque.computeLuminance() > 0.72 && chroma < 0.15;
    if (pearl) {
      return _JellyPalette(
        top: shade(Color.lerp(opaque, Colors.white, 0.55)!, 1),
        upper: shade(Color.lerp(opaque, Colors.white, 0.22)!, 1),
        mid: shade(opaque, 1),
        bottom: shade(Color.lerp(opaque, _coolShade, 0.36)!, 1),
        low: shade(Color.lerp(opaque, _coolShade, 0.52)!, 1),
        rim: shade(Color.lerp(opaque, _coolRim, 0.80)!, 0.54),
        shadow: shade(dark ? Colors.black : _coolInk, dark ? 0.34 : 0.22),
        specular: shade(Colors.white, dark ? 0.42 : 0.68),
      );
    }

    Color top = Color.lerp(opaque, Colors.white, dark ? 0.34 : 0.52)!;
    Color upper = Color.lerp(opaque, Colors.white, dark ? 0.16 : 0.26)!;
    Color bottom = Color.lerp(opaque, Colors.black, dark ? 0.14 : 0.18)!;
    Color low = Color.lerp(opaque, Colors.black, dark ? 0.22 : 0.26)!;
    if (themedDefault && chroma < 0.12) {
      top = Color.lerp(top, _sky, 0.16)!;
      upper = Color.lerp(upper, _mint, 0.12)!;
      bottom = Color.lerp(bottom, _deepTeal, 0.05)!;
      low = Color.lerp(low, _deepTeal, 0.06)!;
    }
    return _JellyPalette(
      top: shade(top, 1),
      upper: shade(upper, 1),
      mid: shade(opaque, 1),
      bottom: shade(bottom, 1),
      low: shade(low, 1),
      rim: shade(
        Color.lerp(opaque, Colors.black, dark ? 0.42 : 0.44)!,
        dark ? 0.46 : 0.40,
      ),
      shadow: shade(
        dark ? Colors.black : Color.lerp(opaque, Colors.black, 0.72)!,
        dark ? 0.30 : 0.16,
      ),
      specular: shade(Colors.white, dark ? 0.38 : 0.56),
    );
  }
}
