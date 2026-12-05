# 0009 官方组件优先：载体内层走官方，视觉层按 MD3 自绘补齐

> 方向由用户 2026-12-05 拍板：「在各层级用官方提供的组件替换自绘的……不希望存在太多自绘组件，尽量使用官方组件实现 MD3 风格」，随后追加「再查一下官方档案，尽量用官方组件的能力」。
> 本条把方向落成 **A / B / C 三档判据**、**10 个不可换组件的理由**与**波次安排**。它**不推翻** 0003 / 0005 / 0006 的材质口径——`docs/decisions/` 只增不改，那三条里「TopBar → Navigation 材质收益最大」这类过强表述若需修正，另开 PR 并回链本条（见文末「回链」）。

## 背景：三条硬事实给「用官方件」划了天花板

取证基线：SDK 26.0.0 的 `/opt/deveco-sdk/openharmony-sdk/26.0.0/ets/component/*.d.ts`（下文简称 **d.ts**，取证日期 2026-12-05，行号为 26.0.0 快照）；材质约束另见 `docs/facts/harmony-immersive-constraints.md`（2026-12-04 抓官方页）。

### 事实一：`contentModifier` 只替换内容树、不换外框，不能把 B 档抬成 A 档

`common.d.ts:16309` 的 `CommonConfiguration<T>` 只有两个字段：`enabled` 与 `contentModifier`；组件侧 Configuration 同样薄——`ButtonConfiguration`（`button.d.ts:210`）只有 `label` / `pressed` / `triggerClick`。
它替换的是**内容树**；**外框（背景 / 边框 / 圆角 / 阴影 / 状态层 / 焦点环）不在其中**。
支持它的组件共 13 个（按 d.ts 出现 `contentModifier` 计）：`button` / `checkbox` / `checkboxgroup` / `data_panel` / `gauge` / `loading_progress` / `progress` / `radio` / `rating` / `slider` / `text_clock` / `text_timer` / `toggle`；**不含** `TextInput` / `Search` / `Tabs` / `Navigation` / `Menu` / `Badge` / `ListItem` / `Select`。
**结论**：`contentModifier` 是「内容树可编程」，不是「官方件内部换皮肤」。**它不能把一个 B 档组件抬成 A 档**——外框由不官方承载、内容树能否改写，是两件独立的事。

### 事实二：官方 `Progress` 无停止点 / 波浪

`progress.d.ts` 的 `ProgressType` 只有 5 档：`Linear` / `Ring` / `Eclipse` / `ScaleRing` / `Capsule`（`progress.d.ts:91` 起）。样式参数里**没有** stop indicator / wave / 波浪这类能力（`grep -in 'stop|wave|indeterminate'` 只命中散文说明，无任何 API 声明）。
**结论**：M3 Expressive 的波浪进度条**只能自绘**；官方件给不了，`contentModifier` 也补不上（事实一）。

### 事实三：`systemMaterial` 是通用属性，但生效位只有三类

`common.d.ts:22658` 的 `systemMaterial(material: SystemUiMaterial | undefined)` 挂在**通用属性**上（since 26.0.0），所以「挂不挂得上去」不是限制，「生不生效」才是。官方生效位只有三类：① 指定弹窗类**组件**；② 指定弹窗类**接口**；③ `Slider` / `Toggle` / `Select`（全页面）；其余组件**只在** `Navigation` / `NavDestination` 标题栏或横向 `Tabs`（`barPosition=End` + `barOverlap(true)` + `vertical(false)` 三条件同时满足）的底部 TabBar 生效，**正文区设置不生效**。
其中 `Navigation` 标题栏的生效范围只有**返回键与非自定义 Menu**——`NavigationTitleOptions.systemMaterial`（`navigation.d.ts:1891`，注释「Set system-styled materials for the TitleBar」）作用于系统标题栏，**自定义 `title(builder)` 的内容不出材质**。`Tabs` 侧对应 `tabs.d.ts:895` 的 `systemMaterial?: UIMaterial.ImmersiveMaterial`。详见 `docs/facts/harmony-immersive-constraints.md` §1–§2。

## 决定

### 1 判定标准：A / B / C 三档

