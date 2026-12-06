/**
 * @arkui-kit/md3 桶导出 —— 对外 API 的唯一入口。
 *
 * 规则（spec §1）：显式具名导出，禁用 `export *`；不导出 tokens/ 目录（数值真源只随包内部使用，
 * 消费方一律经 AppTheme 取语义值）。包内相对 import 保持原样，越出 kit/ 模块根的 `..` 一律禁止
 * （scripts/check-kit-imports.mjs 会 fail）。
 */

import { MaterialRole } from './src/main/ets/theme/AppMaterial';

// v0.4.0（breaking）：契约组件 struct 与组件级枚举由 Md3* 改为 Kit*。
// v0.15.0（breaking）：theme 层 10 个 `Md3*` 类型别名全部删除（#71），只剩 Md3SchemeId / Md3ThemeMode / Md3SchemeEntry 这三个真类型。
// ---- L2 契约组件（spec §4 的 15 个 + #13 增补的 4 个输入控件 + #14 增补的 4 个反馈与菜单 + #15 增补的 3 个导航与进度 + #28 增补的 2 个抽屉与侧板 = 28 个）----
export { KitButton, KitButtonVariant } from './src/main/ets/atoms/Button';
export { KitBadge, KitBadgeTone } from './src/main/ets/atoms/Badge';
export { KitSpinner, KitSpinnerSize } from './src/main/ets/atoms/Spinner';
// 输入控件（#13）：状态层/禁用/动效全部取 token，热区 ≥ size.touch.min(48vp)
export { KitSwitch } from './src/main/ets/atoms/Switch';
export { KitCheckbox } from './src/main/ets/atoms/Checkbox';
export { KitRadio } from './src/main/ets/atoms/Radio';
export { KitSlider } from './src/main/ets/atoms/Slider';
export { KitListItem } from './src/main/ets/molecules/ListItem';
export { KitCardHeader } from './src/main/ets/molecules/CardHeader';
export { KitFormField } from './src/main/ets/molecules/FormField';
export { KitSearchField } from './src/main/ets/molecules/SearchField';
export { KitSegmentedControl } from './src/main/ets/molecules/SegmentedControl';
// 反馈与菜单（#14）：状态层叠 AppTheme.state.*（禁裸 opacity）/ 禁用取 state.disabledContent / 热区 ≥ 48vp
export { KitSnackbar } from './src/main/ets/molecules/Snackbar';
export { KitTooltip, KitTooltipPosition } from './src/main/ets/molecules/Tooltip';
export { KitMenu, KitMenuItem } from './src/main/ets/molecules/Menu';
export { KitChip, KitChipVariant } from './src/main/ets/molecules/Chip';
export { KitCard, KitCardVariant } from './src/main/ets/organisms/Card';
export { KitSectionList, KitSection } from './src/main/ets/organisms/SectionList';
export { KitTopBar } from './src/main/ets/organisms/TopBar';
export { KitTabs } from './src/main/ets/organisms/Tabs';
export { KitBottomSheet } from './src/main/ets/organisms/BottomSheet';
export { KitDialog } from './src/main/ets/organisms/Dialog';
// 导航与进度（#15）：不实现路由，只回调 onSelect；选中态与进度值由调用方回写（H3）。
// KitNavItem 是竖向导航条与底部导航栏共用的纯数据类型（不是组件，不计入组件数）。
export { KitNavigationRail } from './src/main/ets/organisms/NavigationRail';
export { KitNavigationBar } from './src/main/ets/organisms/NavigationBar';
export { KitProgress, KitProgressType } from './src/main/ets/organisms/Progress';
export { KitNavItem } from './src/main/ets/organisms/NavItem';
// 抽屉与侧板（#28）：都不实现路由，只出面板 + 受控 open 与 onClose；遮罩统一 state.scrimSheet。
export { KitDrawer } from './src/main/ets/organisms/Drawer';
export { KitSideSheet } from './src/main/ets/organisms/SideSheet';

