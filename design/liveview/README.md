# DSHOS · 实况窗（Live View Kit）接入方案 / 申请附件

> 用途：AppGallery Connect 实况窗服务权益 / 正式权限申请的场景方案附件。
> 场景类型：**进度类型场景**（运行环境更新 · 下载 / 校验 / 安装）。
> 本页是**接入方案设计稿**，不是设备现网截图；申请正式权限前仍需按官方流程完成联调、验收与自检。

## 文件

| 文件 | 说明 |
|---|---|
| `index.html` | 可交互的设计板（源文件）· 1920×1200 画布 |
| `../renders/42-liveview-application-sheet.png` | 渲染结果 · 1920×1200 · 1.32 MB（≤ 3 MB 要求） |
| `../renders/42-liveview-application-sheet.jpg` | 压缩版 · 280 KB · 用于 AGC 上传（3 MB 限制内） |
| `home-screen.png` | 桌面背景（DSHOS v3 release 实拍，用于桌面/卡片态合成） |
| `dshos-icon.png` | DSHOS v2 鲸形 ∞ 图标（实况窗左上角来源图标） |

## 设计板内容

1. **01 桌面 · 胶囊态**：DSHOS 桌面状态栏居中的黑色胶囊，`运行环境更新 / 进度条 / 68%`。
2. **02 桌面 · 悬浮卡片**：点击胶囊后展开的进度可视化卡片：固定区（DSHOS 图标、主/副文本、取消按钮）、扩展区（准备→下载→校验→安装 4 节点进度）。
3. **03 通知中心 · 卡片态**：通知中心顶部全量卡片，同一任务同一进度。
4. **04 锁屏 · 胶囊态**：锁屏时钟下的胶囊态进度。
5. **状态节点**：01 准备更新 0% → 02 正在下载组件 68% → 03 正在校验组件 92% → 04 正在安装更新 100% → 05 运行环境已更新（完成）。
6. **展示时机 / 特殊场景 / 申请前自检**：按官方《申请实况窗正式权限》自验项列出。

## 可直接粘贴到 AGC 的申请文案

**接入场景：** DSHOS 运行环境更新 —— 进度类型场景

**场景描述：** 用户在 DSHOS 内主动点击「更新运行环境」后，应用通过实况窗持续展示本机运行环境的更新进度，包含准备、下载、校验、安装与完成状态。用户在桌面、通知中心、锁屏都可以看到当前进度与状态；更新完成、失败或用户取消后实况窗立即结束。

**展示时机：** 用户在 DSHOS 内主动点击「更新运行环境」后立即创建；下载、校验、安装节点切换时同步更新；完成态最多展示 5 秒后自动结束（不超过 8 小时）。用户取消或更新失败时立即结束。

**展示节点：** 准备更新（0%）→ 正在下载组件（68%）→ 正在校验组件（92%）→ 正在安装更新（100%）→ 运行环境已更新（完成）。

**主要特殊场景：**
- 用户取消 → 立即结束实况窗，不再保留；
- 网络中断 → 显示等待网络提示，恢复后继续更新；超时结束；
- 退后台 / 锁屏 → 保持展示，回到应用后与页内进度一致；
- 失败 → 展示失败文案并在提示后结束；重新开始视为新任务，创建新实况窗；
- 同一实时任务仅对应一个实况窗；不使用营销、广告内容，不展示隐私信息。

**申请前自检（把 [ ] 换成 [√]）：**
- [ ] 确认上传的截图满足实况窗设计规范要求。
- [ ] 每个创建的实况窗活动均已添加结束事件。
- [ ] 确认实况窗与应用内任务进度与信息一致。
- [ ] 确认同一实时任务不存在多个实况窗。
- [ ] 确认已考虑并提供主要特殊场景的方案。
- [ ] 已经完成实况窗场景测试，满足上线要求。
- [ ] 认可实况窗的管理规范，若出现不符合设计规范或者违背场景准入要求，同意华为对相关场景权限进行收回。

## 官方依据（2026-12-27 查阅）

- [沉浸光感简介](https://developer.huawei.com/consumer/cn/doc/harmonyos-guides/arkts-immersive-light-sense-overview)：材质五档 ULTRA_THIN / THIN / REGULAR / THICK / ULTRA_THICK。
- [沉浸光感设计指南](https://developer.huawei.com/consumer/cn/doc/design-guides/immersivelight-0000002612101053)：顶部悬浮 ULTRA_THIN、底部悬浮 THIN、常规卡片 REGULAR、弹出 THICK、半模态 ULTRA_THICK。
- [半模态面板](https://developer.huawei.com/consumer/cn/doc/design-guides/bindsheet-0000001956852753)：半模态内复杂卡片容器背景不透明度建议低于 60%。
- [实况窗设计规范](https://developer.huawei.com/consumer/cn/doc/harmonyos-guides/liveview-design-formula)
- [实况窗设计指南（模板）](https://developer.huawei.com/consumer/cn/doc/design-guides/system-features-live-view-0000001955186861)
- [开通实况窗服务权益](https://developer.huawei.com/consumer/cn/doc/harmonyos-guides/liveview-rights)
- [申请实况窗正式权限](https://developer.huawei.com/consumer/cn/doc/harmonyos-guides/liveview-formal-authority)

## 重新渲染

```powershell
# 在 DS HOS/design 目录下启动静态服务后访问 /liveview/index.html
python -m http.server 8137 --bind 127.0.0.1
```

页面依赖只有本目录的 `home-screen.png` / `dshos-icon.png`，无外链资源。
