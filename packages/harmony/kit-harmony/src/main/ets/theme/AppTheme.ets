/**
 * AppTheme —— 鸿蒙风格包（@arkui-kit/harmony）的主题入口：tokens/styles/harmony.tokens.json 的 ArkTS 只读映射。
 *
 * 与 @arkui-kit/md3 的关系（ADR 0010）：两包**接口一致、只打包不同**。同名的 getter
 * （color / scheme / radius / spacing / typography / strokeWidth）语义与读法完全相同，
 * 差异只在 token 数值与风格 id：本包的 KitStyleId 收窄为**单字面量** 'harmony'，
 * 传另一种风格在类型层就不可达（拆包后风格从运行时切换退化为编译期常量）。
 *
 * 波 0 的边界（只做骨架，不假装做完）：
 *   - 只保留已进包组件真正读取的 getter：color / scheme / radius / spacing / typography / strokeWidth
 *     （波 0 的 KitText / KitDivider / KitIcon），以及波 1 的 KitButton / KitSwitch 按需补上的 state
 *     （只要 disabledContent 一项）。md3 的 elevation / motion / material / 色板子维度 / easingTokens /
 *     分割线角色解析等入口一律**不搬**，等对应组件进包时按需补（不预置空壳）。
 *   - 鸿蒙风格没有色板子维度（一套语义色 × 明暗），所以没有 setScheme / schemeIds。
 *   - 包内**禁自绘**（ADR 0010 §6）：本文件只给数值，不提供任何绘制 / 叠加 / 内容树替换入口。
 *
 * 切换明暗：AppTheme.setMode(KitThemeMode.Dark) 写 'harmony.themeMode' 并 bump 'harmony.revision'；
 * 组件用 @StorageProp('harmony.revision') 订阅后自动重建并重取颜色（与 md3 同一套机制，键名按包隔离）。
 */

/** 明暗三态（与 md3 的 Md3ThemeMode 同值同序；包内命名差异等 contract 波次统一）。 */
export enum KitThemeMode {
  Light = 0,
  Dark = 1,
  System = 2
}

/** 50 个语义色角色（键集与 md3 的 KitColorScheme 完全相同，数值取鸿蒙官方语义色）。 */
export interface KitColorScheme {
  primary: string;
  onPrimary: string;
  primaryContainer: string;
  onPrimaryContainer: string;
  inversePrimary: string;
  secondary: string;
  onSecondary: string;
  secondaryContainer: string;
  onSecondaryContainer: string;
  tertiary: string;
  onTertiary: string;
  tertiaryContainer: string;
  onTertiaryContainer: string;
  error: string;
  onError: string;
  errorContainer: string;
  onErrorContainer: string;
  background: string;
  onBackground: string;
  surface: string;
  onSurface: string;
  surfaceVariant: string;
  onSurfaceVariant: string;
  surfaceTint: string;
  surfaceDim: string;
  surfaceBright: string;
  surfaceContainerLowest: string;
  surfaceContainerLow: string;
  surfaceContainer: string;
  surfaceContainerHigh: string;
  surfaceContainerHighest: string;
  inverseSurface: string;
  inverseOnSurface: string;
  outline: string;
  outlineVariant: string;
  primaryFixed: string;
  primaryFixedDim: string;
  onPrimaryFixed: string;
  onPrimaryFixedVariant: string;
  secondaryFixed: string;
  secondaryFixedDim: string;
  onSecondaryFixed: string;
  onSecondaryFixedVariant: string;
  tertiaryFixed: string;
  tertiaryFixedDim: string;
  onTertiaryFixed: string;
  onTertiaryFixedVariant: string;
  scrim: string;
  shadow: string;
  transparent: string;
}

/**
 * 风格 id：鸿蒙包**只有一个**风格，收窄为单字面量。
 * 与 md3 的 KitStyleId（'md3' | 'harmony-next'）是两个包的编译期常量，不再是运行时分支。
 *
 * @deprecated 0.19.0 起风格的单一真源在 @arkui-kit/core 的 kit.style（风格由 core 持有），本类型只是过渡期
 * 保留的包内常量形状（成员值不变）；新代码不要再依赖它，移除计划见 DEPRECATIONS.md。
 */
export type KitStyleId = 'harmony';

