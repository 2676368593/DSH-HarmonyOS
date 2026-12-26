// DSHOS「晨雾流光」的液态玻璃进度球。
//
// 视觉动效参考夏夏的AI灵感《液态玻璃管进度条》(27-progress-liquid，MIT)
// 的“双层正弦液面 + 确定性气泡”机制，按 DSHOS 的语境重写为一只玻璃球：
// 进度既是读数也是液位。纯 CustomPainter，没有新的 BackdropFilter；
// 系统“减少动效”/AppMotion 的 reduced 时只画一帧静态液面，不循环。

import 'dart:math' as math;

import 'package:flutter/material.dart';

/// A round glass vessel whose liquid level mirrors [value] (0..1).
///
/// [value] null = waiting: an empty glass, no ring progress.
/// [builder] receives the drawn progress (it follows the reported value with a
/// short ease) so the percentage and the liquid rise together.
class DshosLiquidOrb extends StatefulWidget {
  const DshosLiquidOrb({
    super.key,
    required this.value,
    this.size = 184,
    this.builder,
    this.semanticLabel,
  });

  final double? value;
  final double size;
  final ValueWidgetBuilder<double>? builder;
  final String? semanticLabel;

  @override
  State<DshosLiquidOrb> createState() => _DshosLiquidOrbState();
}

