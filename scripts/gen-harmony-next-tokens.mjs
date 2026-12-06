#!/usr/bin/env node
/**
 * gen-harmony-next-tokens.mjs —— 离线生成第二套风格 harmony-next 的 token 表 + AppTheme 镜像常量。
 *
 * 为什么不进构建：颜色用官方 MCU（@material/material-color-utilities 0.4.0）一次性算好写进 token 真源，
 * 运行时不做 seed 派生（同一份 token 在设备上算出不同颜色会让 hash 门禁失去意义），与 gen-schemes.mjs 同法。
 * 本风格不声明色板子维度（不写 schemes 段）：鸿蒙风格没有「换 source color 的四套色板」，
 * 色板只在 style='md3' 下有效；gen-schemes.mjs --check 只吃 default 风格，因此「无 schemes 的风格」
 * 必须能被它正常跳过——这本身就是多风格抽象的验证点。
 *
 * 用法：
 *   node scripts/gen-harmony-next-tokens.mjs          重写真源 + 两份 ArkTS 投影
 *   node scripts/gen-harmony-next-tokens.mjs --check  只比对不写（第 1 道门禁调用）：漂移即 FAIL
 *   node scripts/gen-harmony-next-tokens.mjs --dry-run 只打印将写入的 ArkTS 块
 *
 * 产物（单一真源 shared/theme/harmony/，与 kit/、demo/、scripts/ 平级）：
 *   shared/theme/harmony/harmony.tokens.json          鸿蒙主题数值真源（唯一一份）
 *   shared/theme/harmony/HarmonyTheme.ets             仓根可读版（给人看，不参与编译）
 *   kit/src/main/ets/theme/HarmonyTheme.ets    编译投影（AppTheme 从这里 import）
 *
 * 为什么 .ets 有两份：ArkTS 编译器拒绝跨模块相对导入（hvigor 00309001
 * "Cannot import files from an external module using relative paths"），kit 模块内不能直接
 * import 仓根 theme/。两份由本脚本一次写完、除 import 行外逐字节相同，由第 1 道门禁断言不漂移。
 * 重跑后必须：bump kit/oh-package.json5 + kit/BuildProfile.ets 的版本、写 CHANGELOG、更新 shared/tokens.hash。
 *
 * 取值出处（2026-12-04 取证，OpenViking viking://resources/huawei/ux-design/color-0000001776857164.md，
 * 官方 design-guides《系统基础与语义 Token 全量表》）：
 *   - 品牌色 sys.color.brand = #FF0A59F7（明）/ #FF317AF7（暗）
 *   - 50 项语义色全表（本文件 OFFICIAL 段逐项抄录，ARGB）
 *   - 圆角官方档 4/8/16/20/32 vp；字阶 15 档；间距 4/8 网格、Padding_levelN ≈ 2N vp；
 *     动效标准曲线 cubic-bezier(0.40,0,0.20,1.00)、减速 (0,0,0.40,1.00)；时长 100/150/200/300/350 ms
 *   - 阴影：官方无 shadow 数值档（用沉浸光感材质 + 1px 分割线表达 Z 轴）→ elevation 六档全 0
 * 每处「官方未定义」的推断都在下面注释里标了「非权威」。
 */
