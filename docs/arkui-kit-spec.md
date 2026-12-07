# ArkUI 组件库规格（arkui-kit-spec）

对象：`kit/` HAR 包（源码在 `packages/md3/kit/src/main/ets/`：`tokens/`、`theme/`、`atoms/`、`molecules/`、`organisms/`；对外仅经 `packages/md3/kit/Index.ets` 具名导出，包名 `@arkui-kit/md3`；截至 2026-12-04 为**部分落地**）；`demo/` 是唯一消费方（`demo/entry/oh-package.json5` 写 `"@arkui-kit/md3": "file:../../out/har/md3.har"`，页面只 `import … from '@arkui-kit/md3'`）。本文件是设计与契约，不含 ArkTS 实现代码。
口径：**风格 = token 表 + theme 映射表**，不是组件里的分支。第一套 token 值按 Material 3 取（M3 是默认值，不是硬编码），换风格只换 token 表，组件源码不动。
前提：决策 `D-20261203-01`（是否确认 Material 3 为第一套风格）已于 2026-12-04 由用户确认「Material 3 为第一套风格」；本文仍**不把任何 M3 专有视觉写进组件契约**，只写进 tokens，换肤成本 = 一张 token 映射表。

关系与优先级（冲突时左侧赢）：

1. `rules/ui-component-contracts.md` —— 组件级：单个 Compose 组件怎么重写成 ArkUI（八字段骨架，[ui-component-contracts.md:16-33](../../../rules/ui-component-contracts.md)）。
2. `rules/ui-arkui-patterns.md` —— 页面级：9 个实测模式怎么搭骨架（[ui-arkui-patterns.md:22-34](../../../rules/ui-arkui-patterns.md)）。
3. `rules/ui-props-mapping.md` —— 属性级：Compose 修饰符 → ArkUI 属性（[ui-props-mapping.md:5-20](../../../rules/ui-props-mapping.md)）。
4. 本文件 —— 目标侧库设计：tokens / theme / 31 个基础组件的对外契约 / 库的验收。

本文只做第 4 层；与前三份的冲突逐条裁决见 §7。**组件内的属性改写一律查第 3 份，本文不重抄属性表。**

---

## 0 实现现状与规格差异（登记项，不改本文设计目标）
| 项 | 规格（本文） | 现实现（根目录，2026-12-04） | 处置 |
|---|---|---|---|
| 对外 API 形态 | 对外只有 `AppTheme.color.primary` 这类常量与类型（包外无 `kit.*` 字面量可指） | `AppTheme.color.primary` 等常量 + 具名导出类型（`packages/md3/kit/src/main/ets/theme/AppTheme.ets`，17 个组件引用） | 口径统一为 HAR 对外 API，契约用词不改 |
| 颜色角色集 | §2.1 20 角色，组件消费最小集 | `packages/md3/kit/src/main/ets/tokens/styles/md3.tokens.json` **48** 语义色 + shadow/transparent（每段 50 键） | 包内 tokens 为超集，对外只经 `AppTheme.color.*` 暴露 §2.1 的 20 个角色 |
| tokens 权威档位 | 官方 v0_192：typescale 15 档 + tracking、motion 16 档 + 10 easing、state 四态、elevation key shadow | 已逐档对齐（#12）：`tokens/md3.tokens.json` + `AppTheme` + 本文 §2.4/§2.6/§2.7/§2.8 + README §4.4–§4.6 四处同口径 | 已收口 |

### 0.1 实现状态登记表（第 15 道门禁守）

> 口径：§4 各节的 `props` / `事件` 两行是**契约本体**——字段名必须与源码逐字一致（源码侧以 `docs/api/kit-*.md` 为投影，第 12 道门禁保证它与 `@Prop` / `@BuilderParam` / 回调逐字节对得上）；
> 尚未落地的组件或字段先在本表登记 `planned` 并给出 issue，否则不许出现在这两行里。门禁失败会点名「组件、字段、哪一侧」。
> 「字段」列写 `全部` 表示整组件登记；字段级登记只用于单点缺口（例如某个 prop 还没实现）。

| 组件 | 字段 | 状态 | issue | 依据 |
|---|---|---|---|---|
| `KitButton` | 全部（§4.1） | implemented | — | §4.1 · `docs/api/kit-button.md` |
| `KitCard` | 全部（§4.2） | not-provided | #209 | §4.2 · ADR 0009 §2「10 个不可换的组件」· ADR 0012 决定 6 · `docs/api/README.md` 能力位表 |
| `KitListItem` | 全部（§4.3） | implemented | — | §4.3 · `docs/api/kit-list-item.md` |
| `KitDialog` | 全部（§4.4） | implemented | — | §4.4 · `docs/api/kit-dialog.md` |
| `KitBottomSheet` | 全部（§4.5） | implemented | — | §4.5 · `docs/api/kit-bottom-sheet.md` |
| `KitTabs` | 全部（§4.6） | implemented | — | §4.6 · `docs/api/kit-tabs.md` |
| `KitSearchField` | 全部（§4.7） | implemented | — | §4.7 · `docs/api/kit-search-field.md` |
| `KitSpinner` | 全部（§4.9） | implemented | — | §4.9 · `docs/api/kit-spinner.md` |
| `KitBadge` | 全部（§4.11） | implemented | — | §4.11 · `docs/api/kit-badge.md` |
| `KitSwitch` | 全部（§4.12） | implemented | — | §4.12 · `docs/api/kit-switch.md` |
| `KitSlider` | 全部（§4.13） | implemented | — | §4.13 · `docs/api/kit-slider.md` |
| `KitSegmentedControl` | 全部（§4.14） | implemented | — | §4.14 · `docs/api/kit-segmented-control.md` |
| `KitTopBar` | 全部（§4.15） | implemented | — | §4.15 · `docs/api/kit-top-bar.md` |
| `KitCheckbox` | 全部（§4.16） | implemented | — | §4.16 · `docs/api/kit-checkbox.md` |
| `KitRadio` | 全部（§4.16） | implemented | — | §4.16 · `docs/api/kit-radio.md` |
| `KitTooltip` | 全部（§4.17） | implemented | — | §4.17 · `docs/api/kit-tooltip.md` |
| `KitMenu` | 全部（§4.17） | implemented | — | §4.17 · `docs/api/kit-menu.md` |
| `KitChip` | 全部（§4.17） | implemented | — | §4.17 · `docs/api/kit-chip.md` |
| `KitNavigationRail` | 全部（§4.18） | implemented | — | §4.18 · `docs/api/kit-navigation-rail.md` |
| `KitNavigationBar` | 全部（§4.18） | implemented | — | §4.18 · `docs/api/kit-navigation-bar.md` |
| `KitProgress` | 全部（§4.18） | implemented | — | §4.18 · `docs/api/kit-progress.md` |
| `KitDrawer` | 全部（§4.19） | implemented | — | §4.19 · `docs/api/kit-drawer.md` |
| `KitSideSheet` | 全部（§4.19） | implemented | — | §4.19 · `docs/api/kit-side-sheet.md` |
| `KitText` | 全部（§4.20） | implemented | — | §4.20 · `docs/api/kit-text.md` |
| `KitIcon` | 全部（§4.20） | implemented | — | §4.20 · `docs/api/kit-icon.md` |
| `KitDivider` | 全部（§4.20） | implemented | — | §4.20 · `docs/api/kit-divider.md` |
| `KitSkeletonBar` | 全部（§4.20） | not-provided | #209 | §4.20 · ADR 0009 §2「10 个不可换的组件」· ADR 0012 决定 6 · `docs/api/README.md` 能力位表 |
| `KitCardHeader` | 全部（§4.20） | not-provided | #209 | §4.20 · ADR 0009 §2「10 个不可换的组件」· ADR 0012 决定 6 · `docs/api/README.md` 能力位表 |
| `KitFormField` | 全部（§4.20） | implemented | — | §4.20 · `docs/api/kit-form-field.md` |
| `KitSectionList` | 全部（§4.20） | implemented | — | §4.20 · `docs/api/kit-section-list.md` |
| `KitSnackbar` | 全部（§4.17） | not-provided | #209 | §4.17 · ADR 0009 §2「10 个不可换的组件」· ADR 0012 决定 6 · `docs/api/README.md` 能力位表 |

> `KitToast`（§4.10）不登记：与 `KitSnackbar`（§4.17）判定为**同一层**，§4.10 已标 `superseded`（#90），本表 `planned` 归零。

## 1 分层与依赖方向

| 组成 | 内容 | 位置 | 依赖 |
|---|---|---|---|
| kit 模块（HAR 包，`@arkui-kit/md3`） | token / theme / **31 个基础组件**（atoms 11 / molecules 9 / organisms 11；§4.1–§4.19 的 24 个 + §4.20 的 7 个基础原子与分子；§4.10 Toast 判定并入 `KitSnackbar`，见 §4.10）+ 桶导出；对外只有具名导出 | `packages/md3/kit/src/main/ets/{tokens,theme,atoms,molecules,organisms}` + `packages/md3/kit/Index.ets` | 无外部依赖；内部 `theme → tokens`、`atoms → theme`、`molecules → atoms + theme`、`organisms → molecules + atoms + theme` |
| demo 消费方 | 唯一消费 kit 的工程：分页展示页，只经包名 import | `demo/`（`demo/entry/oh-package.json5`） | `dependencies: { "@arkui-kit/md3": "file:../../out/har/md3.har" }` |

包内依赖方向单一：`theme → tokens`、`atoms → theme`、`molecules → atoms + theme`、`organisms → molecules + atoms + theme`，反向导入即违规。组件只认 token 语义键，不认具体色值、不认 M3 角色名之外的风格名词。

对外 API 只经 `packages/md3/kit/Index.ets` 显式具名导出，`export *` 禁用。

四条硬规则（对 L2/L3 全部生效，验收见 §8.3）：

- **H1 无字面量**：L2/L3 内不得出现颜色/尺寸/字号/时长/曲线字面量，只能引用 token（白名单见 §8.3）。
- **H2 无业务字段**：props 里不得出现数据模型、URL、路由名、埋点名、存储键；文案与图标由调用方以通用类型传入。
- **H3 无全局状态**：组件不写 AppStorage/Preferences/网络，不持有跨页状态；状态只能由 props 传入或用组件内部临时态（如按压、展开）。
- **H4 尺寸只走档位**：不提供任意像素入参；尺寸由各组件的档位 props（`spinnerSize` / `boxHeight` / `iconSize` 等）与 token 档位决定。**通用 `size` 档位本版未落地**——全仓 `@Prop size` = 0（2026-12-04 实测，见 §0.1）；§4 各节的「尺寸档」行只写取值口径（token 组合），不隐含同名 prop。

**H1+H4 的直接后果**：调用方无法「传一个 13 号字」，只能选档位；需要新尺寸时改 tokens 而不是在页面里写数。

**绑定口径（规范条款 N1；裁决 `docs/decisions/0008-unidirectional-binding-only.md`，第 12 道门禁守不变量）**：
公共 props 一律 `@Prop` + 回调「只上报意图」，**不用** `@Link` / `@ObjectLink`。这不是建议而是**规范条款**：
官方「@Link 限制条件」要求父组件必传（禁止本地初始化、类型须与数据源一致），与「props 均有默认值、可按需省略」互斥——
加一个 `@Link` prop 等于把该组件的全部既有调用方改成 `$state` 传参。要双向就由调用方用 `@State` + 回调回写。
本条的可执行形态是**不变量**：ADR 0008 首行 `binding: unidirectional` 与源码 `@Link|@ObjectLink` 计数 0 必须同时成立，
二者不一致即 `binding-contradicts-adr` 红；要开例外先改 ADR 0008 再改本节，不许只改源码或只改门禁（写法与 revisit 条件见 `docs/variants.md` §4）。

---

## 2 Tokens 草案（L0）

命名与资源键规则：token 逻辑名 `kit.<族>.<名>`；**色值真源 = `packages/md3/kit/src/main/ets/tokens/styles/md3.tokens.json`**，代码侧以 `AppTheme.color.<角色>` 常量消费（如 `AppTheme.color.primary`）；`$r(...)` 资源方案不使用（全仓无 `resources/`），禁止一个 token 有多个别名。

### 2.1 颜色（语义角色，20 个）

角色表按 M3 角色集合裁剪（M3 颜色角色见 <https://m3.material.io/styles/color/roles>；本表只固定**角色名**，不固定色值）：

| 角色 | 用途 | light / dark 取值 |
|---|---|---|
| `primary` / `onPrimary` | 主行动、选中态 | 见 `packages/md3/kit/src/main/ets/tokens/styles/md3.tokens.json` |
| `primaryContainer` / `onPrimaryContainer` | 弱主行动（tonal 按钮、选中卡片） | 见 `packages/md3/kit/src/main/ets/tokens/styles/md3.tokens.json` |
| `secondary` / `onSecondary` | 次行动 | 见 `packages/md3/kit/src/main/ets/tokens/styles/md3.tokens.json` |
| `tertiary` / `onTertiary` | 强调（Badge 等） | 见 `packages/md3/kit/src/main/ets/tokens/styles/md3.tokens.json` |
| `error` / `onError` | 破坏性行动、错误 | 见 `packages/md3/kit/src/main/ets/tokens/styles/md3.tokens.json` |
| `surface` / `onSurface` | 页面底、正文 | 见 `packages/md3/kit/src/main/ets/tokens/styles/md3.tokens.json` |
| `surfaceVariant` / `onSurfaceVariant` | 次级容器、辅助文案 | 见 `packages/md3/kit/src/main/ets/tokens/styles/md3.tokens.json` |
| `surfaceContainer` | 卡片、Sheet、Dialog 底 | 见 `packages/md3/kit/src/main/ets/tokens/styles/md3.tokens.json` |
| `outline` / `outlineVariant` | 边框、分割线 | 见 `packages/md3/kit/src/main/ets/tokens/styles/md3.tokens.json` |
| `inverseSurface` / `inverseOnSurface` | Snackbar、反色提示 | 见 `packages/md3/kit/src/main/ets/tokens/styles/md3.tokens.json` |
| `scrim` | 遮罩（Dialog/Sheet 背板） | 见 `packages/md3/kit/src/main/ets/tokens/styles/md3.tokens.json` |

tokens 共 **48** 个语义色（含 fixed 12 项、surfaceContainer 五级、surfaceTint 1 项），组件消费最小集为本表；surfaceTint 已入 tokens 但**当前 0 个组件消费点，不进本表最小集**；§0 中「tokens 为超集」的登记项据此成立。

规则：

