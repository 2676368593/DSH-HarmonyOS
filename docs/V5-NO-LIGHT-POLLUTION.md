# v5 · 光污染修复（顶栏彩虹条带）

## 现象

v4 把 chrome 的 `fill` 从 .70 降到 .44 后，首页左上角「≡」圆钮和「新对话」胶囊出现了
一条青→粉→黄的水平彩虹条带；全屏看位于玻璃形状的中段（用户截图 289×190）。
此前设置卡片滚动的「青→紫光线」也是同一类。

## 根因验证

1. v4 时 chrome/sheet 的 `GlassStyle` 有 `blurSigma 16/20 + saturation 1.3/1.4`：
   `_filterFor` 用 `ImageFilterConfig.compose(outer: ColorFilter.matrix(saturate), inner: blur)`。
2. **对照试验 A**：恢复 chrome/sheet 模糊但去掉 saturation（只留纯 blur）→ 条带仍在（`_blur-only-crop.png`）。
3. **对照试验 B**：把 `DshSurfaces` 的 **所有 `blurSigma` 设为 0** → 首页顶栏条带消失（`_clean1.png`），
   设置卡片此前也已证明无光条。→ 根因是 OHOS/Skia 的 `BackdropFilter` 玻璃形状采样，不是渐变/glow/控件颜色。

## 最终方案（v5）

- **`DshSurfaces.light/dark` 的 chrome/sheet/card/pill 全部 `blurSigma = 0`**；
  即 `GlassSurface` 不再创建任何 `BackdropFilter`（159 处 GlassSurface 一起受益，不是逐页糊补丁）。
- chrome .44 / pill .30：仍是 ULTRA_THIN 的轻透薄片（无模糊，背景是纯渐变所以不糊字）。
- **sheet（抽屉/底部面板）改回厚材质：light .90 / dark .92**（对齐官方 ULTRA_THICK，因为抽屉是大面积覆盖层；
  无模糊时 .58 会让底下的正文透出来重影）。
- card .38 保留（<60% 规则）；`glow` .50/.44 保留；`fallbackFill` 未动。
- 其他直接 `BackdropFilter`（语音通话、分享卡、companion_log 等特殊页）不在本轮首页/设置/抽屉主线，
  本轮未逐页重做；若这些页出现同类条带，按同样原则停用其 blur。

## 实测（TGR-W10，DevEco Run，debug 安装）

- `updateTime` 20:46:34，进程正常；截图 `45-v5-clean-home.png`（顶部无彩虹条带）、
  `46-v5-clean-drawer.png`（抽屉可读）、`47-v5-clean-settings.png`（设置页正常）。
- release HAP 未重编（还是 6c21a649…e696 那版）；本轮是 DevEco debug。