/** 明暗两张色表（鸿蒙风格不声明色板子维度，故只有一套）。 */
export interface KitStyleColors {
  light: KitColorScheme;
  dark: KitColorScheme;
}

/** 50 角色 × 明暗两表（数值与 tokens/styles/harmony.tokens.json 的 color 段逐项一致）。 */
export const HARMONY_COLOR: KitStyleColors = {
  light: {
    primary: '#0A59F7', onPrimary: '#FFFFFF', primaryContainer: '#DCE1FF', onPrimaryContainer: '#00164E',
    inversePrimary: '#B5C4FF', secondary: '#595E72', onSecondary: '#FFFFFF', secondaryContainer: '#DEE1F9',
    onSecondaryContainer: '#161B2C', tertiary: '#64BB5C', onTertiary: '#FFFFFF', tertiaryContainer: '#ADF4A0',
    onTertiaryContainer: '#002202', error: '#E84026', onError: '#FFFFFF', errorContainer: '#FFDAD3',
    onErrorContainer: '#3F0300', background: '#FFFFFF', onBackground: '#E5000000', surface: '#FFFFFF',
    onSurface: '#E5000000', surfaceVariant: '#E5E5EA', onSurfaceVariant: '#99000000', surfaceTint: '#0A59F7',
    surfaceDim: '#F1F3F5', surfaceBright: '#FFFFFF', surfaceContainerLowest: '#FFFFFF', surfaceContainerLow: '#F1F3F5',
    surfaceContainer: '#F1F3F5', surfaceContainerHigh: '#E5E5EA', surfaceContainerHighest: '#D1D1D6', inverseSurface: '#2F3036',
    inverseOnSurface: '#F1F0F7', outline: '#66000000', outlineVariant: '#33000000', primaryFixed: '#DCE1FF',
    primaryFixedDim: '#B5C4FF', onPrimaryFixed: '#00164E', onPrimaryFixedVariant: '#274190', secondaryFixed: '#DEE1F9',
    secondaryFixedDim: '#C2C5DD', onSecondaryFixed: '#161B2C', onSecondaryFixedVariant: '#414659', tertiaryFixed: '#ADF4A0',
    tertiaryFixedDim: '#92D787', onTertiaryFixed: '#002202', onTertiaryFixedVariant: '#0F5212', scrim: '#000000',
    shadow: '#000000', transparent: '#00000000'
  },
  dark: {
    primary: '#317AF7', onPrimary: '#FFFFFF', primaryContainer: '#17448F', onPrimaryContainer: '#D9E2FF',
    inversePrimary: '#355CA8', secondary: '#BFC6DC', onSecondary: '#293042', secondaryContainer: '#404659',
    onSecondaryContainer: '#DBE2F9', tertiary: '#5BA854', onTertiary: '#FFFFFF', tertiaryContainer: '#0E5212',
    onTertiaryContainer: '#ADF4A1', error: '#D94838', onError: '#FFFFFF', errorContainer: '#7D2B21',
    onErrorContainer: '#FFDAD5', background: '#000000', onBackground: '#E5FFFFFF', surface: '#000000',
    onSurface: '#E5FFFFFF', surfaceVariant: '#202224', onSurfaceVariant: '#99FFFFFF', surfaceTint: '#317AF7',
    surfaceDim: '#191A1C', surfaceBright: '#2E3033', surfaceContainerLowest: '#000000', surfaceContainerLow: '#191A1C',
    surfaceContainer: '#191A1C', surfaceContainerHigh: '#202224', surfaceContainerHighest: '#2E3033', inverseSurface: '#E2E2E9',
    inverseOnSurface: '#2F3036', outline: '#66FFFFFF', outlineVariant: '#33FFFFFF', primaryFixed: '#D9E2FF',
    primaryFixedDim: '#AFC6FF', onPrimaryFixed: '#001944', onPrimaryFixedVariant: '#17448F', secondaryFixed: '#DBE2F9',
    secondaryFixedDim: '#BFC6DC', onSecondaryFixed: '#141B2C', onSecondaryFixedVariant: '#404659', tertiaryFixed: '#ADF4A1',
    tertiaryFixedDim: '#92D787', onTertiaryFixed: '#002202', onTertiaryFixedVariant: '#0E5212', scrim: '#000000',
    shadow: '#000000', transparent: '#00000000'
  }
};

export interface KitRadius {
  none: number;
  xs: number;
  sm: number;
  md: number;
  lg: number;
  xl: number;
  full: number;
}

