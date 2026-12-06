#!/usr/bin/env node
/**
 * gen-schemes.mjs —— 离线生成 kit 的四套静态色板（不联网跑在构建里，只由人手动跑一次）。
 *
 * 为什么离线生成：运行时 seed 派生会让「同一份 tokens 在不同设备/系统版本上算出不同颜色」，
 * 且 hash 门禁无法覆盖；这里用官方 @material/material-color-utilities 一次性算好、写进
 * tokens 真源与 AppTheme 的生成块，构建期只编译常量。
 *
 * 用法：
 *   node scripts/gen-schemes.mjs            重新生成 tokens.schemes + AppTheme 生成块
 *   node scripts/gen-schemes.mjs --check    只校验（不联网）：tokens ↔ AppTheme 生成块是否漂移
 *   node scripts/gen-schemes.mjs --json     --check 的机器可读输出
 *
 * 输入固定为风格索引（kit/src/main/ets/tokens/styles.index.json）里 default 那张 token 表：
 * 色板是「同一风格内的配色变体」，多风格时只有默认风格的 token 表参与色板生成/校验。
 *
 * 依赖：@material/material-color-utilities 装到仓外/out 下的临时目录（默认 out/.gen-schemes/deps，
 * out/ 已 gitignore，不进仓、不进 HAR）。可覆盖的环境变量：
 *   GEN_SCHEMES_DEPS        依赖目录
 *   GEN_SCHEMES_NPM_HOME    npm HOME（默认 out/.gen-schemes/npm-home）
 *   GEN_SCHEMES_NPM_CACHE   npm 缓存（默认 out/.gen-schemes/npm-cache）
 *
 * 生成算法（与 tokens 里 androidx baseline 的关系写在这里，避免后人猜）：
 *   1) 调色板族取自官方 MCU 的 HCT：primary 用 seed 自身色相 + chroma（封顶 48，与 default 的
 *      47.86 同档），secondary 16、tertiary 色相 +60 且 chroma 24、neutral 6、neutralVariant 8。
 *   2) 角色 → tone 的映射取 material-web v0.192 的 _md-sys-color（surface=n98/n6、surfaceDim=n87/n6、
 *      surfaceContainer* = n96/94/92/90 与 n10/12/17/22、outline=nv60、outlineVariant=nv80/nv30 …）。
 *   3) default 色板不参与计算：直接复制 tokens.color.light/dark（现 M3 baseline，零视觉变更），
 *      schemes.default 与 color 逐键相等由 --check 断言。
 *   4) error 四个角色四套共用 default（M3 的 error 是固定色板，与 seed 无关）；
 *      scrim/shadow/transparent 同理固定。
 *   5) MCU 与 androidx baseline 的取整差 1 个单位（如 #EADDFF vs #E9DDFF）、error 色相也不同，
 *      所以 default 绝不重新生成——这也是「单一真源」的落法：color 是 default 的权威，schemes 是查表真源。
 */
