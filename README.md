# DSH-HarmonyOS · DSHOS

DSHOS 是 DeepSeek Harness 的 HarmonyOS 版本：在 2.3.0 源码基础上完成的鸿蒙端重建与「晨雾流光」UI 改造。

- 包名：`com.ztiehan.dshapp`
- 版本：2.3.0
- 默认主题：**晨雾流光（Morning Mist）**
- 内置宠物：**坤坤**（同时保留 Deepy 小鲸鱼等）
- 已移除：鲸屿·专属 3D 小屋、社区模块
- 仓库：<https://github.com/2676368593/DSH-HarmonyOS>

## 本仓库内容

- `app/` — Flutter / HarmonyOS 源码（`lib/`、`assets/` 等）
- `packages/` — 依赖的 Dart packages
- `runtime/` — 内置 runtime 相关源码
- `tooling/ohos/` — HarmonyOS 构建工具
- `.github/workflows/ohos-compile.yml` — **macOS runner 的 release AOT 编译**（产出 `libapp.so`）

## macOS AOT 构建

在 GitHub Actions 中运行 **OHOS compile** 工作流（`workflow_dispatch` 或 push 到 `main`）。
它会在 `macos-latest` 上安装 oh-flutter、编译 `ohos_aot_bundle_release_ohos-arm64`，并把 `app/build/ohos-aot` 作为 artifact 上传。

## 许可

本仓库采用 [GNU Affero General Public License v3.0](./LICENSE)（AGPL-3.0）。源代码来自其上游开源项目，原有版权与许可声明保留在文件头、`LICENSE` 与 `THIRD_PARTY_NOTICES` 中。
