/**
 * AppTheme —— MD3 主题入口（tokens/styles/md3.tokens.json 的 ArkTS 只读映射）。
 *
 * 约定：
 *   - 颜色/圆角/间距/字号/阴影/动效全部来自 token，组件里不许再写字面量；
 *   - 对外只暴露只读访问：AppTheme.color.primary / AppTheme.radius.lg / AppTheme.typography.titleMedium …
 *   - 切明暗只改一处：AppTheme.setMode(Md3ThemeMode.Dark)。切换会 bump 'md3.revision'，
 *     组件用 @StorageProp('md3.revision') 订阅后自动重建并重取颜色。
 *   - 色板与明暗正交：setScheme('green') 只换「哪套色板」，setMode(...) 只换「light/dark」，
 *     二者各自 bump 'md3.revision'；AppTheme.color = SCHEMES[schemeId][isDark ? dark : light]。
 *   - 四套色板（default / green / blue / orange）是 tokens.schemes 的静态预生成表，构建期编译进
 *     常量（见下方 gen-schemes 生成块），不做运行时 seed 派生，tokens 不随包发布。
 *   - 风格（style）是第三个维度：'md3' 是唯一已实现的风格（KitStyleId）。setStyle(id) 写
 *     'md3.style' 并 bump 'md3.revision'；色板只在 style='md3' 下有效（其它风格回落自己的默认色板）。
 *     换风格同样只换 token 表 + theme 映射表，组件契约不动。
 *   - 透明度不许写字面量（spec §8.3 K4）：遮罩与禁用/按压态一律取 AppTheme.state.*。
 *   - 要过渡动画用 AppTheme.setModeAnimated(uiContext, mode) 或 KitTheme provider：平台没有
 *     「主题切换专用动画」，animateTo 只对闭包内的状态变化插值，所以 setMode 必须包进闭包。
 *   - tokens 改动后本文件的常量要同步（1:1 对应，README 的 token 表是校验口径）；
 *     生成块由 scripts/gen-schemes.mjs 重写，其 --check 模式在 build.sh 里拦漂移。
 */
import { curves, UIContext } from '@kit.ArkUI';

export enum Md3ThemeMode {
  Light = 0,
  Dark = 1,
  System = 2
}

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
 * @deprecated 仅为兼容旧代码，v0.5.0 起移除；新代码用 `KitColorScheme`。
 * 「类型中性化」于 0.3.0 完成；组件名于 0.4.0 一并中性化（见 CHANGELOG）。
 */
export type Md3ColorScheme = KitColorScheme;

/**
 * 色板 id。风格（style）与色板（palette）是两件事：MD3 是唯一实现的风格，四套色板都是 MD3 风格
 * 自带的颜色；不要在这里加「另一种风格」的 id。
 */
export type Md3SchemeId = 'default' | 'green' | 'blue' | 'orange';

/** 色板 id 的类型中性别名（与 Md3SchemeId 同一值集）；新代码用这个名字。 */
export type KitSchemeId = Md3SchemeId;

/**
 * 风格 id（类型中性）：'md3'（第一套）与 'harmony-next'（鸿蒙 NEXT 风格，第二套，token-only 数值对齐）。
 * 新增风格 = 新 token 表 + theme 映射表，组件契约不动；不要在这里加色板 id ——
 * 色板是同一风格内的配色变体（见 Md3SchemeId / KitSchemeId），只在 style='md3' 下有效。
 */
export type KitStyleId = 'md3' | 'harmony-next';

// ==== gen-schemes:begin（由 scripts/gen-schemes.mjs 生成，勿手改）====
/** 一套色板：id + light/dark 两张 48 语义色表（+ scrim/shadow/transparent 扩展）。 */
export interface Md3SchemeEntry {
  id: Md3SchemeId;
  light: Md3ColorScheme;
  dark: Md3ColorScheme;
}

/** 色板 id 顺序（面板展示、校验都按这个顺序）。 */
export const SCHEME_IDS: Md3SchemeId[] = ['default', 'green', 'blue', 'orange'];