- 色值只在 `packages/md3/kit/src/main/ets/tokens/styles/md3.tokens.json`（`color.light` / `color.dark` 两段）出现；组件经 `AppTheme` 常量消费（如 `AppTheme.color.primary`），组件内不出现色值字面量、也不出现 `$r('app.color.…')`。
- 对比度按 WCAG 2.1 AA：正文 ≥4.5:1，大字（≥18.66fp 粗体 / ≥24fp）与非文本 UI ≥3:1；两套主题各自成立，不靠「暗色下差不多」放过。
  - 其中 **token 层**由第 11 道门禁 `scripts/check-a11y-contrast.mjs` 机械判定（30 组语义对 × 2 风格 × 明暗）：md3 明暗全绿；harmony-next 官方色尚有 2 个槽位不达 AA（`onPrimary/primary` dark 3.99、`outline/surface#control` light 2.85），逐条登记在 `scripts/a11y-contrast-baseline.json`（只降不升的棘轮），裁决见 issue #58 / #59。真实渲染背景（叠加层 / 模糊材质 / 图片底）与 TalkBack 仍只能人测。
  - **错误语义的消费配对（#59）**：官方 `error` / `onError` 色值不动，改的是「哪个角色配哪个底」——错误**文本**（`KitText` tone=error、`FormField` 错误文案）取 `onErrorContainer`（落在 surface 上 17.15:1 / 16.24:1）；`Badge` 计数胶囊取 `errorContainer` 底 + `onErrorContainer` 字（13.25:1 / 7.25:1）；官方 `error` 只给非文本**图形**（图标、Badge 圆点），按 1.4.11 的 3.0 门槛判（4.04:1 / 4.26:1）。
- 不新增「品牌色」「渐变」类 token：需要渐变时由调用方在容器上叠加，组件不内置。

### 2.2 圆角（shape）

| token | 值（vp） | 用途 |
|---|---|---|
| `shape.none` | 0 | 分割线、铺满容器 |
| `shape.xs` | 4 | Badge、标签 |
| `shape.sm` | 8 | 输入框、小卡片 |
| `shape.md` | 12 | 卡片、列表项容器 |
| `shape.lg` | 16 | Dialog、BottomSheet 顶部 |
| `shape.xl` | 28 | 大号 Sheet、悬浮面板 |
| `shape.full` | 9999 | 按钮、Switch、Badge 胶囊 |

### 2.3 间距（4vp 栅格）

| token | 值（vp） | 用途 |
|---|---|---|
| `space.0` | 0 | 贴合 |
| `space.xs` | 4 | 图标与文字间距 |
| `space.sm` | 8 | 行内元素间距 |
| `space.md` | 12 | 卡片内段落间距 |
| `space.lg` | 16 | 卡片内边距、页面左右边距 |
| `space.xl` | 24 | 区块之间 |
| `space.2xl` | 32 | 页面大区块 |
| `space.3xl` | 48 | 空态上下留白 |

1vp 只用于 `size.stroke`（描边与分割线宽），不得当间距用。

不允许出现 `space.6`、`space.10` 这类离栅格值；既有 `rules/ui-arkui-patterns.md` 里 `padding(16.dp)`、`height(48.dp)`、`spacedBy(8.dp)`、`spacedBy(12.dp)` 分别对应 `space.lg`、`size.row.md`、`space.sm`、`space.md`（映射见 §7-⑥）。

### 2.4 字号与行高（fp，官方 `_md-sys-typescale.scss` v0_192 全 15 档）

| token | size / lineHeight / tracking（fp） | 用途 |
|---|---|---|
| `type.display.lg` | 57 / 64 / -0.25 | 首页大标题（仅详情/空态页用） |
| `type.display.md` | 45 / 52 / 0 | 超大屏标题（预留） |
| `type.display.sm` | 36 / 44 / 0 | 空态大标题 |
| `type.headline.lg` | 32 / 40 / 0 | 页面主标题（大） |
| `type.headline.md` | 28 / 36 / 0 | 页面主标题（中） |
| `type.headline.sm` | 24 / 32 / 0 | 页面主标题 |
| `type.title.lg` | 22 / 28 / 0 | 卡片标题、TopBar 标题 |
| `type.title.md` | 16 / 24 / 0.15 | 列表主文案、设置项标题 |
| `type.title.sm` | 14 / 20 / 0.1 | 次级标题 |
| `type.body.lg` | 16 / 24 / 0.5 | 正文 |
| `type.body.md` | 14 / 20 / 0.25 | 次要正文、描述 |
| `type.body.sm` | 12 / 16 / 0.4 | 辅助说明、时间戳 |
| `type.label.lg` | 14 / 20 / 0.1 | 按钮、页签 |
| `type.label.md` | 12 / 16 / 0.5 | 小按钮、密集列表 |
| `type.label.sm` | 11 / 16 / 0.5 | Badge、角标 |

15 档与官方逐档对齐：size / lineHeight / tracking 取官方 rem 值按 1rem = 16fp 换算（tracking 即 `letterSpacing` 用值），weight 取官方 `md-ref-typeface` 的 regular(400) / medium(500)。每档另有 `fontFamily`（#47，见 §2.10）：两套风格均为 `''`。字号必须走 fp 以跟随系统字体缩放（对应 `ui-props-mapping` 的 `sp→fp`，[ui-props-mapping.md:17](../../../rules/ui-props-mapping.md)），禁止 vp 写字号。

### 2.5 字重

| token | 值 | 用途 |
|---|---|---|
| `weight.regular` | 400 | 正文 |
| `weight.medium` | 500 | 按钮、列表主文案、页签选中 |
| `weight.semibold` | 600 | 卡片标题 |
| `weight.bold` | 700 | 页面大标题 |

只允许这 4 档；不开放 300（细体在低 DPI 设备上可读性差）与 800/900。

### 2.6 阴影与高度（elevation）

| token | 官方 shadow 几何（offsetY / blur / opacity） | 用途 |
|---|---|---|
| `elev.0` | 0 / 0 / 0（无阴影，仅描边） | 列表项、平铺容器 |
| `elev.1` | 1 / 2 / 0.3 | 卡片静置与按压抬起 |
| `elev.2` | 1 / 2 / 0.3 | 悬浮按钮、elevated 卡片、滚动顶栏 |
| `elev.3` | 1 / 3 / 0.3 | BottomSheet、Dialog |
| `elev.4` | 2 / 3 / 0.3 | 全屏 Sheet、菜单 |
| `elev.5` | 4 / 4 / 0.3 | 仅浮层顶端（Snackbar 用 elev.2） |

数值逐档取自官方 `elevation/internal/_elevation.scss`（v0_192）的 key shadow `box-shadow: 0 <offsetY>px <blur>px 0` 与 `opacity: 0.3`；本地 `color` 用 `#4D000000`（0.3×255≈77=0x4D）预乘 alpha 后直接喂 ArkUI `.shadow()`。官方另有一层 ambient 阴影（level1 `0 1px 3px 1px` … level5 `0 8px 12px 6px`），ArkUI 单次 `.shadow()` 只承载一层，本版只落 key shadow，ambient 登记为后续项。

每档另有 `divider: { width, color }`（#47，见 §2.10）：`md3` `width: 0`（不画），`harmony-next` `width: 1` + `outlineVariant`（= 官方 `comp_divider`）。

### 2.7 动效（时长与曲线）

| token | 值 | 用途 |
|---|---|---|
| `motion.duration.short1..short4` | 50 / 100 / 150 / 200ms | 微交互：按压/悬停状态层、Switch 滑块、Slider 放大 |
| `motion.duration.medium1..medium4` | 250 / 300 / 350 / 400ms | 中过渡：Badge、Segmented 选中块、Tabs 指示条 |
| `motion.duration.long1..long4` | 450 / 500 / 550 / 600ms | 大过渡：Dialog / BottomSheet 进出、页面级转场 |
| `motion.duration.extraLong1..extraLong4` | 700 / 800 / 900 / 1000ms | 全屏转场、沉浸态切换 |
| `motion.easing.*`（10 条） | 见下 | 全部由 `curves.cubicBezierCurve(...)` 精确构造 |

10 条 easing 与官方 `_md-sys-motion.scss`（v0_192）逐条一致：`standard` (0.2, 0, 0, 1)、`standardDecelerate` (0, 0, 0, 1)、`standardAccelerate` (0.3, 0, 1, 1)、`emphasized` (0.2, 0, 0, 1)、`emphasizedDecelerate` (0.05, 0.7, 0.1, 1)、`emphasizedAccelerate` (0.3, 0, 0.8, 0.15)、`legacy` (0.4, 0, 0.2, 1)、`legacyDecelerate` (0, 0, 0.2, 1)、`legacyAccelerate` (0.4, 0, 1, 1)、`linear` (0, 0, 1, 1)。

**不得在组件里内联 `cubic-bezier(...)` 或 `duration: 200`**；确实需要弹性/强调曲线时，先加 `motion.easing.*` token 并改本节（单独立项），不许就地写。

`motion.easing.<name>` 是**联合类型**（#47，见 §2.10）：`md3` 存 cubic-bezier 字符串，`harmony-next` 存 `{ spring: { response: 0.555, dampingFraction: 0.53 } }`；
取用统一走 `AppTheme.easing(name)`（返回 `string | ICurve`，直接喂 `AnimateParam.curve`）。

### 2.8 状态层与禁用

| token | 值 | 用途 |
|---|---|---|
| `state.hover` | 0.08 | hover 叠加透明度 |
| `state.focus` | 0.12 | 焦点环/叠加 |
| `state.pressed` | 0.12 | 按压叠加 |
| `state.dragged` | 0.16 | 拖拽叠加 |
| `state.disabledContainer` | 0.12 | 禁用态容器透明度 |
| `state.disabledContent` | 0.38 | 禁用态文字/图标透明度 |
| `state.overlayMode` | `'opacity'`（md3）/ `'alpha'`（harmony-next） | 状态层叠法（#47，见 §2.10） |
| `state.hoverColor` / `focusColor` / `pressedColor` / `draggedColor` | md3 `''`；harmony-next `#0C000000` / `#0A59F7` / `#19000000` / `#19000000` | 叠色（仅 `overlayMode='alpha'` 时读） |

前四条逐条取自官方 `_md-sys-state.scss`（v0_192）；禁用两档官方 state 表不设，按 MD3 规范 disabled container 12% / content 38%。状态层实现为「叠一层同色、按 `state.overlayMode` 决定叠法」（#48，见 §2.11：md3 = 色 × 透明度，harmony-next = 叠色自带 alpha；组件只说档位，判断在 theme），不得给组件单独写死 `opacity(0.5)` 之类的数；`state.pressed` 是**叠加层**透明度，禁止直接当整节点 `.opacity()` 用。状态层**必须用 `.overlay()` 恒挂**（`KitButton` / `KitChip` / `KitMenu` / `KitNavigationRail` 已改）：不得写成进布局的叠层子节点——`Stack` 里放 `width('100%')` / `height('100%')` 子节点会让父子尺寸互决，按压时把父容器撑大、挤开邻居（#33；这类写法由 `scripts/check-layout-stability.mjs` 拦）。`state.scrimSheet`(0.32) / `state.scrimDialog`(0.4) 是本地扩展（官方 state 表无 scrim），保留并单独登记。

### 2.9 尺寸档（供 §4 引用）

| token | 值（vp） | 用途 |
|---|---|---|
| `size.control.sm` | 32 | 小按钮、紧凑开关 |
| `size.control.md` | 40 | 标准按钮、输入框、Switch 轨道高 |
| `size.control.lg` | 48 | 主按钮、列表行最小触控高 |
| `size.row.md` | 48 | ListItem 行高（对应 patterns 的 `height(48.dp)`） |
| `size.touch.min` | 48 | 任何可点元素的最小触控区 |
| `size.icon.sm` | 16 | 行内图标 |
| `size.icon.md` | 24 | 标准图标 |
| `size.icon.lg` | 32 | 空态/大图标 |
| `size.bar` | 56 | TopBar 高 |
| `size.tab` | 48 | Tabs 条高 |
| `size.stroke` | 1 | 描边/分割线宽 |

### 2.10 五组能力字段（#47：只加 schema，不改组件）

`md3` 与 `harmony-next` 两张 token 表**同键集**，新增四组（共五处）能力字段；#47 只加字段，组件在 #48 / #49 才消费，
本笔 `packages/md3/kit/src/main/ets/{atoms,molecules,organisms}` 0 行改动。

| 字段 | md3（中性默认值） | harmony-next | 语义 / 消费口径 |
|---|---|---|---|
| `typography.<role>.fontFamily` | `""`（15 档全空串） | `""` | 空串 = 不调用 `fontFamily`，走系统默认（鸿蒙默认即 HarmonyOS Sans）；非内置字族需 `registerFont` + 字体文件，本笔不引入 |
| `motion.easing.<name>` | 原样 cubic-bezier 字符串 | `{ spring: { response: 0.555, dampingFraction: 0.53 } }` | `AppTheme.easing(name)` 返回 `string \| ICurve`，两边都能直接喂 `AnimateParam.curve` |
| `state.overlayMode` | `"opacity"` | `"alpha"` | `opacity` = 只读 `state.hover/focus/pressed/dragged` 透明度；`alpha` = 用叠色自身 alpha |
| `state.<role>Color` | `""` | `hover #0C000000` / `pressed·dragged #19000000` / `focus #0A59F7` | 官方 `interactive_hover` / `interactive_pressed` / `interactive_focus` 色值 |
| `elevation.levelN.divider` | `{ width: 0, color: "outlineVariant" }` | `{ width: 1, color: "outlineVariant" }` | md3 不画；harmony-next 1vp（`outlineVariant` = 官方 `comp_divider`；elevation 段不分明暗，色由 `AppTheme.dividerColor()` 现算） |

`schemaVersion` 仍为 2。键集一致性由 `scripts/check-kit-tokens.mjs` 断言守住：除可选的 `schemes` 段外，
所有风格的结构键路径必须与默认风格完全相同、`schemaVersion` 必须相同；`motion.easing` 下只比键名、不比值形状（联合类型）。

### 2.11 能力字段的组件消费（#48：状态叠法与 spring 曲线）

`state.overlayMode` 与 `motion.easing` 的分支判断**只在 theme 里做一次**，组件只说「哪一档 / 哪条曲线」：

