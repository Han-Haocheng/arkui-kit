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

  return head + '\n' + body + '\n' + tables;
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