/** 查表真源：AppTheme.color = SCHEMES[schemeId][isDark ? dark : light]。 */
export const SCHEMES: Md3SchemeEntry[] = [
  {
    id: 'default',
    light: {
      primary: '#6750A4', onPrimary: '#FFFFFF', primaryContainer: '#EADDFF', onPrimaryContainer: '#21005D',
      inversePrimary: '#D0BCFF', secondary: '#625B71', onSecondary: '#FFFFFF', secondaryContainer: '#E8DEF8',
      onSecondaryContainer: '#1D192B', tertiary: '#7D5260', onTertiary: '#FFFFFF', tertiaryContainer: '#FFD8E4',
      onTertiaryContainer: '#31111D', error: '#B3261E', onError: '#FFFFFF', errorContainer: '#F9DEDC',
      onErrorContainer: '#410E0B', background: '#FEF7FF', onBackground: '#1D1B20', surface: '#FEF7FF',
      onSurface: '#1D1B20', surfaceVariant: '#E7E0EC', onSurfaceVariant: '#49454F', surfaceTint: '#6750A4',
      surfaceDim: '#DED8E1', surfaceBright: '#FEF7FF', surfaceContainerLowest: '#FFFFFF', surfaceContainerLow: '#F7F2FA',
      surfaceContainer: '#F3EDF7', surfaceContainerHigh: '#ECE6F0', surfaceContainerHighest: '#E6E0E9', inverseSurface: '#322F35',
      inverseOnSurface: '#F5EFF7', outline: '#79747E', outlineVariant: '#CAC4D0', primaryFixed: '#EADDFF',
      primaryFixedDim: '#D0BCFF', onPrimaryFixed: '#21005D', onPrimaryFixedVariant: '#4F378B', secondaryFixed: '#E8DEF8',
      secondaryFixedDim: '#CCC2DC', onSecondaryFixed: '#1D192B', onSecondaryFixedVariant: '#4A4458', tertiaryFixed: '#FFD8E4',
      tertiaryFixedDim: '#EFB8C8', onTertiaryFixed: '#31111D', onTertiaryFixedVariant: '#633B48', scrim: '#000000',
      shadow: '#000000', transparent: '#00000000'
    },
    dark: {
      primary: '#D0BCFF', onPrimary: '#381E72', primaryContainer: '#4F378B', onPrimaryContainer: '#EADDFF',
      inversePrimary: '#6750A4', secondary: '#CCC2DC', onSecondary: '#332D41', secondaryContainer: '#4A4458',
      onSecondaryContainer: '#E8DEF8', tertiary: '#EFB8C8', onTertiary: '#492532', tertiaryContainer: '#633B48',
      onTertiaryContainer: '#FFD8E4', error: '#F2B8B5', onError: '#601410', errorContainer: '#8C1D18',
      onErrorContainer: '#F9DEDC', background: '#141218', onBackground: '#E6E0E9', surface: '#141218',
      onSurface: '#E6E0E9', surfaceVariant: '#49454F', onSurfaceVariant: '#CAC4D0', surfaceTint: '#D0BCFF',
      surfaceDim: '#141218', surfaceBright: '#3B383E', surfaceContainerLowest: '#0F0D13', surfaceContainerLow: '#1D1B20',
      surfaceContainer: '#211F26', surfaceContainerHigh: '#2B2930', surfaceContainerHighest: '#36343B', inverseSurface: '#E6E0E9',
      inverseOnSurface: '#322F35', outline: '#938F99', outlineVariant: '#49454F', primaryFixed: '#EADDFF',
      primaryFixedDim: '#D0BCFF', onPrimaryFixed: '#21005D', onPrimaryFixedVariant: '#4F378B', secondaryFixed: '#E8DEF8',
      secondaryFixedDim: '#CCC2DC', onSecondaryFixed: '#1D192B', onSecondaryFixedVariant: '#4A4458', tertiaryFixed: '#FFD8E4',
      tertiaryFixedDim: '#EFB8C8', onTertiaryFixed: '#31111D', onTertiaryFixedVariant: '#633B48', scrim: '#000000',
      shadow: '#000000', transparent: '#00000000'
    }
  },
  {
    id: 'green',
    light: {
      primary: '#276C2B', onPrimary: '#FFFFFF', primaryContainer: '#ABF5A3', onPrimaryContainer: '#002204',
      inversePrimary: '#8FD889', secondary: '#52634F', onSecondary: '#FFFFFF', secondaryContainer: '#D5E8CE',
      onSecondaryContainer: '#111F0F', tertiary: '#38656A', onTertiary: '#FFFFFF', tertiaryContainer: '#BCEBF0',
      onTertiaryContainer: '#002023', error: '#B3261E', onError: '#FFFFFF', errorContainer: '#F9DEDC',
      onErrorContainer: '#410E0B', background: '#F7FBF1', onBackground: '#191D17', surface: '#F7FBF1',
      onSurface: '#191D17', surfaceVariant: '#DEE5D8', onSurfaceVariant: '#424940', surfaceTint: '#276C2B',
      surfaceDim: '#D8DBD2', surfaceBright: '#F7FBF1', surfaceContainerLowest: '#FFFFFF', surfaceContainerLow: '#F1F5EB',
      surfaceContainer: '#ECEFE6', surfaceContainerHigh: '#E6E9E0', surfaceContainerHighest: '#E0E4DB', inverseSurface: '#2D322C',
      inverseOnSurface: '#EFF2E9', outline: '#8C9388', outlineVariant: '#C2C9BD', primaryFixed: '#ABF5A3',
      primaryFixedDim: '#8FD889', onPrimaryFixed: '#002204', onPrimaryFixedVariant: '#075315', secondaryFixed: '#D5E8CE',
      secondaryFixedDim: '#BACCB3', onSecondaryFixed: '#111F0F', onSecondaryFixedVariant: '#3B4B38', tertiaryFixed: '#BCEBF0',
      tertiaryFixedDim: '#A0CFD4', onTertiaryFixed: '#002023', onTertiaryFixedVariant: '#1F4D52', scrim: '#000000',
      shadow: '#000000', transparent: '#00000000'
    },
    dark: {
      primary: '#8FD889', onPrimary: '#00390A', primaryContainer: '#075315', onPrimaryContainer: '#ABF5A3',
      inversePrimary: '#276C2B', secondary: '#BACCB3', onSecondary: '#253423', secondaryContainer: '#3B4B38',
      onSecondaryContainer: '#D5E8CE', tertiary: '#A0CFD4', onTertiary: '#00363B', tertiaryContainer: '#1F4D52',
      onTertiaryContainer: '#BCEBF0', error: '#F2B8B5', onError: '#601410', errorContainer: '#8C1D18',
      onErrorContainer: '#F9DEDC', background: '#10140F', onBackground: '#E0E4DB', surface: '#10140F',
      onSurface: '#E0E4DB', surfaceVariant: '#424940', onSurfaceVariant: '#C2C9BD', surfaceTint: '#8FD889',
      surfaceDim: '#10140F', surfaceBright: '#363A34', surfaceContainerLowest: '#0B0F0A', surfaceContainerLow: '#191D17',
      surfaceContainer: '#1D211B', surfaceContainerHigh: '#272B25', surfaceContainerHighest: '#323630', inverseSurface: '#E0E4DB',
      inverseOnSurface: '#2D322C', outline: '#8C9388', outlineVariant: '#424940', primaryFixed: '#ABF5A3',
      primaryFixedDim: '#8FD889', onPrimaryFixed: '#002204', onPrimaryFixedVariant: '#075315', secondaryFixed: '#D5E8CE',
      secondaryFixedDim: '#BACCB3', onSecondaryFixed: '#111F0F', onSecondaryFixedVariant: '#3B4B38', tertiaryFixed: '#BCEBF0',
      tertiaryFixedDim: '#A0CFD4', onTertiaryFixed: '#002023', onTertiaryFixedVariant: '#1F4D52', scrim: '#000000',
      shadow: '#000000', transparent: '#00000000'
    }
  },
  {
    id: 'blue',
    light: {
      primary: '#1F5FA6', onPrimary: '#FFFFFF', primaryContainer: '#D4E3FF', onPrimaryContainer: '#001C3A',
      inversePrimary: '#A5C8FF', secondary: '#545F71', onSecondary: '#FFFFFF', secondaryContainer: '#D8E3F8',
      onSecondaryContainer: '#111C2B', tertiary: '#6E5676', onTertiary: '#FFFFFF', tertiaryContainer: '#F7D8FF',
      onTertiaryContainer: '#271430', error: '#B3261E', onError: '#FFFFFF', errorContainer: '#F9DEDC',
      onErrorContainer: '#410E0B', background: '#F9F9FF', onBackground: '#191C20', surface: '#F9F9FF',
      onSurface: '#191C20', surfaceVariant: '#E0E2EC', onSurfaceVariant: '#43474E', surfaceTint: '#1F5FA6',
      surfaceDim: '#D9DAE0', surfaceBright: '#F9F9FF', surfaceContainerLowest: '#FFFFFF', surfaceContainerLow: '#F3F3FA',
      surfaceContainer: '#EDEDF4', surfaceContainerHigh: '#E7E8EE', surfaceContainerHighest: '#E1E2E9', inverseSurface: '#2E3035',
      inverseOnSurface: '#F0F0F7', outline: '#8D9199', outlineVariant: '#C3C6CF', primaryFixed: '#D4E3FF',
      primaryFixedDim: '#A5C8FF', onPrimaryFixed: '#001C3A', onPrimaryFixedVariant: '#004786', secondaryFixed: '#D8E3F8',
      secondaryFixedDim: '#BCC7DC', onSecondaryFixed: '#111C2B', onSecondaryFixedVariant: '#3D4758', tertiaryFixed: '#F7D8FF',
      tertiaryFixedDim: '#DABDE2', onTertiaryFixed: '#271430', onTertiaryFixedVariant: '#553F5D', scrim: '#000000',
      shadow: '#000000', transparent: '#00000000'
    },
    dark: {
      primary: '#A5C8FF', onPrimary: '#00315F', primaryContainer: '#004786', onPrimaryContainer: '#D4E3FF',
      inversePrimary: '#1F5FA6', secondary: '#BCC7DC', onSecondary: '#273141', secondaryContainer: '#3D4758',
      onSecondaryContainer: '#D8E3F8', tertiary: '#DABDE2', onTertiary: '#3D2846', tertiaryContainer: '#553F5D',
      onTertiaryContainer: '#F7D8FF', error: '#F2B8B5', onError: '#601410', errorContainer: '#8C1D18',
      onErrorContainer: '#F9DEDC', background: '#111318', onBackground: '#E1E2E9', surface: '#111318',
      onSurface: '#E1E2E9', surfaceVariant: '#43474E', onSurfaceVariant: '#C3C6CF', surfaceTint: '#A5C8FF',
      surfaceDim: '#111318', surfaceBright: '#37393E', surfaceContainerLowest: '#0C0E13', surfaceContainerLow: '#191C20',
      surfaceContainer: '#1D2024', surfaceContainerHigh: '#282A2F', surfaceContainerHighest: '#32353A', inverseSurface: '#E1E2E9',
      inverseOnSurface: '#2E3035', outline: '#8D9199', outlineVariant: '#43474E', primaryFixed: '#D4E3FF',
      primaryFixedDim: '#A5C8FF', onPrimaryFixed: '#001C3A', onPrimaryFixedVariant: '#004786', secondaryFixed: '#D8E3F8',
      secondaryFixedDim: '#BCC7DC', onSecondaryFixed: '#111C2B', onSecondaryFixedVariant: '#3D4758', tertiaryFixed: '#F7D8FF',
      tertiaryFixedDim: '#DABDE2', onTertiaryFixed: '#271430', onTertiaryFixedVariant: '#553F5D', scrim: '#000000',
      shadow: '#000000', transparent: '#00000000'
    }
  },
  {
    id: 'orange',
    light: {
      primary: '#954A03', onPrimary: '#FFFFFF', primaryContainer: '#FFDCC6', onPrimaryContainer: '#311300',
      inversePrimary: '#FFB786', secondary: '#755846', onSecondary: '#FFFFFF', secondaryContainer: '#FFDCC6',
      onSecondaryContainer: '#2B1708', tertiary: '#606134', onTertiary: '#FFFFFF', tertiaryContainer: '#E5E6AD',
      onTertiaryContainer: '#1C1D00', error: '#B3261E', onError: '#FFFFFF', errorContainer: '#F9DEDC',
      onErrorContainer: '#410E0B', background: '#FFF8F5', onBackground: '#221A15', surface: '#FFF8F5',
      onSurface: '#221A15', surfaceVariant: '#F4DED3', onSurfaceVariant: '#52443C', surfaceTint: '#954A03',
      surfaceDim: '#E7D7CE', surfaceBright: '#FFF8F5', surfaceContainerLowest: '#FFFFFF', surfaceContainerLow: '#FFF1EA',
      surfaceContainer: '#FCEBE2', surfaceContainerHigh: '#F6E5DC', surfaceContainerHighest: '#F0DFD7', inverseSurface: '#382E29',
      inverseOnSurface: '#FEEDE5', outline: '#9F8D83', outlineVariant: '#D7C3B7', primaryFixed: '#FFDCC6',
      primaryFixedDim: '#FFB786', onPrimaryFixed: '#311300', onPrimaryFixedVariant: '#723600', secondaryFixed: '#FFDCC6',
      secondaryFixedDim: '#E5BFA8', onSecondaryFixed: '#2B1708', onSecondaryFixedVariant: '#5B4130', tertiaryFixed: '#E5E6AD',
      tertiaryFixedDim: '#C9CA93', onTertiaryFixed: '#1C1D00', onTertiaryFixedVariant: '#48491F', scrim: '#000000',
      shadow: '#000000', transparent: '#00000000'
    },
    dark: {
      primary: '#FFB786', onPrimary: '#502400', primaryContainer: '#723600', onPrimaryContainer: '#FFDCC6',
      inversePrimary: '#954A03', secondary: '#E5BFA8', onSecondary: '#422B1B', secondaryContainer: '#5B4130',
      onSecondaryContainer: '#FFDCC6', tertiary: '#C9CA93', onTertiary: '#31320A', tertiaryContainer: '#48491F',
      onTertiaryContainer: '#E5E6AD', error: '#F2B8B5', onError: '#601410', errorContainer: '#8C1D18',
      onErrorContainer: '#F9DEDC', background: '#19120D', onBackground: '#F0DFD7', surface: '#19120D',
      onSurface: '#F0DFD7', surfaceVariant: '#52443C', onSurfaceVariant: '#D7C3B7', surfaceTint: '#FFB786',
      surfaceDim: '#19120D', surfaceBright: '#413731', surfaceContainerLowest: '#140D08', surfaceContainerLow: '#221A15',
      surfaceContainer: '#261E19', surfaceContainerHigh: '#312823', surfaceContainerHighest: '#3D332D', inverseSurface: '#F0DFD7',
      inverseOnSurface: '#382E29', outline: '#9F8D83', outlineVariant: '#52443C', primaryFixed: '#FFDCC6',
      primaryFixedDim: '#FFB786', onPrimaryFixed: '#311300', onPrimaryFixedVariant: '#723600', secondaryFixed: '#FFDCC6',
      secondaryFixedDim: '#E5BFA8', onSecondaryFixed: '#2B1708', onSecondaryFixedVariant: '#5B4130', tertiaryFixed: '#E5E6AD',
      tertiaryFixedDim: '#C9CA93', onTertiaryFixed: '#1C1D00', onTertiaryFixedVariant: '#48491F', scrim: '#000000',
      shadow: '#000000', transparent: '#00000000'
    }
  }
];
// ==== gen-schemes:end ====

