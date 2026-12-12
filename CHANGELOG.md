# CHANGELOG

版本口径：`shared/tokens.hash` **每个风格一条** sha256 条目（路径默认 `kit/src/main/ets/tokens/styles/<id>.tokens.json`；
真源在模块外的风格按 `styles.index.json` 的 `sources` 登记，如 `harmony-next` → `shared/theme/harmony/harmony.tokens.json`），
风格清单一律以 `kit/src/main/ets/tokens/styles.index.json` 为准；任一 token 数值变化，必须同时 bump
`kit/oh-package.json5` 的 version 并在此登记（`scripts/check-kit-tokens.mjs` 会拦「token 改了、版本没动」的静默分叉）。

## [1.0.0]

架构调整目标 #209 完成（major）：单实现架构收口（两包退化为数据包）+ MD3 进度条波浪默认形态。

当前版本：1.0.0

### Added

- **进度条波浪 = MD3 默认形态（S6b-5 / #223，裁定 #7608424136）**：`KitProgress` 线性确定档在 **md3 风格**下默认渲染波浪（自绘例外经用户 2026-12-11 拍板批准），鸿蒙风格维持官方线性（能力位 `waveProgress=false`）。实现收敛到单一新文件 `organisms/ProgressWave.ets`（Shape + `Path.commands` 正弦折线 + 整条波带 `translate` 推相位，**不插值 d**；零字面参数——振幅 / 波长 / 容器高 / 周期全部经新 E6 通道 `kitCarrierWave` 取 `tokens.progress` 波形组，颜色走 `kitCarrierColor`，圆角走 `kitCarrierRadius`）；逃生口 `waveAmplitude=0` 收平回平轨，官方包络（value ≤10% 或 ≥95% 归 0）照旧生效。门禁 10 对该文件只豁免 draw-primitive 一条规则（白名单 1 项 + 裁定链接）；门禁 17 增判 per-style 能力位真值表（md3 true / harmony false）。
- **token 通道 E6**：`gen-carrier-tokens` 新增波形组投影（`KIT_WAVE_<style>` 表 + `kitCarrierWave` 取值函数），`--check` 仍按字节对拍生成物，`--audit` 扩展为逐风格校验 `progress` 波形组存在且为数值；**真源键不新增**（沿用既有 `progress` 组），harmony 侧数值维持与真源一致（该文件由 `gen-harmony-next-tokens` 从真源投影，不手改）。
- **能力位**：`KIT_CAPS.wave`（库级）翻 true（demo 门控用）；`carriers.md3.json` 的 `notCarried` 移除 `waveProgress`（`stopIndicator` 保留待办）。

### Breaking

- **1.0.0（本次发布，major）**：架构调整目标 #209 完成——`@arkui-kit/md3` / `@arkui-kit/harmony` 自此只提供 token 数值与类型，组件实现唯一面在 `@arkui-kit/kit`、对外统一入口仍是 `@arkui-kit/core`；从两包取组件的旧写法不可用（逐条见下）。
- **两包退化为数据包（S6b-4b，#220 / ADR 0012 决定 3）**：`@arkui-kit/md3` 与 `@arkui-kit/harmony` 删除全部组件源码（`atoms` / `molecules` / `organisms` 共 62 个 `.ets`），`Index.ets` 收窄为 token 数值与类型（md3 24 名 / harmony 10 名）。组件实现唯一面在 `@arkui-kit/kit`，对外统一入口仍是 `@arkui-kit/core`：消费方 `import { KitButton } from '@arkui-kit/core'` 不受影响，任何从两包取组件的写法从此不可用。
- **md3 包移除 `AppMaterial` / `MaterialRole` / `MaterialSupport` / `MATERIAL_SUPPORT` / `KitTheme`**：材质门面实现留在 `@arkui-kit/kit` 的 `runtime/AppMaterial.ets`（本笔不动）。
- **`DEPRECATIONS.md` 两条到期项移除**：`Md3ThemeMode`（过渡类型别名）与 `KitStyleId`（两包导出）随本条删除，源码 `@deprecated` 与登记行同笔清；风格 id 的单一真源是 `@arkui-kit/core` 的 `kit.style`。

### Added

- **字号体系：15 档 typescale 暴露 + 字号倍数钩子（Refs #206）**：`KitTextScale` 从 5 档补到 15 档（`LabelSmall=0` … `HeadlineSmall=4` 的数值与顺序一律不动，新增 `DisplayLarge=5` … `LabelMedium=14`，属非 breaking 追加），`KitText` 逐档解析到 `AppTheme.typography` 的同名 token 档位（两包同 15 键）；两包 `AppTheme.typography` 是字号的唯一收口，乘库级倍数 `setFontScale(n)`（默认 1 = 恒等，组件一行不改），只缩放 size / lineHeight；与系统级 `Configuration.fontSizeScale` 相乘后按 `FONT_SCALE_TOTAL_MAX` 压低库级因子，防双重放大且不替代系统级设置。`@arkui-kit/core` 的 `KitConfig.fontScale` 由适配层 `kitApplyConfig` 消费（不再是死字段），设置面板新增「字号倍数」1.0 / 1.15 / 1.3（`KIT_CAPS.fontScale` 两包都 true），Atoms 页文本段改成 15 档一行。第 17 道门禁加判：两包枚举同名同值、每档映射一一对应且 token 键集同键集、并把 `scaleType` 的对象字面量取出来真执行验 scale = 1.15 / 2 的 size / lineHeight 线性（变异自测：删 `lineHeight` 乘法、某档直通原值 → 红并点名包与档）。

- **M3 Expressive 进度条波浪（#200，Refs #200）**：`KitProgress` 线性档补官方波浪形态，取值全部为 androidx-main 直读原文（`WavyProgressIndicator.kt` / `LinearProgressIndicatorTokens.kt` / `CircularProgressIndicatorTokens.kt`，文件头 `// VERSION: 41.1.19`，2026-12-06 抓取）：`waveAmplitude` **-1 = token**（官方 `ActiveWaveAmplitude` 3vp）、**0 = 直线**、>0 覆盖；实际绘制振幅再乘官方包络（`value` ≤10% 或 ≥95% 归 0，`WavyProgressIndicator.kt:493-500`）。线性确定档换掉官方 `Progress` 载体（`LinearStyleOptions` 只有 strokeWidth / strokeRadius / scanEffect，SDK `progress.d.ts:424`，承载不了波浪与 gap），改 `Row` + `Path.commands`（SDK `path.d.ts:148`）+ `strokeLineCap`（`shape.d.ts:278`）；颜色 / 圆角 / 线宽仍全部取 `AppTheme`，无字面色值。同笔新增 `trackGap`（-1 = 官方 `TrackActiveSpace` 4vp、0 = 贴合；只作用于线性确定档）与 `barHeight`（0 = 自动 = 轨道厚 + 2×振幅 = **10vp**，正是官方 `LinearContainerHeight` 的构成）。相位不逐帧重算路径，改整条波带 `translate` 平移一个波长（时长取 token `progress.waveCycleDuration` = 1000ms，官方 `waveSpeed` 缺省等于波长即 1 波长/秒；曲线 `AppTheme.easing('linear')`，不引新曲线）。**已知限制（不假装做了）**：环形波浪（官方 1.6dp / 15dp）与环形 gap 本笔不做（需整环自绘，与「官方组件优先」冲突，环形仍用官方 `Progress(Ring)`）；线性不确定档的 gap 不做（本仓单片段 30% 平移的简化实现，没有「剩余轨道段」可间隙）；首帧波数用官方 `LinearContainerWidth` 240vp 兜底，`onAreaChange` 量到宽度后按实际宽度重算（只影响路径命令，不参与布局）。逐条写在 `Progress.ets` 头注释。
  - **token**：新增 `progress` 组 7 项——`waveAmplitude` 3 / `waveWavelength` 40 / `waveWavelengthIndeterminate` 20 / `waveHeight` 10 / `trackGap` 4 / `circularSize` 48 / `waveCycleDuration` 1000，两套风格**同键同值**（第 1 道跨风格键集一致；波浪是几何而非配色，与风格正交），`shared/tokens.hash` 两条同步，`AppTheme.progress` 投影 + harmony-next 生成物重跑。环径默认改取 `progress.circularSize`（48vp = v0_192 的 size），不再靠 `spacing.xl × 2` 的算术巧合。
  - **能力位**：`KIT_CAPS` 新增 `wave`（md3 / dual = true、harmony = false），第 17 道真值表与 dual 的两张按包能力表同步；门面 `KitProgress` 补 `waveAmplitude` / `trackGap` / `barHeight` 三个中性 props，并改成**只把 props 转发给目标包真的声明了它的那一支**——鸿蒙包的 `KitProgress` 没有这组 prop，不转发才不会让 dual / harmony 档编译不过（props 表第三列写死中性默认 `-1`，避免 `defaultResolve` 回落类型零值 0 把「用包内默认」翻成「显式关掉波浪」）。demo 的 Progress 段同笔展示默认波幅与 `waveAmplitude=0` 各一次（鸿蒙风格下 `KIT_CAPS.wave=false` 只画默认那条并隐藏对比说明）。
  - **版本**：**本笔不动**（三包仍 0.19.0），发版 bump 留给发版波次——理由是真跑出来的阻塞，不是偷懒：
    demo 的 lock 版本真值取 `out/har/*.har` 的内层清单，而 `out/har/harmony/harmony.har` 由 `packages/harmony/build.sh`
    的 HarmonyOS 工程单独产出（`scripts/build.sh` 不重编它）。本机重编 HarmonyOS HAR 失败于
    00303313 / 00303312（hvigor 内置 HarmonyOS SDK 26.0.1 与目录名 `26.0.1-B1` 不符，属环境而非本仓代码，
    见 `docs/ci.md` §10）；按「构建失败不硬造绕过」的口径不伪造版本、不改 hvigor，故只 bump 版本会让
    demo lock 与旧 HAR 打架。
### Fixed

- **W5：主题入口按风格切换（#196，Refs #196）**：dual 装配档的适配层主题段改为双实现——主题模式 / 系统深浅色 / 材质三入口与页面根主题壳都按 AppStorage 的 kit.style 分流到两包的 AppTheme。两包状态仍按 md3.* 与 harmony.* 键名隔离：切风格只写当前生效包的键，不做状态复制；系统深浅色属宿主事实，两包都喂，切换后各自 isDark 才算得对。KIT_CAPS 在 dual 下从静态字面量改为「按包两张能力表 + getter 现算」，切到 harmony 风格时色板 / 沉浸光感 / 减少动效三段整段不渲染（不是渲染成无效控件）；第 17 道的 caps 判据随之加严（两张表各自对真值表 + getter 形状必须在两表间二选一）。md3 / harmony 单装档的生成物逐字节不变，版本不动（无对外 prop 变更）。

## [0.19.0] - 2026-12-06

> 三包锁步（`@arkui-kit/md3` / `@arkui-kit/harmony` / `@arkui-kit/core` 全等 **0.19.0**）：W1–W3 的契约层 / 门面 / 双 HAR / 运行期切风格在本版定稿，W4 补文档收口。

### Added

- **W4 文档收口：伞工程 / 运行期切风格 / 三包锁步落档（#194，Refs #194）**：纯文档笔，改 `README.md`、`CONTRIBUTING.md`、`docs/ci.md`、`docs/decisions/0010-multi-package-styles.md`（追加 §9）、`docs/decisions/0011-project-structure.md`（追加节）与本文件；**不动组件实现、门禁判据与脚本**。
  - **ADR 0010 §9**：更正 §2 的「一个工程只能一套 `runtimeOS`」——`runtimeOS` 属 product、可在同一工程内按 product 声明（伞工程 `default`=OpenHarmony 与 `harmony`=HarmonyOS 各自出包成功，W3 又加 `md3_harmony` / `dual`）；§4 风格口径补运行期一档（可选装 1 或 N 个模板 + `kit.style` 切换）；§6 第 17 道登记为 A + C1/C2/C3/C4；登记两条保不住项（两包合计 9 个 `@BuilderParam` 槽、门面只承载 6 个；切风格必然重建子树）；登记当前限制（适配层只装一套主题入口，切换只作用于组件实现，主题 / 色板 / 沉浸光感不受影响）。
  - **ADR 0011 追加节**：仓根伞工程 `products` 四个（`default` / `harmony` / `md3_harmony` / `dual`）、`modules[].srcPath` 指向既有模块目录（真实模块位置未变）、两条实测硬约束（必须有叫 `default` 的 product 否则 `00303040`；所有模块须解析同一份 `hvigor-ohos-plugin` 否则 `00308018`）。
  - **README / CONTRIBUTING / docs/ci.md 同步**：目录树加伞工程与 `packages/core`；伞工程命令与用 DevEco Studio 打开**仓根**的方式；`UMBRELLA_HVIGOR_HOME`（伞工程必须用 DevEco 自带 hvigor，cmdline-tools 报 `00302013`）；三包锁步；第 17 道四条判据 A + C1–C4；dual 装配档命令。

- **双 HAR + demo 双包装配（W3，Refs #192）**：仓根伞工程从两个 product 扩到四个——新增 `md3_harmony`（**同一份 md3 源码**再编一份 HarmonyOS 版 HAR）与 `dual`（两包同装）。产物侧的铁证是 HAR 内层 `oh-package.json5` 的 `compatibleSdkType`：`default` 档 `OpenHarmony` / `md3_harmony` 档 `HarmonyOS`，且输出目录按 product 分开（`kit/build/<product>/outputs/`），不互相覆盖。`dual` product 的模块必须同时覆盖 `md3` 与 `kit_harmony` 两个包模块（第 17 道新增 **C4** 判它存在、`runtimeOS=HarmonyOS` 且覆盖两包）。
- **`select-style.mjs --template dual`（装配档）**：demo 同时消费 `out/har/md3_harmony/md3.har` + `out/har/harmony/harmony.har`，落盘四件仍是同源生成物（依赖两条 / `runtimeOS=HarmonyOS` 且不写 `compileSdkVersion` / lock 两条按 key 字典序（与 ohpm 现写一致）/ `installed=["md3","harmony"]`）。`dual` 不是第三个风格包（`contract.packages` 里没有它），是「装配面 = 两包」这一档模板；单包档仍可一键切回。
- **运行期切风格**：门面里 29 个 struct 各自 `@StorageProp('kit.style')`，写 `kit.style` 即让每个组件按新风格重跑 `build()`（ArkUI 是局部更新，只在页面根放一个订阅不会重建 props 未变的子组件，所以订阅必须下沉到每个 struct）。设置页新增「风格（运行期切换）」段，能力键 `styleSwitch` **只在 dual 为 true**（单包装配产物里只有一套实现，切风格无从成立，故 md3/harmony 两档 false、整段不渲染）。
- **门禁口径调整（总数不变，仍 17 道）**：第 2/3 道「消费方裸包名」从写死 `@arkui-kit/md3` 改为 `demo/templates.json` 的 `installed`（dual 下 md3 + harmony 都合法，深路径在任何装配下仍禁）——写死在门禁里就是与 `templates.json` 并列的第二处真源；第 17 道 caps 真值表补 `styleSwitch`（md3/harmony false、dual true）。
- **构建入口**：`scripts/build.sh` 的 2/5b 段在 dual 落地态用伞工程 `-p product=md3_harmony` 出那份 HAR；`demo/build.sh` 从 `templates.json` 的 `installed` 反推模板（`dual` 与「单装 md3」的依赖首项相同，只看依赖区分不出来），dual 档的 HAP 由**伞工程 `-p product=dual`** 产出（`dual` product 只定义在仓根），单包档行为不变。
- **环境事实（实测 2026-12-06）**：伞工程必须用 **DevEco Studio 自带**那份 hvigor——cmdline-tools 那份同为 6.26.21，但在伞工程上报 `00302013 Script Error / The root node is not yet available for build`，deveco-studio 那份 `BUILD SUCCESSFUL`；子工程（`packages/md3`、`packages/harmony`、demo 单包档）继续用原 `HVIGOR_HOME`，行为不变。
- **已知限制**：风格切换只作用于**组件实现**（门面分流）。适配层只装一套主题入口（`AppTheme` / `KitTheme` / 色板都取 md3），因此设置页的主题模式 / 色板 / 沉浸光感三段不受风格影响——两套 `AppTheme` 同名入口同时进适配层等于把风格塞进主题层，与 ADR 0010 §4 相悖。版本不动（0.18.0），本笔无对外 prop 变更。

### Changed

- **版本 0.19.0：三包锁步（#194）**：`shared/version.json`（`version` + 三包登记者）、`packages/md3/kit/oh-package.json5`、`packages/harmony/kit-harmony/oh-package.json5`、`packages/core/kit-core/oh-package.json5`、`packages/md3/kit/BuildProfile.ets` 与 `packages/core/kit-core/BuildProfile.ets` 的 `HAR_VERSION`、`demo/entry/oh-package-lock.json5` 两处条目全部同步到 **0.19.0**；第 14 道判「三包全等、各版本源等于登记值」。本笔无对外 prop / token 变更，bump 由 W1–W3 的契约层与装配面改动引发。
  - **两条废弃项到期处置（`DEPRECATIONS.md`）**：`Md3ThemeMode` / `KitStyleId` 的计划移除版本 0.19.0 已到期而未移除，按登记规则 3 把状态由 `planned` 改记 `overdue` 并继续绑 #182（移除对外契约要先有裁决，版本笔里不顺手删）；不把计划版本往后改来「悄悄续期」。第 14 道读数变为 `deprecated=2 registered=2 overdue=2`（`--strict` 下才转 FAIL）。

- **类型收敛：两包明暗模式 / 风格 id 的对外类型名统一（#182，Refs #182）**：`Md3ThemeMode` 在 md3 包降为 `KitThemeMode` 的 `@deprecated` **类型别名**（成员值仍是 Light=0 / Dark=1 / System=2），两包自此都导出同一套中性名；`KitStyleId` 两包都标 `@deprecated` 但**保留定义**（成员值不变，风格的单一真源迁 `@arkui-kit/core` 的 `kit.style`）。两条都按规则登记到 `DEPRECATIONS.md`，第 14 道读数 `deprecated=2 registered=2 overdue=0`。因 ArkTS `arkts-unique-names` 禁止同名 type 与 const 并存，`Md3ThemeMode` 只有类型位置可用，值位置请写 `KitThemeMode.Dark`（实测编译报错，不做值侧别名）。docs/api 与 docs/api-harmony 已用生成器重出。

- **风格门面扩到契约全集 + 枚举跨包映射 + 第 17 道 C3（W2b，Refs #186）**：`scripts/select-style.mjs` 的门面从 W2a 的 5 个试点扩到「两包 exported 交集」里的全部组件 —— 交集 49 个名字中 25 个是 `@Component` struct（其余 24 个是枚举 / 主题入口 / 类，不是 struct 能表达的东西），逐组件对拍两包的 `@Prop` / `@BuilderParam` / `on*` 三个集合后**公开 props 逐个同名同型**，故无组件因类型不兼容退场。`packages/core/kit-core` 新增 `KitMode ⇄ 包内枚举成员名` 的双向映射（`kitModeToMd3` / `kitModeFromMd3` / `kitModeToHarmony` / `kitModeFromHarmony`）：core 不许 import 模板包（ADR 0010 §1），所以 core 只到「成员名」这一层，成员名 ⇄ 包内枚举值由门面在双包装配时按成员逐枚转换。`scripts/check-contract.mjs` 新增 **C3**：门面 `kitFaceStyle` 分支里出现的风格 id 也必须落在 `installed`（C1 只看 import，分支条件是另一处真源）。门禁脚本总数不变（仍 17）。
- **已知限制**：`KitMenu` / `KitSectionList` / `KitNavigationRail` / `KitNavigationBar` 的 props 带 `KitMenuItem[]` / `KitSection[]` / `KitNavItem[]`，两包同名但属各自模块类型，原样转交无法承载，**不进双包门面**（单装时照旧经适配层使用）；修法见生成器 `FACADE_EXCLUDED` 注释。门面 props 的默认值取「类型零值 / 枚举首档」（.d.ets 只有类型没有初值，未读实现正文），页面应显式传值。**（W2c 已修：默认值改为读包内 struct 成员的真实初值；这 4 个组件也经 core 的中性数据接口接进门面——见下一条。）**

- **门面默认值对齐包内真实初值 + 4 个异形组件进门面 + 设置面板改走门面（W2c，Refs #188）**：改 `scripts/select-style.mjs`、`packages/core/kit-core/Index.ets`、`demo/entry/src/main/ets/facade.generated.ets`、`demo/entry/src/main/ets/shared/SettingsPanel.ets` 与本文件；**不动组件实现、门禁判据、版本号、runtimeOS**。
  - **默认值错配是缺陷，本笔修掉**：W2b 的门面默认值取「类型零值 / 枚举首档」，而门面恒把每个 prop 传给实现——**未显式传值时生效的是门面那一份**，于是 `KitButton.isEnabled` 默认 false（等于默认禁用）、`KitBadge.maxCount` 默认 0（计数 50 会显示成「0+」）、`KitSlider.max / step` 默认 0、`KitDialog.confirmLabel / cancelLabel` 默认空串、`KitTabs.boxHeight` 默认 0、`KitSnackbar.duration` 默认 0（变常驻）、`KitListItem.showChevron / showDivider` 默认 false、`KitIcon.tone` 与 `KitSpinner.tone` 取错档。现在生成期解析 `packages/<pkg>/.../src/main/ets` 的 `export struct` 成员声明，取 `@Prop` 行上的初值（含 `@Prop @Watch(...)` 叠用写法）；**两包逐字一致才采用**，取不到的（依赖运行期计算 / 两包不一致 / 缺初值）回落类型零值并在生成物该行写 `no-stable-default` 注释。实测 29 个组件共 **118 个 props 全部拿到稳定默认值，无回退项**；其中 **22 个字段的默认值与 W2b 不同**（即上面那批错配）。
  - **4 个异形组件全部进面（a+b 档）**：`KitMenu` / `KitSectionList` / `KitNavigationRail` / `KitNavigationBar` 的 props 带包内专有数组类型（`KitMenuItem[]` / `KitSection[]` / `KitNavItem[]`：两包同名但属各自模块的不同类型），W2b 因此整件退场。现在 core 新增中性数据接口 `KitMenuItemData` / `KitSectionData` / `KitNavItemData`（字段取两包同名类型的公共投影，两包字段集合逐项一致，故无需 c 档「该包不消费」的可选化），门面 props 用它声明，`build()` 里经 `kitMenuItemDataTo<Pkg>` / `kitSectionDataTo<Pkg>` / `kitNavItemDataTo<Pkg>` **逐字段纯数据映射**成各包同名类型（不改语义、不猜业务）。四件都是 a+b，无一落到 d 档。
  - **为什么 core 的接口是「投影」而不是 import**：门面只许 import `installed` 里的风格包（第 17 道 C1），而 `@arkui-kit/core` 不是 demo 的依赖（依赖集必须等于 `installed`，第 17 道 A）——两条判据都不是本笔该放宽的东西，故 **core 保持单一真源**，生成器把该 marker 段原样投影进 `facade.generated.ets`，`--check` 逐字节对账杜绝漂移。**已知结构约束（登记）**：core 若要被 demo 直接消费，需先让 core 出 HAR 并把第 17 道 A/C1 显式认可「风格无关的 core 包」，属另一笔。
  - **SettingsPanel 迁到门面**：`KitText` / `KitButton` 改从 `facade.generated` 取（14 处调用点：13 处 KitText + 1 处 KitButton），`KIT_CAPS` / `KIT_PALETTES` / `AppTheme` / 主题与材质入口仍走适配层；**caps 驱动逻辑一行未动**（门面只承载组件，能力表与主题不是组件）。枚举（`KitTextScale` / `KitTextTone` / `KitButtonVariant`）仍从适配层取：门面按契约只导出组件，不再扩枚举导出面。
  - **实测**：`node scripts/select-style.mjs --check --template md3` rc=0、`--template harmony`（切到鸿蒙落地态时）rc=0；`bash scripts/build.sh` 十七道全 PASS 且 demo 出 HAP；未做设备操作。

### Fixed

- **demo 修包：Organisms 崩溃定因 + 底栏选中态错位 + 顶栏 / 最小接入口径（#178，Closes #178）**：改 `demo/**`、`packages/harmony/kit-harmony/src/main/ets/organisms/{NavigationRail,Drawer,SideSheet}.ets`、`.gitignore` 与本文件；不动 md3 包、门禁判据、版本号。
  - **Organisms 根因（真机 jscrash 取证，非推断）**：`TypeError: menuItems is not callable, menuItems is undefined`，栈 `KitNavigationRail.sideBarPanel（NavigationRail.ets:75）→ HdsSideBar（HdsSideBar.ts:630）`。鸿蒙包把 `@Builder sideBarPanel` 的方法引用直传给 HDS 的 `@BuilderParam sideBarPanelBuilder`（`@hms.hds.HdsSideBar.d.ets:168`）；HdsSideBar 是 `@ComponentV2`，调用 builder 时用的是它自己的 `this`，builder 体内的 `this.menuItems()` 取到 undefined。NavigationRail / Drawer / SideSheet 三处同型（同一个 `@BuilderParam` 载体），Organisms 页三个都实例化，故整页崩。修法：改传闭包 `(): void => { this.sideBarPanel(); }`，按词法捕获本组件 `this`（与官方 options 里 action 回调同机制），不新增自绘、不改 props / 事件。
  - **底栏**（`demo/entry/src/main/ets/pages/Home.ets:288` 起：**原生 `Tabs` + 自绘 tabBar**，不是 KitTabs / KitNavigationBar）：① **选中态错位**——栏项位置写死 0/1/2/3，Elevation 页签按 `KIT_CAPS.elevation` 裁剪，鸿蒙下内容位置整体前移一位，点开「设置」后底栏没有任何一项显示选中；改为 `tabPosition(role)` 单点真源 + `isTabActive(role)` 判据。② **指示器缺失**——补 M3 选中指示器（64×32 胶囊，`secondaryContainer` / `onSecondaryContainer`，宽高写死在节点上），③ **无过渡**——补隐式 `.animation`（200ms；「减少动效」开着时归 0）。`.scrollable(false)` / `barMode(Fixed)` / `barOverlap(true)` 不动：属既定交互口径。
  - **顶栏**：末位页签补 `DemoPageHeader`（= `KitTopBar`：标题「最小接入」+ 设置入口），四个页签顶栏口径统一。鸿蒙侧 `KitTopBar` 的 `actions` **无官方承载位**（HDS 标题栏尾部位只收 IconType，见 `packages/harmony/kit-harmony/src/main/ets/organisms/TopBar.ets:15`），故鸿蒙下页头齿轮不出现、设置入口走底栏「设置」页签——登记为已知差异，不塞假图标。
  - **「最小安装」→「最小接入」**：底栏文案、页签标题、页面首行改掉，首行一句话说明「本页演示消费 HAR 的最少代码」；文件名与路由名保留 `MinimalInstall`。`demo/pages.manifest.json` 的 `title` 同步（`nav.generated.ets` 重新生成）。
  - **设置页**：md3 四项齐全（主题模式 / 色板 / 减少动效 / 沉浸光感）；鸿蒙下 `KIT_CAPS` 仅 `themeMode` 为 true，只渲染主题模式段。「减少动效」原先按 `KIT_CAPS.themeMode` 渲染——鸿蒙包 `KitThemeShell` 无 duration 入口，等于是个点了没反应的死开关，改用「本风格是否有主题过渡」判据（现取 `KIT_CAPS.material`，md3 独有）整段不渲染，并在面板末尾印能力表读数（七项 ✓/✗）。根治需给 `CAPS` 加 `reduceMotion` 键（`scripts/select-style.mjs` + 两模板 + 第 17 道同步），超出本笔写域，留后续。
  - **`.gitignore` 加 `.dsh-ops/`**（DSH 面板运行产物）。注意：`.dsh-ops/panel/` 下有 3 个文件**已被 git 跟踪**（历史误提交），gitignore 对已跟踪文件不生效，需另一笔 `git rm --cached`，本笔不动。
  - **实测**：`bash scripts/build.sh` 十七道全 PASS（含第 16 道 `check-package`，`check-contract` adapter caps 六项 true）；md3 与 harmony 两模板 `demo/build.sh` 均出 HAP；harmony 装机后 `aa start --ps page pages/Organisms` 页面起来、进程存活、无新 jscrash（修复前同路径必崩，faultlog 有 `jscrash-com.example.arkuikit.harness-20261206131913299.log`）；md3 装机后同一路径亦无异常。设备侧只做 `install -r` / `aa start` / 只读 hilog，未做触摸、`uitest`、截图。