class _DshosLiquidOrbState extends State<DshosLiquidOrb> with SingleTickerProviderStateMixin {
  late final AnimationController _wave = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 6),
  )..repeat();

  @override
  void dispose() {
    _wave.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final value = widget.value?.clamp(0.0, 1.0);
    final animation = reduce ? const AlwaysStoppedAnimation<double>(0.27) : _wave;
    return Semantics(
      label: widget.semanticLabel,
      value: value == null ? null : '${(value * 100).round()}%',
      child: RepaintBoundary(
        child: SizedBox.square(
          dimension: widget.size,
          child: TweenAnimationBuilder<double>(
            tween: Tween<double>(end: value ?? 0.0),
            duration: reduce ? Duration.zero : const Duration(milliseconds: 620),
            curve: Curves.easeOutCubic,
            builder: (context, shown, _) {
              final child = widget.builder == null
                  ? const SizedBox.shrink()
                  : widget.builder!(context, shown, null);
              return Stack(
                alignment: Alignment.center,
                children: [
                  Positioned.fill(
                    child: AnimatedBuilder(
                      animation: animation,
                      builder: (context, _) => CustomPaint(
                        painter: _DshosLiquidPainter(
                          value: value == null ? null : shown,
                          phase: animation.value,
                          dark: dark,
                        ),
                      ),
                    ),
                  ),
                  child,
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _DshosLiquidPainter extends CustomPainter {
  const _DshosLiquidPainter({required this.value, required this.phase, required this.dark});

  final double? value;
  final double phase;
  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final c = Offset(s / 2, s / 2);
    final outer = s / 2 - 2;
    final inner = outer - 11;
    final v = (value ?? 0).clamp(0.0, 1.0);

    // A soft blue halo behind the glass.
    canvas.drawCircle(
      c,
      outer,
      Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xFF6BB8FF).withValues(alpha: dark ? 0.24 : 0.20),
            const Color(0xFF6BB8FF).withValues(alpha: 0),
          ],
          stops: const [0.70, 1.0],
        ).createShader(Rect.fromCircle(center: c, radius: outer)),
    );

    // The glass backplate.
    canvas.drawCircle(
      c,
      outer,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: dark
              ? const [Color(0x4D9BC7FF), Color(0x140A1A33)]
              : const [Color(0xCCFFFFFF), Color(0x33FFFFFF)],
        ).createShader(Rect.fromCircle(center: c, radius: outer)),
    );

    // The liquid well (clipped).
    canvas.save();
    canvas.clipPath(Path()..addOval(Rect.fromCircle(center: c, radius: inner)));

    canvas.drawRect(
      Rect.fromCircle(center: c, radius: inner),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: dark
              ? const [Color(0x2220508A), Color(0x662456BD)]
              : const [Color(0x44FFFFFF), Color(0x8870B5FF)],
        ).createShader(Rect.fromCircle(center: c, radius: inner)),
    );

    final amplitude = inner * 0.062;
    final baseY = c.dy + inner - (0.12 + 0.86 * v) * inner * 2;
    final tau = math.pi * 2;

    double waveY(double x, double y0, double amp, double shift) {
      final u = x / s;
      return y0 +
          math.sin(u * tau * 1.04 + phase * tau + shift) * amp +
          math.sin(u * tau * 2.1 - phase * tau * 0.65 + shift * 1.7) * amp * 0.44;
    }

    void wave(double y0, double amp, double shift, List<Color> colors, List<double> stops) {
      final path = Path()..moveTo(0, s);
      for (double x = 0; x <= s; x += 4) {
        path.lineTo(x, waveY(x, y0, amp, shift));
      }
      path
        ..lineTo(s, s)
        ..close();
      canvas.drawPath(
        path,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: colors,
            stops: stops,
          ).createShader(Rect.fromLTWH(0, math.max(0, y0 - 20), s, s - math.max(0, y0 - 20))),
      );
    }

    // Back wave, slightly higher and brighter.
    wave(baseY - inner * 0.04, amplitude * 0.8, 1.3, const [
      Color(0xCC8DE8FF),
      Color(0xCC55A6FF),
      Color(0xCC4A60E4),
    ], const [0.0, 0.45, 1.0]);
    // Front wave: cyan → electric blue → violet.
    wave(baseY, amplitude, 0.0, const [
      Color(0xFF74DCFF),
      Color(0xFF3189FF),
      Color(0xFF3E5DF0),
      Color(0xFF3938C4),
    ], const [0.0, 0.32, 0.70, 1.0]);

    // A bright foam line on the front wave.
    final foam = Path();
    for (double x = 0; x <= s; x += 4) {
      final y = waveY(x, baseY, amplitude, 0.0);
      if (x == 0) {
        foam.moveTo(x, y);
      } else {
        foam.lineTo(x, y);
      }
    }
    canvas.drawPath(
      foam,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0
        ..strokeCap = StrokeCap.round
        ..color = Colors.white.withValues(alpha: 0.62),
    );

    // Deterministic bubbles rising through the liquid.
    for (int i = 0; i < 14; i++) {
      final seed = ((i * 0.6180339887) % 1.0 + 1) % 1.0;
      final bx = s * (0.16 + ((i * 29) % 67) / 100 * 0.68);
      final span = s - baseY - 12;
      if (span <= 0) continue;
      final rise = (phase * 0.36 * (0.6 + seed) + seed * 1.37) % 1.0;
      final by = s - 8 - rise * span;
      if (by < baseY + 10) continue;
      final r = (2 + seed * 4.5) * s / 520;
      canvas.drawCircle(
        Offset(bx, by),
        r,
        Paint()..color = Colors.white.withValues(alpha: 0.16 + seed * 0.18),
      );
      canvas.drawCircle(
        Offset(bx, by),
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = Colors.white.withValues(alpha: 0.36),
      );
      canvas.drawCircle(
        Offset(bx - r * 0.3, by - r * 0.32),
        r * 0.22,
        Paint()..color = Colors.white.withValues(alpha: 0.7),
      );
    }

    // Inner shadow at the top gives the lens its depth.
    canvas.drawRect(
      Rect.fromCircle(center: c, radius: inner),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            const Color(0xFF0C2A6E).withValues(alpha: dark ? 0.30 : 0.14),
            const Color(0xFF0C2A6E).withValues(alpha: 0),
          ],
          stops: const [0.0, 0.5],
        ).createShader(Rect.fromCircle(center: c, radius: inner)),
    );
    canvas.restore();

    // Glass rim around the well.
    canvas.drawCircle(
      c,
      inner,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = Colors.white.withValues(alpha: dark ? 0.24 : 0.66),
    );

    // Progress ring around the outside.
    canvas.drawCircle(
      c,
      outer - 1,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.6
        ..color = Colors.white.withValues(alpha: dark ? 0.13 : 0.42),
    );
    if (value != null && v > 0.001) {
      final sweep = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4.2
        ..strokeCap = StrokeCap.round
        ..shader = const SweepGradient(
          startAngle: -math.pi / 2,
          endAngle: math.pi * 1.5,
          colors: [Color(0xFF6EDBFF), Color(0xFF4C86FF), Color(0xFF7F6DFF), Color(0xFF8D5BFF)],
        ).createShader(Rect.fromCircle(center: c, radius: outer));
      canvas.drawArc(Rect.fromCircle(center: c, radius: outer - 1), -math.pi / 2, math.pi * 2 * v, false, sweep);
    }

    // Top-left specular highlight.
    canvas.drawOval(
      Rect.fromCenter(center: Offset(s * 0.44, s * 0.24), width: s * 0.30, height: s * 0.075),
      Paint()
        ..color = Colors.white.withValues(alpha: dark ? 0.20 : 0.42)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, s * 0.025),
    );
  }

  @override
  bool shouldRepaint(_DshosLiquidPainter old) =>
      old.value != value || old.phase != phase || old.dark != dark;
}
