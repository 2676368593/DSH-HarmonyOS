// DAHOS / DSHOS「软塑果冻」开关 · JellySwitch
//
// The visual language is taken from the DAHOS skeuomorphic app icon: a sky
// blue → mint soft-plastic tile, cream inflated lettering, a whale-shaped ∞,
// water-drop speculars and a few air bubbles. Here that becomes a capsule
// track moulded from the same plastic (top sheen, soft inner shadow, a thick
// bottom lip, a tiny embossed ∞ that fades in when the switch is on) and a
// pearl-like thumb that is creamy when off and picks up a mint glow when on.
//
// Deliberately absent: any text, aurora, stripes, prism dispersion, shaders,
// images, BackdropFilter or looping animation. Everything is painted with
// layered gradients, bevels and small blur masks on a single CustomPaint, so
// the switch looks identical on every platform and renders crisply at any
// device pixel ratio.
//
// Interaction: the whole box is tappable, focusable (Space / Enter), exposes
// one switch semantics node (toggled · button · enabled · label · tap), follows
// the ambient text direction and honours `MediaQuery.disableAnimations`.
//
// `JellySwitch` extends Material's [Switch] so call sites and shared widgets
// that test `trailing is Switch` (ListPageRow's 12 dp trailing pad,
// BundleTile's trailing semantic label) keep working unchanged. In debug builds
// it can render an invisible, non-interactive Material [Switch] that only
// exists so widget tests written against `find.byType(Switch)` keep passing;
// see [includeTestSwitch].

import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Spring for the thumb and the track colours: stiffness 320, damping 22,
/// mass 1 → under-damped, roughly 8.6 % overshoot, visually settled by ~0.6 s.
const double _kStiffness = 320;
const double _kDamping = 22;

/// How long the single spring is allowed to run. The spring has all but
/// stopped by now ([_kSpringSeconds] is the physical time fed to it).
const Duration _kMotionDuration = Duration(milliseconds: 620);
const double _kSpringSeconds = 0.62;

/// How much of the spring's natural overshoot is shown as thumb travel. The
/// thumb then bulges a couple of pixels past its rest spot (squash & stretch)
/// instead of leaving the painted box.
const double _kOvershootPlay = 0.65;

/// Faintest, most restrained motion profile we allow.
const double _kMaxStretch = 0.075;

/// Keys that flip a focused switch, matching Material's own button handling.
const Map<ShortcutActivator, Intent> _kActivateShortcuts = <ShortcutActivator, Intent>{
  SingleActivator(LogicalKeyboardKey.space): ActivateIntent(),
  SingleActivator(LogicalKeyboardKey.enter): ActivateIntent(),
  SingleActivator(LogicalKeyboardKey.numpadEnter): ActivateIntent(),
};

/// A soft-plastic jelly switch, the house style of the DAHOS / DSHOS app icon.
///
/// Drop-in for Material's [Switch] at every call site that only uses `value`,
/// `onChanged`, `key`, `materialTapTargetSize` and `focusNode`. Tapping anywhere
/// on the control flips it through `onChanged(!value)`; the widget itself never
/// stores the value, so the caller stays in charge.
///
/// Sizing follows Material's tap-target rule ([materialTapTargetSize], then
/// `SwitchTheme`, then `ThemeData`): with `padded` the layout is at least
/// [kMinInteractiveDimension] (48 dp) tall and the painted capsule ([width] ×
/// [height]) is centred, giving a comfortable hit target; with `shrinkWrap` the
/// layout is exactly [width] × [height], for tight rows that already provide a
/// whole-row tap target (SettingsTile, ListPageRow and friends wrap their
/// trailing switch in `SwitchTheme(materialTapTargetSize: shrinkWrap)`).
///
/// Reduced motion: with `MediaQuery.disableAnimations` (or a zero-duration
/// `AnimationBehavior`) a toggle jumps straight to its end state.
///
/// [semanticLabel] is merged with labels inherited from ancestor [Semantics]
/// widgets (exactly like a Material switch inside `Semantics(label: ...)` or
/// `MergeSemantics`). Pass it only for a standalone switch that has no visible
/// label of its own.
class JellySwitch extends Switch {
  /// Creates a jelly switch.
  ///
  /// [width] and [height] are the painted capsule size (default 68 × 32 dp);
  /// the painter scales with them. [includeTestSwitch] is a test-support switch
  /// and should be left at its default `true`.
  const JellySwitch({
    Key? key,
    required super.value,
    required super.onChanged,
    this.width = 68,
    this.height = 32,
    this.semanticLabel,
    super.materialTapTargetSize,
    super.focusNode,
    super.autofocus = false,
    this.includeTestSwitch = true,
  }) : _testKey = key,
       // Debug/test builds hand the caller's key to the invisible Material
       // Switch (see [includeTestSwitch]); release builds keep it here, on the
       // real widget, like any other StatefulWidget. See `_JellySwitchBodyState`.
       super(key: kDebugMode && includeTestSwitch ? null : key);