export interface KitSpacing {
  xs: number;
  sm: number;
  md: number;
  lg: number;
  xl: number;
  xxl: number;
}

export interface KitTypeScale {
  size: number;
  lineHeight: number;
  /** 字距（vp）。 */
  tracking: number;
  weight: number;
  /** 字体族：波 0 为 ''（走系统默认 HarmonyOS Sans），组件不调用 fontFamily。 */
  fontFamily: string;
}

export interface KitTypography {
  displayLarge: KitTypeScale;
  displayMedium: KitTypeScale;
  displaySmall: KitTypeScale;
  headlineLarge: KitTypeScale;
  headlineMedium: KitTypeScale;
  headlineSmall: KitTypeScale;
  titleLarge: KitTypeScale;
  titleMedium: KitTypeScale;
  titleSmall: KitTypeScale;
  bodyLarge: KitTypeScale;
  bodyMedium: KitTypeScale;
  bodySmall: KitTypeScale;
  labelLarge: KitTypeScale;
  labelMedium: KitTypeScale;
  labelSmall: KitTypeScale;
}

/**
 * 状态透明度（tokens state 段）：本包只暴露组件真正用到的一项，不预置整段空壳。
 * 禁用态用 state.disabledContent（0.38），组件里不写裸 opacity 字面量。
 */
export interface KitState {
  /** 禁用内容 / 整体降透明度（state.disabledContent）。 */
  disabledContent: number;
}

/** 圆角：官方档 4/8/16/20/32 → xs/sm/md/lg/xl（与 harmony-next.tokens.json 的 radius 段一致）。 */
const RADIUS: KitRadius = { none: 0, xs: 4, sm: 8, md: 16, lg: 20, xl: 32, full: 9999 };

/** 间距：4/8 网格，xs…xxl = 4/8/12/16/24/32。 */
const SPACING: KitSpacing = { xs: 4, sm: 8, md: 12, lg: 16, xl: 24, xxl: 32 };

/** 字阶：官方 15 档字号/字重；行高与字距官方未定义（按字号 1.15-1.4 档给出，与 md3 包同一组非权威值）。 */
const TYPOGRAPHY: KitTypography = {
  displayLarge: { size: 56, lineHeight: 64, tracking: 0, weight: 300, fontFamily: '' },
  displayMedium: { size: 48, lineHeight: 56, tracking: 0, weight: 300, fontFamily: '' },
  displaySmall: { size: 38, lineHeight: 46, tracking: 0, weight: 300, fontFamily: '' },
  headlineLarge: { size: 30, lineHeight: 38, tracking: 0, weight: 700, fontFamily: '' },
  headlineMedium: { size: 24, lineHeight: 32, tracking: 0, weight: 700, fontFamily: '' },
  headlineSmall: { size: 20, lineHeight: 28, tracking: 0, weight: 700, fontFamily: '' },
  titleLarge: { size: 18, lineHeight: 26, tracking: 0, weight: 500, fontFamily: '' },
  titleMedium: { size: 16, lineHeight: 24, tracking: 0, weight: 500, fontFamily: '' },
  titleSmall: { size: 14, lineHeight: 22, tracking: 0, weight: 500, fontFamily: '' },
  bodyLarge: { size: 16, lineHeight: 24, tracking: 0, weight: 400, fontFamily: '' },
  bodyMedium: { size: 14, lineHeight: 22, tracking: 0, weight: 400, fontFamily: '' },
  bodySmall: { size: 12, lineHeight: 20, tracking: 0, weight: 400, fontFamily: '' },
  labelLarge: { size: 12, lineHeight: 18, tracking: 0, weight: 500, fontFamily: '' },
  labelMedium: { size: 10, lineHeight: 16, tracking: 0, weight: 500, fontFamily: '' },
  labelSmall: { size: 10, lineHeight: 16, tracking: 0, weight: 500, fontFamily: '' }
};

/** 鸿蒙风格的控件描边 / 分割线是 1vp（elevation.divider.width = 1，见 tokens 的 elevation 段）。 */
const DIVIDER_WIDTH: number = 1;

/** 状态透明度：tokens state.disabledContent（0.38）。 */
const STATE: KitState = { disabledContent: 0.38 };

