/**
 * @arkui-kit/kit 桶导出 —— 唯一实现包（ADR 0012）的对外入口。
 *
 * 规则（与两包同口径）：显式具名导出，禁用 export *；不导出 tokens/ 内部数值（含生成的
 * CarrierTokens），消费方只经组件与能力位取用。
 *
 * S3 交付 atoms 层 10 个组件（KitSkeletonBar 按裁定不实现、登记为能力位 skeleton=false）。
 */
export { KitText, KitTextScale, KitTextTone } from './src/main/ets/atoms/Text';
export { KitIcon } from './src/main/ets/atoms/Icon';
export { KitDivider } from './src/main/ets/atoms/Divider';
export { KitSpinner, KitSpinnerSize } from './src/main/ets/atoms/Spinner';
export { KitBadge, KitBadgeTone } from './src/main/ets/atoms/Badge';
export { KitButton, KitButtonVariant } from './src/main/ets/atoms/Button';
export { KitSwitch } from './src/main/ets/atoms/Switch';
export { KitCheckbox } from './src/main/ets/atoms/Checkbox';
export { KitRadio } from './src/main/ets/atoms/Radio';
export { KitSlider } from './src/main/ets/atoms/Slider';
// S4：molecules 层（两档载体一致的四件；载体冲突或 none 的五件见 PR 说明）
export { KitFormField } from './src/main/ets/molecules/FormField';
export { KitSearchField } from './src/main/ets/molecules/SearchField';
export { KitMenu, KitMenuItem } from './src/main/ets/molecules/Menu';
export { KitTooltip, KitTooltipPosition } from './src/main/ets/molecules/Tooltip';
export { KitChip, KitChipVariant } from './src/main/ets/molecules/Chip';
export { KitListItem } from './src/main/ets/molecules/ListItem';
export { KitSegmentedControl } from './src/main/ets/molecules/SegmentedControl';
// S5：organisms 层（KitCard 无官方载体，不实现、登记为能力位 card=false）
export { KitSectionList, KitSection } from './src/main/ets/organisms/SectionList';
export { KitProgress, KitProgressType } from './src/main/ets/organisms/Progress';
export { KitTabs } from './src/main/ets/organisms/Tabs';
export { KitTopBar } from './src/main/ets/organisms/TopBar';
export { KitDialog } from './src/main/ets/organisms/Dialog';
export { KitBottomSheet } from './src/main/ets/organisms/BottomSheet';
export { KitDrawer } from './src/main/ets/organisms/Drawer';
export { KitSideSheet } from './src/main/ets/organisms/SideSheet';
export { KitNavigationBar } from './src/main/ets/organisms/NavigationBar';
export { KitNavigationRail } from './src/main/ets/organisms/NavigationRail';
export { KitNavItem } from './src/main/ets/organisms/NavItem';
export { KIT_STYLE_IDS, kitCapability } from './src/main/ets/KitCaps';