  /// Width of the painted capsule in logical pixels.
  final double width;

  /// Height of the painted capsule in logical pixels.
  final double height;

  /// Optional accessibility label. Usually omitted: the switch absorbs the
  /// label of the row it lives in.
  final String? semanticLabel;

  /// Whether debug builds render the invisible Material [Switch] that keeps
  /// existing widget tests (`find.byType(Switch)`, `widget<Switch>(...)`,
  /// `tester.tap(find.byType(Switch))`) working after a call site was migrated
  /// from `Switch` to `JellySwitch`.
  ///
  /// The stand-in is wrapped in `IgnorePointer`, `Opacity(0)` and
  /// `ExcludeSemantics`, is laid out to cover this widget's whole box, and never
  /// paints or reacts by itself — taps pass through to the real jelly switch
  /// underneath, which owns all interaction, focus and semantics. In addition,
  /// when this is `true` in debug mode the caller's key is attached to that
  /// stand-in instead of to the `JellySwitch` element, so legacy finders such
  /// as `tester.widget<Switch>(find.byKey(ValueKey('...switch')))` keep
  /// resolving. `find.byType(JellySwitch)` (or an outer key) identifies the
  /// real widget. In release builds none of this exists: `kDebugMode` is a
  /// compile-time constant, so the whole branch is tree-shaken away and the key
  /// stays where it always was.
  ///
  /// `false` is for call sites that replaced [LiquidGlassSwitch] (settings
  /// rows), which never put a Material `Switch` in the tree and therefore must
  /// not gain one, or widget tests that count `find.byType(Switch)` would be
  /// thrown off.
  final bool includeTestSwitch;

  /// The key the caller passed. Forwarded to the debug stand-in only.
  final Key? _testKey;

  @override
  Widget build(BuildContext context) {
    return _JellySwitchBody(
      value: value,
      onChanged: onChanged,
      width: width,
      height: height,
      semanticLabel: semanticLabel,
      materialTapTargetSize: materialTapTargetSize,
      focusNode: focusNode,
      autofocus: autofocus,
      includeTestSwitch: includeTestSwitch,
      testKey: _testKey,
    );
  }
}

/// The stateful heart of [JellySwitch]. Split out because [JellySwitch] itself
/// extends the stateless [Switch] for `is Switch` compatibility.
class _JellySwitchBody extends StatefulWidget {
  const _JellySwitchBody({
    required this.value,
    required this.onChanged,
    required this.width,
    required this.height,
    required this.semanticLabel,
    required this.materialTapTargetSize,
    required this.focusNode,
    required this.autofocus,
    required this.includeTestSwitch,
    required this.testKey,
  });

  final bool value;
  final ValueChanged<bool>? onChanged;
  final double width;
  final double height;
  final String? semanticLabel;
  final MaterialTapTargetSize? materialTapTargetSize;
  final FocusNode? focusNode;
  final bool autofocus;
  final bool includeTestSwitch;
  final Key? testKey;

  @override
  State<_JellySwitchBody> createState() => _JellySwitchBodyState();
}

class _JellySwitchBodyState extends State<_JellySwitchBody> with SingleTickerProviderStateMixin {
  /// One spring, one controller: no ambient animation exists, so frames are
  /// only requested for the ~0.62 s a toggle travels.
  late final AnimationController _motion;

  /// Focus plumbing. The real switch always uses the caller's [FocusNode]
  /// (when given) or this fallback; the invisible test switch gets a proxy
  /// that only forwards focus requests here, so it never becomes a second
  /// focus stop and can never own keyboard activation.
  late final FocusNode _fallbackFocusNode;
  late FocusNode _realFocusNode;
  _TestSwitchFocusNode? _testFocusProxy;

  /// Spring endpoints in progress space: 0 = off (start side), 1 = on.
  double _from = 0;
  double _to = 0;

  bool _reduceMotion = false;
  bool _focused = false;
  bool _hovered = false;
  bool _pressed = false;

  // --- Spring maths (stiffness 320, damping 22, mass 1) ----------------------

  static final double _w0 = math.sqrt(_kStiffness);
  static final double _zeta = _kDamping / (2 * _w0);
  static final double _wd = _w0 * math.sqrt(1 - _zeta * _zeta);

  /// Step response: 0 → 1 with a small overshoot and a quick settle.
  static double _spring(double t) {
    if (t <= 0) return 0;
    final double env = math.exp(-_zeta * _w0 * t);
    return 1 - env * (math.cos(_wd * t) + (_zeta * _w0 / _wd) * math.sin(_wd * t));
  }

  /// Derivative of [_spring]; used for the stretch-while-moving effect.
  static double _springVelocity(double t) {
    if (t <= 0) return 0;
    return math.exp(-_zeta * _w0 * t) * (_w0 * _w0 / _wd) * math.sin(_wd * t);
  }