| 档 | 定义 | 可复核判据 | 处置 |
|---|---|---|---|
| **A** | 官方组件**直接承载**该 MD3 组件的根节点与交互 | 组件源码根节点就是 `Text` / `SymbolGlyph` / `LoadingProgress` / `Divider` / `TextInput` / `Tabs` / `Progress` / `bindSheet` / `@CustomDialog` 之一，MD3 外观靠 token 与样式属性达成 | 维持现状（§3 说明为什么「换 A 档」≈ 不做） |
| **B** | 官方 + 自绘补齐：官方件承载**交互与语义**，视觉层（状态层 / 焦点环 / MD3 特有形态）自绘补齐 | 官方件存在且能承载交互，但缺 MD3 必需能力（如 `ButtonStyleMode` 无 tonal / outlined / elevated） | 逐条登记缺口后按 W1 / W2 波次改造；不做「为了官方而官方」的替换 |
| **C** | **必须自绘**：官方无对应件，或载体拒绝通用属性会丢 state layer 与 focus ring | 官方件不存在；或载体的属性面不含状态层 / 焦点环入口 | 维持自绘，理由写进 §2 |

档位是**能力判定**，不是「离官方多远」的评分：A 档不是「更好的组件」，C 档也不是「欠的债」，而是「这件事官方件能不能承载」。

### 2 10 个不可换的组件（清单与理由）

三组理由，共 10 条。其中 `KitEmptyState` 已由 #121 删除（M3 无此组件且无实际使用），此处**保留记账**以免历史对不上；现存 9 个。

| 组件 | 组 | 理由 |
|---|---|---|
| `KitCard` | ① 官方无对应件 | 官方没有卡片组件，只有 `Column` / `Row` 等容器；MD3 的 elevation 档与 container 角色由本库 token 承担 |
| `KitCardHeader` | ① | 官方无对应件；「标题 + 副标题 + 尾部动作」的组合形态是本库契约 |
| `KitSkeletonBar` | ① | 官方无骨架屏组件 |
| `KitNavigationBar` | ① | 官方 `Navigation` 是页面壳层，不是底部导航条；两档高度、活动指示器与逐项状态层都要自绘 |
| `KitListItem` | ① | 官方 `ListItem` 只能作为 `List` / `ListItemGroup` 的子节点存在，本库契约是**可独立放置的行**（leading / 主副文本 / 尾随动作）；换过去会强制调用方改结构 |
| `KitChip` | ② 载体拒绝通用属性 | 官方 Chip 的背板与状态层由组件内部承担，载体不提供 `.overlay()` / `.stateStyles` 等价入口；换过去会丢本库 Chip 的五态 state layer 与 focus ring（#116 矩阵记档） |
| `KitSegmentedControl` | ② | 官方 `SegmentButton` **明文声明不支持通用属性**（`@ohos.arkui.advanced.SegmentButton.d.ets:1623`：*The SegmentButton component does not support universal attributes*），状态层与焦点环无处挂 |
| `KitEmptyState` | ② | 同 ② 组口径；**已删除（#121）**，仅保留记账 |
| `KitCheckbox` | ③ 官方缺关键能力 | 官方 `Checkbox` 只有选中 / 未选中两态（`checkbox.d.ts` 无三态 indeterminate 语义），本库需要第三态 |
| `KitSnackbar` | ③ | 官方同族接口缺动作按钮与「计时 / 常驻」双模式，本库靠 `actionLabel` + `duration` 承载 |

### 3 A 档 9 个组件：根节点已是官方组件，「换 A 档」不做

| 组件 | 官方载体 |
|---|---|
| `KitText` | `Text` |
| `KitIcon` | `SymbolGlyph`（无符号时回落 `Text`） |
| `KitSpinner` | `LoadingProgress` |
| `KitDivider` | `Divider` |
| `KitFormField` | `TextInput` |
| `KitTabs` | 官方 `Tabs` |
| `KitBottomSheet` | `bindSheet` |
| `KitDialog` | `@CustomDialog` |
| `KitProgress` | 官方 `Progress` |

这 9 个组件的根节点**已经是官方组件**，所以「换成官方件」的工作量 ≈ 0；再包一层只会**丢掉现有的 MD3 外壳**（token 化的容器色、状态层、圆角与描边）。**A 档不做**——这一档的正确动作是「维持」，不是「改造」。

### 4 W3：`KitButton` 已评估、决定不换

判定依据（逐条 d.ts）：

