#!/usr/bin/env node
/**
 * check-kit-tokens.mjs —— 构建前门禁：按 styles.index.json 逐风格校验 token 数值真源。
 *
 * 结构（v0.3.0 起，风格维度落地）：
 *   kit/src/main/ets/tokens/styles.index.json        索引：{"default":"md3","styles":["md3"]}
 *   kit/src/main/ets/tokens/styles/<id>.tokens.json  每个风格一张 token 表
 *   shared/tokens.hash                                      每个 style 一条：<sha256>  <仓内相对路径>
 *
 * 校验项：
 *   1) 索引可解析；styles 非空、无重复；default 必在 styles 里；
 *   2) 每个 style 的 token 文件存在、可解析，且文件内 name 与索引 id 一致（防索引指向错文件）；
 *   3) shared/tokens.hash 每个 style 恰好一条条目、路径指向该 style 的 token 文件，sha256 与文件一致；
 *   4) shared/tokens.hash 里没有索引之外的孤儿条目（风格删掉后 hash 也必须删）；
 *   5) 跨风格键集一致（#47）：除可选的 schemes 段外，所有风格的 token 键路径集合必须与默认风格相同，
 *      schemaVersion 也要相同——某风格少一个键时 AppTheme 会静默拿到 undefined，只比 hash 拦不住。
 *
 * 不一致说明数值源变了，必须（1）bump kit/oh-package.json5 的 version，（2）在 CHANGELOG 写清改了什么，
 * （3）确认后再更新 shared/tokens.hash —— 避免「token 改了、包版本没动」的静默分叉。
 * 用法：node scripts/check-kit-tokens.mjs [--json]；退出码 0=PASS / 1=FAIL。
 */
import { createHash } from 'node:crypto';
import { spawnSync } from 'node:child_process';
import { existsSync, readFileSync } from 'node:fs';
import { dirname, join, relative } from 'node:path';
import { fileURLToPath } from 'node:url';

const ROOT = join(dirname(fileURLToPath(import.meta.url)), '..');
const TOKENS_DIR = join(ROOT, 'packages/md3/kit/src/main/ets/tokens');
const INDEX_FILE = join(TOKENS_DIR, 'styles.index.json');
const HASH_FILE = join(ROOT, 'shared/tokens.hash');
const KIT_PKG = join(ROOT, 'packages/md3/kit/oh-package.json5');

function sha256(p) {
  return createHash('sha256').update(readFileSync(p)).digest('hex');
}

/**
 * 联合类型的取值位置（#47 起 `motion.easing.<name>` 允许 string | { spring }）：
 * 这些节点下只比「键名是否齐全」，不展开值的形状——否则 md3 的字符串叶子与 harmony-next 的 spring 对象
 * 会被判成「一方缺键、一方多键」，这恰恰是 schema 设计上允许的两种写法。
 */
const UNION_PATHS = new Set(['motion.easing']);

/**
 * 鸿蒙包 token 副本 ↔ 仓根真源（波 3a / #149）：
 *   shared/theme/harmony/harmony.tokens.json                                    鸿蒙主题数值真源（唯一一份）
 *   packages/harmony/kit-harmony/src/main/ets/tokens/styles/harmony.tokens.json   鸿蒙包内的副本
 * 副本只允许改包身份（顶层 name / style 两个键），其余必须逐键相等——两份手维护的表一旦分叉，
 * 两个包的同名 token 会在设备上出不同颜色，而 md3 侧的 hash / 键集断言看不见另一份。
 */
const HARMONY_SOURCE_REL = 'shared/theme/harmony/harmony.tokens.json';
const HARMONY_COPY_REL = 'packages/harmony/kit-harmony/src/main/ets/tokens/styles/harmony.tokens.json';
const HARMONY_IDENTITY_KEYS = new Set(['name', 'style']);

/** 收集 token 表的结构键路径（叶子与嵌套对象都算，空对象记一条）；用于跨风格键集比对（#47）。 */
function keyPaths(value, prefix, out) {
  if (value !== null && typeof value === 'object' && !Array.isArray(value)) {
    const keys = Object.keys(value);
    if (keys.length === 0) {
      out.push(prefix);
      return out;
    }
    for (const key of keys) {
      const child = prefix === '' ? key : prefix + '.' + key;
      if (UNION_PATHS.has(prefix)) {
        out.push(child);
        continue;
      }
      keyPaths(value[key], child, out);
    }
    return out;
  }
  out.push(prefix);
  return out;
}

/**
 * 把 token 表压成「键路径 → 值的 JSON 文本」，用于副本 ↔ 真源的逐键比对。
 * 顶层 name / style 是包身份（副本必须与真源不同），不参与比对；数组/标量按 JSON 文本比。
 */
