// DSHOS「晨雾流光」· 液态玻璃开关
//
// Adapted from 夏夏的AI灵感 · 第 26 期《一颗开关的 10 种性格》04 液态玻璃开关
// (`26-switch-glass`, HTML5 Canvas 2D + spring), MIT, Copyright (c) 2026
// 夏夏的AI灵感. https://xiaxia-motion.github.io/xiaxia-motion-library/#item=26-switch-glass
//
// The effect: a deep-space aurora + striped + 「LIQUID」 backdrop behind a
// glass capsule. Every pixel inside the knob is refracted along the rounded
// box's signed-distance normal, with R/G/B displaced at 1.38 / 1.00 / 0.62
// for prism dispersion (shaders/fx/liquid_glass_switch.frag). A small spring
// moves the knob; its rim, top glint and caustics are painted on top.
//
// It is deliberately a self-contained miniature scene: settings rows are on a
// pale morning-mist surface, and this is the one deep-space aperture.

import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';


class _LiquidGlassProgram {
  static ui.FragmentProgram? value;
  static bool _started = false;

  static Future<ui.FragmentProgram?> ensure() async {
    if (value != null) return value;
    if (_started) return null;
    _started = true;
    try {
      value = await ui.FragmentProgram.fromAsset('shaders/fx/liquid_glass_switch.frag');
    } catch (_) {
      // Widget tests cannot load shaders; the painter then draws its fallback.
    }
    return value;
  }
}

/// A settings switch replaced by the motion library's liquid-glass switch.
///
/// Drop-in for the default `Switch` in [SettingsSwitchTile]. The track is a
/// 84×38 glass capsule in a 100×44 deep-space aurora window; tapping anywhere
/// on it (or on the whole row) toggles [value].
class LiquidGlassSwitch extends StatefulWidget {
  const LiquidGlassSwitch({
    super.key,
    required this.value,
    required this.onChanged,
    this.width = 68,
    this.height = 31,
    this.semanticLabel,
  });

  final bool value;
  final ValueChanged<bool>? onChanged;
  final double width;
  final double height;
  final String? semanticLabel;

  @override
  State<LiquidGlassSwitch> createState() => _LiquidGlassSwitchState();
}

class _LiquidGlassSwitchState extends State<LiquidGlassSwitch> with TickerProviderStateMixin {
  static const _motionMs = 680;
  late final AnimationController _ambient;
  late final AnimationController _motion;
  double _from = 0;
  double _to = 0;
  bool _reduce = false;
  ui.FragmentShader? _shader;

  @override
  void initState() {
    super.initState();
    _to = widget.value ? 1.0 : 0.0;
    _from = _to;
    _ambient = AnimationController(vsync: this, duration: const Duration(seconds: 6));
    _motion = AnimationController(vsync: this, duration: const Duration(milliseconds: _motionMs))..value = 1;
    final program = _LiquidGlassProgram.value;
    if (program != null) {
      _shader = program.fragmentShader();
    } else {
      unawaited(_LiquidGlassProgram.ensure().then((p) {
        // Keep the shader for the widget's lifetime: disposing it right after
        // drawRect corrupts Impeller's deferred rasterisation (tan streaks).
        if (p != null && mounted) setState(() => _shader = p.fragmentShader());
      }));
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reduce != _reduce) {
      _reduce = reduce;
      if (_reduce) {
        _ambient.stop();
      } else if (!_ambient.isAnimating) {
        _ambient.repeat();
      }
    }
  }