| theme 入口 | md3（旧分支） | harmony-next（新分支） | 组件写法 |
|---|---|---|---|
| `AppTheme.stateLayerColor(role, base)` | 原样返回 `base`（`onSurface` 等，与 0.10.0 相同） | 返回 `state.<role>Color`（自带 alpha 的 ARGB） | `.backgroundColor(AppTheme.stateLayerColor('pressed', this.colors().onSurface))` |
| `AppTheme.stateLayerOpacity(role, active)` | 激活 → `state.<role>` 透明度；否则 0 | 激活 → 1（alpha 在色里）；否则 0 | `.opacity(AppTheme.stateLayerOpacity('pressed', this.pressed && this.interactive()))` |
| `AppTheme.easing(name)` | token 的 cubic-bezier 字符串 | `curves.springMotion(response, dampingFraction)` 构造的 `ICurve` | `curve: AppTheme.easing('standard')` |

- **md3 零变更**：`overlayMode='opacity'` 时两个入口原样回传旧值与旧透明度，组件属性值与 0.10.0 逐字相同；`scripts/check-kit-tokens.mjs` 另有静态断言——**默认风格的 `overlayMode` 必须为 `opacity`**，且 `opacity` 风格四档叠色必须为空串、`alpha` 风格四档必须非空。
- **组件内 `curves.*` 直连 = 0**：曲线一律经 `AppTheme.easing(name)`；`AppTheme.motion.easing.*`（已解析 ICurve）保留为兼容入口，组件不再直接用。
- **`disabled` 只做近似**：仍是整节点 `.opacity(state.disabledContent)`，不是鸿蒙的「容器色 12% + 内容 38%」分层合成，登记为已知差异（`docs/facts/token-capability-fields.md` §3）。

### 2.12 层级的表达（#49：阴影 / 分割线 / 描边）

无阴影风格没有 shadow 数值档，Z 轴由**材质 + 1vp 分割线**表达；本库能表达的是「不画阴影 + 画分割线」，材质合成本身由系统 `uiMaterial` 渲染、库侧表达不到（`docs/facts/harmony-immersive-constraints.md` §7）。

| theme 入口 | md3 | harmony-next | 组件写法 |
|---|---|---|---|
| `AppTheme.levelShadow(level)` | 该档阴影几何 | `radius: 0` → 不画 | `.shadow(AppTheme.levelShadow(AppTheme.elevation.level2))` |
| `AppTheme.levelDividerWidth(level)` | `0` → 不画 | `1`（vp） | `.border({ width: AppTheme.levelDividerWidth(level), color: … })` |
| `AppTheme.dividerColorIn(divider, scheme)` | 角色名解析为当前明暗色 | 同左（`outlineVariant` = 官方 `comp_divider`） | `AppTheme.dividerColorIn(AppTheme.elevation.level2.divider, this.colors())` |
| `AppTheme.strokeWidth` | 1vp 发丝线（md3 无 1vp 描边 token） | 取 `elevation.level1.divider.width`（1） | `.strokeWidth(AppTheme.strokeWidth)` / `.border({ width: AppTheme.strokeWidth, … })` |

消费点：`KitButton`（elevated 的层级线 / outlined 描边）、`KitCard`（outlined 描边、elevated 层级线）、`KitMenu`、`KitSnackbar`、`KitTooltip`、`KitTopBar`、`KitDrawer`、`KitSideSheet`、`KitDivider`、`KitListItem`、`KitFormField`。组件里不再出现 `width: 1` 这类字面量；`md3` 的 `divider.width=0` 使这些 border 全部画不出来，视觉零变更。

**门禁**：第 10 道 `scripts/check-component-purity.mjs` 把「组件目录不得出现风格判断」变成机械判定（`harmony-next` / `style()` / `AppTheme.style` / `styleId` / `curves.` / `fontFamily(` / `ImmersiveStyle.` / `uiMaterial` / `overlayMode` 命中即 FAIL，`theme/` 与 `tokens/` 白名单）。

---

## 3 Theme（light / dark，一处切换）

> 定稿注记：本设计已定稿（2026-12-04，用户接受）：light/dark 两套，唯一切换点为 `AppTheme.setMode`（`AppStorage('md3.revision')`）。

theme 只做一件事：把 §2 的 token 逻辑名映射到一套具体取值。两套，不多不少。

**风格（style）与色板（palette）是两个维度**：风格是设计语言，彼此独立——`md3`（第一套，Material 3）与 `harmony-next`（第二套，鸿蒙 NEXT 风格）是**两套不同风格**，不是同一风格的两种配色。`harmony-next` 于 v0.7.0 落地（issue #16），做法是**只换 token 表 + theme 映射表**：`packages/md3/kit/src/main/ets/{atoms,molecules,organisms}` 0 行改动。色板是同一风格内部的配色变体：MD3 支持换 source color，故本 kit 在 MD3 风格下提供 `default`（紫）/ `green` / `blue` / `orange` 四套色板，它们**不是**风格。**换风格 = 换 token 表 + theme 映射表**（组件契约不动）；**换色板 = 换 token 的 `scheme` 段**（同样不动组件）。`harmony-next` 做到的是**数值对齐**（色 / 圆角 / 字阶 / 间距 / 动效曲线），视觉骨架仍是 MD3；五项 token 表达不了的差异登记在 §3.2。品牌色官方值出处：`design-guides/color-0000001776857164`《系统基础与语义 Token 全量表》（2026-12-04 取证）。另：`#007DFF` 是 TextInput 光标/手柄的默认值，**不是**品牌色。

| 项 | 规定 |
|---|---|
| 组织 | 风格清单一律以 `packages/md3/kit/src/main/ets/tokens/styles.index.json` 为准（`{"default":"md3","styles":["md3"]}`）；每个风格一张 `packages/md3/kit/src/main/ets/tokens/styles/<id>.tokens.json`，单张表内 `color.light` / `color.dark` 两段，键集合必须完全相同（缺键 = 构建失败，不许回落到 light） |
| 风格维度（style） | 唯一入口 `AppTheme.setStyle(id)`（写 `AppStorage('md3.style')` 并 bump `md3.revision`），`AppTheme.style` / `AppTheme.styleIds` 只读面；`style` / `scheme` / `mode` 三者正交。**色板只在 `style='md3'` 下有效**：其它风格下 `schemeId` 回 `default`，避免换风格后查到别的风格的色板 |
| 遮罩与状态透明度 | MD3 的遮罩不透明度（bottom sheet `0.32` / dialog `0.4`）与禁用/按压态透明度落在 token 的 `state` 段，对外经 `AppTheme.state.*` 消费（`disabled` / `disabledContent` / `pressed` / `scrimSheet` / `scrimDialog`）；组件内不许出现 `opacity(0.32)` 这类字面量（§8.3 K4） |
| 切换点 | **唯一入口**：`AppTheme.setMode`（`packages/md3/kit/src/main/ets/theme/AppTheme.ets`）写入 `AppStorage('md3.revision')`，组件经 `@StorageProp('md3.revision')` 感知并只读 `AppTheme` 常量；不读系统色、不读 `colorMode` |
| mode 来源 | 两种：跟随系统（默认）/ 应用内显式选择（设置项写入 preferences 后由根节点调用 `AppTheme.setMode`）。组件层零分支 |
| 资源落地 | token 值落在 `packages/md3/kit/src/main/ets/tokens/styles/md3.tokens.json` 的 light/dark 两段；不使用 `resources/` 下的颜色/尺寸资源文件（仓库中不存在） |
| 换风格（新增一套） | 五步：① 加 `packages/md3/kit/src/main/ets/tokens/styles/<id>.tokens.json`（键集必须与 md3 一致；`schemes` 色板子维度可选）；② 登记 `packages/md3/kit/src/main/ets/tokens/styles.index.json` 的 `styles`；③ `shared/tokens.hash` 加一条 `<sha256>  <路径>`；④ `packages/md3/kit/src/main/ets/theme/AppTheme.ets` 加该风格镜像常量块并让 getter 按 `AppTheme.style` 分发（tokens 不随包发布，只改 JSON 取不到新值）；⑤ bump 版本 + CHANGELOG + 九道门禁 + `bash scripts/build.sh`。**不改 atoms/molecules/organisms**，违者按 H1 处理（`harmony-next` 是本流程的第一个实例，见 §3.1 / §3.2） |
| 换色板（同风格内） | 只换 `packages/md3/kit/src/main/ets/tokens/styles/md3.tokens.json` 的 `scheme` 段（`default` 紫 / `green` / `blue` / `orange` 四套，即 MD3 换 source color 的变体）；组件、契约与 theme 映射均不动 |

实现注记（本文件不写实现，只记录核验要求）：现实现不用 `WithTheme` / `ColorMode` 枚举，实际用 `AppStorage` + `@StorageProp('md3.revision')`；落地前做一个「两主题切换」最小页验证，**未实测前不得在文档或注释里断言某 API 可用**；**真机双主题实测仍未做（见 TBD-2）**。

分页 demo（home 导航 + atoms / molecules / organisms / material / elevation 五页）必须能一键切 light/dark，用作 §8.1 快照的两套主题来源。

### 3.1 新增一套风格的步骤（以 `harmony-next` 为模板）

1) `packages/md3/kit/src/main/ets/tokens/styles/<id>.tokens.json`：schemaVersion 2 + `name`/`style` 与索引 id 一致；键集与 md3 相同（50 色角色 / `radius` 7 / `spacing` 6 / `typography` 15（含 tracking 与 `fontFamily`）/ `elevation` 6（含 `divider`）/ `motion` 16 duration + 10 easing（可为 spring 对象）/ `state` 8 + `overlayMode` 与四档叠色）；`schemes` 段可选——**不声明色板子维度的风格**由 `scripts/gen-schemes.mjs --check` 自动跳过（它只吃 default 风格）；键集不一致由 `scripts/check-kit-tokens.mjs` 断言拦截；
2) `packages/md3/kit/src/main/ets/tokens/styles.index.json` 的 `styles` 追加 id；
3) `shared/tokens.hash` 追加一条 `<sha256>  packages/md3/kit/src/main/ets/tokens/styles/<id>.tokens.json`（每风格一条）；
4) `packages/md3/kit/src/main/ets/theme/AppTheme.ets`：加该风格的 `export const <STYLE>_COLOR` + 各段常量（参照 `scripts/gen-harmony-next-tokens.mjs` 的生成块），`KitStyleId` 加 id，`STYLE_IDS` 加 id，`AppTheme.color/radius/spacing/typography/elevation/motion/material/state` getter 按 `AppTheme.style` 分发；
5) `packages/md3/kit/oh-package.json5` + `packages/md3/kit/BuildProfile.ets` bump 版本、写 CHANGELOG、更新 `shared/tokens.hash`，跑十二道门禁 + `bash scripts/build.sh`；
6) **`atoms|molecules|organisms` 必须 0 行改动**——这是「换风格 = 换 token 表」的判据。

### 3.2 两风格差异表（`md3` vs `harmony-next`）

| 组 | `md3` | `harmony-next` | 口径 / 出处 |
|---|---|---|---|
| 色板子维度 | `default`/`green`/`blue`/`orange` | 无（`schemes` 段不声明） | 色板只在 `style='md3'` 下有效 |
| 主色/品牌 | M3 baseline `#6750A4` | `primary`/`surfaceTint` = `#0A59F7`（明）/ `#317AF7`（暗） | 官方 `sys.color.brand` |
| 背景/文本 | M3 中性档 | `background`/`surface`=`background_primary`；`onSurface`=`font_primary`；`onSurfaceVariant`=`font_secondary`；`outline`=`font_tertiary`；`outlineVariant`=`comp_divider` | 《系统基础与语义 Token 全量表》 |
| 语义色 | `error` 固定 M3 红 | `error` = warning `#E84026`/`#D94838`；`tertiary` = confirm `#64BB5C`/`#5BA854` | 官方一级警示色 / 确认色；容器与 fixed 档由对应色族 tone 派生 |
| 圆角 | 0/4/8/12/16/28/9999 | 0/4/8/16/20/32/9999 | 官方档 4/8/16/20/32 → xs/sm/md/lg/xl |
| 字阶 | M3 15 档 | 15 档 56/48/38 · 30/24/20 · 18/16/14 · 16/14/12 · 12/10/10，字重 Light/Bold/Medium/Regular | 官方字号+字重；行高/字距**官方未定义**（非权威） |
| 间距 | 4/8/12/16/24/32 | 同值 | 官方 4/8 网格、`Padding_levelN ≈ 2N vp`、手机屏幕边距 16 |
| elevation | 6 档 key shadow | 6 档全 0 | 官方无 shadow 数值档（材质 + 1px 分割线表达 Z 轴） |
| motion | 16 档 50–1000ms、10 曲线 | 归并到 100/150/200/300/350 + `(0.40,0,0.20,1.00)` / `(0,0,0.40,1.00)` | 官方动效属性表 |
| state | 0.08/0.12/0.12/0.16 | `hover 0.047`、`pressed 0.098` | 官方 `interactive_hover` #0C / `interactive_pressed` #19 的 alpha |
| 能力字段（#47 已进 schema，组件消费见 #48 / #49） | `fontFamily ''`、`easing` 字符串、`overlayMode 'opacity'`、`divider.width 0` | `fontFamily ''`、`easing` spring 对象、`overlayMode 'alpha'` + 叠色、`divider.width 1` | 字段语义与默认值口径见 §2.10 / `docs/facts/token-capability-fields.md` |
| 仍不进 token 的能力 | — | 模糊材质 5 档（走全局 `AppMaterial`）、阴影→材质分层 | 逐项登记在 `docs/facts/harmony-next-upstream.md` |

结论：`harmony-next` 是**数值对齐**而非「原味鸿蒙」——五项表达不了的差异需组件级批次单独做，不计入本流程失败。

### 3.3 材质生效范围与全局策略（#34 / #40）

材质（沉浸光感 / `systemMaterial`）是**全局能力**，与风格正交：`md3` 与 `harmony-next` 下都必须能开，
风格只决定底色 / 圆角 / 字阶。组件里**不许出现风格判断**（判定命令：
`grep -rn 'harmony-next\|style()' packages/md3/kit/src/main/ets/{atoms,molecules,organisms}` 必须为 0 命中）。

唯一生效判定收口在 `AppMaterial.allows(role)` = `isEnabled() && supported() && role !== MaterialRole.None`；
组件侧不许自己拼条件，也不许在 `build()` 里 `new uiMaterial.ImmersiveMaterial(...)`。

**组件不提供 `material` prop**（#40，破坏性 0.8.0）：`material` 是个关不掉的旋钮——`DEFAULT` / `ENABLE` 下
`bindSheet` 与弹窗**默认就出材质**，`MaterialRole.None` 只是「不表态」，要真关必须显式传 `uiMaterial.Material.empty`
（`@ohos.arkui.uiMaterial.d.ts` 的 `MaterialState` 三态与 `Material.empty`）。所以材质只在官方生效位**自动生效**，
角色由组件内固定，调用方不传材质参数。

