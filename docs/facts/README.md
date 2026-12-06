# 事实页索引（docs/facts/）

> 事实页只装**上游规定的值**：页首锚定版本后，值不会自己变。本仓现状（组件清单、依赖层序、token 档数）**不入库**，
> 一律用 `node scripts/facts-report.mjs --json` 现算；判定标准见 `CONTRIBUTING.md` 的「事实分层」。

每页页首必须有三个字段：`upstream:`（版本锚）、`source_url:`（官方取证件）、`fetched:`（取证日期）。
`docs/facts/md3-upstream-*.md` 的 `upstream:` 与 token 真源 `packages/md3/kit/src/main/ets/tokens/styles/md3.tokens.json`
的 `upstreamVersion` 由 `scripts/check-facts-version.mjs` 比对，不一致即红（防止上游升级后旧页静默过期）。

| 页面 | upstream | 取证日期 | 一句话 |
|---|---|---|---|
| `docs/facts/md3-upstream-v0_192.md` | material-web@v0_192 | 2026-12-04 | MD3 官方 token 值：49 色角色 / 15 typescale（含 tracking 与 weight）/ 12 shape / 6 elevation 与阴影几何 / 16 duration + 10 easing / 4 state layer + disabled 两档 |
| `docs/facts/harmony-immersive-constraints.md` | harmonyos-next@api26 | 2026-12-04 | 沉浸光感：生效区域三类、Tabs 三条件、metadata 仅 entry、Button 仅组件级、level 与低算力退化 |
| `docs/facts/md3-button-elevation-and-outline.md` | material-web@2.5.0 | 2026-12-05 | 按钮五变体 elevation 档位（filled·tonal 0/1/0/0/0、elevated 1/2/1/1/0、outlined·text 无）、描边与状态层层序、`.shadow()`+`.clip(true)` 不裁自身阴影 |
| `docs/facts/harmony-next-upstream.md` | harmonyos-design-guides@2026-12 | 2026-12-04 | 鸿蒙 NEXT 上游取值：50 项语义色全表、圆角/字阶/间距/动效官方值、官方值→MD3 角色映射、存疑登记 |
| `docs/facts/token-capability-fields.md` | material-web@v0_192 | 2026-12-05 | 五组能力字段（fontFamily / spring easing / state 叠色 / divider）的语义与 md3 中性默认值 |
| `docs/facts/md3-progress-indicator.md` | material-web@v0_192 | 2026-12-05 | 进度指示器组件级 token（linear/circular）真的存在（非 404）、停止点与 gap 只在 Compose、v0_192 环 48px vs 现行 Compose 40dp |

## 怎么加一页

1. 只写**上游值**，不写「本仓当前有几个组件」这类会随提交漂移的内容；
2. 页首写 `upstream:` / `source_url:` / `fetched:`，正文每个数值带出处文件名；
3. 在本表补一行；
4. 如果这页锚的是 MD3 上游版本，同一次提交里把 token 真源的 `upstreamVersion` 与 `shared/tokens.hash` 一起改（门禁会查）。