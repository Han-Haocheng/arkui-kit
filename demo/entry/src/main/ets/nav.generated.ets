/**
 * nav.generated.ets —— 底栏导航声明（S6b-3 起**手工维护**：生成链已拆除，勿再由脚本重写）。
 *
 * 底栏项 = demo/pages.manifest.json 里「所需导出 ⊆ @arkui-kit/core ∪ @arkui-kit/kit 公开导出
 * 且 essentialCaps 全满足」的页（4 项）。所需导出缺失 / 能力不足的页面不在底栏里，也不进 main_pages.json。
 * 与 demo/entry/src/main/resources/base/profile/main_pages.json 的页面集合必须同源。
 */

/** 底栏一项：route 与 main_pages.json 的 src 同值（如 pages/Home），title 为底栏文案。 */
export interface KitNavEntry {
  route: string;
  title: string;
}

/** 当前风格下可用的页面，顺序与 demo/pages.manifest.json 一致。 */
export const KIT_NAV_ENTRIES: KitNavEntry[] = [
  { route: 'pages/Home', title: '概览' },
  { route: 'pages/Atoms', title: 'Atoms' },
  { route: 'pages/Elevation', title: 'Elevation' },
  { route: 'pages/MinimalInstall', title: '最小接入' }
];
