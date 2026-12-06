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

## 4. M3 Expressive 波浪与 gap（2026-12-06 取证，androidx-main 直读原文）

三条 raw 直读 **200**（文件头 `// VERSION: 41.1.19`），URL 与抓取日期：

- https://raw.githubusercontent.com/androidx/androidx/androidx-main/compose/material3/material3/src/commonMain/kotlin/androidx/compose/material3/tokens/LinearProgressIndicatorTokens.kt
- https://raw.githubusercontent.com/androidx/androidx/androidx-main/compose/material3/material3/src/commonMain/kotlin/androidx/compose/material3/tokens/CircularProgressIndicatorTokens.kt
- https://raw.githubusercontent.com/androidx/androidx/androidx-main/compose/material3/material3/src/commonMain/kotlin/androidx/compose/material3/WavyProgressIndicator.kt

| 常量 | 值 | 出处 |
|---|---|---|
| 线性 `ActiveWaveAmplitude` | **3dp** | LinearProgressIndicatorTokens.kt |
| 线性 `ActiveWaveWavelength`（确定档） | **40dp** | 同上 |
| 线性 `IndeterminateActiveWaveWavelength`（不确定档） | **20dp** | 同上 |
| 线性 `LargeHeight`（= 波浪容器高） | **10dp** | 同上（= 轨道 4dp + 上下各 3dp 振幅） |
| 线性/环形 `TrackActiveSpace`（= gap 默认值） | **4dp** | 同上 + MeasurementTokens.kt 的 `Space50` = 4.0.dp |
| 环形 `Size` / `LargeSize` | **40dp / 48dp** | CircularProgressIndicatorTokens.kt |
| 环形 `ActiveWaveAmplitude` / `ActiveWaveWavelength` | **1.6dp / 15dp** | 同上 |

`WavyProgressIndicatorDefaults`（WavyProgressIndicator.kt）：`LinearDeterminateWavelength` = 40dp（:459）、
`LinearIndeterminateWavelength` = 20dp（:462）、`LinearContainerHeight` = LargeHeight 10dp（:466）、
`LinearContainerWidth` = 240dp（:469）、`CircularContainerSize` = LargeSize 48dp（:475）、`CircularWavelength` = 15dp（:478）、
`LinearIndicatorTrackGapSize` / `CircularIndicatorTrackGapSize` = TrackActiveSpace（:484 / :490）。
振幅是**分量**不是 dp：`indicatorAmplitude` 在 `progress <= 0.1f || progress >= 0.95f` 时返回 0，否则 1（:493-500），
即「接近 0% 与 100% 时波浪收平」是官方行为。`waveSpeed` 缺省 = `wavelength`（1 波长/秒，:130 / :203）。

**gap 是官方参数，不是本仓发明**：四档（线性确定 / 线性不确定 / 环形确定 / 环形不确定）都带
`gapSize: Dp = ProgressIndicatorDefaults.{Linear,Circular}IndicatorTrackGapSize`（ProgressIndicator.kt:145 / :252 / :524 / :626），
默认 4dp；确定档绘制次序是「指示条 0→progress，轨道从 progress + min(progress, gapFraction) 画到 1，停止点落轨道末端」（:167-178）。

本仓处置（#200）：线性两档按上表落（振幅/波长/容器高/gap 全进 `tokens` 的 `progress` 组）；**环形波浪与环形 gap 不做**——
环形仍用官方 `Progress(Ring)` 载体，它的 `RingStyleOptions` 只有 strokeWidth / shadow / status / enableSmoothEffect
（SDK `progress.d.ts:370` 起），没有 gap 与波浪入口；要做就得把整环改成自绘正弦弧，与「官方组件优先」取向冲突。
环径仍钉 v0_192 的 **48vp**（见 §3），不跟现行 40dp。
