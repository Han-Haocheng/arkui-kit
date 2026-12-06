---
upstream: harmonyos-next@api26（@ohos.arkui.uiMaterial 系统材质）
source_url: https://developer.huawei.com/consumer/cn/doc/harmonyos-guides/arkts-immersive-light-sense-constraints
fetched: 2026-12-04
---

# 沉浸光感的官方约束（鸿蒙 NEXT，系统材质 API 26.0.0）

本页只记**官方原文里不会自己变的约束**：生效区域、开启条件、注入点限制、设备能力分档。
本仓哪些组件承载了材质、哪些登记为空，属于本仓现状，用 `node scripts/facts-report.mjs --json` 现算，不写在这里。

四条主源（取证件均为华为开发者官网，2026-12-04 抓取）：

| 主题 | 页面 |
|---|---|
| 生效区域与功耗约束 | `arkts-immersive-light-sense-constraints` |
| 开启方式（应用级 / 组件级 / 默认开启） | `arkts-immersive-light-sense-enable` |
| 逐组件适配要点 | `arkts-immersive-light-sense-component-adaptation` |
| 枚举与能力探测 | `arkts-apis-uimaterial` |

完整 URL 形如 `https://developer.huawei.com/consumer/cn/doc/harmonyos-guides/<页面名>` 与 `.../doc/harmonyos-references/<页面名>`。

## 1. 生效区域只有三类

> 沉浸光感开启后，
> · 指定弹窗类组件（AlertDialog、ActionSheet、CustomDialog、CalendarPickerDialog、DatePickerDialog、TimePickerDialog、TextPickerDialog、SelectionMenu、AlphabetIndexer 弹窗、Text 设置 copyOption 后长按或双击触发的文本菜单）的沉浸光感效果可在**全页面**生效。
> · 指定弹窗类接口（PromptAction、ArkUI_NativeDialog、@ohos.promptAction、Popup 控制、Tips 控制、菜单控制、半模态转场）的沉浸光感效果可在**全页面**生效。
> · Slider、Toggle、Select 的沉浸光感效果可在**全页面**生效。
> · 其他组件仅在 Navigation/NavDestination 标题栏或横向 Tabs 中 barPosition 为 BarPosition.End 的底部 TabBar 中生效。**在其他区域中设置沉浸光感效果不生效。**

即：`全页面类（弹窗/接口/Slider·Toggle·Select）` + `仅导航位（其他组件）`；正文区不是合法生效位。

## 2. Tabs 三个条件（缺一不生效）

> 悬浮样式仅在 barOverlap 为 true、vertical 为 false、barPosition 为 BarPosition.End 时生效，**三个条件需同时满足，否则 systemMaterial 设置不生效**。

两条容易踩的补充（同一页面）：

- **应用级 ENABLE 不会让底部页签默认出材质**：处于 ENABLE 模式下底部页签不会默认开启沉浸光感；只有「设置 barFloatingStyle 并生效悬浮样式」后才默认开启，默认材质取值 `THIN`。
- 设置悬浮材质后不建议再设 `barBackgroundColor` / `barBackgroundBlurStyle`（会遮挡材质）；`TabContent` 不支持设置沉浸光感。

Navigation 标题栏对照：ENABLE 模式下默认开启、默认材质 `ULTRA_THIN`，生效范围是「返回键、非自定义 Menu」；`systemMaterial` 为 undefined 时，DEFAULT 无材质、ENABLE 生效系统默认材质。

## 3. 应用级开关：module.json5 的 metadata，只在 entry 生效

> 在 module.json5 中，将 metadata 参数的 name 字段配置为 "ohos.arkui.UIMaterial.state"，value 字段为 default 或 enable 时开启，字段为 disable 时关闭包括默认开启和组件级开启产生的沉浸光感效果。**该配置仅在 entry 类型的 module 中生效。**

另一条前置：开启沉浸光感要求 targetSdkVersion **不低于 26.0.0**；需要兼容低版本运行时按 ArkTS API 兼容性保护处理。

## 4. 组件级开启：Button 只在组件级

> 按钮仅支持通过组件级开启方式开启沉浸光感。应用级开启：当前组件不支持应用级开启。

> 本组件沉浸光感效果仅在 Navigation/NavDestination 标题栏或横向 Tabs 中 barPosition 为 BarPosition.End 的底部 TabBar 中生效。在其他区域中设置沉浸光感效果不生效。

反证同一页面里「应用级开启」清单：`MaterialState.ENABLE` 的默认开启清单是 弹窗类 / Toast / AlphabetIndexer / ChipGroup·Chip / Select / 菜单控制 / Toggle / SegmentButton / Slider / SelectionMenu / Navigation / NavDestination / Text(copyOption) / Tabs(barFloatingStyle)，**不含 Button**；Popup 与 Tips 也写明「当前组件不支持应用级开启」。

## 5. level（材质样式与材质等级）与退化行为

