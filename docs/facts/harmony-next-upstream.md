---
upstream: harmonyos-design-guides@2026-12
source_url: https://developer.huawei.com/consumer/cn/doc/design-guides/color-0000001776857164
fetched: 2026-12-04
---

# harmony-next 上游取值（鸿蒙 NEXT 风格，issue #16）

截至本次提交（2026-12-04）的实测/取证记录。上游是华为官方 design-guides 与 OpenViking 镜像
（`viking://resources/huawei/ux-design/*`），**不含第三方博客或 AI 总结**。每项都标「官方值」或「官方未定义」。

## 1 颜色（官方 50 项语义色全表）

出处：《系统基础与语义 Token 全量表》（`color-0000001776857164` 的 26 个分页），ARGB 逐项抄录。

| token | Light | Dark |
|---|---|---|
| brand | #FF0A59F7 | #FF317AF7 |
| warning | #FFE84026 | #FFD94838 |
| alert | #FFED6F21 | #FFDB6B42 |
| confirm | #FF64BB5C | #FF5BA854 |
| font_primary | #E5000000 | #E5FFFFFF |
| font_secondary | #99000000 | #99FFFFFF |
| font_tertiary | #66000000 | #66FFFFFF |
| font_fourth | #33000000 | #33FFFFFF |
| font_on_primary | #FFFFFFFF | #FFFFFFFF |
| icon_primary | #E5000000 | #E5FFFFFF |
| icon_secondary | #99000000 | #99FFFFFF |
| icon_emphasize | #FF0A59F7 | #FF317AF7 |
| background_primary | #FFFFFFFF | #FFE5E5E5（**存疑**，见 §4） |
| background_secondary | #FFF1F3F5 | #FF191A1C |
| background_tertiary | #FFE5E5EA | #FF202224 |
| background_fourth | #FFD1D1D6 | #FF2E3033 |
| background_emphasize | #FF0A59F7 | #FF317AF7 |
| comp_divider | #33000000 | #33FFFFFF |
| comp_common_contrary | #FFFFFFFF | #FF000000 |
| comp_background_focus | #FFF1F3F5 | #FF000000 |
| interactive_hover | #0C000000 | #0CFFFFFF |
| interactive_pressed | #19000000 | #19FFFFFF |
| interactive_focus / active | #FF0A59F7 | #FF317AF7 |

其余（`font_emphasize`、`font_on_secondary/tertiary/fourth`、`icon_tertiary/fourth`、`icon_sub_emphasize`、
`icon_on_*`、`comp_foreground_primary`、`comp_background_primary/_contrary/_gray/_secondary/_tertiary/_neutral`、
`comp_emphasize_secondary/tertiary`、`comp_focused_*`、`interactive_select/click`）同在全量表内，取值见
`scripts/gen-harmony-next-tokens.mjs` 的 OFFICIAL 段。

## 2 非颜色组（官方值）

| 组 | 官方值 | 出处 |
|---|---|---|
| 圆角 | 4 / 8 / 16 / 20 / 32 vp（12、24 无官方档） | `corner-radius-parameter-0000002556468705` |
| 字阶 | Display 56/48/38 Light；Title 30/24/20 Bold；Subtitle 18/16/14 Medium；Body 16/14/12；Caption 12/10 Medium | `typography-0000002622688363` |
| 行高 / 字距 | **官方未定义 → 无法判定** | 同上 |
| 间距 | 4/8 vp 网格；系统 `Padding_levelN ≈ 2N vp`；屏幕边距 手机 16/36/28、平板 32/36/28、PC 40、穿戴 26/20/20 | `interval-parameter-0000002562577161` |
| 阴影 | **无公开 shadow 数值**；Z 轴用沉浸光感 5 档材质（ULTRA_THIN…ULTRA_THICK）+ 1px 分割线 + 背景分层 | `immersivelight-0000002612101053` |
| 动效 | 标准 `cubic-bezier(0.40,0,0.20,1.00)`、减速 `(0,0,0.40,1.00)`；时长 100/150/200/300/350 ms；弹性 spring Response 0.555 / DampingFraction 0.53（加速曲线值无法判定） | `animation-attributes-0000001797117229` |