### Added

- **文档旧路径收口 + 第 17 道剥注释（#176，Closes #176）**：改 `ATOMIC.md`、`shared/theme/harmony/README.md`、`scripts/check-contract.mjs` 与本文件；**不动组件实现、结构、门禁判据、版本号**。
  - `ATOMIC.md` 28 处、`shared/theme/harmony/README.md` 4 处搬迁前路径（`kit/src`、`kit/Index.ets`、`kit/`）改到新布局（`packages/md3/kit/src`、`packages/md3/kit/Index.ets`、`packages/md3/kit/`）；只改路径串、不动结论（`demo/entry/src/main` 已是新布局，无改动）。
  - 第 17 道 `parseBarrel` 解析前先 `stripComments`：`//` 行注释与块注释替换成**等长空白**（保留换行与字符偏移，行号不变），字符串字面量里的 `//`（URL）不误剥、注释里的引号不会被当字符串起点；被整行注释掉的 `export { … }` 不再算「有导出」。
  - **变异自测真跑**：`packages/harmony/kit-harmony/Index.ets` 的 `export { KitText, KitTextScale, KitTextTone }` 整行注释 → 第 17 道 rc=1 并点名这三个名字；还原 → rc=0。另一条：插入含 `https://x` 与 `/*` 的行注释 + 字符串探针 → rc=0（未误伤后续解析）；还原。
  - 实测：`bash scripts/build.sh` 十七道 PASS。

- **鸿蒙模板接上深浅切换（#174，Closes #174）**：改 `scripts/select-style.mjs`、`scripts/check-contract.mjs` 与本文件；**不动组件实现、`packages/harmony/kit-harmony/src/**`、md3 包、版本号**。
  - 事实核对：鸿蒙包 `AppTheme` 自波 0（#133）起就带 `setMode` / `setSystemDark`（写 `harmony.themeMode` / `harmony.systemDark` 并 bump `harmony.revision`，明暗两表 `HARMONY_COLOR`），缺的只是适配层接线——本笔把鸿蒙分支的 `kitSetMode` / `kitSetSystemDark` 由空实现改为真实调用，`KIT_CAPS.themeMode` 改 `true`；第 17 道 caps 真值表同步为「md3 全 true；harmony 仅 themeMode true」，另加「多出未登记能力即红」。
  - 鸿蒙侧 `KitThemeShell` 不再只是透传容器：`@Prop @Watch('onModeChange') mode` + `aboutToAppear` 把模式下发到 `AppTheme.setMode`（本包 `AppTheme` 无 motion 入口，切换无过渡动画，作为已知让步）。
  - 宿主版本号桥：demo 页面 / 设置面板的 `@StorageProp` 硬编码 `'md3.revision'`（`@StorageProp` 只收字面量），鸿蒙包 bump 的是 `harmony.revision`，故适配层在 `kitSetMode` / `kitSetSystemDark` 里补一次 `md3.revision` bump，页面画布与文案才会跟着重建（组件本身早已订阅 `harmony.revision`）。
  - 第 17 道行白名单补三类生成行形状（`@Prop @Watch(...)` 成员、带参回调、`kitSetMode(this.mode);` / `bumpHostRevision();` 语句），判据不放宽。
  - **实测**：`--check --template md3` / `harmony` 双 rc=0；`bash packages/harmony/build.sh` 出 HAR、`bash demo/build.sh` 出 HAP、签名装机起均成功；设置页模式分段切 Dark → 页面底 `#FF000000` / 底栏 `#FF191A1C` / 选中段 `#FF317AF7`（暗色 primary），切 Light → `#FFFFFFFF` / `#FFF1F3F5` / `#FF0A59F7`（只读 `uitest dumpLayout` 取 backgroundColor，不截图、不点其他控件）。
  - 切回 md3 后 `bash scripts/build.sh` 十七道 PASS。
- **工程结构文档收口（布局 P4 / #172，Closes #172）**：新增 `docs/decisions/0011-project-structure.md`（三工程理由、demo 消费预构建 .har、`shared/` 跨包真源，以及「只增不改 vs 路径可随搬迁更新」的边界）；README 换成完整目录树 + 三条构建命令 + 平台前置（新增 §1.1 / §1.2）；CONTRIBUTING 写清「编号门禁只许在 `scripts/build.sh`」（否则 `check-gate-parity` 解析不到）；`docs/ci.md` §10 改为三工程结构并补第 5/14/16/17 道路径口径；全仓**叙述性**旧路径按新布局更新（历史 ADR 与 CHANGELOG 按只增不改豁免）。**不动代码、脚本、门禁判据、版本号**。
- **demo 切模板三件同源落盘（#168，Closes #168）**：改 `scripts/select-style.mjs`、`scripts/build.sh`、`demo/build.sh`、`demo/build-profile.json5`、`demo/entry/oh-package.json5`、`docs/ci.md` 与本文件；**不动组件实现、demo 页面正文、门禁判据、版本号**。
  - `select-style.mjs --template <id>` 新增三件写盘：① `demo/entry/oh-package.json5` 单包依赖（md3 → `file:../../out/har/md3.har`，harmony → `file:../../out/har/harmony/harmony.har`）；② `demo/build-profile.json5` 的 `products[0].runtimeOS` 随模板切、`compileSdkVersion` 只在 OpenHarmony 写、`compatible` / `target` 恒 26.0.0；③ `demo/entry/oh-package-lock.json5` 按所选 HAR 内层 `package/oh-package.json5` 的 version 重写（HAR 未构建时回落 `shared/version.json`；lock 文本与 `ohpm install` 输出逐字节一致，读 HAR 用 node 自带 zlib 解 tar，不依赖 tar 命令）。
  - `--check` 只校验不写盘：显式 `--template` 时还要求盘上落地的就是这个模板；依赖 / runtimeOS / lock 任一与所选模板不符即 rc=1，点名文件、当前值与应为值。
  - `demo/build.sh` 从依赖反推模板（不再假定 md3）：按模板选 `OHOS_BASE_SDK_HOME` / `DEVECO_SDK_HOME`、按模板解析 HAR 落位、让 `select-style --check` 按同一模板校验；`~/.ohpm` 不可写时 ohpm 的 HOME 落到 `demo/out/ohpm-home`。`scripts/build.sh` 加一句前置：demo 落地 harmony 就直接退出并提示切回（第 2/3/14 道判据把 demo 消费方钉在 md3，判据不改）。
  - **实测**：md3 落地态 `--check --template md3` rc=0、历史口径 `--check` rc=0；`bash demo/build.sh` 出 HAP → 签名 → `hdc install -r` + `aa start` 成功；切 harmony 后 `--check --template harmony` rc=0、`bash packages/harmony/build.sh` 出 HAR 成功；切回 md3 仍可装可启动；`bash scripts/build.sh` 十七道 PASS。
  - 打通原先登记的已知限制：harmony 落地态 `bash demo/build.sh` 曾停在 `CompileArkTS`——`ElevationLadder.ets`（`MD3_ONLY_ALLOW` 唯一豁免）被 `pages/Home.ets` 静态 import，`Cannot find module '@arkui-kit/md3'`。现 Home 不再引该正文：elevation 页签只留一行提示 + 复用页内已有的 `this.open` 跳 pages/Elevation（正文仍只在那一页，md3 侧功能不变）；`scripts/sign-and-install.sh` 的未签名 HAP 路径同步改到 demo 内的 demo/out/demo/（两种模板都出这一份），签名产物落 out/sign/。三段（md3 / harmony / 切回 md3）各装各起；切回后 17 道门禁 PASS。

### Added

- **demo 适配层 + 第 17 道扩判据（#162，布局 P2，Closes #162）**：改 `scripts/select-style.mjs`、`scripts/check-contract.mjs`、`demo/**` 与本文件；**不动 kit/、`harmony/kit-harmony/src/**`、`shared/**` 内容、版本号、runtimeOS**。
  - `select-style.mjs` 新增适配层生成：`demo/src/main/ets/adapters/kit.generated.ets` = 48 个「两包交集」的具名重导出（`packages.md3.exported` ∩ `packages.harmony.exported`）+ 13 个适配层自有成员（`KitMode` / `KitThemeShell`（`@BuilderParam content`）/ `KIT_PALETTES` / `KIT_CAPS` / `kitSetMode` / `kitSetSystemDark` / `kitMaterialOn` / `kitMaterialSupported` / `kitMaterialEnabled` / `kitSetMaterialEnabled` / `kitMaterialStateText` / `kitFloatingTabBarStyle`）。两套风格各出各的实现：能力为 true 写真实调用，false 写空实现并注明「本包未提供」，不假装。
  - `KIT_CAPS` 六项能力如实取自包的实际导出面：`material` / `elevation` / `skeleton` / `tooltip` / `palettes` / `themeMode`；md3 全 true、鸿蒙包全 false（对应 `contract packages.harmony.notProvided` 的 24 条）。
  - demo 的 14 条 import 全部改指适配层（13 条彻底改完；`ElevationLadder.ets` 保留 `@arkui-kit/md3` 直连——它用 md3 独有的 `AppTheme.elevation` / `KitShadow`，适配层不提供该名，登记为 `MD3_ONLY_ALLOW` 唯一豁免，其页面由 `essentialCaps: ["elevation"]` 在鸿蒙风格下移出路由）。
  - `demo/pages.manifest.json`：`exports` 收窄为适配层可见名（删掉 9 个不提供名：`AppMaterial` / `KitShadow` / `KitTheme` / `MaterialRole` / `Md3SchemeId` / `Md3ThemeMode` / `KitSkeletonBar` / `KitTooltip` / `KitTooltipPosition`），新增逐页 `caps[]` 与 `essentialCaps[]`；`essentialCaps` 不全满足的页整页移出 nav 与 `main_pages.json`（预期裁剪、不判红，PASS 行报 `trimmed=`）。
  - 裁剪：`pages/Elevation` 整页按 `essentialCaps` 移除（鸿蒙风格下 `trimmed=1`）；Home 的 Elevation 页签、Atoms 的 SkeletonBar 段、Molecules 的 Tooltip 段、设置面板的材质 / 色板 / 主题 / 减少动效四段都按 `KIT_CAPS` 不渲染；`SettingsPanel` 重写为 caps 驱动，全 false 时给一行说明而不是空白面板。
  - `check-contract.mjs` 新增第 4 组判据（门禁总数仍是 17）：① 适配层重导出名 == 两包交集（`notProvided` / `renamed` 因此天然被拒）；② 行白名单——适配层是生成物，只允许生成器产出的行形状，白名单外即红；③ 两套风格的 `KIT_CAPS` 必须等于真值表（`--print-adapters` 现算、不读磁盘，避免「磁盘只剩一种风格」的假绿）；④ 磁盘内容 == 它自己声明风格的生成结果。
  - **两次 `--check` 实测均 rc=0**：`--template md3` → `exports=73 intersection=48 pages=6 trimmed=0 nav=6 imports=110`（`canonical=yes`）；`--template harmony` → `exports=51 intersection=48 pages=5 trimmed=1 nav=5`（`canonical=no`——适配层 / nav / main_pages 是单文件单风格的，只有落地风格与磁盘逐字节对账）。
  - **变异自测真跑**：适配层里插入一行 `if (true) { }` → 第 17 道 rc=1，点名 `[adapter-line]` 与 `[adapter-drift]`，还原 → rc=0；重导出块加一个 `KitTooltip`（`notProvided`）→ rc=1，点名 `[adapter-extra]`，还原 → rc=0。
  - 已知限制：鸿蒙风格变体本笔只保证生成与门禁，不做 demo 构建验证（demo 宿主工程只按 md3 构建，`runtimeOS` / 依赖仍是 `@arkui-kit/md3`）；鸿蒙包 `AppTheme` 只暴露 color / scheme / radius / spacing / typography / strokeWidth，本笔不接 `setMode` / `setSystemDark`，适配层对应函数为空实现（`KIT_CAPS.themeMode = false`）。

### Changed

- **仓根共享物收进 `shared/`（#160，布局 P1）**：`theme/harmony/`、`contract/`、`version.json`、`tokens.hash` 四处用 `git mv` 移到 `shared/` 下（`shared/theme/harmony/`、`shared/contract/`、`shared/version.json`、`shared/tokens.hash`），**只改路径引用，不改门禁逻辑、不动组件与版本号**；第 1 / 14 / 17 道门禁脚本的路径常量、`styles.index.json` 的 `sources`、`tokens.hash` 条目、生成器文案、CI 注释与文档路径同步更新。

## [0.18.0] - 2026-12-06

> 两包锁步首发：`@arkui-kit/md3` + `@arkui-kit/harmony` 同为 0.18.0。版本单一真源改为 `version.json`（`version` 与 `packages` 两包版本必须全等），第 14 道门禁断言两包一致、各版本源与登记值一致；同笔落第 17 道 `check-contract.mjs`，门禁总数 16 → 17。

### Added

- **风格选择参数化 + demo 页面清单（#158，布局 P0，Closes #158）**：只改 `scripts/select-style.mjs`、新增 `demo/pages.manifest.json` 与其生成物、本文件；**不动 kit/、theme/、contract 内容、门禁脚本、版本号、runtimeOS**。
  - `scripts/select-style.mjs` 参数化：`--template md3|harmony`（默认 `md3`）、`--host demo|harmony-demo`；**默认目标从 `harmony/demo` 改为 `demo/`**，旧宿主只保留生成桶兼容（P3 随目录删）。不给参数的历史调用口径（`harmony/build.sh`）仍跑「demo=md3 + 旧宿主=harmony」两支。
  - 每个宿主三样生成物：① `kit.generated.ets`——该风格包的显式具名 re-export（禁 `export *`，md3 73 名 / harmony 51 名）；② `nav.generated.ets`——底栏项 = 页面清单 ∩ 导出集（md3 6 项）；③ `demo/src/main/resources/base/profile/main_pages.json`——可用页（同 ②，逐字节不变）。旧宿主只出 ①。
  - 新增 `demo/pages.manifest.json`：6 页（Home / Atoms / Molecules / Organisms / Elevation / MinimalInstall）逐页登记「该页及其本地子模块从 `@arkui-kit/md3` 需要的导出名集合」（8–30 个/页，取自现有页面的 import 图）。
  - 断言：清单里每页所需导出 ⊆ 所选风格导出集，缺就 exit 1 点名页面与缺失名字。**两次 `--check` 实测**：`--check --template md3` → rc=0（`exports=73 pages=6 nav=6`）；`--check --template harmony` → rc=1，点名「packages.harmony 下 6/6 页所需导出不全」，例如 `pages/Home 需要 16 个导出，packages.harmony.exported 缺：AppMaterial, KitShadow, KitTheme, MaterialRole, Md3SchemeId, Md3ThemeMode`——鸿蒙风格要灌进同一个 `demo/` 得先裁页或补导出，属预期红灯。
  - 已知限制：`nav.generated.ets` / `main_pages.json` 目前按 md3 生成，页面尚未 import 生成桶（迁移在后续波次）；`--template harmony` 的写盘档要等清单收敛到两风格交集才可用。

- **版本单一真源 `version.json` + 第 17 道接口契约门禁（#155，波 3c，Closes #155）**：新增 `version.json`（`version` + `packages["@arkui-kit/md3"]` / `packages["@arkui-kit/harmony"]`，三者必须全等——版本锁步、只 bump 一包等同分叉）；第 14 道 `check-release.mjs` 改为以它为单一真源，并新增 harmony 侧版本源（`harmony/kit-harmony/oh-package.json5`、`harmony/demo/oh-package-lock.json5`），断言每个版本源等于 `version.json` 里该包的登记值；两包版本同步到 0.18.0（`kit/oh-package.json5` / `kit/BuildProfile.ets` / `harmony/kit-harmony/oh-package.json5` / 两个 demo lock；鸿蒙包的 `BuildProfile.ets` 由 hvigor 生成、不入库，不列判据输入）。
  - 新增 `scripts/check-contract.mjs`（第 17 道，接入 `scripts/build.sh` 与 `.github/workflows/ci.yml`，门禁总数 16 → 17）：① `contract/index.contract.json` 的 `packages.<pkg>.exported` 并集 == 两包 `Index.ets` 具名导出集（多一个 / 少一个都点名）；② `packages.harmony.notProvided` 的 `entries` 确实不在 harmony 导出集、`renamed` / `harmonyOnly` 对得上、`counts` == 现算值；③ `docs/api`（md3）与 `docs/api-harmony`（harmony）的组件页集合 == 契约组件集。
  - `contract/index.contract.json` 的 `packages.md3.exported.dataTypes` 补 `KitCardVariant`（`kit/Index.ets` 一直导出，引导快照漏登）；`notProvided.fieldNote` / `gates.implemented` 改为第 17 道已落地。
  - **变异自测真跑**：临时删掉 `harmony/kit-harmony/Index.ets` 的 `KitSideSheet` 导出 → 第 17 道 rc=1，点名 `[contract-extra] 契约登记了 KitSideSheet（@arkui-kit/harmony），但 harmony/kit-harmony/Index.ets 没有具名导出它`；还原 → rc=0、`problems=0`。另把 `harmony/kit-harmony/oh-package.json5` 单独 bump 到 0.18.1 → 第 14 道 rc=1 并点名 `[lockstep]`，还原 → rc=0。门禁计数 16 → 17，`check-gate-parity` 的静态集合 15 → 16、分段描述改为「共 16 道」。
  - 版本口径：本笔是两包锁步首发，`[Unreleased]` 定稿为 `[0.18.0] - 2026-12-06`（既有条目全部保留）。

- **鸿蒙风格 demo 宿主落工程 + 生成桶选风格（#151，波 3b-1，Closes #151）**：纯新增/编辑 `harmony/**` 与 `scripts/select-style.mjs`、`docs/decisions/0010` 追加节、本文件；**不动 kit/、demo/、theme/harmony/**、门禁脚本、版本号、runtimeOS**。
  - 新增 `harmony/demo/` module（`demo_harmony`，entry HAP）：`build-profile.json5`（apiType stageMode / default target）、`hvigorfile.ts`（hapTasks）、`oh-package.json5`（`@arkui-kit/harmony: file:../kit-harmony`，同工程同 runtimeOS 故可源依赖）、`src/main/module.json5`（entry / EntryAbility / main_pages）、`src/main/ets/entryability/EntryAbility.ets`、`src/main/ets/pages/Home.ets`（**1 页**，只列包内确实提供的组件，页面上直接可读「鸿蒙风格 · @arkui-kit/harmony」+ `AppTheme.style`）、`resources/base/{profile/main_pages.json,element/{string,color}.json,media/{app_icon,startIcon}.png}`。
  - `harmony/build-profile.json5` 的 `modules` 加 1 行 `{ "name": "demo_harmony", "srcPath": "./demo" }`；`harmony/AppScope/app.json5` 补 `icon` / `label` 与最小 `AppScope/resources/base/{element/string.json,media/app_icon.png}`（HAP 打包要求 app 级可解析）。
  - `harmony/build.sh` 增 `assembleHap` 目标：先 `ohpm install --all`（本地模块依赖要 oh_modules 软链）→ `assembleHap` → 产物落 `harmony/out/demo/*-unsigned.hap`；HAP 之前先跑 `node scripts/select-style.mjs --check`（生成物过期 / 页面引到包内没有的名字即红）。日志分开落 `out/build.log` 与 `out/build-demo.log`。
  - 新增 `scripts/select-style.mjs`（薄版）：从 `contract/index.contract.json` 的 `packages.harmony.exported` 生成 `harmony/demo/src/main/ets/kit.generated.ets`——**显式具名 re-export，51 个名字（29 组件 + 11 数据类型 + 11 主题入口），禁 `export *`**；断言宿主页面对生成桶的 import 名 ⊆ 该导出集，页面直接 import `@arkui-kit/harmony` 也判红；`--check` 档另对账「生成物与 contract 一致」。**断言自测真跑**：探针页加 `import { KitTooltip } from '../kit.generated'` → rc=1 并点名「contract packages.harmony.exported 里没有这个名字」；删探针 → rc=0（`PASS select-style host=harmony exports=51 pages=1 imports=18`）。
  - `docs/decisions/0010-multi-package-styles.md` **只追加** §7「demo 拆两宿主 + 生成桶选风格」与 §7.1「与上文的已知不一致」：harmony 包 `KitStyleId` 实为单字面量 `'harmony'`（`harmony/kit-harmony/src/main/ets/theme/AppTheme.ets:86`），与 §4 原文的 `harmony-next` 不同，**以代码为准**、不回改 §4；§4「demo 只保留一个」在拆包后的准确含义是「每包一个宿主」。
  - **构建实测**：`bash harmony/build.sh` 出 harmony/out/har/harmony.har（133,887 B）与 harmony/out/demo/demo_harmony-default-unsigned.hap（585,760 B；构建产物不入库，故不写成仓内路径反引号）；`bash scripts/build.sh` 17 道全绿。
  - **未人测**：本轮只跑门禁与两条构建，**没有任何设备操作**；HAP 未签名、未安装，页面观感与触控待用户人测。

- **门禁工具链：tokens 防漂移 + 两包 API 文档 + contract 差集登记（#149，Closes #149）**：只改门禁脚本 / 文档生成器 / contract / docs，**不动 kit/、demo/ 与组件实现**；门禁总数仍 16（扩维、不新增脚本），版本不动。
  - 第 1 道 `scripts/check-kit-tokens.mjs` 扩一条断言：鸿蒙包 token 副本 `harmony/kit-harmony/src/main/ets/tokens/styles/harmony.tokens.json` 与真源 `theme/harmony/harmony.tokens.json` 除顶层 `name` / `style` 外**逐键相等**（283 键），分叉即点名键路径。变异自测真跑：副本 `state.scrimSheet` `0.32` → `0.33` → rc=1 并点名 `鸿蒙副本与真源不一致：state.scrimSheet 副本=0.33 真源=0.32`；还原 → rc=0、`drift=0`、`git diff` 干净。
  - 第 12 道 `scripts/gen-api-docs.mjs` 参数化（`--pkg kit|harmony`，缺省两包都跑）：同一份解析与渲染跑两遍，新增 `docs/api-harmony/`（鸿蒙包 29 个组件 / 30 个文件），`--check` 缺省同时校验两包无漂移；`docs/api/` 逐字节不变（无历史 diff）。
  - `contract/index.contract.json` 增 `packages.harmony.notProvided`：按两包 `Index.ets` 的**实际**导出集求差（73 − 51 = 25），24 个真不提供（理由只取「官方无对应件」「必须自绘（违禁自绘约束）」两类）+ 1 个改名（`Md3ThemeMode` → `KitThemeMode`），另记 `harmonyOnly` 2 条与 `counts` 对账。
  - `docs/ci.md` 同步三处判据（第 1 道 tokens 漂移、第 12 道双包、contract 新字段）与第 1 / 12 道的实测读数。
  - **未人测**：本轮只跑门禁与构建，**没有任何设备操作**。

