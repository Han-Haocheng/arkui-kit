# HARMONY —— 逐项能力说明

demo 页第 4 节 HARMONY（源码 `demo/HarmonyShowcase.ets`）展示 8 项 ArkUI/鸿蒙系统能力，目的是标出「系统已有、不要重复自研」的边界。
它不是组件层：不进入 `atoms/molecules/organisms`，也不参与依赖方向守卫；由 demo 页直接引用。

| # | 能力 | 对应系统组件/接口 | 与自研组件的取舍 |
|---|---|---|---|
| 1 | 系统符号 | `SymbolGlyph` + `symbolEffect`（Bounce/Pulse/Replace） | 自研 `KitIcon` 只是 SymbolGlyph 的尺寸/色调包装 + 文本字形兜底；动效直接用系统 API，不自研 |
| 2 | 底部面板 | `bindSheet` + `SheetOptions`（`height/dragBar/title`） | 自研 `KitBottomSheet` 是固定高度、固定内容槽的轻量实现；需要拖拽档位、系统转场、规避键盘时用 bindSheet |
| 3 | 全屏覆盖 | `bindContentCover` + `ContentCoverOptions` | 自研 `KitDialog` 只做居中面板；全屏页面/转场/返回键交给 bindContentCover |
| 4 | 上下文菜单 | `bindMenu` + `MenuElement[]` / `MenuOptions` | 自研没有菜单组件；菜单的锚点定位、无障碍、键盘导航由系统承担 |
| 5 | 页面跳转 | `Navigation` + `NavDestination` + `NavPathStack` | 自研组件不含路由；导航、返回栈、页面生命周期一律用系统 Navigation |
| 6 | 分段控件 | `CapsuleSegmentButtonV2` + `SegmentButtonV2Items`（API 12+ 的 advanced 组件） | 自研 `KitSegmentedControl` 是纯 MD3 视觉、几十行实现；需要无障碍语义/指示器动画/多选时用 SegmentButtonV2 |
| 7 | 下拉刷新 | `Refresh` + `onRefreshing` | 自研 `KitSpinner` 只负责展示；手势、判定阈值、指示器归 Refresh |
| 8 | 长列表 | `LazyForEach` + `IDataSource`（`totalCount/getData/registerDataChangeListener`） | `ForEach` 适合几十项静态数据；上百项或需要按需创建时用 LazyForEach + IDataSource |

## 使用注意

- 这些能力都依赖系统版本（`bindSheet`/`bindContentCover` 自 API 11，`SegmentButtonV2` 自 API 12、来自 `@kit.ArkUI`）。低版本工程要按 `canIUse` 或条件渲染降级。
- 与自研组件的对比不是「二选一」：自研保留 MD3 视觉一致性（token 取色），系统组件保留交互与无障碍语义；按场景挑一个，不要两套混在同一个控件里。
- 本节的样式仍走 `AppTheme`（颜色/间距/圆角），系统组件只做能力演示，不改变分层与依赖方向。

## 沉浸光感（Immersive Material）

来源：官方「开启沉浸光感」（HarmonyOS 7 / API 26）+ SDK 26.0.0 声明文件（`@ohos.arkui.uiMaterial.d.ts`、`component/{navigation,tabs,action_sheet,alert_dialog,promptAction}.d.ts`）。

### 两部分能力

1. **沉浸式系统材质**：`uiMaterial.ImmersiveMaterial`（ULTRA_THIN…ULTRA_THICK 五档）经 `systemMaterial()` 或组件 options 的 `systemMaterial` 字段挂到组件上，由系统在组件背后做实时模糊/透明合成。
2. **沉浸式空间动效**：光感随按压/滚动产生的空间位移反馈，由系统在支持材质的组件上自动叠加，不自研。

### 应用级开关（metadata）

entry 模块 `module.json5` 的 `module.metadata` 加：

```json5
"metadata": [
  { "name": "ohos.arkui.UIMaterial.state", "value": "enable" }
]
```

取值三档 `default` / `enable` / `disable`（仅 entry module 生效）。页面用 `uiMaterial.getMaterialInfo().state` 读回 `MaterialState`（DEFAULT / ENABLE / DISABLE），`getGlobalMaterialLevel()` 读全局厚度档，`isImmersiveMaterialSupported()` 判设备能力。本 demo 实测：`state=ENABLE  level=0  supported=true`。

### 组件级接入（三种写法）

| 写法 | 例子 | 说明 |
|---|---|---|
| 通用属性 | `Slider().systemMaterial(mat)`、`Toggle().systemMaterial(mat)`、`Select().systemMaterial(mat)` | 只对支持材质的组件生效 |
| options 字段 | `bindSheet(isShow, builder, { systemMaterial: mat })`、`AlertDialogParamWithButtons.systemMaterial`、`ShowToastOptions.systemMaterial` | 弹窗类材质入口 |
| 组件专属 | `Navigation.title(value, { systemMaterial: mat })`、`FloatingTabBarStyle.systemMaterial` | 标题栏/浮动 TabBar 专属入口，不要与通用属性混用 |

**优先级**：组件级覆盖应用级（组件设 `Material.empty` 即关掉该组件材质），反向不成立。

### 生效区域限制（关键）

官方约束：除指定弹窗类、Slider、Toggle、Select 外，其他组件的沉浸光感**仅在 Navigation/NavDestination 标题栏，或横向 Tabs 中 `barPosition = BarPosition.End` 的底部 TabBar 内生效**；页面正文设置 `systemMaterial` **不生效**。因此 demo 正文那三张 MATERIAL 卡只是「背景透明露出渐变」，不能当作材质生效证据。

### `Material.empty` 与 `undefined`

- `uiMaterial.Material.empty`：显式关闭该组件材质。
- `undefined`：不设置，恢复默认（跟随应用级开关/组件默认）。
两者区别是「关掉」与「交回默认」，不是自动选档。

### 本轮实测（判别性取数）

方法：材质区域下方铺 16vp 高对比黑白条纹，同一 ROI 分别截「真实材质 / Material.empty / undefined」三态，算 ROI 内 Sobel 边缘幅度均值（`magick -colorspace Gray -morphology Convolve Sobel -format %[fx:mean]`）。材质生效时条纹被模糊，边缘均值应显著下降。

| 区域 | ROI | 真实材质 | Material.empty | undefined | 差异 |
|---|---|---|---|---|---|
| Navigation 标题栏 | 1132×220+112+1180 | 0.00388246 | 0.00388246 | 0.00388246 | 0.00%（未生效） |
| 底部 TabBar（BarPosition.End） | 1190×240+60+1740 | 0.00224773 | 0.00224773 | 0.00224773 | 0.00%（未生效） |

**结论：本 demo 这两处接入未产生可测量材质效果（判定未生效）**。原因很可能是接入点不对：`Navigation.title` 的 options 与 `FloatingTabBarStyle` 才是专属入口，把通用属性挂在 `Tabs` 上不会作用到 TabBar。按专属入口重做并拿到「enable 态边缘均值显著低于 empty 态」的数字之前，不得声称材质生效。

### 功耗提示

材质模糊与合成走 GPU，大量材质组件（尤其滚动列表上的标题栏/TabBar）会显著抬高 GPU 占用与功耗；只在实际需要视觉层次的区域开启。
