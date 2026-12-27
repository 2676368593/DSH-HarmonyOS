# v4 · 沉浸光感透明度（按官方材质档位）

参考（2026-12-27 查阅）：
- 沉浸光感简介：`harmonyos-guides/arkts-immersive-light-sense-overview`
- 沉浸光感设计指南：`design-guides/immersivelight-0000002612101053`
- 半模态面板：`design-guides/bindsheet-0000001956852753`

## 官方依据

- 五档系统材质：ULTRA_THIN（超薄，强透明，顶部悬浮/浮动工具栏）、THIN（薄，搜索框等）、REGULAR（常规，卡片）、THICK（菜单）、ULTRA_THICK（弹窗/半模态）。
- 「半模态内复杂卡片容器，建议背景不透明度低于 60%」。
- 官方材质由滤镜、折射、高光、阴影多层叠加；本应用是 Flutter 自绘界面，不能用 ArkUI `systemMaterial`，所以用 **透明度 + 渐变 + 高光边** 近似官方层级。

## v4 数值（Flutter `lib/themes/surfaces.dart`）

| 层级 | 对应官方档位 | light fill v3 → v4 | dark fill v3 → v4 |
|---|---:|---:|---:|
| chrome（顶栏/顶按钮） | ULTRA_THIN | 0.70 → **0.44** | 0.72 → **0.46** |
| sheet（底部面板） | THIN | 0.82 → **0.58** | 0.86 → **0.60** |
| card（列表卡片） | REGULAR，<60% | 0.50 → **0.38** | 0.055 → **0.055** |
| pill（小胶囊） | ULTRA_THIN | 0.38 → **0.30** | 0.075 → **0.060** |

- 保留 v3 的「card/pill 不启用 BackdropFilter」：滚动不会出现光条；chrome/sheet 的少量真模糊保留。
- `fallbackFill` 未调：系统高对比度 / reduce glass 时仍用高不透明度保证可读。
- 实拍：`design/renders/43-v4-glass-settings.png`、`44-v4-glass-home.png`（DevEco Run 的 debug 安装，TGR-W10，20:09）。
- 未重新编 release HAP（本次为 DevEco 调试编译）；release 仍是 6c21a649…e696 那版。
