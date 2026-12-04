/**
 * @arkui-kit/md3 桶导出 —— 对外 API 的唯一入口。
 *
 * 规则（spec §1）：显式具名导出，禁用 `export *`；不导出 tokens/ 目录（数值真源只随包内部使用，
 * 消费方一律经 AppTheme 取语义值）。包内相对 import 保持原样，越出 kit/ 模块根的 `..` 一律禁止
 * （scripts/check-kit-imports.mjs 会 fail）。
 */

// ---- L2 契约组件（spec §4 的 15 个）----
export { Md3Button, Md3ButtonVariant } from './src/main/ets/atoms/Button';
export { Md3Badge, Md3BadgeTone } from './src/main/ets/atoms/Badge';
export { Md3Spinner, Md3SpinnerSize } from './src/main/ets/atoms/Spinner';
export { Md3ListItem } from './src/main/ets/molecules/ListItem';
export { Md3CardHeader } from './src/main/ets/molecules/CardHeader';
export { Md3EmptyState } from './src/main/ets/molecules/EmptyState';
export { Md3FormField } from './src/main/ets/molecules/FormField';
export { Md3SearchField } from './src/main/ets/molecules/SearchField';
export { Md3SegmentedControl } from './src/main/ets/molecules/SegmentedControl';
export { Md3Card, Md3CardVariant } from './src/main/ets/organisms/Card';
export { Md3SectionList, Md3Section } from './src/main/ets/organisms/SectionList';
export { Md3TopBar } from './src/main/ets/organisms/TopBar';
export { Md3Tabs } from './src/main/ets/organisms/Tabs';
export { Md3BottomSheet } from './src/main/ets/organisms/BottomSheet';
export { Md3Dialog } from './src/main/ets/organisms/Dialog';

// ---- L1 主题（token 的只读映射，含切换入口）----
export {
  AppTheme,
  Md3ThemeMode,
  // 风格/色板 id：Kit* 为类型中性名，Md3* 保留为过渡别名（v0.4.0 rename 后移除）
  KitStyleId,
  KitSchemeId,
  Md3SchemeId,
  Md3SchemeEntry,
  // token 表类型：Kit* 为准，Md3* 是 @deprecated 别名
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
export { Md3Text, Md3TextScale, Md3TextTone } from './src/main/ets/atoms/Text'; // internal
export { Md3Icon } from './src/main/ets/atoms/Icon'; // internal
export { Md3Divider } from './src/main/ets/atoms/Divider'; // internal
export { Md3SkeletonBar } from './src/main/ets/atoms/SkeletonBar'; // internal
