/**
 * FocusRing —— 键盘焦点环入口（#92）：把 #89 在 KitMenu 里手写的那套「focus 状态层 + 盒内 1vp 描边」
 * 抽到 theme 层，组件只接 onFocus/onBlur，不再各自复制宽度与色值。
 *
 * 口径（与 Menu 一致，不新增字面色值 / 像素字面量）：
 *   - 环 = 盒子**内侧**的 AppTheme.strokeWidth 描边（md3 回落到发丝线，harmony-next 取 1vp 分割线），
 *     颜色取 primary；画在内侧是为了不被父级的 clip(圆角) 裁掉，且宽度 0 时不占位、不改行高。
 *   - focus 状态层仍走 AppTheme.stateLayerColor('focus', …) / stateLayerOpacity('focus', …)，
 *     叠法（opacity / alpha）由 theme 分发，组件不判断风格。
 *
 * 不导出到 kit/Index.ets：这是组件共用的内部入口，不是对外 API；因此本项不构成 API 新增、版本不 bump。
 */
import { AppTheme, KitColorScheme } from './AppTheme';

/** 焦点环内侧描边宽度：未聚焦取元素原有描边宽（keep，通常是 0），聚焦取控件发丝线。 */
export function focusRingWidth(focused: boolean, keep: number): number {
  return focused ? AppTheme.strokeWidth : keep;
}

/** 焦点环描边颜色：聚焦取 MD3 primary，否则沿用元素原有描边色（keep，通常是 transparent）。 */
export function focusRingColor(focused: boolean, scheme: KitColorScheme, keep: string): string {
  return focused ? scheme.primary : keep;
}
