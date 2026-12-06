/**
 * kit.generated.ets —— demo 的**风格适配层**（**勿手改**）。
 *
 * 由 scripts/select-style.mjs --template dual 从 shared/contract/index.contract.json 生成。
 * 风格：dual（包 @arkui-kit/md3）。
 * ① 交集重导出：49 个「两包都导出」的名字（packages.md3.exported ∩ packages.harmony.exported）；
 * ② KitMode ③ KitThemeShell ④ KIT_PALETTES ⑤ KIT_CAPS ⑥ 主题与材质的风格化入口（共 13 个自有成员）。
 * demo 页面只许经本文件取组件与主题入口；第 17 道门禁判本文件的行白名单、名字集合与 KIT_CAPS。
 * 重新生成：node scripts/select-style.mjs --template dual；校验：node scripts/select-style.mjs --check --template dual
 */
import { AppMaterial, AppTheme, KitTheme, KitThemeMode, MaterialRole, Md3SchemeId } from '@arkui-kit/md3';
import { uiMaterial } from '@kit.ArkUI';

export {
  KitButton,
  KitBadge,
  KitSpinner,
  KitSwitch,
  KitCheckbox,
  KitRadio,
  KitSlider,
  KitListItem,
  KitCardHeader,
  KitFormField,
  KitSearchField,
  KitSegmentedControl,
  KitSnackbar,
  KitMenu,
  KitChip,
  KitCard,
  KitSectionList,
  KitTopBar,
  KitTabs,
  KitBottomSheet,
  KitDialog,
  KitNavigationRail,
  KitNavigationBar,
  KitProgress,
  KitDrawer,
  KitSideSheet,
  KitText,
  KitIcon,
  KitDivider,
  KitButtonVariant,
  KitBadgeTone,
  KitSpinnerSize,
  KitMenuItem,
  KitChipVariant,
  KitCardVariant,
  KitSection,
  KitProgressType,
  KitNavItem,
  KitTextScale,
  KitTextTone,
  AppTheme,
  KitThemeMode,
  KitStyleId,
  KitColorScheme,
  KitRadius,
  KitSpacing,
  KitTypography,
  KitTypeScale,
  KitState
} from '@arkui-kit/md3';

/** 明暗模式：两包的同名枚举成员一致（KitThemeMode，0.19.0 起为唯一名字），本层给风格无关的同形入口。 */
export enum KitMode {
  Light = 0,
  Dark = 1,
  System = 2
}

/** 能力表字段：true = 当前风格包真的提供这一项；false = 本包未提供，demo 的对应段落不渲染。 */
export interface KitCaps {
  material: boolean;
  elevation: boolean;
  skeleton: boolean;
  tooltip: boolean;
  palettes: boolean;
  themeMode: boolean;
  styleSwitch: boolean;
}

/** 当前风格包的真实能力：7/7 项可用（判据是包里有没有，不是想不想有）。 */
export const KIT_CAPS: KitCaps = {
  material: true,
  elevation: true,
  skeleton: true,
  tooltip: true,
  palettes: true,
  themeMode: true,
  styleSwitch: true
};

/** 色板 id 列表：md3 取 AppTheme.schemeIds（只读拷贝，demo 侧不持有 Md3SchemeId 类型）。 */
export const KIT_PALETTES: string[] = paletteList();

/** 色板表拷成 string[]：demo 只认下标与字符串，不依赖 Md3SchemeId 字面量类型。 */
function paletteList(): string[] {
  const out: string[] = [];
  const ids = AppTheme.schemeIds;
  for (let i = 0; i < ids.length; i += 1) {
    out.push(ids[i]);
  }
  return out;
}

/** KitMode → 包内模式枚举（按成员名映射，不假设数值）。 */
function toNativeMode(mode: KitMode): KitThemeMode {
  if (mode === KitMode.Light) {
    return KitThemeMode.Light;
  }
  if (mode === KitMode.Dark) {
    return KitThemeMode.Dark;
  }
  return KitThemeMode.System;
}

/** 色板下标 → 包内色板 id（越界回落第 0 项；md3 的色板表恒非空）。 */
function toSchemeId(index: number): Md3SchemeId {
  const ids: Md3SchemeId[] = AppTheme.schemeIds;
  if (index >= 0 && index < ids.length) {
    return ids[index];
  }
  return ids[0];
}

/** 页面根主题壳：md3 是 KitTheme 组件（负责过渡），鸿蒙包没有对应件，故在适配层统一成同形入口。 */
@Component
export struct KitThemeShell {
  @Prop mode: KitMode = KitMode.System;
  @Prop paletteIndex: number = 0;
  @Prop reduceMotion: boolean = false;
  @BuilderParam content: () => void = this.emptyContent;

  @Builder
  emptyContent() {
    Column() {
    }
  }

  build() {
    KitTheme({ mode: toNativeMode(this.mode), scheme: toSchemeId(this.paletteIndex), duration: this.reduceMotion ? 0 : AppTheme.motion.duration.short4 }) {
      this.content()
    }
  }
}

/** 写入页面根的主题模式（minimal-install 演示用；全局设置走 AppStorage）。 */
export function kitSetMode(mode: KitMode): void {
  AppTheme.setMode(toNativeMode(mode));
}

/** 把系统深浅色喂进包内主题（EntryAbility 启动 / 配置变化时调用）。 */
export function kitSetSystemDark(dark: boolean): void {
  AppTheme.setSystemDark(dark);
}

/** 底栏材质是否生效：与 KitTabs 同一判定（总开关 && 设备支持 && 角色非 None）。 */
export function kitMaterialOn(): boolean {
  return AppMaterial.allows(MaterialRole.Thin);
}

/** 设备是否支持沉浸光感材质（不支持时设置面板把开关置灰）。 */
export function kitMaterialSupported(): boolean {
  return AppMaterial.supported();
}

/** 应用级材质总开关当前值。 */
export function kitMaterialEnabled(): boolean {
  return AppMaterial.isEnabled();
}

/** 开关材质总开关：关掉后各生效位回落 token 外观（Material.empty）。 */
export function kitSetMaterialEnabled(on: boolean): void {
  AppMaterial.setEnabled(on);
}

/** 悬浮底栏样式：材质不生效返回 undefined = 不设该属性（回落实色背板，不留半透明中间态）。 */
export function kitFloatingTabBarStyle(): FloatingTabBarStyle | undefined {
  if (!kitMaterialOn()) {
    return undefined;
  }
  const made = AppMaterial.resolveImmersive(MaterialRole.Thin, false);
  if (made === undefined) {
    return undefined;
  }
  const style: FloatingTabBarStyle = {
    systemMaterial: made
  };
  return style;
}

/** 材质读数（真实值，不伪造材质展示）：系统材质状态 + 本库总开关。 */
export function kitMaterialStateText(): string {
  const state: uiMaterial.MaterialState = uiMaterial.getMaterialInfo().state;
  let name: string = 'DEFAULT';
  if (state === uiMaterial.MaterialState.ENABLE) {
    name = 'ENABLE';
  } else if (state === uiMaterial.MaterialState.DISABLE) {
    name = 'DISABLE';
  }
  const enabled: boolean = AppMaterial.isEnabled();
  const effective: boolean = AppMaterial.supported() && enabled;
  return 'state=' + name + '  level=' + String(AppMaterial.level()) + '  supported=' + String(AppMaterial.supported()) +
      '  enabled=' + String(enabled) + '  effective=' + String(effective);
}