- **鸿蒙包波 2c-b：6 个导航类组件换 HDS 官方载体进包（#147，Closes #147）**：纯新增 `harmony/kit-harmony/src/main/ets/{molecules/ListItem,organisms/TopBar,organisms/NavigationRail,organisms/NavigationBar,organisms/Drawer,organisms/SideSheet,organisms/NavItem}.ets` 与桶导出、contract 登记，**不动 kit/ 与 demo/**、无 token 数值变更、不 bump 版本。
  - 载体：KitListItem → 官方 `HdsListItem` + `HdsListItemCardOptions`（textItem / suffixItem / enable / onClick / accessibilityOptions）；KitTopBar → 官方 `HdsNavigation` 的标题栏位（titleBar.content.title / backIcon / divider、hideBackButton）；KitNavigationRail → 官方 `HdsSideBar`(Start) + `HdsSideMenu` 菜单项；KitNavigationBar → 官方 `HdsTabs` 底部页签栏（**近似**，HDS 无独立底栏，HdsActionBar 是操作条不可替代）；KitDrawer → 官方 `HdsSideBar`(Start, 360vp)；KitSideSheet → 官方 `HdsSideBar`(End, 240–400vp 夹紧)。props 与 md3 **同名同义**，新增数据类型 `KitNavItem`（同 md3）。
  - import 验证：`import { HdsListItem, SuffixText, SuffixArrow, HdsNavigation, DividerShowType, HdsSideBar, HdsSideMenu, HdsSideMenuMainItem, HdsTabs } from '@kit.UIDesignKit'` 在 runtimeOS=HarmonyOS 下编译通过。
  - **官方缺口如实登记（不假装做了，详见 contract divergences.harmony-wave2c-b-hds）**：KitListItem 的 suffixItem 只有一个槽（「尾部文字 + 箭头」做不出），HdsListItemCardOptions 无分隔线字段（showDivider 改由官方 Divider 原子补一条）；KitTopBar 的 actions @BuilderParam 无官方承载位（HDS 标题栏尾部只收 IconType 菜单项，不收 CustomBuilder）故保留不渲染，busy 无官方骨架；KitNavigationRail 的 HdsSideMenu 无 disabled / 圆点角标 / glyph 文本字形 / showLabels / 整体禁用入口；KitNavigationBar 无 per-item 禁用与角标入口，选中 pill 与 200ms 指示条不出现；KitDrawer / KitSideSheet 的遮罩只覆盖侧栏容器自己的内容区，不是 md3 的整页系统遮罩。
  - **载体偏离任务书指派**：KitSideSheet 指派载体 `HdsSideMenu` 只收 items / selectedIndex / maxItemTextLines，**没有内容槽**，装不下 content、也做不出版面/宽度/遮罩，故改用同为官方 HDS 的 `HdsSideBar`(End) 作最接近官方形态；`HdsSideMenu` 已用于 KitNavigationRail 的菜单项列表。
  - contract/index.contract.json：packages.harmony.exported 增 6 个组件与 1 个数据类型（KitNavItem），divergences 增 harmony-wave2c-b-hds。
  - **构建实测**：`bash harmony/build.sh` 出 `harmony/out/har/harmony.har`（130.7 KB），`bash scripts/build.sh` 17 道全绿（第 10 道 `harmony=31 files 0 selfdraw`），出 `out/har/md3.har` 与 demo HAP。
  - **未人测**：本轮只跑门禁与两条构建，**没有任何设备操作**；HdsSideBar 两栏容器里「空内容区 + 固定宽度」的实际观感、HdsSideMenu 菜单项在侧栏内的选中高亮、HdsTabs 页签栏高度与内容区为 0 的退化表现均待真机确认。

- **鸿蒙包波 2c：KitTabs / KitSnackbar 换 HDS 官方载体进包（#145，Closes #145）**：纯新增 `harmony/kit-harmony/src/main/ets/{organisms/Tabs,molecules/Snackbar}.ets`、桶导出与 contract 登记，**不动 kit/ 与 demo/**、无 token 数值变更、不 bump 版本。
  - 载体：KitTabs → 官方 `HdsTabs`（@kit.UIDesignKit，子组件仍是官方 TabContent）；KitSnackbar → 官方 `HdsSnackBar`（命令式 class，`show()` / `dismiss()`）。props 与 md3 **同名同义**，受控口径不变。
  - import 验证：`import { HdsTabs, HdsSnackBar } from '@kit.UIDesignKit'` 在 runtimeOS=HarmonyOS 下编译通过；产物 `harmony/out/har/harmony.har` 的 `package/ets/modules.abc` 里可见 `HdsTabs` / `HdsSnackBar` 与 `@bundle:com.huawei.hmos.hdscomponent/HdsComponent/ets/pages/HdsSnackBar`。
  - V1→V2：HdsTabs 是 V1 组件（`declare const HdsTabs: HdsTabsInterface`，官方 examples 用 `@Component`），HdsSnackBar 是普通 class —— 两者都没有 @Param，@Prop→@Param 在这两个载体上不存在边界，V1 父组件直接可用。
  - **官方缺口如实登记（不假装做了）**：HDS 底部页签标准形态是「图标 + 文字」而本包 API 只有文字（tabs: string[]），页签项只放排版原子、不画 md3 的 200ms 指示条；页签栏背景 / 高度 / 悬浮由 HDS 默认给，不受本库 token 完全控制；HdsSnackBar 的 operation 参数必填，无 actionLabel 时改给官方关闭按钮，且 HDS 没有「已消失」回调，onHide 由本包同 duration 计时器上报。详见 contract divergences.harmony-wave2c-hds。
  - **未人测**：本轮只跑门禁与两条构建，**没有任何设备操作**；HDS 页签栏的默认外观、SnackBar 的浮层位置与计时对齐待真机确认。

- **鸿蒙包波 2b：9 个组合件换官方载体进包（#143，Closes #143）**：纯新增 `harmony/kit-harmony/src/main/ets/{molecules,organisms}` 与桶导出、contract 登记，**不动 kit/ 与 demo/**、无 prop 签名变更、无 token 数值变更、不 bump 版本。
  - 9 个组件全部「官方组件 + 参数/样式属性、零自绘」，props 与 md3 **同名同义**，分层照 md3 版：KitCardHeader（官方 Row / Column / Text 被动布局）、KitCard（官方 Column 容器 + backgroundColor / borderRadius / border / opacity）、KitSectionList（官方 List + ListItemGroup + ListItem + List.divider(ListDividerOptions)）、KitSearchField（官方 Search：placeholderColor / textFont / caretStyle / cancelButton）、KitSegmentedControl（官方 CapsuleSegmentButtonV2）、KitMenu（官方 bindMenu + Menu + MenuItem：selected / selectIcon / contentFont / enabled）、KitDialog（官方 @CustomDialog + CustomDialogControllerOptions）、KitBottomSheet（官方 bindSheet + SheetOptions）、KitProgress（官方 Progress：ProgressType.Linear / Ring + LinearStyleOptions / RingStyleOptions）。
  - 几何与配色一律取 harmony token（AppTheme.spacing / radius / typography / strokeWidth / state / scheme），无字面色值、无裸 opacity；48vp 热区用 constraintSize / height；按压与键盘焦点交官方（stateEffect / 系统默认焦点框），**不用 .overlay**；浮层（菜单 / 弹窗 / 半模态）一律 0 尺寸宿主 + 官方页面级载体，不进布局。
  - **官方缺口如实登记（不假装做了）**：Progress 的 ProgressType 无不确定档（LinearIndeterminate 退回官方 enableScanEffect 扫光近似，未人测），且 4vp 停止点 / track-gap / 波浪形态官方无入口；SegmentedControl 指示器形态由官方胶囊档定、无逐段颜色入口，V1 里用 V2 的 @Param 下发未人测；Menu 的阴影由系统容器给、官方 Menu 子组件只允许 Option/MenuItem/MenuItemGroup（items[].divider 保留但无视觉）；Card 的 elevated 用 1vp outlineVariant 描边（鸿蒙 elevation 全零）；Search 的 onClear 由 onChange('') 推断；Dialog / BottomSheet 不带 systemMaterial。详见 contract 的 divergences.harmony-wave2b-composite-gaps。
  - contract/index.contract.json：packages.harmony.exported 增 9 个组件与 4 个数据类型（KitMenuItem / KitSection / KitCardVariant / KitProgressType），divergences 增 harmony-wave2b-composite-gaps。
  - **未人测**：本轮只跑门禁与两条构建，**没有任何设备操作**；V2 子组件在 V1 父组件里的 @Param 实时下发、扫光近似的实际观感、菜单系统的分隔呈现均待真机确认。

- **鸿蒙包波 2a：7 个原子/分子换官方载体进包（#141，Closes #141）**：纯新增 harmony/kit-harmony/src/main/ets/{atoms,molecules} 与桶导出、contract 登记，**不动 kit/ 与 demo/**、无 prop 签名变更、无 token 数值变更、不 bump 版本。
  - 7 个组件全部「官方组件 + 参数/样式属性、零自绘」，props 与 md3 **同名同义**：KitCheckbox（官方 Checkbox：select / shape(ROUNDED_SQUARE) / selectedColor / unselectedColor / mark(MarkStyle)）、KitRadio（官方 Radio：checked / radioStyle(indicatorType = RadioIndicatorType.DOT)）、KitSlider（官方 Slider：blockStyle / trackThickness / blockSize / blockColor / trackColor / selectedColor）、KitSpinner（官方 LoadingProgress：color / width / height）、KitBadge（官方 Badge：count / maxCount / position / BadgeStyle）、KitChip（官方 Toggle(ToggleType.Button) 承载选中态 + SymbolGlyph(sys.symbol.checkmark)）、KitFormField（官方 TextInput + 官方 Text 承载 label / helper / error）。
  - 几何与配色一律取 harmony token（AppTheme.spacing / radius / typography / strokeWidth / state / scheme），无字面色值、无裸 opacity；48vp 热区用尺寸属性保证；状态层与焦点框交官方（stateEffect / 系统默认焦点框），**不用 .overlay**；accessibilityRole / accessibilityChecked / accessibilitySelected / accessibilityStateDescription 按 md3 同口径补（通用属性）。
  - **官方缺口如实登记（不假装做了）**：Checkbox 无 indeterminate 视觉入口（只用读屏文案「部分选中」）、Slider 无滑块外圈晕圈、Badge 无圆点形态（dot 仅接口兼容保留）且 BadgeStyle 无圆角、Chip 的 hover/pressed 叠色在 Toggle 上不体现、FormField 的聚焦描边交给系统默认焦点框；详见 contract 的 divergences.harmony-wave2a-carrier-gaps。
  - contract/index.contract.json：packages.harmony.exported 增 7 个组件与 3 个数据类型（KitSpinnerSize / KitBadgeTone / KitChipVariant），divergences 增 harmony-wave2a-carrier-gaps。
  - harmony/build.sh：只改失败提示文案（原来写「本机只装了 26.0.0」，已失真，改为现状：本机已装 26.0.1，SDK 目录名需按 stage: Beta1 建 26.0.1-B1 软链）。
  - **未人测**：本轮只跑门禁与两条构建，**没有任何设备操作**；Chip 的 backgroundColor 与 selectedColor 叠加先后、Badge 的 0 尺寸锚点定位均待真机确认。

- **鸿蒙包骨架波 0：`@arkui-kit/harmony` 独立工程 + contract 引导快照（#133，Closes #133）**：纯新增，**不动 `kit/` 与 `demo/`**、无 prop / token 数值变更、不 bump 版本（两包首发 0.18.0 在波 3）。
  - `harmony/`：独立 hvigor 工程（`runtimeOS: HarmonyOS`，`compatibleSdkVersion` / `targetSdkVersion` = 26.0.0；`compileSdkVersion` 按官方错误码 00303-1 省略，由 DevEco 内置 SDK 决定），模块 `kit_harmony`（HAR，包名 `@arkui-kit/harmony`，版本与 md3 锁步 0.17.0）；`harmony/build.sh` 只做 `assembleHar` + 包内 tar 清单，**不安装、不上设备**。
  - 3 个代表组件（纯官方件 + 参数、零自绘，props 与 md3 **同名同义**）：`KitText`（官方 `Text`）、`KitDivider`（官方 `Divider`）、`KitIcon`（官方 `SymbolGlyph`）；`harmony/kit-harmony/Index.ets` 具名导出（禁 `export *`）。
  - tokens：`harmony-next.tokens.json` 复制为 `harmony/kit-harmony/src/main/ets/tokens/styles/harmony.tokens.json`（键集与 md3 相同，`$r('sys.color.*')` 不换；`name` / `style` 改为 `harmony`）。
  - `contract/index.contract.json`：冻结 `@arkui-kit/md3` 在 `e45fd52` 的导出集作为**引导快照**，显式声明「本快照为引导，不是永久以 md3 为源」（contract 为人工维护单一源）。
  - 第 10 道门禁**扩第二维**（同一脚本、总数仍 16）：只扫 `harmony/`，剥注释与字符串字面量后禁图形绘制（`Canvas` / `Path` / `Shape` / `Circle` / `Ellipse` / `Rect` / `Polyline` / `Polygon`）、`.overlay(`、`.contentModifier(`、`.drawModifier(`；`SymbolGlyph` / `Row` / `Column` / `Stack` 等官方容器不拦；「拼装仿造控件」静态不可判 → 只 WARN `@Builder` 数量并登记为不可自动化项（`docs/ci.md`）。变异自测：临时加 `Canvas() { }` → 红并点名 `file:line`，还原 → 绿。
  - CI：`.github/workflows/ci.yml` 加鸿蒙构建占位 step（只守 `harmony/build.sh` 存在并显式打印 SKIP，ADR 0010 §3）；`docs/ci.md` 补第 10 道第二维与盲区、CI SKIP 形态、本地判据与**本机阻塞记录**（§10）。
  - **构建实测（如实登记，未绕过）**：装 HarmonyOS SDK 26.0.1 后 `bash harmony/build.sh` 出 `harmony/out/har/harmony.har`（24.3 KB / 30 tasks），`bash scripts/build.sh` 侧门禁全绿并出 `out/har/md3.har` 与 demo HAP。两处本机环境前提（不改仓配置）：hvigor 按 `sdk-pkg.json` 的 `stage: Beta1` 要求 SDK 目录名为 `26.0.1-B1`（Arch 包装成 `26.0.1`，按 `docs/ci.md` §10 建软链即可）；cmdline hvigor 直连编 OpenHarmony 工程报 `00302013`，用 `HVIGOR_HOME=/opt/deveco-studio/tools/hvigor` 同一版本可构建。
  - **未做（如实登记）**：`docs/api` 未出 harmony 页（第 12 道只投影 md3）；第 17 道 `check-contract.mjs` 未实现（ADR 0010 §3 定为后续波次）；`version.json` 与第 14 道多包版本扩维留到发版波次。
  - **未人测**：纯骨架，本轮只跑门禁与构建，**没有任何设备操作**。

### Fixed

- **鸿蒙 demo 装机：compatible/target 降 26.0.0，minAPIVersion 260000026 装进 API 26.0.0 模拟器（#157，Closes #157）**：只改 `harmony/build-profile.json5`、`harmony/sign-and-install.sh` 的失败提示、本文件与 `docs/ci.md` §10；**不动 `kit/`、`demo/`、`harmony/kit-harmony/src/`、`theme/harmony/`、门禁脚本、版本号、runtimeOS**。
  - **根因**：`compatibleSdkVersion` / `targetSdkVersion` 决定产物 `module.json` 的 `minAPIVersion`。此前跟本机 SDK 写 26.0.1 → 产物 `minAPIVersion=260001026`；模拟器 `const.product.software.version=260000`（API 26.0.0），`hdc install -r` 报 `code:9568297 install failed due to older sdk version in the device`。
  - **改法**：`compatibleSdkVersion` / `targetSdkVersion` → `26.0.0`；`compileSdkVersion` **仍省略**（跟随工具链 26.0.1）。实测显式写 compileSdkVersion 一律编不过：`26.0.1` → `00303312`（SDK 路径下找不到该版本）、`26.0.1(26)` → `00303313`（configured version: 26 ≠ DevEco Studio 26.0.1），故降 compatible 是唯一正路，不需要降 compile SDK、不伪造 profile。
  - **实测（模拟器 127.0.0.1:5555，未点击未截图）**：`unzip -p <hap> module.json` → `minAPIVersion=260000026 targetAPIVersion=260000026`；签名后 901,115 B；`hdc install -r` → `install bundle successfully`；`aa start -a EntryAbility -b com.example.arkuikit.harmony` → `start ability successfully`。
  - **环境前提（入 `docs/ci.md` §10，不改仓配置）**：`/opt/deveco-sdk` 现为只读，`26.0.1-B1` 软链建不进 `/opt` → 改用可写 SDK root（`HarmonySDK/26.0.1-B1 -> /opt/deveco-sdk/HarmonySDK/26.0.1`，如 `harmony/out/sdkroot`）并以 `DEVECO_SDK_HOME` 指向它，本机 `bash harmony/build.sh --install` 全链路跑通；这是同一个 SDK 的目录名映射，不是伪造版本。
  - **失败提示改正**：`sign-and-install.sh` 原来对 9568297 给的解法是「装 SDK 26.0.0 并改 compatible/target」，实测证明同一 26.0.1 SDK 只改 compatible/target 即可，提示已按实测改写。

- **Progress 对齐 M3 五项（#113，Closes #113）**：只改 `kit/src/main/ets/organisms/Progress.ets` + 文档（spec §4.18 更正、新增事实页 `docs/facts/md3-progress-indicator.md`、`docs/api` 重出）；**无 prop 签名变更、无 token 数值变更**。
  - **确定档补 4vp 停止点**：Compose `LinearProgressIndicatorTokens.StopSize` = 4dp；停止点挂 `.overlay()`（不进布局，宿主高度仍是 4vp 轨道高），取 `spacing.xs`(4vp) + `primary`（Compose `drawStopIndicator` 与 active indicator 同色）。v0_192 的 linear token 表**没有** stop-size，故按 Compose 常量取 spacing、**不进 `tokens`**。
  - **线性不确定档：注释与取值对齐到 30%**（此前注释写「1/3」、取值 `SEGMENT_RATIO = 0.3`）。本仓仍是**简化实现**（单片段匀速平移），上游是两条 bar 各自 `scaleX` + `translate`（`progress/internal/_linear-progress.scss:124-170`）——不把简化说成官方实现，已写进文件头「已知简化」。
  - **线性 track 色 `surfaceVariant` → `surfaceContainerHighest`**（两处：不确定档轨道 Row、确定档 `Progress.backgroundColor`）：v0_192 的 `md.comp.linear-progress-indicator.track-color` = `surface-container-highest`。
  - **环径钉 v0_192 的 48vp（不改 40）**：v0_192 `md.comp.circular-progress-indicator.size` = **48px**，与现行 M3（Compose `CircularProgressIndicatorTokens.Size` = **40dp**）不同；本仓 token 基线的 `upstreamVersion` 就是 `material-web@v0_192`，环径随基线走，改 40 等于换基线（拍板项）。结论与上游值落 `docs/facts/md3-progress-indicator.md`。
  - **spec §4.18 错述改正**：原文写「`@material/web@2.5.0` 没有进度组件的 token 文件（该包内这些路径实测 404）」是**错的**——`tokens/versions/v0_192/_md-comp-linear-progress-indicator.scss` 与 `_md-comp-circular-progress-indicator.scss` 都是 jsdelivr 直读 **200**；真缺口是 `md.comp.linear-progress-indicator.*` / `md.comp.circular-progress-indicator.*` 这层**组件级 token 未入本仓 `tokens/`**（tokens 只收 md.sys 系统级档位）。
  - **未做（如实登记，不假装做了）**：① 轨道与指示条之间的 **gap**——官方 `Progress` 的 `LinearStyleOptions` 只有 strokeWidth / strokeRadius / scanEffect，无分段或 gap 入参（SDK `progress.d.ts:424`），要画必须把轨道改成自绘分段，属「官方件优先 vs 自绘」的保真权重取向，**登记为待拍板**；② 不确定环形仍由 `KitSpinner` 顶替；③ 波浪（M3 Expressive）走 #115 单独做。
  - **未人测**：停止点 4vp 的大小/对位、30% 片段的速度与观感只能真机 / 模拟器人测；本轮只跑到门禁 9 与 `bash scripts/build.sh`（16 道门禁）绿，**没有任何设备操作**。

- **Menu 对齐 M3 上游 v0_192 的四项（#110，Closes #110）**：只改 `kit/src/main/ets/molecules/Menu.ets`；键盘语义（#89）与选中态口径（`✓` + `onSurface`@hover、行高 48vp）未动。
  - **分隔线上下留白**：上游 `menu/internal/_menu.scss:133-135` 对分隔线写的是 `margin: 8px 0`；此前只给了左右 8vp inset、上下 0，分隔线紧贴相邻项。现改为外层 `Column` 上下各 `spacing.sm`（8vp）、左右 0 —— `KitDivider` 的 inset 只作用在主轴两端，不为此扩原子 props。
  - **item 内边距 12 / 24 → 16 / 16**：`tokens/versions/v0_192/_md-comp-list.scss:152,225` 的 `list-item-leading-space` / `list-item-trailing-space` 都是 16px（jsdelivr 直读 200）。
  - **滚动与高度上限**：条目列表进 `Scroll`，`.constraintSize({ maxHeight: 8 × 48vp = 384vp })` + `.scrollBar(BarState.Off)`（M3 菜单不画滚动条）。M3 / v0_192 均无「菜单最大高度」token，8 项 × 行高是**按条目数估算的规格值**，已登记为**待补 token**（`MENU_MAX_VISIBLE_ITEMS`，见 spec §4.17）。
  - **位置仍无边缘翻转（已知限制，如实登记，未假装做了）**：组件只拿得到 `anchorX` / `anchorY`（相对宿主 Stack 原点），读不到宿主容器宽高，也读不到锚点在屏幕上的绝对位置（`onAreaChange` 只回自身盒子），因此算不出「右 / 下边缘是否溢出」与翻转落点；做真碰撞探测需新增视口 / 容器尺寸入参（API 变更），故锚点靠右 / 下边缘时菜单会越界，已写进文件头注释。
  - **未人测**：滚动跟手、长菜单截断位置、分隔线上下留白的观感只能真机 / 模拟器人测；本轮只跑到门禁 9（布局稳定性 PASS）与 `bash scripts/build.sh`（16 道门禁 + kit HAR + demo HAP）绿，**没有任何设备操作**。无 prop / token 变更，版本仍 `0.17.0`。

### Changed

- **鸿蒙主题拆成仓根独立真源 `theme/harmony/`**：`kit/src/main/ets/tokens/styles/harmony-next.tokens.json` → `theme/harmony/harmony.tokens.json`（移动，不是复制）；新增 `theme/harmony/HarmonyTheme.ets`（仓根可读投影）与 `theme/harmony/README.md`；`AppTheme.ets` 里 135 行 `harmony-next:begin/end` 生成段删除，改为 `import { HARMONY_NEXT_* } from './HarmonyTheme'`。**无 prop 变更、无 token 数值变更**（JSON 重新生成后 sha256 逐字节相同），版本仍 `0.17.0`。
  - **为什么 .ets 有两份**：ArkTS 编译器拒绝跨模块相对导入（`00309001 Cannot import files from an external module using relative paths`，官方错误页 `ide-hvigor-errorcode-00309`），kit 模块内不能直接 import 仓根 `theme/`；故 `kit/src/main/ets/theme/HarmonyTheme.ets` 是编译投影，与仓根那份由生成器一次写出、除 import 行外逐字节相同。数值真源仍只有一份 JSON。
  - **生成器**：`scripts/gen-harmony-next-tokens.mjs` 输出改为上述三份产物，新增 `--check`（只比对不写）；第 1 道 `check-kit-tokens` 对有 `sources` 声明的风格调它，漂移即 FAIL。
  - **门禁路径对齐**：`styles.index.json` 新增 `sources` 映射（第 1/5/11/16 道按它解析真源路径）；`check-package` 对模块外真源不再要求随包发布，改为「包里若仍有旧副本即 FAIL」并记 note。第 2 道 `check-kit-imports` 口径未放宽。
  - **未人测**：demo 切风格的静态证据是 `SettingsPanel` 读 `AppTheme.styleIds`（仍两值）、`AppTheme.styleColor()` 仍按 `style==='md3'` 分叉；本轮只跑 16 道门禁与 `bash scripts/build.sh`，**没有任何设备操作**。
- **ADR 0009 / 0010 落定：三条架构决策与 W2 结果（#134，Closes #134）**：纯文档，只改 `docs/decisions/0009-official-first.md`、`docs/decisions/0010-multi-package-styles.md` 与 `CHANGELOG.md`（两篇 ADR 只增不改）；**无源码、无 prop、无 token 数值变更**，版本仍 `0.17.0`（0.18.0 是拆包首发口径，未随本笔落地）。
  - **0010 三条 open 拍板**：① **版本锁步**——两包同版本，`@arkui-kit/harmony` 首发对齐 **0.18.0**，单一 `version.json` 为源，第 14 道发布治理门禁扩成「多包版本一致」，只 bump 一包即 FAIL；② **`contract/` 冻结为人工维护的单一源**（不从 md3 生成），理由是避免 md3 变特权包、鸿蒙的官方组件差异必须显式登记而不是默认跟 md3，第 17 道判三方逐字节相等；③ **`harmony` 编译只在本地、CI 记 SKIP**——CI 只守静态契约一致性，编译验证走本地 `bash harmony/build.sh`，PR 模板必填 hvigor 末行回执，不做 SDK 镜像。另记**顺序调整**：波次改为 **harmony-first**（先鸿蒙风格，md3 侧只保留在跑收尾）。
  - **0009 W2 结果**：`KitMenu` 已换官方 `bindMenu` 载体——`MenuOptions` 无 `shadow`（`common.d.ts:15647`）故 MD3 `elevation.level2` 表达不了、改由系统菜单容器提供；不能指定绝对坐标（`anchorPosition` 参照绑定件左上角）；`anchorX` / `anchorY` 保留但作废（`@deprecated #130`）；键盘删除我们多余的逐项 `onKeyEvent` 与焦点序列器、保留系统行为，**↑↓ 顺序 / 焦点环 / Enter / Esc 未验证、需人测**。`KitTooltip` **不换** `bindTips`（`common.d.ts:21445`）：`TipsOptions` 无 placement / offset / padding / backgroundColor / shadow，只支持 hover、无长按、无 duration 自收，换过去会丢 Touch 长按触发与 MD3 视觉；将来若做桌面 hover 轻提示应新增薄接口。同笔登记通用原则：**浮层类组件优先系统自动定位与避让，禁止不必要的绝对坐标入参**。
  - **鸿蒙包禁自绘（追加，优先级最高）**：`@arkui-kit/harmony` 不得用 `Canvas` / `Path` / `Shape` 直接绘制、不得用容器组件拼装仿造控件、不得用 `.overlay(builder)` 自绘状态层 / 焦点环，只允许「官方组件 + 样式属性」；并明确五项禁止——① `Canvas` / `Path` / `Shape` / `Circle` / `Rect` 等图形组件绘制；② 用 `Row` / `Column` / `Stack` 拼装仿造控件；③ `.overlay(builder)` 自绘状态层 / 焦点环 / 指示条；④ `contentModifier` 换内容树；⑤ `drawModifier`。现状通用的「状态层 overlay + 自绘焦点环 + 自绘选中指示条」在鸿蒙包**一律不保留**，只能吃官方组件自带的按压 / 焦点 / 选中反馈。推论：官方无对应件且必须自绘的组件（SkeletonBar、Progress 波浪档、Tooltip 待裁决）**鸿蒙包不实现**；两包 contract 改为「**可实现的交集**」而非完全相等，第 17 道判据同步收窄。
  - **未人测**：本笔纯文档，只跑 16 道门禁与 `bash scripts/build.sh`，**没有任何设备操作**。