export interface KitRadius {
  none: number;
  xs: number;
  sm: number;
  md: number;
  lg: number;
  xl: number;
  full: number;
}

/** @deprecated 仅为兼容旧代码，v0.5.0 起移除；新代码用 `KitRadius`。 */
export type Md3Radius = KitRadius;

export interface KitSpacing {
  xs: number;
  sm: number;
  md: number;
  lg: number;
  xl: number;
  xxl: number;
}

/** @deprecated 仅为兼容旧代码，v0.5.0 起移除；新代码用 `KitSpacing`。 */
export type Md3Spacing = KitSpacing;

export interface KitTypeScale {
  size: number;
  lineHeight: number;
  /** 字距（vp，官方 md.sys.typescale.<tier>.tracking；1rem = 16vp）。 */
  tracking: number;
  weight: number;
  /**
   * 字体族（#47 能力字段）：md3 与 harmony-next 本笔均为 ''，组件不调用 fontFamily 即走系统默认字体。
   * 鸿蒙系统默认字体已是 HarmonyOS Sans；换成非内置字体需 registerFont + 字体文件，不在本笔范围。
   */
  fontFamily: string;
}

/** @deprecated 仅为兼容旧代码，v0.5.0 起移除；新代码用 `KitTypeScale`。 */
export type Md3TypeScale = KitTypeScale;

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

/** @deprecated 仅为兼容旧代码，v0.5.0 起移除；新代码用 `KitTypography`。 */
export type Md3Typography = KitTypography;

export interface KitShadow {
  /** 模糊半径（ArkUI shadow radius；官方 elevation key shadow 的 blur）。 */
  radius: number;
  offsetY: number;
  /** 官方 elevation 阴影不透明度（key shadow opacity: 0.3）；color 已按此预乘 alpha。 */
  opacity: number;
  color: string;
}

/** @deprecated 仅为兼容旧代码，v0.5.0 起移除；新代码用 `KitShadow`。 */
export type Md3Shadow = KitShadow;

/** 分割线（#47 能力字段）：elevation 段不分明暗，color 存颜色角色名，实际色由 AppTheme.dividerColor() 现算。 */
export interface KitDividerToken {
  /** 线宽（vp）；md3 恒 0 = 不画分割线。 */
  width: number;
  /** 颜色角色名（outlineVariant 等）或直接色值；角色名经 AppTheme.dividerColor() 解析。 */
  color: string;
}

/** 一档高度：阴影几何 + 该档的分割线。 */
export interface KitElevationLevel extends KitShadow {
  divider: KitDividerToken;
}

