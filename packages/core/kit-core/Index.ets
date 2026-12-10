/**
 * packages/core/kit-core/Index.ets —— @arkui-kit/core 的契约骨架（W1a）。
 *
 * 本包只承载「两套模板包共用、且与风格无关」的契约类型：模式、能力表、配置、模板信息。
 * 不写组件，也不 import @arkui-kit/md3 / @arkui-kit/harmony —— 依赖方向必须是
 *   core（契约） ← md3 / harmony（模板包） ← demo（消费方），
 * 一旦 core 反向依赖模板包就成环（ADR 0010 §1 的多包分层）。
 *
 * 现状：只有类型，没有运行时代码与状态管理；AppTheme 的落地方式留给后续波次，本笔不接。
 */

/** 主题模式：与 AppTheme.setMode 的入参同一套取值（light / dark / system 跟随系统）。 */
export type KitMode = 'light' | 'dark' | 'system'

/**
 * 模板能力表：某个模板包实际支持哪些能力（供 demo / 消费方做能力探测，不必硬编码包名）。
 * 每个开关表示「该模板包有对应能力」，不表示实现细节一致。
 */
export interface KitCaps {
  themeMode: boolean
  palettes: boolean
  material: boolean
  elevation: boolean
  skeleton: boolean
  tooltip: boolean
  motion: boolean
}

/** 全局配置：消费方传入的初始设置；全部可选，缺省由模板包自己决定。 */
export interface KitConfig {
  mode?: KitMode
  schemeId?: string
  reduceMotion?: boolean
  fontScale?: number
}

/** 模板信息：id 为模板包标识，version 为该包版本，caps 为其能力表。 */
export interface KitTemplateInfo {
  id: string
  version: string
  caps: KitCaps
}
/**
 * 页面根壳：只渲染 content，不加容器、不改布局（#184 W2a：宿主 / 门面把自己包一层时用）。
 *
 * 为什么放 core：本壳不引用任何风格包的行或组件，是两包与宿主共用的纯壳；
 * 放进任一份模板包都会让「只装另一个包」的宿主被迫引入它（ADR 0010 §1 的依赖方向）。
 */
// KitRoot 的实现已于 S6b-2 迁入唯一实现包（packages/kit/kit/src/main/ets/runtime/KitRoot.ets），
// core 改为转出（见文件末尾的 re-export 段）。这里不再保留第二份定义。


/**
 * 包内明暗模式枚举的**成员名**（两包的 KitThemeMode 成员集合一致：Light / Dark / System）。
 *
 * 为什么 core 只给成员名、不给包内枚举：core 不许 import @arkui-kit/md3 / @arkui-kit/harmony
 * （依赖方向见本文件开头，ADR 0010 §1）。所以映射的落点是「成员名」——core 负责
 * 中性 KitMode ⇄ 成员名，门面（它本来就要同时 import 两包）负责成员名 ⇄ 包内枚举值。
 * 这样 core 保持零依赖，两包同名的枚举也不会被当成同一个类型直传（W2b 的限制）。
 */
export type KitThemeModeName = 'Light' | 'Dark' | 'System'

/** KitMode → md3 包内枚举成员名（门面按成员名取 KitThemeMode 的值）。 */
export function kitModeToMd3(mode: KitMode): KitThemeModeName {
  if (mode === 'light') {
    return 'Light'
  }
  if (mode === 'dark') {
    return 'Dark'
  }
  return 'System'
}

/** md3 包内枚举成员名 → KitMode（反向映射；未知成员名回落 system，与「跟随系统」同义）。 */
export function kitModeFromMd3(name: string): KitMode {
  if (name === 'Light') {
    return 'light'
  }
  if (name === 'Dark') {
    return 'dark'
  }
  return 'system'
}

/** KitMode → 鸿蒙包内枚举成员名（鸿蒙包同用 KitThemeMode，成员名一致；分开成函数是为了让门面按包名取用、不互相冒充）。 */
export function kitModeToHarmony(mode: KitMode): KitThemeModeName {
  if (mode === 'light') {
    return 'Light'
  }
  if (mode === 'dark') {
    return 'Dark'
  }
  return 'System'
}

/** 鸿蒙包内枚举成员名 → KitMode。 */
export function kitModeFromHarmony(name: string): KitMode {
  if (name === 'Light') {
    return 'light'
  }
  if (name === 'Dark') {
    return 'dark'
  }
  return 'system'
}

