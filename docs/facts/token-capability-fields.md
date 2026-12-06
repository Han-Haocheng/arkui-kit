---
upstream: material-web@v0_192
source_url: https://unpkg.com/@material/web@2.5.0/
fetched: 2026-12-05
---

# 五组能力字段与 md3 中性默认值（issue #47）

本页记**字段语义与取值口径**：issue #47 把 issue #32 裁决里「token 表达不了」的四类差异做成通用 token 字段，
两套风格（`md3` / `harmony-next`）**必须同键集**，`md3` 一侧取中性默认值。字段取值本身在
`packages/md3/kit/src/main/ets/tokens/styles/md3.tokens.json` 与 `shared/theme/harmony/harmony.tokens.json`（鸿蒙主题已拆到仓根独立目录，见 `shared/theme/harmony/README.md`）；
哪些组件已经消费这些字段属**本仓现状**，用 `node scripts/facts-report.mjs --json` 现算，不写在本页。

## 1 字段与默认值

| 字段 | `md3`（中性默认） | `harmony-next` | 语义 |
|---|---|---|---|
| `typography.<role>.fontFamily`（15 档） | `""` | `""` | 空串 = 组件不调用 `fontFamily`，走系统默认字体 |
| `motion.easing.<name>`（10 条） | 原 cubic-bezier 字符串 | `{ spring: { response: 0.555, dampingFraction: 0.53 } }` | 曲线来源；字符串与 spring 两种写法二选一 |
| `state.overlayMode` | `"opacity"` | `"alpha"` | 状态层用「节点透明度」还是「带 alpha 的叠色」 |
| `state.hoverColor` / `focusColor` / `pressedColor` / `draggedColor` | `""` | `#0C000000` / `#0A59F7` / `#19000000` / `#19000000` | 叠色；`overlayMode='opacity'` 时组件不读 |
| `elevation.levelN.divider` | `{ width: 0, color: "outlineVariant" }` | `{ width: 1, color: "outlineVariant" }` | 该档高度的分割线；宽度 0 = 不画 |

`schemaVersion` 仍为 2；两套 token 的键路径集合由 `scripts/check-kit-tokens.mjs` 的键集断言比对
（`motion.easing` 下只比键名，因为值是联合类型：字符串或 spring 对象）。

## 2 五处取值的依据

### 2.1 `typography.<role>.fontFamily`：两套都留空

`md3` 官方没有字体族 token（typescale 只有 size / lineHeight / tracking / weight，v0_192
`_md-sys-typescale.scss`），所以默认 `""`。`harmony-next` 也留空，理由是**鸿蒙系统默认字体已是 HarmonyOS Sans**，
再声明一遍没有收益；换成非内置字族要走 `registerFont` + 字体文件，成本与「系统默认恰好对齐」不匹配，
故本笔（#47）不引入字体文件，字段先落地、取值留待确有字体资产时再填。

### 2.2 `motion.easing.<name>`

- `md3`：10 条曲线逐条对应官方 `_md-sys-motion.scss`（v0_192），值见 `docs/facts/md3-upstream-v0_192.md`，
  token 里原样存 `cubic-bezier(...)` 字符串。
- `harmony-next`：官方动效属性表给 Elastic 弹簧 **Response 0.555 / DampingFraction 0.53**
  （`animation-attributes-0000001797117229`，2026-12-04 取证，见 `docs/facts/harmony-next-upstream.md` §2）。
  这种参数**装不进 cubic-bezier 字符串**，所以按 `{ spring: { response, dampingFraction } }` 存对象；
  `AppTheme.easing(name)` 用 `curves.springMotion(response, dampingFraction)` 还原成 `ICurve`。
  10 条曲线共用同一组弹簧参数——官方只给这一组可判定值，其余加速曲线官方「无法判定」。

### 2.3 `state.overlayMode` 与四档叠色

官方《系统基础与语义 Token 全量表》的交互色（2026-12-04 取证）：

| 官方 token | Light | Dark | 本仓落点 |
|---|---|---|---|
| `interactive_hover` | `#0C000000` | `#0CFFFFFF` | `state.hoverColor`（alpha 0x0C/255 ≈ 0.047，与 `state.hover` 同档） |
| `interactive_pressed` | `#19000000` | `#19FFFFFF` | `state.pressedColor`（0x19/255 ≈ 0.098，与 `state.pressed` 同档） |
| `interactive_focus` / `active` | `#FF0A59F7` | `#FF317AF7` | `state.focusColor`（品牌色实色） |

`md3` 的 state layer 是「节点 opacity 乘色」，没有叠色值可存，故取 `overlayMode: "opacity"`、四个 Color 留空。
`draggedColor` 官方未定义，按 `interactive_pressed` 同档取 `#19000000`（**非权威**，登记在
`docs/facts/harmony-next-upstream.md` §4）。`focus` 叠色与 `state.focus`（0.098）组合成焦点层是本仓口径，
官方 `interactive_focus` 本身是实色而非半透明叠加（**非权威**）。

