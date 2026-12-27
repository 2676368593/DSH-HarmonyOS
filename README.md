# DSHOS · 晨雾流光

从 `dsh-go 2.3.0` 出发，重命名为 **DSHOS** 并重做一套参考 HarmonyOS 沉浸光感（Immersive Light）规范的液态玻璃界面。

> **当前状态（2026-12-27）：release AOT 已通过 GitHub macOS runner 编译成功，并安装到华为平板 TGR-W10（API 26）实机验证。**
> 已做：晨雾流光全局主题 + 全 UI 卡片玻璃模糊；源码级删除鲸屿/社区；关于页去原作者；
> 仓库链接改为 `2676368593/DSH-HarmonyOS`；内置宠物坤坤；新 v2 图标；液态玻璃开关（26-switch-glass）。
> 手机在 12-27 早上锁屏无法解锁，后按用户指示改用**平板**（TGR-W10）。
> **最终 release 包**：`build/outputs/dshos-2.3.0-release-signed.hap` · 185,206,205 B ·
> SHA-256 `6c21a64971d90e317f1efc667f7d1d676762d64657804dfef87887547b56e696` · `verify-app` 通过 ·
> `debug=false` / `buildMode=release` / versionName 2.3.0，含 `libs/arm64-v8a/libapp.so`（macOS AOT）与 4 个新图标资源。
> 原始 HAP / 原 2.3.0 源树（未改前副本）仍保留；`src/dsh-Go-2.3.0/dsh-Go-2.3.0` 为实际改动主树。

## 实机结果（最新）

- **最终 release 签名包**（平板已装）：[`build/outputs/dshos-2.3.0-release-signed.hap`](build/outputs/dshos-2.3.0-release-signed.hap)（185,206,205 B，SHA-256 `6c21a649…e696`，`verify-app` 通过，`debug=false` / `buildMode=release`）。
- **真机 release 实拍**：[`20-release-home-main.png`](design/renders/20-release-home-main.png)、
  [`21-release-appearance-switch.png`](design/renders/21-release-appearance-switch.png)（68×31 缩小版开关）、
  [`22-release-switch-detail.png`](design/renders/22-release-switch-detail.png)、
  [`28-release-scroll-line-fixed.png`](design/renders/28-release-scroll-line-fixed.png)（滚动后无线条）、
  [`23-release-about.png`](design/renders/23-release-about.png)、
  [`26-release-home-icon-v2.png`](design/renders/26-release-home-icon-v2.png)。
- **2026-12-27 下午修**：开关缩到 **68×31**，裁掉胶囊外的深空边框。
- **2026-12-27 14:15 最终**：按用户要求改为**稳定磨砂玻璃**（card/pill 去掉 BackdropFilter，去掉饱和光晕；乳白渐变霜面），光感/透镜等单独迭代；**默认启动动画换成用户给的 MP4**（内置，非自定义启动画面）。详见 `docs/BUILTIN-LAUNCH.md`。
- **2026-12-27 14:41 v3 最终**：磨砂玻璃透感加强（card fill 68%→50%，glow 略提，仍无 card 级模糊）；全应用 **BrandMark 换成 v2 鲸形 ∞ 图标**（首页 hero、抽屉、关于页、二维码 logo 等统一）；启动动画 **首帧海报改为 MP4 真 n=0 帧**（原 poster 是落版末帧，会先演结尾再跳回开头），并以 360ms 淡入接上视频正文。实拍：`39-release-v3-home-new-icon.png`、`40-release-v3-settings-glass.png`、`37/38-release-v3-launch-*.png`。
- **2026-12-27 20:09 v4 调试**：按官方沉浸光感材质档位再调薄 —— chrome 0.70→0.44（ULTRA_THIN）、sheet 0.82→0.58（THIN）、card 0.50→0.38（REGULAR，<60%）、pill 0.38→0.30；实拍 `43-v4-glass-settings.png` / `44-v4-glass-home.png`。详见 `docs/V4-UI-TRANSPARENCY.md`。
- **实况窗申请附件**：`design/liveview/index.html` → 渲染 `design/renders/42-liveview-application-sheet.png`（1.32MB）/ `.jpg`（279KB）；申请文案与自检见 `design/liveview/README.md`。