## 3 官方值 → MD3 角色映射（本仓口径）

| MD3 角色 | 官方 token |
|---|---|
| `primary` / `surfaceTint` | `brand` |
| `background` / `surface` | `background_primary` |
| `onSurface` / `onBackground` | `font_primary` |
| `onSurfaceVariant` | `font_secondary` |
| `outline` | `font_tertiary` |
| `outlineVariant` | `comp_divider` |
| `surfaceVariant` / `surfaceContainerHigh` | `background_tertiary` |
| `surfaceContainer` / `surfaceContainerLow` / `surfaceDim` | `background_secondary` |
| `surfaceContainerHighest` / `surfaceBright`（暗） | `background_fourth` |
| `error` / `onError` | `warning` / `font_on_primary` |
| `tertiary` / `onTertiary` | `confirm` / `font_on_primary` |

未覆盖的角色（`primaryContainer`、`inversePrimary`、`secondary*`、`*Fixed`、`inverseSurface` 等）由品牌种子
经 MCU 的 tone 映射派生——**它们是派生值不是官方值**，不要当成官方语义色引用。

## 4 存疑与「无法判定」登记

- **`background_primary` 暗色**：全量表 Dark 列写 `#E5E5E5`（浅灰），与同体系「暗色背景为黑」的正文以及
  `comp_background_focus`(dark)=`#000000`、`comp_common_contrary`(dark)=`#000000` 矛盾。本仓暗色取 `#000000`，
  并在 `shared/theme/harmony/harmony.tokens.json` 里逐项可查；若上游后续修订，以新版全量表为准。
- **行高 / 字距**：官方未定义，本仓按 1.15–1.4 档给出（非权威）。
- **加速曲线 / 弹性数值**：官方只看得到标准与减速两条 cubic-bezier；ElasticSpring（Response 0.555 / DampingFraction 0.53）装不进 cubic-bezier 字符串，`#47` 起 `motion.easing` 允许 `{ spring }` 对象承接（见 `docs/facts/token-capability-fields.md`）。
- **聚焦态透明度**：官方 `interactive_focus` 是品牌色实色而非 alpha，本仓取 pressed 同档 0.098（非权威）。

## 5 「token 表达不了」的五项与 #47 之后的字段化现状

1. 模糊材质（沉浸光感 5 档）：**仍不进 token**，走全局 `AppMaterial`（组件目录 blur 引用 0 处，换 token 不产生模糊）；
2. 弹性曲线：`#47` 起 `motion.easing.<name>` 允许 `{ spring: { response, dampingFraction } }`（官方 Elastic 0.555 / 0.53），取用走 `AppTheme.easing(name)`；
3. 字体族：`#47` 起 `typography.<role>.fontFamily` 已进 schema（两套暂为空串，见 `docs/facts/token-capability-fields.md`）；
4. 阴影 → 材质分层：`#47` 起 `elevation.levelN.divider` 承载 1vp 分割线，材质本身仍走 `AppMaterial`；
5. 状态层 alpha 合成：`#47` 起 `state.overlayMode`（`opacity`/`alpha`）+ `state.<role>Color` 表达，叠色取 `interactive_hover #0C000000` / `interactive_pressed #19000000`。

## 6 怎么复核（命令 + 期望）

```bash
node scripts/gen-harmony-next-tokens.mjs --dry-run   # 打印将写入 AppTheme 的镜像块
node scripts/check-kit-tokens.mjs                  # 期望 PASS styles=[md3,harmony-next]
node scripts/gen-schemes.mjs --check               # 期望 PASS（只吃 default 风格，跳过无 schemes 的风格）
node scripts/facts-report.mjs --json               # 期望 styles 含两套、token[harmony-next].schemes = 0
git diff --stat main -- packages/md3/kit/src/main/ets/atoms packages/md3/kit/src/main/ets/molecules packages/md3/kit/src/main/ets/organisms  # 期望空
```