### 2.4 `elevation.levelN.divider`

`md3` 的 elevation 只用阴影表达高度，不画分割线，故 `width: 0`（颜色仍写 `outlineVariant`，保持两套同键集）。
`harmony-next` 没有公开 shadow 数值档，Z 轴由**材质 + 1px 分割线**表达（`immersivelight-0000002612101053`），
故 `width: 1`；颜色官方是 `comp_divider` = `#33000000`（明）/ `#33FFFFFF`（暗），与语义色 `outlineVariant` 同值，
所以 token 只存**颜色角色名** `outlineVariant`：`elevation` 段不分明暗，实际色由 `AppTheme.dividerColor()`
按当前明暗现算。

## 3 消费后的已知差异（#48 落地）

| 项 | 官方口径 | 本仓现状 | 影响 |
|---|---|---|---|
| 状态层叠法 | 鸿蒙给的是 `interactive_hover #0C000000` / `interactive_pressed #19000000` 这类**带 alpha 的色叠加**；`interactive_focus` 是实色 `#0A59F7`（见 §2.3） | `overlayMode='alpha'` 时按 `AppTheme.stateLayerColor()` 取 token 叠色、`stateLayerOpacity()` 回 1/0；`md3` 仍走「色 × opacity」旧路径 | 焦点层 = `focusColor` 与 `state.focus`(0.098) 组合是**本仓口径**，官方 `interactive_focus` 本身不是半透明叠加（非权威） |
| 禁用态 | 官方语义色表给 `interactive_*` 三档，**未给禁用叠色**；MD3 侧是 disabled container 12% / content 38% 两档 | 仍是**整节点** `.opacity(state.disabledContent)`（0.38），不叠 `disabledContainer` 的分层合成 | `disabled` 的容器比 MD3 口径更淡：只做近似，不用 12% 容器层去乘宿主底色；组件里不出现 0.12/0.38 字面量 |
| spring 曲线 | 官方动效属性表 Elastic 档 Response 0.555 / DampingFraction 0.53（`animation-attributes-0000001797117229`） | `AppTheme.easing(name)` 用 `curves.springMotion(0.555, 0.53)` 还原 `ICurve`，10 条曲线共用这一组参数 | 其余加速/减速曲线官方「无法判定」，不按曲线名给不同弹簧 |

## 4 层级的表达（#49 落地）

| 项 | 官方口径 | 本仓现状 | 影响 / 取舍 |
|---|---|---|---|
| 阴影→层级 | 鸿蒙不用阴影表达 Z 轴，用**材质 + 1px 分割线 + 背景分层**（`immersivelight-0000002612101053`）；无公开 shadow 数值档 | `elevation.*.radius = 0`（不画阴影），层级改由 `elevation.levelN.divider`（1vp、`outlineVariant` = 官方 `comp_divider`）表达；组件统一走 `AppTheme.levelShadow` / `levelDividerWidth` / `dividerColorIn` | **材质合成本身由系统 `uiMaterial` 渲染，本库表达不到**（见 `docs/facts/harmony-immersive-constraints.md` §7）；本库只能做到「无阴影 + 1vp 线」+ 系统材质自动生效 |
| 分割线宽度 | 官方为物理 1px（`1px`，高密度屏需 `px2vp(1)` 换算） | token 里存 `width: 1`（**vp**），与既有 `size.stroke = 1vp` 同口径；按 vp 画，高密度屏上比物理 1px 略粗 | 偏差登记在此：没有改成 `px2vp(1)`，因为 token 层是整数 vp 口径、且改宽度会牵动全部层级线；后续若要求严格 1px 再单独立项 |
| md3 描边 | MD3 的 outlined 容器是 1dp 描边（`_md-comp-*.scss` 的 `outline`） | `AppTheme.strokeWidth` 统一给控件描边：md3 无 1vp 描边 token（elevation divider 恒 0），回落 1vp 发丝线；harmony-next 取 `elevation.level1.divider.width` | 两侧都是 1vp，视觉等价；组件里不再出现 `width: 1` 字面量 |

## 5 复核命令与期望

```bash
node scripts/check-kit-tokens.mjs                     # 期望 PASS，且打出 key-set 一致：基准=md3 keys=... 两风格 ✓
node scripts/gen-harmony-next-tokens.mjs --dry-run    # 期望打印的块与 AppTheme.ets 里的 harmony-next 块逐字相同（无 diff）
git diff --stat main -- packages/md3/kit/src/main/ets/atoms packages/md3/kit/src/main/ets/molecules packages/md3/kit/src/main/ets/organisms  # 期望空（组件 0 行）
```
