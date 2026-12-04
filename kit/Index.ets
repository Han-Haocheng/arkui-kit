/**
 * @arkui-kit/md3 桶导出 —— 对外 API 的唯一入口。
 *
 * 规则（spec §1）：显式具名导出，禁用 `export *`；不导出 tokens/ 目录（数值真源只随包内部使用，
 * 消费方一律经 AppTheme 取语义值）。包内相对 import 保持原样，越出 kit/ 模块根的 `..` 一律禁止
 * （scripts/check-kit-imports.mjs 会 fail）。
 */

// v0.4.0（breaking）：契约组件 struct 与组件级枚举由 Md3* 改为 Kit*；Md3* 只剩 theme 类型别名（@deprecated，v0.5.0 起移除）。
// ---- L2 契约组件（spec §4 的 15 个）----
export { KitButton, KitButtonVariant } from './src/main/ets/atoms/Button';
export { KitBadge, KitBadgeTone } from './src/main/ets/atoms/Badge';
export { KitSpinner, KitSpinnerSize } from './src/main/ets/atoms/Spinner';
export { KitListItem } from './src/main/ets/molecules/ListItem';
export { KitCardHeader } from './src/main/ets/molecules/CardHeader';
export { KitEmptyState } from './src/main/ets/molecules/EmptyState';
export { KitFormField } from './src/main/ets/molecules/FormField';
export { KitSearchField } from './src/main/ets/molecules/SearchField';
export { KitSegmentedControl } from './src/main/ets/molecules/SegmentedControl';
export { KitCard, KitCardVariant } from './src/main/ets/organisms/Card';
export { KitSectionList, KitSection } from './src/main/ets/organisms/SectionList';
export { KitTopBar } from './src/main/ets/organisms/TopBar';
export { KitTabs } from './src/main/ets/organisms/Tabs';
export { KitBottomSheet } from './src/main/ets/organisms/BottomSheet';
export { KitDialog } from './src/main/ets/organisms/Dialog';

// ---- L1 主题（token 的只读映射，含切换入口）----
export {
  AppTheme,
  Md3ThemeMode,
  // 风格/色板 id：Kit* 为类型中性名，Md3* 保留为过渡别名（仅为兼容旧代码，v0.5.0 起移除）
  KitStyleId,
  KitSchemeId,
  Md3SchemeId,
  Md3SchemeEntry,
  // token 表类型：Kit* 为准，Md3* 是 @deprecated 别名（仅为兼容旧代码，v0.5.0 起移除）
  KitColorScheme,
  Md3ColorScheme,
  KitRadius,
  Md3Radius,
  KitSpacing,
  Md3Spacing,
  KitTypography,
  Md3Typography,
  KitTypeScale,
  Md3TypeScale,
  KitElevation,
  Md3Elevation,
  KitShadow,
  Md3Shadow,
  KitMotion,
  Md3Motion,
  KitCurves,
  Md3Curves,
  KitMaterialTokens,
  Md3MaterialTokens,
  KitState
} from './src/main/ets/theme/AppTheme';
export { AppMaterial, MaterialRole } from './src/main/ets/theme/AppMaterial';
// 主题切换动效 provider（组件形式）：animateTo 包裹 AppTheme.setMode，见 theme/KitTheme.ets 头注释。
export { KitTheme } from './src/main/ets/theme/KitTheme';

// ---- internal：非 §4 契约组件，属实现原语，仅为演示与库内复用导出，不计入对外契约 ----
export { KitText, KitTextScale, KitTextTone } from './src/main/ets/atoms/Text'; // internal
export { KitIcon } from './src/main/ets/atoms/Icon'; // internal
export { KitDivider } from './src/main/ets/atoms/Divider'; // internal
export { KitSkeletonBar } from './src/main/ets/atoms/SkeletonBar'; // internal