- **新文档**：[`docs/RELEASE-AOT.md`](docs/RELEASE-AOT.md)（GitHub macOS AOT + 本地合并）、
  [`docs/LIQUID-GLASS-SWITCH.md`](docs/LIQUID-GLASS-SWITCH.md)（26-switch-glass 移植）、
  [`docs/DEVICE-VERIFICATION.md`](docs/DEVICE-VERIFICATION.md)（两轮验证）。旧 debug 验收包与截图仍保留但已过时。
- 实机 note：平板和手机都把系统字体设成了手写体；应用文字跟随系统字体。
- 实机注意：设备把系统字体设成了手写体，所以实拍字形是手写；应用文字跟随系统字体。预览的 HarmonyOS Sans 只是预览。

## 先看这个

| 产物 | 路径 |
|---|---|
| **UI 总览（一张图看完 8 屏）** | [`design/renders/DSHOS-UI-Overview.png`](design/renders/DSHOS-UI-Overview.png) |
| 交互预览（4 屏、浅/深、光感强度、减少动效） | [`design/preview/index.html`](design/preview/index.html) |
| 预览说明与自测 | [`design/preview/README.md`](design/preview/README.md) |
| 设计提案（待确认） | [`docs/DESIGN-PROPOSAL.md`](docs/DESIGN-PROPOSAL.md) |
| 代码 / HAP 审计 | [`docs/AUDIT.md`](docs/AUDIT.md) |
| 华为开发者手册证据（28 条官方来源） | [`docs/HARMONYOS-DESIGN-EVIDENCE.md`](docs/HARMONYOS-DESIGN-EVIDENCE.md) |
| 夏夏动效库选型（29 / 27 / 33 / 26 / 23，MIT） | [`docs/MOTION-SELECTION.md`](docs/MOTION-SELECTION.md) |
| 2.3.0 Flutter 代码落点 | [`docs/UI-IMPLEMENTATION-MAP.md`](docs/UI-IMPLEMENTATION-MAP.md) |

单屏 PNG 在 `design/renders/`：`01-chat-light`、`02-chat-dark`、`03-drawer-light`、`04-drawer-dark`、`05-settings-light`、`06-settings-dark`、`07-update-light`、`08-update-dark`（430 × 932）。

## 打开预览

推荐通过本地 HTTP 打开（字体、跨文件资源才稳定）：

```powershell
# 已在本机启动的预览地址（若还在运行）
#   http://127.0.0.1:8765/index.html      ← 单屏 + 控制面板
#   http://127.0.0.1:8766/preview/index.html
#   http://127.0.0.1:8766/preview/board.html

# 自己启动：从 DSHOS\design 作为网站根目录
C:\Python314\python.exe -m http.server 8766 --bind 127.0.0.1 `
  --directory "D:\deepseck\work\hw\build\upstream-2.3.0\DSHOS\design"
```

也可直接打开 `design\renders\DSHOS-UI-Overview.png` 看静态总览（不依赖服务器；原字体在文件直接双击时可能被浏览器降级为系统字体）。

### 交互预览能做什么

- 左侧「预览画面」：对话首页 / 会话抽屉 / 设置 / 运行环境更新；键盘 `1–4` 也可以切。
- 外观：浅色晨雾 / 深色深海（`T` 也可以切）。
- 光感强度：弱 / 均衡 / 强（应用内预览，不是系统档位）。
- 减少动效：停住极光、流光、弹性、液面波动。
- 在手机内：菜单 → 抽屉；设置 ← → 对话；设置里的分段 / 开关 / 减少动效可点；发送键按住有回弹 + 触点光斑；更新页的液面 canvas 会动。
- 没做的：输入不发送真实消息；“模型 / 全部功能 / 连接电脑”等是带 toast 演示的占位。

## 关键设计决定（先看短的）

- **晨雾极光**：底色 `#EAF2FF → #F3F1FF → #EAF9FD`，三团慢速极光 + 玻璃高光；深色是 `#071323` 的“深海”。
- **材质**：顶部悬浮 `ULTRA_THIN`（14px）→ 底部输入条 `THIN`（20px）→ 抽屉 `THICK`（34px）→ 大弹层 `ULTRA_THICK`（48px，待做）；**每屏常驻模糊 ≤ 2 处**，卡片只用半透明着色、不再叠模糊。对齐华为“沉浸光感是稀缺资源”。
- **液态玻璃**：1px 上沿高光 + 斜向镜面反光 + 半透明蓝色渐层描边 + 深色模式独立 tint；不是一键加 blur 的大白卡。
- **液态进度**：更新页中央玻璃球里双层正弦波 + 确定性气泡 + 高光罩，53% 读数 = 53% 液位。
- **动效**：取夏夏动效库 29 / 27 / 33 / 26 / 23 的机制（MIT，见 `docs/MOTION-SELECTION.md`），只做 Flutter 可承受的转译；全部可被 `reduce-motion` 关闭。
- **诚实标注**：预览是 HTML/CSS 概念稿，不是安装包截图，未调用 HarmonyOS `systemMaterial` / `HdsTabs`。Flutter 不能直接调 ArkUI 材质，所以写入软件时按 `HARMONYOS-DESIGN-EVIDENCE.md` 的「档 B：Flutter 自绘」；若真做原生 HdsTabs 只限明确标注的宿主 chrome（真机 spike 后）。

