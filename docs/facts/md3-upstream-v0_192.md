---
upstream: material-web@v0_192
source_url: https://github.com/material-components/material-web/tree/main/tokens/versions/v0_192
fetched: 2026-12-04
---

# MD3 官方 token 值（material-web v0_192）

取证件：`tokens/versions/v0_192/` 下各 `_md-sys-*.scss` 的文件头都写着 `// Design system version: v0.192`；
本页数字全部由这些文件逐个抄出，未使用第三方博客或 AI 总结。上游升级时本页 `upstream:` 与 token 真源
`packages/md3/kit/src/main/ets/tokens/styles/md3.tokens.json` 的 `upstreamVersion` 由 `scripts/check-facts-version.mjs` 比对，不一致即红。

## 1. 色角色（49 个）

官方 `_md-sys-color.scss` 的 `values-light` / `values-dark` 各 49 个键，值全部是对 `_md-ref-palette` 的引用；下表已解析成十六进制。
`transparent` 不在官方 49 角色里，是本仓的扩展；`scrim` / `shadow` 两端都是 `#000`。

| 角色 | light | dark |
|---|---|---|
| background | #fef7ff | #141218 |
| error | #b3261e | #f2b8b5 |
| error-container | #f9dedc | #8c1d18 |
| inverse-on-surface | #f5eff7 | #322f35 |
| inverse-primary | #d0bcff | #6750a4 |
| inverse-surface | #322f35 | #e6e0e9 |
| on-background | #1d1b20 | #e6e0e9 |
| on-error | #fff | #601410 |
| on-error-container | #410e0b | #f9dedc |
| on-primary | #fff | #381e72 |
| on-primary-container | #21005d | #eaddff |
| on-primary-fixed | #21005d | #21005d |
| on-primary-fixed-variant | #4f378b | #4f378b |
| on-secondary | #fff | #332d41 |
| on-secondary-container | #1d192b | #e8def8 |
| on-secondary-fixed | #1d192b | #1d192b |
| on-secondary-fixed-variant | #4a4458 | #4a4458 |
| on-surface | #1d1b20 | #e6e0e9 |
| on-surface-variant | #49454f | #cac4d0 |
| on-tertiary | #fff | #492532 |
| on-tertiary-container | #31111d | #ffd8e4 |
| on-tertiary-fixed | #31111d | #31111d |
| on-tertiary-fixed-variant | #633b48 | #633b48 |
| outline | #79747e | #938f99 |
| outline-variant | #cac4d0 | #49454f |
| primary | #6750a4 | #d0bcff |
| primary-container | #eaddff | #4f378b |
| primary-fixed | #eaddff | #eaddff |
| primary-fixed-dim | #d0bcff | #d0bcff |
| scrim | #000 | #000 |
| secondary | #625b71 | #ccc2dc |
| secondary-container | #e8def8 | #4a4458 |
| secondary-fixed | #e8def8 | #e8def8 |
| secondary-fixed-dim | #ccc2dc | #ccc2dc |
| shadow | #000 | #000 |
| surface | #fef7ff | #141218 |
| surface-bright | #fef7ff | #3b383e |
| surface-container | #f3edf7 | #211f26 |
| surface-container-high | #ece6f0 | #2b2930 |
| surface-container-highest | #e6e0e9 | #36343b |
| surface-container-low | #f7f2fa | #1d1b20 |
| surface-container-lowest | #fff | #0f0d13 |
| surface-dim | #ded8e1 | #141218 |
| surface-tint | #6750a4 | #d0bcff |
| surface-variant | #e7e0ec | #49454f |
| tertiary | #7d5260 | #efb8c8 |
| tertiary-container | #ffd8e4 | #633b48 |
| tertiary-fixed | #ffd8e4 | #ffd8e4 |
| tertiary-fixed-dim | #efb8c8 | #efb8c8 |

## 2. typescale（15 档，含 tracking 与 weight）

官方 unit 是 `rem`（1rem = 16px），下表括号内为换算后的 px；weight 来自 `_md-ref-typeface.scss`：regular 400 / medium 500 / bold 700。
`label-*-weight-prominent` 是 label 三档的加粗变体（700），其余档没有 prominent 变体。

| 角色 | size | line-height | tracking | weight | font |
|---|---|---|---|---|---|
| display-large | 3.5625rem（57px） | 4rem（64px） | -0.015625rem（-0.25px） | weight-regular | w-brand |
| display-medium | 2.8125rem（45px） | 3.25rem（52px） | 0rem（0px） | weight-regular | w-brand |
| display-small | 2.25rem（36px） | 2.75rem（44px） | 0rem（0px） | weight-regular | w-brand |
| headline-large | 2rem（32px） | 2.5rem（40px） | 0rem（0px） | weight-regular | w-brand |
| headline-medium | 1.75rem（28px） | 2.25rem（36px） | 0rem（0px） | weight-regular | w-brand |
| headline-small | 1.5rem（24px） | 2rem（32px） | 0rem（0px） | weight-regular | w-brand |
| title-large | 1.375rem（22px） | 1.75rem（28px） | 0rem（0px） | weight-regular | w-brand |
| title-medium | 1rem（16px） | 1.5rem（24px） | 0.009375rem（0.15px） | weight-medium | w-plain |
| title-small | 0.875rem（14px） | 1.25rem（20px） | 0.00625rem（0.1px） | weight-medium | w-plain |
| body-large | 1rem（16px） | 1.5rem（24px） | 0.03125rem（0.5px） | weight-regular | w-plain |
| body-medium | 0.875rem（14px） | 1.25rem（20px） | 0.015625rem（0.25px） | weight-regular | w-plain |
| body-small | 0.75rem（12px） | 1rem（16px） | 0.025rem（0.4px） | weight-regular | w-plain |
| label-large | 0.875rem（14px） | 1.25rem（20px） | 0.00625rem（0.1px） | weight-medium（prominent 700） | w-plain |
| label-medium | 0.75rem（12px） | 1rem（16px） | 0.03125rem（0.5px） | weight-medium（prominent 700） | w-plain |
| label-small | 0.6875rem（11px） | 1rem（16px） | 0.03125rem（0.5px） | weight-medium（prominent 700） | w-plain |

