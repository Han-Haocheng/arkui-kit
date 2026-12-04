---
upstream: material-web@2.5.0
source_url: https://unpkg.com/@material/web@2.5.0/button/internal/filled-styles.css
fetched: 2026-12-05
---

# MD3 按钮的阴影档位与描边层序（@material/web 2.5.0）

本页只记上游值：取 npm 包 `@material/web@2.5.0` 的编译产物（unpkg 上的 `button/internal/*-styles.css`、
`button/internal/*-button.js`、`ripple/internal/ripple-styles.css`、`elevation/internal/elevation-styles.css`），
逐条抄出 CSS 自定义属性的缺省值与渲染顺序，不经第三方转述。本仓哪些组件挂了什么阴影属本仓现状，
用 `node scripts/facts-report.mjs --json` 现算，不写在这里。

## 1. 五个按钮变体的 elevation 档位

官方每个变体的 `*-styles.css` 用同一组变量表达交互态阴影（括号里是缺省值）：

| 变体 | rest | hover | focus | pressed | disabled | 阴影节点 |
|---|---|---|---|---|---|---|
| filled | 0 | 1 | 0 | 0 | 0 | `md-elevation` |
| tonal | 0 | 1 | 0 | 0 | 0 | `md-elevation` |
| outlined | — | — | — | — | — | 无（改渲染 `.outline`） |
| text | — | — | — | — | — | 无 |
| elevated | 1 | 2 | 1 | 1 | 0 | `md-elevation` |

原文（`elevated-styles.css`，五条各一行）：

```css
--_container-elevation: var(--md-elevated-button-container-elevation, 1);
--_hover-container-elevation: var(--md-elevated-button-hover-container-elevation, 2);
--_focus-container-elevation: var(--md-elevated-button-focus-container-elevation, 1);
--_pressed-container-elevation: var(--md-elevated-button-pressed-container-elevation, 1);
--_disabled-container-elevation: var(--md-elevated-button-disabled-container-elevation, 0);
```

`filled-styles.css` 与 `filled-tonal-styles.css` 的同五条分别是 `0 / 1 / 0 / 0 / 0`；
`outlined-styles.css`、`text-styles.css` 整份文件不含 `elevation` 字样。

是否渲染阴影节点由各变体的 `renderElevationOrOutline()` 决定（`button.js` 的 `render()` 里第一个插值）：

- `filled-button.js` / `filled-tonal-button.js` / `elevated-button.js`：返回 `<md-elevation part="elevation">`；
- `outlined-button.js`：返回 `<div class="outline">`；
- `text-button.js`：不实现该方法（`render()` 里是 `?.()` 调用，缺省即什么都不画）。

档位到像素在 `elevation-styles.css`：`.shadow::before` 的 `box-shadow` 用 `clamp(0,var(--_level),1)` 等把档位折成
偏移与模糊，`opacity: .3`；档位 0 时偏移与模糊都被折成 0，即**不可见**。`--_level` 由 `shared-elevation-styles.css`
按伪类换成对应档位变量（`:host(:hover) md-elevation{--md-elevation-level: var(--_hover-container-elevation)}` 等四条）；
阴影色 `--_container-shadow-color: var(--md-sys-color-shadow, #000)`。

读法：**四个 md 变体（filled / tonal / outlined / text）静止态都没有阴影**；`filled` 与 `tonal` 只在 hover 抬到 1 档、
pressed 又回 0，`outlined` / `text` 全程零阴影；常驻阴影的只有 `elevated`（hover 2 档）。

### 1.1 容器色与文字色（同文件 `elevated-styles.css`，2026-12-05 取证）

```css
--_container-color: var(--md-elevated-button-container-color, var(--md-sys-color-surface-container-low, #f7f2fa));
--_container-shadow-color: var(--md-elevated-button-container-shadow-color, var(--md-sys-color-shadow, #000));
--_label-text-color: var(--md-elevated-button-label-text-color, var(--md-sys-color-primary, #6750a4));
```

读法：`elevated` 的容器是 `surface-container-low`、文字是 `primary`、阴影色是 `md-sys-color-shadow`，
与 `filled`（容器 `primary`、文字 `on-primary`）**不是同一套角色**——所以「只给 filled 加一层阴影」不等于 elevated。

## 2. 描边与状态层的层序（按下为什么「描边像变暗」）

`button.js` 的 `render()` 固定这组兄弟节点，顺序即绘制顺序（先写的在底层）：

```js
return html`
  ${this.renderElevationOrOutline?.()}
  <div class="background"></div>
  <md-focus-ring part="focus-ring" for=${buttonId}></md-focus-ring>
  <md-ripple part="ripple" for=${buttonId} ?disabled="${isRippleDisabled}"></md-ripple>
  ${buttonOrLink}
`;
```

outlined 变体的第一项就是 `.outline`（`outlined-styles.css`）：

```css
.outline{inset:0;border-style:solid;position:absolute;box-sizing:border-box;border-color:var(--_outline-color);...}
:host(:active) .outline{border-color:var(--_pressed-outline-color)}
.outline,md-ripple{border-width:var(--_outline-width)}
md-ripple{inline-size:calc(100% - 2*var(--_outline-width));block-size:calc(100% - 2*var(--_outline-width));border-style:solid;border-color:rgba(0,0,0,0)}
```

其中 `--_pressed-outline-color: var(--md-outlined-button-pressed-outline-color, var(--md-sys-color-outline, #79747e))`
与静态 `--_outline-color` 的缺省值相同 —— **官方按下并不改描边色**。ripple 宿主本身是满盒的
（`ripple-styles.css`：`:host,.surface{border-radius:inherit;position:absolute;inset:0;overflow:hidden}`），
outlined 再用 `calc(100% - 2*outline-width)` 加 1px 透明 border，把状态层（`.surface` 的 `::before` / `::after`）
收进 1vp 描边内侧。

读法：描边是这一叠里最底层、且恒用自己的颜色；「按下描边变暗」不是上层节点把描边盖掉，
而是状态层与容器的对比变化 —— 按官方口径不需要反转层序。

## 3. 同节点 `.shadow()` + `.clip(true)`（ArkUI API 26）

取证件：OpenHarmony SDK `26.0.0` 的 `ets/component/common.d.ts`（本机 `/opt/deveco-sdk/openharmony-sdk/26.0.0/ets/component/common.d.ts`）。

- `clip(value: boolean): T` 声明在 `common.d.ts:21172`，其上方注释原文：
  > Sets whether to clip the areas of **child components** that extend beyond this component's bounds, that is, whether to perform clipping based on the edge contour of the parent container. If this API is not used, the area of child components extending beyond the current component's bounds is not clipped by default.
- `shadow(value: ShadowOptions | ShadowStyle): T` 声明在同一文件的 `common.d.ts:21081`。

读法：`clip(true)` 裁的是**子组件超出父边界的部分**，不裁本节点自身 `.shadow()` 的外扩；
因此同一节点上 `.shadow()` + `.clip(true)` 不构成「自身阴影被裁掉」，两者可以并存。

## 4. 生效边界

- 本页只覆盖 `@material/web 2.5.0` 的 button / elevation / ripple 产物；上游升级时页首 `upstream:` 与本页数值一起复核。
- 鸿蒙侧 `.shadow()` / `.clip()` 的语义只取 API 26 d.ts 的声明与注释，不含 Previewer 或真机观感结论。