- `ButtonStyleMode` 只有 `NORMAL` / `EMPHASIZED` / `TEXTUAL` 三档（`button.d.ts:119-152`），**没有 tonal / outlined / elevated**；
- `stateEffect?: boolean`（`button.d.ts:333`；`stateEffect(value: boolean)` 在 602 行）只有开 / 关，**没有分态参数**；
- `stateStyles`（`common.d.ts:21676`）的字段是 `normal` / `pressed` / `disabled` / `focused` / `clicked`（`any`）与 `selected` / `hovered`（`object`），**没有 transition / easing 入口**，做不了 MD3 的交叉淡入；
- `button.d.ts` **全文 0 处 `lineHeight`**（`grep -ci lineheight` = 0），MD3 的 label 行高只能自己控；
- `ControlSize` 只有 `SMALL` / `NORMAL` 两档（`button.d.ts:262-284`），而本库没有 size 维度，两档都用不上；
- `focusBox(style: FocusBoxStyle)`（`common.d.ts:18900`）的 `FocusBoxStyle` 只有 `margin` / `strokeColor` / `strokeWidth`（`focus.d.ts:28`），**没有「关闭」字段**，关不掉官方焦点环去换 MD3 的。

代价量化（2026-12-05 实测，命令与读数列在下面）：

- `grep -rn 'KitButton{' kit/src demo/src --include=*.ets` → **27 处调用点 / 9 个源文件**；
- `grep -rn 'KitButton' kit/src demo/src --include=*.ets` → **74 处标识符 / 14 个文件**（含 kit 内部复用）。
- 改造面 = 5 变体 × 2 风格 × 6 态 = **60 个组合**（Filled / Tonal / Outlined / Text / Elevated × md3 / harmony-next × normal / pressed / hover / disabled / focus / loading），每个组合都要重建视觉。

收益是「用了官方件」，成本是 60 个组合的保真风险 + 27 处调用点的回归面。**不换。**

### 5 措辞（写给后续接手的人）

> 这些组件不采用官方件，是因为官方件缺这项能力；换过去不是更 MD3，而是更不 MD3。载体与交互一律走官方，视觉层按 MD3 spec 自绘补齐，缺口逐条登记在 `docs/facts`。

### 6 波次（每波一个 PR、可独立回滚）

| 波次 | 范围 | 载体与判据 | 预期与风险 |
|---|---|---|---|
| **W1** | `KitSwitch` / `KitSlider` / `KitRadio` | 官方 `Toggle` / `Slider` / `Radio` 承载交互与可访问性；开工前逐条复核 `toggle.d.ts` / `slider.d.ts` / `radio.d.ts` 的 `contentModifier` 能改到哪一层（内容树 vs 轨道 / 拇指） | 视觉仍自绘补齐；若 `contentModifier` 改不到 track / thumb，本波降级为「只换交互载体」并如实登记 |
| **W2** | `KitMenu` / `KitTooltip` | 换**浮层载体**：开工前先取证 `bindMenu` / `bindPopup` 的实际能力（材质、定位、键盘、关闭语义），视觉仍按 MD3 | 只承诺载体，不承诺「全换」；键盘与焦点语义要与人测挂钩 |
| **W3** | `KitButton` | 已评估，**结论是不换**（§4） | 若要翻案，新开 ADR 回链本条，并附 60 组合的保真评估 |

其余 B 档组件按 #116 的可行性矩阵逐条走；**本 ADR 不预判未取证的组件**。

## 回链

- issue #116（官方组件优先：可行性矩阵与波次）；issue #123（组件计数与文档正文计数校验）。
- 0003 / 0005 / 0006 的材质结论不变；其中「TopBar → Navigation 收益最大」这类表述按本条事实三收窄为「只在返回键与非自定义 Menu 生效」。本 ADR 不修改那三条的正文（该目录只增不改）。

## 追加（2026-12-05，#128）：W1 试点结论 —— `KitSwitch` **不换**官方 `Toggle`

> 本节只追加，不改上文任何一条。它给 §6 的 W1（`KitSwitch` / `KitSlider` / `KitRadio`）结掉 `Switch` 这一半：试点**止损放弃**。

**结论**：`KitSwitch` 保留自绘，**不换**官方 `Toggle`。这次试点想要的收益是「用官方件」+「官方自带无障碍语义」；后者已经被**两行通用属性**拿到（见本节末），而换过去要丢掉下面四项 MD3 保真度，且每项都没有可用入口补回来。

### 换过去保不住的四项（逐条给本仓现状与不可换依据）

