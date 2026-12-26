import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/l10n.dart';
import '../../performance/performance_state.dart';
import '../../themes/dshos_light.dart';
import '../theme/app_icons.dart';
import 'chat_text_size_tile.dart';
import 'settings_widgets.dart';

/// 设置 › 外观 的第一组：DSHOS 自己的光感强度、减少动效、字体大小。
///
/// 全部落在既有状态上：
/// - 光感强度 → `PerformancePrefs.lightStrength`（本轮新增，仅调 DSHOS 的玻璃）
/// - 减少动效 → `performancePrefsProvider.setAnimations`（原有“界面动效”开关）
/// - 字体大小 → `ChatTextSizeTile`（原有对话字号，1.0× 默认）
///
/// 这一组是 DSHOS 的应用内偏好，不读取系统沉浸光感三档。
class DshosLightSection extends ConsumerWidget {
  const DshosLightSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final en = AppLocale.usesEnglishFallback;
    final prefs = ref.watch(performancePrefsProvider);
    final defaults = ref.watch(performanceDefaultsProvider);
    final notifier = ref.read(performancePrefsProvider.notifier);
    return SettingsSection(
      title: en ? 'DSHOS light' : 'DSHOS 光感',
      footer: Text(
        en
            ? 'In-app light strength, not the system immersive-light setting. '
                  'Glass is drawn by Flutter; turning motion down never changes chats or files.'
            : '应用内光感强度，不读取系统沉浸光感档位。玻璃由 DSHOS 自绘；'
                  '调弱或关闭动效不会改变对话与文件。',
      ),
      children: [
        SettingsSegmentTile<DshosLightStrength>(
          key: const ValueKey('dshos-light-strength'),
          icon: AppIcons.edgeGlow,
          title: en ? 'Light strength' : '光感强度',
          segments: [
            PillSegment(DshosLightStrength.weak, en ? 'Soft' : '弱'),
            PillSegment(DshosLightStrength.balanced, en ? 'Balanced' : '均衡'),
            PillSegment(DshosLightStrength.strong, en ? 'Vivid' : '强'),
          ],
          selected: prefs.lightStrength,
          onChanged: (value) => unawaited(notifier.setLightStrength(value)),
        ),
        SettingsSwitchTile(
          key: const ValueKey('dshos-reduce-motion'),
          icon: AppIcons.previewBackdrop,
          title: en ? 'Reduce motion' : '减少动效',
          subtitle: en ? 'Calm glow, light spots and spring feedback' : '收住流光、光斑与弹性反馈，保留材质与颜色',
          // 这是「减少动效」，不是性能页的「界面动效」：开关 ON = 减少动效。
          // 存的是同一个 performance.animations key，因此 onChanged 取反。
          value: defaults.reduceMotion,
          onChanged: (value) => unawaited(notifier.setAnimations(!value)),
        ),
        const ChatTextSizeTile(tint: 1),
      ],
    );
  }
}