function tokenLeaves(value, prefix, out) {
  if (value !== null && typeof value === 'object' && !Array.isArray(value)) {
    const keys = Object.keys(value);
    if (keys.length === 0) {
      out.set(prefix, '{}');
      return out;
    }
    for (const key of keys) {
      if (prefix === '' && HARMONY_IDENTITY_KEYS.has(key)) continue;
      tokenLeaves(value[key], prefix === '' ? key : prefix + '.' + key, out);
    }
    return out;
  }
  out.set(prefix, JSON.stringify(value));
  return out;
}

/** 读一份 token 表并压成叶子映射；解析失败时返回 { error }。 */
function readLeaves(rel) {
  const abs = join(ROOT, rel);
  if (!existsSync(abs)) return { error: '缺失 ' + rel };
  try {
    return { leaves: tokenLeaves(JSON.parse(readFileSync(abs, 'utf8')), '', new Map()) };
  } catch (error) {
    return { error: rel + ' 不是合法 JSON（' + String(error && error.message ? error.message : error) + '）' };
  }
}

/** 8) 鸿蒙包 token 副本 ↔ 真源不漂移：除 name / style 外逐键相等。 */
function compareHarmonyCopy() {
  const meta = { source: HARMONY_SOURCE_REL, copy: HARMONY_COPY_REL, keys: 0, drift: 0, identity: ['name', 'style'], problems: [] };
  const side = readLeaves(HARMONY_SOURCE_REL);
  const other = readLeaves(HARMONY_COPY_REL);
  if (side.error) {
    meta.problems.push('鸿蒙真源不可读：' + side.error);
    return meta;
  }
  if (other.error) {
    meta.problems.push('鸿蒙包 token 副本不可读：' + other.error + '（从真源拷贝，只把顶层 name/style 改成本包 id）');
    return meta;
  }
  meta.keys = side.leaves.size;
  for (const [key, want] of side.leaves) {
    if (!other.leaves.has(key)) {
      meta.problems.push('鸿蒙副本缺键 ' + key + '（真源=' + want + '）');
      continue;
    }
    const got = other.leaves.get(key);
    if (got !== want) meta.problems.push('鸿蒙副本与真源不一致：' + key + ' 副本=' + got + ' 真源=' + want);
  }
  for (const key of other.leaves.keys()) {
    if (!side.leaves.has(key)) meta.problems.push('鸿蒙副本多键 ' + key + '（真源没有）');
  }
  meta.drift = meta.problems.length;
  return meta;
}

/** shared/tokens.hash：一行一条 `<sha256>  <相对路径>`；允许 # 注释行与空行。 */
function readHashFile() {
  const entries = new Map();
  const lines = readFileSync(HASH_FILE, 'utf8').split(/\r?\n/);
  for (let i = 0; i < lines.length; i++) {
    const line = lines[i].trim();
    if (line === '' || line.startsWith('#')) continue;
    const parts = line.split(/\s+/);
    if (parts.length < 2) throw new Error('shared/tokens.hash 第 ' + (i + 1) + ' 行格式错（应为 <sha256>  <路径>）');
    let path = parts[1];
    if (path.startsWith('./')) path = path.slice(2);
    if (entries.has(path)) throw new Error('shared/tokens.hash 路径重复：' + path);
    entries.set(path, parts[0].toLowerCase());
  }
  return entries;
}

let result;
/** 风格 id → 真源路径（index.sources 声明的外部真源优先；默认在 kit 模块内的 tokens/styles）。 */
let indexSources = {};
/** 本次生成器自检通过的行（有外部真源的风格才有）。 */
const generated = [];

function tokenRel(id) {
  const declared = indexSources[id];
  if (typeof declared === 'string' && declared !== '') return declared;
  return 'packages/md3/kit/src/main/ets/tokens/styles/' + id + '.tokens.json';
}