| 能力 | API | 说明 |
|---|---|---|
| 总开关 | `AppMaterial.setEnabled(on)` / `isEnabled()` | 宿主可整体关闭（省电 / 用户偏好），默认开 |
| 设备支持 | `AppMaterial.supported()` | `uiMaterial.isImmersiveMaterialSupported()` 缓存 |
| 算力档 | `AppMaterial.level()` | EXQUISITE / GENTLE / SMOOTH，由设备决定、不可设 |
| 系统开关 | `AppMaterial.state()` | `getMaterialInfo().state`；DISABLE 时连组件级设置也无效 |
| 生效判定 | `AppMaterial.allows(role)` | 上述 AND 组件角色 |

生效位与承载（官方约束见 `docs/facts/harmony-immersive-constraints.md`，裁决见 `docs/decisions/0005-immersive-material-is-global.md`
与 `docs/decisions/0006-material-auto-at-effective-positions.md`）：

| 官方生效位 | 本仓组件 | 固定角色 | 材质挂在 |
|---|---|---|---|
| 横向 Tabs 底部 TabBar（`BarPosition.End` + `barOverlap(true)` + `vertical(false)` 三条件同时满足） | `KitTabs` | `Thin` | `barFloatingStyle.systemMaterial` |
| 半模态转场 | `KitBottomSheet` | `Thick` | `SheetOptions.systemMaterial` |
| 半模态转场（侧边 `SheetType.SIDE`，仅模态档） | `KitDrawer` / `KitSideSheet` | `Thick` | `SheetOptions.systemMaterial` |
| 弹窗类（CustomDialog） | `KitDialog` | `UltraThick` | `CustomDialogControllerOptions.systemMaterial` |
| Slider / Toggle / Select | `KitSlider` / `KitSwitch` / 系统 `Select` | 系统决定 | 应用级开启后系统自动出材质，组件侧无 prop |
| Navigation / NavDestination 标题栏 | —（`KitTopBar` 是正文自绘栏） | — | 不提供 prop |

**总关**：`AppMaterial.setEnabled(false)` → `AppMaterial.resolve()` 返回 `uiMaterial.Material.empty`——这才是真正的关
（显式关掉生效位上系统默认会出的材质）。`KitTabs` 例外：`barFloatingStyle.systemMaterial` 的类型是 `ImmersiveMaterial`，
收不了 `Material.empty`，改为「不设 `barFloatingStyle`」。
**全部组件都没有 `material` prop**：`KitCard` / `KitTopBar` / `KitListItem` 与第 4 个空态分子（0.17.0 已移除）原来那 4 个 no-op prop 已删
（存在却 no-op 的假 prop 比没有更糟，决策 0003）；一致性以 `packages/md3/kit/Index.ets` 的 `MATERIAL_SUPPORT` 与
`node scripts/facts-report.mjs --json` 现算为准。
**叠层约束**：材质层不许用进布局的叠层节点，需要叠层一律 `.overlay()`（#33）。

---

## 4 组件清单与契约（31 个：§4.1–§4.15 的 15 个 + #13/#14/#15/#28 增补 + §4.20 的 7 个基础原子与分子；§4.10 Toast 并入 §4.17 `KitSnackbar`）

### 4.0 统一约定

- **props 记法**：`name: type = default`；默认值必须是 token 或字面枚举，禁止「调用方不传就塌」的可选结构。必填项在表内以 **粗体名字** 标记。
- **契约两行与源码同源**：每节的 `props` / `事件` 两行是第 15 道门禁的判定对象——字段名必须等于源码（`@Prop` / `@BuilderParam` / 回调），未落地的先在 §0.1 登记 `planned` 并指向 issue，否则不许写进这两行。
- **`@Link` / `@ObjectLink` 不在 props 记法内**：这两类装饰器的官方口径是「禁止本地初始化、父组件必传」，与上一条的 `name: type = default` 互斥，因此**不提供**带它们的 prop（§1 规范条款 N1）。要开例外必须先改 `docs/decisions/0008-unidirectional-binding-only.md`（marker 行改判或新增 ADR 收窄它）**再改本节**；门禁 12 会拦「源码有 `@Link` 而 ADR 仍写 `binding: unidirectional`」。
- **事件**：统一 `on<Verb>`，回调参数只给通用类型（string / number / enum / 用户回传的 opaque 值），不把内部对象暴露出去。事件必须可空且缺省不挂手势/不订阅。
- **状态**：固定四态子集 `normal / pressed / disabled / loading`；组件可按需裁掉 `loading`，但**不得自造第六种状态名**。
- **尺寸档**：本版**不提供**通用 `size: 'sm' | 'md' | 'lg' = 'md'` prop（全仓 `@Prop size` = 0）；尺寸由各组件的档位 props 与 §2.9 的 token 决定。各节「尺寸档」行只描述取值口径，不隐含同名 prop；H4 的「不给任意像素入参」约束不变。
- **可访问性四基线**（每个组件都要过）：① 触控区 ≥ `size.touch.min`(48vp)，视觉尺寸可小、热区必须外扩；② 图标按钮/纯图标元素必须有 `accessibilityText`；③ 可交互元素可被读屏聚焦，顺序与视觉顺序一致——源码侧由第 13 道门禁的**键盘维**（`.focusable(...)` 或 `.onKeyEvent(...)`，见 `docs/ci.md` 门禁 13）把守，焦点环可见性与键位顺序只能人测；④ 文案走 fp 字号，支持系统字体放大到 200% 不截断（必要时两行）。
- **禁业务耦合**：props/事件里不得出现业务词汇（书、章节、收藏、播放、省电…）、路由名、埋点名、存储键、网络句柄；组件不得读写 AppStorage/Preferences/网络/文件；组件不得内置页面跳转。

### 4.1 Button（按钮，`KitButton`）

| 字段 | 值 |
|---|---|
| props | `label: string = ''`；`variant: KitButtonVariant = KitButtonVariant.Filled`；`isEnabled: boolean = true`；`loading: boolean = false`；`fullWidth: boolean = false` |
| 变体 | 五档：`filled` / `tonal` / `outlined` / `text` / `elevated`（0.9.0 新增，#38）。`elevated` 官方口径 = 容器 `surfaceContainerLow`、文字 `primary`、无描边。枚举 `KitButtonVariant.Elevated = 4` 追加在末尾，既有四档数值不动 |
| 事件 | `onTap: () => void` |
| 状态 | normal / pressed（状态层 `state.pressed`，120ms）/ disabled（内容 0.38、容器 0.12，不派发事件）/ loading（保留原宽度，内置 16vp 转圈，不派发点击）；按压只叠状态层、无缩放（#106） |
| 尺寸档 | sm=`size.control.sm` / md=`size.control.md` / lg=`size.control.lg`；横向内边距 `space.md`/`space.lg`/`space.xl`；圆角 `shape.full` |
| 阴影 | 官方五变体按**交互态**取档（取证见 `docs/facts/md3-button-elevation-and-outline.md` §1）：`filled` / `tonal` rest 0、hover 1、pressed 0；`outlined` / `text` 全程零阴影；`elevated` rest 1 / hover 2 / focus 1 / pressed 1 / disabled 0。本版只给 `elevated` 挂 `.shadow()`（全文件单处调用），非 elevated 与 disabled 走 `elevation.level0` 零阴影档；阴影色取 `md-sys-color-shadow` 按官方 `opacity: .3` 预乘的值（`AppTheme.elevation.levelN.color`），无裸色值 / 裸数字。**注意本仓 `level1` 与 `level2` 同值**（radius 2 / offsetY 1 / `#4D000000`），hover 的 2↔1 切换肉眼不可见；触屏无 hover 时 `elevated` 与 `filled` 只差一层 1 档弱阴影。`.shadow()` 不参与 ArkUI 测量，`check-layout-stability` 仍 PASS |
| 可访问性 | 触控区 ≥48（sm 档外扩）；`accessibilityText` 缺省取 `text`；disabled 仍要可被读屏说明原因（`accessibilityDescription`） |
| 禁业务耦合 | 不得内置图标语义（如自动加「收藏」星）、不得内含路由、不得按业务状态改变文案 |

### 4.2 Card（卡片容器，`KitCard`）

> **not-provided（#209）**：按 ADR 0012 决定 6 不提供实现（载体策略表两档 pool=none，ADR 0009 §2），能力位 `card=false`。下面的 props / 事件是**历史契约**，保留以便对照；消费方查 `docs/api/README.md` 的能力位表降级。

| 字段 | 值 |
|---|---|
| props | `variant: KitCardVariant = KitCardVariant.Filled`；`isEnabled: boolean = true`；`selected: boolean = false`；`accessibilityLabel: string = ''`；`content: @BuilderParam` |
| 事件 | `onTap: () => void` |
| 状态 | normal / pressed（叠加 `state.pressed`）/ disabled（`clickable=false` 且 `disabled=true` 时降透明）/ selected（描边 `primary` 1vp 或容器换 `primaryContainer`） |
| 尺寸档 | 宽度由父容器决定（`'100%'`），不设档位；内边距走 `space` 档；圆角 `shape.md`/`shape.lg` |
| 可访问性 | `clickable=true` 时整卡为单一焦点，`accessibilityGroup(true)` 合并内部文本；`selected` 不新造控件语义：用 `accessibilityDescription` 说明「已选中」，且整卡仍只占一个焦点位 |
| 禁业务耦合 | 内容槽只收 UI；不得内置封面/封面比例/行数截断策略；不得内置点击跳转 |

### 4.3 ListItem（列表行，`KitListItem`）

| 字段 | 值 |
|---|---|
| props | `title: string = ''`；`subtitle: string = ''`；`trailing: string = ''`；`showChevron: boolean = true`；`showDivider: boolean = true`；`isEnabled: boolean = true`；`selected: boolean = false` |
| 事件 | `onItemTap: () => void` |
| 状态 | normal / pressed（整行状态层）/ disabled / selected |
| 尺寸档 | 行高 `size.row.md`(48)，两行文本时自动到 `size.row.md + space.lg`；左右内边距 `space.lg`；图标 `size.icon.md` |
| 可访问性 | 整行一个焦点；`accessibilityText` 拼接 title + subtitle（读屏不要读两遍）；trailing 为 'chevron' 时不朗读箭头 |
| 禁业务耦合 | **不画分隔线以外的东西**：分隔线由父 List 承载（既有契约已定，见 §7-⑤）；不得内置收藏/删除等业务动作；不得内置图片加载 |

### 4.4 Dialog（对话框，`KitDialog`）

> **材质（#34 / #40）**：**不提供 `material` prop**；组件内固定角色 `UltraThick`，材质在官方 `@CustomDialog` 载体上自动生效（`CustomDialogControllerOptions.systemMaterial`，§3.3）。实际 props 以 `packages/md3/kit/src/main/ets/organisms/Dialog.ets` 为准（`visible` 单向驱动，见 §0 登记项）。

| 字段 | 值 |
|---|---|
| props | `visible: boolean = false`；`title: string = ''`；`message: string = ''`；`confirmLabel: string = '确定'`；`cancelLabel: string = '取消'` |
| 事件 | `onConfirm: () => void`；`onCancel: () => void` |
| 状态 | normal / pressed（按钮内）/ disabled（`confirmEnabled=false`）/ loading（确认键可置 loading，防重复提交） |
| 尺寸档 | 宽度取屏宽 - `space.2xl`×2，最大 512vp；内边距 `space.xl`；圆角 `shape.lg`；遮罩 `scrim` |
| 可访问性 | 打开时焦点进入弹窗、关闭后焦点回到触发元素；标题为 `accessibilityText` 根；返回键等价 `dismissible`；`dismissible=false` 时不得靠手势关闭 |
| 禁业务耦合 | 不得内置「确认后调接口/写库」；文案全部由调用方传；不得内置颜色/主题选择器业务 |

### 4.5 BottomSheet（半模态，`KitBottomSheet`）

> **材质（#34 / #40）**：**不提供 `material` prop**；组件内固定角色 `Thick`，材质在真 `bindSheet` 上自动生效（`SheetOptions.systemMaterial`，§3.3）。实际 props 以 `packages/md3/kit/src/main/ets/organisms/BottomSheet.ets` 为准（`visible` 单向驱动、`content` 为 `@BuilderParam`，见 §0 登记项）。

| 字段 | 值 |
|---|---|
| props | `visible: boolean = false`；`title: string = ''`；`content: @BuilderParam` |
| 事件 | `onClose: () => void` |
| 状态 | normal / pressed（头部动作）/ disabled（动作不渲染） / loading（头部动作可置 loading） |
| 尺寸档 | 高度只有 medium（约 50% 屏高）与 large（约 90%），**不承诺中间 detent**；圆角 `shape.xl`；顶部拖拽条 `space.xs` 高；内边距 `space.lg` |
| 可访问性 | 打开后焦点进面板；`gesturesEnabled=false` 时仍必须能通过返回键/关闭按钮退出（可达性兜底）；头部动作必须有 `accessibilityText` |
| 禁业务耦合 | 不承接跨弹层队列/仲裁、不做窗口级注册表（既有契约判定不可自动，见 §7-④）；不得内置媒体控制、歌词、画布 |

### 4.6 Tabs（页签容器，`KitTabs`）

> **材质（#34 / #40）**：**不提供 `material` prop**；组件内固定角色 `Thin`，材质设在 `barFloatingStyle.systemMaterial` 并自动生效，且 `BarPosition.End` + `barOverlap(true)` + `vertical(false)` 三条件必须同时满足（§3.3）。

| 字段 | 值 |
|---|---|
| props | `tabs: string[] = []`；`activeIndex: number = 0`；`boxHeight: number = 360`；`content: @BuilderParam` |
| 事件 | `onTabChange: () => void` |
| 状态 | normal / pressed（页签按压）/ disabled（`tabs[i].disabled` 时该页签禁点）/ loading（页内容 loading 由内容槽自己负责，不在 Tabs 内） |
| 尺寸档 | 条高 `size.tab`(48)；页签字号 `type.label.lg`；横向内边距 `space.lg`；指示条 `shape.full` + `primary` |
| 可访问性 | 每个页签可聚焦、`accessibilityText` 含 label；选中用 `accessibilitySelected` 类语义（不得只靠颜色）；Badge 数字并入页签朗读 |
| 禁业务耦合 | 页签数据必须由调用方给（不写死数组）；不得内置「按业务缓加载」策略；不得在 Tabs 内做数据拉取 |

### 4.7 SearchBar（搜索栏，`KitSearchField`）

