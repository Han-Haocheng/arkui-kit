/**
 * KitNavItem —— 导航目标数据（鸿蒙包）：与 md3 的 KitNavItem **同名同义**。
 *
 * 只放纯数据，不携带路由名 / 页面路径 / 埋点名；目标怎么打开由调用方在 onSelect 里决定。
 * 图标二选一：symbol（系统符号）优先，其次 glyph（文本字形）；都不给时不画图标。
 *
 * 鸿蒙包差异（HDS 官方菜单项 HdsSideMenuMainItemParam 只有 icon?: ResourceStr / symbol?: SymbolGlyphModifier）：
 * glyph 是纯文本字形，官方菜单项没有「文本图标」入口，故 glyph 在本包不进 HDS 菜单项（只保留字段，
 * 不塞假图标）；symbol 是 Resource，按 icon 传入（ResourceStr 兼容 Resource）。
 */
export interface KitNavItem {
  /** 文案（必填）：折叠态导航条里可只用于读屏（showLabels=false），导航栏里可显隐。 */
  label: string;
  /** 系统符号图标资源，如 $r('sys.symbol.house')；与 glyph 二选一，优先本项。 */
  symbol?: Resource;
  /** 文本字形图标（不依赖系统符号表）；HDS 菜单项无此入口，本包只保留字段不渲染。 */
  glyph?: string;
  /** 数字角标：> 0 才显示（0 不占位）。 */
  badge?: number;
  /** 圆点角标：表示「有新内容但不计数」；HDS 菜单角标只有 count / value 两种，圆点形态不确定。 */
  badgeDot?: boolean;
  /** 禁用项：HDS 菜单项无 disabled 入口，本包只保留字段（视觉与派发由调用方判断）。 */
  disabled?: boolean;
}
