/** 导航项中性数据（导航条与导航栏共用；不是组件）。 */
export interface KitNavItem {
  label: string;
  symbol?: Resource;
  glyph?: string;
  badge?: number;
  badgeDot?: boolean;
  disabled?: boolean;
}