| 字段 | 值 |
|---|---|
| props | `placeholder: string = '搜索'`；`value: string = ''`；`isEnabled: boolean = true` |
| 事件 | `onChange: () => void`；`onSubmit: () => void`；`onClear: () => void` |
| 状态 | normal / focused（描边 `primary`，**用 outline 而不是新状态名**）/ disabled / loading（右侧可换转圈，用于远端联想） |
| 尺寸档 | 高 `size.control.lg`(48)；圆角 `shape.full`；内边距 `space.lg`；字号 `type.body.lg` |
| 可访问性 | `accessibilityText` = placeholder；输入框有 `accessibilityDescription` 说明可清空；取消按钮触控区 ≥48 |
| 禁业务耦合 | 不做防抖（防抖在调用方）、不做历史记录、不做高亮（高亮属页面逻辑）；不内置语音 |

> §4.8 编号留空：原空态分子已于 0.17.0 移除（M3 无此组件、属首版扩展且无实际使用），编号保留不动以免打乱既有引用；空态改由页面用 `KitText` + `KitButton` 组合，见 `CHANGELOG.md` 0.17.0 `### Breaking`。

### 4.9 Loading（加载指示，`KitSpinner`）

| 字段 | 值 |
|---|---|
| props | `spinnerSize: KitSpinnerSize = KitSpinnerSize.Small`；`tone: KitTextTone = KitTextTone.Primary` |
| 事件 | 无（组件不派发事件） |
| 状态 | normal / disabled（不适用）/ loading（即自身）；**不提供进度百分比**，进度用 Slider 或专用进度件 |
| 尺寸档 | sm 16 / md 24 / lg 32（`size.icon.*`）；颜色 `primary`；overlay 遮罩 `scrim` |
| 可访问性 | `accessibilityText` = text ?? 「加载中」；overlay 打开时焦点限制在遮罩内，关闭后归还 |
| 禁业务耦合 | 不内置超时/重试/取消逻辑；不感知请求 |

### 4.10 Toast（轻提示）—— 已并入 Snackbar（superseded）

