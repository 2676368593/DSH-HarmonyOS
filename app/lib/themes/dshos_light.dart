// DSHOS「晨雾流光」— app-level light strength.
//
// This is DSHOS's own set of glass tokens. It is an in-app visual preference
// inspired by HarmonyOS 沉浸光感 (immersive light) guidance; it does NOT read
// the system light strength, and it does not call any ArkUI material API.
// The actual Flutter glass remains GlassSurface/BackdropFilter.

import 'surfaces.dart';

/// How much light DSHOS's own glass carries.
///
/// - [weak]: more opaque, lower blur, quieter glow — calmer and cheaper.
/// - [balanced]: the default "晨雾" look.
/// - [strong]: more luminous rim, saturation and glow (a few more pixels of
///   blur on the chrome), closer to the "strong" immersive-light mood.
enum DshosLightStrength { weak, balanced, strong }

/// Applies the DSHOS strength to the surfaces that theme building already has.
///
/// Only the existing glass tiers are tuned: no new BackdropFilter is added,
/// no persistent blur area grows, and cards/pills stay unblurred. The blur
/// sigma cap is deliberately modest because this is a glass *accent*, not a
/// full-screen effect.
DshSurfaces dshosWithLightStrength(DshSurfaces base, DshosLightStrength strength) {
  if (strength == DshosLightStrength.balanced) return base;
  final strong = strength == DshosLightStrength.strong;
  double clampA(double v) => v < 0 ? 0 : (v > 1 ? 1 : v);

  GlassStyle tune(GlassStyle s) {
    if (!s.blurs) return s;
    if (strong) {
      return s.copyWith(
        blurSigma: s.blurSigma * 1.2,
        saturation: s.saturation + 0.18,
        rim: s.rim.withValues(alpha: clampA(s.rim.a + 0.10)),
        hairline: s.hairline.withValues(alpha: clampA(s.hairline.a + 0.03)),
        fill: s.fill.withValues(alpha: clampA(s.fill.a - 0.05)),
      );
    }
    return s.copyWith(
      blurSigma: s.blurSigma * 0.72,
      saturation: s.saturation < 1.15 ? s.saturation : 1.15,
      rim: s.rim.withValues(alpha: clampA(s.rim.a - 0.16)),
      hairline: s.hairline.withValues(alpha: clampA(s.hairline.a - 0.015)),
      fill: s.fill.withValues(alpha: clampA(s.fill.a + 0.08)),
    );
  }

  final glow = strong ? 1.3 : 0.62;
  return base.copyWith(
    glowPrimary: base.glowPrimary.withValues(alpha: clampA(base.glowPrimary.a * glow)),
    glowSecondary: base.glowSecondary.withValues(alpha: clampA(base.glowSecondary.a * glow)),
    chrome: tune(base.chrome),
    sheet: tune(base.sheet),
  );
}