import { existsSync, readFileSync, writeFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';
import { createRequire } from 'node:module';

const ROOT = join(dirname(fileURLToPath(import.meta.url)), '..');
const STYLE_ID = 'harmony-next';
const TOKENS_REL = 'shared/theme/harmony/harmony.tokens.json';
const TOKENS_PATH = join(ROOT, TOKENS_REL);
const MD3_PATH = join(ROOT, 'packages/md3/kit/src/main/ets/tokens/styles/md3.tokens.json');
/** 编译投影：在 kit 模块内（与 AppTheme.ets 同目录），AppTheme 由它 import。 */
const OUT_KIT_REL = 'packages/md3/kit/src/main/ets/theme/HarmonyTheme.ets';
const OUT_KIT_PATH = join(ROOT, OUT_KIT_REL);
/** 仓根可读版：与上面那份除 import 行外逐字节相同。 */
const OUT_ROOT_REL = 'shared/theme/harmony/HarmonyTheme.ets';
const OUT_ROOT_PATH = join(ROOT, OUT_ROOT_REL);
const MCU_PKG = '@material/material-color-utilities';
const MODES = ['light', 'dark'];

/** 官方语义色（ARGB，逐项抄自《系统基础与语义 Token 全量表》，[Light, Dark]）。 */
const OFFICIAL = {
  brand: ['#FF0A59F7', '#FF317AF7'],
  warning: ['#FFE84026', '#FFD94838'],
  alert: ['#FFED6F21', '#FFDB6B42'],
  confirm: ['#FF64BB5C', '#FF5BA854'],
  font_primary: ['#E5000000', '#E5FFFFFF'],
  font_secondary: ['#99000000', '#99FFFFFF'],
  font_tertiary: ['#66000000', '#66FFFFFF'],
  font_fourth: ['#33000000', '#33FFFFFF'],
  font_emphasize: ['#FF0A59F7', '#FF317AF7'],
  font_on_primary: ['#FFFFFFFF', '#FFFFFFFF'],
  icon_primary: ['#E5000000', '#E5FFFFFF'],
  icon_secondary: ['#99000000', '#99FFFFFF'],
  icon_tertiary: ['#66000000', '#66FFFFFF'],
  icon_emphasize: ['#FF0A59F7', '#FF317AF7'],
  background_primary: ['#FFFFFFFF', '#FF000000'],
  background_secondary: ['#FFF1F3F5', '#FF191A1C'],
  background_tertiary: ['#FFE5E5EA', '#FF202224'],
  background_fourth: ['#FFD1D1D6', '#FF2E3033'],
  background_emphasize: ['#FF0A59F7', '#FF317AF7'],
  comp_divider: ['#33000000', '#33FFFFFF'],
  comp_common_contrary: ['#FFFFFFFF', '#FF000000'],
  comp_background_focus: ['#FFF1F3F5', '#FF000000'],
  interactive_hover: ['#0C000000', '#0CFFFFFF'],
  interactive_pressed: ['#19000000', '#19FFFFFF'],
  interactive_focus: ['#FF0A59F7', '#FF317AF7']
};

/** 官方 8 位 ARGB → token 字符串：不透明写 6 位 #RRGGBB（与 md3 token 同格式），带 alpha 写 #AARRGGBB。 */
function svc(argb, mode) {
  const n = mode === 'light' ? 0 : 1;
  const hex = (Array.isArray(argb) ? argb[n] : argb).replace(/^#/, '').toUpperCase();
  if (hex.length !== 8) throw new Error('官方色值必须是 8 位 ARGB：' + argb);
  const a = hex.slice(0, 2);
  return a === 'FF' ? '#' + hex.slice(2) : '#' + hex;
}

/** 品牌种子：明 #0A59F7 / 暗 #317AF7（sys.color.brand 两档）。 */
const SEEDS = { light: '#0A59F7', dark: '#317AF7' };

/** 角色 → (调色板, tone)。p=品牌色相 s=16 色度 t=确认色族 n=中性 nv=中性变体 e=警示色族。 */
const ROLE_TONES = {
  light: {
    primary: 'p40', onPrimary: 'p100', primaryContainer: 'p90', onPrimaryContainer: 'p10', inversePrimary: 'p80',
    secondary: 's40', onSecondary: 's100', secondaryContainer: 's90', onSecondaryContainer: 's10',
    tertiary: 't40', onTertiary: 't100', tertiaryContainer: 't90', onTertiaryContainer: 't10',
    error: 'e40', onError: 'e100', errorContainer: 'e90', onErrorContainer: 'e10',
    background: 'n98', onBackground: 'n10', surface: 'n98', onSurface: 'n10',
    surfaceVariant: 'nv90', onSurfaceVariant: 'nv30', surfaceTint: 'p40',
    surfaceDim: 'n87', surfaceBright: 'n98',
    surfaceContainerLowest: 'n100', surfaceContainerLow: 'n96', surfaceContainer: 'n94',
    surfaceContainerHigh: 'n92', surfaceContainerHighest: 'n90',
    inverseSurface: 'n20', inverseOnSurface: 'n95', outline: 'nv60', outlineVariant: 'nv80',
    primaryFixed: 'p90', primaryFixedDim: 'p80', onPrimaryFixed: 'p10', onPrimaryFixedVariant: 'p30',
    secondaryFixed: 's90', secondaryFixedDim: 's80', onSecondaryFixed: 's10', onSecondaryFixedVariant: 's30',
    tertiaryFixed: 't90', tertiaryFixedDim: 't80', onTertiaryFixed: 't10', onTertiaryFixedVariant: 't30',
    scrim: 'black', shadow: 'black', transparent: 'transparent'
  },
  dark: {
    primary: 'p80', onPrimary: 'p20', primaryContainer: 'p30', onPrimaryContainer: 'p90', inversePrimary: 'p40',
    secondary: 's80', onSecondary: 's20', secondaryContainer: 's30', onSecondaryContainer: 's90',
    tertiary: 't80', onTertiary: 't20', tertiaryContainer: 't30', onTertiaryContainer: 't90',
    error: 'e80', onError: 'e20', errorContainer: 'e30', onErrorContainer: 'e90',
    background: 'n6', onBackground: 'n90', surface: 'n6', onSurface: 'n90',
    surfaceVariant: 'nv30', onSurfaceVariant: 'nv80', surfaceTint: 'p80',
    surfaceDim: 'n6', surfaceBright: 'n24',
    surfaceContainerLowest: 'n4', surfaceContainerLow: 'n10', surfaceContainer: 'n12',
    surfaceContainerHigh: 'n17', surfaceContainerHighest: 'n22',
    inverseSurface: 'n90', inverseOnSurface: 'n20', outline: 'nv60', outlineVariant: 'nv30',
    primaryFixed: 'p90', primaryFixedDim: 'p80', onPrimaryFixed: 'p10', onPrimaryFixedVariant: 'p30',
    secondaryFixed: 's90', secondaryFixedDim: 's80', onSecondaryFixed: 's10', onSecondaryFixedVariant: 's30',
    tertiaryFixed: 't90', tertiaryFixedDim: 't80', onTertiaryFixed: 't10', onTertiaryFixedVariant: 't30',
    scrim: 'black', shadow: 'black', transparent: 'transparent'
  }
};

/**
 * 官方语义色 → MD3 角色覆盖（只覆盖「能明确对应」的；派生容器色不硬覆盖）。
 * 说明：
 *   - background/surface 取 background_primary；暗色官方全量表写 #E5E5E5，与正文「黑色」以及
 *     comp_background_focus(dark)=#000000 / comp_common_contrary(dark)=#000000 矛盾，取 #000000
 *     （见 docs/facts/harmony-next-upstream.md 的「存疑」条）。
 *   - error 取 warning（一级警示=错误/危险），tertiary 取 confirm（确认色=正向强调）；
 *     error/tertiary 的 *Container 与 *Fixed 由对应色族的 tone 派生（官方无容器色）。
 */
function OPER(mode) {
  return {
    primary: svc(OFFICIAL.brand, mode),
    onPrimary: svc(OFFICIAL.font_on_primary, mode),
    surfaceTint: svc(OFFICIAL.brand, mode),
    background: svc(OFFICIAL.background_primary, mode),
    surface: svc(OFFICIAL.background_primary, mode),
    onBackground: svc(OFFICIAL.font_primary, mode),
    onSurface: svc(OFFICIAL.font_primary, mode),
    onSurfaceVariant: svc(OFFICIAL.font_secondary, mode),
    outline: svc(OFFICIAL.font_tertiary, mode),
    outlineVariant: svc(OFFICIAL.comp_divider, mode),
    surfaceVariant: svc(OFFICIAL.background_tertiary, mode),
    surfaceDim: svc(OFFICIAL.background_secondary, mode),
    surfaceBright: mode === 'light' ? svc(OFFICIAL.background_primary, mode) : svc(OFFICIAL.background_fourth, mode),
    surfaceContainerLowest: svc(OFFICIAL.background_primary, mode),
    surfaceContainerLow: svc(OFFICIAL.background_secondary, mode),
    surfaceContainer: svc(OFFICIAL.background_secondary, mode),
    surfaceContainerHigh: svc(OFFICIAL.background_tertiary, mode),
    surfaceContainerHighest: svc(OFFICIAL.background_fourth, mode),
    error: svc(OFFICIAL.warning, mode),
    onError: svc(OFFICIAL.font_on_primary, mode),
    tertiary: svc(OFFICIAL.confirm, mode),
    onTertiary: svc(OFFICIAL.font_on_primary, mode),
    scrim: '#000000',
    shadow: '#000000',
    transparent: '#00000000'
  };
}

/** 非颜色段：全部为「官方档 + 映射口径」，逐项注释写清官方值 / 推断项。 */
const RADIUS = { none: 0, xs: 4, sm: 8, md: 16, lg: 20, xl: 32, full: 9999 };
const SPACING = { xs: 4, sm: 8, md: 12, lg: 16, xl: 24, xxl: 32 };
/**
 * 进度指示器几何：M3 Expressive 的**组件级**常量，两套风格同键同值。
 * 为什么鸿蒙表里也有：进度条的轨道高 / 波浪振幅 / 环径与配色风格正交，而第 1 道要求跨风格键集一致；
 * 数值出处 androidx-main（WavyProgressIndicator.kt 与 LinearProgressIndicatorTokens.kt，VERSION 41.1.19，
 * 2026-12-06 取证）：波幅 3dp / 波长 40dp（不确定档 20dp）/ 波浪容器高 10dp（=LargeHeight）/
 * 轨道间隙 4dp（=TrackActiveSpace=MeasurementTokens.Space50）/ 环径 48dp（v0_192 size）/ 波长周期 1000ms（1 波长/秒）。
 */
const PROGRESS = {
  waveAmplitude: 3,
  waveWavelength: 40,
  waveWavelengthIndeterminate: 20,
  waveHeight: 10,
  trackGap: 4,
  circularSize: 48,
  waveCycleDuration: 1000
};
/** 字阶：官方 15 档字号/字重；fontFamily 留空 = 走系统默认字体（鸿蒙默认即 HarmonyOS Sans，见 #47 裁决 C）。 */
const TYPOGRAPHY = {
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
/** 阴影六档全 0（官方无数值档）；divider 是 #47 的能力字段：harmony-next 用 1vp 分割线表达 Z 轴。 */
const DIVIDER = { width: 1, color: 'outlineVariant' };
const ELEVATION = {
  level0: { radius: 0, offsetY: 0, opacity: 0, color: '#00000000', divider: DIVIDER },
  level1: { radius: 0, offsetY: 0, opacity: 0, color: '#00000000', divider: DIVIDER },
  level2: { radius: 0, offsetY: 0, opacity: 0, color: '#00000000', divider: DIVIDER },
  level3: { radius: 0, offsetY: 0, opacity: 0, color: '#00000000', divider: DIVIDER },
  level4: { radius: 0, offsetY: 0, opacity: 0, color: '#00000000', divider: DIVIDER },
  level5: { radius: 0, offsetY: 0, opacity: 0, color: '#00000000', divider: DIVIDER }
};
const MOTION_DURATION = {
  short1: 100, short2: 100, short3: 150, short4: 200,
  medium1: 200, medium2: 300, medium3: 350, medium4: 350,
  long1: 350, long2: 350, long3: 350, long4: 350,
  extraLong1: 350, extraLong2: 350, extraLong3: 350, extraLong4: 350
};
/**
 * #47 能力字段：harmony-next 的 easing 用 spring 对象表达（md3 仍是 cubic-bezier 字符串）。
 * 弹簧参数取官方动效属性表的 Elastic 档：Response 0.555 / DampingFraction 0.53
 * （`animation-attributes-0000001797117229`，2026-12-04 取证；见 docs/facts/harmony-next-upstream.md §2）。
 */
const SPRING = { response: 0.555, dampingFraction: 0.53 };
const MOTION_EASING = {
  emphasized: { spring: SPRING },
  emphasizedAccelerate: { spring: SPRING },
  emphasizedDecelerate: { spring: SPRING },
  legacy: { spring: SPRING },
  legacyAccelerate: { spring: SPRING },
  legacyDecelerate: { spring: SPRING },
  linear: { spring: SPRING },
  standard: { spring: SPRING },
  standardAccelerate: { spring: SPRING },
  standardDecelerate: { spring: SPRING }
};
const MATERIAL = {
  roles: { surface: 'regular', raised: 'thick', overlay: 'thin', sheet: 'thick', subtle: 'ultraThin' },
  lightEffect: { color: '#66FFFFFF' },
  applyShadow: true
};
/** 状态层：官方 hover/pressed 的 alpha 档；#47 起补「叠色模式 + 四档叠色」，官方 interactive_* 色值直接落 token。 */
const STATE = {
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

const FIXED_HEX = { black: '#000000', transparent: '#00000000' };

function readJson(p) {
  return JSON.parse(readFileSync(p, 'utf8'));
}

function requireMcu() {
  const req = createRequire(join(ROOT, 'package.json'));
  return req.resolve(MCU_PKG);
}

/** MCU 0.4.0 的 ESM 产物用无扩展名相对导入；Node 原生解析不了时补 .js 兜底（与 gen-schemes.mjs 同法）。 */
async function loadMcu(entry) {
  const mod = await import('node:module');
  const hook = (specifier, context, nextResolve) => {
    try {
      return nextResolve(specifier, context);
    } catch (error) {
      if (error && error.code === 'ERR_MODULE_NOT_FOUND' && specifier.startsWith('.')) {
        return nextResolve(specifier + '.js', context);
      }
      throw error;
    }
  };
  if (typeof mod.registerHooks === 'function') {
    mod.registerHooks({ resolve: hook });
  } else {
    mod.register('data:text/javascript,' + encodeURIComponent(
      'export async function resolve(s,c,n){try{return await n(s,c)}catch(e){'
      + "if(e&&e.code==='ERR_MODULE_NOT_FOUND'&&s.startsWith('.'))return n(s+'.js',c);throw e}}"));
  }
  return import(pathToFileURL(entry).href);
}

function familyOf(mcu, hex, chroma) {
  const { Hct, TonalPalette, argbFromHex } = mcu;
  const hct = Hct.fromInt(argbFromHex(hex));
  return TonalPalette.fromHueAndChroma(hct.hue, chroma !== undefined ? chroma : Math.min(hct.chroma, 48));
}

function buildColor(mcu, roles) {
  const { hexFromArgb } = mcu;
  const color = { light: {}, dark: {} };
  for (const mode of MODES) {
    const seed = SEEDS[mode];
    const warningSeed = OFFICIAL.warning[mode === 'light' ? 0 : 1];
    const confirmSeed = OFFICIAL.confirm[mode === 'light' ? 0 : 1];
    const palettes = {
      p: familyOf(mcu, seed),
      s: familyOf(mcu, seed, 16),
      t: familyOf(mcu, confirmSeed),
      n: familyOf(mcu, seed, 6),
      nv: familyOf(mcu, seed, 8),
      e: familyOf(mcu, warningSeed)
    };
    const overrides = OPER(mode);
    for (const role of roles) {
      const tone = ROLE_TONES[mode][role];
      if (tone === undefined) throw new Error('缺少角色映射：' + mode + '.' + role);
      let value;
      if (FIXED_HEX[tone] !== undefined) {
        value = FIXED_HEX[tone];
      } else {
        const isNv = tone.startsWith('nv');
        const palette = isNv ? palettes.nv : palettes[tone[0]];
        value = hexFromArgb(palette.tone(Number(tone.slice(isNv ? 2 : 1)))).toUpperCase();
      }
      color[mode][role] = overrides[role] !== undefined ? overrides[role] : value;
    }
  }
  return color;
}

function orderedTokens(color) {
  return {
    schemaVersion: 2,
    name: STYLE_ID,
    style: STYLE_ID,
    upstreamVersion: 'harmonyos-design-guides@2026-12',
    source: 'HarmonyOS Design guides：color-0000001776857164《系统基础与语义 Token 全量表》、'
      + 'typography-0000002622688363、corner-radius-parameter-0000002556468705、'
      + 'interval-parameter-0000002562577161、animation-attributes-0000001797117229、'
      + 'immersivelight-0000002612101053（2026-12-04 取证）',
    color,
    radius: RADIUS,
    spacing: SPACING,
    progress: PROGRESS,
    typography: TYPOGRAPHY,
    elevation: ELEVATION,
    motion: { duration: MOTION_DURATION, easing: MOTION_EASING },
    material: MATERIAL,
    state: STATE
  };
}

function formatObject(obj) {
  return '{ ' + Object.keys(obj).map((key) => key + ': ' + obj[key]).join(', ') + ' }';
}

function renderBlock(tokens, roles, importSpec) {
  const out = [];
  out.push('/**');
  out.push(' * HarmonyTheme —— 鸿蒙 NEXT 风格（style id harmony-next）的 token 投影。');
  out.push(' *');
  out.push(' * 数值真源只有一份：shared/theme/harmony/harmony.tokens.json。');
  out.push(' * 由 scripts/gen-harmony-next-tokens.mjs 生成，勿手改；--check 由第 1 道门禁调用。');
  out.push(' * 同一份内容生成两处（除本 import 行外逐字节相同）：');
  out.push(' *   shared/theme/harmony/HarmonyTheme.ets           仓根可读版（给人看，不参与编译）');
  out.push(' *   kit/src/main/ets/theme/HarmonyTheme.ets  编译投影（AppTheme 从这里 import）');
  out.push(' * 两份并存是 ArkTS 的硬约束：跨模块相对导入被编译器拒绝（hvigor 00309001');
  out.push(' * "Cannot import files from an external module using relative paths"），');
  out.push(' * kit 模块内不能直接 import 仓根 theme/。');
  out.push(' */');
  out.push("import { curves } from '@kit.ArkUI';");
  out.push('import {');
  out.push('  KitColorScheme,');
  out.push('  KitEasingTokens,');
  out.push('  KitElevation,');
  out.push('  KitMaterialTokens,');
  out.push('  KitMotion,');
  out.push('  KitProgressTokens,');
  out.push('  KitRadius,');
  out.push('  KitSpacing,');
  out.push('  KitState,');
  out.push('  KitStyleColors,');
  out.push('  KitTypography');
  out.push("} from '" + importSpec + "';");
  out.push('');
  out.push('/** harmony-next 的 50 角色 x 明暗两表（官方语义色覆盖 + 品牌种子派生）。 */');
  out.push('export const HARMONY_NEXT_COLOR: KitStyleColors = {');
  for (const mode of MODES) {
    const cells = roles.map((role) => role + ": '" + tokens.color[mode][role] + "'");
    out.push('  ' + mode + ': {');
    for (let i = 0; i < cells.length; i += 4) {
      out.push('    ' + cells.slice(i, i + 4).join(', ') + (i + 4 < cells.length ? ',' : ''));
    }
    out.push('  }' + (mode === 'light' ? ',' : ''));
  }
  out.push('};');
  out.push('');
  out.push('/** 圆角：官方档 4/8/16/20/32 → xs/sm/md/lg/xl（full 9999 保留，none 0）。 */');
  out.push('export const HARMONY_NEXT_RADIUS: KitRadius = ' + formatObject(tokens.radius) + ';');
  out.push('');
  out.push('/** 间距：4/8 网格，官方 Padding_levelN 约 2N vp（level2/4/6/8/12/16 → xs…xxl）。 */');
  out.push('export const HARMONY_NEXT_SPACING: KitSpacing = ' + formatObject(tokens.spacing) + ';');
  out.push('');
  out.push('/** 进度指示器几何：与 md3 同键同值（波浪参数属 M3 Expressive 组件级常量，与配色风格正交）。 */');
  out.push('export const HARMONY_NEXT_PROGRESS: KitProgressTokens = ' + formatObject(tokens.progress) + ';');
  out.push('');
  out.push('/** 字阶：官方 15 档字号/字重；行高与字距官方未定义（按字号 1.15-1.4 档给出，非权威）。 */');
  out.push('export const HARMONY_NEXT_TYPOGRAPHY: KitTypography = {');
  const typeKeys = Object.keys(tokens.typography);
  typeKeys.forEach((key, i) => {
    const t = tokens.typography[key];
    out.push('  ' + key + ': { size: ' + t.size + ', lineHeight: ' + t.lineHeight + ', tracking: ' + t.tracking + ', weight: ' + t.weight + ", fontFamily: '" + t.fontFamily + "' }" + (i < typeKeys.length - 1 ? ',' : ''));
  });
  out.push('};');
  out.push('');
  out.push('/** 阴影：官方无数值档，六档全 0（Z 轴由材质与分割线表达）。 */');
  out.push('export const HARMONY_NEXT_ELEVATION: KitElevation = {');
  const elevKeys = Object.keys(tokens.elevation);
  elevKeys.forEach((key, i) => {
    const e = tokens.elevation[key];
    out.push('  ' + key + ": { radius: " + e.radius + ', offsetY: ' + e.offsetY + ', opacity: ' + e.opacity + ", color: '" + e.color
      + "', divider: { width: " + e.divider.width + ", color: '" + e.divider.color + "' } }" + (i < elevKeys.length - 1 ? ',' : ''));
  });
  out.push('};');
  out.push('');
  out.push('/** 材质角色名：与 md3 同键集，五档光感由 AppMaterial 承载。 */');
  out.push('export const HARMONY_NEXT_MATERIAL: KitMaterialTokens = {');
  out.push("  lightEffectColor: '" + tokens.material.lightEffect.color + "',");
  out.push('  applyShadow: ' + String(tokens.material.applyShadow));
  out.push('};');
  out.push('');
  out.push('/** 状态层：官方 hover/pressed 的 alpha 档（0.047 / 0.098）；其余官方未定义（非权威）。 */');
  out.push('export const HARMONY_NEXT_STATE: KitState = {');
  const stateKeys = Object.keys(tokens.state);
  stateKeys.forEach((key, i) => {
    const v = tokens.state[key];
    out.push('  ' + key + ': ' + (typeof v === 'string' ? "'" + v + "'" : v) + (i < stateKeys.length - 1 ? ',' : ''));
  });
  out.push('};');
  out.push('');
  out.push('/** 动效：官方时长 100/150/200/300/350 → 16 档按最近档归并；曲线取官方标准/减速两条。 */');
  out.push('export const HARMONY_NEXT_MOTION: KitMotion = {');
  out.push('  duration: {');
  const durKeys = Object.keys(tokens.motion.duration);
  for (let i = 0; i < durKeys.length; i += 4) {
    const chunk = durKeys.slice(i, i + 4).map((key) => key + ': ' + tokens.motion.duration[key]);
    out.push('    ' + chunk.join(', ') + (i + 4 < durKeys.length ? ',' : ''));
  }
  out.push('  },');
  out.push('  easing: {');
  const easingKeys = Object.keys(tokens.motion.easing);
  easingKeys.forEach((key, i) => {
    const v = tokens.motion.easing[key];
    const expr = typeof v === 'string'
      ? 'curves.cubicBezierCurve(' + v.replace(/^cubic-bezier\(|\)$/g, '') + ')'
      : 'curves.springMotion(' + v.spring.response + ', ' + v.spring.dampingFraction + ')';
    out.push('    ' + key + ': ' + expr + (i < easingKeys.length - 1 ? ',' : ''));
  });
  out.push('  }');
  out.push('};');
  out.push('');
  out.push('/** motion.easing 的 token 原值（#47）：字符串 = cubic-bezier，对象 = spring 参数（组件动画仍取上面的 ICurve）。 */');
  out.push('export const HARMONY_NEXT_EASING_TOKENS: KitEasingTokens = {');
  easingKeys.forEach((key, i) => {
    const v = tokens.motion.easing[key];
    const expr = typeof v === 'string'
      ? "'" + v + "'"
      : '{ spring: { response: ' + v.spring.response + ', dampingFraction: ' + v.spring.dampingFraction + ' } }';
    out.push('  ' + key + ': ' + expr + (i < easingKeys.length - 1 ? ',' : ''));
  });
  out.push('};');
  return out.join('\n');
}

/** 两份 .ets 的目标：import 行不同（装载路径不同），其余逐字节相同。 */
const TARGETS = [
  { rel: OUT_KIT_REL, path: OUT_KIT_PATH, importSpec: './AppTheme' },
  { rel: OUT_ROOT_REL, path: OUT_ROOT_PATH, importSpec: '../../kit/src/main/ets/theme/AppTheme' }
];

/**
 * --check：只比对不写，且**不需要 MCU**——CI 的 light-gates 不装 node 依赖（与 gen-schemes --check 同口径）。
 * 以盘上的 token 真源为基准重渲染两份 .ets；只有「生成」（写模式）才用 MCU 从官方色表重算数值。
 */
function checkOutputs() {
  const drift = [];
  if (!existsSync(TOKENS_PATH)) {
    drift.push('缺真源 ' + TOKENS_REL);
  } else {
    const text = readFileSync(TOKENS_PATH, 'utf8');
    const tokens = JSON.parse(text);
    const roles = Object.keys(tokens.color.light);
    if (text !== JSON.stringify(tokens, null, 2) + '\n') drift.push('漂移 ' + TOKENS_REL + '（手改或格式变了）');
    for (const t of TARGETS) {
      const expected = renderBlock(tokens, roles, t.importSpec) + '\n';
      if (!existsSync(t.path)) drift.push('缺文件 ' + t.rel);
      else if (readFileSync(t.path, 'utf8') !== expected) drift.push('漂移 ' + t.rel);
    }
    if (drift.length > 0) {
      console.error('FAIL gen-harmony-next-tokens --check：' + drift.join('、')
        + '（重跑 node scripts/gen-harmony-next-tokens.mjs 后更新 shared/tokens.hash）');
      process.exit(1);
    }
    console.log('PASS gen-harmony-next-tokens --check files=3 style=' + STYLE_ID + ' roles=' + roles.length);
    return;
  }
  console.error('FAIL gen-harmony-next-tokens --check：' + drift.join('、') + '（重跑 node scripts/gen-harmony-next-tokens.mjs）');
  process.exit(1);
}

async function main() {
  if (process.argv.includes('--check')) {
    checkOutputs();
    return;
  }
  const mcu = await loadMcu(requireMcu());
  const roles = Object.keys(readJson(MD3_PATH).color.light);
  const tokens = orderedTokens(buildColor(mcu, roles));
  const outputs = TARGETS.map((t) => ({ rel: t.rel, path: t.path, text: renderBlock(tokens, roles, t.importSpec) + '\n' }));
  const json = JSON.stringify(tokens, null, 2) + '\n';
  if (process.argv.includes('--dry-run')) {
    console.log(outputs[0].text);
    return;
  }
  for (const out of outputs) writeFileSync(out.path, out.text);
  writeFileSync(TOKENS_PATH, json);
  console.log('generated ' + STYLE_ID + ' roles=' + roles.length + ' seeds=' + SEEDS.light + '/' + SEEDS.dark);
  console.log('写回：' + TOKENS_REL + ' · ' + OUT_KIT_REL + ' · ' + OUT_ROOT_REL);
  console.log('下一步：token 数值变时 bump kit/oh-package.json5 + kit/BuildProfile.ets、写 CHANGELOG、更新 shared/tokens.hash');
}

await main();
