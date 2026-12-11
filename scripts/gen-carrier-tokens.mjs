#!/usr/bin/env node
/**
 * gen-carrier-tokens.mjs —— 载体策略表 + token 数值 → ArkTS 只读常量（ADR 0012 决定 2 的落点）。
 *
 * 真源两处，本脚本只做投影、不改真源：
 *   ① shared/theme/carriers.<style>.json —— 载体选型（carrier.name）与样式位映射（styleMap）
 *   ② shared/theme 下的 token 数值 JSON —— styleMap 里 <token>.<role> 的解析值
 *        md3：packages/md3/kit/src/main/ets/tokens/styles/md3.tokens.json（schemes.default.light/dark）
 *        harmony：shared/theme/harmony/harmony.tokens.json（color.light/dark）
 *
 * 产物：packages/kit/kit/src/main/ets/tokens/CarrierTokens.ets
 *   - 每风格一张组件表（组件名 → 载体名 + 已解析样式位），取值只经表查，不写风格分支；
 *   - 每风格一明一暗两组语义色（风格 → 角色 → 值），供组件按 AppStorage('kit.style') 查表；
 *   - 生成物只读，勿手改。
 *
 * 为什么必须有生成器：ArkTS 没有运行时读仓根 JSON 的通路，且跨模块相对导入会被编译器拒绝
 * （hvigor 00309001，见 scripts/gen-harmony-next-tokens.mjs 头注释的同一约束）。
 *
 * 用法：node scripts/gen-carrier-tokens.mjs          生成（写盘）
 *       node scripts/gen-carrier-tokens.mjs --check   只对拍，漂移即 exit 1（scripts/build.sh 挂这一档）
 * 退出码：0=PASS / 1=FAIL。
 */
import { existsSync, mkdirSync, readFileSync, writeFileSync } from 'node:fs';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const ROOT = resolve(dirname(fileURLToPath(import.meta.url)), '..');
const OUT = 'packages/kit/kit/src/main/ets/tokens/CarrierTokens.ets';

/** 需要的语义角色：原子层用到的全部颜色位。 */
const ROLES = [
  'primary', 'onPrimary', 'primaryContainer', 'onPrimaryContainer',
  'secondaryContainer', 'onSecondaryContainer',
  'surface', 'onSurface', 'surfaceVariant', 'onSurfaceVariant',
  'outline', 'outlineVariant', 'error', 'onError',
  'inverseSurface', 'onInverseSurface',
  'background', 'onBackground'
];

const STYLES = [
  {
    id: 'md3',
    carriers: 'shared/theme/carriers.md3.json',
    tokens: 'packages/md3/kit/src/main/ets/tokens/styles/md3.tokens.json',
    lightAt: (t) => (t.schemes && t.schemes.default && t.schemes.default.light) || (t.color && t.color.light) || {},
    darkAt: (t) => (t.schemes && t.schemes.default && t.schemes.default.dark) || (t.color && t.color.dark) || {}
  },
  {
    id: 'harmony',
    carriers: 'shared/theme/carriers.harmony.json',
    tokens: 'shared/theme/harmony/harmony.tokens.json',
    lightAt: (t) => (t.color && t.color.light) || {},
    darkAt: (t) => (t.color && t.color.dark) || {}
  }
];

const FALLBACK = '#000000';
const WAVE_KEYS = ['waveAmplitude', 'waveWavelength', 'waveWavelengthIndeterminate', 'waveHeight', 'trackGap', 'waveCycleDuration'];
const TOKEN_REF = /^([a-zA-Z]+):<token>\.([A-Za-z0-9]+)$/;

function readJson(rel) {
  return JSON.parse(readFileSync(join(ROOT, rel), 'utf8'));
}

function palette(src, roles) {
  const out = new Map();
  for (const role of roles) {
    const v = src[role];
    out.set(role, typeof v === 'string' && v.length > 0 ? v : FALLBACK);
  }
  return out;
}

/** styleMap 的每一条：<attr>:<token>.<role> 解析成 <attr>:<hex>；非 token 形态原样保留（如 stateEffect:true）。 */
function resolveStyleMap(map, look) {
  const out = new Map();
  for (const [key, raw] of Object.entries(map || {})) {
    const text = String(raw);
    const m = TOKEN_REF.exec(text);
    if (m === null) {
      out.set(key, text);
      continue;
    }
    const hit = look(m[2]);
    out.set(key, m[1] + ':' + (hit === undefined ? FALLBACK : hit));
  }
  return out;
}

