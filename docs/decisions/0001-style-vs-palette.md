# 0001 风格与色板是两个正交维度

## 决定

`style`（风格）与 `scheme`（色板）是两个正交维度：**MD3 是风格**，四套色板（default / green / blue / orange）是 MD3 风格**内部**的配色变体。
色板只在 `style='md3'` 下有效；新增风格不是新增色板，新增色板也不是新增风格。

## 背景

#2 引入风格维度（`AppTheme.setStyle` + `AppStorage('md3.style')` + `KitTheme.style`）时，代码里同时存在 `mode`（明暗）、`scheme`（色板）与 `style`（风格）三套切换。
如果不把三者定成正交，多风格落地时会出现「第二套风格要不要也支持四套色板」这种无法收敛的问题——色板是 MD3 的语义色变体，别的风格没有同名语义色。

## 后果

- `AppTheme` 的三个入口互不覆盖：`setMode` / `setScheme` / `setStyle` 各写各的 AppStorage 键，共用 `md3.revision` bump 触发重绘。
- 非 `md3` 风格下 `schemeId` 回落 `default`（色板不跨风格复用）。
- 新增风格只加「token 表 + `styles.index.json` 登记 + AppTheme 映射」，不动色板生成链路（`scripts/gen-schemes.mjs` 只吃 default 风格那张表）。

## 回链

- issue #2（引入风格维度与 scrim token）
- issue #16（第二套风格 harmony-next，token-only 验证多风格抽象）