try {
  if (!existsSync(INDEX_FILE)) throw new Error('missing ' + INDEX_FILE + '（风格索引是 token 校验的入口）');
  if (!existsSync(HASH_FILE)) throw new Error('missing shared/tokens.hash（先确认 token 后写入 sha256）');

  const index = JSON.parse(readFileSync(INDEX_FILE, 'utf8'));
  indexSources = (index && index.sources) || {};
  const styles = Array.isArray(index.styles) ? index.styles : [];
  const problems = [];
  if (styles.length === 0) problems.push('styles.index.json 的 styles 为空');
  if (new Set(styles).size !== styles.length) problems.push('styles.index.json 的 styles 有重复项');
  if (typeof index.default !== 'string' || index.default === '') {
    problems.push('styles.index.json 缺 default');
  } else if (!styles.includes(index.default)) {
    problems.push('styles.index.json 的 default（' + index.default + '）不在 styles 里');
  }

  const recorded = readHashFile();
  const versionMatch = readFileSync(KIT_PKG, 'utf8').match(/"version"\s*:\s*"([^"]+)"/);
  const version = versionMatch ? versionMatch[1] : 'unknown';
  const seen = new Set();
  const perStyle = [];
  const parsed = new Map();

  for (const id of styles) {
    const rel = tokenRel(id);
    const abs = join(ROOT, rel);
    const item = { style: id, tokens: rel, actual: '', recorded: recorded.get(rel) || null, ok: false };
    if (!existsSync(abs)) {
      problems.push(id + '：token 文件缺失 ' + rel);
      perStyle.push(item);
      continue;
    }
    let tokens;
    try {
      tokens = JSON.parse(readFileSync(abs, 'utf8'));
    } catch (error) {
      problems.push(id + '：token 文件不是合法 JSON（' + String(error && error.message ? error.message : error) + '）');
      perStyle.push(item);
      continue;
    }
    if (tokens.name !== id) problems.push(id + '：token 文件内 name=' + String(tokens.name) + ' 与索引 id 不一致');
    if (tokens.style !== undefined && tokens.style !== id) {
      problems.push(id + '：token 文件内 style=' + String(tokens.style) + ' 与索引 id 不一致');
    }
    item.actual = sha256(abs);
    parsed.set(id, tokens);
    if (item.recorded === null) {
      problems.push(id + '：shared/tokens.hash 缺该风格的条目（' + rel + '）');
    } else if (item.recorded !== item.actual) {
      item.ok = false;
      problems.push(id + '：sha256 不一致 actual=' + item.actual + ' recorded=' + item.recorded);
    } else {
      item.ok = true;
    }
    seen.add(rel);
    perStyle.push(item);
  }

  // 5) 键集一致（#47 加固）：所有风格的结构键路径必须与默认风格完全相同。
  //    只校验「同名同层」不够——某风格少一个键时 AppTheme 会静默拿到 undefined，所以逐条比路径。
  //    `schemes` 是每风格可选的色板子维度（spec §3.1），不参与比对。
  const keySetOf = (tokens) => {
    const out = [];
    for (const key of Object.keys(tokens)) {
      if (key === 'schemes') continue;
      keyPaths(tokens[key], key, out);
    }
    return out.sort();
  };
  const referenceId = parsed.has(index.default) ? index.default : styles.find((id) => parsed.has(id));
  const referenceKeys = referenceId !== undefined ? keySetOf(parsed.get(referenceId)) : [];
  const referenceSet = new Set(referenceKeys);
  const keySet = { reference: referenceId !== undefined ? referenceId : null, keys: referenceKeys.length, perStyle: [] };
  if (referenceId === undefined) {
    problems.push('跨风格键集比对无法进行：没有可解析的 token 表');
  }
  for (const id of styles) {
    if (!parsed.has(id)) continue;
    const own = keySetOf(parsed.get(id));
    const ownSet = new Set(own);
    const missing = referenceKeys.filter((k) => !ownSet.has(k));
    const extra = own.filter((k) => !referenceSet.has(k));
    keySet.perStyle.push({ style: id, keys: own.length, missing: missing.length, extra: extra.length });
    for (const k of missing.slice(0, 20)) problems.push(id + '：键集缺 ' + k + '（基准 ' + referenceId + '）');
    for (const k of extra.slice(0, 20)) problems.push(id + '：键集多 ' + k + '（基准 ' + referenceId + '）');
    if (parsed.get(id).schemaVersion !== parsed.get(referenceId).schemaVersion) {
      problems.push(id + '：schemaVersion=' + String(parsed.get(id).schemaVersion)
        + ' 与 ' + referenceId + '=' + String(parsed.get(referenceId).schemaVersion) + ' 不一致');
    }
  }

  // 6) 状态层叠法的静态不变式（#48）：两种叠法互斥，且默认风格必须走旧分支。
  //    overlayMode='opacity' 的风格（md3 老路径）四档叠色必须为空串——组件按「色 × 透明度」叠，读了叠色就是分叉；
  //    overlayMode='alpha' 的风格四档叠色必须是带 alpha 的 ARGB，否则 alpha 叠法无色可叠。
  const overlay = { reference: referenceId !== undefined ? referenceId : null, defaultMode: null, perStyle: [] };
  const overlayColors = ['hoverColor', 'focusColor', 'pressedColor', 'draggedColor'];
  for (const id of styles) {
    if (!parsed.has(id)) continue;
    const st = parsed.get(id).state;
    if (st === undefined || st === null) {
      problems.push(id + '：缺 state 段（#48 状态层叠法判定需要它）');
      continue;
    }
    const mode = st.overlayMode;
    const filled = overlayColors.filter((k) => typeof st[k] === 'string' && st[k] !== '').length;
    if (mode !== 'opacity' && mode !== 'alpha') {
      problems.push(id + '：state.overlayMode=' + String(mode) + ' 不是 opacity/alpha');
    } else if (mode === 'opacity' && filled !== 0) {
      problems.push(id + '：overlayMode=opacity 但 state.<role>Color 有 ' + filled + ' 项非空（旧路径不读叠色）');
    } else if (mode === 'alpha' && filled !== overlayColors.length) {
      problems.push(id + '：overlayMode=alpha 但只有 ' + filled + '/' + overlayColors.length + ' 档叠色非空');
    }
    overlay.perStyle.push({ style: id, overlayMode: mode, colors: filled });
    if (id === index.default) overlay.defaultMode = mode;
  }
  // md3 走旧分支的静态断言：默认风格的叠法必须是 opacity（组件据此老路径不变）。
  if (overlay.defaultMode !== null && overlay.defaultMode !== 'opacity') {
    problems.push('默认风格 ' + index.default + ' 的 state.overlayMode=' + overlay.defaultMode + '，但 md3 旧分支要求 opacity');
  }

  for (const path of recorded.keys()) {
    if (seen.has(path)) continue;
    if (!path.startsWith('packages/md3/kit/src/main/ets/tokens/styles/')) {
      problems.push('shared/tokens.hash 含非风格条目路径：' + path);
    } else {
      problems.push('shared/tokens.hash 含索引之外的孤儿条目：' + path);
    }
  }

  // 7) 外部真源 ↔ 生成投影不漂移（拆分后新增）：有 index.sources 声明的风格，代码由生成器产出，
  //    这里调它的 --check（复用同一份渲染逻辑，门禁脚本不复刻）。
  for (const id of styles) {
    if (!indexSources[id]) continue;
    const gen = spawnSync(process.execPath, [join(ROOT, 'scripts/gen-harmony-next-tokens.mjs'), '--check'], { encoding: 'utf8' });
    if (gen.status !== 0) {
      problems.push(id + '：生成投影与真源不一致（' + String(gen.stderr || gen.stdout || 'unknown').trim() + '）');
    } else {
      generated.push(String(gen.stdout || '').trim());
    }
  }

  // 8) 鸿蒙包 token 副本 ↔ 真源不漂移（波 3a / #149）：shared/theme/harmony 是唯一真源，
  //    packages/harmony/kit-harmony 里那份只许改顶层 name/style；逐键比数值与嵌套键路径，分叉即点名。
  const harmonyCopy = compareHarmonyCopy();
  for (const problem of harmonyCopy.problems) problems.push(problem);

  result = {
    ok: problems.length === 0,
    generated,
    index: relative(ROOT, INDEX_FILE).split('\\').join('/'),
    default: index.default,
    styles,
    version,
    keySet,
    harmonyCopy,
    stateOverlay: overlay,
    perStyle,
    problems
  };
  if (!result.ok) {
    result.hint = 'token 数值已变：先 bump kit/oh-package.json5 的 version（当前 ' + version + '）并在 CHANGELOG 登记，'
      + '确认后按风格更新 shared/tokens.hash；新增风格需同时加 styles.index.json 与 tokens/styles/<id>.tokens.json';
  }
} catch (error) {
  result = { ok: false, error: String(error && error.message ? error.message : error) };
}

