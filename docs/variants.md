# 变体映射表：md3 与 harmony-next 怎么选、差在哪

> 一句话：本库是**通用多风格模板**——风格 = token 表 + theme 映射表，组件里没有风格分支
> （`scripts/check-component-purity.mjs` 守这条，第 10 道门禁）。这张表按 **32 个组件**逐行说清
> 「MD3 里对应谁」「harmony-next 下差在哪」「哪些只能人测」。

- 事实来源：`docs/facts/harmony-next-upstream.md`（鸿蒙 NEXT 官方取值与「无法判定」登记）、
  `docs/facts/token-capability-fields.md`（五组能力字段与消费现状）、
  `docs/facts/harmony-immersive-constraints.md`（材质生效位与退化行为）、
  `docs/api`（逐组件公开 API）、`docs/arkui-kit-spec.md` 的第 3.2 节（两风格差异表）。
- 一致性：`node scripts/check-variant-map.mjs`（第 15 道门禁）比对「表的行」与
  `kit/src/main/ets/{atoms,molecules,organisms}` 下的 `export struct` 枚举——多一行、少一行、
  改名、三列留空都红。**改组件就同步改这张表**，否则 CI 过不了。

## 1 取舍原则：什么时候选 md3，什么时候选 harmony-next

两条硬约束先摆前面：

1. **风格只换 token 表，不换契约。** 同一份 props / 事件 / 尺寸档在两套风格下完全一致（`docs/api` 是同一份），
   所以选风格不是「选 API」，而是选**底座视觉语言**。任何需要改 props 才能表达的差异都不在本库口径内，
   只能另开组件（见第 2 节）。
2. **风格与材质正交。** 沉浸光感（`systemMaterial`）在 `md3` 下也能开，只是圆角 / 底色 / 字阶是 M3 的；
   `harmony-next` 也不会「更鸿蒙」到自动出现模糊——材质只由 `AppMaterial` 与官方生效位决定。

| 你的场景 | 选哪套 | 理由 |
|---|---|---|
| 要和 Web / Flutter 的 Material 3 对齐，跨端一致性优先 | `md3` | M3 是默认风格；`schemes` 的四套色板（紫 / 绿 / 蓝 / 橙）只在 md3 下有效，官方 typescale 与 elevation 原样保留 |
| 纯鸿蒙应用，要和系统组件排在一起不突兀 | `harmony-next` | 品牌色取官方 `brand`、层级线取官方 `comp_divider`、圆角用官方 4/8/16/20/32 档、字阶用官方 15 档；**但不含模糊材质**，也不是「原味鸿蒙」（见第 2 节） |
| 要换品牌色但保留 M3 结构 | `md3` | 换 `kit/src/main/ets/tokens/styles/md3.tokens.json` 的 `scheme` 段即可，不算换风格 |
| 要用系统深色板与沉浸光感 | 两者皆可，看底座 | 材质走 `AppMaterial`，与风格无关；harmony-next 只是把层级从阴影换成 1vp 线 |
| 需要真模糊、真弹性、定制字重的「原汁原味鸿蒙」 | **都不用** | 直接用系统组件；本库把这五项登记为 token 表达不到（第 2 节），不假装做到 |

切换方式：运行时一处切 `AppTheme.setStyle`（两个 id：`md3` / `harmony-next`），默认风格见
`kit/src/main/ets/tokens/styles.index.json` 的 `default`。

## 2 已知不可表达的项（别在这儿找答案，去事实页）

这五项是**风格差异里 token 装不下的部分**：本库登记为「表达不到 / 只能人测」，不硬做，也不在组件里写近似分支。

| 项 | 现状 | 去哪看 |
|---|---|---|
| 模糊材质（沉浸光感 5 档 `ImmersiveStyle`） | 不进 token，走全局 `AppMaterial`；只在官方生效位由系统合成，本库不自绘 | `docs/facts/harmony-immersive-constraints.md` 第 1 / 7 节 |
| 弹性曲线 | `motion.easing` 存 spring 对象（Response 0.555 / DampingFraction 0.53），10 条曲线共用一组参数——官方只给这一组可判定值 | `docs/facts/token-capability-fields.md` 第 2.2 节 |
| 字体族 | `typography` 每档的 `fontFamily` 两套均为空串（系统默认字体已对齐；换字族要 `registerFont` 加字体资产） | `docs/facts/token-capability-fields.md` 第 2.1 节 |
| 物理 1px | `elevation` 的 `divider.width` 存 `1` vp，高密度屏上比物理 1px 略粗；没改成 `px2vp` 口径 | `docs/facts/token-capability-fields.md` 第 4 节 |
| 状态层 disabled 近似 | 仍是整节点 `.opacity` 按 `state.disabledContent`（0.38）近似，没有做 M3 的 12% 容器层分层合成 | `docs/facts/token-capability-fields.md` 第 3 节 |