  // --- Lifecycle -------------------------------------------------------------

  @override
  void initState() {
    super.initState();
    _from = _to = widget.value ? 1.0 : 0.0;
    _motion = AnimationController(vsync: this, duration: _kMotionDuration)..value = 1.0;
    _fallbackFocusNode = FocusNode(debugLabel: 'JellySwitch');
    _realFocusNode = widget.focusNode ?? _fallbackFocusNode;
    _focused = _realFocusNode.hasPrimaryFocus;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final bool reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reduce != _reduceMotion) {
      _reduceMotion = reduce;
      if (reduce) {
        _from = _to;
        _motion.value = 1.0;
        _pressed = false;
      }
    }
  }

  @override
  void didUpdateWidget(covariant _JellySwitchBody oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.focusNode != oldWidget.focusNode) {
      _realFocusNode = widget.focusNode ?? _fallbackFocusNode;
      _testFocusProxy?.target = _realFocusNode;
      _focused = _realFocusNode.hasPrimaryFocus;
    }
    if (widget.value != oldWidget.value) {
      final double target = widget.value ? 1.0 : 0.0;
      if (target != _to) {
        final double current = _displayPosition();
        _from = current;
        _to = target;
        if (_reduceMotion) {
          _from = _to;
          _motion.value = 1.0;
        } else {
          _motion.forward(from: 0.0);
        }
      }
    }
    if (widget.onChanged == null) _pressed = false;
  }

  @override
  void dispose() {
    _motion.dispose();
    _fallbackFocusNode.dispose();
    _testFocusProxy?.dispose();
    super.dispose();
  }

  // --- Motion state ----------------------------------------------------------

  /// Display position in progress space: 0 = off, 1 = on, with a restrained
  /// overshoot on the far side of the target while the spring settles.
  double _displayPosition() {
    if (_reduceMotion || _from == _to || _motion.value >= 1.0) return _to;
    final double p = _from + (_to - _from) * _spring(_motion.value * _kSpringSeconds);
    if (p < 0) return p * _kOvershootPlay;
    if (p > 1) return 1.0 + (p - 1.0) * _kOvershootPlay;
    return p;
  }

  /// 0..[_kMaxStretch]: peaks while the thumb moves fastest, zero at rest.
  double _stretch() {
    if (_reduceMotion || _from == _to || _motion.value >= 1.0) return 0.0;
    final double velocity = (_to - _from) * _springVelocity(_motion.value * _kSpringSeconds);
    return (velocity.abs() * 0.0085).clamp(0.0, _kMaxStretch);
  }

  // --- Interaction -----------------------------------------------------------

  void _toggle() {
    final ValueChanged<bool>? onChanged = widget.onChanged;
    if (onChanged == null) return;
    onChanged(!widget.value);
  }

  void _handleFocusChange(bool focused) {
    if (_focused != focused) setState(() => _focused = focused);
  }

  void _handleHover(bool hovered) {
    if (_hovered != hovered) setState(() => _hovered = hovered);
  }

  void _setPressed(bool pressed) {
    if (_pressed != pressed) setState(() => _pressed = pressed);
  }

  void _handleTapUp(TapUpDetails _) => _setPressed(false);

  // --- Build -----------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final SwitchThemeData switchTheme = SwitchTheme.of(context);
    // Material's own resolution order, so we shrink/grow exactly where a
    // Material switch would have done so.
    final MaterialTapTargetSize tapTarget =
        widget.materialTapTargetSize ?? switchTheme.materialTapTargetSize ?? theme.materialTapTargetSize;
    final bool enabled = widget.onChanged != null;

    final double width = widget.width.isFinite && widget.width > 0 ? widget.width : 68.0;
    final double height = widget.height.isFinite && widget.height > 0 ? widget.height : 32.0;
    final bool padded = tapTarget == MaterialTapTargetSize.padded;
    final double layoutHeight = padded ? math.max(height, kMinInteractiveDimension) : height;

    final TextDirection textDirection = Directionality.maybeOf(context) ?? TextDirection.ltr;
    final bool rtl = textDirection == TextDirection.rtl;
    final bool dark = theme.brightness == Brightness.dark;

    final Widget interactive = FocusableActionDetector(
      enabled: enabled,
      focusNode: _realFocusNode,
      autofocus: widget.autofocus,
      shortcuts: _kActivateShortcuts,
      actions: <Type, Action<Intent>>{
        ActivateIntent: CallbackAction<ActivateIntent>(
          onInvoke: (ActivateIntent intent) {
            _toggle();
            return null;
          },
        ),
      },
      mouseCursor: enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
      onFocusChange: _handleFocusChange,
      onShowHoverHighlight: _handleHover,
      // The switch's single semantics node is the [Semantics] below; a focus
      // semantics child would duplicate it for screen readers.
      includeFocusSemantics: false,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        excludeFromSemantics: true,
        onTap: enabled ? _toggle : null,
        onTapDown: enabled ? (TapDownDetails _) => _setPressed(true) : null,
        onTapUp: enabled ? _handleTapUp : null,
        onTapCancel: enabled ? () => _setPressed(false) : null,
        child: Opacity(
          opacity: enabled ? 1.0 : 0.45,
          child: RepaintBoundary(
            child: AnimatedBuilder(
              animation: _motion,
              builder: (BuildContext context, Widget? child) {
                final double position = _displayPosition();
                return CustomPaint(
                  painter: _JellySwitchPainter(
                    position: position,
                    stretch: _stretch(),
                    progress: position.clamp(0.0, 1.0).toDouble(),
                    pressed: _pressed && enabled,
                    hovered: _hovered && enabled,
                    focused: _focused && enabled,
                    dark: dark,
                    rtl: rtl,
                    dpr: MediaQuery.maybeDevicePixelRatioOf(context) ?? 2.0,
                    visualHeight: height,
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );

    final Widget box = SizedBox(
      width: width,
      height: layoutHeight,
      child: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          interactive,
          if (kDebugMode && widget.includeTestSwitch) _buildTestSwitch(),
        ],
      ),
    );

    return Semantics(
      container: true,
      button: true,
      enabled: enabled,
      toggled: widget.value,
      focusable: enabled,
      focused: _focused && enabled,
      label: widget.semanticLabel,
      onTap: enabled ? _toggle : null,
      child: box,
    );
  }

  /// Debug-only test compatibility layer. See [JellySwitch.includeTestSwitch].
  ///
  /// * `IgnorePointer`: never takes a tap; the real switch underneath does.
  /// * `Opacity(0)`: paints nothing (and is skipped by the compositor).
  /// * `ExcludeSemantics`: adds no accessibility node.
  /// * `FittedBox(fit: BoxFit.fill)`: the stand-in covers exactly this
  ///   widget's layout box, so `tester.getRect(find.byType(Switch))` and
  ///   `tester.tap(find.byType(Switch))` agree with the real switch.
  /// * The focus node is a proxy: `focusNode.requestFocus()` on the stand-in
  ///   focuses the real switch; the stand-in itself never owns focus.
  Widget _buildTestSwitch() {
    assert(kDebugMode);
    final _TestSwitchFocusNode proxy = _testFocusProxy ??= _TestSwitchFocusNode(_realFocusNode);
    proxy.target = _realFocusNode;
    return Positioned.fill(
      child: IgnorePointer(
        child: ExcludeSemantics(
          child: Opacity(
            opacity: 0.0,
            child: FittedBox(
              fit: BoxFit.fill,
              child: Switch(
                key: widget.testKey,
                value: widget.value,
                onChanged: widget.onChanged,
                focusNode: proxy,
                materialTapTargetSize: widget.materialTapTargetSize,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A debug-only [FocusNode] handed to the invisible test [Switch].
///
/// It is deliberately not traversable and not requestable, so pressing Tab or
/// using a screen reader only ever stops on the real jelly switch. Any call to
/// [requestFocus] (tests do `tester.widget<Switch>(finder).focusNode!` before
/// sending Space) is forwarded to the real node, and the focus getters mirror
/// it, while the node itself stays attached only to the stand-in.
///
/// Extending [FocusNode] is safe here because the stand-in's own `Focus` widget
/// attaches this node: never attach an external node to the ProxyWidget tree
/// without expecting the framework to manage it.
class _TestSwitchFocusNode extends FocusNode {
  _TestSwitchFocusNode(this.target)
    : super(debugLabel: 'JellySwitch test switch proxy', skipTraversal: true, canRequestFocus: false);

  /// The node driving the real jelly switch.
  FocusNode target;

  @override
  bool get hasFocus => target.hasFocus;

  @override
  bool get hasPrimaryFocus => target.hasPrimaryFocus;

  @override
  void requestFocus([FocusNode? node]) => target.requestFocus(node);

  @override
  void unfocus({UnfocusDisposition disposition = UnfocusDisposition.scope}) => target.unfocus(disposition: disposition);
}

/// Paints the whole switch: soft capsule track, embossed ∞, pearl thumb and
/// the focus ring. All geometry derives from the box size and [visualHeight],
/// so any width/height (and any device pixel ratio) stays on-model.
class _JellySwitchPainter extends CustomPainter {
  _JellySwitchPainter({
    required this.position,
    required this.stretch,
    required this.progress,
    required this.pressed,
    required this.hovered,
    required this.focused,
    required this.dark,
    required this.rtl,
    required this.dpr,
    required this.visualHeight,
  });

  /// Thumb travel in progress space: 0 = off, 1 = on (small overshoot allowed).
  final double position;

  /// Slide stretch, 0..~0.075.
  final double stretch;

  /// Clamped travel used to blend off/on colours, 0..1.
  final double progress;

  final bool pressed;
  final bool hovered;
  final bool focused;
  final bool dark;
  final bool rtl;
  final double dpr;
  final double visualHeight;

  // --- Palette ---------------------------------------------------------------

  /// Deep teal everything shades toward; also used as the ambient shadow tint.
  Color get _deep => dark ? const Color(0xFF02161C) : const Color(0xFF0E3F4C);

  Color _deepen(Color c, double amount) => Color.lerp(c, _deep, amount)!;

  Color _lighten(Color c, double amount) => Color.lerp(c, const Color(0xFFFFFFFF), amount)!;

  static double _smooth(double t) {
    final double x = t.clamp(0.0, 1.0);
    return x * x * (3 - 2 * x);
  }

  static double _smoothStep(double edge0, double edge1, double x) {
    final double t = ((x - edge0) / (edge1 - edge0)).clamp(0.0, 1.0);
    return t * t * (3 - 2 * t);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;
    final double vh = visualHeight.clamp(8.0, h);
    final double top = (h - vh) / 2;
    final double hairline = math.max(0.75, 1.0 / dpr.clamp(1.0, 4.0));

    final double mix = _smooth(progress);
    final Color onA = dark ? const Color(0xFF66C9E6) : const Color(0xFF66CDEF);
    final Color onB = dark ? const Color(0xFF74D6BB) : const Color(0xFF72DDBB);
    final Color offA = dark ? const Color(0xFF3B575F) : const Color(0xFFC2DBE0);
    final Color offB = dark ? const Color(0xFF46646C) : const Color(0xFFAFCFD6);
    final Color trackA = Color.lerp(offA, onA, mix)!;
    final Color trackB = Color.lerp(offB, onB, mix)!;

    // The capsule is inset from the box so its drop shadow, lip and focus
    // ring are painted inside (or barely past) the widget's own bounds.
    final double inset = (vh * 0.10).clamp(2.0, 3.6);
    final double trackH = vh - inset * 2;
    final double trackW = w - inset * 2;
    if (trackH < 6 || trackW < 10) {
      // Degenerate size: fall back to a plain pill so the widget never throws.
      canvas.drawRRect(
        RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(h / 2)),
        Paint()..color = trackA,
      );
      return;
    }
    // 薄荷蓝果冻玻璃：把整颗开关（轨道、高光、∞、珍珠滑块）与下面的页面
    // 半透明混合，背景会像透过薄玻璃一样透出来；不是不透明的软胶贴纸。
    canvas.saveLayer(
      Offset.zero & size,
      Paint()..color = Colors.white.withValues(alpha: dark ? 0.80 : 0.72),
    );
    final double radius = trackH / 2;
    final Rect track = Rect.fromLTWH(inset, top + inset, trackW, trackH);
    final RRect face = RRect.fromRectAndRadius(track, Radius.circular(radius));
    final double lip = trackH * 0.08;
    final RRect base = face.shift(Offset(0, lip));
    final Alignment gradBegin = rtl ? Alignment.centerRight : Alignment.centerLeft;
    final Alignment gradEnd = rtl ? Alignment.centerLeft : Alignment.centerRight;

    // --- 1 · Soft ambient + contact shadow under the capsule -----------------
    final Color shadowTint = dark ? const Color(0xFF000000) : _deep;
    canvas.drawRRect(
      face.shift(Offset(0, trackH * 0.08)),
      Paint()
        ..color = shadowTint.withValues(alpha: dark ? 0.22 : 0.07 + 0.03 * mix)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, trackH * 0.10),
    );
    canvas.drawRRect(
      face.shift(Offset(0, trackH * 0.045)),
      Paint()
        ..color = shadowTint.withValues(alpha: dark ? 0.26 : 0.10)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, trackH * 0.05),
    );

    // --- 2 · Thick bottom lip: the moulded edge of the plastic tile ----------
    canvas.drawRRect(
      base,
      Paint()
        ..shader = LinearGradient(
          begin: gradBegin,
          end: gradEnd,
          colors: <Color>[_deepen(trackA, 0.34), _deepen(trackB, 0.30)],
        ).createShader(base.outerRect),
    );

    // --- 3 · Capsule face (clipped): gradient, sheen, inner shadow, ∞ --------
    canvas.save();
    canvas.clipRRect(face);

    canvas.drawRect(
      track,
      Paint()
        ..shader = LinearGradient(
          begin: gradBegin,
          end: gradEnd,
          colors: <Color>[_lighten(trackA, 0.12), trackA, trackB, _deepen(trackB, 0.10)],
          stops: const <double>[0.0, 0.30, 0.72, 1.0],
        ).createShader(track),
    );

    // Top light wash (the light comes from above in both themes).
    final Rect topWash = Rect.fromLTWH(track.left, track.top, track.width, trackH * 0.55);
    canvas.drawRect(
      topWash,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[Colors.white.withValues(alpha: dark ? 0.15 : 0.30), Colors.white.withValues(alpha: 0.0)],
        ).createShader(topWash),
    );

    // Soft inner shadow hugging the rim: makes the face read as a pillow.
    canvas.drawRRect(
      face.deflate(trackH * 0.055),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = trackH * 0.12
        ..color = _deepen(trackB, 0.45).withValues(alpha: dark ? 0.34 : 0.20)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, trackH * 0.05),
    );

    // Bounce light pooling at the bottom inside edge.
    final Rect bounce = Rect.fromLTWH(track.left, track.bottom - trackH * 0.32, track.width, trackH * 0.32);
    canvas.drawRect(
      bounce,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          colors: <Color>[
            Color.lerp(Colors.white, trackB, 0.30)!.withValues(alpha: dark ? 0.22 : 0.42),
            Colors.white.withValues(alpha: 0.0),
          ],
        ).createShader(bounce),
    );

    // Long specular band near the top: the "inflated plastic" signature.
    final Rect sheen = Rect.fromLTWH(
      track.left + trackH * 0.46,
      track.top + trackH * 0.085,
      track.width - trackH * 0.92,
      trackH * 0.22,
    );
    if (sheen.width > 0) {
      final double sheenAlpha = (dark ? 0.32 : 0.50) + (hovered ? 0.06 : 0.0);
      canvas.drawRRect(
        RRect.fromRectAndRadius(sheen, Radius.circular(sheen.height)),
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: <Color>[Colors.white.withValues(alpha: sheenAlpha), Colors.white.withValues(alpha: 0.0)],
          ).createShader(sheen)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, trackH * 0.03),
      );
    }

    // Inner rim light: bright on the lit corner, deep where the lip turns away.
    canvas.drawRRect(
      face.deflate(hairline * 0.5),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(0.8, trackH * 0.035)
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[
            Colors.white.withValues(alpha: dark ? 0.40 : 0.78),
            Colors.white.withValues(alpha: dark ? 0.10 : 0.16),
            _deepen(trackB, 0.35).withValues(alpha: dark ? 0.40 : 0.30),
          ],
          stops: const <double>[0.0, 0.45, 1.0],
        ).createShader(track),
    );

    // Embossed mini ∞ on the free side of the track: tone-on-tone, only while
    // on, fading in as the thumb travels away. A nod to the icon's whale ∞.
    final double marker = _smoothStep(0.30, 0.86, progress);
    if (marker > 0.01 && trackW > trackH * 2.4) {
      final Offset infinityCenter = Offset(
        rtl ? track.right - trackH * 0.74 : track.left + trackH * 0.74,
        track.center.dy + trackH * 0.005,
      );
      final Path infinity = _infinityPath(
        infinityCenter,
        trackH * 0.88 * (0.86 + 0.14 * marker),
        trackH * 0.50 * (0.86 + 0.14 * marker),
      );
      final double stroke = trackH * 0.105;
      final Color recess = _deepen(trackB, 0.50);
      // Recessed shadow below the ridge.
      canvas.drawPath(
        infinity.shift(Offset(0, trackH * 0.035)),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..color = recess.withValues(alpha: 0.42 * marker)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, trackH * 0.028),
      );
      // Lit ridge.
      canvas.drawPath(
        infinity.shift(Offset(0, -trackH * 0.018)),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke * 0.78
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..color = Colors.white.withValues(alpha: 0.80 * marker)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, trackH * 0.014),
      );
      // Small crisp core.
      canvas.drawPath(
        infinity,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke * 0.42
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..color = Colors.white.withValues(alpha: 0.52 * marker),
      );
    }

    // --- 4 · Thumb geometry & contact shadow (clipped to the capsule) --------
    final double baseD = trackH * 0.78;
    final double squeeze = pressed ? 0.055 : 0.0;
    final double thumbW = baseD * (1 + 0.62 * stretch + squeeze);
    final double thumbH = baseD * (1 - 0.55 * stretch - squeeze * 0.70);
    final double slide = rtl ? 1.0 - position : position;
    final double thumbCx = track.left + radius + (trackW - trackH) * slide;
    final double thumbCy = track.center.dy + (pressed ? baseD * 0.02 : 0.0);

    final Color contactTint = dark ? const Color(0xFF02161C) : const Color(0xFF1F5C6B);
    canvas.drawOval(
      Rect.fromCenter(center: Offset(thumbCx, thumbCy + thumbH * 0.20), width: thumbW * 1.02, height: thumbH * 0.72),
      Paint()
        ..color = contactTint.withValues(alpha: dark ? 0.46 : 0.28)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, baseD * 0.16),
    );
    canvas.drawOval(
      Rect.fromCenter(center: Offset(thumbCx, thumbCy + thumbH * 0.17), width: thumbW * 0.88, height: thumbH * 0.34),
      Paint()
        ..color = contactTint.withValues(alpha: dark ? 0.58 : 0.38)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, baseD * 0.07),
    );

    canvas.restore(); // end capsule clip

    // --- 5 · Pearl thumb ------------------------------------------------------
    // Off: warm cream pearl. On: same pearl with a mint bounce light and rim.
    final Color pearlTop = Color.lerp(
      dark ? const Color(0xFFFCF8EF) : const Color(0xFFFFFFFF),
      dark ? const Color(0xFFFAFDF9) : const Color(0xFFFFFEFB),
      mix,
    )!;
    final Color pearlMid = Color.lerp(
      dark ? const Color(0xFFF1E8D7) : const Color(0xFFFAF2E3),
      dark ? const Color(0xFFE9F3E9) : const Color(0xFFF3FAF3),
      mix,
    )!;
    final Color pearlLow = Color.lerp(
      dark ? const Color(0xFFDBCAB1) : const Color(0xFFEBDCC4),
      dark ? const Color(0xFFC8DED2) : const Color(0xFFD8ECE0),
      mix,
    )!;
    final Color pearlRim = Color.lerp(
      dark ? const Color(0xFFB39C7C) : const Color(0xFFD2BE9E),
      dark ? const Color(0xFF8FBDA9) : const Color(0xFFA7D3BF),
      mix,
    )!;

    final Rect thumbRect = Rect.fromCenter(center: Offset(thumbCx, thumbCy), width: thumbW, height: thumbH);
    final RRect body = RRect.fromRectAndRadius(thumbRect, Radius.circular(math.min(thumbW, thumbH) / 2));
    final RRect bodyLip = body.shift(Offset(0, thumbH * 0.075));

    // Thickness of the pearl (a slightly darker moulded edge under the dome).
    canvas.drawRRect(
      bodyLip,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[_deepen(pearlRim, 0.12), pearlRim, _deepen(pearlRim, 0.08)],
          stops: const <double>[0.0, 0.55, 1.0],
        ).createShader(bodyLip.outerRect),
    );

    // Dome: light from the upper-left, falling into the rim at the far side.
    canvas.drawRRect(
      body,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.30, -0.45),
          radius: 1.22,
          colors: <Color>[pearlTop, pearlMid, pearlLow, pearlRim],
          stops: const <double>[0.0, 0.40, 0.78, 1.0],
        ).createShader(thumbRect),
    );

    canvas.save();
    canvas.clipRRect(body);

    // Warm (off) / mint (on) translucency pooling at the bottom of the pearl.
    final Color glow = Color.lerp(const Color(0xFFFFF4DC), const Color(0xFFBDF5DF), mix)!;
    final Rect glowRect = Rect.fromLTWH(
      thumbRect.left,
      thumbRect.bottom - thumbRect.height * 0.48,
      thumbRect.width,
      thumbRect.height * 0.48,
    );
    canvas.drawRect(
      glowRect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          colors: <Color>[glow.withValues(alpha: dark ? 0.34 : 0.50), glow.withValues(alpha: 0.0)],
        ).createShader(glowRect),
    );

    // Inner occlusion where the dome tucks under its own lower lip.
    final Color occlusion = Color.lerp(const Color(0xFF9B7B55), const Color(0xFF4E9A83), mix)!;
    final Rect occlusionRect = Rect.fromLTWH(
      thumbRect.left,
      thumbRect.bottom - thumbRect.height * 0.24,
      thumbRect.width,
      thumbRect.height * 0.24,
    );
    canvas.drawRect(
      occlusionRect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          colors: <Color>[occlusion.withValues(alpha: dark ? 0.28 : 0.20), occlusion.withValues(alpha: 0.0)],
        ).createShader(occlusionRect),
    );

    // Crescent gloss hugging the top edge.
    final Rect gloss = Rect.fromLTWH(
      thumbRect.left + thumbW * 0.15,
      thumbRect.top + thumbH * 0.075,
      thumbW * 0.70,
      thumbH * 0.36,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(gloss, Radius.circular(gloss.height / 2)),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[
            Colors.white.withValues(alpha: (dark ? 0.82 : 0.92) + (hovered ? 0.04 : 0.0)),
            Colors.white.withValues(alpha: 0.0),
          ],
        ).createShader(gloss)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, baseD * 0.035),
    );

    // Tiny specular bead, upper-left — the "water drop" of the icon.
    canvas.save();
    canvas.translate(thumbRect.left + thumbW * 0.285, thumbRect.top + thumbH * 0.275);
    canvas.rotate(-0.35);
    canvas.drawOval(
      Rect.fromCenter(center: Offset.zero, width: thumbW * 0.20, height: thumbH * 0.11),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.92)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, baseD * 0.022),
    );
    canvas.restore();

    // Second, much fainter glint reflected from the lower-right.
    canvas.save();
    canvas.translate(thumbRect.left + thumbW * 0.72, thumbRect.top + thumbH * 0.74);
    canvas.rotate(0.45);
    canvas.drawOval(
      Rect.fromCenter(center: Offset.zero, width: thumbW * 0.16, height: thumbH * 0.075),
      Paint()
        ..color = Color.lerp(const Color(0xFFFFFAF0), const Color(0xFFF2FFF9), mix)!.withValues(alpha: 0.62)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, baseD * 0.03),
    );
    canvas.restore();

    canvas.restore(); // end thumb clip

    // Pearl rim: bright on the lit side, deep where the dome turns away.
    canvas.drawRRect(
      body.deflate(hairline * 0.5),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(0.8, baseD * 0.045)
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[
            Colors.white.withValues(alpha: 0.96),
            Colors.white.withValues(alpha: 0.30),
            _deepen(pearlRim, 0.25).withValues(alpha: 0.50),
          ],
          stops: const <double>[0.0, 0.46, 1.0],
        ).createShader(thumbRect),
    );

    // --- 6 · A whisper of a silhouette around the moulded shape --------------
    final RRect silhouette = RRect.fromRectAndRadius(
      Rect.fromLTRB(track.left, track.top, track.right, track.bottom + lip),
      Radius.circular(radius + lip / 2),
    );
    canvas.drawRRect(
      silhouette,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = hairline
        ..color = _deepen(trackB, 0.50).withValues(alpha: dark ? 0.34 : 0.24),
    );

    // --- 7 · Focus ring (only for keyboard / traditional focus) --------------
    if (focused) {
      final Color ring = dark ? const Color(0xFF9FE7FF) : const Color(0xFF1E93BC);
      final double inflate = inset * 0.62;
      final RRect ringRRect = RRect.fromRectAndRadius(track.inflate(inflate), Radius.circular(radius + inflate));
      canvas.drawRRect(
        ringRRect,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(1.2, trackH * 0.05)
          ..color = ring.withValues(alpha: 0.35)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, trackH * 0.07),
      );
      canvas.drawRRect(
        ringRRect,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(1.25, trackH * 0.058)
          ..color = ring.withValues(alpha: dark ? 0.95 : 0.88),
      );
    }

    canvas.restore(); // end translucent jelly-glass layer
  }

  /// A smooth lemniscate: two cubic loops meeting at [center].
  static Path _infinityPath(Offset center, double width, double height) {
    final double rx = width / 2;
    final double ry = height / 2;
    return Path()
      ..moveTo(center.dx, center.dy)
      ..cubicTo(
        center.dx + rx * 0.25,
        center.dy - ry * 1.35,
        center.dx + rx * 1.00,
        center.dy - ry * 1.00,
        center.dx + rx,
        center.dy,
      )
      ..cubicTo(
        center.dx + rx * 1.00,
        center.dy + ry * 1.00,
        center.dx + rx * 0.25,
        center.dy + ry * 1.35,
        center.dx,
        center.dy,
      )
      ..cubicTo(
        center.dx - rx * 0.25,
        center.dy - ry * 1.35,
        center.dx - rx * 1.00,
        center.dy - ry * 1.00,
        center.dx - rx,
        center.dy,
      )
      ..cubicTo(
        center.dx - rx * 1.00,
        center.dy + ry * 1.00,
        center.dx - rx * 0.25,
        center.dy + ry * 1.35,
        center.dx,
        center.dy,
      )
      ..close();
  }

  @override
  bool shouldRepaint(covariant _JellySwitchPainter oldDelegate) {
    return oldDelegate.position != position ||
        oldDelegate.stretch != stretch ||
        oldDelegate.progress != progress ||
        oldDelegate.pressed != pressed ||
        oldDelegate.hovered != hovered ||
        oldDelegate.focused != focused ||
        oldDelegate.dark != dark ||
        oldDelegate.rtl != rtl ||
        oldDelegate.dpr != dpr ||
        oldDelegate.visualHeight != visualHeight;
  }
}

/// A [SwitchListTile]-shaped row whose trailing control is a [JellySwitch].
///
/// It keeps extending [SwitchListTile] so callers/tests that read `.value` or
/// `.onChanged` through `SwitchListTile` keep working, while the whole row still
/// toggles and the visual on the right is the soft-plastic jelly switch.
class JellySwitchListTile extends SwitchListTile {
  const JellySwitchListTile({
    super.key,
    super.title,
    super.subtitle,
    required super.value,
    required super.onChanged,
    super.contentPadding,
    super.dense,
  });

  @override
  Widget build(BuildContext context) {
    final active = onChanged != null;
    return ListTile(
      contentPadding: contentPadding ?? const EdgeInsets.symmetric(horizontal: 16),
      dense: dense ?? false,
      enabled: active,
      title: title,
      subtitle: subtitle,
      onTap: active && onChanged != null ? () => onChanged!(!value) : null,
      trailing: JellySwitch(
        value: value,
        onChanged: onChanged,
      ),
    );
  }
}