if (process.argv.includes('--json')) {
  console.log(JSON.stringify(result, null, 2));
} else if (result.ok) {
  console.log('PASS check-kit-tokens styles=[' + result.styles.join(',') + '] default=' + result.default
    + ' version=' + result.version + ' ' + result.perStyle.map((s) => s.style + '=' + s.actual.slice(0, 12)).join(' '));
  console.log('PASS key-set 一致：基准=' + result.keySet.reference + ' keys=' + result.keySet.keys
    + ' ' + result.keySet.perStyle.map((s) => s.style + '=' + s.keys + (s.missing + s.extra === 0 ? '✓' : '✗')).join(' '));
  console.log('PASS harmony-copy 一致：' + result.harmonyCopy.copy + ' == ' + result.harmonyCopy.source
    + '（除 name/style 外逐键相等，keys=' + result.harmonyCopy.keys + ' drift=' + result.harmonyCopy.drift + '）');
  for (const line of result.generated) console.log(line);
} else if (result.error) {
  console.error('FAIL check-kit-tokens: ' + result.error);
} else {
  console.error('FAIL check-kit-tokens'); 
  for (const p of result.problems) console.error('  - ' + p);
  if (result.hint) console.error('  ' + result.hint);
}
process.exit(result.ok ? 0 : 1);