/** 'harmony.revision'：主题版本号。setMode / setSystemDark 都会 +1。键名按包隔离，避免与 md3 互相触发重建。 */
const KEY_REVISION: string = 'harmony.revision';
/** 'harmony.themeMode'：AppStorage 里存 KitThemeMode 的数值。 */
const KEY_MODE: string = 'harmony.themeMode';
/** 'harmony.systemDark'：宿主同步的系统深浅色。 */
const KEY_SYSTEM_DARK: string = 'harmony.systemDark';
/** 'harmony.systemFontScale'：宿主把系统字号放大倍数（Configuration.fontSizeScale）写进来，用于「叠加后封顶」。 */
const KEY_SYSTEM_FONT_SCALE: string = 'harmony.systemFontScale';

/**
 * 字号倍数（typography 缩放钩子）的三条边界（与 md3 同口径）：
 *   - FONT_SCALE_MIN / FONT_SCALE_MAX：库级倍数自身的合法区间；
 *   - FONT_SCALE_TOTAL_MAX：库级 × 系统级 叠加后的总倍数上限。系统级设置是用户权利，本库不改写它，
 *     只在叠加超限时压低库级因子，避免双重放大。
 */
const FONT_SCALE_MIN: number = 0.8;
const FONT_SCALE_MAX: number = 2;
const FONT_SCALE_TOTAL_MAX: number = 2;

const STYLE_IDS: KitStyleId[] = ['harmony'];

export class AppTheme {
  /** 组件订阅用的版本号 key（@StorageProp 只接受字符串字面量，这里给文档与宿主用）。 */
  static readonly revisionKey: string = KEY_REVISION;
  static readonly modeKey: string = KEY_MODE;
  static readonly systemDarkKey: string = KEY_SYSTEM_DARK;

  /** 唯一明暗切换点（Light / Dark / System）。 */
  static setMode(mode: KitThemeMode): void {
    AppStorage.setOrCreate<number>(KEY_MODE, mode);
    AppTheme.bump();
  }

  /** 宿主在系统深浅色变化时调用。 */
  static setSystemDark(dark: boolean): void {
    AppStorage.setOrCreate<boolean>(KEY_SYSTEM_DARK, dark);
    AppTheme.bump();
  }

  static get mode(): KitThemeMode {
    const raw = AppStorage.get<number>(KEY_MODE);
    if (raw === undefined) {
      return KitThemeMode.System;
    }
    return raw === KitThemeMode.Dark ? KitThemeMode.Dark
      : raw === KitThemeMode.Light ? KitThemeMode.Light : KitThemeMode.System;
  }

  static get isDark(): boolean {
    const mode = AppTheme.mode;
    if (mode === KitThemeMode.Dark) {
      return true;
    }
    if (mode === KitThemeMode.Light) {
      return false;
    }
    return AppStorage.get<boolean>(KEY_SYSTEM_DARK) ?? false;
  }

  /** 风格 id：编译期常量（本包只有一个风格）。 */
  static get style(): KitStyleId {
    return STYLE_IDS[0];
  }

  /** 可选风格 id 列表：恒为一项，保留接口形状与 md3 一致。 */
  static get styleIds(): KitStyleId[] {
    return STYLE_IDS;
  }

  /** 当前颜色 = 明暗查表（无风格分支、无色板分支）。 */
  static get color(): KitColorScheme {
    return AppTheme.isDark ? HARMONY_COLOR.dark : HARMONY_COLOR.light;
  }

  /**
   * 组件内取色：必须把 @StorageProp('harmony.revision') 的值传进来（建立重建依赖）。
   * revision < 0 是既有约定（md3 用它取深色表），本包同样保留。
   */
  static scheme(revision: number): KitColorScheme {
    return revision < 0 ? HARMONY_COLOR.dark : AppTheme.color;
  }

  static get radius(): KitRadius {
    return RADIUS;
  }

  static get spacing(): KitSpacing {
    return SPACING;
  }

  /**
   * 排版 token：乘库级字号倍数（唯一收口——组件一行不改，全部经这里取）。
   * 乘的是 size 与 lineHeight；tracking / weight / fontFamily 不随倍数变（倍数只放大字号与行高）。
   */
  static get typography(): KitTypography {
    return AppTheme.scaledTypography(TYPOGRAPHY, AppTheme.fontScale);
  }