- **Menu 换官方 `bindMenu` 载体（#130，Closes #130）**：只改 `kit/src/main/ets/molecules/Menu.ets` + `demo/src/main/ets/Molecules.ets` + spec §4.17 / README §5.13 / `docs/api` 重出；**prop 集合、类型与默认值不变**（`anchorX` / `anchorY` 保留但作废），无 token 数值变更，版本仍 `0.17.0`。
  - **载体**：`build()` 从「`Stack` + `.position(anchorX, anchorY)` + `if (show)`」改成 0 尺寸宿主 + `bindMenu(this.show, this.menuBody, { onWillDisappear })`（与 `KitBottomSheet` 的 0 尺寸宿主同一写法）；原 `Column` 主干原样搬进 `@Builder menuBody()`。位置 / 边缘翻转 / 避让 / 点外关闭由系统菜单容器托管——**#110 第 4 项登记的「锚点靠右 / 下边缘越界」已知限制随之消灭**（不是把自绘碰撞修好了，是不再自绘位置），代价是组件不能再指定绝对坐标；这是用户口径「关于坐标和布局，最好都是自动位置，尽量少的直接设置坐标」的落地。
  - **`anchorX` / `anchorY` 保留并标废弃**：语义作废（传了不生效），保留**只为不破坏调用方编译**；锚点改由绑定件在布局里的位置决定。demo `Molecules.ets` 的锚点写法同步去掉 `anchorX` / `anchorY`。
  - **键盘（#89 → #130 结论：保留系统行为，删我们多余的处理）**：逐项 `onKeyEvent`（↑↓ / Home / End / Enter / Esc 自实现）与系统菜单自带导航会**双处理**，故删掉 `dispatchKey` / `handleKey` / `stepFocus` / `boundaryIndex` / `moveFocusTo` / `focusKey` / `MenuFocusSequencer` 与 `KeyCode` 导入；逐项 `.focusable()` 与 `onFocus` / `onBlur` 保留（焦点环与 focus 状态层读 `focusedIndex`）。**未验证、需人测**：`↑↓` 实际顺序 / 焦点环可见性 / Enter 触发 / Esc 收起——实现者禁设备操作，只做静态判断：SDK 26 的 `MenuOptions` / `ContextMenuOptions` 里没有「自定义 builder 内容的键盘处理」开关，菜单容器的键盘导航与 Esc / 点外关闭是系统件行为。
  - **阴影来源变更（如实登记，不假装 MD3 层级还在）**：容器阴影改由系统菜单容器提供，不再叠 `elevation.level2` 的 `.shadow()` 与层级线——`MenuOptions`（= `ContextMenuOptions` + `title` / `showInSubWindow`）**无 `shadow` 字段**，MD3 level2 表达不了；无阴影风格（harmony-next）在菜单浮层上同样退化为系统默认。写法落 spec §4.17 与 `docs/api/kit-menu.md`（生成器重出）。
  - **关闭语义变更**：点外 / Esc / 选中后的收起由系统直接执行，并经 `onWillDisappear` 回写 `onClose`；不再有「Esc 只上报、菜单不自行收起」的旧行为，`show` 仍是显示的唯入口，调用方收到回调后置 false 保持同步（与 `bindSheet` 的 `onDisappear` 同形）。
  - **不改版本、不进 `DEPRECATIONS.md` 的理由**：prop 集合 / 类型 / 默认值未变（两处作废但保留），按仓内先例（#113 / #114 / #123）与「无 prop 签名变更不 bump」口径仍 `0.17.0`；若按 `DEPRECATIONS.md` 的 minor 口径要提到 `0.18.0`，属拍板项。另：第 14 道门禁只认「`@deprecated` 之后紧跟 export 声明」（`scripts/check-release.mjs:306`），**struct 成员级废弃登记不进去**（写 JSDoc `@deprecated` 反而被判红），故源码用行尾注释 `// @deprecated #130` + `docs/api` 说明承载，`DEPRECATIONS.md` 不加行（加了会判 stale）。
  - **未人测**：菜单弹出位置与翻转、系统默认阴影的观感、点外关闭与键盘手感只能真机 / 模拟器人测；本轮只跑 `bash scripts/build.sh`（16 道门禁 + kit HAR + demo HAP），**没有任何设备操作**。

- **7 处文字字形图标改用系统符号（#114，Closes #114）**：只动 `atoms/Icon.ets` + 6 处调用点与文档，**无 token 数值变更、无对外契约组件签名变更**（`KitIcon` 是 `internal` 原子）。
  - **换掉的 6 处**（第 7 处 `molecules/EmptyState.ets` 的 `◌` 已随 #118 删组件消失，本轮无对应代码）：Menu 选中勾 `✓`→`sys.symbol.checkmark`、Chip 选中 `✓`→`checkmark`、Checkbox 勾 `✓`→`checkmark`、SearchField 清除 `✕`→`sys.symbol.xmark`、ListItem 尾箭头 `›`→`sys.symbol.chevron_right`、TopBar 返回 `←`→`sys.symbol.arrow_left`。
  - **符号存在性逐个验证**：以 SDK 26 内置符号表 `<SDK>/openharmony/ets/build-tools/ets-loader/sysResource.js` 顶层 `symbol: {` 段（4044 行）为唯一依据，`checkmark` / `xmark` / `chevron_right` / `chevron_left` / `arrow_left` 逐名 grep 命中各 1 处（`arrow_back` 0 处，故返回键取 `arrow_left`）；名字写错会让 `$r('sys.symbol.xxx')` 编译期解析失败，由 build 兜底。
  - **`KitIcon` 改为符号优先**：`symbol` 从「有默认值」改成可选（默认值下沉到常量 `DEFAULT_SYMBOL`）——给 `symbol` 走 `SymbolGlyph`，否则回退 `glyph` 文本字形，两者都没给仍渲染改造前那个 `open_sidebar`；老的 symbol-only / glyph-only 调用方（NavRail / NavBar 兜底、SearchField 放大镜、demo 星标）零改动。
  - **尺寸与颜色不新增字面量**：Menu / ListItem 走 `KitIcon` 的 `iconSize`+`tone`（`labelLarge.size` / `titleLarge.size`、`Primary` / `OnSurfaceVariant`）；Checkbox / Chip / TopBar 的底色是动态的（`onPrimary` / `foreground()` / 禁用态 `onSurface`），直接用 `SymbolGlyph` + `.fontColor([...])` 接现值，全部取现有 token。
  - **`#69` 的读屏文案一处未丢**：`accessibilityText` 原本就挂在可点容器上（Menu `:328`、SearchField 清除 `:97`、Checkbox `:203`、Chip `:205`、ListItem `:160`、TopBar `:102`），换掉的只是图标视觉节点，语义文本与键盘链未动。
  - **第 11 道门禁的 consumer 指针同笔搬移**：`scripts/check-a11y-contrast.mjs` 的 `onSurfaceVariant/surface` 对登记的是 `ListItem.ets:126`（副标题），ListItem 换图标后行号位移，指针改指 `:128`（仍是那行副标题的 `onSurfaceVariant`）。门禁的红正是「消费点疑似搬走」这条守护，不是放宽。
  - **未人测**：符号的视觉粗细 / 在小尺寸（Checkbox `labelSmall`）下的可辨度、与文字的基线对齐只能真机 / 模拟器人测；本轮只跑 `bash scripts/build.sh`（16 道门禁 + kit HAR + demo HAP）绿，**没有任何设备操作**。内部替换、不动对外契约组件 props，版本仍 `0.17.0`。

- **修正 EmptyState 删除后遗留的组件计数，并把文档正文计数纳入第 15 道门禁（#123，Closes #123）**：`docs/ci.md` §6 的门禁 12 / 15 读数、`docs/variants.md` 与 `docs/arkui-kit-spec.md` 里的组件数统一到 31（atoms 11 / molecules 9 / organisms 11，`docs/api` 31 页、§4 字段 163）。第 15 道新增 doc 段（**仍是 16 道**，扩展不新增）：扫 `docs/` 下全部 `.md`，把「components= / rows= / source= / fields= / N 个基础组件 / N 个 export struct / N 个 struct / N 个受控组件 / N 行 == 源码」与三层计数逐处对拍现算值；围栏代码块里的示例不判，`docs/decisions/` 跳过（该目录只增不改，旧 ADR 的历史计数不回改）。**变异/真实抓取证据**：加上这段后第一次跑就抓到 17 处陈旧引用（正是本条要修的那些），修完 `PASS  doc-counts files=44 checked=18`；把 `docs/ci.md` 的 `components=31` 临时改回 32 → rc=1 并点名 `docs/ci.md:行`，还原后 rc=0。**能力边界**：散文里自由措辞的计数（如「31 个组件」）不判——没有唯一形态，硬判会误伤合法他值，登记为已知限制。

- **demo 改底栏 Tabs 导航 + 设置自成一页（#119，顺带 #112）**：`pages/Home.ets` 从「首页路由列表」改成 `Tabs(barPosition: BarPosition.End)` 主容器 + 4 个 `TabContent`（组件分组 / Elevation / 设置 / 最小安装），页签用 `TabContent.tabBar(builder)` 自绘（系统符号 + 文字，选中态 `primary`）。底栏材质按官方三条件搭（`BarPosition.End` + `vertical(false)` + `barOverlap(true)`）并显式设 `barFloatingStyle.systemMaterial`（实例走 `AppMaterial.resolveImmersive(MaterialRole.Thin, false)`，与 `KitTabs` 同一入口）；总开关关 / 设备不支持时不设该属性并回落 token 实色背板。设置面板正文从 `shared/DemoPageHeader.ets` 的 `bindSheet` 抽到新文件 `shared/SettingsPanel.ets`，底栏「设置」页与页头齿轮半模态共用同一份，状态仍落 `AppStorage` 的 `demo.*`，切页不丢。#112：`demo/Atoms.ets` 的 Icon/Badge/Spinner 与 Switch/Checkbox/Radio/Slider 两段各拆成逐组件段标题（组件实例不动）。首页文案改为「多风格组件库」口径（当前风格随 `AppTheme.style` 显示）。demo-only，无库 API / token 变动，不 bump 版本。

### Breaking

- **移除 `KitEmptyState`（空态分子，`kit/src/main/ets/molecules/EmptyState.ets`）**：M3 无此组件、属首版扩展，且 kit / demo / docs 里无实际使用；`kit/Index.ets` 的具名导出、`docs/api/kit-empty-state.md`、spec §4.8 与 §0.1 登记行、`docs/variants.md` 行一并删除。组件数 32 → 31（atoms 11 / molecules 9 / organisms 11），版本 `0.16.0` → `0.17.0`（`HAR_VERSION` / `kit/oh-package.json5` / demo lock / 本锚四处同步），`docs/api` 由生成器重出。空态改由页面用 `KitText` + `KitButton` 组合。Closes #118。

### Added

- **新增 ADR 0009 / 0010（#123）**：`docs/decisions/0009-official-first.md` 把「尽量用官方组件实现 MD3」落成 A/B/C 三档判据、10 个不可换组件清单（官方无对应件 / `advanced/*` 拒绝通用属性 / 官方缺三态或动作按钮）、W1/W2/W3 波次，并附三条 d.ts 硬事实——`contentModifier` 只换内容树不换外框（不能把 B 抬成 A）、官方 `Progress` 无停止点与波浪、`systemMaterial` 是通用属性但生效位只有三类且 `Navigation` 标题栏只覆盖返回键与非自定义 Menu。`docs/decisions/0010-multi-package-styles.md` 记录用户方向「不同的风格是不同的包、接口一致只打包不同」与已取证架构结论：`kit/` 不改名、`harmony/` 作独立 hvigor 工程（`runtimeOS` 是 product 级）、接口一致靠单一源 contract + 计划中的第 17 道门禁、风格切换编译期化、HDS 约 8 个对位、本机模拟器可验收、demo 消费预构建 `.har`；3 处待拍板如实登记为 open。`docs/decisions/README.md` 索引同步加两行。

- **KitMenu 键盘操作与焦点基线 + 门禁 13 第三判据（键盘可达，#89，Closes #89）**：`onKeyEvent|focusable` 在 `kit/` 内此前 **0 命中**，2in1 形态下菜单只能用鼠标。本笔只改 `kit/src/main/ets/molecules/Menu.ets`，并把第 13 道门禁扩一维——**仍是 16 道**（扩展第 13 道，不新增第 17 道）。
  - **Menu 键盘语义（对齐 MD3 menu / APG 的 menu 键位）**：逐项 `.focusable(!disabled)`，↑ / ↓ 逐项移动并跳过禁用项（到头不环绕，两端交给 Home / End）、Home / End 跳首末、Enter / Space / 数字键盘 Enter / DPAD 中键触发 `onSelect`、Esc 退出焦点并上报 `onClose`；只在按下沿处理，消费后 `stopPropagation()`，不让默认焦点遍历再走一遍。
  - **焦点环**：`focusedIndex` 状态驱动「focus 状态层（`AppTheme.stateLayerColor('focus', …)` + `stateLayerOpacity('focus', …)`）+ 盒子内 `AppTheme.strokeWidth` 1vp 描边（`primary` 色）」。描边挂在 `.overlay()` 里而不是宿主节点上：父级 `Column` 是 `clip(true)`，外描边会在左右被裁掉；未聚焦时宽度取 0，不占位、不改行高。两处都取现有 token，**没有新增字面色值 / 像素字面量**。
  - **新增可选事件 `onClose`（唯一一处 API 变更，故 `0.15.0` → `0.16.0`）**：Esc 是「关闭」语义，而 `show` 是受控 `@Prop`、组件按 spec §4.0 不自持关闭状态——没有上报通道就只能偷偷改 `show`（违反 H3）。因此按 Drawer / SideSheet / BottomSheet 的同一形态加 `onClose: () => void = () => {}`（缺省空实现，既有调用方零改动），Esc 只上报、由调用方把 `show` 置 false。`docs/api/kit-menu.md` 由生成器重出，spec §4.17 的「事件」行与 §4.0 可访问性③同步。
  - **`onClose` 是可选的、缺省行为不变；未接 `onClose` 时 Esc 不产生收起效果**：签名是 `onClose: () => void = () => {}`（缺省空实现），不传它的既有调用方零改动——渲染、布局与键位行为与 `0.15.0` 完全一致。但 Esc 只做「清焦点环 + 上报 `onClose`」，`show` 仍是受控 `@Prop`、组件按 spec §4.0 不自行隐藏，所以**没接 `onClose` 时按 Esc 只是退出焦点，菜单不会收起**。要让它真的收起必须由调用方回写：`onClose: () => { this.menuShow = false }`（#94 已在 `demo/src/main/ets/Molecules.ets` 的 `KitMenu` 上接上）。
  - **门禁 13 加第三判据 `keyboard`**：同一条链上必须出现 `.focusable(...)` 或 `.onKeyEvent(...)`，否则记 `kind: 'keyboard'` 缺口。这一维只判「元素在不在焦点链里」，判不了键位顺序与焦点环观感——**只能人测**，门禁绿不代表手感达标。
  - **一次性暴露的 17 个他组件缺口如实登记，不放宽判据**：Button / Checkbox / Radio / Slider / Switch / Chip / FormField / ListItem / SearchField（输入框 + 清除键）/ SegmentedControl / Snackbar / Card / NavigationBar / NavigationRail / Tabs / TopBar 的可点元素都没进焦点链（#89 写域只有 KitMenu，范围明确不扩 Tabs / ListItem 等）。全部登记进 `scripts/a11y-touch-baseline.json`（`kind: 'keyboard'` + `issue: #92` + `expiresAt: 2027-03-31` + `why` + `consumers`），`meta.entriesCeiling` 0 → 17（显式上调、走季度复审，不是静默放行）；补齐的组件必须同笔删条目并下调上限（stale 转红）。
  - **变异自测真跑三条**：① 删掉 Menu 的 `.focusable(...)` / `.onKeyEvent(...)` → 门禁 13 rc=1、`fail=1`，点名 `kit/src/main/ets/molecules/Menu.ets:300 Stack/onTouch [keyboard/missing]`（删掉 14 行后 onTouch 落在 300 行）；② 还原 → `PASS … known=17 keyboard=17/17`、rc=0；③ 在 `KitChip` 的标签 `Text` 上临时加 `.onClick(...)` 新造一个基线里没有的可点元素 → rc=1、`fail=3`，其中 `Chip.ets:153 Text/onClick [keyboard/missing]` 只记「新增缺口」，不被基线放行；④ 全部还原 → rc=0、`git diff` 只剩本笔改动。16 道门禁 + `bash scripts/build.sh` 全绿（第 16 道在本地跑，CI 仍 SKIP）。
  - **人测点（用户）**：↑↓ / Home / End / Enter / Esc 的实际移动顺序与焦点环可见性**没有实测**——实现者禁止设备操作；demo 当时未接线 `onClose`（本笔写域只有 `kit/src/main/ets/molecules/Menu.ets`）——该欠账已由 #94 销账：`demo/src/main/ets/Molecules.ets` 的 `KitMenu` 补了 `onClose: () => { this.menuShow = false }`，受控 `show` 与 `onClose` 回写的静态链已闭合，只剩实际手感需人测。

### Changed

- **按压不再缩放，修阴影错位（#106，Closes #106）**：`KitButton` 与 `KitCard` 的按压反馈只保留恒挂状态层（`.overlay(pressLayer())` + `pressIn` / `pressOut`），删除 `.scale(0.98)` / `.scale(0.99)`——缩放与同节点 `.shadow()` 叠加时，elevated 的阴影会随盒子一起缩放，观感上就是「按下去冒出一圈与按钮不匹配的阴影」。属**行为变更**，无 API / token 变动，不 bump 版本（仍 `0.16.0`）；`.scale()` 不参与测量，`check-layout-stability` 仍 PASS。

- **docs/ci.md §6 读数与门禁实际输出逐字对账（#100，Closes #100）**：§6「当前状态」是「已收口」的证据来源，但读数是手抄的，且已有可见矛盾（§6 记 `entries=45` 而 `scripts/check-package.mjs` 的用法示例写 `entries=44`）。本笔把 15 道静态门禁逐条真跑一遍，§6 每行改成「逐字引用的 `PASS …` 输出 + 背景说明」，第 16 道注明取证日期与命令。
  - **对账出 6 处偏差，全部按实测改**：① 门禁 1 的 `version 0.6.0` → `version=0.16.0`（并补 `keys=275` 的两风格键集读数）；② 门禁 8 原写「分支名 `ci/breaking-bang-gate` 合规」——在 `main` 上这三条根本走不到，主干读数就是 `mode=local branch=main checks=3`（三条全 skipped），原段落降级为「特性分支上三条才真判」的历史说明；③ 门禁 9 的 `36 个 .ets` → `37 个文件`（实测扫描集合）；④ 门禁 13 的 `known=17 … keyboard=17/17` 是 #89 那轮的读数，当前是 `known=0 … keyboard=0/0`，旧读数明确标成「收敛历史」；⑤ `entries` 的 45 / 44 分歧——实测 debug 产物是 **45**，文档对、脚本注释旧；⑥ 15 道里原本只有 **13 道**被 `scripts/build.sh` 的「1/5 门禁」段执行（缺第 4 道 JSON 校验与第 5 道文档路径），所以「build 绿」不等于 15 道全绿——这一条写进 §6 的「对账发现与处置」。
  - **只改 1 处脚本注释**：`scripts/check-package.mjs` 用法示例的 `entries=44` → `entries=45`（release 形态的 43 是另一回事，§6 已有注明）。
  - **自证可复核**：本笔另写了一个一次性核对脚本（不入库）把 §6 里 19 处 `PASS …` 引用与对应门禁的真实输出逐行比对，`checked=19 mismatches=0`（门禁 8 的 `branch=main` 形态在合并回 `main` 后复跑确认）——这就是「§6 每行读数与输出逐字一致」的机械复核形态。
  - **范围**：只动 `docs/ci.md` §6、`scripts/check-package.mjs` 一行注释、`CHANGELOG.md`；判据一字未改、组件未动、不 bump 版本（仍 0.16.0）。16 道门禁 + `bash scripts/build.sh` 全绿。

- **第 15 道门禁补守 spec §1 的分层计数（#99，Closes #99）**：`#88` 只把 §4 的 props / 事件钉在源码上，§1 的「**32 个基础组件**（§4.1–§4.19 的 25 个 + §4.20 的 7 个）」这一行**零门禁**——加一个组件、或把组件挪到 §4.20，§1 的计数就静默失真。本笔把它变成可判的，**仍是 16 道**（扩展第 15 道，不新增第 17 道）。
  - **三项对账**：① §1 的「N 个基础组件」== 源码 `atoms/molecules/organisms` 的 `export struct` 总数；② §1 的「§4.1–§4.19 的 a 个 + §4.20 的 b 个」== §4 按节号归桶的实际分层（不再只对算术和，拆分的两半分别对账）；③ §1 的**三层计数**（`atoms 11 / molecules 10 / organisms 11`，写了才判）== 源码三层目录计数。
  - **不一致点名行号**：问题串以 `docs/arkui-kit-spec.md:72` 这种「文件:行」开头；`--json` 新增 `specCounts`（`{ ok, total, split, layers, source, section, lines, problems }`），纯文本模式多一行 `PASS spec-counts: §1 32 个 = 25 + 7（atoms 11 + molecules 10 + organisms 11）`。
  - **§1 补写三层计数**：`atoms 11 / molecules 10 / organisms 11` 进 §1 的组件数单元格——这三层计数此前只存在于门禁输出里（`PASS variants: …（atoms 11 + molecules 10 + organisms 11）`），写进规格才有可对账的声明。
  - **变异实测三条**：① §1 的拆分改 `§4.1–§4.19 的 24 个` → rc=1，点名 `docs/arkui-kit-spec.md:72：§1 写 §4.1–§4.19 的 24 个 + §4.20 的 7 个，§4 实际是 25 + 7（源码共 32 个）`；② 三层计数 `atoms 11` 改 `atoms 10` → rc=1，点名 `docs/arkui-kit-spec.md:72：§1 写 atoms 10 个，源码枚举 11 个`；③ 总数 `32 个基础组件` 改 `31` → rc=1，点名 `docs/arkui-kit-spec.md:72：§1 声明 31 个基础组件，源码枚举 32 个（atoms 11 + molecules 10 + organisms 11）`；三项逐条还原 → rc=0、`PASS spec-counts: §1 32 个 = 25 + 7（atoms 11 + molecules 10 + organisms 11）`，`git diff` 只剩本笔改动。
  - **范围**：只动 `scripts/check-variant-map.mjs`（新增 `parseSpecCounts` / `checkSpecCounts` 与 `specCounts` 输出）、`docs/arkui-kit-spec.md` §1 一个单元格、`docs/ci.md`（门禁 15 行 + §5 判据段）；组件、API、token 一字未改，不 bump 版本（仍 0.16.0）。16 道门禁 + `bash scripts/build.sh` 全绿。

- **门禁 8 的 issue-link 解析对齐 GitHub 官方关闭关键词（#98，Closes #98）**：此前 `ISSUE_RE = /(?:^|\s)(?:Closes|Refs)\s+#\d+/` 只认首字母大写的 `Closes` / `Refs`，且要求关键词前是行首或空白——比 GitHub 严：`closes #87`、`Closes: #87`、`关掉了，Closes #87。` 全红（#87 就因此白红过一轮，body 里 `Closes #86` 前是中文句号）。本笔把它对齐官方口径，**仍是 16 道**（改第 8 道判据，不新增第 17 道）。
  - **关键词族**：`close`/`closes`/`closed`、`fix`/`fixes`/`fixed`、`resolve`/`resolves`/`resolved`（GitHub 用来关闭 issue 的三组关键词），正则加 `i` 大小写不敏感；关键词后允许冒号与逗号/顿号/分号等前后标点（`Closes: #87`、`关掉了，Closes #87。` 都算）；本仓另沿用 `Refs #N` 作非关闭关联。
  - **判据没有放宽成「任意 `#N` 即关联」**：`\b` 词边界与「关键词必须紧邻 `#N`」两条都保留——`无关文本 #87`、`prefix #87` 依然判 `ok=false`，合成用例里专门留了这两条反例。
  - **六条合成 PR body 实测**（`GITHUB_EVENT_NAME=pull_request` + 合成 `GITHUB_EVENT_PATH`，取 `--json` 的 `checks[issue-link].ok`）：`closes #98` / `Closes: #98` / `关掉了，Closes #87。` / `Fixes #98` / `fixes #99` / `Closes #98` **全 `true`**；`无关文本 #87` 仍 `false`（另测 `Closed #98` / `resolved #100` / `Refs #98` = `true`）。
  - **范围**：只动 `scripts/check-pr-hygiene.mjs`（`ISSUE_RE` + 头部注释 + `issue-link` 的失败文案）与 `docs/ci.md`（门禁 8 行、§4.1 模式表）；分支名 / conventional commit / `breaking-bang` 三维一字未改，不 bump 版本（仍 0.16.0）。16 道门禁 + `bash scripts/build.sh` 全绿。