| # | 项 | 本仓现状（证据） | 换官方 `Toggle` 后为什么保不住 |
|---|---|---|---|
| 1 | 滑块两色 on/off | 拇指 `this.checked ? onPrimary : outline`（`kit/src/main/ets/atoms/Switch.ets:111-113`）、轨道 `trackColor()`（同文件 `:171`）、轨道高 32 / 拇指 20 / inset 由 `trackWidth()` 与 `inset()` 给出 | 官方 `Toggle` 的色参数只有三个：`selectedColor(value)`（**选中态轨道色**，`toggle.d.ts:369`）、`switchPointColor(color)`（**拇指一个色**，`:384`；等价 `switchStyle({ pointColor })`，`toggle.d.ts:161`）、`switchStyle({ unselectedColor })`（文档口径是**禁用态**背景色，`:149`，不是「未选中轨道色」）。MD3 要的是拇指**随开光两色**（onPrimary / outline），这一维官方给不出 |
| 2 | MD3 状态层 | 自绘叠层 `Column().backgroundColor(this.layerColor()).opacity(this.layerOpacity())`（`Switch.ets:174-180`），色与不透明度走 `AppTheme.stateLayerColor` / `stateLayerOpacity` 的 pressed / hover / focus 档（`Switch.ets:90-104`） | 官方件的状态层由组件内部承担、不给分态入口；`stateStyles`（`common.d.ts:21676`）没有 `transition` / `easing` 字段，做不出 MD3 的交叉淡入（与 §4 对 `KitButton` 的第 3 条同因） |
| 3 | 焦点环 | `focusRingWidth(...)` / `focusRingColor(...)` 的 1vp `primary` 内侧描边（`Switch.ets:181-185`，实现在 `kit/src/main/ets/theme/FocusRing.ets`） | `focusBox(FocusBoxStyle)`（`common.d.ts:18900`）的 `FocusBoxStyle` 只有 `margin` / `strokeColor` / `strokeWidth`（`focus.d.ts:28`），**没有「关闭」字段**——关不掉官方焦点环就换不上 MD3 的（与 §4 第 6 条同因） |
| 4 | 100ms / standard 动效 | 拇指位移与轨道色走 `AppTheme.motionDuration(AppTheme.motion.duration.short2)` + `AppTheme.easing('standard')`（`Switch.ets:160-186`）；实测值 `short2: 100`（`theme/AppTheme.ets:573`）、`standard` = `curves.springMotion(0.555, 0.53)`（`:586-588`） | 官方件不开放时长 / 曲线（`stateStyles` 无 transition 入口、无 curve 入参）；100ms + standard 这套节奏拿不回来 |

### 官方件实际只剩什么

换过去能拿到的只有 **圆角矩形轨道 + 点击语义**（`Toggle` 的 `isOn` / `onChange`，`toggle.d.ts:285` / `:339`，以及平台自带的点击与焦点处理）。视觉层——两色滑块、MD3 状态层、焦点环、动效节奏——一项都留不下。所以这次 W1 的 `Switch` 一换，本质是「用四项保真度换一条本来两行就能拿到的无障碍语义」，收益与代价不成比例。

### 替换意图已被两行覆盖（本条的落点）

```ts
.accessibilityRole(AccessibilityRoleType.SWITCH)   // 读屏知道「这是开关」
.accessibilityChecked(this.checked)                // 读屏读出「现在开着还是关着」
```

这两行是**通用属性**（`common.d.ts:22099` `@since 18` / `:22260` `@since 13`），挂在自绘节点上与挂在官方件上一样生效；`accessibilityText`（`Switch.ets:195`）原样保留，角色不替换文案。既然「为了无障碍」这条理由已经由两行属性满足，换官方 `Toggle` 就只剩「用了官方件」这个非能力理由 —— 按 §1 的档位口径，它不构成换件依据。

### 同族：`Slider` / `Radio` 同属 W1，结论**待设备实测**

`KitSlider` / `KitRadio` 与 `KitSwitch` 同在 W1，但它们的保真缺口尚未逐条取证（`Slider` 的两色轨道 + 拇指缩放动效、`Radio` 的选中扩散动效与圆环/圆点两段式）。**本 ADR 不为它们预判**：不做「跟 `Switch` 一起否掉」的推断，也不做「同族所以能换」的推断；先按 #128 的方式补角色与状态语义（`SLIDER` + `accessibilityStateDescription`、`RADIO` + `accessibilitySelected`），换件与否等真机实测后再单独裁决、单独开 ADR 回链本条。

### 未人测（本节与 #128 的范围）

本节与 #128 的改动只跑到 16 道门禁与 `bash scripts/build.sh` 绿，**没有任何设备操作**：读屏对 `accessibilityRole` / `accessibilityChecked` / `accessibilitySelected` / `accessibilityStateDescription` 的实际播报（朗读顺序、开关是否念成「已开启」、角色是否与原生件叠加或被覆盖）只能真机 / 模拟器人测。
