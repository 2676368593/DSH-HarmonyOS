// The launcher icon (桌面图标) preview, for the appearance page.
//
// 2027-01: DAHOS now has one official icon — the soft-vinyl/skeuomorphic
// whale-infinity tile. The four old liquid-glass alternates (雾蓝 / 夜幕 / 霜白 /
// 墨) are retired from the picker; if a phone is still showing one of them, the
// single preview lets the person return to the default new icon with one tap.

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/l10n.dart';
import '../../../state/app_icon_state.dart';
import '../../common/brief_notice.dart';
import '../../common/pressable.dart';
import '../../shell/brand_mark.dart';

/// The one official launcher icon, drawn as the launcher draws it (the
/// system's icon mask), with the selected-state ring kept for continuity with
/// the other pickers on the appearance page.
class AppIconPicker extends ConsumerWidget {
  const AppIconPicker({super.key, this.padding = const EdgeInsets.all(16)});

  final EdgeInsetsGeometry padding;

  static const gap = 12.0;
  static const ring = 2.0;
  static const ringGap = 3.0;
  static const maxIcon = 56.0;
  static const labelGap = 8.0;

  static double iconFor(double width) => mathMin(maxIcon, width - 2 * (ring + ringGap));
  static double extent(double icon) => icon + 2 * (ring + ringGap);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(appIconProvider).value;
    final current = state?.current ?? AppIcon.mist;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Padding(
      padding: padding,
      child: Align(
        alignment: Alignment.centerLeft,
        child: Semantics(
          selected: current == AppIcon.mist,
          inMutuallyExclusiveGroup: true,
          child: Pressable(
            onTap: current == AppIcon.mist ? null : () => unawaited(_reset(context, ref)),
            haptic: current != AppIcon.mist,
            semanticLabel: AppIcon.mist.label,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CustomPaint(
                  painter: _RingPainter(
                    mask: state?.mask,
                    icon: maxIcon,
                    color: current == AppIcon.mist ? scheme.primary : Colors.transparent,
                  ),
                  child: SizedBox.square(
                    dimension: extent(maxIcon),
                    child: Center(child: AppIconPreview(AppIcon.mist, size: maxIcon, mask: state?.mask)),
                  ),
                ),
                const SizedBox(height: labelGap),
                Text(
                  AppIcon.mist.label,
                  style: theme.textTheme.labelMedium!.copyWith(
                    color: current == AppIcon.mist ? scheme.primary : scheme.onSurfaceVariant,
                    fontWeight: current == AppIcon.mist ? FontWeight.w600 : FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _reset(BuildContext context, WidgetRef ref) async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.maybeOf(context);
    final ok = await ref.read(appIconProvider.notifier).select(AppIcon.mist);
    if (ok) {
      messenger?.showBriefNotice(l10n.pluginsIconChanged);
    } else {
      messenger
        ?..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l10n.harmonyIconChangeFailed)));
    }
  }
}

// Kept local so this file doesn't need dart:math just for one clamp.
double mathMin(double a, double b) => a < b ? a : b;

/// The ring: the icon's own outline grown by [AppIconPicker.ringGap], centred
/// on the square the icon sits in.
class _RingPainter extends CustomPainter {
  const _RingPainter({required this.mask, required this.icon, required this.color});

  final List<double>? mask;
  final double icon;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (color.a == 0) return;
    final side = icon + 2 * AppIconPicker.ringGap + AppIconPicker.ring;
    final inset = (size.width - side) / 2;
    canvas.drawPath(
      launcherMaskPath(mask, side).shift(Offset(inset, (size.height - side) / 2)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = AppIconPicker.ring
        ..color = color,
    );
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.color != color || old.icon != icon || old.mask != mask;
}

/// [icon] as the launcher shows it: [size] square, cut to [mask] (an outline
/// in 0…1, see [AppIconState.mask]; a rounded square when null), with a
/// hairline inside its edge so the light tile keeps its shape on a light card.
///
/// All retired alternate names render the same official DAHOS new icon: a
/// phone still set to one of the old glass icons shows the new artwork here
/// and can switch back by tapping the preview.
class AppIconPreview extends StatelessWidget {
  const AppIconPreview(this.icon, {super.key, this.size = AppIconPicker.maxIcon, this.mask});

  final AppIcon icon;
  final double size;
  final List<double>? mask;

  @override
  Widget build(BuildContext context) {
    final edge = Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.08);
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(
        foregroundPainter: _EdgePainter(mask, edge),
        child: ClipPath(
          clipper: _MaskClipper(mask),
          child: Image.asset(
            BrandMark.asset,
            width: size,
            height: size,
            fit: BoxFit.cover,
            filterQuality: FilterQuality.medium,
            gaplessPlayback: true,
            excludeFromSemantics: true,
            errorBuilder: (_, _, _) => const ColoredBox(color: Color(0xFFA8DFE6)),
          ),
        ),
      ),
    );
  }
}

class _MaskClipper extends CustomClipper<Path> {
  const _MaskClipper(this.mask);
  final List<double>? mask;

  @override
  Path getClip(Size size) => launcherMaskPath(mask, size.width);

  @override
  bool shouldReclip(_MaskClipper old) => old.mask != mask;
}

class _EdgePainter extends CustomPainter {
  const _EdgePainter(this.mask, this.edge);
  final List<double>? mask;
  final Color edge;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawPath(
      launcherMaskPath(mask, size.width),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = edge,
    );
  }

  @override
  bool shouldRepaint(_EdgePainter old) => old.mask != mask || old.edge != edge;
}

/// The launcher's icon shape at [side] × [side]: [mask] (a closed outline in
/// 0…1 from the system) or, without one, a rounded square.
Path launcherMaskPath(List<double>? mask, double side) {
  if (mask == null || mask.length < 6) {
    return RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(side * 0.32))
        .getOuterPath(Rect.fromLTWH(0, 0, side, side));
  }
  final path = Path()..moveTo(mask[0] * side, mask[1] * side);
  for (var i = 2; i + 1 < mask.length; i += 2) {
    path.lineTo(mask[i] * side, mask[i + 1] * side);
  }
  return path..close();
}
