# DSHOS · 晨雾流光

从 `dsh-go 2.3.0` 出发，重命名为 **DSHOS** 并重做一套参考 HarmonyOS 沉浸光感（Immersive Light）规范的晨雾玻璃界面。基于 Flutter / HarmonyOS（API 26，arm64-v8a）。

> DSHOS 是独立社区重建项目，与 DeepSeek、dsh-Go 作者无从属或背书关系。衍生代码按 AGPL-3.0 发布；第三方组件与动效署名见 [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md)。

## 最新版本 1.1.0 · 软塑果冻改版

- **新应用图标**：DAHOS 软塑 3D 果冻图标（天空蓝→薄荷、奶油白字标、鲸形 ∞、气泡），用于桌面、抽屉、关于页与启动画面。
- **新启动动画**：由 OpenMotion 工程导出的 9:16 启动片（1080×1920、30 fps、5.8 s、无声）——第 0 帧即蓝花，慢半圈柔转 → 鲸形 ∞ 破心 → 吹起成新图标 → DAHOS + “向深处，见无限。”。
  - OHOS 增强启动页（`startWindow` 全屏海报）+ `FlutterPage` 首帧海报 + ArkUI 原生 `Video` 立即开播：窗口一出现就是蓝花，不等 Flutter 引擎、不闪白。
- **全应用 UI 图标**：迁移到 `DshIcon` 玻璃糖霜渲染器（圆润描边 + 渐变 + 顶缘高光 + 轻接触影），覆盖全部 `Icon(` 调用。
- **全部开关**：换成 `JellySwitch` 半透明薄荷蓝玻璃果冻胶囊（乳白珍珠珠、轻微弹簧；无文字、无 LIQUID、无条纹/极光/色散），含 `SwitchListTile` 场景。
- **保留通透玻璃**：`DshSurfaces` 的晨雾玻璃透明度与去 BackdropFilter 修复不变；设置图标底托与开关改为能透出背景的半透明材质。
- **版本**：`versionName=1.1.0`、`versionCode=1100002`。发布资产只提供 **unsigned** 安装包与校验和；**不发布 signed 安装包**。

### 实拍与素材

| 内容 | 路径 |
|---|---|
| 启动首帧（蓝花） | [53-skeuo-launch-poster-flower.jpeg](design/renders/53-skeuo-launch-poster-flower.jpeg) |
| 花柔转 / ∞ 诞生 | [54-skeuo-launch-flower-turn.jpeg](design/renders/54-skeuo-launch-flower-turn.jpeg)、[55-skeuo-launch-infinity-birth.jpeg](design/renders/55-skeuo-launch-infinity-birth.jpeg) |
| 图标成形 / 落版 | [57-skeuo-launch-icon-reveal.jpeg](design/renders/57-skeuo-launch-icon-reveal.jpeg)、[58-skeuo-launch-endcard.jpeg](design/renders/58-skeuo-launch-endcard.jpeg) |
| 玻璃开关 / 设置 | [59-skeuo-settings-glass-switch.jpeg](design/renders/59-skeuo-settings-glass-switch.jpeg)、[61-skeuo-settings-hub-glass.jpeg](design/renders/61-skeuo-settings-hub-glass.jpeg) |
| 启动片联系表 | [contact_sheet.jpg](design/skeuomorphic/contact_sheet.jpg) |
| 改版说明 | [docs/SKEUOMORPHIC-REDESIGN.md](docs/SKEUOMORPHIC-REDESIGN.md) |

## 仓库结构

| 目录 | 内容 |
|---|---|
| `app/` | Flutter 应用与 HarmonyOS 宿主（`lib/`、`assets/`、`ohos/`、`shaders/`、`tool/`） |
| `packages/` | 本地 Dart/Flutter 包（客户端、远程、酒馆、SSH 等） |
| `runtime/` | 本机运行环境 runtime 与补丁 |
| `tooling/` | 构建、OHOS 设备工具与隐私门禁脚本 |
| `design/` | UI 预览稿、实拍与品牌素材 |
| `docs/` | 设计依据、验证记录与发布说明 |
| `.github/workflows/` | OHOS arm64 AOT 编译（macOS runner，不需要仓库 Secrets） |

## 构建与发布

- AOT：在本仓库 `main` 上运行 `OHOS compile` / `OHOS compile m15` workflow（`workflow_dispatch` 或 `app/**` 变更触发），上传 `arm64-v8a/app.so` 与 `flutter_assets/` artifact。
- 本地：用 DevEco Studio / hvigor 组装 debug HAP，再以 macOS AOT 产物合并并替换 release 库，写出 `debug=false`、`buildMode=release` 的 **unsigned** HAP；校验 `module.json`、`pack.info` 与 `libapp.so`。
- 签名只在本地用开发证书完成真机验证；**签名包不得进入仓库或 Release**。
- **每次 push / 发布前必须通过隐私门禁**（`python tooling/ohos/privacy_release_check.py`，并阅读 [docs/RELEASE-PRIVACY.md](docs/RELEASE-PRIVACY.md)）：不得含密码、Token、API Key、私钥/密钥库、签名材料、真实局域网 IP/设备序列号/账号标识、个人本机绝对路径等；上游测试中的假密钥仅限测试目录并需明确为 fixture。

## 其他设计记录

- [docs/HARMONYOS-DESIGN-EVIDENCE.md](docs/HARMONYOS-DESIGN-EVIDENCE.md)：华为开发者手册依据与 Flutter 映射边界
- [docs/V5-NO-LIGHT-POLLUTION.md](docs/V5-NO-LIGHT-POLLUTION.md)：去掉 BackdropFilter 彩虹条带
- [docs/BUILTIN-LAUNCH.md](docs/BUILTIN-LAUNCH.md)：启动片历史（旧液态玻璃片已由 1.1.0 果冻片取代）
- [docs/RELEASE-AOT.md](docs/RELEASE-AOT.md)：AOT 与 release 合并流程