function q(s) {
  return "'" + String(s).replace(/\\/g, '\\\\').replace(/'/g, "\\'") + "'";
}

function renderMap(varName, entries) {
  const lines = ['  const ' + varName + ': Map<string, string> = new Map<string, string>()'];
  for (const [k, v] of entries) lines.push('  ' + varName + ".set(" + q(k) + ', ' + q(v) + ')');
  return lines.join('\n');
}

function renderStyleRows(style, rows) {
  const body = [];
  let i = 0;
  for (const row of rows) {
    const varMap = 'r' + i + 'Map';
    const varRow = 'r' + i;
    body.push(renderMap(varMap, row.resolved));
    body.push('  const ' + varRow + ': KitCarrierRow = new KitCarrierRow(' + q(row.carrier) + ', ' + varMap + ')');
    body.push('  rows.set(' + q(row.component) + ', ' + varRow + ')');
    i += 1;
  }
  return [
    'function ' + style + 'Rows(): Map<string, KitCarrierRow> {',
    '  const rows: Map<string, KitCarrierRow> = new Map<string, KitCarrierRow>()',
    ...body,
    '  return rows',
    '}',
    ''
  ].join('\n');
}

function renderStylePalette(style, light, dark) {
  return [
    'function ' + style + 'Palette(): KitCarrierPalette {',
    renderMap('light', light),
    '  ' + renderMap('dark', dark).trim().replace(/^const/, 'const').split('\n').join('\n  '),
    '  return new KitCarrierPalette(light, dark)',
    '}',
    ''
  ].join('\n');
}


// ─────────────────── E1–E5：运行时数据面（S6b-2 / 裁定 7477060926）───────────────────
// ArkTS 三条硬限制决定生成形态（不是风格选择）：
//   ① arkts-no-untyped-obj-literals：对象字面量必须对应已声明的 class → 一律生成 class + new
//   ② arkts-no-noninferrable-arr-literals：数组字面量元素类型必须可推断 → 不在数组里放裸对象
//   ③ arkts-no-comma-outside-loops：逗号运算符只能用在 for → 表一律 new Map() + .set()
const q3 = (s) => "'" + String(s).split('\\').join('\\\\').split("'").join("\\'") + "'";
const camel = (s) => s.replace(/_(n|d)(?=[a-z0-9])/g, (m, p) => p === 'n' ? 'N' : 'D');

/** 解析风格 token 的某一段，返回「键 → 字段对象」的有序条目。 */
function groupOf(tokens, group) {
  const g = tokens[group] || {};
  return Object.keys(g).sort().map((k) => ({ key: k, value: g[k] || {} }));
}

/** E1：阴影档位（六档；divider.color 存角色名，运行时再算）。 */
function e1(classSuffix, tokens) {
  const L = [];
  L.push('/** E1 阴影档位（' + classSuffix + '）。 */');
  L.push('export class KitElevation' + classSuffix + ' {');
  L.push('  level: string = \'\'');
  L.push('  radius: number = 0');
  L.push('  offsetY: number = 0');
  L.push('  opacity: number = 0');
  L.push('  color: string = \'#00000000\'');
  L.push('  dividerWidth: number = 0');
  L.push('  dividerColor: string = \'outlineVariant\'');
  L.push('  constructor(level: string, radius: number, offsetY: number, opacity: number, color: string, dividerWidth: number, dividerColor: string) {');
  L.push('    this.level = level');
  L.push('    this.radius = radius');
  L.push('    this.offsetY = offsetY');
  L.push('    this.opacity = opacity');
  L.push('    this.color = color');
  L.push('    this.dividerWidth = dividerWidth');
  L.push('    this.dividerColor = dividerColor');
  L.push('  }');
  L.push('}');
  L.push('function elevations' + classSuffix + '(): Map<string, KitElevation' + classSuffix + '> {');
  L.push('  const m: Map<string, KitElevation' + classSuffix + '> = new Map<string, KitElevation' + classSuffix + '>()');
  for (const e of groupOf(tokens, 'elevation')) {
    const v = e.value;
    const d = v.divider || {};
    L.push('  m.set(' + q3(e.key) + ', new KitElevation' + classSuffix + '(' + q3(e.key) + ', ' + Number(v.radius || 0) + ', ' +
      Number(v.offsetY || 0) + ', ' + Number(v.opacity || 0) + ', ' + q3(v.color || '#00000000') + ', ' +
      Number(d.width || 0) + ', ' + q3(d.color || 'outlineVariant') + '))');
  }
  L.push('  return m');
  L.push('}');
  return L.join('\n');
}

/** E2：动效（时长数值 + 缓动字符串；两档键值全不同）。 */
function e2(classSuffix, tokens) {
  const mo = tokens.motion || {};
  const dur = Object.keys(mo.duration || {}).sort();
  const ease = Object.keys(mo.easing || {}).sort();
  const L = [];
  L.push('/** E2 动效时长（' + classSuffix + '）。 */');
  L.push('function durations' + classSuffix + '(): Map<string, number> {');
  L.push('  const m: Map<string, number> = new Map<string, number>()');
  for (const k of dur) L.push('  m.set(' + q3(k) + ', ' + Number(mo.duration[k]) + ')');
  L.push('  return m');
  L.push('}');
  L.push('/** E2 缓动曲线（' + classSuffix + '）。 */');
  L.push('function easings' + classSuffix + '(): Map<string, string> {');
  L.push('  const m: Map<string, string> = new Map<string, string>()');
  for (const k of ease) L.push('  m.set(' + q3(k) + ', ' + q3(mo.easing[k]) + ')');
  L.push('  return m');
  L.push('}');
  return L.join('\n');
}

/** E3：完整排版对象（size/lineHeight/tracking/weight/fontFamily）。 */
function e3(classSuffix, tokens) {
  const L = [];
  L.push('/** E3 排版对象（' + classSuffix + '）。 */');
  L.push('export class KitTypeStyle' + classSuffix + ' {');
  L.push('  scale: string = \'\'');
  L.push('  size: number = 0');
  L.push('  lineHeight: number = 0');
  L.push('  tracking: number = 0');
  L.push('  weight: number = 400');
  L.push('  fontFamily: string = \'\'');
  L.push('  constructor(scale: string, size: number, lineHeight: number, tracking: number, weight: number, fontFamily: string) {');
  L.push('    this.scale = scale');
  L.push('    this.size = size');
  L.push('    this.lineHeight = lineHeight');
  L.push('    this.tracking = tracking');
  L.push('    this.weight = weight');
  L.push('    this.fontFamily = fontFamily');
  L.push('  }');
  L.push('}');
  L.push('function typeStyles' + classSuffix + '(): Map<string, KitTypeStyle' + classSuffix + '> {');
  L.push('  const m: Map<string, KitTypeStyle' + classSuffix + '> = new Map<string, KitTypeStyle' + classSuffix + '>()');
  for (const e of groupOf(tokens, 'typography')) {
    const v = e.value;
    L.push('  m.set(' + q3(e.key) + ', new KitTypeStyle' + classSuffix + '(' + q3(e.key) + ', ' + Number(v.size || 0) + ', ' +
      Number(v.lineHeight || 0) + ', ' + Number(v.tracking || 0) + ', ' + Number(v.weight || 400) + ', ' + q3(v.fontFamily || '') + '))');
  }
  L.push('  return m');
  L.push('}');
  return L.join('\n');
}

/** E4：色板对象（md3 四套；harmony 明暗各一套）。 */
function e4(classSuffix, tokens) {
  const L = [];
  L.push('/** E4 色板（' + classSuffix + '）：键 = 色板 id，值 = {light, dark}。 */');
  L.push('function schemes' + classSuffix + '(): Map<string, KitCarrierPalette> {');
  L.push('  const m: Map<string, KitCarrierPalette> = new Map<string, KitCarrierPalette>()');
  const list = Array.isArray(tokens.schemes) && tokens.schemes.length > 0
    ? tokens.schemes.map((s) => ({ id: s.id || s.name || 'default', light: s.light || {}, dark: s.dark || {} }))
    : [{ id: 'default', light: (tokens.color && tokens.color.light) || {}, dark: (tokens.color && tokens.color.dark) || {} }];
  for (const s of list) {
    L.push('  {');
    L.push('    const light: Map<string, string> = new Map<string, string>()');
    for (const k of Object.keys(s.light).sort()) L.push('    light.set(' + q3(k) + ', ' + q3(s.light[k]) + ')');
    L.push('    const dark: Map<string, string> = new Map<string, string>()');
    for (const k of Object.keys(s.dark).sort()) L.push('    dark.set(' + q3(k) + ', ' + q3(s.dark[k]) + ')');
    L.push('    m.set(' + q3(s.id) + ', new KitCarrierPalette(light, dark))');
    L.push('  }');
  }
  L.push('  return m');
  L.push('}');
  return L.join('\n');
}

/** E5：材质配置（两档逐字节相同；class 形态便于 ArkTS）。 */
function e5(classSuffix, tokens) {
  const m = tokens.material || {};
  const le = m.lightEffect || {};
  const L = [];
  L.push('/** E5 材质配置（' + classSuffix + '）。 */');
  L.push('export class KitMaterialConfig' + classSuffix + ' {');
  L.push('  lightEffectColor: string = \'#66FFFFFF\'');
  L.push('  applyShadow: boolean = true');
  L.push('  constructor(lightEffectColor: string, applyShadow: boolean) {');
  L.push('    this.lightEffectColor = lightEffectColor');
  L.push('    this.applyShadow = applyShadow');
  L.push('  }');
  L.push('}');
  L.push('function material' + classSuffix + '(): KitMaterialConfig' + classSuffix + ' {');
  L.push('  return new KitMaterialConfig' + classSuffix + '(' + q3(le.color || '#66FFFFFF') + ', ' + (m.applyShadow === true) + ')');
  L.push('}');
  return L.join('\n');
}


/** E6：波形参数（S6b-5 裁定 #7608424136 (d)）——投影 tokens.progress 的波形组。
 *  harmony 档取中性值 0（不消费；第 1 道键集纪律要求同键集），是否消费由能力位 waveProgress 决定。
 *  真源键：progress.waveAmplitude / waveWavelength / waveWavelengthIndeterminate / waveHeight / trackGap / waveCycleDuration。 */
function e6(classSuffix, tokens) {
  const p = tokens.progress || {};
  const L = [];
  L.push('/** E6 波形参数（' + classSuffix + '）：键 = token 名，值 = vp / ms。 */');
  L.push('function waves' + classSuffix + '(): Map<string, number> {');
  L.push('  const m: Map<string, number> = new Map<string, number>()');
  for (const k of WAVE_KEYS) {
    const v = Number(p[k]);
    L.push('  m.set(' + q3(k) + ', ' + (Number.isFinite(v) ? v : 0) + ')');
  }
  L.push('  return m');
  L.push('}');
  return L.join('\n');
}

/** E4b：颜色角色集合（class 形态，字段 = E4 表里的实际角色键；ArkTS 不接受 Record 点号取值）。 */
function e4b(classSuffix, tokens) {
  const list = Array.isArray(tokens.schemes) && tokens.schemes.length > 0
    ? tokens.schemes.map((s) => s.light || {})
    : [(tokens.color && tokens.color.light) || {}];
  const roles = [...new Set([].concat(...list.map((o) => Object.keys(o))))].sort();
  const L = [];
  L.push('/** E4b 颜色角色（' + classSuffix + '）：字段 = E4 色板里的实际角色键。 */');
  L.push('export class KitColorScheme' + classSuffix + ' {');
  for (const r of roles) L.push('  ' + r + ": string = '#00000000'");
  L.push('}');
  L.push('/** 按风格/色板/明暗装配一个颜色角色集合（未知角色留透明，不抛）。 */');
  L.push('function colorScheme' + classSuffix + '(): Map<string, KitColorScheme' + classSuffix + '> {');
  L.push('  const out: Map<string, KitColorScheme' + classSuffix + '> = new Map<string, KitColorScheme' + classSuffix + '>()');
  L.push('  const tables: Map<string, KitCarrierPalette> = schemes' + classSuffix + '()');
  L.push('  tables.forEach((pal: KitCarrierPalette, id: string) => {');
  L.push('    for (const dark of [false, true]) {');
  L.push('      const src: Map<string, string> = dark ? pal.dark : pal.light');
  L.push('      const one: KitColorScheme' + classSuffix + ' = new KitColorScheme' + classSuffix + '()');
  for (const r of roles) L.push("      one." + r + " = src.get('" + r + "') === undefined ? '#00000000' : (src.get('" + r + "') as string)");
  L.push("      out.set(id + (dark ? ':dark' : ':light'), one)");
  L.push('    }');
  L.push('  })');
  L.push('  return out');
  L.push('}');
  return L.join('\n');
}

function build() {
  const workloads = [];
  for (const st of STYLES) {
    const carriers = readJson(st.carriers);
    const tokens = readJson(st.tokens);
    const light = palette(st.lightAt(tokens), ROLES);
    const dark = palette(st.darkAt(tokens), ROLES);
    const type = new Map();
    for (const [k, v] of Object.entries(tokens.typography || {})) type.set(k, typeof v === 'object' && v !== null ? Number(v.size ?? 14) : Number(v ?? 14));
    const radius = new Map();
    for (const [k, v] of Object.entries(tokens.radius || {})) radius.set(k, Number(v));
    const spacing = new Map();
    for (const [k, v] of Object.entries(tokens.spacing || {})) spacing.set(k, Number(v));
    // 一个 <token>.<role> 的解析顺序：颜色 → 圆角 → 间距 → 字号。
    // 为什么不止颜色：styleMap 里也有 borderRadius:<token>.full 这类非颜色位（ADR 0012 的样式位
    // 是多组的）；只查颜色会把 full 解析成回落值，生成物就成了假数据。
    const look = (role) => {
      const c = light.get(role);
      if (c !== undefined) return c;
      const r = radius.get(role);
      if (r !== undefined) return String(r);
      const s = spacing.get(role);
      if (s !== undefined) return String(s);
      const t = type.get(role);
      if (t !== undefined) return String(t);
      return undefined;
    };
    const rows = (carriers.components || []).map((r) => ({
      component: r.component,
      carrier: r.carrier && r.carrier.name ? r.carrier.name : '',
      resolved: resolveStyleMap(r.styleMap, look)
    }));
    workloads.push({ id: st.id, rows, light, dark, type, radius, spacing });
  }

  const head = [
    '/**',
    ' * CarrierTokens.ets —— **生成物，勿手改**。',
    ' *',
    ' * 生成器：scripts/gen-carrier-tokens.mjs（--check 挂在 scripts/build.sh）',
    ' * 真源：shared/theme/carriers.<style>.json（载体选型 + 样式位映射）',
    ' *       + md3 / harmony 的 token 数值 JSON（styleMap 里 <token>.<role> 的解析值）',
    ' *',
    ' * 取值口径：只读常量 + 表查，不写风格分支（ADR 0012 决定 2）。',
    ' * 风格 id 来自 AppStorage(\'kit.style\')，由宿主写入；缺省回落 md3。',
    ' */',
    '',
    '/** 一条载体登记：官方件名 + 已解析的样式位（键 = 中性样式位，值 = 官方属性:解析值）。 */',
    'export class KitCarrierRow {',
    '  readonly carrier: string',
    '  readonly style: Map<string, string>',
    '',
    '  constructor(carrier: string, style: Map<string, string>) {',
    '    this.carrier = carrier',
    '    this.style = style',
    '  }',
    '}',
    '',
    '/** 一套风格的语义色：明暗两组，角色 → 颜色值。 */',
    'export class KitCarrierPalette {',
    '  readonly light: Map<string, string>',
    '  readonly dark: Map<string, string>',
    '',
    '  constructor(light: Map<string, string>, dark: Map<string, string>) {',
    '    this.light = light',
    '    this.dark = dark',
    '  }',
    '}',
    '',
    'const EMPTY_ROW: KitCarrierRow = new KitCarrierRow(\'\', new Map<string, string>())',
    ''
  ].join('\n');

  const numTable = (fn, map) => {
    const lines = [fn + ': Map<string, number> = new Map<string, number>()'];
    for (const [k, v] of map) lines.push(fn + '.set(' + q(k) + ', ' + v + ')');
    return lines;
  };
  const numeric = workloads.map((w) => {
    const typeLines = numTable('KIT_TYPE_' + w.id.toUpperCase(), w.type);
    const radiusLines = numTable('KIT_RADIUS_' + w.id.toUpperCase(), w.radius);
    const spacingLines = numTable('KIT_SPACING_' + w.id.toUpperCase(), w.spacing);
    return [
      'const ' + typeLines[0],
      ...typeLines.slice(1),
      'const ' + radiusLines[0],
      ...radiusLines.slice(1),
      'const ' + spacingLines[0],
      ...spacingLines.slice(1),
      ''
    ].join('\n');
  }).join('\n');
  const body = numeric + workloads.map((w) => renderStyleRows(w.id, w.rows) + renderStylePalette(w.id, w.light, w.dark)).join('\n');

  const tables = [
    'function buildRows(): Map<string, Map<string, KitCarrierRow>> {',
    '  const all: Map<string, Map<string, KitCarrierRow>> = new Map<string, Map<string, KitCarrierRow>>()',
    ...workloads.map((w) => '  all.set(' + q(w.id) + ', ' + w.id + 'Rows())'),
    '  return all',
    '}',
    '',
    'function buildPalettes(): Map<string, KitCarrierPalette> {',
    '  const all: Map<string, KitCarrierPalette> = new Map<string, KitCarrierPalette>()',
    ...workloads.map((w) => '  all.set(' + q(w.id) + ', ' + w.id + 'Palette())'),
    '  return all',
    '}',
    '',
    'const ROWS_ALL: Map<string, Map<string, KitCarrierRow>> = buildRows()',
    'const PALETTES_ALL: Map<string, KitCarrierPalette> = buildPalettes()',
    '',
    'const TYPE_ALL: Map<string, Map<string, number>> = new Map<string, Map<string, number>>()',
    'TYPE_ALL.set(\'md3\', KIT_TYPE_MD3)',
    'TYPE_ALL.set(\'harmony\', KIT_TYPE_HARMONY)',
    '',
    'const RADIUS_ALL: Map<string, Map<string, number>> = new Map<string, Map<string, number>>()',
    'RADIUS_ALL.set(\'md3\', KIT_RADIUS_MD3)',
    'RADIUS_ALL.set(\'harmony\', KIT_RADIUS_HARMONY)',
    '',
    'const SPACING_ALL: Map<string, Map<string, number>> = new Map<string, Map<string, number>>()',
    'SPACING_ALL.set(\'md3\', KIT_SPACING_MD3)',
    'SPACING_ALL.set(\'harmony\', KIT_SPACING_HARMONY)',
    '',
    '/** 取字号（typography 的 size，单位 vp）。 */',
    'export function kitCarrierTypeSize(style: string, scale: string, fallback: number): number {',
    '  const m: Map<string, number> | undefined = TYPE_ALL.get(style)',
    '  if (m === undefined) {',
    '    return fallback',
    '  }',
    '  const hit: number | undefined = m.get(scale)',
    '  return hit === undefined ? fallback : hit',
    '}',
    '',
    '/** 取圆角（radius 的数值，单位 vp）。 */',
    'export function kitCarrierRadius(style: string, shape: string, fallback: number): number {',
    '  const m: Map<string, number> | undefined = RADIUS_ALL.get(style)',
    '  if (m === undefined) {',
    '    return fallback',
    '  }',
    '  const hit: number | undefined = m.get(shape)',
    '  return hit === undefined ? fallback : hit',
    '}',
    '',
    '/** 取间距（spacing 的数值，单位 vp）。 */',
    'export function kitCarrierSpacing(style: string, step: string, fallback: number): number {',
    '  const m: Map<string, number> | undefined = SPACING_ALL.get(style)',
    '  if (m === undefined) {',
    '    return fallback',
    '  }',
    '  const hit: number | undefined = m.get(step)',
    '  return hit === undefined ? fallback : hit',
    '}',
    '',
    '/** 取某风格下某组件的载体登记；未登记回落空行（调用方负责兜底）。 */',
    'export function kitCarrierRow(component: string, style: string): KitCarrierRow {',
    '  const rows: Map<string, KitCarrierRow> | undefined = ROWS_ALL.get(style)',
    '  if (rows === undefined) {',
    '    return EMPTY_ROW',
    '  }',
    '  const row: KitCarrierRow | undefined = rows.get(component)',
    '  return row === undefined ? EMPTY_ROW : row',
    '}',
    '',
    '/** 取某风格下某组件的某个样式位（未登记时用调用方给的兜底色）。 */',
    'export function kitCarrierStyle(component: string, style: string, key: string, fallback: string): string {',
    '  const row: KitCarrierRow = kitCarrierRow(component, style)',
    '  const hit: string | undefined = row.style.get(key)',
    '  return hit === undefined ? fallback : hit',
    '}',
    '',
    '/** 取某风格某明暗的语义色（未登记时用调用方给的兜底色）。 */',
    'export function kitCarrierColor(style: string, dark: boolean, role: string, fallback: string): string {',
    '  const pal: KitCarrierPalette | undefined = PALETTES_ALL.get(style)',
    '  if (pal === undefined) {',
    '    return fallback',
    '  }',
    '  const group: Map<string, string> = dark ? pal.dark : pal.light',
    '  const hit: string | undefined = group.get(role)',
    '  return hit === undefined ? fallback : hit',
    '}',
    ''
  ].join('\n');

  // ── E1–E5：表 + 取值函数（S6b-2）。全部按 ArkTS 合法形态生成。─────────────────
  const e1md3 = e1('Md3', readJson(STYLES[0].tokens));
  const e1har = e1('Harmony', readJson(STYLES[1].tokens));
  const e2md3 = e2('Md3', readJson(STYLES[0].tokens));
  const e2har = e2('Harmony', readJson(STYLES[1].tokens));
  const e3md3 = e3('Md3', readJson(STYLES[0].tokens));
  const e3har = e3('Harmony', readJson(STYLES[1].tokens));
  const e4md3 = e4('Md3', readJson(STYLES[0].tokens));
  const e4har = e4('Harmony', readJson(STYLES[1].tokens));
  const e5md3 = e5('Md3', readJson(STYLES[0].tokens));
  const e5har = e5('Harmony', readJson(STYLES[1].tokens));
  const e4bmd3 = e4b('Md3', readJson(STYLES[0].tokens));
  const e4bhar = e4b('Harmony', readJson(STYLES[1].tokens));
  const e6md3 = e6('Md3', readJson(STYLES[0].tokens));
  const e6har = e6('Harmony', readJson(STYLES[1].tokens));

  const runtime = [
    e1md3, e1har, e2md3, e2har, e3md3, e3har, e4md3, e4har, e5md3, e5har, e4bmd3, e4bhar, e6md3, e6har,
    '',
    'const ELEVATIONS_MD3: Map<string, KitElevationMd3> = elevationsMd3()',
    'const ELEVATIONS_HARMONY: Map<string, KitElevationHarmony> = elevationsHarmony()',
    'const DURATIONS_MD3: Map<string, number> = durationsMd3()',
    'const DURATIONS_HARMONY: Map<string, number> = durationsHarmony()',
    'const EASINGS_MD3: Map<string, string> = easingsMd3()',
    'const EASINGS_HARMONY: Map<string, string> = easingsHarmony()',
    'const WAVES_MD3: Map<string, number> = wavesMd3()',
    'const WAVES_HARMONY: Map<string, number> = wavesHarmony()',
    'const TYPESTYLES_MD3: Map<string, KitTypeStyleMd3> = typeStylesMd3()',
    'const TYPESTYLES_HARMONY: Map<string, KitTypeStyleHarmony> = typeStylesHarmony()',
    'const SCHEMES_MD3: Map<string, KitCarrierPalette> = schemesMd3()',
    'const SCHEMES_HARMONY: Map<string, KitCarrierPalette> = schemesHarmony()',
    'const MATERIAL_MD3: KitMaterialConfigMd3 = materialMd3()',
    'const MATERIAL_HARMONY: KitMaterialConfigHarmony = materialHarmony()',
    'const COLORSCHEMES_MD3: Map<string, KitColorSchemeMd3> = colorSchemeMd3()',
    'const COLORSCHEMES_HARMONY: Map<string, KitColorSchemeHarmony> = colorSchemeHarmony()',
    '',
    '/** E1：取阴影档（未登记回落到零阴影）。 */',
    'export function kitCarrierElevation(style: string, level: string): KitElevationMd3 {',
    '  const table: Map<string, KitElevationMd3> = style === \'harmony\' ? elevationsHarmony() : ELEVATIONS_MD3',
    '  const hit: KitElevationMd3 | undefined = table.get(level)',
    '  if (hit !== undefined) {',
    '    return hit',
    '  }',
    '  return new KitElevationMd3(level, 0, 0, 0, \'#00000000\', 0, \'outlineVariant\')',
    '}',
    '',
    '/** E2：取动效时长（毫秒）。 */',
    'export function kitCarrierDuration(style: string, key: string, fallback: number): number {',
    '  const table: Map<string, number> = style === \'harmony\' ? DURATIONS_HARMONY : DURATIONS_MD3',
    '  const hit: number | undefined = table.get(key)',
    '  return hit === undefined ? fallback : hit',
    '}',
    '',
    '/** E2：取缓动曲线。 */',
    'export function kitCarrierEasing(style: string, key: string, fallback: string): string {',
    '  const table: Map<string, string> = style === \'harmony\' ? EASINGS_HARMONY : EASINGS_MD3',
    '  const hit: string | undefined = table.get(key)',
    '  return hit === undefined ? fallback : hit',
    '}',
    '',
    '/** E6：取波形参数（键 = progress.waveAmplitude | waveWavelength | waveWavelengthIndeterminate | waveHeight | trackGap | waveCycleDuration）。 */',
    'export function kitCarrierWave(style: string, key: string, fallback: number): number {',
    '  const table: Map<string, number> = style === \'harmony\' ? WAVES_HARMONY : WAVES_MD3',
    '  const hit: number | undefined = table.get(key)',
    '  return hit === undefined ? fallback : hit',
    '}',
    '',
    '/** E3：取完整排版对象。 */',
    'export function kitCarrierTypeStyle(style: string, scale: string): KitTypeStyleMd3 {',
    '  const table: Map<string, KitTypeStyleMd3> = style === \'harmony\' ? typeStylesHarmony() : TYPESTYLES_MD3',
    '  const hit: KitTypeStyleMd3 | undefined = table.get(scale)',
    '  if (hit !== undefined) {',
    '    return hit',
    '  }',
    '  return new KitTypeStyleMd3(scale, 14, 20, 0, 400, \'\')',
    '}',
    '',
    '/** E4：取某风格的色板 id 列表。 */',
    'export function kitCarrierSchemeIds(style: string): string[] {',
    '  const table: Map<string, KitCarrierPalette> = style === \'harmony\' ? SCHEMES_HARMONY : SCHEMES_MD3',
    '  return Array.from(table.keys())',
    '}',
    '',
    '/** E4：取某风格某色板某明暗的调色板。 */',
    'export function kitCarrierScheme(style: string, scheme: string, dark: boolean): Map<string, string> {',
    '  const table: Map<string, KitCarrierPalette> = style === \'harmony\' ? SCHEMES_HARMONY : SCHEMES_MD3',
    '  const pal: KitCarrierPalette | undefined = table.get(scheme)',
    '  if (pal === undefined) {',
    '    return new Map<string, string>()',
    '  }',
    '  return dark ? pal.dark : pal.light',
    '}',
    '',
    '/** E4b：取某风格某色板某明暗的颜色角色集合（字段 = 角色键）。 */',
    'export function kitCarrierColorScheme(style: string, scheme: string, dark: boolean): KitColorSchemeMd3 {',
    '  const table: Map<string, KitColorSchemeMd3> = style === \'harmony\' ? COLORSCHEMES_HARMONY : COLORSCHEMES_MD3',
    '  const key: string = scheme + (dark ? \':dark\' : \':light\')',
    '  const hit: KitColorSchemeMd3 | undefined = table.get(key)',
    '  if (hit !== undefined) {',
    '    return hit',
    '  }',
    '  const first: string[] = Array.from(table.keys())',
    '  return first.length > 0 ? (table.get(first[0]) as KitColorSchemeMd3) : new KitColorSchemeMd3()',
    '}',
    '',
    '/** E5：取材质配置（两档逐字节相同）。 */',
    'export function kitCarrierMaterialConfig(style: string): KitMaterialConfigMd3 {',
    '  return style === \'harmony\' ? materialHarmony() : MATERIAL_MD3',
    '}',
    ''
  ].join('\n');

  return head + '\n' + body + '\n' + tables + '\n' + runtime;
}

/**
 * 载体策略表的 token 引用审计：把两份表里所有 <token>.X 引用逐一与两份 token JSON 的
 * color / radius / spacing / typography / elevation 五组键集对拍，报告无法解析的引用。
 * 为什么要它：S2 填表时把官方 shape 档名（shapeCorner*）与组件档位名（iconM / spinnerM）
 * 当成了本仓 token 角色，生成器只会在运行时回落成一个「看起来正常」的色值，不报错——
 * 这类错只有静态对拍能抓出来。
 * 用法：node scripts/gen-carrier-tokens.mjs --audit（rc=0 且 missing=0 才算通过）
 */
function audit() {
  const missing = [];
  let total = 0;
  const keySets = [];
  for (const st of STYLES) {
    const tokens = readJson(st.tokens);
    const keys = new Set();
    for (const group of ['radius', 'spacing', 'typography', 'elevation']) {
      for (const k of Object.keys(tokens[group] || {})) keys.add(k);
    }
    // 颜色角色在嵌套里：md3 是 schemes.<scheme>.light/dark，harmony 是 color.light/dark。
    // 只取顶层键会把 color 读成 ['light','dark']，于是所有 <token>.primary 之类都被误判为缺失。
    for (const pal of [st.lightAt(tokens), st.darkAt(tokens)]) {
      for (const k of Object.keys(pal || {})) keys.add(k);
    }
    for (const k of Object.keys((tokens.color && tokens.color.light) || {})) keys.add(k);
    keySets.push({ id: st.id, keys });
  }
  for (const st of STYLES) {
    const carriers = readJson(st.carriers);
    for (const row of carriers.components || []) {
      for (const [slot, raw] of Object.entries(row.styleMap || {})) {
        const m = TOKEN_REF.exec(String(raw));
        if (m === null) continue;
        total += 1;
        const role = m[2];
        const hit = keySets.some((k) => k.keys.has(role));
        if (!hit) missing.push({ style: st.id, component: row.component, slot, role });
      }
    }
  }
  // E6 值级对拍（S6b-5 裁定 (d)）：两档 tokens 的 progress 波形组必须存在且为数值（第 1 道键集纪律）。
  for (const st of STYLES) {
    const tokens = readJson(st.tokens);
    const p = tokens.progress || {};
    for (const k of WAVE_KEYS) {
      total += 1;
      if (typeof p[k] !== 'number') missing.push({ style: st.id, component: 'progress', slot: k, role: 'progress.' + k });
    }
  }
  return { total, missing };
}

const text = build();
const target = join(ROOT, OUT);
const check = process.argv.includes('--check');

if (process.argv.includes('--audit')) {
  const res = audit();
  if (res.missing.length === 0) {
    console.log('PASS gen-carrier-tokens --audit refs=' + res.total + ' missing=0');
    process.exit(0);
  }
  console.error('FAIL gen-carrier-tokens --audit refs=' + res.total + ' missing=' + res.missing.length);
  for (const m of res.missing) console.error('  ' + m.style + ' | ' + m.component + ' | ' + m.slot + ' | <token>.' + m.role);
  process.exit(1);
}

if (check) {
  const cur = existsSync(target) ? readFileSync(target, 'utf8') : null;
  if (cur === null) {
    console.error('FAIL gen-carrier-tokens: 生成物缺失 ' + OUT + '（跑 node scripts/gen-carrier-tokens.mjs）');
    process.exit(1);
  }
  if (cur !== text) {
    console.error('FAIL gen-carrier-tokens: ' + OUT + ' 与真源不一致（跑 node scripts/gen-carrier-tokens.mjs 重新生成）');
    process.exit(1);
  }
  console.log('PASS gen-carrier-tokens check=ok styles=' + STYLES.length);
  process.exit(0);
}

mkdirSync(dirname(target), { recursive: true });
writeFileSync(target, text);
console.log('gen-carrier-tokens → ' + OUT + ' (' + text.split('\n').length + ' lines)');