## 下一步（等您确认）

按 `docs/DESIGN-PROPOSAL.md` 第 8 节的 3 个问题确认后，才按 `docs/UI-IMPLEMENTATION-MAP.md` 的 P0 范围改 UI：

1. 主题 token / GlassSurface 微调（不动既有玻璃库结构，保护 golden 测试）。
2. 品牌显示名 → DSHOS（`app_name` / `EntryAbility_label` / `app_info.dart`），**保留包名 `com.ztiehan.dshapp` 与现有调试签名**。
3. 主界面、设置、更新页的 DSHOS 液态玻璃样式；光感强度/减少动效/字体大小三项应用内设置。
4. 解决构建链阻塞（Dart 3.13.3 < 要求的 ^3.13.4；缺原生库），再谈“写入并重装”。

## 工作区位置

- 本目录：`D:\deepseck\work\hw\build\upstream-2.3.0\DSHOS\`
- 原 2.3.0 源码（解压）：`..\src\dsh-Go-2.3.0\dsh-Go-2.3.0\`（上游 `v2.3.0` tag，`pubspec 2.3.0+1`；不含 v7 产物补丁）
- 当前包：`..\dsh-go-2.3.0-ohos-allfix-signed.hap`（v7 签名，169,873,918 B，未改动；哈希见 `docs/AUDIT.md`）
- 参考补丁：`D:\deepseck\work\hw\publish\dsh-go-ohos-v4`（v7.0，源码树为 1.6.1）
- 预览渲染：Playwright / Edge（1680×2450 总览，430×932 ×8）；字体取自本机 DevEco 预览器与上游 HarmonyOS Sans SC 字体包（仅预览，未注入安装包）。

## 许可与署名

原始 dsh-Go 与衍生代码按 **AGPL-3.0**（见原工作区 `LICENSE`）。华为开发者手册内容引用仅作依据；`HarmonyOS Sans SC` 字体来源为 HarmonyOS 预览器资源，正式打包前需按华为字体许可复核。动效参考 **夏夏的AI灵感 · MIT**（`29-button-glass`、`27-progress-liquid`、`33-slider-lens`、`26-switch-glass`、`23-card-pricing`）。DSHOS 为独立社区重建项目，与 DeepSeek、dsh-Go 作者无从属或背书关系。
- **2026-12-27 20:47 v5 光污染修复**：v4 调薄后顶栏玻璃出现彩虹条带；经对照验证为 OHOS `BackdropFilter` 玻璃采样（不是 glow/saturation）。最终 **DshSurfaces 全档位 blurSigma=0**（GlassSurface 全部不再 BackdropFilter），chrome .44、pill .30、card .38；sheet 改厚 .90（对齐 ULTRA_THICK，无模糊不重影）。实拍 `45-v5-clean-home.png` / `46-v5-clean-drawer.png` / `47-v5-clean-settings.png`，详见 `docs/V5-NO-LIGHT-POLLUTION.md`。
