# DSHOS 1.1.0 · DAHOS 软塑果冻改版

发布日期：2027-01-02

## 本版内容

- **新应用图标**：DAHOS 软塑 3D 果冻图标（天空蓝→薄荷、奶油充气字标、鲸形 ∞、气泡）；用于桌面、启动窗、抽屉、关于页、引导与二维码。
- **新启动动画**：由 OpenMotion 工程制作并导出的 9:16 启动片（1080×1920、30 fps、5.800 s、H.264、无音轨）。
  - 第 0 帧即蓝花；花慢半圈柔转 → 鲸形 ∞ 破心 → 吹起成新图标 → DAHOS +「向深处，见无限。」
  - HarmonyOS 增强启动页（全屏首帧海报）+ FlutterPage 首帧海报 + ArkUI 原生 Video 立即开播，消除旧版的浅色图标页、引擎白屏与长时间停在花上的问题。
- **全应用 UI 图标**：迁移到 `DshIcon` 玻璃糖霜渲染器（圆润描边、渐变、顶缘高光、轻影；覆盖全部图标字体调用）。
- **全部开关**：迁移到 `JellySwitch` 半透明薄荷蓝玻璃果冻胶囊（珍珠滑块、轻微弹簧；无文字、无 LIQUID、无条纹/极光/色散），含列表开关场景。
- **通透玻璃**：保留晨雾玻璃透明度与去 BackdropFilter 修复；图标、图标底托与开关改为可透出背景的半透明材质。
- **隐私门禁**：新增 `AGENTS.md`、`docs/RELEASE-PRIVACY.md`、`tooling/ohos/privacy_release_check.py`；每次 push / 发布前检查密码、Token、私钥、签名材料、内网 IP、本机路径等。

## 版本与产物

| 项 | 值 |
|---|---|
| bundleName | `com.ztiehan.dshapp` |
| versionName | **1.1.0** |
| versionCode | **1100002** |
| 包类型 | **unsigned release HAP**（`debug=false`、`buildMode=release`，无签名块，不发布 signed 包） |
| 大小 | **192,410,234 字节** |
| SHA-256 | `BD5EAC6BF50A95F6E88AB8E55A3448621620DC7F7337F391C0B699DD026654AC` |
| AOT | macOS runner run `53278307954`（成功），源码提交 `4d72e7a8d9d86016b5059cf87e6fbf0c9a8a1bc9` |
| `libs/arm64-v8a/libapp.so` SHA-256 | `C5F997FB575D25F0A1A53DBB6389B334F4CCE4CBBF95E63A1007AFE41461B40A` |

校验（Linux/macOS）：`sha256sum -c SHA256SUMS-1.1.0.txt`；Windows PowerShell：`Get-FileHash .\dshos-1.1.0-release-unsigned.hap -Algorithm SHA256`。

## 验证

- `dart analyze lib` → No issues found；DevEco/hvigor 调试基包 BUILD SUCCESSFUL。
- 新版调试包已在 HarmonyOS API 26 手机实测：图标、启动片、DshIcon 玻璃图标、JellySwitch 玻璃开关、设置/主题页实拍（仓库 `design/renders/52…59,61`）。
- 1.1.0 release unsigned 包：zip 完整、480 个条目、无 x86_64、无 debug kernel、`libapp.so` 与 AOT artifact 逐字节一致、manifest 与 pack.info 版本/模式正确、含新启动视频与新图标资源、无签名材料。手机在发布时离线，release 包的真机安装待设备重新连接后复测。
- Windows 上未运行 Flutter widget 测试（flutter_tester 与 SDK kernel hash 不匹配）；相关旧断言未全量重跑。

## 获取与安装

- 仅提供 [dshos-1.1.0-release-unsigned.hap](https://github.com/2676368593/DSH-HarmonyOS/releases/download/v1.1.0/dshos-1.1.0-release-unsigned.hap) 与 `SHA256SUMS-1.1.0.txt`。
- 未签名包不能直接安装：请使用你自己的开发证书/profile 在本地签名后再安装；本仓库不发布任何已签名安装包、证书或密钥。
- 旧版本 v1.0.0 的 Release 保持不变。

## 许可与隐私

- 衍生代码按 AGPL-3.0；第三方组件与动效署名见仓库 `THIRD_PARTY_NOTICES.md`。
- 本版发布前已通过仓库隐私门禁：未发现真实密码、API Key、Token、私钥/密钥库或签名材料；测试目录中仅保留上游公开的假值/SSH 夹具。发布资产只含本说明、校验和与 unsigned HAP。
