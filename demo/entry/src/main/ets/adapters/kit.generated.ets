/**
 * kit.generated.ets —— demo 的**风格适配层**（**勿手改**）。
 *
 * 由 scripts/select-style.mjs --template dual 从 shared/contract/index.contract.json 生成。
 * 风格：dual（两包同装：@arkui-kit/md3 + @arkui-kit/harmony；主题段双实现，按 kit.style 分流）。
 * ① 交集重导出：49 个「两包都导出」的名字（packages.md3.exported ∩ packages.harmony.exported）；
 * ② KitMode ③ KitThemeShell ④ KIT_PALETTES ⑤ KIT_CAPS ⑥ 主题与材质的风格化入口（共 17 个自有成员）。
 * demo 页面只许经本文件取组件与主题入口；第 17 道门禁判本文件的行白名单、名字集合与 KIT_CAPS。
 * 重新生成：node scripts/select-style.mjs --template dual；校验：node scripts/select-style.mjs --check --template dual
 */
import { AppMaterial, AppTheme as Md3AppTheme, KitTheme, KitThemeMode as Md3KitThemeMode, MaterialRole, Md3SchemeId } from '@arkui-kit/md3';
import { AppTheme as HarmonyAppTheme, KitThemeMode as HarmonyKitThemeMode } from '@arkui-kit/harmony';
import { uiMaterial } from '@kit.ArkUI';

export {
  KitTooltip,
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
  wave: boolean;
  fontScale: boolean;
}

/** 全局配置（对应 @arkui-kit/core 的 KitConfig）：适配层初始化时应用；fontScale 与 core 同键同义。 */
export interface KitConfig {
  fontScale?: number;
}

/** 字号倍数（库级）：两包都设一份——切风格后生效的是另一包，读数与外观必须跟手。 */
export function kitSetFontScale(scale: number): void {
  Md3AppTheme.setFontScale(scale);
  HarmonyAppTheme.setFontScale(scale);
}

/** 当前生效风格的字号倍数读数（设置面板高亮当前档）。 */
export function kitFontScale(): number {
  return kitStyleIsMd3() ? Md3AppTheme.fontScale : HarmonyAppTheme.fontScale;
}

/** 适配层初始化：把 KitConfig 落到包内主题（core 的 KitConfig.fontScale 由这里消费，不再是死字段）。 */
export function kitApplyConfig(config: KitConfig): void {
  if (config.fontScale !== undefined) {
    kitSetFontScale(config.fontScale);
  }
}

/** 色板 id 列表：两包里只有 md3 声明色板子维度（contract 差集：harmony 无 KitSchemeId），故恒取 md3 的表。 */
export const KIT_PALETTES: string[] = paletteList();

/** 色板表拷成 string[]：demo 只认下标与字符串，不依赖 Md3SchemeId 字面量类型。 */
function paletteList(): string[] {
  const out: string[] = [];
  const ids: Md3SchemeId[] = Md3AppTheme.schemeIds;
  for (let i = 0; i < ids.length; i += 1) {
    out.push(ids[i]);
  }
  return out;
}

/** KitMode → md3 包的模式枚举（按成员名映射，不假设数值）。 */
function toMd3Mode(mode: KitMode): Md3KitThemeMode {
  if (mode === KitMode.Light) {
    return Md3KitThemeMode.Light;
  }
  if (mode === KitMode.Dark) {
    return Md3KitThemeMode.Dark;
  }
  return Md3KitThemeMode.System;
}

/** KitMode → 鸿蒙包的模式枚举（两包枚举名相同、取值同序，仍按成员名映射）。 */
function toHarmonyMode(mode: KitMode): HarmonyKitThemeMode {
  if (mode === KitMode.Light) {
    return HarmonyKitThemeMode.Light;
  }
  if (mode === KitMode.Dark) {
    return HarmonyKitThemeMode.Dark;
  }
  return HarmonyKitThemeMode.System;
}

/** 色板下标 → 包内色板 id（越界回落第 0 项；md3 的色板表恒非空）。 */
function toSchemeId(index: number): Md3SchemeId {
  const ids: Md3SchemeId[] = Md3AppTheme.schemeIds;
  if (index >= 0 && index < ids.length) {
    return ids[index];
  }
  return ids[0];
}