## 3 逐组件映射（32 行）

列的口径：

- `MD3 对应`：M3 的官方组件名；M3 没有独立组件的写「无独立组件」并说明它归属谁。
- `harmony-next 差异`：只写**由 token 表 / 系统决定**的差异。组件里没有风格分支，所以不可能出现「组件改写法」的差异；
  同一段组件代码在两套 token 下取到不同数值，就是这里的全部内容。
- `限制或只能人测项`：本行**无法静态判定**的部分。标「未验证」的是还没上机验过；标「只能人测」的是门禁天生算不出
  （材质观感、手势几何、读屏顺序、系统字号放大）。

| 组件 | MD3 对应 | harmony-next 差异 | 限制或只能人测项 |
|---|---|---|---|
| `KitBadge` | M3 `Badge`（小尺寸数字与圆点） | 容器圆角 `radius.full` 两套同为 9999；差异在色：`error` 取官方 `warning`（`#E84026` 明 / `#D94838` 暗）而非 M3 红 | 数字位数增长后的宽度变化、放大字号下是否截断，只能人测 |
| `KitButton` | M3 `Button`（filled / tonal / outlined / text / elevated 五档） | 圆角 `radius.full` 同值；描边宽取 `elevation.level1.divider.width`；阴影 md3 用 level0 / level1 / level2 的 key shadow，harmony-next 全 0 改画 1vp 线；过渡曲线 `standard` 与 `standardDecelerate` 在 harmony-next 下是 spring 参数 | 按压状态层（opacity 与叠 alpha 两条路径）的观感、spring 手感只能人测；按压撑开邻居的布局回归由第 9 道门禁守 |
| `KitCheckbox` | M3 `Checkbox` | 勾选框圆角 `radius.xs` 两套同为 4；选中过渡曲线换成 spring 参数 | 触控热区 48vp、选中与未选中在深色底上的可见度、读屏标签，只能人测 |
| `KitDivider` | M3 `Divider` | 线宽两套都是 `AppTheme.strokeWidth`（1vp）；颜色取 `outlineVariant`——harmony-next 即官方 `comp_divider`（`#33000000` 明 / `#33FFFFFF` 暗） | token 存 vp 不是物理 px，高密度屏上比 1px 略粗（未验证） |
| `KitIcon` | M3 无独立组件（图标随宿主组件） | 颜色角色沿用 M3 语义映射；harmony-next 的次级图标落到 `onSurfaceVariant` = `font_secondary` `#99000000`（半透明） | 图标是否带 `accessibilityText`、读屏顺序，只能人测 |
| `KitRadio` | M3 `Radio` | 用 `Circle` 形状画，无圆角 token 参与；选中过渡曲线换成 spring 参数 | 圆点尺寸、命中区与选中态观感，只能人测 |
| `KitSkeletonBar` | M3 无骨架屏组件（用加载占位惯例） | 圆角 `radius.sm` 两套同为 8；骨架条动画曲线不在 token 里，两套无差异 | 骨架条动画节奏与占位比例，只能人测 |
| `KitSlider` | M3 `Slider` | 圆角 `radius.full` 同值；材质由系统在 Slider 生效位自动出，组件侧无 prop | 拖拽手感、thumb 热区、材质是否真的出，只能人测 |
| `KitSpinner` | M3 `CircularProgressIndicator`（不确定进度） | 用系统 `LoadingProgress`，两套无 token 差异 | 旋转观感与配色，只能人测 |
| `KitSwitch` | M3 `Switch` | 圆角 `radius.full` 同值；状态过渡曲线换成 spring 参数；材质由系统在 Toggle 生效位自动出 | off track 与底色的对比度（第 11 道门禁的 known 项）、48vp 热区，只能人测 |
| `KitText` | M3 typescale（15 档） | 字号逐档不同（displayLarge 57→56、headlineLarge 32→30、titleLarge 22→18、labelLarge 14→12）；颜色走 `font_primary` / `font_secondary` / `font_tertiary` 的半透明（#E5 / #99 / #66） | 行高与字距官方未定义（本仓按 1.15–1.4 档给，非权威）；系统字号 200% 下的换行与截断、半透明前景叠在图片或材质上，只能人测 |
| `KitCardHeader` | M3 无独立组件（`Card` 的标题区） | 标题取官方 Title 档（18 / 16 / 14），与 M3 的 22 / 16 / 14 不同；不参与圆角与阴影 | 标题与整卡圆角的对齐是视觉判断，只能人测 |
| `KitChip` | M3 `Chip`（assist / filter / input） | 圆角 `radius.sm` 两套同为 8；容器色取 `background_secondary` / `background_tertiary`；选中过渡曲线换成 spring | 选中与未选中的层级差、描边在深色底上够不够亮，只能人测 |
| `KitEmptyState` | M3 无独立组件（空态惯例） | 圆角 `radius.full` 同值；次要文案走 `font_secondary` 半透明 | 插画 / 图标与文案的对齐，只能人测 |
| `KitFormField` | M3 `OutlinedTextField` / `FilledTextField` | 圆角 `radius.md`（12→16）；描边色 `outline` = harmony-next `font_tertiary` `#66000000`（半透明）；禁用仍按整节点 0.38 近似 | 输入法弹起、光标色（系统默认值不是品牌色）、焦点层观感，只能人测 |
| `KitListItem` | M3 `List item` | 圆角 `radius.lg`（16→20）；容器色 `background_secondary`；状态过渡曲线换成 spring | 48vp 行高命中区与实际点击反馈，只能人测 |
| `KitMenu` | M3 `Menu` | 圆角 `radius.xs` 同为 4；阴影归 0 并改画 1vp 线（level2）；展开曲线 `standardDecelerate` 换成 spring | 弹出位置与屏幕边界避让、菜单项命中区，只能人测 |
| `KitSearchField` | M3 `Search bar` | 圆角 `radius.full` 同值；容器 `background_secondary`、描边 `outline`（半透明） | 输入框源码声明高 32vp 小于 48vp（第 13 道门禁的已知缺口，靠父级外扩）；真实可点范围只能人测 |
| `KitSegmentedControl` | M3 `SegmentedButton` | 圆角 `radius.full` 同值（内外两处）；选中容器色 `background_secondary` | 分段等宽与文字截断，只能人测 |
| `KitSnackbar` | M3 `Snackbar` | 外框 `radius.full`、内层 `radius.xs`；阴影归 0 并改画 1vp 线（level2） | 出现时长、安全区与底部手势区避让，只能人测 |
| `KitTooltip` | M3 `Plain tooltip` | 圆角 `radius.xs` 同为 4；阴影取 level2 的 radius / color / offsetY（harmony-next 全 0）并改画 1vp 线 | 触发时机与自动消失、气泡避让，只能人测 |
| `KitBottomSheet` | M3 `Bottom sheet`（modal） | 上两角圆角 `radius.xl`（28→32）；阴影换成 `Thick` 材质（半模态转场生效位） | 拖拽高度档位、材质模糊观感，只能人测 |
| `KitCard` | M3 `Card`（elevated / filled / outlined） | 圆角 `radius.lg`（16→20）；阴影 level2 归 0 并改画 1vp 线；elevated 变体的 level1 阴影同样归零 | 卡片与宿主底色的分层，只能人测（正文区不是材质生效位） |
| `KitDialog` | M3 `Dialog`（basic） | 圆角 `radius.xl`（28→32）；阴影换成 `UltraThick` 材质（弹窗类全页面生效位） | 材质模糊观感、0.4 遮罩的对比，只能人测；材质只在 entry 模块可开 |
| `KitDrawer` | M3 `NavigationDrawer`（modal drawer） | 圆角 `radius.lg`（16→20，贴边侧仍为 0）；阴影 level0 / level1 归 0 并改画 1vp 线；模态档走 `bindSheet` 的 `SheetType.SIDE` 出 `Thick` 材质 | 侧滑几何、手势边缘区、材质观感，只能人测；标准档是常驻自绘面板，不在官方生效位 |
| `KitNavigationBar` | M3 `NavigationBar` | 两处圆角：`radius.full` 与 `radius.lg`（16→20）；当前项指示器色 `background_secondary` | 底部条与系统手势区重叠，只能人测 |
| `KitNavigationRail` | M3 `NavigationRail` | 同上两处圆角；指示器色 `background_secondary` | 折叠屏展开态宽度与布局，只能人测 |
| `KitProgress` | M3 `LinearProgressIndicator` / `CircularProgressIndicator` | 圆角 `radius.full` 同值；`AppTheme.easing` 的 `linear` 档在 harmony-next 下同样返回 spring 曲线（10 条曲线共用一组参数） | 进度动画节奏能不能接受，只能人测 |
| `KitSectionList` | M3 `List` 的分组（无独立组件） | 圆角 `radius.lg`（16→20）；分组间距两套同为 token 栅格 | 滚动贴顶与吸顶头，只能人测 |
| `KitSideSheet` | M3 `Side sheet`（modal side sheet） | 圆角 `radius.lg`（16→20，贴边侧为 0）；阴影 level0 / level1 归 0 并改画 1vp 线；模态档 `SheetType.SIDE` 出 `Thick` 材质 | 侧滑几何与材质观感，只能人测（同 `KitDrawer`） |
| `KitTabs` | M3 `Primary tabs` / `Secondary tabs` | 底部 TabBar 在 `barOverlap` 为真、`vertical` 为假、`BarPosition.End` 三个条件同时满足时才出 `Thin` 材质；页签容器色取 `background_secondary` | 三条件任一不满足材质静默不生效，观感只能人测 |
| `KitTopBar` | M3 `Top app bar` | 阴影 level2 归 0 并改画 1vp 线（是否 elevated 决定线宽）；容器色 `background_primary` | 滚动联动（何时进入 elevated）与状态栏沉浸处理，只能人测 |

