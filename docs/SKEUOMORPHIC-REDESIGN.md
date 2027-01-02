# 1.1.0 · DAHOS 软塑果冻改版

本轮把品牌与界面从液态玻璃视觉切换到新的 **DAHOS 软塑 3D 果冻** 图标风格，同时保留晨雾界面的透明玻璃材质；启动片改由 OpenMotion 工程制作并导出，启动首帧直接是蓝花，不再有浅色图标页或白屏。

## 1. 图标

- 新图标：DAHOS 软塑 3D 图标（天空蓝→薄荷、奶油充气字标、鲸形 ∞、水珠高光、少量气泡）。
- 桌面/启动窗/关于页/抽屉/引导/二维码统一使用新图标；Flutter 资产为 `app/assets/brand/dahos_icon_skeuomorphic.png`，由 `BrandMark.asset` 引用。
- OHOS 分层图标背景层从圆角瓷砖内缩后铺满，避免系统 squircle 蒙版下出现旧圆角边；`entry/src/main/resources/base/media/icon.png`、`start_icon.png` 同步更新。
- 设置 → 主题的桌面图标选择器收敛为新图标一个选项（旧备用图标均映射到新图；如设备仍设为旧备用图标，点一下可回到默认）。

## 2. 启动动画（OpenMotion）

- 成片：`app/assets/launch/dahos_skeuomorphic_launch.mp4`（OHOS 原生播放副本：`app/ohos/entry/src/main/resources/rawfile/launch/dahos_skeuomorphic_launch.mp4`）
  - 1080×1920、30 fps、5.800 s、H.264 High yuv420p、无音轨、faststart
  - 3,991,203 B；SHA-256 `65D80CA08AB414A974A6522889819405C03F7BD4C4173E860AC73AD70579F1B3`
- 首帧海报：`app/assets/launch/dahos_skeuomorphic_launch_poster.png`（OHOS 增强启动页资源：`start_window_bg.png`）
  - 1,080,979 B；SHA-256 `2CD8B8924C0E88630407A3CEC2325374327FE0E4BD8AA5291476C58802E3EB00`
- 分镜：0.00 s 蓝花+粉心（第 0 帧即花）→ 0.24–1.16 s 慢半圈柔转（`inOutSine`，花瓣错峰轻摆、轻微压缩）→ 粉心膨胀/放射光、实心薄荷鲸形 ∞ 从花心弹出 → ∞ 带气泡游动 → 2.7–3.6 s 花瓣被吸起、图标瓷砖在 ∞ 身后弹性吹起并过冲，∞ 融入图标 → 4.34–4.69 s 字标与标语「向深处，见无限。」逐字落定 → 4.73–5.80 s 完全静止。
- 工程：在 OpenMotion 原工程上直接修改并导出（HyperFrames 原生 canvas 合成，GSAP 暂停时间轴驱动 `window.__seek(t)`）；素材为新图标与从新图标抠出的实心 ∞。导出 1080×1920 / 30 fps / 5.8 s / 无音轨，技术校验通过。未使用旧液态玻璃画面、旧图标、LIQUID 文字或彩带粒子。
- 设计素材：`design/skeuomorphic/launch-poster.png`、`design/skeuomorphic/contact_sheet.jpg`；实拍 `design/renders/52…58-skeuo-launch-*.jpeg`。

### 2.1 OHOS 启动接入（无闪白、不等引擎）

- **增强启动页**：`app/ohos/entry/src/main/resources/base/profile/start_window.json` + `module.json5` 的 `"startWindow": "$profile:start_window"`，`startWindowBackgroundImage=$media:start_window_bg`、`Cover`、背景色 `#B4E2ED`。系统启动窗口第一帧即全屏蓝花海报。
- **Flutter 引擎初始化期**：`pages/Index.ets` 给 `FlutterPage` 传 `splashScreenView`，在 Flutter 首帧前显示同一张海报，消除白屏。
- **原生立即播放**：`Index.ets` 叠加 ArkUI `Video`（`$rawfile('launch/dahos_skeuomorphic_launch.mp4')`、`previewUri=start_window_bg`、`autoPlay/muted/no controls/loop=false/Cover`），窗口一出现就开播，不等 Flutter 引擎；`onPrepared→start()`，`onFinish/onError/点击→launchPlayed=true` 收起；`@StorageLink('dahosLaunchPlayed')` 同一进程只播一次。
- Dart 侧：`BuiltinLaunch.nativeFilm => Platform.operatingSystem == 'ohos'`；`LaunchController.begin()` 在 OHOS 无自定义启动画面时直接返回 `null`，不再挂 Flutter 启动覆盖层（避免等引擎数秒后才播或重复播放）。其他平台仍走原 `BuiltinLaunch.prepare()` 路径。
- 真机（HarmonyOS API 26）回采：从启动窗圆角蓝花动效到全屏海报，约 1.8 s 视频已开始转动，随后 ∞、图标、标语、主界面依次出现；采样帧无白屏、无图标/纯色前奏。

## 3. 全应用 UI 图标（DshIcon）

