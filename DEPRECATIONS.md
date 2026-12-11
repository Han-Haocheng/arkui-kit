# DEPRECATIONS —— 已废弃项登记

> 这份清单不是备忘，而是**第 14 道门禁的输入**：`node scripts/check-release.mjs` 会把「源码里的 `@deprecated` 条数」与「下面「登记」小节里的表格行数」对上，并逐条校验符号、文件、计划移除版本、状态与 issue。
> 源码加了一个 `@deprecated` 而这里没登记 → 红；源码移除了废弃项而这里还挂着 → 红（stale）；状态与计划版本矛盾 → 红。
> **只在一边动手是不行的**，两边的改动必须落在同一次提交里。

## 1. 规则

表格列固定 5 列，顺序不能变：

| 列 | 含义 |
|---|---|
| 符号 | 被废弃的导出名（如 `KitRadius`；门禁会剥掉反引号再比） |
| 文件 | 仓内相对路径——声明该符号的 `.ets` |
| 计划移除 | semver（如 `0.15.0`）或 `TBD`（还没定） |
| 状态 | `planned`（未到期）/ `overdue`（计划版本已过、按裁决保留）/ `deferred`（已裁决长期保留） |
| issue | `#N` 或 `TBD`；`overdue` / `deferred` 必须给真实 issue |

1. **新增 `@deprecated`**：同一次提交里在这里加一行，状态取 `planned`，计划移除给个明确版本（不会很快移除就 `TBD`）。
2. **移除废弃项**：删源码标注与删这里那一行，必须在同一次提交里（只删一边就是 stale 红）。
3. **过了计划移除版本还没移除**：状态改 `overdue` 并绑一个裁决 issue；不许悄悄把版本改晚来「续期」——续期必须在 issue 里写理由。
4. 只登记**对外契约**的废弃项（`export` 的 type / interface / const / class / enum / function）。实现细节的废弃不进这里。

## 2. 已废弃项登记

| 符号 | 文件 | 计划移除 | 状态 | issue |
|---|---|---|---|---|
| `KitThemeShell` | `packages/kit/kit/src/main/ets/runtime/KitThemeShell.ets` | 0.21.0 | overdue | #209 |

**当前 1 条（`overdue`）。** `KitThemeShell` 的计划移除版本 0.21.0 **已到期而未移除**：按 §1 规则 3 改记 `overdue` 并继续绑 #209（移除属对外契约变更，要先有裁决，不在版本笔里顺手删）。0.19.0（issue #182）登记的两条已在 **0.20.0** 移除 0.19.0（issue #182）登记的两条已在 **0.20.0** 移除（S6b-4b / #220）：两包退化为数据包后，`Md3ThemeMode` 过渡别名与两包导出的 `KitStyleId` 都不再有对外契约意义，源码 `@deprecated` 与登记行同笔清；第 14 道读数为 `deprecated=0 registered=0 overdue=0`。风格 id 的单一真源仍是 `@arkui-kit/core` 的 `kit.style`（包内同名类型已改为不导出的私有类型）。

## 3. 已移除记录

已删除的对外契约废弃项（不参与门禁计数，仅留档）。原 10 条 `overdue` 绑的是 issue #64（已 CLOSED，第 14 道门禁落地时留下的是「待决策」欠账）；裁决与移除由 issue #71 承接。

| 符号 | 原文件 | 移除版本 | 裁决 issue | 替代 |
|---|---|---|---|---|
| `Md3ColorScheme` | `kit/src/main/ets/theme/AppTheme.ets` | 0.15.0 | #71 | `KitColorScheme` |
| `Md3Radius` | `kit/src/main/ets/theme/AppTheme.ets` | 0.15.0 | #71 | `KitRadius` |
| `Md3Spacing` | `kit/src/main/ets/theme/AppTheme.ets` | 0.15.0 | #71 | `KitSpacing` |
| `Md3TypeScale` | `kit/src/main/ets/theme/AppTheme.ets` | 0.15.0 | #71 | `KitTypeScale` |
| `Md3Typography` | `kit/src/main/ets/theme/AppTheme.ets` | 0.15.0 | #71 | `KitTypography` |
| `Md3Shadow` | `kit/src/main/ets/theme/AppTheme.ets` | 0.15.0 | #71 | `KitShadow` |
| `Md3Elevation` | `kit/src/main/ets/theme/AppTheme.ets` | 0.15.0 | #71 | `KitElevation` |
| `Md3Curves` | `kit/src/main/ets/theme/AppTheme.ets` | 0.15.0 | #71 | `KitCurves` |
| `Md3MaterialTokens` | `kit/src/main/ets/theme/AppTheme.ets` | 0.15.0 | #71 | `KitMaterialTokens` |
| `Md3Motion` | `kit/src/main/ets/theme/AppTheme.ets` | 0.15.0 | #71 | `KitMotion` |
| `KitEmptyState` | `kit/src/main/ets/molecules/EmptyState.ets` | 0.17.0 | #118 | —（M3 无此组件；空态由页面用 `KitText` + `KitButton` 组合） |

**为什么删而不是续期**：10 个里 7 个全库零引用（`Md3Radius` / `Md3Spacing` / `Md3Typography` / `Md3Elevation` / `Md3Curves` / `Md3MaterialTokens` / `Md3Motion`），只剩 `Md3ColorScheme`（39 文件 / 82 处）、`Md3TypeScale`（1 / 2）、`Md3Shadow`（1 / 4）真在用——而这批废弃名当前的最大消费方就是库自己（组件的 `private colors()`），留着等于让废弃永动机自转。包尚未发布 ohpm，只解除外部契约风险，不减免这批库内改名；0.x 阶段按「破坏性 → minor + CHANGELOG `### Breaking`」处理。

**0.15.0 当时保留的三个**：`Md3SchemeId` / `Md3ThemeMode` / `Md3SchemeEntry` 都是真类型定义（不是 `export type X = Y`），故不在删除范围、也不进废弃登记。其中 `Md3ThemeMode` 已随 #182 降为 `KitThemeMode` 的**类型别名**并登记（见 §2）；`Md3SchemeId` / `Md3SchemeEntry` 仍是真类型定义，未废弃。

## 4. 与门禁的关系

`scripts/check-release.mjs` 是第 14 道门禁（本地入口：`bash scripts/build.sh` 的「1/5 门禁」段；CI：`.github/workflows/ci.yml` 的 `gate 14/15`）。它的另外三条判据（版本串对齐 / semver 单调不降 / docs/api 版本标注）与这份清单无关但同属发布治理，口径见 `docs/ci.md`。

`overdue` / `deferred` 条目、CHANGELOG 里重复的 `## [Unreleased]` 标题与发布标题逆序默认只记 `warn`（`--strict` 转 FAIL）。0.15.0 之后已无 `overdue` 条目；#76 修掉 CHANGELOG 的重复 `[Unreleased]` 与发布标题逆序后，本仓默认与 `--strict` 都是 `fail=0 warn=0`，`warn` 档只在有新引入的欠账时才变红。
