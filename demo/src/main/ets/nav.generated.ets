/**
 * nav.generated.ets —— 底栏导航的生成物（**勿手改**）。
 *
 * 由 scripts/select-style.mjs --template md3 生成：底栏项 = demo/pages.manifest.json 里
 * 「exports ⊆ 适配层可见名 且 essentialCaps 全满足」的页（6 项）。
 * 风格：md3（包 @arkui-kit/md3）。所需导出被裁掉 / 能力不足的页面不在底栏里，也不进 main_pages.json。
 * 重新生成：node scripts/select-style.mjs --template md3；校验：node scripts/select-style.mjs --check --template md3
 */

/** 底栏一项：route 与 main_pages.json 的 src 同值（如 pages/Home），title 为底栏文案。 */
export interface KitNavEntry {
  route: string;
  title: string;
}

/** 当前风格下可用的页面，顺序与 demo/pages.manifest.json 一致。 */
export const KIT_NAV_ENTRIES: KitNavEntry[] = [
  { route: 'pages/Home', title: 'Home' },
  { route: 'pages/Atoms', title: 'Atoms' },
  { route: 'pages/Molecules', title: 'Molecules' },
  { route: 'pages/Organisms', title: 'Organisms' },
  { route: 'pages/Elevation', title: 'Elevation' },
  { route: 'pages/MinimalInstall', title: 'MinimalInstall' }
];