export interface KitElevation {
  level0: KitElevationLevel;
  level1: KitElevationLevel;
  level2: KitElevationLevel;
  level3: KitElevationLevel;
  level4: KitElevationLevel;
  level5: KitElevationLevel;
}

/** @deprecated 仅为兼容旧代码，v0.5.0 起移除；新代码用 `KitElevation`。 */
export type Md3Elevation = KitElevation;

/** 官方 md.sys.motion.easing：10 条 cubic-bezier，全部用 curves.cubicBezierCurve 精确构造。 */
export interface KitCurves {
  emphasized: ICurve;
  emphasizedAccelerate: ICurve;
  emphasizedDecelerate: ICurve;
  legacy: ICurve;
  legacyAccelerate: ICurve;
  legacyDecelerate: ICurve;
  linear: ICurve;
  standard: ICurve;
  standardAccelerate: ICurve;
  standardDecelerate: ICurve;
}

/** @deprecated 仅为兼容旧代码，v0.5.0 起移除；新代码用 `KitCurves`。 */
export type Md3Curves = KitCurves;

/** 弹簧参数（#47）：harmony-next 用 spring 表达 easing，喂 `curves.springMotion()`。 */
export interface KitSpringSpec {
  /** 响应时长（秒），springMotion 第一个参数。 */
  response: number;
  /** 阻尼系数，springMotion 第二个参数。 */
  dampingFraction: number;
  /** 可选：接续时长（秒）；本仓当前不消费。 */
  overlapDuration?: number;
}

/** token 里 spring easing 的写法：`{ spring: { response, dampingFraction } }`。 */
export interface KitSpringCurve {
  spring: KitSpringSpec;
}

/** easing 的 token 原值：md3 = cubic-bezier 字符串，harmony-next = spring 对象。 */
export type KitEasingToken = string | KitSpringCurve;

/** motion.easing 的 token 原值表（10 条，键名与 KitCurves 相同）。 */
export interface KitEasingTokens {
  emphasized: KitEasingToken;
  emphasizedAccelerate: KitEasingToken;
  emphasizedDecelerate: KitEasingToken;
  legacy: KitEasingToken;
  legacyAccelerate: KitEasingToken;
  legacyDecelerate: KitEasingToken;
  linear: KitEasingToken;
  standard: KitEasingToken;
  standardAccelerate: KitEasingToken;
  standardDecelerate: KitEasingToken;
}

export interface KitMaterialTokens {
  lightEffectColor: string;
  applyShadow: boolean;
}

/** @deprecated 仅为兼容旧代码，v0.5.0 起移除；新代码用 `KitMaterialTokens`。 */
export type Md3MaterialTokens = KitMaterialTokens;

export interface KitMotionDuration {
  short1: number;
  short2: number;
  short3: number;
  short4: number;
  medium1: number;
  medium2: number;
  medium3: number;
  medium4: number;
  long1: number;
  long2: number;
  long3: number;
  long4: number;
  extraLong1: number;
  extraLong2: number;
  extraLong3: number;
  extraLong4: number;
}

export interface KitMotion {
  duration: KitMotionDuration;
  easing: KitCurves;
}

/** @deprecated 仅为兼容旧代码，v0.5.0 起移除；新代码用 `KitMotion`。 */
export type Md3Motion = KitMotion;

/** 状态层叠法（#47）：'opacity' 只给透明度，'alpha' 用叠色自身的 alpha。 */
export type KitStateOverlayMode = 'opacity' | 'alpha';

/**
 * 状态层档位（#48）：组件只说「叠哪一档」，怎么叠由 theme 按 state.overlayMode 决定——
 * 组件里不出现风格判断，也不直接读 overlayMode。
 */
export type KitStateRole = 'hover' | 'focus' | 'pressed' | 'dragged';

/** 状态层「未激活」的透明度：两种叠法下都是 0（不可见）。 */
const STATE_LAYER_OFF: number = 0;

/**
 * #49：发丝线宽（vp）。1vp 见方是**控件描边**的物理档：md3 的 elevation 只用阴影表达高度、
 * divider 恒 0，token 里没有「1vp 描边」这一项（见 docs/facts/token-capability-fields.md §2.4），
 * 故 md3 回落到这里；harmony-next 有 1vp 分割线，优先取 token（AppTheme.strokeWidth）。
 */
const HAIRLINE_VP: number = 1;

/**
 * 交互透明度令牌（直接喂 `.opacity()`）：spec §8.3 K4 规定组件里不许出现 opacity 字面量，
 * 遮罩与禁用/按压态一律取 AppTheme.state.*。数值沿用 v0.2.0 组件内既有字面量，视觉零变更。
 */
export interface KitState {
  /** hover 状态层透明度（官方 md.sys.state.hover-state-layer-opacity）。 */
  hover: number;
  /** focus 焦点状态层透明度（官方 focus-state-layer-opacity）。 */
  focus: number;
  /** pressed 状态层叠加透明度（官方 pressed-state-layer-opacity，0.12 是叠加层而非整节点透明度）。 */
  pressed: number;
  /** dragged 拖拽状态层透明度（官方 dragged-state-layer-opacity）。 */
  dragged: number;
  /** 禁用态容器透明度（MD3 disabled container 0.12；官方 _md-sys-state.scss 不设此项，按 MD3 规范）。 */
  disabledContainer: number;
  /** 禁用态内容（文字/图标）透明度（MD3 disabled content 0.38）。 */
  disabledContent: number;
  /** BottomSheet 遮罩不透明度（本地扩展：官方 _md-sys-state.scss 无 scrim，保留不动）。 */
  scrimSheet: number;
  /** Dialog 遮罩不透明度（本地扩展，同上）。 */
  scrimDialog: number;
  /**
   * 状态层叠法（#47 能力字段）：'opacity' = 只读上面的透明度（md3 走 .opacity()）；
   * 'alpha' = 用下方 <role>Color 的 alpha 色叠层（harmony-next 的 interactive_* 色值）。
   */
  overlayMode: KitStateOverlayMode;
  /** hover 叠色；overlayMode='opacity' 时为空串（组件不读）。 */
  hoverColor: string;
  /** focus 叠色；同上。 */
  focusColor: string;
  /** pressed 叠色；同上。 */
  pressedColor: string;
  /** dragged 叠色；同上。 */
  draggedColor: string;
}

/** 'md3.revision'：主题版本号。setMode / setScheme / setSystemDark / setReduceMotion 都会 +1。 */
const KEY_REVISION: string = 'md3.revision';
/** 'md3.themeMode'：AppStorage 里存 Md3ThemeMode 的数值。 */
const KEY_MODE: string = 'md3.themeMode';
/** 'md3.scheme'：AppStorage 里存 Md3SchemeId 字符串（'default' 起手）。 */
const KEY_SCHEME: string = 'md3.scheme';
/** 'md3.style'：AppStorage 里存 KitStyleId 字符串（'md3' 起手，当前唯一实现的风格）。 */
const KEY_STYLE: string = 'md3.style';
/** 'md3.systemDark'：宿主把系统深色开关写进来（System 模式下用它）。 */
const KEY_SYSTEM_DARK: string = 'md3.systemDark';
/** 'md3.reduceMotion'：宿主把「减少动效」写进来，动效时长降级为 0。 */
const KEY_REDUCE_MOTION: string = 'md3.reduceMotion';