## 3. shape（12 项）

7 个单角 role + 5 个多角 role（多角是 `corner-none` 与单角值的组合，官方 `_md-sys-shape.scss` 里以四元组给出）。

| role | 值（px，顺序：左上 右上 右下 左下） |
|---|---|
| corner-none | 0px |
| corner-extra-small | 4px |
| corner-extra-small-top | 4 4 0 0 |
| corner-small | 8px |
| corner-medium | 12px |
| corner-large | 16px |
| corner-large-top | 16 16 0 0 |
| corner-large-start | 16 0 0 16 |
| corner-large-end | 0 16 16 0 |
| corner-extra-large | 28px |
| corner-extra-large-top | 28 28 0 0 |
| corner-full | 9999px |

## 4. elevation（6 档 dp + 阴影几何）

dp 档位取自 `_md-sys-elevation.scss`；阴影几何取自组件侧 `elevation/internal/_elevation.scss` 的注释与实现
（key 阴影 `opacity: 0.3` 无 spread，ambient 阴影 `opacity: 0.15` 带 spread，颜色都取 `md-sys-color.shadow`）。

| level | dp | key shadow（0.3） | ambient shadow（0.15） |
|---|---|---|---|
| level0 | 0 | 0px 0px 0px 0px | 0px 0px 0px 0px |
| level1 | 1 | 0px 1px 2px 0px | 0px 1px 3px 1px |
| level2 | 3 | 0px 1px 2px 0px | 0px 2px 6px 2px |
| level3 | 6 | 0px 1px 3px 0px | 0px 4px 8px 3px |
| level4 | 8 | 0px 2px 3px 0px | 0px 6px 10px 4px |
| level5 | 12 | 0px 4px 4px 0px | 0px 8px 12px 6px |

## 5. motion（16 档 duration + 10 条 easing）

| duration | ms |
|---|---|
| short1 | 50 |
| short2 | 100 |
| short3 | 150 |
| short4 | 200 |
| medium1 | 250 |
| medium2 | 300 |
| medium3 | 350 |
| medium4 | 400 |
| long1 | 450 |
| long2 | 500 |
| long3 | 550 |
| long4 | 600 |
| extra-long1 | 700 |
| extra-long2 | 800 |
| extra-long3 | 900 |
| extra-long4 | 1000 |

| easing | cubic-bezier |
|---|---|
| linear | cubic-bezier(0, 0, 1, 1) |
| standard | cubic-bezier(0.2, 0, 0, 1) |
| standard-accelerate | cubic-bezier(0.3, 0, 1, 1) |
| standard-decelerate | cubic-bezier(0, 0, 0, 1) |
| emphasized | cubic-bezier(0.2, 0, 0, 1) |
| emphasized-accelerate | cubic-bezier(0.3, 0, 0.8, 0.15) |
| emphasized-decelerate | cubic-bezier(0.05, 0.7, 0.1, 1) |
| legacy | cubic-bezier(0.4, 0, 0.2, 1) |
| legacy-accelerate | cubic-bezier(0.4, 0, 1, 1) |
| legacy-decelerate | cubic-bezier(0, 0, 0.2, 1) |

## 6. state layer（4 个状态层 + disabled 两档）

状态层在 `_md-sys-state.scss` 里只有 4 个值；disabled **不是** sys-state token，而是组件 token，两档分别作用于容器与内容：
`_md-comp-filled-button.scss` 的 `disabled-container-opacity: 0.12` 与 `disabled-label-text-opacity: 0.38`
（`_md-comp-outlined-button.scss` 用 `disabled-outline-opacity: 0.12`），即容器 12% / 内容 38%。

| 状态 | opacity | 出处 |
|---|---|---|
| hover | 0.08 | `_md-sys-state.scss` `hover-state-layer-opacity` |
| focus | 0.12 | `_md-sys-state.scss` `focus-state-layer-opacity` |
| pressed | 0.12 | `_md-sys-state.scss` `pressed-state-layer-opacity` |
| dragged | 0.16 | `_md-sys-state.scss` `dragged-state-layer-opacity` |
| disabled 容器 | 0.12 | `_md-comp-filled-button.scss` `disabled-container-opacity` |
| disabled 内容 | 0.38 | `_md-comp-filled-button.scss` `disabled-label-text-opacity` |

## 7. 与 #12 对拍结论的关系

本页是**官方值的记录**，不是本仓的符合性结论：本仓当前处于哪个档位、还差哪些档，用 `node scripts/facts-report.mjs --json` 现算，
差异分级见 issue #12 的评论（该 issue 已关闭，结论保留在那里，不回写本页）。
