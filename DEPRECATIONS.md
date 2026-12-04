# DEPRECATIONS —— 已废弃项登记

> 这份清单不是备忘，而是**第 14 道门禁的输入**：`node scripts/check-release.mjs` 会把「源码里的 `@deprecated` 条数」与「下面「登记」小节里的表格行数」对上，并逐条校验符号、文件、计划移除版本、状态与 issue。
> 源码加了一个 `@deprecated` 而这里没登记 → 红；源码移除了废弃项而这里还挂着 → 红（stale）；状态与计划版本矛盾 → 红。
> **只在一边动手是不行的**，两边的改动必须落在同一次提交里。

## 1. 规则

表格列固定 5 列，顺序不能变：

| 列 | 含义 |
|---|---|
| 符号 | 被废弃的导出名（如 `Md3Radius`；门禁会剥掉反引号再比） |
| 文件 | 仓内相对路径——声明该符号的 `.ets` |
| 计划移除 | semver（如 `0.14.0`）或 `TBD`（还没定） |
| 状态 | `planned`（未到期）/ `overdue`（计划版本已过、按裁决保留）/ `deferred`（已裁决长期保留） |
| issue | `#N` 或 `TBD`；`overdue` / `deferred` 必须给真实 issue |

1. **新增 `@deprecated`**：同一次提交里在这里加一行，状态取 `planned`，计划移除给个明确版本（不会很快移除就 `TBD`）。
2. **移除废弃项**：删源码标注与删这里那一行，必须在同一次提交里（只删一边就是 stale 红）。
3. **过了计划移除版本还没移除**：状态改 `overdue` 并绑一个裁决 issue；不许悄悄把版本改晚来「续期」——续期必须在 issue 里写理由。
4. 只登记**对外契约**的废弃项（`export` 的 type / interface / const / class / enum / function）。实现细节的废弃不进这里。

## 2. 已废弃项登记

| 符号 | 文件 | 计划移除 | 状态 | issue |
|---|---|---|---|---|
| `Md3ColorScheme` | `kit/src/main/ets/theme/AppTheme.ets` | 0.5.0 | overdue | #64 |
| `Md3Radius` | `kit/src/main/ets/theme/AppTheme.ets` | 0.5.0 | overdue | #64 |
| `Md3Spacing` | `kit/src/main/ets/theme/AppTheme.ets` | 0.5.0 | overdue | #64 |
| `Md3TypeScale` | `kit/src/main/ets/theme/AppTheme.ets` | 0.5.0 | overdue | #64 |
| `Md3Typography` | `kit/src/main/ets/theme/AppTheme.ets` | 0.5.0 | overdue | #64 |
| `Md3Shadow` | `kit/src/main/ets/theme/AppTheme.ets` | 0.5.0 | overdue | #64 |
| `Md3Elevation` | `kit/src/main/ets/theme/AppTheme.ets` | 0.5.0 | overdue | #64 |
| `Md3Curves` | `kit/src/main/ets/theme/AppTheme.ets` | 0.5.0 | overdue | #64 |
| `Md3MaterialTokens` | `kit/src/main/ets/theme/AppTheme.ets` | 0.5.0 | overdue | #64 |
| `Md3Motion` | `kit/src/main/ets/theme/AppTheme.ets` | 0.5.0 | overdue | #64 |

## 3. 待决策项（本审计发现，如实登记，不擅自处理）

**10 个 `Md3*` 类型别名全部超期。** 它们的 JSDoc 一致写着「仅为兼容旧代码，**v0.5.0 起移除**」（`kit/Index.ets` 的注释也是同一口径），而当前包版本已经是 **0.13.0** —— 计划移除版本落后了 8 个 minor。

- **现状**：`kit/src/main/ets/theme/AppTheme.ets` 里 10 处 `@deprecated`，对应 10 个 `export type Md3* = Kit*;` 纯别名（无运行时成本，无行为差异）。
- **为什么不擅自删**：删别名是**破坏性变更**（用旧名的消费方会编译不过），0.x 阶段该走 minor + CHANGELOG 登记 + 明确通知，属裁决项而不是顺手清理。本笔只做门禁与登记，不删任何符号。
- **门禁怎么对待它**：状态写 `overdue` 时门禁**默认只打印 warning 不红**（避免用历史欠账卡主干）；`--strict` 下转 FAIL（`overdue=10`）。等裁决落地后按结论改状态或整体删除，条目一旦删除，ceiling 自然下降。
- **裁决要回答的两件事**：① 这批别名在 0.x 里到底还留不留（留到 1.0 一并清理，还是下一个 minor 就删）；② 若继续留，把 `计划移除` 改成哪个版本并说明理由（改版本 = 续期，必须留痕在这个 issue 里）。

## 4. 与门禁的关系

`scripts/check-release.mjs` 是第 14 道门禁（本地入口：`bash scripts/build.sh` 的「1/4 门禁」段；CI：`.github/workflows/ci.yml` 的 `gate 14/15`）。它的另外三条判据（版本串对齐 / semver 单调不降 / docs/api 版本标注）与这份清单无关但同属发布治理，口径见 `docs/ci.md`。
