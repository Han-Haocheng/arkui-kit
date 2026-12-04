# CHANGELOG

版本口径：`tokens.hash` **每个风格一条** sha256 条目（路径 `kit/src/main/ets/tokens/styles/<id>.tokens.json`），
风格清单一律以 `kit/src/main/ets/tokens/styles.index.json` 为准；任一 token 数值变化，必须同时 bump
`kit/oh-package.json5` 的 version 并在此登记（`scripts/check-kit-tokens.mjs` 会拦「token 改了、版本没动」的静默分叉）。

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