## 4 为什么不做双向绑定（ADR 0008）

一句话：**不是没想到，是官方规则与本库契约互斥**，并且这条已由 `docs/decisions/0008-unidirectional-binding-only.md` 钉成**设计决定**——`docs/api/README.md` 顶部与门禁 12 的输出都是 `links=0 (by-design, ADR 0008)`：0 是决定，不是欠账。

- **官方限制**（[@Link 限制条件](https://developer.huawei.com/consumer/cn/doc/harmonyos-guides/arkts-link)）：
  ① `@Link` 装饰的变量**禁止本地初始化**（写默认值即编译期报错）；② 必须由父组件的状态变量初始化
  （传递规则原文「从父组件初始化和更新：**必选**」）。`@ObjectLink` 同理——只能由父组件传入的
  `@Observed` 类实例初始化。也就是说：**任何 `@Link` prop 都没有默认值，且每个调用点都必须改成 `$state` 传参**。
- **本库契约**（`docs/arkui-kit-spec.md` 的 H3 + 每页文档末的「表内 props 均有默认值，可按需省略」）：
  props 一律有默认值、可省略；组件只上报意图（`onSelect` / `onChange` / `onToggle`），状态由调用方用
  `@State` 持有并回写。
- **结论**：两者不能同时成立。给既有组件加一个 `@Link` prop = 把该组件的**全部既有调用方**改成双向传参
  （破坏性变更），而 32 个受控组件正是按「props 全可选」发布的口径。所以输入类组件一律用
  **父持 `@State` + `@Prop` 传入 + 回调回写** 这一种形状，两个方向都能跑通：

```ets
// 两向同步的固定写法（本库当前唯一支持的形状）
@State segment: number = 0;                               // 父组件是唯一状态源
KitSegmentedControl({
  items: this.segments,
  selectedIndex: this.segment,                            // 父 → 子
  onSelect: (index: number) => { this.segment = index; }  // 子 → 父（只上报意图）
})
```

- **revisit 触发条件（三条具体条件，不是「以后再说」）**：
  ① 出现**表单密集消费方**，且「父 `@State` + `@Prop` + 意图回调」的回写样板在调用点成片重复（同一页面 >= 3 个字段各写一遍回写，或成组数值步进 / 表单矩阵）；
  ② 官方口径变更——`@Link` 允许默认值、或允许非父级初始化（互斥前提消失）；
  ③ 上游 M3 新组件族自带双向语义。
  任一条成立时**另开一条 ADR**重新裁决（`docs/decisions/README.md` 的「只增不改」），新 ADR 自己给出 marker 值与形状断言（默认值列「无默认值」→ `link-default`、装饰器列 `@Link` → `link-decorator`、最小示例带父级 `@State` + `$x` 由 `scripts/gen-api-docs.mjs` 的 `linkInitial` 自动写），并同笔改 `docs/arkui-kit-spec.md` §4.0 的契约口径与本节。
- **门禁 12 的不变量口径**：ADR 0008 首行 `binding: unidirectional` 是**唯一声明源**；源码 `@Link|@ObjectLink` 计数必须同为 0；二者不一致即 `binding-contradicts-adr` FAIL，marker 行缺失同样红。`--require-links` / `API_DOCS_REQUIRE_LINKS=1` 在 by-design 下**直接 FAIL 并提示「先改 ADR」**——要求样本等于要求改裁决，工具不替裁决下判断。

## 5 复核命令

```bash
node scripts/check-variant-map.mjs --json     # 期望 ok=true：32 行 == 源码 32 个 export struct，三列非空
node scripts/gen-api-docs.mjs --check         # 期望 drifted=0 problems=0 links=0 (by-design) binding=unidirectional，并打 2 条 WARN（第 12 道）
node scripts/gen-api-docs.mjs --check --require-links   # 在 by-design 下这条**应当红**：先改 ADR 0008 再加样本
node scripts/check-component-purity.mjs       # 期望 0 处风格判断（第 10 道：组件里不许有风格分支）
node scripts/facts-report.mjs --json          # 组件数 / 层序 / 风格 / 材质承载位现算
```

四条一起跑 = 「表、API 文档、组件纯度、现算事实」都对得上，再推 PR。
