// DSHOS · 软塑果冻开关（原「晨雾流光」液态玻璃开关的兼容入口）
//
// The settings rows used to show a deep-space liquid-glass switch (shader
// `shaders/fx/liquid_glass_switch.frag`, LIQUID lettering, aurora blobs and
// prism dispersion). The product has since moved to one soft-plastic jelly
// material that matches the DAHOS app icon — sky-blue → mint capsule, cream
// pearl thumb, no text, no aurora, no blur — so this class is now a thin
// compatibility wrapper around [JellySwitch]. It keeps its original
// constructor so [SettingsSwitchTile] (and every test naming
// `LiquidGlassSwitch`) keeps compiling. New code should use [JellySwitch]
// directly.
//
// `includeTestSwitch: false` is deliberate: settings rows never had a Material
// `Switch` in their tree, and widget tests count `find.byType(Switch)` across
// these rows. The old shader file is left untouched on disk but is no longer
// referenced from Dart.

import 'package:flutter/widgets.dart';

import 'jelly_switch.dart';

/// Backwards-compatible name for the jelly switch used in settings rows.
///
/// Keeps the historic signature (`value`, `onChanged`, `width = 68`,
/// `height = 31`, `semanticLabel`); everything visual and interactive is
/// provided by [JellySwitch].
class LiquidGlassSwitch extends StatelessWidget {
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
  Widget build(BuildContext context) {
    return JellySwitch(
      value: value,
      onChanged: onChanged,
      width: width,
      height: height,
      semanticLabel: semanticLabel,
      // No debug Switch stand-in here: see the library comment above.
      includeTestSwitch: false,
    );
  }
}
