/**
 * @arkui-kit/md3 桶导出 —— 已退化为**数据包**（ADR 0012 决定 3 / S6b-4b 终局）：
 * 只导出 token 数值面与类型，**不再导出任何组件**（组件实现唯一面在 @arkui-kit/kit，对外入口是 @arkui-kit/core）。
 *
 * 规则（spec §1）：显式具名导出，禁用 `export *`；不导出 tokens/ 目录（数值真源只随包内部使用，
 * 消费方一律经 AppTheme 取语义值）。包内相对 import 保持原样，越出 kit/ 模块根的 `..` 一律禁止
 * （scripts/check-kit-imports.mjs 会 fail）。
 *
 * v0.20.0（breaking）：27 个组件导出、internal 原语、AppMaterial / MaterialRole / MaterialSupport /
 * MATERIAL_SUPPORT 与主题组件 KitTheme 随两包收窄一并移除（ADR 0012 决定 3、8）；DEPRECATIONS.md
 * 的两条到期项（Md3ThemeMode / KitStyleId）按登记同笔移除。
 */

// ---- L1 主题（token 的只读映射）----
export {
  AppTheme,
  // 明暗三态：KitThemeMode 是唯一名字（0.19.0 起；0.20.0 删 Md3ThemeMode 过渡别名）
  KitThemeMode,
  // 风格/色板 id：KitSchemeId / Md3SchemeId / Md3SchemeEntry 是真实类型定义（不是过渡别名）
  KitSchemeId,
  Md3SchemeId,
  Md3SchemeEntry,
  // token 表类型：Kit* 为唯一名字
  KitColorScheme,
  KitRadius,
  KitSpacing,
  KitTypography,
  KitTypeScale,
  KitElevation,
  KitShadow,
  KitMotion,
  KitCurves,
  KitMaterialTokens,
  KitState,
  // 状态层档位（组件只说档位，叠法由 theme 按 overlayMode 分发）
  KitStateOverlayMode,
  KitStateRole,
  KitDividerToken,
  KitElevationLevel,
  KitSpringSpec,
  KitSpringCurve,
  KitEasingToken,
  KitEasingTokens
} from './src/main/ets/theme/AppTheme';