/** 当前生效风格是不是 md3：读 AppStorage 的 'kit.style'（与门面各 struct 同一个键，单一真源，不另设开关）。 */
function kitStyleIsMd3(): boolean {
  return (AppStorage.get<string>('kit.style') ?? 'md3') !== 'harmony';
}

/** 生效风格 = md3 时的能力（按真值表现算；styleSwitch 在 dual 恒 true = 切回去的入口必须一直在）。 */
const KIT_CAPS_MD3: KitCaps = {
  material: true,
  elevation: true,
  skeleton: true,
  tooltip: true,
  palettes: true,
  themeMode: true,
  styleSwitch: true,
  wave: true,
  fontScale: true
};

/** 生效风格 = harmony 时的能力（按真值表现算；styleSwitch 在 dual 恒 true = 切回去的入口必须一直在）。 鸿蒙包无 AppMaterial / elevation / 骨架 / 气泡 / 色板 / 进度波浪，故这些项 false。 */
const KIT_CAPS_HARMONY: KitCaps = {
  material: false,
  elevation: false,
  skeleton: false,
  tooltip: false,
  palettes: false,
  themeMode: true,
  styleSwitch: true,
  wave: false,
  fontScale: true
};

/** 能力表（dual）：字段是 getter，在 build() 里读时现算——切风格后设置面板与页签按新风格重判，
 *  harmony 风格下色板 / 材质 / 减少动效三段整段不渲染，而不是渲染成无效控件。 */
class StyleCaps implements KitCaps {
  get material(): boolean {
    return kitStyleIsMd3() ? KIT_CAPS_MD3.material : KIT_CAPS_HARMONY.material;
  }

  get elevation(): boolean {
    return kitStyleIsMd3() ? KIT_CAPS_MD3.elevation : KIT_CAPS_HARMONY.elevation;
  }

  get skeleton(): boolean {
    return kitStyleIsMd3() ? KIT_CAPS_MD3.skeleton : KIT_CAPS_HARMONY.skeleton;
  }

  get tooltip(): boolean {
    return kitStyleIsMd3() ? KIT_CAPS_MD3.tooltip : KIT_CAPS_HARMONY.tooltip;
  }

  get palettes(): boolean {
    return kitStyleIsMd3() ? KIT_CAPS_MD3.palettes : KIT_CAPS_HARMONY.palettes;
  }

  get themeMode(): boolean {
    return kitStyleIsMd3() ? KIT_CAPS_MD3.themeMode : KIT_CAPS_HARMONY.themeMode;
  }

  get styleSwitch(): boolean {
    return kitStyleIsMd3() ? KIT_CAPS_MD3.styleSwitch : KIT_CAPS_HARMONY.styleSwitch;
  }

  get wave(): boolean {
    return kitStyleIsMd3() ? KIT_CAPS_MD3.wave : KIT_CAPS_HARMONY.wave;
  }

  get fontScale(): boolean {
    return kitStyleIsMd3() ? KIT_CAPS_MD3.fontScale : KIT_CAPS_HARMONY.fontScale;
  }
}

/** 当前生效风格的能力表：与单装档同名同形状（KIT_CAPS），但值是现算的。 */
export const KIT_CAPS: KitCaps = new StyleCaps();

/** demo 宿主的页面与设置面板读 'md3.revision' 作跨风格的主题版本号（@StorageProp 只收字面量）；
 * 鸿蒙包 bump 的是 harmony.revision，这里给宿主补一次同名 bump，让页面画布 / 文案跟着重建。 */
function bumpHostRevision(): void {
  const current: number = AppStorage.get<number>('md3.revision') ?? 0;
  AppStorage.setOrCreate<number>('md3.revision', current + 1);
}

/** 页面根主题壳（dual）：md3 侧仍是 KitTheme（负责过渡）；harmony 侧无 provider，靠 setMode + revision bump
 * 让订阅组件重建取色（与单装鸿蒙档一致，无过渡为已知让步）。 */
