# CHANGELOG

版本口径：`tokens.hash` 记录已确认的 `kit/src/main/ets/tokens/md3.tokens.json` 的 sha256；
token 数值一变，必须同时 bump `kit/oh-package.json5` 的 version 并在此登记
（`scripts/check-kit-tokens.mjs` 会拦「token 改了、版本没动」的静默分叉）。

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
