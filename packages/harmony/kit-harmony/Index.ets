/**
 * @arkui-kit/harmony 桶导出 —— 鸿蒙风格包对外 API 的唯一入口。
 *
 * 规则（与 md3 同口径）：显式具名导出，禁用 `export *`；不导出 tokens/（数值真源只随包内部使用，
 * 消费方一律经 AppTheme 取语义值）。包内相对 import 保持原样。
 *
 * 波 0 只导出三个代表组件（KitText / KitDivider / KitIcon）+ 主题入口；其余组件按波次进包，
 * 每次进包时同步 `shared/contract/index.contract.json` 的收录口径（ADR 0010 §2 / §6）。
 */
export { KitText, KitTextScale, KitTextTone } from './src/main/ets/atoms/Text';
export { KitDivider } from './src/main/ets/atoms/Divider';
export { KitIcon } from './src/main/ets/atoms/Icon';
export { KitButton, KitButtonVariant } from './src/main/ets/atoms/Button';
export { KitSwitch } from './src/main/ets/atoms/Switch';
export { KitCheckbox } from './src/main/ets/atoms/Checkbox';
export { KitRadio } from './src/main/ets/atoms/Radio';
export { KitSlider } from './src/main/ets/atoms/Slider';
export { KitSpinner, KitSpinnerSize } from './src/main/ets/atoms/Spinner';
export { KitBadge, KitBadgeTone } from './src/main/ets/atoms/Badge';
export { KitChip, KitChipVariant } from './src/main/ets/molecules/Chip';
export { KitFormField } from './src/main/ets/molecules/FormField';
export { KitCardHeader } from './src/main/ets/molecules/CardHeader';
export { KitSearchField } from './src/main/ets/molecules/SearchField';
export { KitSegmentedControl } from './src/main/ets/molecules/SegmentedControl';
export { KitMenu, KitMenuItem } from './src/main/ets/molecules/Menu';
export { KitCard, KitCardVariant } from './src/main/ets/organisms/Card';
export { KitSectionList, KitSection } from './src/main/ets/organisms/SectionList';
export { KitDialog } from './src/main/ets/organisms/Dialog';
export { KitBottomSheet } from './src/main/ets/organisms/BottomSheet';
export { KitProgress, KitProgressType } from './src/main/ets/organisms/Progress';
export { KitTabs } from './src/main/ets/organisms/Tabs';
export { KitSnackbar } from './src/main/ets/molecules/Snackbar';
export { KitListItem } from './src/main/ets/molecules/ListItem';
export { KitTopBar } from './src/main/ets/organisms/TopBar';
export { KitNavigationRail } from './src/main/ets/organisms/NavigationRail';
export { KitNavigationBar } from './src/main/ets/organisms/NavigationBar';
export { KitDrawer } from './src/main/ets/organisms/Drawer';
export { KitSideSheet } from './src/main/ets/organisms/SideSheet';
export { KitNavItem } from './src/main/ets/organisms/NavItem';

export {
  AppTheme,
  KitStyleId,
  KitThemeMode,
  KitColorScheme,
  KitStyleColors,
  KitRadius,
  KitSpacing,
  KitTypography,
  KitTypeScale,
  KitState,
  HARMONY_COLOR
} from './src/main/ets/theme/AppTheme';