import { existsSync, readFileSync, writeFileSync, mkdirSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';
import { spawnSync } from 'node:child_process';
import { createRequire } from 'node:module';

const ROOT = join(dirname(fileURLToPath(import.meta.url)), '..');
const INDEX_PATH = join(ROOT, 'packages/md3/kit/src/main/ets/tokens/styles.index.json');
/** 风格索引（styles.index.json）：色板生成/校验只吃 default 风格那张 token 表。 */
const STYLES_INDEX = JSON.parse(readFileSync(INDEX_PATH, 'utf8'));
const TOKENS_REL = 'packages/md3/kit/src/main/ets/tokens/styles/' + STYLES_INDEX.default + '.tokens.json';
const TOKENS_PATH = join(ROOT, TOKENS_REL);
const THEME_PATH = join(ROOT, 'packages/md3/kit/src/main/ets/theme/AppTheme.ets');
const MCU_PKG = '@material/material-color-utilities';
const MCU_VERSION = '0.4.0';
const BLOCK_BEGIN = '// ==== gen-schemes:begin（由 scripts/gen-schemes.mjs 生成，勿手改）====';
const BLOCK_END = '// ==== gen-schemes:end ====';

/**
 * 四套色板的 seed。seed 只决定色相（chroma 由上面的规则固定），因此每个 seed 都要有可核验的出处。
 *   - default：M3 baseline 主色 #6750A4（本仓 tokens.color.light.primary，即 androidx Compose
 *     ColorLightTokens.Primary；MCU README 的 themeFromSourceColor 示例同值）。
 *   - green / blue / orange：Google 官方 Material 调色板 700 级（material-components-web 仓
 *     packages/mdc-theme/_color-palette.scss 的 $green-700 / $blue-700 / $orange-700）。
 *     官方没有「M3 四套色板 seed 表」这类文档，所以这里不编造出处：M3 语义由 tone 映射统一生成，
 *     seed 仅提供官方已发布的色相。
 */
const SCHEME_SEEDS = [
  {
    id: 'default',
    seed: '#6750A4',
    source: 'Material 3 baseline primary（本仓 color.light.primary；androidx Compose ColorLightTokens.Primary）',
    note: '直接复制 color.light/dark，不参与生成'
  },
  {
    id: 'green',
    seed: '#388E3C',
    source: 'Google 官方 Material 调色板 Green 700（material-components-web packages/mdc-theme/_color-palette.scss 的 $green-700）',
    note: 'MCU 生成'
  },
  {
    id: 'blue',
    seed: '#1976D2',
    source: 'Google 官方 Material 调色板 Blue 700（material-components-web packages/mdc-theme/_color-palette.scss 的 $blue-700）',
    note: 'MCU 生成'
  },
  {
    id: 'orange',
    seed: '#F57C00',
    source: 'Google 官方 Material 调色板 Orange 700（material-components-web packages/mdc-theme/_color-palette.scss 的 $orange-700）',
    note: 'MCU 生成'
  }
];

/** 角色 → (调色板, tone)。p=primary s=secondary t=tertiary n=neutral nv=neutralVariant；
 *  'black'/'transparent' 是固定值；'default' 表示复制 default 色板（error 四角色）。 */
const ROLE_TONES = {
  light: {
    primary: 'p40', onPrimary: 'p100', primaryContainer: 'p90', onPrimaryContainer: 'p10', inversePrimary: 'p80',
    secondary: 's40', onSecondary: 's100', secondaryContainer: 's90', onSecondaryContainer: 's10',
    tertiary: 't40', onTertiary: 't100', tertiaryContainer: 't90', onTertiaryContainer: 't10',
    error: 'default', onError: 'default', errorContainer: 'default', onErrorContainer: 'default',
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
    error: 'default', onError: 'default', errorContainer: 'default', onErrorContainer: 'default',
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
const MODES = ['light', 'dark'];
const FIXED_HEX = { black: '#000000', transparent: '#00000000' };

const readJson = (p) => JSON.parse(readFileSync(p, 'utf8'));
const hex = (argb, hexFromArgb) => hexFromArgb(argb).toUpperCase();

/** 依赖目录：默认落 out/（gitignore），全部可用环境变量覆盖，不写死本机路径。 */
function depsDir() {
  return process.env.GEN_SCHEMES_DEPS || join(ROOT, 'out/.gen-schemes/deps');
}

function ensureMcu() {
  const dir = depsDir();
  const pkgPath = join(dir, 'node_modules', MCU_PKG, 'package.json');
  if (existsSync(pkgPath) && readJson(pkgPath).version === MCU_VERSION) {
    return join(dir, 'node_modules', MCU_PKG, readJson(pkgPath).main || 'index.js');
  }
  const home = process.env.GEN_SCHEMES_NPM_HOME || join(ROOT, 'out/.gen-schemes/npm-home');
  const cache = process.env.GEN_SCHEMES_NPM_CACHE || join(ROOT, 'out/.gen-schemes/npm-cache');
  for (const d of [dir, home, cache]) mkdirSync(d, { recursive: true });
  writeFileSync(join(dir, 'package.json'), JSON.stringify({
    name: 'arkui-kit-gen-schemes-deps',
    private: true,
    version: '1.0.0',
    type: 'module',
    dependencies: { [MCU_PKG]: MCU_VERSION }
  }, null, 2) + '\n');
  const run = spawnSync('npm', ['install', '--no-audit', '--no-fund'], {
    cwd: dir,
    env: Object.assign({}, process.env, { HOME: home, npm_config_cache: cache, npm_config_update_notifier: 'false' }),
    encoding: 'utf8'
  });
  if (run.status !== 0) {
    throw new Error('npm install ' + MCU_PKG + '@' + MCU_VERSION + ' 失败（可设 GEN_SCHEMES_DEPS 指向已有安装）：'
      + String(run.stderr || run.stdout || '').split('\n').slice(-4).join(' | '));
  }
  const installed = readJson(pkgPath);
  return join(dir, 'node_modules', MCU_PKG, installed.main || 'index.js');
}

/** MCU 0.4.0 的 ESM 产物用无扩展名相对导入（打包器写法），Node 原生解析不了；补一条 .js 兜底。 */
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

function paletteFamily(mcu, seedHex) {
  const { Hct, TonalPalette, argbFromHex } = mcu;
  const hct = Hct.fromInt(argbFromHex(seedHex));
  return {
    hue: hct.hue,
    chroma: hct.chroma,
    p: TonalPalette.fromHueAndChroma(hct.hue, Math.min(hct.chroma, 48)),
    s: TonalPalette.fromHueAndChroma(hct.hue, 16),
    t: TonalPalette.fromHueAndChroma((hct.hue + 60) % 360, 24),
    n: TonalPalette.fromHueAndChroma(hct.hue, 6),
    nv: TonalPalette.fromHueAndChroma(hct.hue, 8)
  };
}

function resolveTone(mcu, family, tone) {
  if (FIXED_HEX[tone] !== undefined) return FIXED_HEX[tone];
  const isNv = tone.startsWith('nv');
  const palette = isNv ? family.nv : family[tone[0]];
  const level = Number(tone.slice(isNv ? 2 : 1));
  return hex(palette.tone(level), mcu.hexFromArgb);
}

function buildSchemes(mcu, tokens) {
  const roles = Object.keys(tokens.color.light);
  const base = { light: tokens.color.light, dark: tokens.color.dark };
  const schemes = {};
  for (const { id, seed, source, note } of SCHEME_SEEDS) {
    const family = id === 'default' ? undefined : paletteFamily(mcu, seed);
    const table = { seed, seedSource: source, seedNote: note, light: {}, dark: {} };
    for (const mode of MODES) {
      for (const role of roles) {
        const tone = ROLE_TONES[mode][role];
        if (tone === undefined) throw new Error('缺少角色映射：' + mode + '.' + role);
        if (id === 'default' || tone === 'default') {
          table[mode][role] = base[mode][role];
        } else {
          table[mode][role] = resolveTone(mcu, family, tone);
        }
      }
    }
    schemes[id] = table;
  }
  return schemes;
}

function renderBlock(schemes) {
  const ids = SCHEME_SEEDS.map((s) => s.id);
  const roles = Object.keys(schemes[ids[0]].light);
  const out = [];
  out.push(BLOCK_BEGIN);
  out.push('/** 一套色板：id + light/dark 两张 48 语义色表（+ scrim/shadow/transparent 扩展）。 */');
  out.push('export interface Md3SchemeEntry {');
  out.push('  id: Md3SchemeId;');
  out.push('  light: KitColorScheme;');
  out.push('  dark: KitColorScheme;');
  out.push('}');
  out.push('');
  out.push('/** 色板 id 顺序（面板展示、校验都按这个顺序）。 */');
  out.push('export const SCHEME_IDS: Md3SchemeId[] = [' + ids.map((id) => "'" + id + "'").join(', ') + '];');
  out.push('');
  out.push('/** 查表真源：AppTheme.color = SCHEMES[schemeId][isDark ? dark : light]。 */');
  out.push('export const SCHEMES: Md3SchemeEntry[] = [');
  for (const id of ids) {
    out.push('  {');
    out.push("    id: '" + id + "',");
    for (const mode of MODES) {
      const entries = roles.map((role) => role + ": '" + schemes[id][mode][role] + "'");
      out.push('    ' + mode + ': {');
      for (let i = 0; i < entries.length; i += 4) {
        out.push('      ' + entries.slice(i, i + 4).join(', ') + (i + 4 < entries.length ? ',' : ''));
      }
      out.push('    }' + (mode === 'light' ? ',' : ''));
    }
    out.push('  }' + (id === ids[ids.length - 1] ? '' : ','));
  }
  out.push('];');
  out.push(BLOCK_END);
  return out.join('\n');
}

function replaceBlock(themeText, block) {
  const begin = themeText.indexOf(BLOCK_BEGIN);
  const end = themeText.indexOf(BLOCK_END);
  if (begin < 0 || end < 0 || end < begin) {
    throw new Error('AppTheme.ets 里找不到生成块标记：' + BLOCK_BEGIN + ' … ' + BLOCK_END);
  }
  return themeText.slice(0, begin) + block + themeText.slice(end + BLOCK_END.length);
}

function writeTokens(tokens, schemes) {
  const ordered = {};
  for (const key of Object.keys(tokens)) {
    ordered[key] = tokens[key];
    if (key === 'color') ordered.schemes = schemes;
  }
  if (ordered.schemes === undefined) ordered.schemes = schemes;
  writeFileSync(TOKENS_PATH, JSON.stringify(ordered, null, 2) + '\n');
}

function check() {
  const problems = [];
  const tokens = readJson(TOKENS_PATH);
  const themeText = readFileSync(THEME_PATH, 'utf8');
  const schemes = tokens.schemes;
  const ids = SCHEME_SEEDS.map((s) => s.id);
  const roles = Object.keys(tokens.color.light);

  if (schemes === undefined) {
    problems.push('tokens 缺少 schemes 段（跑 node scripts/gen-schemes.mjs 生成）');
  } else {
    const got = Object.keys(schemes);
    if (got.join(',') !== ids.join(',')) problems.push('schemes 键顺序/数量不符：' + got.join(',') + ' != ' + ids.join(','));
    for (const id of ids) {
      if (schemes[id] === undefined) continue;
      const seed = SCHEME_SEEDS.find((s) => s.id === id).seed;
      if (schemes[id].seed !== seed) problems.push(id + '.seed 与脚本 seed 不一致：' + schemes[id].seed + ' != ' + seed);
      for (const mode of MODES) {
        const keys = Object.keys(schemes[id][mode] || {});
        if (keys.length !== roles.length) problems.push(id + '.' + mode + ' 角色数 ' + keys.length + ' != ' + roles.length);
        const missing = roles.filter((r) => !(r in (schemes[id][mode] || {})));
        if (missing.length) problems.push(id + '.' + mode + ' 缺角色：' + missing.join(','));
      }
    }
    // 单一真源：default 必须与 color 逐键相等
    for (const mode of MODES) {
      for (const role of roles) {
        const a = schemes.default && schemes.default[mode] ? schemes.default[mode][role] : undefined;
        if (a !== tokens.color[mode][role]) {
          problems.push('schemes.default.' + mode + '.' + role + ' 与 color 不等：' + a + ' != ' + tokens.color[mode][role]);
        }
      }
    }
    // error / scrim / shadow / transparent 四套必须一致
    for (const role of ['error', 'onError', 'errorContainer', 'onErrorContainer', 'scrim', 'shadow', 'transparent']) {
      for (const mode of MODES) {
        const values = ids.map((id) => schemes[id] && schemes[id][mode] ? schemes[id][mode][role] : undefined);
        if (new Set(values).size !== 1) problems.push(role + '.' + mode + ' 四套不一致：' + values.join(','));
      }
    }
    const begin = themeText.indexOf(BLOCK_BEGIN);
    const end = themeText.indexOf(BLOCK_END);
    if (begin < 0 || end < 0) {
      problems.push('AppTheme.ets 缺少生成块标记');
    } else {
      const actual = themeText.slice(begin, end + BLOCK_END.length);
      const expected = renderBlock(schemes);
      if (actual !== expected) problems.push('AppTheme.ets 生成块与 tokens.schemes 不一致（tokens 改了没重跑脚本，或块被手改）');
    }
  }
  const ok = problems.length === 0;
  const report = {
    ok,
    schemes: schemes ? Object.keys(schemes) : [],
    roles: roles.length,
    perSchemeRoles: schemes ? Object.fromEntries(Object.keys(schemes).map((id) => [id, MODES.map((m) => Object.keys(schemes[id][m] || {}).length)])) : {},
    tokens: TOKENS_REL,
    theme: 'packages/md3/kit/src/main/ets/theme/AppTheme.ets',
    problems
  };
  if (process.argv.includes('--json')) {
    console.log(JSON.stringify(report, null, 2));
  } else if (ok) {
    console.log('PASS gen-schemes schemes=' + report.schemes.length + ' roles=' + roles.length
      + ' 每套角色数=' + JSON.stringify(report.perSchemeRoles));
  } else {
    console.error('FAIL gen-schemes：');
    for (const p of problems) console.error('  - ' + p);
  }
  process.exit(ok ? 0 : 1);
}

async function generate() {
  const tokens = readJson(TOKENS_PATH);
  const entry = ensureMcu();
  const mcu = await loadMcu(entry);
  const schemes = buildSchemes(mcu, tokens);
  writeTokens(tokens, schemes);
  const themeText = readFileSync(THEME_PATH, 'utf8');
  writeFileSync(THEME_PATH, replaceBlock(themeText, renderBlock(schemes)));

  const ids = SCHEME_SEEDS.map((s) => s.id);
  console.log('generated schemes=' + ids.length + ' 每套角色数=' + Object.keys(tokens.color.light).length
    + '（light+dark）· MCU ' + MCU_VERSION);
  for (const id of ids) {
    const t = schemes[id];
    console.log('  ' + id.padEnd(8) + ' seed=' + t.seed + '  light.primary=' + t.light.primary
      + ' light.onPrimary=' + t.light.onPrimary + '  dark.primary=' + t.dark.primary + ' dark.onPrimary=' + t.dark.onPrimary);
  }
  console.log('写回：' + TOKENS_REL + ' · kit/src/main/ets/theme/AppTheme.ets');
  console.log('下一步：bump kit/oh-package.json5 version、记 CHANGELOG、更新 shared/tokens.hash，再跑 scripts/build.sh');
}

if (process.argv.includes('--check')) {
  check();
} else {
  await generate();
}
