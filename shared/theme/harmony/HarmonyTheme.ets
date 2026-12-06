/**
 * HarmonyTheme —— 鸿蒙 NEXT 风格（style id harmony-next）的 token 投影。
 *
 * 数值真源只有一份：shared/theme/harmony/harmony.tokens.json。
 * 由 scripts/gen-harmony-next-tokens.mjs 生成，勿手改；--check 由第 1 道门禁调用。
 * 同一份内容生成两处（除本 import 行外逐字节相同）：
 *   shared/theme/harmony/HarmonyTheme.ets           仓根可读版（给人看，不参与编译）
 *   kit/src/main/ets/theme/HarmonyTheme.ets  编译投影（AppTheme 从这里 import）
 * 两份并存是 ArkTS 的硬约束：跨模块相对导入被编译器拒绝（hvigor 00309001
 * "Cannot import files from an external module using relative paths"），
 * kit 模块内不能直接 import 仓根 theme/。
 */
import { curves } from '@kit.ArkUI';
import {
  KitColorScheme,
  KitEasingTokens,
  KitElevation,
  KitMaterialTokens,
  KitMotion,
  KitProgressTokens,
  KitRadius,
  KitSpacing,
  KitState,
  KitStyleColors,
  KitTypography
} from '../../kit/src/main/ets/theme/AppTheme';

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
export const HARMONY_NEXT_RADIUS: KitRadius = { none: 0, xs: 4, sm: 8, md: 16, lg: 20, xl: 32, full: 9999 };

/** 间距：4/8 网格，官方 Padding_levelN 约 2N vp（level2/4/6/8/12/16 → xs…xxl）。 */
export const HARMONY_NEXT_SPACING: KitSpacing = { xs: 4, sm: 8, md: 12, lg: 16, xl: 24, xxl: 32 };

/** 进度指示器几何：与 md3 同键同值（波浪参数属 M3 Expressive 组件级常量，与配色风格正交）。 */
export const HARMONY_NEXT_PROGRESS: KitProgressTokens = { waveAmplitude: 3, waveWavelength: 40, waveWavelengthIndeterminate: 20, waveHeight: 10, trackGap: 4, circularSize: 48, waveCycleDuration: 1000 };

/** 字阶：官方 15 档字号/字重；行高与字距官方未定义（按字号 1.15-1.4 档给出，非权威）。 */
export const HARMONY_NEXT_TYPOGRAPHY: KitTypography = {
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
export const HARMONY_NEXT_ELEVATION: KitElevation = {
  level0: { radius: 0, offsetY: 0, opacity: 0, color: '#00000000', divider: { width: 1, color: 'outlineVariant' } },
  level1: { radius: 0, offsetY: 0, opacity: 0, color: '#00000000', divider: { width: 1, color: 'outlineVariant' } },
  level2: { radius: 0, offsetY: 0, opacity: 0, color: '#00000000', divider: { width: 1, color: 'outlineVariant' } },
  level3: { radius: 0, offsetY: 0, opacity: 0, color: '#00000000', divider: { width: 1, color: 'outlineVariant' } },
  level4: { radius: 0, offsetY: 0, opacity: 0, color: '#00000000', divider: { width: 1, color: 'outlineVariant' } },
  level5: { radius: 0, offsetY: 0, opacity: 0, color: '#00000000', divider: { width: 1, color: 'outlineVariant' } }
};

/** 材质角色名：与 md3 同键集，五档光感由 AppMaterial 承载。 */
export const HARMONY_NEXT_MATERIAL: KitMaterialTokens = {
  lightEffectColor: '#66FFFFFF',
  applyShadow: true
};

/** 状态层：官方 hover/pressed 的 alpha 档（0.047 / 0.098）；其余官方未定义（非权威）。 */
export const HARMONY_NEXT_STATE: KitState = {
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
export const HARMONY_NEXT_MOTION: KitMotion = {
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
export const HARMONY_NEXT_EASING_TOKENS: KitEasingTokens = {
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