// ==== harmony-next:begin（由 scripts/gen-harmony-next-tokens.mjs 生成，勿手改）====
/** 一套风格的明暗两张色表（harmony-next 不声明色板子维度，故只有一套）。 */
export interface KitStyleColors {
  light: KitColorScheme;
  dark: KitColorScheme;
}

/** harmony-next 的 50 角色 x 明暗两表（官方语义色覆盖 + 品牌种子派生）。 */
export const HARMONY_NEXT_COLOR: KitStyleColors = {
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

/** 圆角：官方档 4/8/16/20/32 → xs/sm/md/lg/xl（full 9999 保留，none 0）。 */
const HARMONY_NEXT_RADIUS: KitRadius = { none: 0, xs: 4, sm: 8, md: 16, lg: 20, xl: 32, full: 9999 };

/** 间距：4/8 网格，官方 Padding_levelN 约 2N vp（level2/4/6/8/12/16 → xs…xxl）。 */
const HARMONY_NEXT_SPACING: KitSpacing = { xs: 4, sm: 8, md: 12, lg: 16, xl: 24, xxl: 32 };

/** 字阶：官方 15 档字号/字重；行高与字距官方未定义（按字号 1.15-1.4 档给出，非权威）。 */
const HARMONY_NEXT_TYPOGRAPHY: KitTypography = {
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

/** 阴影：官方无数值档，六档全 0（Z 轴由材质与分割线表达）。 */
const HARMONY_NEXT_ELEVATION: KitElevation = {
  level0: { radius: 0, offsetY: 0, opacity: 0, color: '#00000000', divider: { width: 1, color: 'outlineVariant' } },
  level1: { radius: 0, offsetY: 0, opacity: 0, color: '#00000000', divider: { width: 1, color: 'outlineVariant' } },
  level2: { radius: 0, offsetY: 0, opacity: 0, color: '#00000000', divider: { width: 1, color: 'outlineVariant' } },
  level3: { radius: 0, offsetY: 0, opacity: 0, color: '#00000000', divider: { width: 1, color: 'outlineVariant' } },
  level4: { radius: 0, offsetY: 0, opacity: 0, color: '#00000000', divider: { width: 1, color: 'outlineVariant' } },
  level5: { radius: 0, offsetY: 0, opacity: 0, color: '#00000000', divider: { width: 1, color: 'outlineVariant' } }
};

/** 材质角色名：与 md3 同键集，五档光感由 AppMaterial 承载。 */
const HARMONY_NEXT_MATERIAL: KitMaterialTokens = {
  lightEffectColor: '#66FFFFFF',
  applyShadow: true
};

/** 状态层：官方 hover/pressed 的 alpha 档（0.047 / 0.098）；其余官方未定义（非权威）。 */
const HARMONY_NEXT_STATE: KitState = {
  hover: 0.047,
  focus: 0.098,
  pressed: 0.098,
  dragged: 0.098,
  disabledContainer: 0.12,
  disabledContent: 0.38,
  scrimSheet: 0.32,
  scrimDialog: 0.4,
  overlayMode: 'alpha',
  hoverColor: '#0C000000',
  focusColor: '#0A59F7',
  pressedColor: '#19000000',
  draggedColor: '#19000000'
};

/** 动效：官方时长 100/150/200/300/350 → 16 档按最近档归并；曲线取官方标准/减速两条。 */
const HARMONY_NEXT_MOTION: KitMotion = {
  duration: {
    short1: 100, short2: 100, short3: 150, short4: 200,
    medium1: 200, medium2: 300, medium3: 350, medium4: 350,
    long1: 350, long2: 350, long3: 350, long4: 350,
    extraLong1: 350, extraLong2: 350, extraLong3: 350, extraLong4: 350
  },
  easing: {
    emphasized: curves.springMotion(0.555, 0.53),
    emphasizedAccelerate: curves.springMotion(0.555, 0.53),
    emphasizedDecelerate: curves.springMotion(0.555, 0.53),
    legacy: curves.springMotion(0.555, 0.53),
    legacyAccelerate: curves.springMotion(0.555, 0.53),
    legacyDecelerate: curves.springMotion(0.555, 0.53),
    linear: curves.springMotion(0.555, 0.53),
    standard: curves.springMotion(0.555, 0.53),
    standardAccelerate: curves.springMotion(0.555, 0.53),
    standardDecelerate: curves.springMotion(0.555, 0.53)
  }
};

/** motion.easing 的 token 原值（#47）：字符串 = cubic-bezier，对象 = spring 参数（组件动画仍取上面的 ICurve）。 */
const HARMONY_NEXT_EASING_TOKENS: KitEasingTokens = {
  emphasized: { spring: { response: 0.555, dampingFraction: 0.53 } },
  emphasizedAccelerate: { spring: { response: 0.555, dampingFraction: 0.53 } },
  emphasizedDecelerate: { spring: { response: 0.555, dampingFraction: 0.53 } },
  legacy: { spring: { response: 0.555, dampingFraction: 0.53 } },
  legacyAccelerate: { spring: { response: 0.555, dampingFraction: 0.53 } },
  legacyDecelerate: { spring: { response: 0.555, dampingFraction: 0.53 } },
  linear: { spring: { response: 0.555, dampingFraction: 0.53 } },
  standard: { spring: { response: 0.555, dampingFraction: 0.53 } },
  standardAccelerate: { spring: { response: 0.555, dampingFraction: 0.53 } },
  standardDecelerate: { spring: { response: 0.555, dampingFraction: 0.53 } }
};
// ==== harmony-next:end ====

const RADIUS: KitRadius = { none: 0, xs: 4, sm: 8, md: 12, lg: 16, xl: 28, full: 9999 };
const SPACING: KitSpacing = { xs: 4, sm: 8, md: 12, lg: 16, xl: 24, xxl: 32 };
const TYPOGRAPHY: KitTypography = {
  displayLarge: { size: 57, lineHeight: 64, tracking: -0.25, weight: 400, fontFamily: '' },
  displayMedium: { size: 45, lineHeight: 52, tracking: 0, weight: 400, fontFamily: '' },
  displaySmall: { size: 36, lineHeight: 44, tracking: 0, weight: 400, fontFamily: '' },
  headlineLarge: { size: 32, lineHeight: 40, tracking: 0, weight: 400, fontFamily: '' },
  headlineMedium: { size: 28, lineHeight: 36, tracking: 0, weight: 400, fontFamily: '' },
  headlineSmall: { size: 24, lineHeight: 32, tracking: 0, weight: 400, fontFamily: '' },
  titleLarge: { size: 22, lineHeight: 28, tracking: 0, weight: 400, fontFamily: '' },
  titleMedium: { size: 16, lineHeight: 24, tracking: 0.15, weight: 500, fontFamily: '' },
  titleSmall: { size: 14, lineHeight: 20, tracking: 0.1, weight: 500, fontFamily: '' },
  bodyLarge: { size: 16, lineHeight: 24, tracking: 0.5, weight: 400, fontFamily: '' },
  bodyMedium: { size: 14, lineHeight: 20, tracking: 0.25, weight: 400, fontFamily: '' },
  bodySmall: { size: 12, lineHeight: 16, tracking: 0.4, weight: 400, fontFamily: '' },
  labelLarge: { size: 14, lineHeight: 20, tracking: 0.1, weight: 500, fontFamily: '' },
  labelMedium: { size: 12, lineHeight: 16, tracking: 0.5, weight: 500, fontFamily: '' },
  labelSmall: { size: 11, lineHeight: 16, tracking: 0.5, weight: 500, fontFamily: '' }
};
/** #47：md3 不画分割线（width 0）；颜色角色名与 harmony-next 同键，方便组件同一套读法。 */
const DIVIDER_ZERO: KitDividerToken = { width: 0, color: 'outlineVariant' };
const ELEVATION: KitElevation = {
  level0: { radius: 0, offsetY: 0, opacity: 0, color: '#00000000', divider: DIVIDER_ZERO },
  level1: { radius: 2, offsetY: 1, opacity: 0.3, color: '#4D000000', divider: DIVIDER_ZERO },
  level2: { radius: 2, offsetY: 1, opacity: 0.3, color: '#4D000000', divider: DIVIDER_ZERO },
  level3: { radius: 3, offsetY: 1, opacity: 0.3, color: '#4D000000', divider: DIVIDER_ZERO },
  level4: { radius: 3, offsetY: 2, opacity: 0.3, color: '#4D000000', divider: DIVIDER_ZERO },
  level5: { radius: 4, offsetY: 4, opacity: 0.3, color: '#4D000000', divider: DIVIDER_ZERO }
};
const MATERIAL: KitMaterialTokens = {
  lightEffectColor: '#66FFFFFF',
  applyShadow: true
};
const STATE: KitState = {
  hover: 0.08,
  focus: 0.12,
  pressed: 0.12,
  dragged: 0.16,
  disabledContainer: 0.12,
  disabledContent: 0.38,
  scrimSheet: 0.32,
  scrimDialog: 0.4,
  overlayMode: 'opacity',
  hoverColor: '',
  focusColor: '',
  pressedColor: '',
  draggedColor: ''
};
/** 已实现的风格 id（顺序 = 面板展示顺序）；新增风格要同时加 tokens/styles/<id>.tokens.json 与索引。 */
const STYLE_IDS: KitStyleId[] = ['md3', 'harmony-next'];
const MOTION: KitMotion = {
  duration: {
    short1: 50, short2: 100, short3: 150, short4: 200,
    medium1: 250, medium2: 300, medium3: 350, medium4: 400,
    long1: 450, long2: 500, long3: 550, long4: 600,
    extraLong1: 700, extraLong2: 800, extraLong3: 900, extraLong4: 1000
  },
  easing: {
    emphasized: curves.cubicBezierCurve(0.2, 0, 0, 1),
    emphasizedAccelerate: curves.cubicBezierCurve(0.3, 0, 0.8, 0.15),
    emphasizedDecelerate: curves.cubicBezierCurve(0.05, 0.7, 0.1, 1),
    legacy: curves.cubicBezierCurve(0.4, 0, 0.2, 1),
    legacyAccelerate: curves.cubicBezierCurve(0.4, 0, 1, 1),
    legacyDecelerate: curves.cubicBezierCurve(0, 0, 0.2, 1),
    linear: curves.cubicBezierCurve(0, 0, 1, 1),
    standard: curves.cubicBezierCurve(0.2, 0, 0, 1),
    standardAccelerate: curves.cubicBezierCurve(0.3, 0, 1, 1),
    standardDecelerate: curves.cubicBezierCurve(0, 0, 0, 1)
  }
};

/**
 * motion.easing 的 token 原值（#47）：md3 与 token 文件逐字一致（cubic-bezier 字符串）。
 * 解析后的 ICurve 仍在 MOTION.easing；本表供 AppTheme.easingTokens / AppTheme.easing(name) 使用。
 */
const MD3_EASING_TOKENS: KitEasingTokens = {
  emphasized: 'cubic-bezier(0.2, 0, 0, 1)',
  emphasizedAccelerate: 'cubic-bezier(0.3, 0, 0.8, 0.15)',
  emphasizedDecelerate: 'cubic-bezier(0.05, 0.7, 0.1, 1)',
  legacy: 'cubic-bezier(0.4, 0, 0.2, 1)',
  legacyAccelerate: 'cubic-bezier(0.4, 0, 1, 1)',
  legacyDecelerate: 'cubic-bezier(0, 0, 0.2, 1)',
  linear: 'cubic-bezier(0, 0, 1, 1)',
  standard: 'cubic-bezier(0.2, 0, 0, 1)',
  standardAccelerate: 'cubic-bezier(0.3, 0, 1, 1)',
  standardDecelerate: 'cubic-bezier(0, 0, 0, 1)'
};

/**
 * 主题只读入口。所有 getter 都是纯读数，不做副作用；写状态只走 setStyle / setMode / setScheme /
 * setSystemDark / setReduceMotion。风格（style）、色板（scheme）、明暗（mode）三者正交。
 * 组件里统一这样接：
 *   @StorageProp('md3.revision') kitThemeRevision: number = 0;
 *   ... AppTheme.color.primary ... AppTheme.radius.lg ...
 */
export class AppTheme {
  /** 组件订阅用的版本号 key（@StorageProp 只接受字符串字面量，这里给文档与宿主用）。 */
  static readonly revisionKey: string = KEY_REVISION;
  static readonly modeKey: string = KEY_MODE;
  static readonly schemeKey: string = KEY_SCHEME;
  static readonly styleKey: string = KEY_STYLE;
  static readonly systemDarkKey: string = KEY_SYSTEM_DARK;
  static readonly reduceMotionKey: string = KEY_REDUCE_MOTION;

  /** 唯一明暗切换点：Light / Dark / System。 */
  static setMode(mode: Md3ThemeMode): void {
    AppStorage.setOrCreate<number>(KEY_MODE, mode);
    AppTheme.bump();
  }

  /**
   * 唯一色板切换点：default / green / blue / orange（与明暗正交，不改 'md3.themeMode'）。
   * 写 'md3.scheme' 后 bump 'md3.revision'，订阅者重建并重取 AppTheme.color。
   */
  static setScheme(id: Md3SchemeId): void {
    AppStorage.setOrCreate<string>(KEY_SCHEME, AppTheme.normalizeScheme(id));
    AppTheme.bump();
  }

  /**
   * 唯一风格切换点：'md3'（当前唯一实现的风格）。
   * 写 'md3.style' 后 bump 'md3.revision'，订阅者重建并重取 AppTheme.color 与各 token 表。
   * 换风格 = 换 token 表 + theme 映射表，组件契约不动；色板只在 style='md3' 下有效。
   */
  static setStyle(id: KitStyleId): void {
    AppStorage.setOrCreate<string>(KEY_STYLE, AppTheme.normalizeStyle(id));
    AppTheme.bump();
  }

  /**
   * 带过渡的主题切换（给不想用 KitTheme provider 的调用方）。
   *
   * 为什么必须这么写：ArkUI 的 animateTo 只对**闭包内**的状态变化做插值过渡，平台没有
   * 「主题切换专用动画」——WithTheme({colorMode}) 只切配色域、ThemeControl.setDefaultTheme 只设
   * 默认主题且须在 build / loadContent 完成前调，二者都不产生过渡。所以唯一做法是把
   * AppTheme.setMode（内部写 'md3.themeMode' 并 bump 'md3.revision'）放进闭包：
   * 闭包内 revision+1 → 订阅者 @StorageProp 更新 → 组件 build 重跑、颜色属性取到新值 →
   * 属性赋值落在本次 animateTo 的动画窗口内，于是旧值到新值被插值。
   *
   * V1 / V2：animateTo 与状态管理 V2 有已知不兼容（V2 下闭包内改动前的额外修改不生效）。
   * kit 现在是 V1（@StorageProp + 常量），按 V1 落地；V2 消费方改用 animateToImmediately，
   * 或让 KitTheme 自持 @State 只动画自身状态。
   *
   * @param uiContext 组件上下文（组件内传 this.getUIContext()）
   * @param mode 目标主题
   * @param param 可选动画参数：只透传 duration/curve/delay/iterations/playMode/onFinish
   *              （finishCallbackType / expectedFrameRateRange 保持平台默认）；
   *              duration 缺省取 motion.duration.short4（200ms），「减少动效」开启时一律降为 0
   */
  static setModeAnimated(uiContext: UIContext, mode: Md3ThemeMode, param?: AnimateParam): void {
    uiContext.animateTo(AppTheme.animateParamOf(param), () => {
      AppTheme.setMode(mode);
    });
  }

  /** 由调用方参数 + motion token 组装生效参数；减少动效时 duration 归 0。 */
  private static animateParamOf(param?: AnimateParam): AnimateParam {
    const source: AnimateParam = param !== undefined ? param : {
      duration: MOTION.duration.short4,
      curve: MOTION.easing.standard
    };
    const result: AnimateParam = {
      duration: AppTheme.motionDuration(source.duration !== undefined ? source.duration : MOTION.duration.short4),
      curve: source.curve !== undefined ? source.curve : MOTION.easing.standard
    };
    if (source.delay !== undefined) {
      result.delay = source.delay;
    }
    if (source.iterations !== undefined) {
      result.iterations = source.iterations;
    }
    if (source.playMode !== undefined) {
      result.playMode = source.playMode;
    }
    if (source.onFinish !== undefined) {
      result.onFinish = source.onFinish;
    }
    return result;
  }

  static get mode(): Md3ThemeMode {
    const raw = AppStorage.get<number>(KEY_MODE);
    if (raw === undefined) {
      return Md3ThemeMode.System;
    }
    return raw === Md3ThemeMode.Dark ? Md3ThemeMode.Dark
      : raw === Md3ThemeMode.Light ? Md3ThemeMode.Light : Md3ThemeMode.System;
  }

  /** 当前风格 id（AppStorage 里没有或值非法时回 'md3'）。 */
  static get style(): KitStyleId {
    const raw = AppStorage.get<string>(KEY_STYLE);
    if (raw === undefined) {
      return STYLE_IDS[0];
    }
    return AppTheme.normalizeStyle(raw);
  }

  /** 可选风格 id 列表（面板下拉按这个顺序渲染）。 */
  static get styleIds(): KitStyleId[] {
    return STYLE_IDS;
  }

  /**
   * 当前色板 id（AppStorage 里没有或值非法时回 default）。
   * 色板只属于 MD3 风格：style !== 'md3' 时一律回 SCHEME_IDS[0]，避免换风格后组件查到别的风格的色板。
   */
  static get schemeId(): Md3SchemeId {
    if (AppTheme.style !== 'md3') {
      return SCHEME_IDS[0];
    }
    const raw = AppStorage.get<string>(KEY_SCHEME);
    if (raw === undefined) {
      return SCHEME_IDS[0];
    }
    return AppTheme.normalizeScheme(raw);
  }

  /** 可选色板 id 列表（面板下拉按这个顺序渲染）。 */
  static get schemeIds(): Md3SchemeId[] {
    return SCHEME_IDS;
  }

  /** 宿主在系统深浅色变化时调用（API 12 用 resourceManager.getConfigurationSync().colorMode 判断后传入）。 */
  static setSystemDark(dark: boolean): void {
    AppStorage.setOrCreate<boolean>(KEY_SYSTEM_DARK, dark);
    AppTheme.bump();
  }

  /** 「减少动效」开关：宿主可接系统无障碍设置；拿不到时保持 false（动效照常）。 */
  static setReduceMotion(reduce: boolean): void {
    AppStorage.setOrCreate<boolean>(KEY_REDUCE_MOTION, reduce);
    AppTheme.bump();
  }

  static get reduceMotion(): boolean {
    return AppStorage.get<boolean>(KEY_REDUCE_MOTION) ?? false;
  }

  static get isDark(): boolean {
    const mode = AppTheme.mode;
    if (mode === Md3ThemeMode.Dark) {
      return true;
    }
    if (mode === Md3ThemeMode.Light) {
      return false;
    }
    return AppStorage.get<boolean>(KEY_SYSTEM_DARK) ?? false;
  }

  /**
   * 当前颜色 = (风格 → 色板 × 明暗) 查表；三者各自独立，色板只在 style='md3' 下参与。
   * harmony-next 不声明色板子维度，直接读它自己的明暗两表。
   */
  static get color(): KitColorScheme {
    if (AppTheme.style !== 'md3') {
      return AppTheme.isDark ? HARMONY_NEXT_COLOR.dark : HARMONY_NEXT_COLOR.light;
    }
    const table = AppTheme.tableOf(AppTheme.schemeId);
    return AppTheme.isDark ? table.dark : table.light;
  }

  /**
   * 组件内取色：必须把 @StorageProp('md3.revision') 的值传进来。
   * 组件 build 里用 this.colors() 而不是 AppTheme.color，否则状态变量没被读取，切主题不会重建。
   */
  static scheme(revision: number): KitColorScheme {
    return revision < 0 ? AppTheme.tableOf(AppTheme.schemeId).dark : AppTheme.color;
  }

  /** 圆角：按当前风格查表（换风格 = 换整张表，组件读法不变）。 */
  static get radius(): KitRadius {
    return AppTheme.style === 'md3' ? RADIUS : HARMONY_NEXT_RADIUS;
  }

  static get spacing(): KitSpacing {
    return AppTheme.style === 'md3' ? SPACING : HARMONY_NEXT_SPACING;
  }

  static get typography(): KitTypography {
    return AppTheme.style === 'md3' ? TYPOGRAPHY : HARMONY_NEXT_TYPOGRAPHY;
  }

  static get elevation(): KitElevation {
    return AppTheme.style === 'md3' ? ELEVATION : HARMONY_NEXT_ELEVATION;
  }

  static get motion(): KitMotion {
    return AppTheme.style === 'md3' ? MOTION : HARMONY_NEXT_MOTION;
  }

  static get material(): KitMaterialTokens {
    return AppTheme.style === 'md3' ? MATERIAL : HARMONY_NEXT_MATERIAL;
  }

  /** 交互透明度（遮罩 / 禁用 / 按压）：组件里唯一允许喂 `.opacity()` 的来源（spec §8.3 K4）。 */
  static get state(): KitState {
    return AppTheme.style === 'md3' ? STATE : HARMONY_NEXT_STATE;
  }

  /**
   * #48 状态层叠色。两种叠法二选一，判断只在 theme 里做一次：
   *   - overlayMode='opacity'（md3 老路径）：原样返回调用方给的基色 base，由 `.opacity()` 乘出 alpha，
   *     视觉与 v0.9.0 逐像素一致（这就是「未设新字段即走旧分支」的零变更保证）；
   *   - overlayMode='alpha'（harmony-next）：返回 token 的 `state.<role>Color`（自带 alpha 的 ARGB），
   *     基色不参与计算——鸿蒙是「色叠加」而不是「色 × 节点透明度」。
   */
  static stateLayerColor(role: KitStateRole, base: string): string {
    const st: KitState = AppTheme.state;
    if (st.overlayMode !== 'alpha') {
      return base;
    }
    if (role === 'hover') {
      return st.hoverColor;
    }
    if (role === 'focus') {
      return st.focusColor;
    }
    if (role === 'dragged') {
      return st.draggedColor;
    }
    return st.pressedColor;
  }

  /**
   * #48 状态层透明度。'opacity' → 该档透明度（未激活 0）；'alpha' → 激活即 1（alpha 已在颜色里）、未激活 0。
   * 两种叠法都只动状态层这一层，不给宿主节点改透明度（spec §8.3 K4）；disabled 仍是整节点近似，见事实页。
   */
  static stateLayerOpacity(role: KitStateRole, active: boolean): number {
    const st: KitState = AppTheme.state;
    if (st.overlayMode === 'alpha') {
      return active ? 1 : STATE_LAYER_OFF;
    }
    if (!active) {
      return STATE_LAYER_OFF;
    }
    if (role === 'hover') {
      return st.hover;
    }
    if (role === 'focus') {
      return st.focus;
    }
    if (role === 'dragged') {
      return st.dragged;
    }
    return st.pressed;
  }

  /** motion.easing 的 token 原值（#47）：md3 = cubic-bezier 字符串，harmony-next = spring 对象。 */
  static get easingTokens(): KitEasingTokens {
    return AppTheme.style === 'md3' ? MD3_EASING_TOKENS : HARMONY_NEXT_EASING_TOKENS;
  }

  /**
   * #47 能力入口：按名字取 easing。md3 返回 token 原 cubic-bezier 字符串，harmony-next 返回
   * curves.springMotion() 解析出的 ICurve —— 两者都能直接喂 AnimateParam.curve。
   * 既有 `AppTheme.motion.easing.*`（已解析 ICurve）保持不动，组件在 #48 / #49 再切到本入口。
   */
  static easing(name: string): string | ICurve {
    const table: KitEasingTokens = AppTheme.easingTokens;
    if (name === 'emphasized') { return AppTheme.resolveEasing(table.emphasized); }
    if (name === 'emphasizedAccelerate') { return AppTheme.resolveEasing(table.emphasizedAccelerate); }
    if (name === 'emphasizedDecelerate') { return AppTheme.resolveEasing(table.emphasizedDecelerate); }
    if (name === 'legacy') { return AppTheme.resolveEasing(table.legacy); }
    if (name === 'legacyAccelerate') { return AppTheme.resolveEasing(table.legacyAccelerate); }
    if (name === 'legacyDecelerate') { return AppTheme.resolveEasing(table.legacyDecelerate); }
    if (name === 'linear') { return AppTheme.resolveEasing(table.linear); }
    if (name === 'standardAccelerate') { return AppTheme.resolveEasing(table.standardAccelerate); }
    if (name === 'standardDecelerate') { return AppTheme.resolveEasing(table.standardDecelerate); }
    return AppTheme.resolveEasing(table.standard);
  }

  /**
   * #49：控件描边线宽（vp）。风格定义了 1vp 分割线（elevation divider.width>0，如 harmony-next）就用它，
   * 否则回落到发丝线（md3：elevation 只用阴影，divider 恒 0）。组件里因此不再出现 `width: 1` 字面量。
   */
  static get strokeWidth(): number {
    const w: number = AppTheme.elevation.level1.divider.width;
    return w > 0 ? w : HAIRLINE_VP;
  }

  /** #49：该档的分割线宽（0 = 不画；无阴影风格用它代替阴影表达层级）。 */
  static levelDividerWidth(level: KitElevationLevel): number {
    return level.divider.width;
  }

  /**
   * #49：该档分割线的颜色。elevation 段不分明暗，token 只存角色名，色按传入的色表现算——
   * 组件传 `this.colors()`（读过 @StorageProp('md3.revision')）才能在切明暗时重建。
   */
  static dividerColorIn(divider: KitDividerToken, scheme: KitColorScheme): string {
    if (divider.color === '' || divider.color.charAt(0) === '#') {
      return divider.color;
    }
    if (divider.color === 'outlineVariant') {
      return scheme.outlineVariant;
    }
    if (divider.color === 'outline') {
      return scheme.outline;
    }
    if (divider.color === 'onSurface') {
      return scheme.onSurface;
    }
    return divider.color;
  }

  /** #49：该档的阴影。radius=0 的无阴影风格画不出投影，层级改由 levelN.divider 表达。 */
  static levelShadow(level: KitElevationLevel): ShadowOptions {
    return { radius: level.radius, color: level.color, offsetY: level.offsetY };
  }

  /**
   * #47：把 elevation.levelN.divider 的颜色角色名解析成当前明暗下的色值。
   * elevation 段不分明暗，所以 token 只存角色名；width=0 的档位即便取到色也不会画。
   */
  static dividerColor(divider: KitDividerToken): string {
    if (divider.color === '' || divider.color.charAt(0) === '#') {
      return divider.color;
    }
    if (divider.color === 'outlineVariant') { return AppTheme.color.outlineVariant; }
    if (divider.color === 'outline') { return AppTheme.color.outline; }
    if (divider.color === 'onSurface') { return AppTheme.color.onSurface; }
    return divider.color;
  }

  /** string 原样返回（md3 路径），spring 对象按 curves.springMotion 解析（harmony-next 路径）。 */
  private static resolveEasing(token: KitEasingToken): string | ICurve {
    if (typeof token === 'string') {
      return token;
    }
    return curves.springMotion(token.spring.response, token.spring.dampingFraction);
  }

  /** 动效时长：reduceMotion 时一律 0ms（组件仍走同一条代码路径，只是不播动画）。 */
  static motionDuration(base: number): number {
    return AppTheme.reduceMotion ? 0 : base;
  }

  /** 风格 id 归一：非法值一律回 'md3'，避免 AppStorage 里被写进脏值后查不到表。 */
  private static normalizeStyle(raw: string): KitStyleId {
    for (let i = 0; i < STYLE_IDS.length; i++) {
      if (STYLE_IDS[i] === raw) {
        return STYLE_IDS[i];
      }
    }
    return STYLE_IDS[0];
  }

  /** 色板 id 归一：非法值一律回 default，避免 AppStorage 里被写进脏值后查不到表。 */
  private static normalizeScheme(raw: string): Md3SchemeId {
    for (let i = 0; i < SCHEME_IDS.length; i++) {
      if (SCHEME_IDS[i] === raw) {
        return SCHEME_IDS[i];
      }
    }
    return SCHEME_IDS[0];
  }

  /** (色板 id) → 色板表；查不到回 default（SCHEMES[0]）。 */
  private static tableOf(id: Md3SchemeId): Md3SchemeEntry {
    for (let i = 0; i < SCHEMES.length; i++) {
      if (SCHEMES[i].id === id) {
        return SCHEMES[i];
      }
    }
    return SCHEMES[0];
  }

  private static bump(): void {
    const current = AppStorage.get<number>(KEY_REVISION) ?? 0;
    AppStorage.setOrCreate<number>(KEY_REVISION, current + 1);
  }
}

// 模块加载即预建 AppStorage 键：@StorageProp 只有在 key 已存在时才建立订阅，
// 否则会出现「切主题后个别组件重取颜色、页面整体不重建」的假更新（真机实测）。
AppStorage.setOrCreate<number>(KEY_MODE, Md3ThemeMode.System);
AppStorage.setOrCreate<string>(KEY_SCHEME, 'default');
AppStorage.setOrCreate<string>(KEY_STYLE, STYLE_IDS[0]);
AppStorage.setOrCreate<number>(KEY_REVISION, 0);