// ---- L1 主题（token 的只读映射，含切换入口）----
export {
  AppTheme,
  // 明暗三态：KitThemeMode 是类型中性名（两包同名同值，0.19.0 起为唯一名字）；
  // Md3ThemeMode 是它的过渡别名，标 @deprecated（#182，登记见 DEPRECATIONS.md）
  KitThemeMode,
  Md3ThemeMode,
  // 风格/色板 id：Kit* 为类型中性名；Md3SchemeId / Md3SchemeEntry 是真类型定义（不是别名），0.15.0 起为唯一名字
  // 风格 id 的单一真源在 core 的 kit.style：本包的 KitStyleId 标 @deprecated 但保留定义（#182）
  KitStyleId,
  KitSchemeId,
  Md3SchemeId,
  Md3SchemeEntry,
  // token 表类型：Kit* 为唯一名字（0.15.0 起 Md3* 别名已删除，见 CHANGELOG Breaking）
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
  // #47 能力字段：状态叠法 / 分割线 / spring easing（组件在 #48 / #49 消费）
  KitStateOverlayMode,
  // #48：状态层档位（组件只说档位，叠法由 theme 按 overlayMode 分发）
  KitStateRole,
  KitDividerToken,
  KitElevationLevel,
  KitSpringSpec,
  KitSpringCurve,
  KitEasingToken,
  KitEasingTokens
} from './src/main/ets/theme/AppTheme';
export { AppMaterial, MaterialRole } from './src/main/ets/theme/AppMaterial';
// 主题切换动效 provider（组件形式）：animateTo 包裹 AppTheme.setMode，见 theme/KitTheme.ets 头注释。
export { KitTheme } from './src/main/ets/theme/KitTheme';

// ---- internal：非 §4 契约组件，属实现原语，仅为演示与库内复用导出，不计入对外契约 ----
export { KitText, KitTextScale, KitTextTone } from './src/main/ets/atoms/Text'; // internal
export { KitIcon } from './src/main/ets/atoms/Icon'; // internal
export { KitDivider } from './src/main/ets/atoms/Divider'; // internal
export { KitSkeletonBar } from './src/main/ets/atoms/SkeletonBar'; // internal

// ---- 材质支持矩阵（沉浸光感）----
/**
 * 一条材质登记：组件名 + 组件内固定材质角色 + 生效方式。
 *
 * 判据是「组件真的承载系统材质」：在官方生效区域内的组件登记它实际使用的单一角色，材质**自动生效**；
 * 不在生效区域的组件登记空数组。任何组件都**不提供 material prop**（#40：DEFAULT / ENABLE 下 bindSheet 与弹窗
 * 默认就出材质，prop 只能「不表态」，要真关必须传 Material.empty），一致性靠这张表，不靠注释约定。
 */
export class MaterialSupport {
  name: string;
  roles: MaterialRole[];
  via: string;

  constructor(name: string, roles: MaterialRole[], via: string) {
    this.name = name;
    this.roles = roles;
    this.via = via;
  }
}

/** 组件 → 组件内固定材质角色（空数组 = 不在官方生效位，不出材质；全部组件都无 material prop）。 */
export const MATERIAL_SUPPORT: MaterialSupport[] = [
  new MaterialSupport('KitTabs', [
    MaterialRole.Thin
  ], '自动生效'),
  new MaterialSupport('KitBottomSheet', [
    MaterialRole.Thick
  ], '自动生效'),
  new MaterialSupport('KitDialog', [
    MaterialRole.UltraThick
  ], '自动生效'),
  // 侧边半模态（#53）：模态档改真 bindSheet(SheetType.SIDE) 后材质自动生效；标准常驻档仍是自绘面板（非浮层，不出材质）。
  new MaterialSupport('KitDrawer', [
    MaterialRole.Thick
  ], '自动生效'),
  new MaterialSupport('KitSideSheet', [
    MaterialRole.Thick
  ], '自动生效')
];