材质样式 `ImmersiveStyle`（5 档）：`ULTRA_THIN 0` / `THIN 1` / `REGULAR 2` / `THICK 3` / `ULTRA_THICK 4`。官方建议：悬浮按钮与轻量提示用 ULTRA_THIN·THIN，常规内容区与卡片用 REGULAR，需要强调层次或遮挡背景用 THICK·ULTRA_THICK。

材质等级 `MaterialLevel`（3 档，**由设备决定、不可设置**）：`EXQUISITE 0`（高算力）/ `GENTLE 1`（中算力）/ `SMOOTH 2`（低算力），通过 `uiMaterial.getGlobalMaterialLevel()` 获取。

退化行为（同 `arkts-apis-uimaterial` 的 ImmersiveMaterial 说明）：

- 设备是否支持由 `uiMaterial.isImmersiveMaterialSupported()` 判断：**不支持时「可设置但无效果」**，不会抛错。
- 高算力与中算力：材质效果由 `materialFilter` + `shadow` 实现；`systemMaterial` 生效后，已设的 `backgroundColor` 被恢复为透明、`borderWidth` 被恢复为无边框。
- 低算力：改用 `backgroundColor` / `borderColor` / `borderWidth` / `shadow` 实现材质观感；**低算力只有一种材质样式，`ImmersiveStyle` 枚举不生效**（常见问题页原文）。
- 系统设置里「沉浸光感」强弱会改变同一材质的效果；组件效果会按设备算力与系统设置自适应，开发者无需额外适配。

## 6. 这条约束如何落到本仓

裁决见 `docs/decisions/0003-immersive-material-support-matrix.md`（生效位口径）、
`docs/decisions/0005-immersive-material-is-global.md`（材质是**全局能力**，与风格正交）与
`docs/decisions/0006-material-auto-at-effective-positions.md`（**在生效位自动生效，组件不再有 `material` prop**）：
只在官方生效位出材质，组件侧没有可关的 prop。

截至 #53（2026-12-05）的承载位（角色由组件内固定，调用方不传参数）：

| 官方生效位 | 本仓组件 | 固定角色 | 载体 |
|---|---|---|---|
| 横向 Tabs 底部 TabBar（三条件） | `KitTabs` | `Thin` | `barFloatingStyle.systemMaterial` |
| 半模态转场 | `KitBottomSheet` | `Thick` | `bindSheet` + `SheetOptions.systemMaterial` |
| 半模态转场（侧边 `SheetType.SIDE`，仅模态档） | `KitDrawer` / `KitSideSheet` | `Thick` | `bindSheet` + `SheetOptions.systemMaterial` |
| 弹窗类（CustomDialog） | `KitDialog` | `UltraThick` | `@CustomDialog` + `CustomDialogControllerOptions.systemMaterial` |
| Slider / Toggle / Select | `KitSlider` / `KitSwitch` / 系统 `Select` | 系统决定 | 应用级开启后系统自动出材质，组件侧无 prop |

`KitDrawer` / `KitSideSheet` 只有模态档（`isModal:true`）走 `bindSheet(SheetType.SIDE)`；标准档（`isModal:false`）仍是常驻自绘面板——不是浮层，不在官方生效位、不出材质。

**没有任何组件提供 `material` prop**（`KitCard` / `KitTopBar` / `KitListItem` 与第 4 个空态分子（0.17.0 已移除）的 no-op prop 已在 #40 删除）。
真正的总关是 `AppMaterial.setEnabled(false)`：`resolve()` 返回 `uiMaterial.Material.empty`（显式关掉生效位上系统默认会的材质）；
`KitTabs` 例外，走「不设 `barFloatingStyle`」。
本仓哪些组件承载了材质、各自登记什么角色，仍以 `node scripts/facts-report.mjs --json` 的 `materialSupport.entries` 与
`packages/md3/kit/Index.ets` 的 `MATERIAL_SUPPORT` 现算值为准，不写死在本页。

## 7. 材质合成本身由系统渲染，库侧表达不到

`systemMaterial` 生效后，系统把已设的 `backgroundColor` 恢复为透明、`borderWidth` 恢复为无边框（见 §5 退化行为原文），
材质层（模糊、取色、边缘光效）**完全在系统侧合成**：`uiMaterial.ImmersiveMaterial` 只接受 `style` / `interactive` /
`applyShadow` / `colorInvert` / `lightEffect` 这些参数，没有暴露「模糊半径 / 分层色 / 混合模式」给应用。

因此 harmony-next 的「阴影→材质分层」在本库只能做到两件可表达的事：

1. **不画阴影**：`elevation.*.radius = 0`（见 `docs/facts/token-capability-fields.md` §4）；
2. **画 1vp 分割线**：`elevation.levelN.divider` 代替阴影表达层级（组件侧 `.border(...)`）。

材质层本身（模糊与光感）只在官方生效位由系统自动生效（§1、§6），本库不、也无法自绘；把它登记成「本库表达不到」而不是
假装用 `backgroundBlurStyle` 拼一个近似——官方 5 档 `ImmersiveStyle` 与 `backgroundBlurStyle` 的 3+3 档不是同一维度。