- **§4.10 Toast 判定并入 `KitSnackbar`（#90，Closes #90）**：spec 契约里唯一一条整组件 `planned`（`grep -rn KitToast kit/` = 0）收口——先判边界再动手，结论是**不该新增组件**。
  - **边界判定（新增还是 superseded）**：§4.10 原契约（`KitToastController` + 覆盖层宿主 + `actionText` / `onAction`、`inverseSurface` 底 + `inverseOnSurface` 字、底部落位、`duration` 到时自动消失、容器不进焦点链）与 §4.17 `KitSnackbar` **逐条同构**，差别只在「有没有动作」这一**用法**；`KitSnackbar` 传 `actionLabel: ''` 就是纯轻提示。上游依据：Material 3 组件清单没有 Toast、只有 [Snackbar](https://m3.material.io/components/snackbar/overview)；Android 官方 [`Toast`](https://developer.android.com/reference/android/widget/Toast) 页也明写「Snackbars are preferred for brief messages while the app is in the foreground」。故 **superseded**，不为清掉一个 `planned` 硬造重复件。
  - **spec 改法**：§4.10 改成 `superseded by KitSnackbar`——原契约到现用 props 的逐条映射表（`controller.show` → `show` + `message` + `duration`、`actionText`/`onAction` → `actionLabel`/`onAction`、`onDismiss` → `onHide`、宿主挂载位置、播报与焦点口径）+ 一段 `actionLabel: ''` 的用法；§0.1 删掉 `KitToast` 行并写明为何不登记；§1、§4 标题、§2 色/动效引用、§6.2 模式承载、§8 截图矩阵里的 Toast 一并归到 Snackbar。
  - **门禁读数自己变了，判据没动**：第 15 道 spec 段 `components=33 fields=172 planned=1` → `components=32 fields=170 planned=0`，`check-variant-map.mjs` 一行未改。
  - **变异实测**：删掉 §0.1 的 `KitSnackbar` 行 → 门禁 15 rc=1，点名「§0.1 未登记组件：KitSnackbar（§4 有契约行，登记表缺行）」；还原后 `PASS variants: rows=32 source=32` + `PASS spec: components=32 fields=170 planned=0 fail=0`。
  - **范围**：只动 `docs/arkui-kit-spec.md`、`docs/ci.md`、`CHANGELOG.md`；`kit/` 源码、`docs/api`、`docs/variants.md` 均未改，**不 bump 版本**（仍 0.16.0，纯文档收口、无 API 变更）。

- **第 15 道门禁对拍 spec §4 契约（#88，Closes #88）**：`docs/arkui-kit-spec.md` 的 §4 是此前唯一没有门禁守的契约，实测已漂移（§1 写 28 个组件而实际 32；§4.0 声明 `size` 档位而全仓 `@Prop size` = 0；§4.1 写 `text` / `disabled` / `onClick` 而源码是 `label` / `isEnabled` / `onTap`）。本笔把它变成可判的，**仍是 16 道**（扩展第 15 道，不新增第 17 道）。
  - **spec 加 §0.1 实现状态登记表**：33 行（32 个 `implemented` + `KitToast` 一行 `planned` 指向 #90），支持组件级与字段级登记；`planned` 缺 issue 即红。
  - **`scripts/check-variant-map.mjs` 加 spec 段**：解析 §4 各节的 `props` / `事件` 两行（§4.16–§4.20 是行表）与 `docs/api/kit-*.md` 的 props / slot / 事件（第 12 道保证它是源码的逐字节投影）对账——已实现必须集合相等，未落地必须在 §0.1 标 `planned` + issue；失败点名「组件、字段、哪一侧」；§0.1 与 §4 双向覆盖、同一组件两张表也红。
  - **spec 自己先变绿**：§1 与 §4 标题改 **32** 个组件；§4.0 删掉不存在的 `size` 档位（改成「尺寸由各组件档位 props + token 决定，通用 size 未落地」）；§4.1–§4.19 的 props / 事件两行逐字对齐源码；§4.16 收敛成 Checkbox / Radio（Switch / Slider 只在 §4.12 / §4.13 各一张表）；新增 §4.20 补齐 7 个此前未单列的组件（Text / Icon / Divider / SkeletonBar / CardHeader / FormField / SectionList）；Toast 标 `planned` 并指向 #90。
  - **三条变异真跑**：改 §4.1 的 `label`→`text`、删 §0.1 的 `KitToast` planned 行、新增一条无 issue 的 planned 行，分别 rc=1 且逐条点名；还原后 `PASS spec: components=33 fields=171 planned=1 fail=0`。不动 `kit/`、不改 API、不 bump 版本（仍 0.15.0）。

- **门禁 8 扩展「`!` ⇔ `### Breaking`」双向对账（#86，Closes #86）**：`COMMIT_RE` 里 `!` 是可选的，所以「破坏性只由 `!` 表达」此前只是一句**无法判定的文档声明**（`#71` 的 `refactor(kit)!:` 全靠人自觉）。本笔把它变成能判的门禁，**仍是 16 道**（扩展第 8 道，不新增第 17 道）。
  - **裁决维持现状（不加 `breaking/` 前缀）**：squash-only（ADR 0002）后分支名在合并时被删除，加前缀等于造一个「合并即消失」的第二真源；`breaking` 语义已有两个存活载体——`CHANGELOG.md` 的 `### Breaking` 与 `.github/labels.yml` 的 `breaking` 标签。`CONTRIBUTING.md` §2 补一条「分支前缀只标改动类型、不承载 breaking」，并写明 `#71` 的 `refactor/remove-md3-aliases` + `refactor(kit)!:` 是正确形态、不是妥协。
  - **新增判据 `breaking-bang`（local 模式）**：`BREAKING_RE = /^(feat|fix|refactor|docs|ci|chore|perf|test)(\(.+\))?!: .+/` 对上 HEAD 的 `CHANGELOG.md`——`git diff --unified=0 origin/main...HEAD -- CHANGELOG.md` 取新侧增行行号，`### Breaking` 段由标题解析（下一个一至四级标题即结束，围栏代码内的标题不算，标题行与空行不算实质性增行）；两侧只偏一边就 `addCheck('breaking-bang', false, …)` 并点名缺哪边，两边都无或两边都有才绿。判据不建在 `breaking` 标签上：标签人工打、忘打即静默绿。
  - **PR / push 模式记 `skipped`**：`actions/checkout` 是 `fetch-depth: 1`，拿不到 `origin/main` 的 diff，按既有跳过约定 `addCheck(..., true, …, 'no diff (fetch-depth: 1)')`——不改成假红、也不放宽判据；`docs/ci.md` 门禁 8 的「挡什么」一栏与 §6 当前状态同步写清这条能力边界（local 模式真判、CI 里跳过）。
  - **变异五条真跑**：① `### Breaking` 增行 + 首行 `docs:` → rc=1，点名「有 Breaking 增行但无 `!`」；② 首行 `refactor(kit)!:` 且 CHANGELOG 不加行 → rc=1（反方向）；③ 两边都改 → rc=0、`双向一致`；④ 普通 `ci:` 提交、只加 `### Changed` → rc=0、`非破坏性`；⑤ 分支名 `breaking/mutation5` → 仍 rc=1（`BRANCH_RE` 未偷偷放行）。本笔自己的提交就落在 ④ 这一形态（`ci:` 开头、CHANGELOG 只加 `### Changed`、不新增 `### Breaking` 段），门禁判绿——提交与 CHANGELOG 口径自洽。
  - 判据只读 git 与 `CHANGELOG.md`，不联网、不读标签；不改组件、不改 API、不动 token，版本号不动（仍 0.15.0）。

- **把 `links=0` 从欠账改成设计决定：ADR 0008 + 门禁 12 绑定不变量（#83，Closes #83）**：`@Link` / `@ObjectLink` 0 处使用此前在 `docs/api` 被写成「空证据」，读文档的人分不清「还没做」与「决定不做」。本笔把后者钉成裁决并做成可机械检查的不变量，门禁**仍是 16 道**（扩展第 12 道，不新增第 17 道）。
  - **新增裁决** `docs/decisions/0008-unidirectional-binding-only.md`（首行 `binding: unidirectional` 是机器可读标记，绑定口径的唯一声明源）：背景（官方 @Link 禁止本地初始化 + 父组件必传，与本库 §4.0 `name: type = default` 互斥）、决定（唯一绑定形状 = 父 `@State` + `@Prop` + 意图回调；不提供带 `@Link` / `@ObjectLink` 的组件）、后果（`links=0` 是 by-design；加 `@Link` 必须同笔改 ADR 与 spec §4.0）、revisit（表单密集消费方 / 官方口径变更 / 上游 M3 新组件族自带双向语义 → 另开 ADR）。`docs/decisions/README.md` 索引只增一行。
  - **spec 升为规范条款**：§1「绑定口径」改写为**规范条款 N1**（ADR 0008 是声明源，门禁守不变量）；§4.0「统一约定」增一条「`@Link` / `@ObjectLink` 不在 props 记法内，例外须先改 0008 再改本节」。
  - **`docs/variants.md` §4** 标题改「为什么不做双向绑定（ADR 0008）」，**删掉所有条件句**（原「届时第 12 道门禁自动从 `links=0 (no-sample)` 变 `links=N`」），改写成三条 revisit 触发条件 + 不变量口径。
  - **生成器改造后重生 `docs/api`（不手改生成物）**：`scripts/gen-api-docs.mjs` 输出 `links=0 (by-design, ADR 0008) binding=unidirectional`，3 条 WARN 收敛为 2 条（为什么是 by-design / 要改先改 ADR），`--json` 新增 `binding` / `bindingAdr` / `byDesign`；`docs/api/README.md` 的「状态绑定样本」一句由生成器同笔改写成 by-design 口径。
  - **门禁 12 扩展三条判据**：(a) ADR 0008 的 `binding: unidirectional` 标记行存在（缺 → `binding-adr-missing`）；(b) 源码 `@Link|@ObjectLink` 计数 == 0；(c) 二者不一致 → `binding-contradicts-adr`；`--require-links` / `API_DOCS_REQUIRE_LINKS=1` 在 by-design 下**直接 FAIL 并提示「先改 ADR」**（记 `link-no-sample`）。`docs/ci.md` 门禁 12 期望值写成一行：`drifted=0 problems=0 links=0 (by-design) binding=unidirectional`。
  - **判据与变异自测真跑三条**：① `KitBadge` 临时加 `@Link count: number = 0;` → rc=1 并点名 `COUNT docs/decisions/0008-unidirectional-binding-only.md [binding-contradicts-adr]`；② 删掉 ADR 的 `binding:` 行 → `binding=(missing)`、`[binding-adr-missing]`、rc=1；③ `--check --require-links` → rc=1 且提示先改 ADR 0008。三项还原后 `links=0 (by-design, ADR 0008) binding=unidirectional` + 2 条 WARN、rc=0、`git diff` 干净。不动 `kit/` 组件源码、无破坏、**不 bump 版本**（仍 0.15.0，纯文档 + 工具口径收敛）。

- **修正包声明与 release 构建口径（#80，Closes #80）**：#73 的打包演练实测 HAR 是 byteCodeHAR（源码剥离），本笔先查官方文档再定字段，不凭现象删。
  - **结论：`main` 保留，不声明 `types` / `files`**。[oh-package.json5 字段说明](https://developer.huawei.com/consumer/cn/doc/harmonyos-guides/ide-oh-package-json5) 把模块级 `main` 列为**必选**（「指定加载的入口文件」）、`types` 为可选；[构建HAR](https://developer.huawei.com/consumer/cn/doc/harmonyos-guides/ide-hvigor-build-har) 写明 `main` 定义导出入口、5.0.3.800 起默认构建字节码 HAR，包内清单由 hvigor 生成为 `"types": "Index.d.ets"` 且不带 `main`（#73 实测）。源清单 `main` 指源码入口、包内 `types` 指声明文件，官方口径下各自自洽；`types` 指向的 `.d.ets` 只在构建期生成，故不在源清单声明；`files` 不是 ohpm 字段（官方只有 `oh-exports`），HAR 裁剪走 `buildOption.packingOptions.asset` 或 `.ohpmignore`。`kit/oh-package.json5` 就地补注释写清这三条与依据。
  - **门禁 16 收敛**：`fail=0 warn=2` → `fail=0 warn=1`——字节码形态从 `warn` 改记 `note`（官方默认形态，`.d.ets` / `ets/modules.abc` 缺了照样 FAIL），只剩「演练产物是 debug 构建」这条发布资格提示，`BUILD_MODE=release` 实测归零（`fail=0 warn=0`）。
  - **新增发布构建开关**：`scripts/build.sh` 支持 `BUILD_MODE=release`（等价 `-p buildMode=release`，只作用于 kit HAR；`demo` HAP 仍 debug），非法值 exit 2；`docs/ci.md` §5/§6、`CONTRIBUTING.md` §5、`README.md` §9 同步。
  - **变异自测**：`types` 改成 `IndexMissing.d.ets` → rc=1 并点名文件不存在；`main` 改成 `IndexMissing.ets` → rc=1（源清单 + 包内两处）；还原后 rc=0、`git diff` 干净。不真发布、不打 tag、不改依赖、不改 API，版本号不动。

### Fixed

- **补齐状态切换动效：修假 `animateTo`、补零动效组件、ListItem 按压色改 overlay（#109 / #111，Closes #109，Closes #111）**：`0.16.0` 的动效盘点里，六个组件的 `animateTo` 闭包只有一个 `pressed`、真正变化的勾选 / 选中 / 填充色是 getter 直切；另有 Tabs / SegmentedControl / Badge / Slider / NavigationRail / NavigationBar 零动效。本笔只动组件与文档，**不改 API、不改 token、不 bump 版本**（仍 0.16.0）。
  - **A 组·补真属性（Checkbox / Radio）**：`checked` / `indeterminate` / `selectedValue` 是 `@Prop`，父级回写的赋值发生在 `animateTo` 闭包之外，而标记又是 `if` 增删的节点（没有前值可插值）——两处都改成**恒挂标记节点 + 本地进度态**（`@State markProgress` / `dotProgress`，`@Prop @Watch` 触发，`animateTo` 闭包里改的是进度态），勾选 ✓ 与单选圆点才有真淡入淡出；盒子的填充 / 描边 / 外圈 stroke 交给节点上的 `.animation()`（`short2` + `standard`）。恒挂节点与原来同尺寸、居中叠放，不引入测量。
  - **A 组·删空转（Chip / Button / Card / ListItem）**：这四处的按压状态层本来就由恒挂 overlay / 晕圈承担，闭包里写 `pressed`、动画对象是 getter 的 `animateTo` 已删除，过渡改由状态层节点上的 `.animation({ duration: short2|short4, curve: AppTheme.easing('standard') })` 承担（Chip 的选中填充与描边同法）；不再留空转的 `animateTo`。
  - **ListItem 按压色（#111）**：去掉 `pressed ? surfaceVariant : transparent` 的按压切色——不透明色与 `#00000000` 之间做四通道插值，中间帧是半透明近黑压在下层 `surfaceContainer` 上，一次点击闪两次。改为底层只表达 `selected ? secondaryContainer : transparent`，按压色走 `.overlay(pressLayer())`（`AppTheme.stateLayerColor('pressed', onSurface)` + `stateLayerOpacity('pressed', pressed && isEnabled)` + `radius.lg` + `hitTestBehavior(HitTestMode.None)`），与 KitButton 同形；`grep surfaceVariant molecules/ListItem.ets` 已无按压分支。
  - **B 组·零动效补齐**：Tabs 指示条、SegmentedControl 选中块、NavigationRail / NavigationBar 选中 pill 一律 `short4`(200ms) + `standard` 交叉淡入；Badge 出现 / 消失改为组件级 `TransitionEffect.OPACITY.animation(short4, standardDecelerate)`（与 KitSnackbar 同口径，组件内仍不持状态）；Slider 滑块按压放大 `1 → 1 + spacing.xs / spacing.xxl`（=1.125，微交互档 `short2`）+ 状态层晕圈淡入——值变化引起的重定位保持直切，spec §5.2 的动态属性白名单不含 `position` / `width`，对它们做动画会重排并与拖动跟手打架。
  - **不新增字面量**：时长全走 `AppTheme.motionDuration(AppTheme.motion.duration.*)`（自动吃「减少动效」降为 0），曲线全走 `AppTheme.easing('standard' | 'standardDecelerate')`；`.animation()` / `.transition()` / `.scale()` 都不参与测量，`check-layout-stability` 仍 PASS，16 道门禁 + `bash scripts/build.sh` 全绿。
  - **门禁 11 的 4 处 consumer 行号随源码位移同步更新**（Checkbox 84→94、164→183，Radio 149→166，Slider 221→227）：第 11 道按「文件:行」校验注册的消费点是否还引用该角色，行号必须跟着走；判据、阈值与基线条目一字未动。
  - **spec §5.1 补注**：Dialog / BottomSheet 的进出场由官方系统转场代管（`promptAction` 弹窗容器 / `bindSheet` 载体，两个组件内 0 处动画实现），本库不自证其 250ms 与曲线。
  - **人测点（用户）**：动效观感——淡入是否跟手、交叉淡入的选中色是否发灰、按压放大幅度是否合适——**未测**；实现者禁止设备操作，门禁只能证明「有过渡且没引入测量」，不能证明好看。

- **`scripts/build.sh` 补齐第 4、5 道门禁并加集合一致性校验（#104，Closes #104）**：实测本地 `bash scripts/build.sh` 只跑 **13 道**静态门禁，缺第 4 道 `check-json-validity`（`.github/scripts/`）与第 5 道 `check-doc-paths`（`.github/scripts/`）——而 CI 跑全部 15 道。`#102` 就是这么白红一轮的：实现者写了句反引号路径，本地全绿，推到 CI 才被第 5 道判红。本笔把「本地静态门禁集合 == CI 集合」从口头约定变成可判不变量，**仍是 16 道**（补齐既有编号，不新增第 17 道）。
  - **补齐两道，顺序与 `ci.yml` 一致**：`check-layer-deps` 之后、「色板生成块漂移」之前插入第 4 道 `node "$REPO_ROOT/.github/scripts/check-json-validity.mjs"` 与第 5 道 `node "$REPO_ROOT/.github/scripts/check-doc-paths.mjs"`——即 token → imports → layer-deps → **json-validity** → **doc-paths** → schemes → facts-version → pr-hygiene → …；1/5 段现在跑满 15 道。
  - **分段描述与实跑数对齐**：1/5 段标题从「1/5 门禁（1–15 道）」改成「1/5 静态门禁（第 1–15 道，共 15 道）」，并写明段号 `1/5`…`5/5` 是**构建阶段**、不是门禁编号（第 16 道在 3/5 段、HAR 落盘之后跑）；1–6 道的行首注释补上编号，便于与 `ci.yml` 的 `gate N/16` 对照。
  - **新增机械校验 `scripts/check-gate-parity.mjs`**（不编号、不算一道门禁，放在 1/5 段最后一行）：按「行首 `node ` + 仓内 `.mjs` 路径」解析 build.sh 与 `.github/workflows/ci.yml` 调用的脚本清单，两边集合必须逐项相等，不等即 `FAIL` 并点名缺在哪一侧（「CI 调用了但 build.sh 没跑」/「build.sh 调用了但 CI 没跑」）；另判两条——被调用的脚本必须真实存在、build.sh 里「第 1–N 道」的 N 必须等于实跑静态数（加门禁忘改描述也红）。白名单是棘轮、只两条：第 16 道 `check-package.mjs`（判据输入是构建产物，CI 只 SKIP）与本校验自身，条目一旦不再「只在一侧」即判过期。
  - **变异自测真跑**：从 build.sh 删掉第 5 道 `check-doc-paths` → `node scripts/check-gate-parity.mjs` rc=1、`problems=2`，点名「CI 调用了但 build.sh 没跑：`.github/scripts/check-doc-paths.mjs`（`.github/workflows/ci.yml:98`）」+「分段描述写第 1–15 道，但实跑静态门禁是 14 道」；还原 → rc=0、`PASS check-gate-parity build=17 ci=15 static=15 declared=15 exempt=2`，`git diff` 只剩本笔改动。
  - **`docs/ci.md` 新增 §1.1「集合不变量」**：写清不变量本身、为什么要有它（#102 实例）、**第 16 道本地独有**（判据输入是 `out/har/*.har`，CI 无 hvigor 不构建）、校验的判法（含白名单棘轮）、以及「分段描述必须同数」；§6 的「对账发现与处置 ②」补一句该欠账已由 #104 销账。
  - **范围**：只动 `scripts/build.sh`（补两道 + 一段集合校验 + 注释）、新增 `scripts/check-gate-parity.mjs`、`docs/ci.md`、`CHANGELOG.md`；判据一字未改、组件与 token 未动、不 bump 版本（仍 0.16.0）。16 道门禁 + `bash scripts/build.sh` 全绿。

### Breaking

- **删除 10 个超期的 `Md3*` 类型别名（#71，Closes #71；`0.14.0` → `0.15.0`）**：`ar-deprecation-policy` 裁决「立即删除」（10 个全删，不续期、不冻结）。10 个 `export type Md3* = Kit*;` 纯别名连同它们的 `@deprecated` JSDoc 一起从 `kit/src/main/ets/theme/AppTheme.ets` 移除（原第 84–434 行区间），`kit/Index.ets` 的 10 个导出项同笔删掉。
  - **删除清单**：`Md3ColorScheme` / `Md3Radius` / `Md3Spacing` / `Md3TypeScale` / `Md3Typography` / `Md3Shadow` / `Md3Elevation` / `Md3Curves` / `Md3MaterialTokens` / `Md3Motion`。
  - **迁移对照（`Md3*` → `Kit*`）**：`Md3ColorScheme` → `KitColorScheme`、`Md3Radius` → `KitRadius`、`Md3Spacing` → `KitSpacing`、`Md3TypeScale` → `KitTypeScale`、`Md3Typography` → `KitTypography`、`Md3Shadow` → `KitShadow`、`Md3Elevation` → `KitElevation`、`Md3Curves` → `KitCurves`、`Md3MaterialTokens` → `KitMaterialTokens`、`Md3Motion` → `KitMotion`。类型结构、字段名与 token 数值一律不变，纯改名即可（本就没有运行时成本）。
  - **保留的三个不是别名**：`Md3SchemeId` / `Md3ThemeMode` / `Md3SchemeEntry` 是真类型定义，不在删除范围、也不进废弃登记（`Md3SchemeEntry` 的 `light` / `dark` 字段改用 `KitColorScheme`）。
  - **库内 41 个文件的引用同笔改完**：`kit/src/main/ets` 的 32 个组件（`import { …, Md3ColorScheme }` + `private colors(): Md3ColorScheme`，`KitText` 另有 `typeOf(): Md3TypeScale`）+ `kit/Index.ets` + `demo/src/main/ets` 的 8 个文件（`Atoms` / `Molecules` / `Organisms` / `ElevationLadder`（`Md3Shadow` 3 处）/ `Home` / `MinimalInstall` / `DemoPageHeader`）。废弃名当前的最大消费方就是库自己（39 个组件的 `private colors()`），留着等于让废弃永动机自转。
  - **生成器同步**：`scripts/gen-schemes.mjs` 的模板由 `Md3ColorScheme` 改 `KitColorScheme`（生成块 `Md3SchemeEntry` 的 `light` / `dark` 字段），`node scripts/gen-schemes.mjs --check` 仍 PASS。
  - **`DEPRECATIONS.md` 同笔收敛**：10 行登记行删除（只删源码不删登记 = `stale` 红），新增「已移除记录」小节记 10 个符号 + 移除版本 + 裁决 issue `#71`（原 `overdue` 绑定是已 CLOSED 的 `#64`）。门禁 14 由 `deprecated=10 registered=10 overdue=10 warn=12` 收敛到 `deprecated=0 registered=0 overdue=0`，`--strict` 再无 overdue。
  - **判据**：`grep -rn 'Md3ColorScheme\|Md3TypeScale\|Md3Shadow\|Md3Radius\|Md3Spacing\|Md3Typography\|Md3Elevation\|Md3Curves\|Md3MaterialTokens\|Md3Motion' kit/`（源码）= 0（`Md3SchemeId` / `Md3ThemeMode` / `Md3SchemeEntry` 除外）；15 道门禁 + `bash scripts/build.sh` 全绿；`node scripts/check-release.mjs --strict` 无 overdue。

### Accessibility

- **7 个可开关 / 可选中 / 可调值组件补角色与状态语义（#128，Closes #128）**：`KitSwitch` / `KitCheckbox` / `KitRadio` / `KitChip` / `KitSegmentedControl` / `KitTabs` / `KitSlider` 补上无障碍的两件事——「这是什么控件」与「现在什么状态」，读屏从此不再只知道「这里有个可点元素」。**无 prop 签名变更、无 token 数值变更，版本仍 `0.17.0`**。
  - **API 取证（SDK 26.0.0 `common.d.ts`，2026-12-05，逐个给行号）**：`accessibilityRole(role: AccessibilityRoleType): T` @ 22099（`@since 18`）、`accessibilityChecked(isCheck: boolean): T` @ 22260（`@since 13`）、`accessibilitySelected(isSelect: boolean): T` @ 22273（`@since 13`）、`accessibilityStateDescription(description: string | Resource | undefined): T` @ 22691（`@since 23`）。**`accessibilityValue` / `AccessibilityValue` 在 SDK 26.0.0 不存在**——两台 SDK 快照（`/opt/deveco-sdk/openharmony-sdk/26.0.0/ets`、`/opt/deveco-sdk/HarmonySDK/26.0.0/openharmony/ets`）grep 均 0 命中，滑块的值只能走 `accessibilityStateDescription`（离它最近的真实 API）。
  - **`AccessibilityRoleType` 实测取值**（`common.d.ts:1961` 起，共 125 档，`ROLE_NONE = 124`）：`BUTTON = 5` / `CHECKBOX = 13` / `RADIO = 78` / `SLIDER = 96` / `SWITCH = 103` / `TAB_CONTENT = 105` / `TAB_BAR = 106` / `TABS = 107`。枚举里**没有** `TOGGLE`（只有 `TOGGLER = 118`，那是开关组），也**没有「单个页签」档**。
  - **逐个补了什么**：`KitSwitch` `SWITCH` + `accessibilityChecked(this.checked)`；`KitCheckbox` `CHECKBOX` + `accessibilityChecked(this.checked)`（三态仍靠文案「部分选中」，API 只收 boolean）；`KitRadio` `RADIO` + `accessibilitySelected(this.selected())`；`KitChip` filter → `CHECKBOX` / assist → `BUTTON` + `accessibilityChecked(this.isOn())`；`KitSegmentedControl` `RADIO` + `accessibilitySelected(index === this.selectedIndex)`；`KitTabs` 容器 `TABS` + 页签 `accessibilitySelected(index === this.activeIndex)`；`KitSlider` `SLIDER` + `accessibilityStateDescription`（当前值 / 范围）。
  - **`accessibilityText` 一律原样保留**：没有一处用角色替换文案。`KitSlider` 的文案拆成两段——名字留在 `accessibilityText`（`'滑块'` + 禁用态），当前值与范围移进 `accessibilityStateDescription`，避免同一句被读屏念两遍（此前全塞在 `accessibilityText` 里）。
  - **`KitTabs` 只补容器角色 + 页签选中态**：枚举没有单页签档，页签自身的角色由原生 `Tabs` 提供；容器角色与原生语义会不会叠加 / 被覆盖只能人测，文件里已如实写明。
  - **第 13 道门禁加第四维 `role`（不新增脚本，门禁总数仍 16）**：强制集登记 7 个组件，每个必须在文件里同时出现 `.accessibilityRole(...)` 与该有的状态调用（开关 / 复选 → `accessibilityChecked`，单选 / 页签 → `accessibilitySelected`，滑块 → `accessibilityStateDescription`）；缺的按既有基线机制记 `known`（绑 `issue` + `expiresAt`，只许缩小）。另有一条**防漏网**：组件文件声明了 `selected` / `checked` / `activeIndex` / `selectedIndex` 这类 `@Prop` 且有可点元素，却既不在 `SELECTABLE` 也没写进 `SELECTION_OUT_OF_SCOPE` → 红。读数 `role=7/7`、`known=0`、`meta.entriesCeiling` 仍 0。
  - **5 个同族组件如实写进「范围外理由」**（`SELECTION_OUT_OF_SCOPE`）：`KitListItem` / `KitCard` / `KitNavigationBar` / `KitNavigationRail` / `KitSectionList`——它们的 `selected` 由父级或导航框架驱动，角色口径（「导航项 vs 可选中行」）要先定，不在本笔范围；写进表里而不是静默放过，下轮可直接改判。
  - **变异自测真跑**：① 删掉 `KitSwitch` 的 `.accessibilityRole(AccessibilityRoleType.SWITCH)` → rc=1、`fail=1`、`role=6/7`，点名 `Switch.ets:195 KitSwitch/role [role/missing-role]`；② 还原 → rc=0、`role=7/7`；③ 把同一缺口登记进基线（临时 `entriesCeiling=1`）→ rc=0、`known=1 role=6/7`（验证 known 通路，不是靠放宽判据）；④ 把 `KitChip` 从强制集删掉 → rc=1、点名 `Chip.ets:1 Chip/role [role/unregistered]`（防漏网）；⑤ 全部还原后三份文件 sha256 与变异前逐一相等、`git diff` 只剩正式改动。
  - **人测点（未测，本笔禁止任何设备操作）**：读屏对四个 API 的实际播报（顺序、开关是否念成「已开启」、角色是否与原生件叠加）、`KitChip` assist 态因 `accessibilityChecked` 恒报「未选中」的噪声、`KitTabs` 容器角色与原生页签语义的相互作用，只能真机 / 模拟器人测。
- **17 个可点组件补键盘焦点基线（#92，Closes #92）**：把 #89 在 `KitMenu` 里验证过的键盘/焦点写法铺到基线登记的 17 个缺口，`scripts/a11y-touch-baseline.json` 的 `keyboard` 条目 17 → 0、`meta.entriesCeiling` 17 → 0（stale 规则要求同笔删条目）；第 13 道门禁读数 `known=0 keyboard=0/0 baseline=0/0`。**没有新增 prop / 事件、没有改既有回调契约**，故版本仍为 0.16.0（不 bump）。
  - **每个可点元素补 `.focusable(...)`**（禁用 / 不可交互时为 false，不进 Tab 停靠点）：Button / Checkbox / Radio / Slider / Switch / Chip / FormField 输入框 / ListItem / SearchField 输入框 + 清除键 / SegmentedControl / Snackbar 动作按钮 / Card / NavigationBar / NavigationRail / TopBar 返回键。Tabs 是容器：显式 `.focusable(true)`，焦点落在原生页签项（官方口径「TabContent 与 TabBar 之间的走焦只支持方向键」），不另造键位、不抢页签的箭头键。
  - **需要键位语义的按 MD3 补 `.onKeyEvent(...)`**：Enter / Space / 数字键盘 Enter / DPAD 中键等同点击、走既有回调（Button→`onTap`、Checkbox / Radio / Switch→`onChange`、Chip→`onTap` / `onToggle`、ListItem→`onItemTap`、SegmentedControl→`onSelect`、Snackbar→`onAction`、Card→`onTap`、NavigationBar / NavigationRail→`onSelect`、TopBar→`onBack`）；只在按下沿处理，消费后 `stopPropagation()`。Slider 按 MD3 滑块键位：← / ↓ 减一档、→ / ↑ 加一档、Home / End 跳两端，只走既有 `onChange` + `onChangeEnd`。FormField / SearchField 的输入框键位（输入、光标、提交）走平台原生，组件只声明可获焦。
  - **焦点环抽成 theme 层可复用入口**：新增 `kit/src/main/ets/theme/FocusRing.ets`（`focusRingWidth(focused, keep)` / `focusRingColor(focused, scheme, keep)`，不导出到 `Index.ets`），复用 #89 的「focus 状态层（`AppTheme.stateLayerColor('focus', …)` + `stateLayerOpacity('focus', …)`）+ 盒内 `AppTheme.strokeWidth` 1vp `primary` 描边」口径；17 处只接 `onFocus` / `onBlur`，不复制宽度与色值，**没有新增字面色值 / 像素字面量**；组件目录仍不直连 `curves.` / `ImmersiveStyle`（门禁 10 PASS）。
  - **没有走「排除可点元素」的豁免**：Card 与 Snackbar 的目标分别是「可点卡片」与「动作按钮」，都是真实可点元素，按原判据补焦点链；`docs/ci.md` 的可点元素判定规则不变。
  - **门禁 11 的 consumer 行号随源码位移同笔同步**（`scripts/check-a11y-contrast.mjs` 的 PAIRS consumers 15 处），保持「注册的消费点仍在原位」这条防腐烂断言。
  - **变异自测**：删掉任一已补的 `.focusable(...)`（如 `KitButton` 的）→ 门禁 13 rc=1 并点名该元素；还原 → `PASS … keyboard=0/0`、rc=0。
  - **人测点（未测，本笔禁止设备操作）**：17 个组件的 Tab 顺序、焦点环观感、2in1 外接键盘下的键位手感、读屏播报顺序只能真机 / 模拟器人测，本次未做。

- **补齐 accessibilityText 与 48vp 热区（#69，Closes #69）**：把第 13 道门禁的 `known=24` 全部清掉（a11y 15 条 + size 9 条），`scripts/a11y-touch-baseline.json` 条目清零、`meta.entriesCeiling` 24 → 0，`--strict` 与默认输出都变成 `fail=0`。
  - **15 个可点元素补 `accessibilityText`**：`KitButton`（标签 + 禁用 / 加载中）、`KitCheckbox`（标签 + 选中 / 部分选中 / 禁用）、`KitRadio`（标签 + 选中 / 禁用）、`KitSlider`（滑块 + 当前值 + 范围）、`KitChip`（标签 + filter 选中 / 禁用）、`KitFormField`（标签 → 占位文案，错误态带错误文案）、`KitListItem`（标题 + 副标题 + 尾部 + 选中 / 禁用）、`KitMenu`（逐项标签 + 选中 / 禁用）、`KitSearchField` 输入框（占位文案即名字）与清除键（`清除`）、`KitSegmentedControl`（分段标签 + 选中 / 禁用）、`KitSnackbar` 动作键（动作文案）、`KitCard`（调用方给的名字 / `卡片` + 状态）、`KitTabs`（当前页签 + 总数）、`KitTopBar` 返回键（`返回` / `返回，已不可用`）。写法与既有的 `Switch` / `NavigationBar` / `NavigationRail` 一致：本文件 private `a11yText(...)` 拼字符串，链上只挂一个 `.accessibilityText(...)`。
  - **SearchField 输入框 32vp（真不达标）**：`.height(AppTheme.spacing.xxl)` 换成 `.constraintSize({ minHeight: this.touchMin() })`（48vp）——外层 48vp 胶囊的高度、文本位置与配色一律不动，输入框自身背景透明，**不新增视觉高度**；清除键补 `constraintSize({ minWidth / minHeight: touchMin() })` + `justifyContent(Center)`，热区从图标大小扩到 48×48。
  - **8 条 `unresolved` 全部写成门禁可解析、平台强制的下界**：`KitListItem` / `KitMenu` / `KitNavigationRail` / `KitCard` / `KitTabs` 补 `.constraintSize({ minHeight: touchMin() })`（这几处高度本来就被内容撑到 >= 48，写下界不让门禁靠猜，渲染不变）；`KitSegmentedControl` 分段项与 `KitTopBar` 返回键补 `minWidth / minHeight: 48`（分段项另加居中）。
  - **视觉变化如实登记（只能人测，本笔禁止设备操作）**：分段项高 24 → 48（控件整体 32 → 56vp）、返回键 37×44 → 48×48 是尺寸变更；其余五处只是把已有的高度下界写进声明。真实热区、读屏顺序与朗读内容、系统字号放大仍只能人测。
  - **API 新增 1 个 prop**：`KitCard.accessibilityLabel`（可选，默认空串）——卡片内容由 `@BuilderParam` 注入、组件拿不到文字，名字只能调用方给，留空退回「卡片」+ 状态，不静默无声。属 API 新增 → 版本 `0.13.0` → `0.14.0`（`HAR_VERSION` / `oh-package.version` / demo lock / CHANGELOG 锚四处同步），`docs/api` 重生成（`props=131` → `132`）。
  - 顺带把第 11 道对比度门禁的 consumer 注册行号跟着源码位移同步（Card / FormField / Checkbox / Radio / Slider 共 5 处），否则「consumer 行必须真的引用该对 token」那条会红成假账；门禁口径与阈值一律不动（仍 `fail=0 known=2`）。

### Added

- **门禁 12 显式报 `@Link` / `@ObjectLink` 空槽位，并把绑定口径写成文档（#74，Closes #74）**：此前 `docs/api` 的 `@Link` / `@ObjectLink` 槽位库内 0 处使用、门禁 12 却静默 PASS——「空证据」被当成绿灯，是文档与实现之间最大的断层。
  - **门禁口径**：`scripts/gen-api-docs.mjs` 新增 `links` 计数（`@Link` / `@ObjectLink` 的 props 数），输出行从 `props=… internal=…` 扩到 `… internal=59 links=0 (no-sample)`；`links == 0` 时固定打 3 条 `WARN`（口径 / 为什么是 0 / 怎么转硬红），**默认不失败**，`--require-links` 或 `API_DOCS_REQUIRE_LINKS=1` 才把 `link-no-sample` 记成 problem 并以 rc=1 收口。`--json` 报告新增 `links` / `linkProps[]` / `warnings[]`。
  - **生成器补上 `@Link` 的文档形状**：`@Link` prop 的「默认值」列写「**无默认值**（父组件必传）」，页面加一句「必须由父组件用状态变量传入」，最小示例自动补父级 `@State` + `$x`；`assertTables` 新增两条硬断言——装饰器列必须写 `@Link` / `@ObjectLink`（`link-decorator`）、默认值列必须写「无默认值」（`link-default`）。`links=0` 时这三条是死路径，故用变异自测真跑验过（见末条）。
  - **不给既有组件硬塞 `@Link`（结论 + 依据）**：官方 [@Link 限制条件](https://developer.huawei.com/consumer/cn/doc/harmonyos-guides/arkts-link) 第 2 / 4 条——`@Link` **禁止本地初始化**（不能有默认值）、且**必须**由父组件的状态变量传入（`@ObjectLink` 同理）；这与本库 §4「所有 props 均有默认值、可按需省略」互斥：任何 `@Link` prop 都会把该组件的**全部既有调用方**改成 `$state` 传参（破坏性变更）。故 32 个受控组件继续一律 `@Prop` + 回调「只上报意图」，双向同步由调用方用 `@State` 建立；官方依据、「为什么是 0」与「什么时候才该新开双向组件」写进 `docs/variants.md` §4，`docs/arkui-kit-spec.md` §1 补「绑定口径」一段。
  - **demo 把「双向」显式演一遍**（静态可验，不用设备）：`demo/src/main/ets/Molecules.ets` 的 SegmentedControl 旁加一个「父状态 → 已完成」按钮——父侧直接改 `segment` 走 `selectedIndex`（父 → 子），点分段走 `onSelect` 回写（子 → 父），两个方向在同一页可见。
  - **判据与自测**：`node scripts/gen-api-docs.mjs --check` → `PASS … links=0 (no-sample)` + 3 WARN、rc=0；加 `--require-links` → `COUNT docs/api [link-no-sample]`、rc=1；临时把 `KitSegmentedControl.selectedIndex` 改成 `@Link` → `links=1` + 该页 DRIFT，重生后 props 行 3 == 源码 3 条且示例带 `@State` + `$selectedIndex`，还原后 rc=0、`git diff` 干净。不新增组件、不改任何既有 prop、不动 token，故**版本号不动**（仍 0.15.0，属门禁与文档口径收敛）。

- **包元数据 × HAR 产物对账门禁（#73，Closes #73）**：新增 `scripts/check-package.mjs`（第 16 道），把「`kit/oh-package.json5` 声明了什么」与「`md3.har` 里实际有什么」逐项对上——此前 demo 走 `file:../kit` 直接消费源码，HAR 从未被验证过，破版（0.15.0）前补上这条最便宜。
  - **六条判据**：产物恰好一个且可解（gzip + tar，根目录 `package/`）；源清单 `main` / `types` 指向的文件真实存在；`files` 覆盖 `Index.ets` 与 `src/main/ets`（未声明按 ohpm 默认全包含判定）；包内清单的 `main` / `types` 在包里落地；入口形态自洽（源码 HAR，或 byteCodeHAR 的 `.d.ets` + `ets/modules.abc`）；入口的每个相对 import 与 `styles.index.json` 的每个 token 文件都在包里。
  - **实测产物形态 = byteCodeHAR**：hvigor 生成的包内清单是 `"types": "Index.d.ets"`（`artifactType: obfuscation`、无 `main`），源码 `.ets` 被剥离——**包里没有源清单 `main` 声明的 `Index.ets`**。这条如实报成 `warn` 并写进 `docs/ci.md` §5，不在脚本里绕过；`module.json` 仍是 debug 构建（真发布要 `-p buildMode=release`）同样只记 `warn`。
  - **接线**：`scripts/build.sh` 由 4 段改 5 段（`== 3/5 包元数据 × HAR 产物对账 ==`，紧跟 HAR 复制到 `out/har/` 之后）；`.github/workflows/ci.yml` **15 道 → 16 道**（`gate N/16` 全部重排）。第 16 道的判据输入是构建产物，GitHub-hosted runner 没有 hvigor，所以 CI 的 step 16 **显式 SKIP**（只守「脚本没被删」），唯一执行点是本地 `build.sh`——不让 CI 因缺产物永久红。
  - **判据与自测**：`mode=bytecode entries=44 files=default deps=36 styles=2 fail=0 warn=2`；变异自测真跑——① `main` 改 `IndexMissing.ets` → rc=1，同时点名「指向的文件不存在」与「包内既无 IndexMissing.ets 也无 IndexMissing.d.ets」；② 解包删 `ets/modules.abc` 与 `harmony-next.tokens.json` 重打包 → rc=1 逐条点名；还原后 rc=0、`git diff` 干净。
  - 不真发布、不打 tag、不改依赖、不改构建步骤（只新增一道核对）。
- **变体映射表 + 一致性门禁（#65，Closes #65）**：新增 `docs/variants.md`（32 行，一组件一行；四列：组件 / MD3 对应 / harmony-next 差异 / 限制或只能人测项）+ `scripts/check-variant-map.mjs`，把「md3 与 harmony-next 该选哪个、差在哪」这份成文答案钉在源码枚举上：
  - **文档内容**：表上方写取舍原则（两条硬约束 + 五条场景表：何时选 md3、何时选 harmony-next、什么时候两套都不该用），以及五项已知不可表达项（模糊材质 / 弹性曲线 / 字体族 / 物理 1px / 状态层 disabled 近似）逐项指向 `docs/facts/` 的事实页；差异列只写「由 token 表与系统决定」的差异（组件里没有风格分支，不可能有「组件改写法」的差异），限制列登记只能人测项（材质观感、手势几何、读屏顺序、系统字号放大）。
  - **门禁判据**：组件枚举取自 `kit/src/main/ets/{atoms,molecules,organisms}` 的 `export struct`（当前 32 个：atoms 11 + molecules 10 + organisms 11）；行数 == 枚举数、集合相等（缺的 / 多的 / 疑似改名逐条点名并给出源码文件）、表头四列齐全、三列非空（只写 `-` / `—` / `/` 或空白算空）。
  - **接线**：接进 `scripts/build.sh` 与 `.github/workflows/ci.yml`（**14 道 → 15 道**，`gate N/15` 全部重排）；第 15 道追加在末尾，前 14 道标号与判据不动；`docs/ci.md` 门禁清单补第 15 行并加「挡什么 / 红了怎么修」，另在 §5 补口径与能力边界、§6 补当前状态。
  - **计数与步骤名同步**：`README.md` 与 `CONTRIBUTING.md` 的「十四道门禁」改「十五道」，`DEPRECATIONS.md` 里 CI 步骤名 `gate 14/14` 改 `gate 14/15`（第 14 道仍是发布治理门禁，只是分母变了）。
  - **变异自测真跑三条**：① 删掉 `KitBadge` 那一行 → rc=1「映射表缺 1 行：KitBadge」并点名 `kit/src/main/ets/atoms/Badge.ets`；② 把行内改成 `KitBadeg` → rc=1「缺 1 行 KitBadge / 多 1 行 KitBadeg / 疑似改名」；③ 清空 `KitButton` 行的第三列 → rc=1「第 61 行（KitButton）的「限制或只能人测项」列为空」。三项还原后（逐项核对 sha256）rc=0、`missing=0 extra=0`、`git diff` 干净。
  - 不改组件、不改 API、不写可编译示例（另开）；也不改 token 数值，故 `tokens.hash` 与版本号不动。
- **第 14 道门禁：发布治理一致性（#64，Closes #64）**：新增 `scripts/check-release.mjs` + `DEPRECATIONS.md`，纯 node、不联网、不读 git tag，把「版本号散落四处 + 废弃项只写在注释里」变成 red/green：
  - **四条判据**：① 版本串对齐——`kit/BuildProfile.ets` 的 `HAR_VERSION` == `kit/oh-package.json5` 的 `version` == `CHANGELOG.md` 顶部版本锚；同一口径再覆盖 `demo/oh-package-lock.json5` 里 md3 的 `version` 与 `docs/api` 的版本标注（当前生成器不写版本 → `unversioned` 通过，不硬塞）；② semver **单调不降**——当前版本必须 >= CHANGELOG 里每一个 `## [x.y.z]` 发布标题与每一次 bump 声明（`版本 'a' → 'b'` 必须 `b > a`），不依赖最近一次 tag；③ `docs/api` 顶部若标版本必须一致；④ 源码 `@deprecated` 条数 == `DEPRECATIONS.md` 登记条数，且逐条对应符号 / 文件 / 计划移除 / 状态 / issue。
  - **CHANGELOG 顶部版本锚**：顶部是 `## [Unreleased]` 时，段内必须有 `> 当前版本：0.13.0` 这一行（门禁只认这种锚点行）；发版时改成实际版本并把标题换成 `## [x.y.z] - YYYY-MM-DD`。本笔顺手补上这根锚——此前 0.8.0～0.13.0 只靠正文里的「版本 `0.12.0` → `0.13.0`」口述，没有可机械比对的锚点。
  - **`DEPRECATIONS.md` 骨架 + 实测欠账**：登记 10 个 `Md3*` 类型别名（均在 `kit/src/main/ets/theme/AppTheme.ets`，全部是 `export type Md3* = Kit*;` 纯别名）。它们的 JSDoc 写着「v0.5.0 起移除」而当前版本已是 0.13.0 —— **10 条全部超期**，如实登记为 `overdue` + `#64` 待决策项，**不擅自删除**（删别名是破坏性变更，属裁决项，不是顺手清理）。
  - **默认不拿历史欠账卡主干**：`overdue` 条目、CHANGELOG 里重复的 `## [Unreleased]` 标题与发布标题逆序只报 `warn`（当前 `warn=10`，其中 10 条是 overdue）；`--strict` 下全部转 FAIL，与第 11 / 13 道同一套口径。历史欠账要么裁决后删条目，要么写进 issue，不靠放宽判据。
  - 接进 `scripts/build.sh` 与 `.github/workflows/ci.yml`（**13 道 → 14 道**，`gate N/14` 全部重排）；`docs/ci.md` 门禁清单补第 14 行并加「挡什么 / 红了怎么修」，`CONTRIBUTING.md` 本地清单补第 14 条。
  - **变异自测真跑三条**：① 只把 `kit/oh-package.json5` 的 version 改成 0.13.1 → rc=1，一行里点名三处分歧（`HAR_VERSION` / `demo-lock.md3` / `changelog.top` 都还是 0.13.0，而它已是 0.13.1）；② 把 CHANGELOG 顶部锚改成 0.12.0 → rc=1；③ 从 `DEPRECATIONS.md` 删掉 `Md3Motion` 那一行 → rc=1 并点名「新增 @deprecated 未登记：Md3Motion」。三条都 `git checkout --` 还原 → rc=0、`git diff` 干净。
  - **不上 ohpm**、不改包名 / 依赖 / 产物、不打 tag、不动构建步骤——本条只加门禁与登记表。
- **第 13 道门禁：无障碍触控热区与 accessibilityText 覆盖（#63，Closes #63）**：新增 `scripts/check-a11y-touch.mjs` + `scripts/a11y-touch-baseline.json`，纯 node 扫 kit 的 `atoms/molecules/organisms`，按两条判据判定：可点元素（链式修饰上出现 `onClick` / `onTouch` / `onChange` / `onSubmit` 的那个元素）的**源码声明**尺寸 >= 48vp（HarmonyOS 口径），且必须自带 `accessibilityText` / `accessibilityDescription`。
  - **尺寸只认确定值，算不出的不猜**：表达式只收「数字字面量 + `AppTheme.spacing.<档>` + 本文件 `private x(): number { return <expr>; }` 的单表达式返回」的 + - * / 组合（`spacing.xxl + spacing.lg` = 48）；同一维度多处声明取最大值（`.height(32)` + `constraintSize.minHeight 48` 取 48）；`100%` / `layoutWeight` 记 `flex`、完全不写记 `unresolved`，属后者进 `known` 并绑 issue + expiresAt。
  - **实测缺口如实报（未放宽阈值）**：`targets=18 fail=0 known=24 skipped=11 unjudged=8`；`known` = a11y 15 条（18 个可点目标里只有 3 个有 `accessibilityText`：Switch / NavigationBar / NavigationRail）+ size 9 条（**真不达标 1 条**：SearchField 输入框 `height=32vp < 48`；其余 8 条是源码声明层不可判）；`skipped` 11 条是同一元素上被合并的重复处理器，`unjudged` 8 条是一维已判 >= 48vp、另一维 flex/不可判。`--strict` 下 `fail=24` 并 exit 1。
  - **复用第 11 道同一套基线纪律（不另造）**：每条 entry 绑 `consumers[{path,line,usage}]` + `issue` + `expiresAt` + `why`；stale（缺口补上了还挂着）与过期**都转失败**；`meta.entriesCeiling=24` 单调不增；元素或处理器删改即「基线腐烂」转红。
  - 接进 `scripts/build.sh` 与 `.github/workflows/ci.yml`（**12 道 → 13 道**，`gate N/13` 全部重排）；`docs/ci.md` 门禁清单补第 13 行与「挡什么 / 红了怎么修」，`CONTRIBUTING.md` 本地清单补第 13 条。
  - **能力边界**（只增不改地追加进 ADR 0007）：动态字号放大、TalkBack 语义与朗读顺序、色弱模拟、真实渲染热区（父级裁剪 / 叠层遮挡 / scale 变换）均不可算，只能人测。
  - **变异自测真跑**：把 `KitSwitch` 的 `.height(this.touchMin())` 改成 `.height(AppTheme.spacing.xxl)`（32vp）→ rc=1 并点名 `Switch.ets:168 height=32vp < 48`；`git checkout --` 还原 → rc=0、`git diff` 干净。
- **公开 API 文档生成 + 漂移门禁（#55，Closes #55）**：新增 `scripts/gen-api-docs.mjs`，扫 `kit/src/main/ets/{atoms,molecules,organisms}` 的 `export struct`，解析 `@Prop` / `@Link` / `@ObjectLink` / `@Param`、回调 props 与 `@BuilderParam`，生成 `docs/api/` 每组件一页（**三张表：props / slot（`@BuilderParam`）/ 事件** + 一段最小调用示例），`docs/api/README.md` 做索引（32 个组件按 atoms / molecules / organisms 三层分组）。
  - **纯 node 零依赖解析，注释先等长掩码再解析**：块注释 / 行注释（字符串里的 `//` 不误判）换成空格，行号与偏移不变；成员按括号深度切块，函数类型 `(v: string) => void` 里的 `=>` 不当作赋值号（取「最后一个非 `=>` 的顶层 `=`」），`() => {}` 这类箭头默认值不会把结构切坏；字符串里的 `{ } ;` 一并跳过。
  - **漂移检查 = 第 12 道门禁**：`node scripts/gen-api-docs.mjs --check` 在内存里重生成一遍与 `docs/api/` 逐字节比对，不一致即 FAIL 并指出文件；同时对磁盘文档断言「源码声明数 == 文档表行数、缺失 0」（`problems[]` 里给「源码 N 条，文档 M 行」与缺失/多余的名字）；组件删了但页面还在（多余文件）也红。
  - **解析不可靠就显式跳过，不输出错表**：成员写法超出解析器能力时，该组件整件降级为 `TODO` 页并列入 `skipped[]`（写模式与 `--json` 都打印原因与行号），漂移照样红——`skipped` 不是静默通过。
  - 接进 `scripts/build.sh` 与 `.github/workflows/ci.yml`（step 重排为 `gate N/12`）；`docs/ci.md` 门禁清单 11 → 12 道并补 gate 12 的「挡什么 / 红了怎么修」；`CONTRIBUTING.md` 的本地门禁清单从 9 条补齐到 12 条。
  - 实测：32 个组件 / 33 个文件，`props=131 slots=7 events=30 internal=59`，`skipped=0`；变异自测（删一行 props / 改一个 prop 名 / 源码加一个解析不了的成员）分别 rc=1 并指出文件与缺失项，还原后 rc=0。
- **第 11 道门禁：跨风格语义色对比度（#54，Closes #54）**：`scripts/check-a11y-contrast.mjs` 纯 node 读两套 token（按 `kit/src/main/ets/tokens/styles.index.json` 枚举），按 WCAG 2.x 相对亮度算 **28 组语义对 × 2 风格 × 明暗 = 112 项**：正文 ≥4.5、大字/图形 ≥3.0；输出 `pairs=112 fail=0 known=7 skipped=4`，`--json` 给结构化的 `{ok,pairs,failures:[{style,mode,pair,ratio,min}]}`，失败时 exit 1 并逐条列出。
  - **半透明前景按 `#AARRGGBB`（ArkUI/HarmonyOS 的 alpha 前置）合成到底色再算，不是跳过**：harmony-next 的 `onSurface=#E5000000` / `onSurfaceVariant=#99000000` / `outline=#66000000` 都是半透明，跳过会得到假绿（本轮 20 项实际走了合成）。
  - **实测结论（如实报红，未放宽阈值、未剔对）**：md3 明暗全绿；**harmony-next 官方色有 7 个槽位不达 AA** —— `onTertiary/tertiary`（light 2.39 / dark 2.93）、`onError/error`（4.04 / 4.26）、`error/surface`（4.04）、`onPrimary/primary`（dark 3.99）、`outline/surface`（light 2.85）。逐条登记在 `scripts/a11y-contrast-baseline.json`（只降不升的棘轮，每条带 ratio 与理由，运行时照样逐条打印），**新增不达标即红**；修好 token 后删对应条目，并可给门禁加 `--strict` 转回硬红。
  - 装饰性色跳过且打印理由：`outlineVariant`（Divider 专用，WCAG 1.4.11 装饰豁免）、`scrim`、`shadow`、`transparent`。
  - 接进 `scripts/build.sh` 与 `.github/workflows/ci.yml`（step 重排为 `gate N/11`）；`docs/ci.md` 门禁清单 10 → 11 道。
  - **能力边界**：本门禁只判 token 层语义对，算不出「真实渲染时背后是什么」——叠加层、模糊材质后的背景、图片底、渐变上的文字，以及 TalkBack 朗读顺序、色弱可读性仍只能设备实测（`docs/ci.md` §3）。

### Changed

- **错误语义换消费角色，消除 error 对比度不达标（#59，0.12.0 → 0.13.0，Closes #59）**：官方 `error` / `errorContainer` 色值一律不动，改的是「哪个角色配哪个底」——错误**文本**与非文本**图形**分开取角色，门禁 `known` 从 5 条降到 2 条。
  - **`KitText` tone=error / `FormField` 错误文案 → `onErrorContainer`**（原 `error`）：官方 `error` 当 12sp 正文只有 4.04:1（light）/ 4.26:1（dark），AA 差 0.46 / 0.24；改后落在 surface 上 17.15:1 / 16.24:1（md3 15.45:1 / 14.62:1）。`KitTextTone` 追加 `OnErrorContainer = 6`（只加成员，不改既有数值）。
  - **`KitBadge` 错误调计数 → `errorContainer` 底 + `onErrorContainer` 字**（原 `error` 底 + `KitTextTone.OnPrimary` 字）：Badge 的 LabelSmall 12sp 是正文口径，原配对 4.04 / 4.26 不达 4.5；改后 13.25:1 / 7.25:1（md3 12.77:1 / 7.17:1）。
  - **Badge 圆点保留官方 `error`**：dot 是非文本图形（WCAG 1.4.11，3.0 门槛），4.04 / 4.26 已达标；而 `errorContainer` 落在 surface 上只有 1.2 左右，圆点会看不见——所以组件里把「容器色 / 计数文本色」与「圆点色」拆成 `containerColor()` / `dotColor()` / `labelTone()` 三个入口。
  - **门禁口径跟着消费类拆**：`PAIRS` 的 `error/surface` 拆成 `error/surface#graphic`（图标、Badge 圆点，3.0 硬判，4.04 / 4.26 通过）与新增的 `onErrorContainer/surface`（错误文本，4.5）；`onError/error` 与 `error/surface` 的基线条目按 #58 的「无 consumer / stale 必须删除」规则删除，`meta.entriesCeiling` 5 → 2。
  - **实测**：默认 `pairs=120 fail=0 known=2 skipped=3 excluded=4 composition=22`（`known` 只剩 `onPrimary/primary` dark 3.99 与 `outline/surface#control` light 2.85；`skipped` 3 条：`onTertiary/tertiary`、`onError/error`（no-consumer）、`outline/surface#decorative`）；`--strict` 下 `fail=2`（原 5）。
  - **只人测的边界**：本笔只换角色配对，真实观感（浅色错误框、深色卡片底、模糊材质上的错误文案）仍只能设备实测；本笔未做设备操作。
  - 版本 `0.12.0` → `0.13.0`（组件可见配色行为变更 + `KitTextTone` 加成员 → 0.x minor）；`HAR_VERSION` 与 demo lock 同步；spec §2.1、`docs/ci.md` 门禁 11 状态同步；`docs/facts/` 的角色映射是上游口径（色值未改），无需改动。

- **对比度门禁口径收窄 + 基线加固 + ADR 0007（#58，Closes #58）**：第 11 道门禁从「28 对一视同仁」改成「按消费点定判定对象」，基线从 7 条缩到 5 条，能力边界落成裁决。
  - **口径收窄**：`PAIRS` 每对强制登记 `consumers[{path,line,usage}]`（缺字段即 FAIL，注册的行还必须真的引用该 token 名，防「consumer 搬走了还挂着」）；`consumers` 为空 = 显式声明「无消费点」，该对照常算但不达标时降级 `skipped(no-consumer)`、不进 `known`。`onTertiary/tertiary`（light 2.39 / dark 2.93）按此移出判定（`grep -rn 'tertiary' kit/src/main/ets --include=*.ets` 在非 `theme/` 目录 0 命中）。
  - **`outline/surface` 按消费类拆两条**（阈值都是 3.0）：`outline/surface#decorative`（outlined Button / Chip 描边，文本标签已标识 → 1.4.11 豁免，进 `skipped(decorative-boundary)`）与 `outline/surface#control`（Checkbox / Radio 未选中框、Switch off track 是唯一可达性线索 → 硬判，light 2.85 保留 `known`）。
  - **基线加固**：每条 entry 绑定 `consumers` + `issue` + `expiresAt` + `why`；**`stale` 由「只打印」改为失败**（token 修好必须同 PR 删条目）；`expiresAt` 过期与 `meta.nextReviewBy` 过期都失败；容差改为相对 `max(0.05, 2%·ratio)`（4.5 档 0.09 而非 0.05）；`meta.entriesCeiling=5` 单调不增（条目数超上限即红）；合成后仍不达标的条目必须写 `assumption`（记录按哪个不透明底合成，如 `outline=#66000000` 按底 `#FFFFFF`）。
  - **能力边界 ADR**：新增 `docs/decisions/0007-a11y-contrast-gate-scope.md`（只增不改），写明门禁**只判 token 层静态可算对**，登记七类不可算项（真实渲染背景/半透明叠层、模糊材质、图片与渐变底、动态字号放大、TalkBack 语义、色弱模拟、2.5.8 触控热区）并回链 `docs/ci.md` §3；`docs/ci.md` 记季度复审节奏。
  - **实测**：默认 `pairs=116 fail=0 known=5 skipped=2 excluded=4 composition=22`（`known` 5 条逐条：`onError/error` light 4.04 / dark 4.26、`error/surface` light 4.04、`onPrimary/primary` dark 3.99、`outline/surface#control` light 2.85；`skipped` 2 条：`onTertiary/tertiary` no-consumer、`outline/surface#decorative` decorative-boundary；`excluded` 4 条为本来就不是可读性对的 `outlineVariant`/`transparent`/`scrim`/`shadow`，与 `skipped` 分开计数以免「豁免变多」被误读）；`--strict` 下 `fail=5` exit 1。
  - **变异自测真跑四条**：新增不达标 pair → rc=1 `fail=4`；基线 `ratio` 4.04→4.30 漂移 0.26 > 容差 0.0908 → rc=1；`expiresAt` 设过去 → rc=1「已过期」；已达标对塞进基线 → rc=1「stale 必须删除」。全部还原后 rc=0、`git diff` 干净。

- **Drawer / SideSheet 改官方侧边半模态，材质生效（#53，0.11.0 → 0.12.0，Closes #53）**：`KitDrawer` / `KitSideSheet` 的模态档从自绘 `scrim` + 滑入改为 `bindSheet` + `preferType: SheetType.SIDE`，材质在官方「半模态转场」生效位上自动生效。
  - **对外 props 零变更**：`open` / `isModal` / `title` / `sheetWidth` / `content` / `onClose` 全不动，调用方不用改；点遮罩 / 右滑关闭统一经 `onDisappear` 回写 `onClose`，`open` 与真实可见性不分叉。
  - 组件内固定材质角色 `Thick`（需遮挡背景），`systemMaterial` 走 `AppMaterial.resolve()`：总关 → `Material.empty`、设备不支持 → `undefined` → 回落 token 外观；`MATERIAL_SUPPORT` 两项由空角色改为 `[Thick]` / `via=自动生效`。
  - **标准档（`isModal:false`）保持常驻自绘面板**：半模态是瞬态浮层，表达不了常驻侧栏；材质只在模态档生效。
  - **已知几何差异（只能人测，本笔未测）**：`SheetType.SIDE` 官方只给右侧落位、全屏高、无 `detents` / `dragBar`、转场不可自定义、只支持右滑关闭，LTR 下从右向左进入——`KitDrawer` 的 M3 左抽屉几何在模态档不再原位（系统没有左右选择）。
  - 版本 `0.11.0` → `0.12.0`（载体属行为变更、props 不变 → 0.x minor）；`HAR_VERSION` 与 demo lock 同步；事实页 §6、spec §3.3 / §4.19、README §5.18 / §5.19 / §10 同步。

### Added

- **阴影→材质分层 + 分割线 token 化 + 组件纯度门禁（#49，0.11.0 内追加，Closes #32）**：把「无阴影风格用分割线表达层级」接进组件，并把「组件目录不得按风格分支」变成第 10 道门禁。
  - theme 新增 `AppTheme.strokeWidth`（控件描边线宽：风格有 1vp 分割线就取它，md3 回落 1vp 发丝线）、`levelDividerWidth(level)`、`dividerColorIn(divider, scheme)`、`levelShadow(level)`。
  - 组件消费点：`KitButton`（elevated 层级线 / outlined 描边）、`KitCard`（outlined 描边、elevated 层级线）、`KitMenu`、`KitSnackbar`、`KitTooltip`、`KitTopBar`、`KitDrawer`、`KitSideSheet`、`KitDivider`、`KitListItem`、`KitFormField`；`Card.ets` 的 `width: 1` 等字面量全部收进 theme。
    md3 的 `elevation.*.divider.width = 0` 使这些 border 一律画不出来——**md3 视觉零变更**；harmony-next 下层级线为 1vp `outlineVariant`（= 官方 `comp_divider`）。
  - **新增第 10 道门禁 `scripts/check-component-purity.mjs`**：组件目录命中 `harmony-next` / `style()` / `AppTheme.style` / `styleId` / `curves.` / `fontFamily(` / `ImmersiveStyle.` / `uiMaterial` / `overlayMode` 即 FAIL（`theme/` 与 `tokens/` 白名单），并给出 `文件:行号`；接进 `scripts/build.sh` 与 `.github/workflows/ci.yml`（step 重排为 `gate N/10`）。
  - `KitBottomSheet` / `KitTabs` 删掉直连 `uiMaterial` 的 import 与类型标注，改走 `AppMaterial` 门面（`resolve` / `resolveImmersive` 的返回类型由门面给）。
  - **材质合成仍由系统 `uiMaterial` 渲染，本库表达不到**：事实页 `docs/facts/harmony-immersive-constraints.md` §7 登记；分割线宽度按 vp（非物理 1px）的偏差登记在 `docs/facts/token-capability-fields.md` §4。
  - 文档：spec 新增 §2.12；`docs/ci.md` 门禁清单 9 → 10 道并补 gate 10 说明。
- **状态层 alpha + 弹性曲线按 token 消费（#48，0.10.0 → 0.11.0）**：`state.overlayMode` 与 `motion.easing` 的分支只在 theme 里判一次，组件只说「哪一档 / 哪条曲线」。
  - theme 新增 `AppTheme.stateLayerColor(role, base)` / `AppTheme.stateLayerOpacity(role, active)`：`overlayMode='opacity'`（md3）**原样回传基色与旧透明度**——
    md3 下属性值与 0.10.0 逐字相同（这就是「未设新字段即走旧分支」的零变更保证）；`'alpha'`（harmony-next）改用 `state.<role>Color`（自带 alpha 的 ARGB）叠色，透明度 1/0。
  - 组件侧 `curve:` 一律改走 `AppTheme.easing(name)`（组件内 `curves.*` 直连 = 0），spring 由 theme 用 `curves.springMotion(response, dampingFraction)` 构造；
    涉及 `KitButton` / `KitCard` / `KitCheckbox` / `KitRadio` / `KitSwitch` / `KitSlider` / `KitChip` / `KitListItem` / `KitMenu` / `KitSnackbar` / `KitDrawer` / `KitSideSheet` / `KitProgress` / `KitNavigationBar` / `KitNavigationRail`。
  - 状态层消费点全部改为 `AppTheme.stateLayer*`（含 `KitMenu` 的 pressed > hover > selected 三档）；`disabled` 仍为整节点 `.opacity(state.disabledContent)`，
    **只做近似**（不是鸿蒙的容器/内容分层），登记在 `docs/facts/token-capability-fields.md` §3。
  - **门禁加固**：`scripts/check-kit-tokens.mjs` 增加状态叠法静态不变式——`opacity` 风格四档叠色必须为空、`alpha` 风格四档必须非空、**默认风格必须 `opacity`**。
  - 文档：spec 新增 §2.11 并同步 §2.8；事实页新增 §3 已知差异。API 兼容新增（只加 theme 静态方法）——按 0.x minor 走 0.11.0。
- **五组能力字段 schema：字体族 / spring 曲线 / 状态叠色 / 分割线（#47，0.9.0 → 0.10.0）**：把 issue #32 裁决里「token 表达不了」的四类差异做成**通用 token 字段**，
  两套风格同键集，组件在 #48 / #49 才消费（本笔 `kit/src/main/ets/{atoms,molecules,organisms}` 0 行改动）。
  - `typography.<role>.fontFamily`（15 档）：两套风格均 `""`——组件不调用 `fontFamily` 即走系统默认（鸿蒙默认已是 HarmonyOS Sans）；
    换非内置字族需 `registerFont` + 字体文件，本笔不引入字体文件。
  - `motion.easing.<name>`（10 条）：`md3` 保持 cubic-bezier 字符串，`harmony-next` 改 `{ spring: { response: 0.555, dampingFraction: 0.53 } }`（官方 Elastic 档）；
    `AppTheme.easingTokens` / `AppTheme.easing(name)` 返回 `string | ICurve`（都能直接喂 `AnimateParam.curve`），`AppTheme.motion.easing.*`（已解析 ICurve）不动。
  - `state.overlayMode: 'opacity' | 'alpha'` + `state.hoverColor/focusColor/pressedColor/draggedColor`：`md3` 取 `opacity` 且不读 Color；
    `harmony-next` 取 `alpha`，叠色为官方 `interactive_hover #0C000000` / `interactive_pressed #19000000` / `interactive_focus #0A59F7`。
  - `elevation.levelN.divider: { width, color }`：`md3` `width: 0`（不画），`harmony-next` `width: 1` + `outlineVariant`（= 官方 `comp_divider`；
    `elevation` 段不分明暗，色由 `AppTheme.dividerColor()` 现算）。
  - **门禁加固**：`scripts/check-kit-tokens.mjs` 增加跨风格**键集一致性断言**（除可选的 `schemes` 段外逐条比键路径 + `schemaVersion`；
    `motion.easing` 下只比键名，兼容 string/spring 联合类型）——只比 hash 拦不住「某风格少一个键」。
  - 文档：新增事实页 `docs/facts/token-capability-fields.md`，spec 新增 §2.10 并同步 §2.4/§2.6/§2.7/§2.8/§3.1/§3.2；`schemaVersion` 仍为 2。
- **`KitButton` 补 `Elevated` 变体（#38，0.8.0 → 0.9.0）**：`KitButtonVariant` 末尾追加 `Elevated = 4`（既有四档数值不动，API 兼容新增）。
  容器 `surfaceContainerLow`、文字 `primary`、无描边；`.shadow()` 按**交互态**取档——rest 1 / hover 2 / focus 1 / pressed 1 / disabled 0，
  阴影色取 `md-sys-color-shadow` 按官方 `opacity: .3` 预乘的 `AppTheme.elevation.levelN.color`，非 elevated 与 disabled 走 `level0` 零阴影档；
  不新增字面量、不新增布局节点（ArkUI `.shadow()` 不参与测量，`check-layout-stability` 仍 PASS），状态层仍是恒挂 `.overlay()`。
  官方档位与描边层序取证见 `docs/facts/md3-button-elevation-and-outline.md`。
  **可见性**：本仓 `elevation.level1` 与 `level2` 同值（radius 2 / offsetY 1 / `#4D000000`），hover 的 2↔1 切换不产生肉眼差异；
  触屏无 hover 时 `elevated` 与 `filled` 只差一层 1 档弱阴影。

### Breaking

- **删除组件 `material` prop，沉浸光感改按官方生效位自动生效（#40，0.7.0 → 0.8.0）**：本条取代本段 #34 登记的 `material` prop 行为。
  `material` 是个**关不掉的旋钮**——`DEFAULT` / `ENABLE` 下 `bindSheet` 与弹窗**默认就出材质**，`material = None` 只是「不表态」，
  要真关必须显式传 `uiMaterial.Material.empty`（`@ohos.arkui.uiMaterial.d.ts` 的 `Material.empty`，465-482 行），
  所以 prop 表达不了全局策略。
  - **改前**：`KitTabs` / `KitBottomSheet` / `KitDialog` 有可选 `material: MaterialRole = MaterialRole.None`（默认不出材质）；
    `KitCard` / `KitTopBar` / `KitListItem` / `KitEmptyState` 另有 4 个 no-op `material`（取值不影响外观，却自称 API 兼容）。
  - **改后**：上述 **7 个 `material` prop 全部删除**；生效位组件在组件内固定默认角色——`KitTabs`=`MaterialRole.Thin`（轻量浮起）、
    `KitBottomSheet`=`MaterialRole.Thick`、`KitDialog`=`MaterialRole.UltraThick`（需遮挡背景）；材质由全局策略自动生效。
  - **调用方迁移**：把 `material: MaterialRole.Xxx,` 那一行删掉即可，其余 props / 事件 / 内容槽都不变；不删会编译报「无此参数」。
  - **总关**：`AppMaterial.setEnabled(false)` → `AppMaterial.resolve()` 返回 `uiMaterial.Material.empty`
    （生效位上的系统默认材质也被显式关掉）。`KitTabs` 例外：`barFloatingStyle.systemMaterial` 收不了 `Material.empty`，
    改为「不设 `barFloatingStyle`」。
  - `kit/Index.ets` 的 `MATERIAL_SUPPORT`：三项保留，`roles` 改为组件内实际使用的单一角色，`via` 改为「自动生效」。
  - 决策记录 `docs/decisions/0006-material-auto-at-effective-positions.md`（回链 #40；0005 只增不改）。

### Changed

- **demo 沉浸光感开关并入设置面板，删除独立 Material 页（#41）**：`demo/src/main/ets/pages/Material.ets`
  与 `demo/src/main/ets/Material.ets` 删除，`main_pages.json` 去掉 `pages/Material`，Home 导航入口同步减少 1 项。
  开关与 `state` / `level` / `supported` / `enabled` 读数移到页头齿轮面板第 ⑤ 区块；面板只留一行**静态**生效位清单
  （Tabs 底栏 / 半模态 / 弹窗 / Slider·Toggle·Select）——库不暴露「哪个组件已生效」，动态列表只能造假。
  区块顺序：① 主题模式 → ② 风格 → ③ 色板（仅 md3）→ ④ 减少动效 → ⑤ 沉浸光感（全局）→ 完成；读数 `tabs` 改名 `effective`。
  kit 侧无 API 变化。
- **沉浸光感改为全局能力并补齐生效位（#34）**：材质与风格**正交**——`md3` 与 `harmony-next` 下都能开，风格只决定底色 / 圆角 / 字阶；
  组件侧不再自己拼条件，统一走 `AppMaterial.allows(role)`（= `isEnabled() && supported() && role !== None`）。
  - **全局策略**：`kit/src/main/ets/theme/AppMaterial.ets` 新增 `allows(role)` 与 `state()`（`getMaterialInfo().state` 读数），
    `resolve()` 改用 `allows()` 判定；`kit/src/main/ets/{atoms,molecules,organisms}` 下无任何风格判断（`grep -rn 'harmony-next\|style()'` 0 命中）。
  - **行为变更 · `KitBottomSheet`**：内部载体从自绘 `Stack` 换成真 `bindSheet`（材质设 `SheetOptions.systemMaterial`），新增可选
    `material: MaterialRole = MaterialRole.None`。对外 props 契约不变（`visible` 仍单向驱动、`content` 仍由 `@BuilderParam` 注入、`onClose` 语义不变），
    遮罩点击与下拉关闭统一经 `onDisappear` 回写 `onClose`；宿主节点 0 尺寸，浮层不进布局（#33 教训）。
  - **行为变更 · `KitDialog`**：内部载体换成官方 `@CustomDialog`（材质设 `CustomDialogControllerOptions.systemMaterial`），新增可选
    `material: MaterialRole = MaterialRole.None`。对外 props 契约与回调语义不变，调用方无需改代码；背景 / 圆角改由控制器选项承载 token。
  - `kit/Index.ets` 的 `MATERIAL_SUPPORT`：`KitBottomSheet` / `KitDialog` 由空数组改为五档全支持；
    `KitTopBar` / `KitCard` / `KitNavigationBar` 仍不提供 material prop（正文位设置官方不生效）。
  - **demo**：恢复可见的材质演示 `demo/src/main/ets/pages/Material.ets`（Home 导航「Material · 6 生效位」），只摆官方生效位
    （Tabs 底栏 / `bindSheet` / 弹窗 / Slider·Toggle·Select），同屏打印 `state` / `level` / `supported` / `isEnabled` 真值；两套风格下都能开。#41 起该页删除：开关与读数并入页头齿轮面板（`shared/DemoPageHeader.ets`）。
  - **文档**：新增 `docs/decisions/0005-immersive-material-is-global.md`（回链 #34）；`docs/arkui-kit-spec.md` 新增 §3.3
    「材质生效范围与全局策略」并在 §4.4/§4.5/§4.6 标注载体；`docs/facts/harmony-immersive-constraints.md` §6 与 README §10 同步为全局口径。
  - **未做（拆单）**：`KitDrawer` / `KitSideSheet` 仍是自绘侧滑面板，改官方载体（`bindSheet(SheetType.SIDE)`）不在本期范围。

### Fixed

- **触控门禁收口 `unjudged=14` → 0（#72，Closes #72）**：给 14 个可点元素补宽度下界，门禁输出 `targets=18 fail=0 known=0 skipped=11 unjudged=0 parentDetermined=1`（`--strict` 同样 `fail=0`），`git diff` 只剩这 14 处 + 门禁口径与文档。
  - **14 处全部补 `.constraintSize({ minWidth: touchMin(), minHeight: touchMin() })`**（宽 + 高都写，与 `#69` 的 `minHeight` 同法）：`KitButton` / `KitCheckbox` / `KitRadio` / `KitSlider` / `KitChip` / `KitFormField` / `KitListItem` / `KitMenu` / `KitSearchField` 输入框 / `KitSnackbar` 动作键 / `KitCard` / `KitNavigationBar` 项 / `KitNavigationRail` 项 / `KitTabs`。一律用 `constraintSize`（最小值）而不是固定 `width`：`.layoutWeight` 的元素（`KitSearchField` 输入框、`KitNavigationBar` 项）仍自适应伸展，只是不再能窄于 48vp——**不锁死 flex 布局、不改视觉**。`KitButton` / `KitFormField` 各补一个文件内 private `touchMin()`（与其余 13 个组件同写法，仍是 `AppTheme.spacing.xxl + AppTheme.spacing.lg`）。
  - **门禁口径拆出 `parentDetermined`**：一维已判 `>= 48vp`、另一维只有 `width('100%')` / `height('100%')` / `.layoutWeight(n>0)` 时记 `parentDetermined`——「由父级/兄弟决定」是明确的判定结果，不再混在 `unjudged` 里让人误读成「门禁没判完」；只有另一维源码声明层面算不出来（内容撑开 / 属性驱动）才记 `unjudged`。JSON 新增 `parentDetermined` 与 `parentDeterminedTargets[]`，文案输出多一列 `parentDetermined=D`，口径写进 `docs/ci.md` 门禁 13 的两维口径节。
  - **剩下 1 条 `parentDetermined` 是 `KitButton`**：它的 `minWidth` 是 `fullWidth ? '100%' : touchMin()`，条件分支含 `100%`，静态只能判到「跟随父级」；该维如实记 `parentDetermined`，不谎报成 48。
  - **顺带同步第 11 道对比度门禁的 consumer 行号**（`KitFormField` 两处：53 → 59、64 → 70——本笔在 `colors()` 后插了 `touchMin()`、在 `.height(...)` 前插了 `constraintSize`，行号整体下移 6），否则「consumer 行必须真的引用该对 token」会红成假账；阈值、`PAIRS` 与基线一律不动（仍 `fail=0 known=2 skipped=3`）。
  - **不改 API、不新增 prop**，故版本号不动（仍 `0.15.0`，`HAR_VERSION` / `oh-package.version` / demo lock / CHANGELOG 锚四处不变）；真实热区、读屏朗读顺序、系统字号放大仍只能人测，本笔未做任何设备操作。

- **Card 补恒挂按压状态层（#37）**：`KitCard` 原来按下只有 `scale(0.99)`（纯绘制缩放），没有 MD3 状态层。
  现在恒挂 `@Builder pressLayer()`（`onSurface` 底 + `AppTheme.state.pressed` + `AppTheme.radius.lg` + `HitTestMode.None`），
  以 `.overlay()` 挂载：不进布局、不动尺寸与缩放，圆角与卡片自身一致，颜色与透明度全取 token（无裸字面量）。
  `.shadow()` 层序不变（elevated 仍取 `elevation.level2`）。

- **状态层改用 `overlay`，修按下撑开布局（#33）**：`KitButton` / `KitChip` / `KitMenu` / `KitNavigationRail` 的 MD3 状态层
  原来是 `Stack` 里用 `width('100%')` + `height('100%')` 撑满的子节点；而 `Stack` 自身没有确定尺寸（尺寸取最大子节点），
  百分比又按「最近一个设置了确定尺寸的祖先」解析 —— 父子互相决定，按压时新增的那一层把父尺寸撑大，
  于是按钮变胖、把邻居挤开（`Button.ets` 的 `scale` 只影响绘制，不是元凶；旧实现 `bb23a9b^` 是整节点 `.opacity()`，纯绘制、不加节点）。
  现在状态层是恒挂的 `.overlay()`：不进布局、按宿主盒子绘制，按压只改透明度，尺寸恒定。
  `KitMenu` / `KitNavigationRail` 的 item `Stack` 保留（它们同时承 `clip` 圆角与两套互斥布局），只在链上挂 `.overlay()`，环已断。

### Added

- **新门禁（第 9 道）`scripts/check-layout-stability.mjs`**：扫 `kit/src/main/ets` 下全部 `.ets`，命中「尺寸链缺宽 / 缺高的
  `Stack` 里直接放 `.width('100%')` / `.height('100%')` 子节点」即 FAIL，输出 `文件:行号`；`--json` 出 `{ok,scanned,offenders}`。
  已接进 `scripts/build.sh` 与 `.github/workflows/ci.yml`（九道轻门禁）。修 #33 之前基线 4 处（就是这四个组件），修完 `PASS offenders=0`。
  口径只报「直接子节点」：`if/else`、`ForEach`、箭头函数体这类不产生节点的块不改变直接子节点关系，实测无该写法。

- **新增抽屉与侧板两个有机体（#28）**：`KitDrawer` / `KitSideSheet`
  （`kit/src/main/ets/organisms/{Drawer,SideSheet}.ets`，`kit/Index.ets` 具名导出，契约组件 26 → 28；
  `node scripts/facts-report.mjs --json` 现算 struct 30 → 32）。
  - `KitDrawer`：M3 navigation drawer，标准（常驻侧栏、无遮罩）+ 模态（`scrim` 遮罩 + 滑入）两形态，`isModal` 切换；
    宽度**只有 360vp 一档**（M3 navigation drawer specs：Container width 360dp、Container shape 0,16,16,0dp；
    material-web v0_192 的 `labs/navigationdrawer/internal/_navigation-drawer.scss` 同为 360px / 0 16px 16px 0 / 0.25s standard easing），
    故不提供宽度入参；`open` 受控 + `onClose`，遮罩取 `state.scrimSheet`，动效取 `motion.duration.medium1` + `motion.easing.standard`。
  - `KitSideSheet`：M3 side sheet，标准（常驻右侧、无遮罩）+ 模态（`scrim` + 从右滑入）；宽度可配
    `sheetWidth`（0 = 默认 320，硬夹紧到 [240, 400]）——**上限 400 是 M3 side sheets specs 的 Max-width，
    默认 320 与下限 240 是按行为规范自行定档**（`@material/web@2.5.0` 实测无 side sheet 组件与 token 文件，包内 0 个）；
    遮罩同样取 `state.scrimSheet`，进入曲线取 `motion.easing.emphasizedDecelerate`。
  - 两者都**不实现路由**、不收导航数据，内容槽由宿主注入，关闭只上报 `onClose`（H3）；模态遮罩整块承接点击关闭；
    两个文件无字面色值 / 无裸 opacity / 无裸像素。demo `Organisms` 页加两块（9 → 11 个），Home 导航计数同步；
    README §5.18–§5.19 与 §6 四态矩阵补 2 行，spec §4.19 新增逐组件表与计量口径。
  - token 数值零变更，`kit/oh-package.json5` 版本不动（`check-kit-tokens` 的 sha256 不受影响）。
- **新增三个导航与进度有机体（#15）**：`KitNavigationRail` / `KitNavigationBar` / `KitProgress`
  （`kit/src/main/ets/organisms/{NavigationRail,NavigationBar,Progress}.ets` + 两件共用的纯数据类型 `organisms/NavItem.ets`，
  `kit/Index.ets` 具名导出，契约组件 23 → 26；`node scripts/facts-report.mjs --json` 现算 struct 27 → 30）。
  - `KitNavigationRail`：M3 竖向导航条，折叠档 80vp / 展开档 256vp（`isExpanded`），图标 + label（`showLabels` 可隐）、
    选中指示 pill 取 `secondaryContainer`、逐项 `badge` / `badgeDot`；80/256/56×32/24 是 **M3 组件级规格值**而非 `md.sys` token
    （`@material/web@2.5.0` 不含 navigation rail/bar 组件、无进度组件 token 文件，该包内这些路径实测 404），故本批不与上游 token 对拍。
  - `KitNavigationBar`：M3 底部导航栏（3–5 项），容器高 80vp、选中 pill 64×32、label 可显隐；**不收内容槽**——
    与 `KitTabs`（同页切内容）的边界写进 spec §4.18 与 README §5.16，避免两者互相当对方用。
  - `KitProgress`：线性确定 / 线性不确定 / 环形确定三档合成一个 `type` 枚举，不给「对 Ring 无效」的假 `indeterminate` prop；
    不确定档只用 `animateTo(iterations:-1)` 平移片段（不动 width，spec §5.2），`AppTheme.reduceMotion` 为真时不启动循环。
    现有 `KitSpinner` **保留不动**：它专做不确定的**圆形**，与 Ring 档（确定的圆形）的边界见 spec §4.18。
  - 三者状态层一律叠 `onSurface`@`AppTheme.state.*`，禁用取 `state.disabledContent`，热区 ≥ `size.touch.min`(48vp)，
    **不实现路由**（只回调 `onSelect`），三个文件无字面色值 / 无裸 opacity / 无裸像素；demo `Organisms` 页加三块展示（6 → 9 个），
    Home 导航与页头计数同步，README §5.15–§5.17 与 §6 四态矩阵补 3 行。
  - token 数值零变更，`kit/oh-package.json5` 版本不动（`check-kit-tokens` 的 sha256 不受影响）。
- **新增四个反馈与菜单分子（#14）**：`KitSnackbar` / `KitTooltip` / `KitMenu` / `KitChip`
  （`kit/src/main/ets/molecules/{Snackbar,Tooltip,Menu,Chip}.ets`，`kit/Index.ets` 具名导出，契约组件 19 → 23）。
  - `KitSnackbar`：M3 轻提示（`inverseSurface` 底 + `inverseOnSurface` 字、可选动作按钮、`duration` 毫秒后自动消失，
    ≤0 常驻）；`show` 取 **@Prop 单向受控**而非 @Link——H3 禁组件持跨页状态，到点只上报 `onHide`；
    自绘而不走系统 Toast（Toast 的时长 / 动作按钮 / 底部内缩三样都不可控）。
  - `KitTooltip`：M3 plain tooltip，悬停进即显、触摸端长按后显、松手即收；`placement` 只 Above/Below 两档
    （H4 不给任意像素定位），文案走 `ResourceStr`，不自带动画库。
  - `KitMenu`：锚点定位（`anchorX/anchorY` 由调用方给）+ `KitMenuItem[]` 列表 + 选中态用状态层
    （`onSurface`@`state.hover` + 前置 ✓），分隔线用 `KitDivider`；不实现路由 / 页面跳转 / 关闭策略，点选只上报 `onSelect`。
  - `KitChip`：assist + filter 两型（`variant: KitChipVariant`），filter 支持受控 `selected`；assist 传 `selected` 不生效（不出假态）。
  - 四者状态层一律「叠一层 `onSurface`@`AppTheme.state.{hover,pressed}`」，禁用取 `state.disabledContent`，
    热区 ≥ `size.touch.min`(48vp)；四个文件无字面色值 / 无裸 opacity。demo `Molecules` 页加四个展示块
    （含 disabled / selected / 分隔线 / 禁用项示例），分页计数 6 → 10。
  - 文档：spec §4.17 新增逐组件表与共性口径，README §5.11–§5.14 与 §6 四态矩阵补 4 行。
  - token 数值零变更，`kit/oh-package.json5` 版本不动（`check-kit-tokens` 的 sha256 不受影响）。
- **`KitTabs` 支持沉浸光感（#11）**：内部由自绘 Tab 栏换成真 `Tabs`
  （`barPosition: BarPosition.End` / `vertical(false)` / `barOverlap(true)` + `barFloatingStyle.systemMaterial`，
  官方原文：应用级 metadata ENABLE 不会让底部页签默认出材质，必须显式设 `barFloatingStyle`）。
  新增 `@Prop material: MaterialRole = None` 与 `@Prop height: number = 360`，对外 props 契约不变。
  - `AppMaterial` 新增应用级总开关 `setEnabled(on)` / `isEnabled()`（默认开）；`resolve()` 在总开关关闭时返回 `undefined`；
    新增 `resolveImmersive()`（`barFloatingStyle.systemMaterial` 的字段类型是 `ImmersiveMaterial`，收不了 `Material.empty`）。
  - 材质生效条件三条件 AND：`AppMaterial.supported() && AppMaterial.isEnabled() && material !== None`；
    不满足时整块回落 token 外观（实色 `surfaceContainer` 背板 + 主色指示条），不出半透明中间态。
  - `kit/Index.ets` 新增材质支持矩阵 `MATERIAL_SUPPORT`：`KitTabs` 登记五档；`KitBottomSheet` / `KitDialog` 登记空数组
    （本批不承载，改真 `bindSheet` / 系统弹窗后再分批）。
- **新增四个输入控件原子（#13）**：`KitSwitch` / `KitCheckbox` / `KitRadio` / `KitSlider`
  （`kit/src/main/ets/atoms/{Switch,Checkbox,Radio,Slider}.ets`，`kit/Index.ets` 具名导出，契约组件 15 → 19）。
  - 状态层统一「叠一层 `onSurface`@`AppTheme.state.{hover,pressed}`」，不给整节点改 `opacity`（spec §2.8）；
    禁用态取 `state.disabledContent`，几何全部由 spacing 组合，四个文件无字面色值 / 无裸 opacity。
  - 热区一律 ≥ `size.touch.min`(48vp)；`KitRadio` 取受控单点（同一 `selectedValue` 即一组），不新增 `KitRadioGroup`，
    保持「一个组件文件一个 export struct」。demo `Atoms` 页加四个展示块（含 disabled / indeterminate 示例）。
  - token 数值零变更，`kit/oh-package.json5` 版本不动（`check-kit-tokens` 的 sha256 不受影响）。

## [0.7.0] - 2026-12-04

### Added

- **第二套风格 `harmony-next`（鸿蒙 NEXT 风格，#16）**：多风格模板的验证实例。`kit/oh-package.json5` 0.6.0 → 0.7.0、
  `kit/BuildProfile.ets` 的 `HAR_VERSION` 同版本；新增 `kit/src/main/ets/tokens/styles/harmony-next.tokens.json`
  （键集与 md3 一致：50 色角色 / `radius` 7 / `spacing` 6 / `typography` 15 / `elevation` 6 / `motion` 16+10 / `state` 8），
  `kit/src/main/ets/tokens/styles.index.json` 登记为 `["md3","harmony-next"]`，`tokens.hash` 每风格一条。
  - **组件零改动**：`kit/src/main/ets/{atoms,molecules,organisms}` 相对 main 为 0 行改动——这是本 issue 的判据；
    `theme/` 允许改（tokens 不随包发布，`AppTheme.ets` 是手工镜像常量，只改 JSON 取不到新值）。
  - **不声明色板子维度**：本风格不写 `schemes` 段；`scripts/gen-schemes.mjs --check` 只吃 default 风格，
    因此「无 schemes 的风格」能被正常跳过——这本身就是多风格抽象的验证点。
  - **颜色**：以官方 `sys.color.brand` = `#0A59F7`（明）/ `#317AF7`（暗）为种子用 MCU 生成 50 角色（与 md3 同法），
    再按官方语义色表覆盖能明确对应的角色：`primary`/`surfaceTint` = brand；`background`/`surface` = `background_primary`；
    `onSurface` = `font_primary`；`onSurfaceVariant` = `font_secondary`；`outline` = `font_tertiary`；
    `outlineVariant` = `comp_divider`；`surfaceContainer*` = `background_secondary`/`tertiary`/`fourth`；
    `error` = warning `#E84026`/`#D94838`；`tertiary` = confirm `#64BB5C`/`#5BA854`；`surfaceBright`（暗）= `background_fourth`。
    容器色与 `*Fixed` 档由对应色族 tone 派生（官方无容器色）。生成器 `scripts/gen-harmony-next-tokens.mjs` 可重跑。
  - **存疑**：官方全量表 Dark 列 `background_primary` = `#E5E5E5`，与正文「黑色」及 `comp_background_focus`(dark)=`#000000`、
    `comp_common_contrary`(dark)=`#000000` 矛盾；本仓暗色取 `#000000`，登记在 `docs/facts/harmony-next-upstream.md`。
  - **圆角**：官方 4/8/16/20/32 → `xs/sm/md/lg/xl` = 4/8/16/20/32（`none` 0、`full` 9999）。
  - **字阶**：官方 15 档替换 md3 数值（Display 56/48/38 Light、Title 30/24/20 Bold、Subtitle 18/16/14 Medium、
    Body 16/14/12、Caption 12/10 Medium；第 15 档 `labelSmall` 复取 10）；角色名保持 md3 的 15 个。
    行高与字距官方未定义，按字号 1.15–1.4 给出并标注非权威。
  - **间距**：官方 `Padding_levelN ≈ 2N vp` → 4/8/12/16/24/32（与 md3 同值，只把口径改成官方来源）。
  - **elevation**：官方无 shadow 数值档（Z 轴由沉浸光感材质 + 1px 分割线表达）→ 六档全 0 偏移 / 0 半径。
  - **motion**：16 档归并到官方 100/150/200/300/350；`easing.standard` = `cubic-bezier(0.40,0,0.20,1.00)`、
    `standardDecelerate` = `(0,0,0.40,1.00)`，其余 8 条按同族取值（官方未定义）。
  - **state**：`hover` 0.047（0x0C/255）、`pressed` 0.098（0x19/255）；其余官方未定义项沿用既有值并标注。
  - `AppTheme`：`KitStyleId = 'md3' | 'harmony-next'`，`styleIds` 两值，`color` / `radius` / `spacing` / `typography` /
    `elevation` / `motion` / `material` / `state` 按 `AppTheme.style` 分发；`KitTheme` 的 `style` prop 生效；
    demo 设置面板「风格」从只读改为可切换（`demo.style` 经各页 KitTheme({ style }) 下发）。
  - **token 表达不了、需组件级适配的五项（本轮只登记，不改组件）**：模糊材质 5 档 / 弹性 spring / 字体族 /
    阴影→材质分层 / 状态层 alpha 合成（鸿蒙带 alpha 叠加 vs MD3 opacity 乘色）。
    文档：`docs/arkui-kit-spec.md` §3.1/§3.2、README §4.7/§4.8、`docs/facts/harmony-next-upstream.md`。
## [0.6.0] - 2026-12-04

### Changed

- **token 真源新增上游版本锚 `upstreamVersion: "material-web@v0_192"`（#20）**：`kit/oh-package.json5` 0.5.0 → 0.6.0，
  `kit/BuildProfile.ets` 的 `HAR_VERSION` 同版本；`tokens.hash` 随文件内容更新。
  - token **数值零变更**：`color` / `schemes` / `radius` / `spacing` / `typography` / `elevation` / `motion` / `material` / `state` 一个字都没动，
    只是新增一个顶层元数据字段，用来给 `docs/facts/md3-upstream-v0_192.md` 提供可机器比对的版本锚。
  - 配套新增门禁 `scripts/check-facts-version.mjs`：事实页的 `upstream:` 必须等于该字段；上游升级后旧事实页会因此变红，而不是静默过期。
  - 同批新增 `scripts/facts-report.mjs`（现算本仓现状，不落快照）与 `scripts/check-pr-hygiene.mjs`（PR 卫生），两道都进 `scripts/build.sh` 与 CI。

## [0.5.0] - 2026-12-04

### Breaking

- **tokens 对齐 MD3 权威档位（#12）**，`kit/oh-package.json5` 0.4.0 → 0.5.0：
  - `typography` 5 → **15 档**（官方 `_md-sys-typescale.scss` v0_192 全档），每档新增 `tracking` 字段（`KitTypeScale` 变 `{size, lineHeight, tracking, weight}`）；既有 5 档 size/lineHeight/weight 数值不变。
  - `motion` 3 档 → **16 档 duration（50–1000ms）+ 10 条 easing**，结构变 `{duration, easing}`；`easing.standard = cubic-bezier(0.2, 0, 0, 1)`（旧值 `Curve.EaseInOut` ≡ cubic-bezier(0.42, 0, 0.58, 1)，语义不同）。`KitMotion` 的 `instant/short/medium/curves` 移除，消费方改 `duration.short2/short4`、`easing.standard/standardDecelerate/linear`。
  - `state` 改官方值：`hover` 0.08 / `focus` 0.12 / `pressed` 0.12 / `dragged` 0.16；`disabled` 拆成 `disabledContainer` 0.12 + `disabledContent` 0.38；`scrimSheet`/`scrimDialog` 保留（本地扩展）。`KitButton` 按压反馈从「整节点 opacity 0.88」改成 `Stack` onSurface 状态层。
  - `elevation` 渲染几何对齐官方 key shadow：level1 `offsetY 1 / blur 2`、level2 `1 / 2`、level3 `1 / 3`、level4 `2 / 3`、level5 `4 / 4`，`opacity 0.3`（`color` 预乘 alpha 为 `#4D000000`）；`KitShadow` 新增 `opacity` 字段。
  - 文档同口径同步：`docs/arkui-kit-spec.md` §2.4/§2.6/§2.7/§2.8/§5.1/§5.2 与 README §4.4/§4.5/§4.6。

## [0.4.0] - 2026-12-04

### Breaking

- **组件改名 `Md3*` → `Kit*`**（#4）：组件并不专属于 MD3（atoms/molecules/organisms 内 16 进制字面量 0 处，
  圆角/阴影/elevation 全走 token），`Md3` 前缀会误导，故 19 个契约组件 struct 一次性改为中性名。
  - atoms：`KitBadge` / `KitButton` / `KitDivider` / `KitIcon` / `KitSkeletonBar` / `KitSpinner` / `KitText`；
  - molecules：`KitCardHeader` / `KitEmptyState` / `KitFormField` / `KitListItem` / `KitSearchField` / `KitSegmentedControl`；
  - organisms：`KitBottomSheet` / `KitCard` / `KitDialog` / `KitSectionList` / `KitTabs` / `KitTopBar`。
  - `kit/Index.ets` 具名导出同步；demo（唯一消费方）全部引用同步，含 `pages/MinimalInstall.ets` 示例。
- **不保留 struct 旧名**：ArkTS struct 不能做别名，「Md3 与 Kit 并存」等于把 19 个组件抄两遍，故旧名直接移除。
- **组件级枚举/接口同步中性化**：`Md3ButtonVariant`→`KitButtonVariant`、`Md3CardVariant`→`KitCardVariant`、
  `Md3TextScale`→`KitTextScale`、`Md3TextTone`→`KitTextTone`、`Md3BadgeTone`→`KitBadgeTone`、
  `Md3SpinnerSize`→`KitSpinnerSize`、`Md3Section`→`KitSection`。枚举/接口是值（如 `KitButtonVariant.Filled`），
  同样无法做别名，故不保留旧名；属同一次 breaking。
- **仍可用的 `Md3*` 只剩 theme 层**：10 个 `@deprecated` 类型别名（`Md3ColorScheme` / `Md3Radius` / `Md3Spacing` /
  `Md3TypeScale` / `Md3Typography` / `Md3Shadow` / `Md3Elevation` / `Md3Curves` / `Md3MaterialTokens` / `Md3Motion`）
  **仅为兼容旧代码，v0.5.0 起移除**；`Md3ThemeMode` / `Md3SchemeId` / `Md3SchemeEntry` 本期未改名（下一轮处理）。
- version：`kit/oh-package.json5` 与 `kit/BuildProfile.ets` 的 `HAR_VERSION` 由 `0.3.0` → `0.4.0`；tokens 未改，
  `tokens.hash` 不动。

### Changed

- 文档同步：`README.md`（示例代码 + 类型名说明 + 组件表）、`ATOMIC.md` 组件表、`HARMONY.md`、
  `.github/ISSUE_TEMPLATE/bug_report.yml` 的组件名统一为 `Kit*`；`docs/arkui-kit-spec.md` §4 组件表只用中文名与
  `props` 记法，无契约名需要改。
- 纯机械改名，无行为/视觉变更；四道门禁 + `scripts/build.sh` 全绿，真机 5 页起页由用户自测。

## [0.3.0] - 2026-12-04

### Added
- **风格维度（style）**：`AppTheme.setStyle(id)` 写 `AppStorage('md3.style')` 并复用 `md3.revision` bump；
  `AppTheme.style` / `AppTheme.styleIds` 只读面；`KitTheme` 新增 `@Prop style: KitStyleId = 'md3'`
  （`@Watch('onStyleChange')`，与 `mode` / `scheme` 共用同一条 animateTo 过渡路径，首帧无动画对齐）。
  `style` / `scheme` / `mode` 三者正交：**色板只在 `style='md3'` 下有效**（其它风格 `schemeId` 回 `default`）。
- **token 目录化**：token 真源迁到 `kit/src/main/ets/tokens/styles/md3.tokens.json`，新增风格索引
  `kit/src/main/ets/tokens/styles.index.json`（`{"default":"md3","styles":["md3"]}`）；`tokens.hash` 改为每风格一条条目。
- **scrim / state token**：新增 `state` 段（`disabled 0.5` / `disabledContent 0.6` / `pressed 0.88` /
  `scrimSheet 0.32` / `scrimDialog 0.4`），对外经 `AppTheme.state.*` 消费。语义：MD3 的 bottom sheet / dialog
  遮罩不透明度不再是组件内字面量，`BottomSheet.ets` 的 `opacity(0.32)` 与 `Dialog.ets` 的 `opacity(0.4)` 改为取 token
  （数值不变，视觉零变更）；同时清掉 Button / Card / ListItem / EmptyState / SearchField / SegmentedControl / TopBar
  的禁用/按压态透明度字面量，满足 spec §8.3 K4。
- **类型中性化**：对外类型改为 `Kit*`（`KitColorScheme` / `KitRadius` / `KitSpacing` / `KitTypography` /
  `KitTypeScale` / `KitShadow` / `KitElevation` / `KitMotion` / `KitCurves` / `KitMaterialTokens` / `KitState` /
  `KitStyleId` / `KitSchemeId`），`Md3*` 全部保留为 `@deprecated` 类型别名（组件名与 token 键名本轮不动）。

### Changed
- `scripts/check-kit-tokens.mjs` 改为**按 `styles.index.json` 逐风格校验**：索引可解析、styles 非空无重复、
  `default ∈ styles`；每个风格 token 文件存在且 `name`/`style` 与索引 id 一致；`tokens.hash` 每风格恰好一条且 sha256 相符、
  无索引之外的孤儿条目。
- `scripts/gen-schemes.mjs` 的输入改为「索引里 `default` 风格那张 token 表」；`schemes.default ↔ color` 逐键相等的
  `--check` 断言与 `error/scrim/shadow/transparent` 四套一致断言**保持不变**，仍在 `scripts/build.sh` 里跑。
- `kit/oh-package.json5` version `0.2.0` → `0.3.0`（token 真源结构变更，门禁要求 bump）。

### Notes
- **breaking**：token 文件路径变化（`tokens/md3.tokens.json` → `tokens/styles/md3.tokens.json`），消费方若直接读该路径需同步；
  经 `AppTheme` 消费的 API 全部向后兼容（`Md3*` 类型名仍可用）。
- **设备视觉待用户自测**：light/dark × 四套色板的切换视觉无回归需在真机/模拟器上过一眼（本仓 CI 不构建）。

## [0.2.0] - 2026-12-04

### Added
- **四套静态色板**（MD3 风格自带的颜色，与明暗正交）：`default`（M3 baseline 紫）/ `green` / `blue` / `orange`。
  风格与色板是两件事：MD3 是唯一实现的风格，这里只增加同一风格下的色板，不引入第二种风格。
  - `kit/src/main/ets/tokens/md3.tokens.json` 新增 `schemes` 段：每套含 `seed` + `seedSource` + `light`/`dark`，
    每张表 50 个键（48 语义色 + scrim/shadow/transparent 扩展）。
  - `scripts/gen-schemes.mjs`：离线用官方 `@material/material-color-utilities@0.4.0` 预生成，**不做运行时 seed 派生**；
    `--check` 模式校验 tokens ↔ AppTheme 生成块不漂移，已进 `scripts/build.sh` 门禁。
  - `AppTheme`：`export type Md3SchemeId = 'default'|'green'|'blue'|'orange'`、`setScheme(id)`
    （写 AppStorage `md3.scheme` 并 bump `md3.revision`）、`schemeId`、`schemeIds`；
    `static get color()` 改为按 `(scheme × mode)` 查 `SCHEMES` 表。
  - `KitTheme`：新增 `@Prop scheme: Md3SchemeId = 'default'` + `@Watch('onSchemeChange')` 下发 `AppTheme.setScheme`，
    与 `mode` 共用同一条 animateTo 过渡路径（减少动效时 duration 归 0）。
  - `Index.ets`：具名导出 `Md3SchemeId`、`Md3SchemeEntry`。

### Changed
- `AppTheme.color` 由固定 `LIGHT`/`DARK` 常量改为查生成块 `SCHEMES`（构建期编译进代码，tokens 不随包发布）；
  `schemes.default` 逐键等于原 `color.light`/`color.dark`，`--check` 断言二者相等，视觉零变更。
- `kit/oh-package.json5` version `0.1.0` → `0.2.0`（token 真源变更，门禁要求 bump）。

### Notes
- **单一真源**：`color.light`/`color.dark` 保留为 `default` 色板的兼容视图（权威值），`schemes` 是
  AppTheme 的查表真源；`schemes.default` 由 `color` 复制而来，二者逐键相等由 `--check` 断言。
- **seed 出处**（seed 只决定色相，chroma 由 `scripts/gen-schemes.mjs` 的规则固定）：
  `default` = M3 baseline `#6750A4`（本仓 `color.light.primary`，androidx Compose `ColorLightTokens.Primary`）；
  `green`/`blue`/`orange` = Google 官方 Material 调色板 `$green-700 #388E3C` / `$blue-700 #1976D2` /
  `$orange-700 #F57C00`（material-components-web `packages/mdc-theme/_color-palette.scss`）。
  官方没有「M3 多套色板 seed 表」这类文档，因此没有编造出处，只取官方已发布的调色板色相。
- **生成算法与 baseline 的差异**（写在 `scripts/gen-schemes.mjs` 头注释）：角色 → tone 映射取 material-web
  v0.192 的 `_md-sys-color`；MCU 与 androidx baseline 存在 1 单位取整差（如 `#EADDFF` vs `#E9DDFF`）
  与 error 色相差异，因此 `default` 不参与生成、`error` 四角色四套共用 default（M3 的 error 与 seed 无关）。
- 未 commit、未 push、未装机。