  /**
   * 库级字号倍数（用户 / 宿主的显式选择）：1 = 恒等，缺省 1。
   * 与系统级放大是乘法关系（fp 单位自带系统缩放）：系统设置照常生效，本库只在叠加超限时压低自己的因子。
   */
  private static fontScaleValue: number = 1;

  /** 设库级字号倍数（越界按 [0.8, 2] 收口、非数回落 1），改后 bump 让订阅 'harmony.revision' 的组件重建。 */
  static setFontScale(scale: number): void {
    AppTheme.fontScaleValue = AppTheme.clampFactor(scale);
    AppTheme.bump();
  }

  /** 宿主同步系统字号放大倍数（读 Configuration.fontSizeScale 后传进来）；缺省按 1 处理。 */
  static setSystemFontScale(scale: number): void {
    AppStorage.setOrCreate<number>(KEY_SYSTEM_FONT_SCALE, scale);
    AppTheme.bump();
  }

  /** 生效的字号倍数：库级因子 × 系统因子，叠加超过总上限时压低库级因子（防双重放大）。 */
  static get fontScale(): number {
    const base: number = AppTheme.clampFactor(AppTheme.fontScaleValue);
    const system: number = AppTheme.systemFontScale();
    const total: number = base * system;
    if (total <= FONT_SCALE_TOTAL_MAX) {
      return base;
    }
    return FONT_SCALE_TOTAL_MAX / system;
  }

  /** 库级因子收口：非正数 / 非法值回落 1，越界取边界。 */
  private static clampFactor(scale: number): number {
    if (!(scale > 0)) {
      return 1;
    }
    if (scale < FONT_SCALE_MIN) {
      return FONT_SCALE_MIN;
    }
    if (scale > FONT_SCALE_MAX) {
      return FONT_SCALE_MAX;
    }
    return scale;
  }

  private static systemFontScale(): number {
    const raw: number | undefined = AppStorage.get<number>(KEY_SYSTEM_FONT_SCALE);
    if (raw === undefined || !(raw > 0)) {
      return 1;
    }
    return raw;
  }

  /** 一档排版 × 倍数：只缩放 size / lineHeight，其余字段原样。 */
  private static scaleType(t: KitTypeScale, s: number): KitTypeScale {
    return {
      size: t.size * s,
      lineHeight: t.lineHeight * s,
      tracking: t.tracking,
      weight: t.weight,
      fontFamily: t.fontFamily
    };
  }

  /** 整张排版表 × 倍数：逐档都走 scaleType（没有任何一档直通原值，否则那档就不随倍数变）。 */
  private static scaledTypography(src: KitTypography, s: number): KitTypography {
    if (s === 1) {
      return src;
    }
    return {
      displayLarge: AppTheme.scaleType(src.displayLarge, s),
      displayMedium: AppTheme.scaleType(src.displayMedium, s),
      displaySmall: AppTheme.scaleType(src.displaySmall, s),
      headlineLarge: AppTheme.scaleType(src.headlineLarge, s),
      headlineMedium: AppTheme.scaleType(src.headlineMedium, s),
      headlineSmall: AppTheme.scaleType(src.headlineSmall, s),
      titleLarge: AppTheme.scaleType(src.titleLarge, s),
      titleMedium: AppTheme.scaleType(src.titleMedium, s),
      titleSmall: AppTheme.scaleType(src.titleSmall, s),
      bodyLarge: AppTheme.scaleType(src.bodyLarge, s),
      bodyMedium: AppTheme.scaleType(src.bodyMedium, s),
      bodySmall: AppTheme.scaleType(src.bodySmall, s),
      labelLarge: AppTheme.scaleType(src.labelLarge, s),
      labelMedium: AppTheme.scaleType(src.labelMedium, s),
      labelSmall: AppTheme.scaleType(src.labelSmall, s)
    };
  }

  /** 控件描边 / 分割线线宽（vp）：鸿蒙风格恒 1，组件里不写字面量。 */
  static get strokeWidth(): number {
    return DIVIDER_WIDTH;
  }

  /** 状态透明度（禁用态等）；当前只有 disabledContent 一项被组件使用。 */
  static get state(): KitState {
    return STATE;
  }

  private static bump(): void {
    const raw = AppStorage.get<number>(KEY_REVISION);
    AppStorage.setOrCreate<number>(KEY_REVISION, (raw === undefined ? 0 : raw) + 1);
  }
}