@Component
export struct KitThemeShell {
  @StorageProp('kit.style') @Watch('onStyleChange') kitShellStyle: string = 'md3';
  @Prop @Watch('onModeChange') mode: KitMode = KitMode.System;
  @Prop paletteIndex: number = 0;
  @Prop reduceMotion: boolean = false;
  @BuilderParam content: () => void = this.emptyContent;

  @Builder
  emptyContent() {
    Column() {
    }
  }

  /** 鸿蒙侧的壳：只给一个满屏容器（本包没有过渡 provider，壳不持状态）。 */
  @Builder
  harmonyHost() {
    Column() {
      this.content()
    }
    .width('100%')
    .height('100%')
  }

  /** md3 侧的壳：paletteIndex / reduceMotion 只在 md3 有效（鸿蒙包无色板、无 motion 入口）。 */
  @Builder
  md3Host() {
    KitTheme({ mode: toMd3Mode(this.mode), scheme: toSchemeId(this.paletteIndex), duration: this.reduceMotion ? 0 : Md3AppTheme.motion.duration.short4 }) {
      this.content()
    }
  }

  aboutToAppear(): void {
    this.syncHarmonyMode();
  }

  onModeChange(propName: string): void {
    this.syncHarmonyMode();
  }

  onStyleChange(propName: string): void {
    this.syncHarmonyMode();
  }

  /** 只在 harmony 生效时把面板的中性 mode 写进 harmony.*（不读也不复制 md3.*，两套状态互不覆盖）。 */
  syncHarmonyMode(): void {
    if (!kitStyleIsMd3()) {
      HarmonyAppTheme.setMode(toHarmonyMode(this.mode));
      bumpHostRevision();
    }
  }

  build() {
    if (kitStyleIsMd3()) {
      this.md3Host()
    } else {
      this.harmonyHost()
    }
  }
}

/** 写入主题模式：只写当前生效包——md3 风格下不碰 harmony.*，反之亦然（两套状态各自保留）。 */
export function kitSetMode(mode: KitMode): void {
  if (kitStyleIsMd3()) {
    Md3AppTheme.setMode(toMd3Mode(mode));
  } else {
    HarmonyAppTheme.setMode(toHarmonyMode(mode));
    bumpHostRevision();
  }
}

/** 系统深浅色是宿主事实（不是用户主题选择）：两包都喂，切换风格后各自的 isDark 才算得对；
 *  用户选择（mode / 色板 / 材质）只写当前生效包，所以这里不等于状态复制。 */
export function kitSetSystemDark(dark: boolean): void {
  Md3AppTheme.setSystemDark(dark);
  HarmonyAppTheme.setSystemDark(dark);
}

/** 底栏材质是否生效：md3 风格走 AppMaterial 判定，harmony 风格恒 false（本包无材质门面）。 */
export function kitMaterialOn(): boolean {
  return kitStyleIsMd3() ? AppMaterial.allows(MaterialRole.Thin) : false;
}

/** 设备是否支持沉浸光感材质（harmony 风格恒 false，面板据此整段不渲染）。 */
export function kitMaterialSupported(): boolean {
  return kitStyleIsMd3() ? AppMaterial.supported() : false;
}

/** 材质总开关当前值（harmony 风格恒 false）。 */
export function kitMaterialEnabled(): boolean {
  return kitStyleIsMd3() ? AppMaterial.isEnabled() : false;
}

/** 开关材质总开关：只有 md3 风格有可写载体，harmony 风格下不动任何键。 */
export function kitSetMaterialEnabled(on: boolean): void {
  if (kitStyleIsMd3()) {
    AppMaterial.setEnabled(on);
  }
}

/** 悬浮底栏样式：harmony 风格或材质不生效返回 undefined = 不设该属性（回落实色背板）。 */
export function kitFloatingTabBarStyle(): FloatingTabBarStyle | undefined {
  if (!kitStyleIsMd3() || !kitMaterialOn()) {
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

/** 材质读数（真实值）：harmony 风格无材质门面，返回空串（设置面板该段不渲染）。 */
export function kitMaterialStateText(): string {
  if (!kitStyleIsMd3()) {
    return '';
  }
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
