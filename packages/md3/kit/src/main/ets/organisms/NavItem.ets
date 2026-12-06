/**
 * KitNavItem —— 导航目标数据（KitNavigationRail 与 KitNavigationBar 共用的「一条」）。
 *
 * 为什么单独成文件：导航条（竖向）与导航栏（底部）吃的是同一份数据，接口若各自复制一份，
 * 两处字段迟早漂移；这里只放纯数据，两个组件同层 import（organisms 内部，不破层序）。
 *
 * 禁业务耦合（spec §4.0）：只描述「一个导航目标长什么样」，不携带路由名 / 页面路径 / 埋点名；
 * 目标怎么打开由调用方在 onSelect 里决定——kit 不实现路由。
 *
 * 图标二选一：给了 symbol（系统符号）优先用它，否则退回 glyph（文本字形，demo 与无符号表场景）；
 * 两者都不给时不画图标（不塞占位假图标）。
 */
export interface KitNavItem {
  /** 文案（必填）：折叠态导航条里可只用于读屏（showLabels=false），导航栏里可显隐。 */
  label: string;
  /** 系统符号图标资源，如 $r('sys.symbol.house')；与 glyph 二选一，优先本项。 */
  symbol?: Resource;
  /** 文本字形图标（不依赖系统符号表）；symbol 缺省时才生效。 */
  glyph?: string;
  /** 数字角标：> 0 才显示（0 不占位，不出「0」这种假角标）。 */
  badge?: number;
  /** 圆点角标：表示「有新内容但不计数」；与 badge 同时给时圆点优先。 */
  badgeDot?: boolean;
  /** 禁用项：仍占位、变淡且不派发 onSelect。 */
  disabled?: boolean;
}