- `app/lib/ui/theme/dsh_icon.dart`：`DshIcon` 以 `CustomPainter` 多层绘制现有 `DshIcons`（Phosphor 子集）字形——圆润加粗描边 + 渐变填充 + 顶缘高光 + 轻接触影；非 `DshIcons` 字体回落到标准 `Icon`；支持 `color/size/semantics/applyTextScaling/textDirection/RTL/shadows/blendMode`，`icon` 可空；调试构建带不可见 `Icon` 兼容层以保持 `find.byIcon`/`widget<Icon>` 测试 finder 可用。
- **玻璃糖霜调校**：主体 alpha ×0.80，描边约 3.1%（不再用厚重实心胶），接触影/底缘/渐变明暗减轻；默认中性色掺少量天蓝/薄荷，显式颜色保留语义色相与 alpha；图标能透出卡片底色。`TextPainter` 在 State 内缓存、静态重绘成本低；无 shader、无 BackdropFilter。
- 全量迁移：`Icon(` → `DshIcon(` 共 886 处、374 个文件；仅 `SwitchTheme.thumbIcon` 两处需 `Icon?` 返回类型的闭包保留标准 `Icon`（旧 Material 主题数据，`JellySwitch` 不使用）。
- 品牌 Logo、Agent 头像、连接器 Logo 等位图/品牌资产保持原图。
- `SettingsIcon` 底托改回半透明身份色玻璃圆片（白边 + 轻影），几何仍严格 32dp。

## 4. 全部开关（JellySwitch）

- `app/lib/ui/common/jelly_switch.dart`：
  - `JellySwitch extends Switch`（该 Flutter fork 的 `Switch` 为 `StatelessWidget`，override `build` 返回内部 Stateful 实现），支持 `value/onChanged/key/materialTapTargetSize/focusNode/autofocus/semanticLabel/width=68/height=32/includeTestSwitch`。
  - 视觉：薄荷蓝→水绿半透明玻璃胶囊（整层 alpha 约 0.72 浅 / 0.80 深，可透出页面/玻璃卡片）、顶部高光、内缘光、浮雕小 ∞；奶油珍珠滑块；**无文字、无 LIQUID、无条纹/极光/色散、无 BackdropFilter**。
  - 动效：单个弹簧 k=320 / c=22、约 620 ms、轻微拉伸挤压；`MediaQuery.disableAnimations` 直接终态；无循环动画。
  - 交互/无障碍：整块点击、键盘 Space/Enter、Semantics button/toggled/enabled/label、RTL、禁用 0.45；调试构建带隐藏标准 `Switch` 供旧测试 finder（`LiquidGlassSwitch` 与 `JellySwitchListTile` 传 `includeTestSwitch:false` 以保持节点数）。
- `app/lib/ui/common/liquid_glass_switch.dart` 重写为兼容壳 `LiquidGlassSwitch`（68×31，内部 `JellySwitch`，`includeTestSwitch:false`），仅 `SettingsSwitchTile` 使用；旧 `shaders/fx/liquid_glass_switch.frag` 保留为归档、不再被 Dart 引用。
- 全量迁移：`Switch(`/`Switch.adaptive(` → `JellySwitch(` 共 65 处、46 个文件；新增 `JellySwitchListTile`（继承 `SwitchListTile`，build 为 `ListTile + JellySwitch`）替换 `sequence_field.dart`、`hive_member_config_sheet.dart` 的 `SwitchListTile.adaptive`。
- 实拍：`design/renders/59-skeuo-settings-glass-switch.jpeg`（玻璃开关）、`61-skeuo-settings-hub-glass.jpeg`（设置页）。抽屉实拍含会话标题，仅本地留存、不随仓库发布。

## 5. 透明玻璃质感

- `app/lib/themes/surfaces.dart`、`app/lib/ui/theme/glass.dart`、`semantic_colors.dart` 的晨雾玻璃参数保持不变（v5 去 BackdropFilter 与透明度档位全部保留）。
- 本轮把实心重图标/实心开关/实心图标硬币改回半透明玻璃糖霜、玻璃开关、玻璃圆片，恢复通透观感；设置页实拍见 `design/renders/59` 与 `61`。

## 6. 版本与验证

- 版本：`versionName=1.1.0`、`versionCode=1100002`；`AppInfo.version` 与 `pubspec.yaml` 同步为 `1.1.0+2`。
- 静态分析：`dart analyze lib` → No issues found。
- 真机构建（DevEco/hvigor debug）：BUILD SUCCESSFUL，安装到 HarmonyOS API 26 手机验证启动、图标、设置与开关实拍。
- 测试说明：Windows 上 oh-flutter 的 `flutter_tester` 与 SDK kernel hash 不匹配，未能运行 Flutter widget 测试；旧 Material Switch 语义/像素断言未全量重跑。
- AOT：macOS runner `OHOS compile` run `53278307954` 成功（提交 `4d72e7a8d9d86016b5059cf87e6fbf0c9a8a1bc9`）；`libapp.so` SHA-256 `C5F997FB575D25F0A1A53DBB6389B334F4CCE4CBBF95E63A1007AFE41461B40A`，与 release 包内逐字节一致。
- 发布资产：只发布 `dshos-1.1.0-release-unsigned.hap`（192,410,234 B；SHA-256 `BD5EAC6BF50A95F6E88AB8E55A3448621620DC7F7337F391C0B699DD026654AC`）、`SHA256SUMS-1.1.0.txt`、`RELEASE-NOTES-1.1.0.md`；已签名包不上传。详见 [RELEASE-NOTES-1.1.0.md](RELEASE-NOTES-1.1.0.md) 与 [RELEASE-PRIVACY.md](RELEASE-PRIVACY.md)。
