---
upstream: material-web@v0_192
source_url: https://cdn.jsdelivr.net/npm/@material/web@2.5.0/tokens/versions/v0_192/_md-comp-linear-progress-indicator.scss
fetched: 2026-12-05
---

# 进度指示器组件级 token 与「钉哪一版」（linear / circular progress indicator）

本页只装**上游值**与版本差异，不写本仓组件计数这类会漂移的现状。取证件（都是直读原文，不用二手总结）：

- `@material/web@2.5.0` 包内 `tokens/versions/v0_192/_md-comp-linear-progress-indicator.scss`（jsdelivr 直读 **200**，文件头 `// Design system version: v0.192`）
- `@material/web@2.5.0` 包内 `tokens/versions/v0_192/_md-comp-circular-progress-indicator.scss`（同上，**200**）
- Compose Material3 `androidx/compose/material3/tokens/LinearProgressIndicatorTokens.kt`、`CircularProgressIndicatorTokens.kt`、`ProgressIndicator.kt`（`jetbrains/compose-multiplatform-core@jb-main`，raw **200**）

## 1. v0_192（material-web@2.5.0）：组件级 token 确实存在

早前 `docs/arkui-kit-spec.md` §4.18 与 `Progress.ets` 头部记的「该包内进度 token 路径实测 404」是**错述**：两条路径都 200。

| 组件级 token | 值 |
|---|---|
| `md.comp.linear-progress-indicator.track-height` | 4px |
| `md.comp.linear-progress-indicator.track-color` | `surface-container-highest` |
| `md.comp.linear-progress-indicator.active-indicator-height` | 4px |
| `md.comp.linear-progress-indicator.active-indicator-color` | `primary` |
| `md.comp.linear-progress-indicator.track-shape` / `active-indicator-shape` | `corner-none`（0px） |
| `md.comp.linear-progress-indicator.four-color-active-indicator-{one,two,three,four}-color` | primary / primary-container / tertiary / tertiary-container |
| `md.comp.circular-progress-indicator.size` | **48px** |
| `md.comp.circular-progress-indicator.active-indicator-width` | 4px |
| `md.comp.circular-progress-indicator.active-indicator-color` / `shape` | `primary` / `corner-none` |

**v0_192 里没有**「停止点（stop indicator）」与「轨道-指示条间隙（gap）」这两个 token——它们只出现在 Compose 的
token 常量与绘制实现里（见 §2）。所以「停止点：M3 有 / material-web v0_192 无」是上游真实状态，不是本仓漏读。

## 2. 现行 M3（Compose Material3）与 v0_192 的差

| 常量 | 值 | 出处 |
|---|---|---|
| `LinearProgressIndicatorTokens.StopSize` | **4dp** | `LinearProgressIndicatorTokens.kt` |
| `LinearProgressIndicatorTokens.StopTrailingSpace` | 0dp | 同上 |
| `LinearProgressIndicatorTokens.TrackActiveSpace`（= `ProgressIndicatorDefaults.LinearIndicatorTrackGapSize`） | **4dp** | 同上 + `ProgressIndicator.kt` |
| `LinearProgressIndicatorTokens.{Height,TrackThickness,ActiveThickness}` | 4dp | 同上 |
| `CircularProgressIndicatorTokens.Size` | **40dp** | `CircularProgressIndicatorTokens.kt` |
| `CircularProgressIndicatorTokens.{TrackActiveSpace,TrackThickness,ActiveThickness}` | 4dp | 同上 |

确定档的绘制次序（`ProgressIndicator.kt` 的 `LinearProgressIndicator` determinate 分支）：轨道从
`progress + min(progress, gapFraction)` 画到 1、指示条从 0 画到 `progress`、最后 `drawStopIndicator` 落在轨道末端，
即「指示条 | gap | 剩余轨道 | 停止点」；圆头笔画（round cap）时 gap 取 `gapSize + strokeWidth`（默认 4 + 4 = 8dp）。

## 3. 结论：本仓钉 v0_192（环 48vp），不跟随 40dp

- 本仓 token 真源 `packages/md3/kit/src/main/ets/tokens/styles/md3.tokens.json` 的 `upstreamVersion` = `material-web@v0_192`
  （由 `scripts/check-facts-version.mjs` 守），故组件几何按 v0_192 的 **size: 48px** 落 **48vp**。
- 现行 M3 的 **40dp** 是**另一版基线**：改成 40 要先换 `upstreamVersion` 与整表，属**拍板项**（#113 只登记、不改）。
- 停止点与 gap 在 v0_192 无 token，故两者都只能取 Compose 常量（4dp / 4dp）；本仓把停止点按 `spacing.xs`(4vp) 落，
  **不进 `tokens`**（`tokens` 只收 md.sys 系统级档位）。