// ──────────── 门面中性数据接口（开始）────────────
// 谁用：props 带「包内专有数组类型」的 4 个组件（KitMenu / KitSectionList / KitNavigationRail / KitNavigationBar）。
// 两包里同名的 KitMenuItem / KitSection / KitNavItem 属各自模块的不同类型，门面不能把一侧的类型当另一侧传，
// 所以在 core 定义这套风格无关的中性数据接口：门面按它声明 props，调用侧再逐字段映射成各包同名类型
// （ADR 0010 §6：门面只做纯数据映射，不猜语义、不自绘）。
// 字段口径：两包同名类型的**公共投影**（两包字段集合逐项一致，见 packages/*/src/main/ets 的 KitMenuItem / KitSection / KitNavItem）。
// 为什么门面不直接 import 本段：demo 的 @arkui-kit/* 依赖集必须等于 templates.json 的 installed（风格包），
// 门面的 @arkui-kit/* import 也必须是 installed 子集（第 17 道 check-contract.mjs 的 A / C1 判据）。
// 故本段是**单一真源**：scripts/select-style.mjs 生成门面时把它原样投影进去，--check 逐字节对账防漂移。
export interface KitMenuItemData {
  label: string
  selected?: boolean
  disabled?: boolean
  divider?: boolean
}

export interface KitSectionData {
  title: string
  items: string[]
}

export interface KitNavItemData {
  label: string
  symbol?: Resource
  glyph?: string
  badge?: number
  badgeDot?: boolean
  disabled?: boolean
}
// ──────────── 门面中性数据接口（结束）────────────
// ──────────── 统一门面（S6a，ADR 0012 决定 7）────────────
// core 单向依赖唯一实现包 @arkui-kit/kit（kit 不依赖 core，无环）；这里只做同名 re-export，
// 不复制实现、不写兜底空实现。27 个组件 = atoms 10 + molecules 7 + organisms 10
// （KitSnackbar / KitCardHeader / KitCard 无 OpenHarmony 可实现载体，不在实现包内，
//  由 kitCapability 的能力位登记；类型继续由 core 自持，kit 不 import core 类型）。
export { KitText, KitTextScale, KitTextTone } from '@arkui-kit/kit';
export { KitIcon } from '@arkui-kit/kit';
export { KitDivider } from '@arkui-kit/kit';
export { KitSpinner, KitSpinnerSize } from '@arkui-kit/kit';
export { KitBadge, KitBadgeTone } from '@arkui-kit/kit';
export { KitButton, KitButtonVariant } from '@arkui-kit/kit';
export { KitSwitch } from '@arkui-kit/kit';
export { KitCheckbox } from '@arkui-kit/kit';
export { KitRadio } from '@arkui-kit/kit';
export { KitSlider } from '@arkui-kit/kit';
export { KitFormField } from '@arkui-kit/kit';
export { KitSearchField } from '@arkui-kit/kit';
export { KitMenu, KitMenuItem } from '@arkui-kit/kit';
export { KitTooltip, KitTooltipPosition } from '@arkui-kit/kit';
export { KitChip, KitChipVariant } from '@arkui-kit/kit';
export { KitListItem } from '@arkui-kit/kit';
export { KitSegmentedControl } from '@arkui-kit/kit';
export { KitSectionList, KitSection } from '@arkui-kit/kit';
export { KitProgress, KitProgressType } from '@arkui-kit/kit';
export { KitTabs } from '@arkui-kit/kit';
export { KitTopBar } from '@arkui-kit/kit';
export { KitDialog } from '@arkui-kit/kit';
export { KitBottomSheet } from '@arkui-kit/kit';
export { KitDrawer } from '@arkui-kit/kit';
export { KitSideSheet } from '@arkui-kit/kit';
export { KitNavigationBar } from '@arkui-kit/kit';
export { KitNavigationRail } from '@arkui-kit/kit';
export { KitNavItem } from '@arkui-kit/kit';
export { KIT_STYLE_IDS, kitCapability } from '@arkui-kit/kit';
// ──────────── 运行时面（S6b-2 / ADR 0012 决定 7：统一面随包发布）────────────
// 14 个运行时管道 + AppTheme/KitColorScheme，全部由唯一实现包实装、core 转出。
// KitRoot 的 struct 定义已迁入实现包（S6b-2），core 改为转出。
export { AppTheme, KitElevationLevel, KitElevationSet, KitTypeStyle } from '@arkui-kit/kit';
export { KitTheme } from '@arkui-kit/kit';
export { KitThemeShell } from '@arkui-kit/kit';
export { KitRoot } from '@arkui-kit/kit';
export { KitColorScheme, KIT_PALETTES, KIT_SCHEME_IDS, kitPalette, kitPalettes } from '@arkui-kit/kit';
export { KIT_CAPS } from '@arkui-kit/kit';
export { kitApplyConfig, kitCurrentDark, kitCurrentMode, kitCurrentScheme, kitFontScale, kitSetFontScale, kitSetMode, kitSetSystemDark } from '@arkui-kit/kit';
export { kitCarrierMaterial, KitMaterialTokens } from '@arkui-kit/kit';
export { kitFloatingTabBarStyle, kitMaterialOn, kitMaterialStateText, kitMaterialSupported, kitSetMaterialEnabled } from '@arkui-kit/kit';
export { kitCarrierMaterialConfig } from '@arkui-kit/kit';
export { AppMaterial, MaterialRole } from '@arkui-kit/kit';