> **superseded by `KitSnackbar`（#90，2026-12-05 判定）**：本节原契约（`KitToastController` + 覆盖层宿主 + `actionText` / `onAction`）与 §4.17 的 `KitSnackbar` 是**同一层**——`inverseSurface` 底 + `inverseOnSurface` 字、底部落位、`duration` 到点自动消失、动作按钮可空、容器不进焦点链；差别只在「有没有动作」这一**用法**，不在组件。故不新增 `KitToast`：不为清掉一个 `planned` 硬造重复组件。
>
> 上游依据：Material 3 组件清单没有 Toast、只有 Snackbar（[m3.material.io/components/snackbar](https://m3.material.io/components/snackbar/overview)：「Snackbars show short updates about app processes at the bottom of the screen」）；Android 官方 `Toast` 参考页明写 [Snackbars are preferred for brief messages while the app is in the foreground](https://developer.android.com/reference/android/widget/Toast)。系统 `promptAction.showToast` 的时长 / 动作 / 样式都不可调，也出不了本库的 token 口径。

| 原 §4.10 契约 | 现用 `KitSnackbar` 口径 | 说明 |
|---|---|---|
| `controller.show({ text, duration: 'short' \| 'long', actionText })` | `show: boolean`（`@Prop` 受控）+ `message: ResourceStr` + `duration: number = 4000` + `actionLabel: string = ''` | 可见性由调用方回写，组件不持跨页状态（§4.0 N1 / ADR 0008） |
| `duration: 'short' \| 'long'` | `duration: 4000`（毫秒，可给更大值） | 读屏播报所需的停留时长由调用方决定，组件不自造档位 |
| `actionText` + `onAction` | `actionLabel` + `onAction` | 传空串即纯轻提示：不渲染假按钮 |
| `onDismiss` | `onHide` | 计时到点只上报，`show` 仍由调用方置 false |
| 覆盖层宿主挂根节点 | 把 `KitSnackbar` 放进页面根 `Stack` 的最后一个子节点 | 一处挂载、只挂一次 |
| 出现即播报、不抢焦点 | 容器不进焦点链；动作按钮才 `focusable` 且带 `accessibilityText` | 键盘基线见 #92：Tab 停靠点只有动作按钮一个 |

用法（纯轻提示 = 不带动作的 Snackbar）：

```ts
KitSnackbar({
  show: this.toastShow,
  message: '已保存',
  actionLabel: '',
  duration: 4000,
  onHide: () => { this.toastShow = false; }
})
```

注记：系统级 `promptAction.showToast` 不可定制样式，故轻提示走 `KitSnackbar` 自绘覆盖层；宿主页只需挂一次（根节点级别），不要在每页各挂一份。

### 4.11 Badge（角标，`KitBadge`）

| 字段 | 值 |
|---|---|
| props | `count: number = 0`；`maxCount: number = 99`；`dot: boolean = false`；`tone: KitBadgeTone = KitBadgeTone.Error` |
| 事件 | 无（组件不派发事件） |
| 状态 | normal / pressed（不适用）/ disabled（跟随宿主禁用，不自造）/ loading（不适用） |
| 尺寸档 | dot 直径 `space.sm`(8)；数字态高 `size.icon.sm`(16)、内边距 `space.xs`、圆角 `shape.full`；字号 `type.label.sm` |
| 可访问性 | 数字并入宿主 `accessibilityText`（「未读 3 条」），不单独成焦点；dot 必须有语义文案 |
| 禁业务耦合 | 不内置「未读=消息」这类业务语义；`count` 只做展示，不做取数 |

### 4.12 Switch（开关，`KitSwitch`）

| 字段 | 值 |
|---|---|
| props | `checked: boolean = false`；`onLabel: string = ''`；`offLabel: string = ''`；`disabled: boolean = false` |
| 事件 | `onChange: () => void` |
| 状态 | normal / pressed（状态层）/ disabled / loading（切换中可置 loading 防抖，视觉上轨道内转圈） |
| 尺寸档 | md：轨道 `size.control.lg`×28；sm：36×20；滑块圆角 `shape.full`；选中色 `primary` |
| 可访问性 | 角色为可勾选控件（`accessibilityChecked` 类语义）；触控区 ≥48；`label` 作为朗读文案 |
| 禁业务耦合 | 不得内置持久化（写 preferences 是调用方的事）；不得在组件内做权限判断 |

### 4.13 Slider（滑块，`KitSlider`）

| 字段 | 值 |
|---|---|
| props | `value: number = 0`；`min: number = 0`；`max: number = 100`；`step: number = 1`；`disabled: boolean = false` |
| 事件 | `onChange: () => void`；`onChangeEnd: () => void` |
| 状态 | normal / pressed（滑块放大 1.15，120ms）/ disabled / loading（不适用） |
| 尺寸档 | 轨道高 `space.xs`(4)，滑块直径 `size.icon.md`(24)（触控区外扩至 48）；轨道圆角 `shape.full`；已选色 `primary`、未选 `surfaceVariant` |
| 可访问性 | 支持读屏增减手势；`accessibilityText` 含当前值；触控区 ≥48（滑块视觉可小） |
| 禁业务耦合 | 不内置单位换算（百分比/时间由调用方用 `formatValue` 处理）；不做播放进度绑定 |

### 4.14 Segmented（分段控制，`KitSegmentedControl`）

| 字段 | 值 |
|---|---|
| props | `items: string[] = []`；`selectedIndex: number = 0`；`isEnabled: boolean = true` |
| 事件 | `onSelect: () => void` |
| 状态 | normal / pressed / disabled / loading（整段置 loading 时禁用点击） |
| 尺寸档 | 高 sm 32 / md 40（`size.control.*`）；内边距 `space.sm`；选中块圆角 `shape.full`、底色 `primaryContainer` 或 `elev.2` |
| 可访问性 | 每段可聚焦，选中态用 `accessibilitySelected` 类语义；`disabled` 时不产生可聚焦节点 |
| 禁业务耦合 | `items` 由调用方给（不写死枚举语义）；不内置「切换即刷新数据」 |

### 4.15 TopBar（顶部栏，`KitTopBar`）

| 字段 | 值 |
|---|---|
| props | `title: string = ''`；`showBack: boolean = true`；`backEnabled: boolean = true`；`elevated: boolean = false`；`busy: boolean = false`；`actions: @BuilderParam` |
| 事件 | `onBack: () => void` |
| 状态 | normal / pressed（图标按压）/ disabled（`back=false` 时不渲染返回；`actions[i].disabled` 时禁点）/ loading（动作可置 loading） |
| 尺寸档 | 高 `size.bar`(56)；左右内边距 `space.lg`；标题 `type.title.lg`；图标 `size.icon.md`；图标触控区 ≥48 |
| 可访问性 | 标题为页面标题语义；每个图标 `accessibilityText` 取 label；返回键文案固定「返回」 |
| 禁业务耦合 | **必须是自定义 Row，不得改用 Navigation 的标题栏**（patterns 明确「不套 Navigation 顶栏」，见 §7-⑦）；不得内置搜索/菜单业务逻辑 |

### 4.16 输入控件（#13 增补：Switch / Checkbox / Radio / Slider）

| 名称 | 层 | props | 事件 | 状态 |
|---|---|---|---|---|
| `KitCheckbox` | atoms | `checked: boolean = false`；`indeterminate: boolean = false`；`label: ResourceStr = ''`；`disabled: boolean = false` | `onChange: () => void` | normal / pressed / disabled / indeterminate |
| `KitRadio` | atoms | `value: string = ''`；`selectedValue: string = ''`；`label: ResourceStr = ''`；`disabled: boolean = false` | `onChange: () => void` | normal / pressed / disabled / selected |

> `KitSwitch` / `KitSlider` 的契约见 §4.12 / §4.13——本节不重复列行，避免同一组件两张契约表各自漂移。

四者的共性口径：状态层一律「叠一层 `onSurface`@`AppTheme.state.{hover,pressed}`」，不给整节点改 `opacity`（§2.8）；
禁用态取 `state.disabledContent`；热区一律 ≥ `size.touch.min`(48vp)（§4.0 可访问性①）；事件只上报意图，状态由调用方回写（H3）。
`KitRadio` 取「受控单点」而非 `KitRadioGroup`：H3 禁止组件持有跨页状态，组语义由调用方把同一 `selectedValue` 传给组内各项组成；
将来若需要组内方向键轮转，再单独加 `KitRadioGroup`（组只转发事件、仍不持状态）。

### 4.17 反馈与菜单（#14 增补：Snackbar / Tooltip / Menu / Chip）

> **`KitSnackbar` 为 not-provided（#209）**：按 ADR 0012 决定 6 不提供实现（两档 pool=none，ADR 0009 §2），能力位 `snackbar=false`；下表该行是**历史契约**，保留以便对照。

| 名称 | 层 | props | 事件 | 状态 |
|---|---|---|---|---|
| `KitSnackbar` | molecules | `show: boolean = false`；`message: ResourceStr = ''`；`actionLabel: string = ''`；`duration: number = 4000` | `onAction: () => void`；`onHide: () => void` | hidden / shown（计时中或常驻）/ 动作按钮按下 / 无动作（actionLabel 为空） |
| `KitTooltip` | molecules | `text: ResourceStr = ''`；`placement: KitTooltipPosition = KitTooltipPosition.Above`；`duration: number = 1500`；`holdDuration: number = 500`；`isEnabled: boolean = true`；`content: @BuilderParam` | 无（组件不派发事件） | hidden / shown（悬停或长按）/ disabled（不弹） |
| `KitMenu` | molecules | `show: boolean = false`；`items: KitMenuItem[] = []`；`anchorX: number = 0`（**已废弃 #130**）；`anchorY: number = 0`（**已废弃 #130**）；`minMenuWidth: number = 0` | `onSelect: () => void`；`onClose: () => void` | normal / hover（状态层）/ pressed（状态层）/ focus（focus 状态层 + 1vp 焦点环）/ disabled（逐项）/ 选中（常驻状态层 + ✓） |
| `KitChip` | molecules | `label: ResourceStr = ''`；`variant: KitChipVariant = KitChipVariant.Assist`；`selected: boolean = false`；`isEnabled: boolean = true` | `onTap: () => void`；`onToggle: () => void` | normal / hover / pressed（状态层）/ disabled / selected（filter：secondaryContainer + ✓） |

四者的共性口径：hover / pressed 一律「叠一层 `onSurface`@`AppTheme.state.{hover,pressed}`」，不给整节点改 `opacity`（§2.8）；
禁用态取 `state.disabledContent`；热区一律 ≥ `size.touch.min`(48vp)（§4.0 可访问性①）；事件只上报意图（H3）。

- `KitSnackbar` 用 `@Prop show` 而非 `@Link`：H3 禁止组件持有跨页状态，自动消失只上报 `onHide`，由调用方回写；
  底部位移、动作按钮、时长都自绘（系统 Toast 三样都不可控），因此不走系统 Toast。
- `KitTooltip` 位置只有 Above / Below 两档（H4：不给任意像素定位），碰撞检测与跟手位移不做；文案走 `ResourceStr`，不自带动画库。
- `KitMenu` 的**载体（#130）是官方 `bindMenu`**：位置、边缘翻转、避让、点外关闭由系统菜单容器托管，本组件只给「画什么」
  （`@Builder menuBody()` 里的条目列表），宿主节点只占 0 尺寸（与 `KitBottomSheet` 的 0 尺寸宿主同一写法）。故 `.position()` 落位与
  `anchorX` / `anchorY` 已去掉，两个 prop **保留并标废弃**（传了不生效，只为不破坏调用方编译），锚点由绑定件在布局里的位置决定
  ——这是用户口径「能自动就别手写坐标」的落地；代价是组件不再能指定绝对坐标，#110 第 4 项登记的「锚点靠右 / 下边缘越界」这条
  已知限制随之消灭（不是把自绘碰撞修好了，是不再自绘位置）。
  受控口径随之变化：`show` 仍是显示的唯一入口，但**关闭由系统执行**（点外 / Esc / 选中后收起），经 `onWillDisappear` 回写
  `onClose`，调用方把 `show` 置 false 保持同步；不再有「Esc 只上报、菜单不自行收起」的旧行为。不实现路由 / 页面跳转 / 关闭策略
  （spec §4.0）；分隔线画 `KitDivider`，不另造线。
  键盘（#89 → #130 结论）：逐项 `onKeyEvent`（↑↓ / Home / End / Enter / Esc 自实现）**已移除**——系统菜单容器自带菜单键盘导航与
  Esc 关闭，两套并存会双处理，按「保留系统行为、删我们多余的处理」处置；逐项 `.focusable(...)` 与 `onFocus` / `onBlur` 保留
  （焦点环 = `state.focus` 状态层 + `AppTheme.strokeWidth` 描边，两处都取已有 token，不新增字面量）。
  ↑↓ 真实移动顺序 / 焦点环可见性 / Enter 触发 / Esc 收起**未人测**（实现者禁设备操作）——门禁 13 只判「元素在不在焦点链里」。
- `KitMenu` 几何对齐上游 v0_192（#110）：分隔线按 `menu/internal/_menu.scss:133-135` 的 `margin: 8px 0` 给上下各 8vp、
  左右不内缩（此前只有左右 8vp inset）；item 左右内边距按 `tokens/versions/v0_192/_md-comp-list.scss:152,225` 的
  `list-item-leading-space` / `list-item-trailing-space` 取 16 / 16vp（此前 12 / 24）。
  条目列表进 `Scroll`，高度上限 = 8 项 × 48vp = 384vp；**M3 / v0_192 都没有「菜单最大高度」token**，该值是按条目数
  估算的规格值，登记为**待补 token**（`MENU_MAX_VISIBLE_ITEMS`），不进 `tokens`（tokens 只收 md.sys 系统级档位）。
  **阴影来源（#130）**：容器阴影由系统菜单容器提供，本组件不再叠 `elevation.level2` 的 `.shadow()` 与层级线
  （`MenuOptions` 无 `shadow` 字段，MD3 level2 表达不了）；无阴影风格（harmony-next）在菜单浮层上同样退化为系统默认
  ——两套风格在菜单上的层级表达统一到系统件，属登记在案的能力退化，不假装 MD3 层级还在。- `KitChip` `selected` 只对 filter 生效，assist 传了也不生效（不给「存在却无效」的假态）。

### 4.18 导航与进度（#15 增补：NavigationRail / NavigationBar / Progress）

| 名称 | 层 | props | 事件 | 状态 |
|---|---|---|---|---|
| `KitNavigationRail` | organisms | `items: KitNavItem[] = []`；`selectedIndex: number = 0`；`isExpanded: boolean = false`；`showLabels: boolean = true`；`isEnabled: boolean = true` | `onSelect: () => void` | normal / pressed（state layer）/ disabled（逐项或整件）/ selected（pill=`secondaryContainer`、图标=`onSecondaryContainer`、label=`onSurface`） |
| `KitNavigationBar` | organisms | `items: KitNavItem[] = []`；`selectedIndex: number = 0`；`showLabels: boolean = true`；`isEnabled: boolean = true` | `onSelect: () => void` | 同上 |
| `KitProgress` | organisms | `value: number = 0`；`type: KitProgressType = KitProgressType.Linear`；`strokeWidth: number = 0`；`boxSize: number = 0`；`waveAmplitude: number = -1`；`trackGap: number = -1`；`barHeight: number = 0` | 无（组件不派发事件） | normal / 不确定循环（`AppTheme.reduceMotion` 为真时退化为静态条）；**无 disabled / 无 loading**——进度是只读展示，不存在禁用语义，不造假态 |

`KitNavItem`（纯数据，导航条与导航栏共用，不是组件）：`{ label；symbol?（系统符号）；glyph?（文本字形，`symbol` 缺省时生效）；badge?（>0 才显示）；badgeDot?；disabled? }`。

三条边界（本批最容易混用的地方）：

- **NavigationBar ≠ Tabs**：Tabs 是「同一页内切内容」（有内容槽、会换可见内容区）；NavigationBar 是「切顶层目的地」
  （**不收内容槽**、不切换内容、只回调 `onSelect`）。把导航栏当 Tabs 用（塞内容槽）会让「当前页」与「当前内容」
  两份状态打架；把 Tabs 当导航栏用会让页面壳被内容槽掏空。两者刻意不给对方的能力。
- **Progress ≠ Spinner**：`KitSpinner` 只做不确定的**圆形**（系统 `LoadingProgress`，承载不了 `value`）；
  `KitProgress` 的 Ring 档是**确定的圆形**、Linear 两档是线性进度。不确定的圆形继续用 `KitSpinner`，
  不拿 Progress 拼转圈。三档合成一个 `type` 枚举而不是 `type + indeterminate` 两个 prop，是为了不给
  「对 Ring 无效」的 `indeterminate` 留一个存在却 no-op 的假 prop。
- **波浪（M3 Expressive，#200）**：`waveAmplitude` -1 = token（官方 `ActiveWaveAmplitude` 3vp）、**0 = 直线**、>0 覆盖；
  实际振幅还乘官方包络（`value` ≤10% 或 ≥95% 归 0）。容器高 0 = 自动 = 轨道厚 + 2×振幅 = 10vp
  （官方 `LinearContainerHeight`）；`trackGap` -1 = 官方 `TrackActiveSpace` 4vp、0 = 贴合，只作用于线性确定档。
  官方环形波浪（1.6dp / 15dp）与环形 gap 本笔不做（环形需整环自绘），不确定档的 gap 也不做（本仓单片段简化），
  逐条登记在 `Progress.ets` 头注释与 `docs/facts/md3-progress-indicator.md`。
- **都不实现路由**：点选只上报 `onSelect(index)`，选中态由调用方回写（H3 禁组件持跨页状态）；
  目的地页面怎么打开（Navigation 栈 / router / 状态驱动）不属组件职责（§4.0 禁业务耦合）。

计量口径（重要，别当成 token 对拍）：rail 80/256vp、rail pill 56×32、bar 高 80vp / pill 64×32、
progress 轨道与环宽 4vp / 环 48vp —— 这些是 **M3 组件级规格值，不是 md.sys token**。
`@material/web@2.5.0` 不含 navigation rail / navigation bar 组件（该包内这些路径实测 404）。
**更正（#113）**：进度组件**有**组件级 token 文件，本节此前写的「包内进度 token 路径实测 404」是**错述**——
`tokens/versions/v0_192/_md-comp-linear-progress-indicator.scss` 与 `_md-comp-circular-progress-indicator.scss`
都是 jsdelivr 直读 200（文件头 `Design system version: v0.192`）。真缺口是这层
`md.comp.linear-progress-indicator.*` / `md.comp.circular-progress-indicator.*` **组件级 token 未入本仓 `tokens/`**
（`tokens/` 只收 md.sys 系统级档位），故几何仍由 `spacing` 组合、不对拍 token 表；取值与版本钉结论见
`docs/facts/md3-progress-indicator.md`。
- linear：`track-height` 4px、`active-indicator-height` 4px、`track-color` = `surface-container-highest`、两档 shape = `corner-none`；
- circular：`size` **48px**、`active-indicator-width` 4px。**本仓环径钉 48vp = v0_192**；现行 M3（Compose
  `CircularProgressIndicatorTokens.Size`）已是 **40dp**，改 40 等于换 token 基线，属拍板项。
线性不确定档仍是本仓简化（单片段占轨 30% 匀速平移；上游为两段 `scaleX` + `translate`）；确定档已补 4vp 停止点，
**轨道与指示条之间的 gap 未做**——官方 `Progress` 的 `LinearStyleOptions` 只有 strokeWidth / strokeRadius / scanEffect，
无分段或 gap 入参（SDK `progress.d.ts:424`），要画必须把轨道改成自绘分段，属「官方件 vs 自绘」的保真权重取向，
登记为待拍板。
几何一律由 `spacing` 组合：80 = `xxl×2 + lg`、256 = `xxl×8`、56 = `xxl + xl`、32 = `xxl`、64 = `xxl×2`、48 = `xl×2`、4 = `xs`；
三个文件无字面色值 / 无裸 opacity / 无裸像素。

### 4.19 抽屉与侧板（#28 增补：Drawer / SideSheet）

| 名称 | 层 | props | 事件 | 状态 |
|---|---|---|---|---|
| `KitDrawer` | organisms | `open: boolean = false`；`isModal: boolean = false`；`title: string = ''`；`content: @BuilderParam` | `onClose: () => void` | hidden（`open:false`）/ 标准常驻（自绘面板，宿主放进 Row，无遮罩）/ 模态（系统侧边半模态：系统遮罩 + 系统侧边转场 + 材质自动生效） |
| `KitSideSheet` | organisms | `open: boolean = false`；`isModal: boolean = false`；`title: string = ''`；`sheetWidth: number = 0`；`content: @BuilderParam` | `onClose: () => void` | hidden / 标准常驻右侧（自绘面板，无遮罩、无投影）/ 模态（系统侧边半模态，材质自动生效）/ 宽度夹紧到 [240, 400] |

两条计量口径（都是**官方行为/尺寸规范，不是 md.sys token**，故不进 tokens 表）：

- `KitDrawer` 宽度**只有一档 360vp**：M3 navigation drawer specs 的 Container width = 360dp、Container shape = 0,16,16,0dp；
  material-web v0_192 的 `labs/navigationdrawer/internal/_navigation-drawer.scss` 同样写 `container-width: 360px`、
  `container-shape: 0 16px 16px 0`、`transition: 0.25s` + standard easing。故**不提供宽度入参**（H4）——
  官方只给一个宽度，多一档就是没有出处的假档。
- `KitSideSheet` 宽度**可配但有官方上限**：M3 side sheets specs 只给 Max-width 400dp、Margins (when detached) 16dp、
  Start/end padding 24dp，**未给固定宽度**；`@material/web@2.5.0` 实测无 side sheet 组件与 token 文件（包内 side-sheet 文件 0 个）。
  三段取值：默认 320 / 下限 240 / 上限 400（官方 Max-width 硬夹紧）。**默认与下限是按行为规范自行定档**，不是上游值。

模态档载体（#53）：两个组件的模态档都改为 `bindSheet` + `preferType: SheetType.SIDE`（官方侧边半模态：
全屏高、无 `detents` / `dragBar`、转场不可自定义、只支持右滑关闭、LTR 下从右向左进入；**系统只给右侧落位、
没有左右选择**——`KitDrawer` 的左抽屉几何在模态档不再原位，属载体带来的已知几何差异，只能人测）。
材质走 `SheetOptions.systemMaterial` + `AppMaterial.resolve()`，组件内固定 `Thick`；标准档（`isModal:false`）
**仍是常驻自绘面板**：半模态是瞬态浮层，表达不了常驻侧栏/侧板，也不在官方生效位。

两者都不实现路由、不收导航数据：内容槽由宿主注入，关闭只上报 `onClose`（H3）；模态档的遮罩与右滑关闭由系统半模态接管（`onDisappear` 回写）；
热区由内容槽保证 ≥ `size.touch.min`(48vp)。几何一律 spacing 组合：360 = `xxl×11+sm`、320 = `xxl×10`、
240 = `xxl×7+lg`、400 = `xxl×12+lg`；两个文件无字面色值 / 无裸 opacity / 无裸像素。

### 4.20 基础原子与补充分子（§4.1–§4.19 未单列，契约同级）

> 本节中 `KitSkeletonBar` 与 `KitCardHeader` 为 **not-provided（#209）**：按 ADR 0012 决定 6 不提供实现（两档 pool=none，ADR 0009 §2），能力位分别为 `skeleton=false` / `cardHeader=false`；它们的契约行是**历史契约**，保留以便对照。
>
> 这 7 个组件在 #13–#49 的各批里落地，此前 §4 未单列，导致 spec 只覆盖 25 个组件而 §1 还写着 28。
> 本节补齐到 **31 个**：`props` / `事件` 两行与源码逐字段一致（第 15 道门禁守），逐组件说明与最小示例见 `docs/api/kit-*.md`。

| 名称 | 层 | props | 事件 | 状态 |
|---|---|---|---|---|
| `KitText` | atoms | `content: string = ''`；`textScale: KitTextScale = KitTextScale.BodyMedium`；`tone: KitTextTone = KitTextTone.OnSurface`；`horizontalAlign: TextAlign = TextAlign.Start`；`maxTextLines: number = 0` | 无（组件不派发事件） | 无状态（展示型） |
| `KitIcon` | atoms | `symbol: Resource \| undefined = undefined`；`glyph: string = ''`；`iconSize: number = 0`；`tone: KitTextTone = KitTextTone.OnSurfaceVariant` | 无（组件不派发事件） | 无状态（展示型） |
| `KitDivider` | atoms | `vertical: boolean = false`；`insetStart: number = 0`；`insetEnd: number = 0` | 无（组件不派发事件） | 无状态（展示型） |
| `KitSkeletonBar` | atoms | `widthValue: string = '100%'`；`barHeight: number = 0`；`barRadius: number = 0` | 无（组件不派发事件） | 无状态（展示型） |
| `KitCardHeader` | molecules | `title: string = ''`；`subtitle: string = ''`；`badgeCount: number = 0`；`actionLabel: string = ''`；`isEnabled: boolean = true` | `onAction: () => void` | normal / pressed / disabled |
| `KitFormField` | molecules | `label: string = ''`；`value: string = ''`；`placeholder: string = ''`；`helper: string = ''`；`error: string = ''`；`isEnabled: boolean = true` | `onChange: () => void` | normal / focused / disabled / error |
| `KitSectionList` | molecules | `sections: KitSection[] = []`；`selected: string = ''` | `onItemTap: () => void` | normal / pressed / selected |

> 组件数：**31**（§4.1–§4.15 的 15 个 + #13/#14/#15/#28 增补 + §4.20 的 7 个基础原子与分子）；其中 §4.10 Toast 已判定并入 §4.17 `KitSnackbar`（#90）。
> 状态以 §0.1 登记表为准；按批次看：#13 增补见 §4.16、#14 见 §4.17、#15 见 §4.18、#28 见 §4.19，基础原子与补充分子见 §4.20。

---

## 5 动效规范

### 5.1 时长选档

| 档位 | token | 用途（穷举，不许新用途） |
|---|---|---|
| 微交互 | `motion.duration.short2` = 100ms | 按压状态层、图标变色、Switch 滑块位移、Slider 滑块放大 |
| 短过渡 | `motion.duration.short4` = 200ms | Snackbar 进出、Badge 出现/消失、Segmented 选中块移动、Tabs 指示条、主题切换 |
| 中过渡 | `motion.duration.medium1` = 250ms | Dialog/BottomSheet 进出、Tab 页切换、列表项进入（仅首屏） |

> **Dialog / BottomSheet 的进出场（250ms）由官方系统转场代管，本库不自证**（#109）：两者的进出场都发生在系统载体上——`KitDialog` 用 `promptAction` 的弹窗容器（`Dialog.ets` 组件内 0 处动画），`KitBottomSheet` 用 `bindSheet` 载体（`BottomSheet.ets` 组件内 0 处动画），时长与曲线由系统转场决定，本库既无法覆盖也无法断言；这一条只能人测。

### 5.2 唯一主曲线

`motion.easing.standard = cubic-bezier(0.2, 0, 0, 1)`（官方 `_md-sys-motion.scss` v0_192 的 `easing-standard`，见 <https://m3.material.io/styles/motion/easing-and-duration/tokens-specs>）。组件默认只用 standard，需要减速时取 `motion.easing.standardDecelerate`；10 条官方 easing 全部落 token，**不再用 `Curve.EaseInOut` 这类平台枚举近似**（`Curve.EaseInOut` ≡ cubic-bezier(0.42, 0, 0.58, 1)，与 standard 语义不同）。

动效属性只允许：`opacity`、`translate`、`scale`、`background`/`borderColor` 颜色值。禁止对 `width/height/margin` 做动画（会触发重排，长列表掉帧）。

### 5.3 系统「减少动效」降级

单一入口：`motionPolicy()`（一个只读适配层），返回 `{ reduce: boolean }`。**组件不得各自读系统设置**，只读 policy。

| 场景 | 正常 | 减少动效（`reduce = true`） |
|---|---|---|
| 状态层/颜色变化 | 120ms 交叉淡入 | 0ms 直接切换（无过渡） |
| Dialog / BottomSheet 进出 | 240ms 位移+淡入 | 0ms 直接显隐（不做位移，不淡入） |
| Snackbar 进出 | 200ms 淡入 + `spacing.sm` 位移 | 0ms 直接显隐；停留时长不缩短 |
| Tabs / Segmented 选中块移动 | 180ms 位移 | 0ms 跳到位 |
| 列表进入/滚动相关动效 | 按各组件定义 | 全部取消（不降级成更慢的动画） |
| 进度/加载转圈 | 持续旋转 | **不取消**（这是状态指示，不是装饰；若系统另有「禁用动画」语义，按 TBD-1 实测结果处理） |

规则：`reduce=true` 时**时长一律取 0，曲线保留 token 不变**（便于快照比对与将来恢复）；不得实现成「把 240 改成 100」这类折中。

未核验（TBD-1）：「减少动效」在 HarmonyOS 上的读取 API 尚未实测。候选方向：`@ohos.accessibility` 的能力查询、系统无障碍设置项、或配置项透传；在确认前实现必须只依赖 `motionPolicy()` 适配层，**适配层内部如何取值为实现阶段的核验任务**，本文件不指定 API，也不许在组件里直接调系统接口。

---

## 6 与既有资产的关系（复用，不重写）

### 6.1 三份既有契约的引用方式

| 既有文件 | 本文怎么用 | 不做什么 |
|---|---|---|
| `rules/ui-component-contracts.md` | 组件级重写仍按它的**八字段骨架**逐行填；本文 §4 提供「ArkUI 目标组件」这一格的目标形态（如 `packages/md3/kit/src/main/ets/atoms/Button.ets`） | 不替代、不改写它的字段顺序与验收点规则；不复制它的 Top50 表 |
| `rules/ui-arkui-patterns.md` | 页面级仍按 9 模式选骨架；本文 §6.2 只声明「哪个模式由哪些 kit 组件承载」 | 不复制骨架代码、不改它的页数/覆盖率数字、不新造第 10 个模式 |
| `rules/ui-props-mapping.md` | 属性级改写仍只查它的 `compose → arkui` 列；本文 token 的单位规则与它一致（`dp→vp`、`sp→fp`） | 不在本文重抄属性表；不发明新的 ArkUI 属性名 |

### 6.2 9 个实测模式 → kit 组件承载

模式编号、页数与「是否可生成」沿用 `rules/ui-arkui-patterns.md` §模式总览（[ui-arkui-patterns.md:22-34](../../../rules/ui-arkui-patterns.md)），此处只补承载关系。

| # | 模式 | 页数 | kit 承接组件 | 槽位接入点 | 明确不承接 |
|---|---|---|---|---|---|
| 1 | 页面壳 / 路由委托 | 82 | Loading（首帧）、Snackbar（宿主挂一次） | 壳层无 UI 结构槽；Loading 作为唯一首帧占位 | 不承接顶栏（壳层不许持有）、不承接内容组件 |
| 2 | 列表浏览页 | 39 | TopBar、ListItem、Card、Loading、Badge | 顶栏槽 ← TopBar；行槽 ← ListItem / Card；首帧 ← Loading；未读数 ← Badge | 分页协议、滚动位置恢复、行内业务排版（61% 自定义行） |
| 3 | 设置项列表页 | 27 | ListItem、Switch、Slider、Segmented、SearchBar、Badge | 行槽 ← ListItem（开关行 = ListItem + Switch，滑块行 = ListItem + Slider，分段行 = ListItem + Segmented）；搜索槽 ← SearchBar | 设置值持久化、搜索过滤、分组吸顶 |
| 4 | Tab 分页容器 | 21 | Tabs（+ 每页复用模式 2 的组合） | 页签数据 ← Tabs.tabs；页内容槽 ← 模式 2 实例 | 页签与列表滚动联动、切页动画之外的跨页滚动位置共享 |
| 5 | 弹层宿主页 | 20 | Dialog、BottomSheet、Button、ListItem | 弹窗槽 ← Dialog；半模态槽 ← BottomSheet；按钮行 ← Button + ListItem（选项行） | 多 detent 档位、玻璃背板、弹层间互斥与队列仲裁 |
| 6 | 详情滚动页 | 10 | TopBar、Card、Button、Badge | 顶栏槽 ← TopBar；卡片堆叠 ← Card；底部操作区 ← Button；状态角标 ← Badge | 富文本正文排版、封面比例策略 |
| 7 | 搜索页 | 9 | SearchBar、ListItem | 搜索框槽 ← SearchBar；结果行槽 ← ListItem | 关键词高亮（Text+Span 页面逻辑）、搜索历史、语音 |
| 8 | 自绘 / 阅读画布（不生成） | 9 | TopBar（可选返回）、Loading | 只有外壳可用 kit；正文槽不设模板 | 画布正文渲染、翻页动画、双指缩放、书签定位 |
| 9 | 播放器页（不生成） | 5 | TopBar、Slider（进度）、Button（控制）、BottomSheet（队列） | 控制条 ← Button 组 + Slider；播放队列 ← BottomSheet；顶栏 ← TopBar | 解码/播放控制、歌词时间轴与同步、封面 morph 动画、后台播放 |

合计覆盖：9 个模式全部有承载关系；其中 7 个机械模板（模式 1-7）由 kit 组件 + 页面骨架组成，2 个专用模式（8、9）只承接外壳，**正文/媒体栈不在 kit 范围内**。

### 6.3 落地顺序（与既有顺序声明不冲突）

`rules/ui-arkui-patterns.md` §顺序声明要求「先组件、后模板」（[ui-arkui-patterns.md:393-398](../../../rules/ui-arkui-patterns.md)）。kit 在这条顺序前面再加两道，方向一致：

1. **tokens**（§2）→ 2. **theme**（§3）→ 3. **基础组件**（§4 的 15 个）→ 4. **Top50 业务组件**（按 `ui-component-contracts.md` 用 kit 基础件拼）→ 5. **页面模板**（9 模式）→ 6. **逻辑行人工补**。

硬约束：**kit 的 15 个基础件 ≠ Top50 全量**。`TextCard` / `NormalCard` / `GlassCard` / `SelectionItemCard` 等 Top50 业务件必须「用 kit 的 Card 基座 + 槽派生」，不允许另写一套卡片；同理 `MediumTonalButton` 系列必须派生自 `Button` 的 variant/size，而不是新组件。

---

## 7 与既有契约的冲突与裁决

冲突一律以既有契约为准；下表每条都写明依据行号与本文的收敛方式。

| # | 冲突 / 边界 | 既有契约（依据） | 本文裁决 |
|---|---|---|---|
| ① | 命名层：既有用 Compose 侧名（`AppAlertDialog`、`AppModalBottomSheet`、`ClickableSettingItem`），本文用 ArkUI 目标侧名（`Dialog`、`BottomSheet`、`ListItem`） | [ui-component-contracts.md:48-80](../../../rules/ui-component-contracts.md) | 两套名各归其层：Compose 名只出现在组件重写契约，kit 名只出现在目标侧代码与本文；映射由 `ui-component-contracts.md` §4 的 Top50 清单逐条登记，**不新建第三套命名** |
| ② | 骨架字段数：契约规定八字段「顺序固定，不得增删」 | [ui-component-contracts.md:29-33](../../../rules/ui-component-contracts.md) | 本文的六段（props/事件/状态/尺寸/可访问性/禁业务耦合）是**库设计规格**，不替代组件契约；单组件重写仍填八字段，其中「ArkUI 目标组件」格写 `kit/<Name>` |
| ③ | Dialog 可见性：契约判定「布尔 show 不能直译，需 `dialogController.open()/close()`」，且 `show=false` 时完全不创建节点 | [ui-component-contracts.md:57-58](../../../rules/ui-component-contracts.md) | 照办：本文 `Dialog` 只给 `controller`，**不提供 `show: boolean`**；需要受控写法的调用方在宿主侧适配，kit 内不做双向布尔 |
| ④ | BottomSheet 能力：契约判定只有两档高度可近似，detent 曲线/玻璃背板/跨弹层 registry 不可自动 | [ui-component-contracts.md:66-69](../../../rules/ui-component-contracts.md) | 照办：本文只承诺 `medium/large` 两档、不承诺像素与曲线、不承接跨弹层队列与窗口级注册表（写入 §4.5 禁业务耦合列） |
| ⑤ | 分割线归属：契约判定「上一项画线」是父容器职责，`List` 层统一处理 | [ui-component-contracts.md:75-80](../../../rules/ui-component-contracts.md) | 照办：本文 `ListItem` 的 `divider` 只提供「是否留出分隔位置」的语义，实际线由父 List 以 `size.stroke` 画；kit 不提供 `SplicedColumnDivider` |
| ⑥ | 字面量 vs patterns 的必填样式：patterns 的「必填样式」列用 `padding(16.dp)`、`height(48.dp)`、`fontSize = 14.sp` 等 Compose 侧字面量 | [ui-arkui-patterns.md:48](../../../rules/ui-arkui-patterns.md)、[:87](../../../rules/ui-arkui-patterns.md)、[:145](../../../rules/ui-arkui-patterns.md)、[:330](../../../rules/ui-arkui-patterns.md) | 不冲突但要有承接：这些数字是 Compose 侧取值，kit 侧 token 刻意覆盖同一组值（8/12/16/48 → `space.sm`/`space.md`/`space.lg`/`size.row.md`；14/16sp → `type.label.lg`/`type.body.lg`），**不改 patterns 的数字，也不在 kit 里写字面量**（H1） |
| ⑦ | 顶栏形态：patterns 判定「不套 Navigation 顶栏」，壳层不持有 UI 结构 | [ui-arkui-patterns.md:26](../../../rules/ui-arkui-patterns.md)、[:43](../../../rules/ui-arkui-patterns.md) | 照办：本文 `TopBar` 明确为自定义 Row 组件，禁止改用 Navigation 标题栏（写入 §4.15 禁业务耦合列） |
| ⑧ | 属性级：`arkui` 列只写纯符号、单位 `dp→vp`/`sp→fp`、禁中文 | [ui-props-mapping.md:6](../../../rules/ui-props-mapping.md)、[:17](../../../rules/ui-props-mapping.md) | 照办：token 名与资源键只用符号；字号只走 fp（§2.4）；本文不重抄任何属性名，属性改写一律回查该表 |

结论：**没有需要推翻既有契约的冲突**；冲突集中在「命名层」与「字段数」两点，已按上表分层收敛。若后续发现必须改既有契约，先改契约并留痕，再改本文。
---

## 8 验收

> 本节定义的是**目标验收**：kit 目前**部分落地**（`tokens/`、`theme/`、atoms 11 / molecules 9 / organisms 11；demo 已按种类分页：Home 导航 + Atoms / Molecules / Organisms / Material + Elevation 六页；固定坐标 gallery 与检查脚本未建），条目现在不可执行；落地后按本文建 gallery 与检查脚本，逐条转成可跑用例。**现状**：仓库里已有 token/theme、27 个契约组件（`scripts/facts-report.mjs` 现算 31 个 struct，含 4 个 internal 原子）与 6 个 demo 页，但页面模板、ui-check 用例页、scripts 检查器都没有——不要以为这些检查已经在跑。

### 8.1 视觉快照点

快照由 `apk2hap ui-check --snapshots <dir>` 产出（默认 `out/ui-check/<bundle>`）；`--snapshots` **只写不做基线比对**，所以「快照点」= 一组命名固定的必拍画面，比对靠人工或后续工具（TBD-3）。

命名：`<route>/<component>-<variant|size>-<state>-<theme>.png`，由分页 route 划分目录（`atoms` / `molecules` / `organisms` / `material` / `elevation`；旧的 `kitdemo` 作废），文件名里的四段必须齐。

最小必拍集（每组件每主题都拍；全量 = 变体 × 状态全交叉，暂不作为门槛）：

| 组件 | 变体/尺寸取样 | 状态取样 | 张数（×2 主题） |
|---|---|---|---|
| Button | filled-lg / tonal-md / outlined-md / text-sm / elevated-md | normal、disabled、loading | 5 × 3 = 15 |
| Card | elevation 0 / 1 / 3 | normal、selected | 3 × 2 = 6 |
| ListItem | 单行 / 双行 / 带 trailing | normal、selected、disabled | 3 × 3 = 9 |
| Dialog | 无 body / 有 body | normal、confirmEnabled=false | 2 × 2 = 4 |
| BottomSheet | medium / large | normal | 2 |
| Tabs | 3 页签 / 可滚动 8 页签 | normal、含 Badge | 2 × 2 = 4 |
| SearchBar | 空值 / 有值+取消 | normal、focused | 2 × 2 = 4 |
| Loading | inline-md / overlay-lg | loading | 2 |
| Snackbar | 纯文本 / 带 action | normal | 2 |
| Badge | dot / count / 上限 99+ | normal | 3 |
| Switch | md / sm | on、off、disabled | 2 × 3 = 6 |
| Slider | 带 showValue / 不带 | normal、disabled | 2 × 2 = 4 |
| Segmented | 2 段 / 4 段 | normal、selected、disabled | 2 × 3 = 6 |
| TopBar | 带返回+2 动作 / 仅标题 | normal、滚动后 elevation | 2 × 2 = 4 |

判据（每张）：① 两种主题都拍；② 组件边界在快照里的位置与 gallery 固定布局一致（同 route 同坐标，便于肉眼 diff）；③ 大字模式下（系统字体 200%）至少重新拍一次 Button / ListItem / TopBar 三张，确认不截断。

> **elevation 档位覆盖现状（2026-12-05 更新）**：`level0..5` 六档已在 `packages/md3/kit/src/main/ets/tokens/styles/md3.tokens.json` 与 `packages/md3/kit/src/main/ets/theme/AppTheme.ets` 定义，但生产组件的 `.shadow()` 调用点只有三处：`atoms/Button.ets:166`（elevated 按交互态取 `level1` / `level2`，disabled 与非 elevated 走 `level0` 零阴影档）、`organisms/Card.ets:94`、`organisms/TopBar.ets:74`；`level3/4/5` 当前**生产组件**零调用点（仅 elevation 阶梯页 `demo/entry/src/main/ets/pages/Elevation.ets` 六档全挂），**不记为已验收**，须由新增快照点 `elevation-ladder` 实测后另记：路径口径 `elevation/elevation-ladder-md-normal-light.png`（component=`elevation-ladder`、variant=`md`、state=`normal`、theme=`light`），画面为六块同尺寸挂六档 + 打印六行 `{radius,offsetY,color}` 与 tokens 逐档比对。

> **未验收项登记（2026-12-04）**：Spinner、Badge error 色阶、Dialog、Material 三档、HarmonyShowcase 系统组件 5 类未纳入本批实测矩阵，**不记为已验收**，留待下一批。

### 8.2 可达性用例（ui-check 能定位并点达）

**硬事实（决定验收怎么写）**：`ui-check` 的 `enter` 只支持 `{"type":"start"}` 与 `{"type":"tap","x":<number>,"y":<number>}`，**没有按 id/文本定位的点击**（[src/device/ui-check.ts:1006-1022](../../../src/device/ui-check.ts)）。因此「能定位并点达」只能这样实现：

1. 建**固定坐标的组件用例页**（route 名 `atoms` / `molecules` / `organisms` / `material`，与 demo 分页同名；旧的 `kit-gallery` / `kitdemo` 作废），每个组件放在**固定坐标的格子**里；坐标来源是同一台设备的 `hdc dump` 输出（`bounds` 字段），不是手算。
2. 每个组件一条 route，`enter` 用上一步校准出的 `tap` 坐标；`expectKey` 指向 expect.json 里该组件的一组阈值。
3. 判定靠 expect.json 的字段：`minNodes`、`minTextNodes`、`litPct`、`mustContainTypes`、`forbidLog`，以及动作前后 dump 的归一化 diff（字段含 `type/bounds/text/originalText/checked/selected/childCount`，[src/device/ui-check.ts:544](../../../src/device/ui-check.ts)）——**开关/分段/页签的选中变化用 `checked`/`selected` 落到 diff 里**，不要只截图看看。

示例（坐标是占位值，落地时用 dump 校准后替换）：

```json
[
  { "route": "atoms", "enter": null, "expectKey": "atoms-first-screen" },
  { "route": "atoms/switch", "enter": { "type": "tap", "x": 540, "y": 812 }, "expectKey": "switch-toggle" },
  { "route": "atoms/button", "enter": { "type": "tap", "x": 360, "y": 420 }, "expectKey": "button-open-dialog" }
]
```

```json
{
  "atoms-first-screen": { "minNodes": 40, "minTextNodes": 15, "litPct": 0.98, "mustContainTypes": ["Text"], "forbidLog": [] },
  "switch-toggle": { "minNodes": 40, "minTextNodes": 15, "litPct": 0.98, "mustContainTypes": ["Toggle"], "forbidLog": [] },
  "button-open-dialog": { "minNodes": 40, "minTextNodes": 18, "litPct": 0.98, "mustContainTypes": ["Dialog"], "forbidLog": [] }
}
```

坐标纪律（必须写进 gallery 的 README，否则用例不可复现）：

- `tap` 是**设备像素**，与实例分辨率、系统字体缩放、显示大小绑定；换设备/改缩放后**全部坐标重算**，不许沿用。
- 校准流程三步：`hdc shell uitest dumpLayout`（或 `ui-check` 的首屏 dump）取组件 `bounds` → 取中心点 → 写回 routes.json；坐标与 `expectKey` 一起接受 review。
- `mustContainTypes` 里的类型名（如 `Toggle`、`Dialog`、`Slider`）取 dump 输出里的实际组件类型，**以首次实测为准，不许按经验猜写**；`ui-check` 的默认值只有 `["Text"]`，猜错会直接判 FAIL。
- 每个组件至少一条「点得动且状态变了」的用例（Button 点击开 Dialog、Switch 切换、Segmented 换段、Tabs 切页、SearchBar 输入后 onClear），以及一条「disabled 点不动」的用例（diff 必须为空）。

每个组件的可达性必备项（六项，逐条打勾）：

1. 触控区 ≥ `size.touch.min`（48vp），dump 里 `bounds` 高度/宽度都成立；
2. 图标/纯图标元素有 `accessibilityText`，dump 里能看到对应文本；
3. 可交互元素在 dump 里可聚焦（不是被父 `accessibilityGroup` 吞掉且自身无文案）；
4. 文案不截断（大字模式 200% 下 `originalText` 完整）；
5. 选中/勾选语义落到 `checked`/`selected`（不是只改颜色）；
6. disabled 时点击不产生 diff（真禁用，而不是「看着灰但仍然响应」）。

### 8.3 「token 里不许出现字面量」静态检查

检查对象：`packages/md3/kit/src/main/ets/atoms/**/*.ets`、`packages/md3/kit/src/main/ets/molecules/**/*.ets`、`packages/md3/kit/src/main/ets/organisms/**/*.ets`。
白名单（唯一允许字面量的地方）：`packages/md3/kit/src/main/ets/tokens/**`、`packages/md3/kit/src/main/ets/theme/**`。

| 规则 | 正则（命中即违规） | 说明 |
|---|---|---|
| K1 颜色 | `#[0-9a-fA-F]{3,8}\b`、`0x[0-9a-fA-F]{6,8}\b`、`Color\.[A-Z][A-Za-z]+` | 只许引用 `AppTheme.color.<角色>` 常量；不得出现色值字面量，也不得出现 `$r('app.color.…')`（`Color.Transparent` 也不许，改用 `surface` 加透明度 token） |
| K2 尺寸/字号 | `(?<![A-Za-z0-9_$])(width|height|size|padding|margin|space|fontSize|fontWeight|borderRadius|gap)\s*[(:]\s*-?\d+(\.\d+)?` | 只许 token 或档位；`width('100%')` 走白名单 |
| K3 动效 | `cubic-bezier\(`、`\d+\s*ms\b`、`duration\s*[(:]\s*\d+` | 只许 `motion.duration.*` 与 `motion.curve.standard` |
| K4 透明度 | `opacity\s*[(:]\s*0?\.\d+` | 只许 `state.*` token（即 token 的 `state` 段 → `AppTheme.state.<名>`：`disabled` / `disabledContent` / `pressed` / `scrimSheet` / `scrimDialog`） |
| K5 业务词 | 组件目录内的中文业务词（书、章节、收藏、播放、书架、目录、阅读、下载、缓存） | 词表维护在 kit 根 `forbid-words.txt`（随 `scripts/` 一起建，见 TBD-5），命中需在注释里写明「这是示例文案」才放行 |

白名单字面量（K1-K4 都不判）：`0`、`1`、`-1`、`'100%'`、`100%`；纯注释行与纯类型声明行不判 K3（其中不含实际动效取值）。

判据与退出码：命中 0 处 → `exit 0`；命中 ≥1 → `exit 1`，逐条输出 `file:line:rule:命中片段`；缺目录/参数错 → `exit 2`。建议落点为 `scripts/check-kit-tokens.mjs`，并配 `tests/check-kit-tokens.test.ts` 的正例/反例夹具（反例必须能红，否则是空转）。

已知盲区（必须写进脚本注释）：`lint-arkts` 只检查**编译图内**的 `.ets`，孤儿文件是覆盖盲区（issue #16），所以这条规则**不能挂到 lint-arkts 上等它兜**，必须自己做目录级扫描。

### 8.4 组件完成定义（DoD）

1. 契约逐字段对齐本文 §4 对应小节（props 名、默认值、事件名、状态集合、尺寸档、可访问性、禁业务耦合七项都有落地）；
2. H1-H4 四条硬规则全过，§8.3 检查 `exit 0`；
3. gallery 里两套主题 + 必拍快照齐（§8.1）；
4. ui-check 的「点得动 / disabled 点不动」两组用例 `exit 0`（§8.2）；
5. 大字模式（200%）下 Button / ListItem / TopBar 不截断；
6. 在 `ui-component-contracts.md` 的 Top50 清单里，凡由该组件承载的条目，「ArkUI 目标组件」格已回填 `kit/<Name>`。

---

## 9 未决、未核验与风险

| 编号 | 事项 | 现状 | 处置 |
|---|---|---|---|
| D-20261203-01 | 是否确认 Material 3 为第一套风格 | **已确认 2026-12-04**：Material 3 为第一套风格 | 本文只用 M3 作默认 token 值，组件契约不含 M3 专有分支；换风格只换 token 表 + theme 映射（§3） |
| TBD-1 | 系统「减少动效」开关的读取 API | 未实测 | 只经 `motionPolicy()` 适配层；适配层内部取值是实现阶段核验任务，不许在组件里直连系统接口 |
| TBD-2 | theme 切换 API 的真机实测 | 未实测（现实现不用 `WithTheme` / `ColorMode`，实际用 `AppStorage` + `@StorageProp('md3.revision')`） | 阻塞点：真机两主题切换实测证据不足；补齐实测证据后才把该口径写成已证结论 |
| TBD-3 | 视觉基线 diff | `ui-check` 只写快照不做基线比对 | 先人工比对；要自动化需另做基线比对工具，不在本文件承诺 |
| TBD-4 | gallery 坐标与设备绑定 | `enter.tap` 用设备像素 | 换设备/换缩放必须重算坐标（§8.2 坐标纪律）；坐标与 expectKey 一起 review |
| TBD-5 | kit 落地进度 | **kit 已 HAR 化，demo 为消费方**（`demo/entry/oh-package.json5` → `"@arkui-kit/md3": "file:../../out/har/md3.har"`）；`scripts/check-kit-tokens.mjs` 与 §8.3 token 检查、§8.2 ui-check 用例仍缺 | 补检查脚本与 ui-check 用例；设备侧自动验收已停（用户接管点击与样式测试） |
| TBD-7 | HAR 化 | 包形态已建（`@arkui-kit/md3` 0.1.0），尚未发布 ohpm；`check-kit-imports` 已建，`check-kit-tokens` 未建（见 TBD-5） | 发布前确认 `packages/md3/kit/Index.ets` 具名导出完整、两侧 `useNormalizedOHMUrl` 均开启；发布后改按版本号依赖 |
| TBD-6 | 组件与 Top50 的对齐关系 | 本文 15 个基础件 ≠ Top50 全量 | 每落一个 Top50 组件就在 `ui-component-contracts.md` 的「ArkUI 目标组件」格回填 `kit/<Name>`，形成单向映射 |
| TBD-8 | 鸿蒙 NEXT 风格（HarmonyOS Design） | **已实现为第二套风格 `harmony-next`（v0.7.0 / issue #16）**：色/圆角/字阶/间距/动效曲线按官方档换表，`AppTheme.setStyle('harmony-next')` 可切，`atoms|molecules|organisms` **0 行改动**；仍是「数值对齐」，视觉骨架是 MD3 | 五项 token 表达不了的差异（模糊材质 5 档 / spring / 字体族 / 阴影→材质分层 / 状态层 alpha 合成）需组件级适配，另开批次；「原味鸿蒙」仍是直接用系统组件 |

> **实测注记**：2026-12-04 模拟器实测（OpenHarmony-7.0.0.105 / API 26，hdc 127.0.0.1:5555）：`AppTheme.elevation` 六档 `{radius,offsetY,color}` 在页面打印值与 tokens 逐档相等；同页 light/dark 切换即时生效。**CLI 侧签名不可复用 DevEco 的 keyPassword/storePassword（私有加密串），装包走 SDK 公开调试链（`OpenHarmony.p12`）现签 profile 并重绑 bundle。**

风险提示：本文件的多处验收（§8）目前**没有被测物**——它们是落地时的门槛，不是已通过的证据。任何引用本文的交付说明都必须写明「kit 部分落地，验收条目为设计目标」。

---

## 10 依据

| 依据 | 位置 / 来源 |
|---|---|
| 组件级八字段骨架、AlertDialog/BottomSheet/SettingItem 判定 | `rules/ui-component-contracts.md`：[16-33](../../../rules/ui-component-contracts.md)、[52-58](../../../rules/ui-component-contracts.md)、[63-69](../../../rules/ui-component-contracts.md)、[74-80](../../../rules/ui-component-contracts.md) |
| 9 个页面模式、页数、顺序声明、必填样式 | `rules/ui-arkui-patterns.md`：[22-34](../../../rules/ui-arkui-patterns.md)、[393-398](../../../rules/ui-arkui-patterns.md)、[48](../../../rules/ui-arkui-patterns.md)、[87](../../../rules/ui-arkui-patterns.md)、[145](../../../rules/ui-arkui-patterns.md)、[330](../../../rules/ui-arkui-patterns.md) |
| 属性级口径（六族、纯符号、`dp→vp`/`sp→fp`） | `rules/ui-props-mapping.md`：[5-20](../../../rules/ui-props-mapping.md) |
| `ui-check` 的 enter 只支持 start/tap | `src/device/ui-check.ts`：[1006-1022](../../../src/device/ui-check.ts) |
| `ui-check` 的 expect 字段与默认值 | `src/device/ui-check.ts`：[237-246](../../../src/device/ui-check.ts)、[47-49](../../../src/device/ui-check.ts)、[982-988](../../../src/device/ui-check.ts) |
| `ui-check` 动作 diff 的归一化字段 | `src/device/ui-check.ts`：[515-544](../../../src/device/ui-check.ts) |
| M3 颜色角色（角色名，不取色值） | <https://m3.material.io/styles/color/roles>（写本文时实测 HTTP 200） |
| M3 动效 token（standard easing `cubic-bezier(0.2, 0, 0, 1)`） | <https://m3.material.io/styles/motion/easing-and-duration/tokens-specs>（实测 HTTP 200） |

关于 M3 色值与 type scale：**色值真源 = `tokens/styles/md3.tokens.json`**（`color.light` / `color.dark` 两段，共 **48** 个语义色，含 fixed 12 项、surfaceContainer 五级、surfaceTint），本文只固定角色名与语义、不抄色值；type scale 数值取自 M3 公开规范，对比度按 §2.1 的 WCAG 规则在 tokens 上验。