  @override
  void didUpdateWidget(covariant LiquidGlassSwitch oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value) {
      _from = _currentPosition();
      _to = widget.value ? 1.0 : 0.0;
      if (_reduce) {
        _from = _to;
        _motion.value = 1;
      } else {
        _motion.forward(from: 0);
      }
    }
  }

  @override
  void dispose() {
    _shader?.dispose();
    _ambient.dispose();
    _motion.dispose();
    super.dispose();
  }

  /// The JS springEval(t): stiffness 320, damping 22, mass 1 — underdamped,
  /// so the knob slightly passes the end and settles back like a liquid drop.
  static double _springEval(double t) {
    if (t <= 0) return 0;
    const stiffness = 320.0;
    const damping = 22.0;
    final w0 = math.sqrt(stiffness);
    final zeta = damping / (2 * math.sqrt(stiffness));
    final wd = w0 * math.sqrt(1 - zeta * zeta);
    final env = math.exp(-zeta * w0 * t);
    return 1 - env * (math.cos(wd * t) + (zeta * w0 / wd) * math.sin(wd * t));
  }

  double _currentPosition() {
    if (_reduce) return _to;
    if (!_motion.isAnimating) return _to;
    final secs = _motion.value * _motionMs / 1000.0;
    return _from + (_to - _from) * _springEval(secs);
  }

  void _toggle() => widget.onChanged?.call(!widget.value);

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onChanged != null;
    return Semantics(
      button: true,
      enabled: enabled,
      toggled: widget.value,
      label: widget.semanticLabel,
      child: MouseRegion(
        cursor: enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: enabled ? _toggle : null,
          child: Opacity(
            opacity: enabled ? 1 : 0.5,
            // 晨雾精简：只要玻璃胶囊本身。原先 100×44 的「深空窗口」在 84×38
            // 胶囊四周留了 8px 的边，用户要求去掉；现在裁剪到胶囊边缘并把
            // 整个 100×44 场景缩到 68×31。几何仍按 100×44 绘制（shader 常数不变）。
            child: RepaintBoundary(
              child: SizedBox(
                width: widget.width,
                height: widget.height,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(widget.height / 2),
                  child: OverflowBox(
                    minWidth: 100,
                    maxWidth: 100,
                    minHeight: 44,
                    maxHeight: 44,
                    child: AnimatedBuilder(
                      animation: Listenable.merge([_ambient, _motion]),
                      builder: (context, _) {
                        final t = _reduce ? 0.37 : _ambient.value * 6.0;
                        final pos = _currentPosition();
                        final on = pos.clamp(0.0, 1.0).toDouble();
                        return Transform.scale(
                          scale: widget.width / 84,
                          alignment: Alignment.center,
                          child: SizedBox(
                            width: 100,
                            height: 44,
                            child: CustomPaint(
                              painter: _LiquidGlassSwitchPainter(
                                pos: pos,
                                on: on,
                                t: t,
                                shader: _shader,
                                dpr: MediaQuery.maybeDevicePixelRatioOf(context) ?? 2.0,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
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

class _LiquidGlassSwitchPainter extends CustomPainter {
  _LiquidGlassSwitchPainter({
    required this.pos,
    required this.on,
    required this.t,
    required this.shader,
    required this.dpr,
  });

  final double pos;
  final double on;
  final double t;
  final ui.FragmentShader? shader;
  final double dpr;

  // Geometry: the design's 580×264 track scaled to 84×38; the 248×216 knob
  // scales with it. All inside a 100×44 aurora window.
  static const _trackW = 84.0;
  static const _trackH = 38.0;
  static const _trackR = _trackH / 2;
  static const _knobW = _trackW * 248 / 580;
  static const _knobH = _trackH * 216 / 264;
  static const _scale = _trackW / 580.0;
  static const _margin = 24.0 * _scale;

  double get _knobCx {
    final maxCx = _trackW / 2 - _margin - _knobW / 2;
    return -maxCx + 2 * maxCx * pos;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final image = _backdropImage(size, t, on, dpr);
    final rect = Offset.zero & size;

    final shader = this.shader;
    if (shader != null) {
      shader
        ..setFloat(0, w)
        ..setFloat(1, h)
        ..setFloat(2, _trackW / 2)
        ..setFloat(3, _trackH / 2)
        ..setFloat(4, _trackR)
        ..setFloat(5, 0)
        ..setFloat(6, _knobCx)
        ..setFloat(7, _knobW / 2)
        ..setFloat(8, _knobH / 2)
        ..setFloat(9, _knobH / 2)
        ..setFloat(10, on)
        ..setFloat(11, _scale)
        ..setImageSampler(0, image, filterQuality: FilterQuality.low);
      canvas.drawRect(rect, Paint()..shader = shader);
    } else {
      canvas.drawImageRect(image, rect, rect, Paint());
      _paintFallbackGlass(canvas, size);
    }

    _paintRims(canvas, size);
    image.dispose();
  }

  // ---- The aurora + stripe + 「LIQUID」 backdrop (renderGlassBackdropTo) ----

  ui.Image _backdropImage(Size size, double t, double on, double dpr) {
    final w = size.width, h = size.height;
    final recorder = ui.PictureRecorder();
    final c = Canvas(recorder)..scale(dpr);
    final rect = Rect.fromLTWH(0, 0, w, h);

    c.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF070B19), Color(0xFF0F1630), Color(0xFF090D1E)],
          stops: [0, 0.5, 1],
        ).createShader(rect),
    );

    final blobs = <(double, double, double, Color, double)>[
      (0.25 + 0.05 * math.sin(t * 1.1), 0.36, 0.44, const Color(0xFF2ED4FF), 0.78),
      (0.54 + 0.06 * math.cos(t * 0.9), 0.52, 0.40, const Color(0xFFA55CFF), 0.80),
      (0.78 - 0.04 * math.sin(t * 1.2), 0.42, 0.42, const Color(0xFFFF60B2), 0.75),
      (0.46 + 0.14 * on, 0.64, 0.36, const Color(0xFF48FFCE), 0.45 + 0.35 * on),
    ];
    for (final (fx, fy, fr, col, alpha) in blobs) {
      final bx = fx * w, by = fy * h, br = fr * w;
      final g = ui.Gradient.radial(
        Offset(bx, by),
        br,
        [col.withValues(alpha: alpha), col.withValues(alpha: alpha * 0.3), col.withValues(alpha: 0)],
        const [0, 0.55, 1],
      );
      c.drawRect(rect, Paint()..shader = g);
    }

    // Diagonal aurora stripes, drifting slowly.
    c.save();
    final step = 9.0 * _scale * 1.9;
    final drift = (t * 5.2) % step;
    final ink = Paint()
      ..color = Colors.white.withValues(alpha: 0.22)
      ..strokeWidth = 0.75
      ..style = PaintingStyle.stroke;
    for (var x = -h; x < w + h; x += step) {
      c.drawLine(Offset(x + drift, 0), Offset(x + drift - h * 0.55, h), ink);
    }
    c.restore();

    // Make the word legible through the glass: fill at 55% and a hairline
    // stroke at 70% (the design's 26% / 52% is for a 1440 px wide stage).
    final font = TextStyle(
      fontSize: h * 0.37,
      fontWeight: FontWeight.w900,
      letterSpacing: 0.4,
      height: 1.0,
      color: Colors.white.withValues(alpha: 0.55),
    );
    final tp = TextPainter(
      text: TextSpan(text: 'LIQUID', style: font),
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout(maxWidth: w);
    tp.paint(c, Offset((w - tp.width) / 2, (h - tp.height) / 2));
    tp.dispose();
    final strokeTp = TextPainter(
      text: TextSpan(
        text: 'LIQUID',
        style: TextStyle(
          fontSize: h * 0.37,
          fontWeight: FontWeight.w900,
          letterSpacing: 0.4,
          height: 1.0,
          foreground: Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 0.8
            ..color = Colors.white.withValues(alpha: 0.70),
        ),
      ),
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout(maxWidth: w);
    strokeTp.paint(c, Offset((w - strokeTp.width) / 2, (h - strokeTp.height) / 2));
    strokeTp.dispose();
    final picture = recorder.endRecording();
    final image = picture.toImageSync((w * dpr).ceil(), (h * dpr).ceil());
    picture.dispose();
    return image;
  }

  // ---- Canvas rims and highlights: the crisp glass edge ----

  void _paintRims(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final center = Offset(w / 2, h / 2);

    // caustics pooled under the knob (the moving light in the library demo)
    final cx = w / 2 + _knobCx;
    final causRect = Rect.fromCenter(center: Offset(cx, h * 0.56), width: w * 0.72, height: h * 0.58);
    final caus = ui.Gradient.radial(
      causRect.center,
      causRect.width / 2,
      [
        Color.lerp(const Color(0xFF82F0FF), const Color(0xFF64EEFF), on)!.withValues(alpha: 0.35),
        const Color(0xFFB482FF).withValues(alpha: 0.10),
        Colors.transparent,
      ],
      const [0, 0.55, 1],
    );
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    canvas.drawOval(causRect, Paint()..shader = caus);
    canvas.restore();

    final track = RRect.fromRectAndRadius(
      Rect.fromCenter(center: center, width: _trackW, height: _trackH),
      const Radius.circular(_trackR),
    );
    final rim = ui.Gradient.linear(
      track.outerRect.topLeft,
      track.outerRect.bottomRight,
      const [Color(0xE6FFFFFF), Color(0x618CF0FF), Color(0x47FF8CE1), Color(0xB8FFFFFF)],
      const [0, 0.28, 0.65, 1],
    );
    canvas.drawRRect(
      track,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.05
        ..shader = rim,
    );

    final knob = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(cx, center.dy), width: _knobW, height: _knobH),
      const Radius.circular(_knobH / 2),
    );

    // top glint: a soft white wash on the upper 42% of the knob
    final glintRect = Rect.fromLTRB(
      knob.left + _knobW * 0.15,
      knob.top + _knobH * 0.10,
      knob.right - _knobW * 0.15,
      knob.top + _knobH * 0.52,
    );
    canvas.save();
    canvas.clipRRect(knob);
    canvas.drawRRect(
      RRect.fromRectAndRadius(glintRect, Radius.circular(glintRect.height / 2)),
      Paint()
        ..shader = ui.Gradient.linear(glintRect.topCenter, glintRect.bottomCenter, [
          Colors.white.withValues(alpha: 0.42),
          Colors.white.withValues(alpha: 0.0),
        ]),
    );
    canvas.restore();

    canvas.drawRRect(
      knob,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.95
        ..color = Colors.white.withValues(alpha: 0.80),
    );
  }

  void _paintFallbackGlass(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final center = Offset(w / 2, h / 2);
    final track = RRect.fromRectAndRadius(
      Rect.fromCenter(center: center, width: _trackW, height: _trackH),
      const Radius.circular(_trackR),
    );
    canvas.drawRRect(
      track,
      Paint()
        ..shader = ui.Gradient.linear(
          track.outerRect.topLeft,
          track.outerRect.bottomRight,
          [const Color(0x40FFFFFF), const Color(0x22FFFFFF)],
        ),
    );
    final cx = center.dx + _knobCx;
    final knob = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(cx, center.dy), width: _knobW, height: _knobH),
      const Radius.circular(_knobH / 2),
    );
    canvas.drawRRect(
      knob,
      Paint()
        ..shader = ui.Gradient.radial(
          Offset(cx - _knobW * 0.15, center.dy - _knobH * 0.2),
          _knobW * 0.8,
          [Colors.white.withValues(alpha: 0.85), const Color(0x8866E8FF), const Color(0x66D59BFF)],
        ),
    );
  }

  @override
  bool shouldRepaint(covariant _LiquidGlassSwitchPainter old) =>
      old.pos != pos || old.t != t || old.on != on || old.shader != shader || old.dpr != dpr;
}
