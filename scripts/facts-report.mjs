#!/usr/bin/env node
/**
 * facts-report.mjs —— 现算本仓现状（组件清单 / 层序 / token 档数 / 版本号），只输出、不落快照。
 *
 * 为什么是工具不是文档：组件数、token 档数、依赖层序这类事实**每次改代码都可能变**，写成散文必然漂移。
 * 事实分层口径见 CONTRIBUTING.md：能机械判定的写门禁、上游值写 docs/facts/、本仓现状用本脚本现算。
 *
 * 用法：
 *   node scripts/facts-report.mjs            人读摘要
 *   node scripts/facts-report.mjs --json     机器可读（贴 issue / PR body 用）
 *
 * 输出（--json）：{ ok, version, harVersion, layers:[{layer, files, components, count}],
 *                   layerOrder, styles, tokens:{...按风格...},
 *                   materialSupport:{ found, declaredAt, entries:[{name, roles, via}] }, generatedAt }
 * 不写任何文件；本脚本本身不是门禁，读失败才 exit 1。
 */
import { existsSync, readFileSync, readdirSync, statSync } from 'node:fs';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const ROOT = resolve(dirname(fileURLToPath(import.meta.url)), '..');
const KIT_ETS = join(ROOT, 'packages/kit/kit/src/main/ets');
const TOKENS_DIR = join(KIT_ETS, 'tokens');
const INDEX_FILE = join(TOKENS_DIR, 'styles.index.json');
const KIT_PKG = join(ROOT, 'packages/kit/kit/oh-package.json5');
const BUILD_PROFILE = join(ROOT, 'packages/kit/kit/BuildProfile.ets');
const BARREL = join(ROOT, 'packages/kit/kit/Index.ets');

/** 层序：下标越小越底层，与 scripts/check-layer-deps.mjs 的 KIT_LAYERS 保持同口径。 */
const LAYER_ORDER = ['tokens', 'theme', 'atoms', 'molecules', 'organisms', 'demo'];
const COMPONENT_LAYERS = ['atoms', 'molecules', 'organisms'];
const STRUCT_RE = /export\s+struct\s+(Kit[A-Za-z0-9_]+)/g;

function readJson(path) {
  return JSON.parse(readFileSync(path, 'utf8'));
}

function listEts(dir) {
  if (!existsSync(dir)) return [];
  return readdirSync(dir)
    .filter((name) => name.endsWith('.ets'))
    .map((name) => join(dir, name))
    .filter((p) => statSync(p).isFile());
}

/** 一个组件文件里最多一个 export struct；按出现顺序返回。 */
function structsOf(files) {
  const out = [];
  for (const file of files) {
    const text = readFileSync(file, 'utf8');
    STRUCT_RE.lastIndex = 0;
    let match;
    while ((match = STRUCT_RE.exec(text)) !== null) {
      out.push({ name: match[1], file: file.slice(ROOT.length + 1).split('\\').join('/') });
    }
  }
  return out;
}

function versionOf() {
  const pkg = readFileSync(KIT_PKG, 'utf8').match(/"version"\s*:\s*"([^"]+)"/);
  const har = existsSync(BUILD_PROFILE)
    ? readFileSync(BUILD_PROFILE, 'utf8').match(/HAR_VERSION\s*=\s*'([^']+)'/)
    : null;
  return { version: pkg ? pkg[1] : null, harVersion: har ? har[1] : null };
}

/** token 真源统计：色角色数、各段档数、上游版本锚。 */
function tokenStats(styleId) {
  const idx = existsSync(INDEX_FILE) ? readJson(INDEX_FILE) : {};
  const declared = idx && idx.sources ? idx.sources[styleId] : undefined;
  const rel = typeof declared === 'string' && declared !== ''
    ? declared
    : 'packages/md3/kit/src/main/ets/tokens/styles/' + styleId + '.tokens.json';
  const abs = join(ROOT, rel);
  if (!existsSync(abs)) return { style: styleId, error: 'missing ' + rel };
  const t = readJson(abs);
  const count = (v) => (v && typeof v === 'object' ? Object.keys(v).length : 0);
  return {
    style: styleId,
    file: rel,
    upstreamVersion: t.upstreamVersion !== undefined ? t.upstreamVersion : null,
    colorRoles: count(t.color && t.color.light),
    schemes: count(t.schemes),
    radius: count(t.radius),
    spacing: count(t.spacing),
    typography: count(t.typography),
    elevation: count(t.elevation),
    motionDuration: count(t.motion && t.motion.duration),
    motionEasing: count(t.motion && t.motion.easing),
    state: count(t.state)
  };
}

/**
 * 材质支持矩阵是「本仓现状」，直接从桶里抓登记表（不猜）。
 * #40 起登记项是「组件名 + 组件内固定角色 + via」：三项生效位组件的 via 必须为「自动生效」（组件无 material prop）。
 */
function materialSupportOf() {
  if (!existsSync(BARREL)) return null;
  const text = readFileSync(BARREL, 'utf8');
  const at = text.indexOf('export const MATERIAL_SUPPORT');
  if (at < 0) return null;
  const tail = text.slice(at);
  const entries = [];
  const entryRe = /new MaterialSupport\(\s*'([^']*)'\s*,\s*\[([^\]]*)\]\s*,\s*'([^']*)'/g;
  let m;
  while ((m = entryRe.exec(tail)) !== null) {
    const roles = [];
    const roleRe = /MaterialRole\.(\w+)/g;
    let r;
    while ((r = roleRe.exec(m[2])) !== null) roles.push(r[1]);
    entries.push({ name: m[1], roles, via: m[3] });
  }
  return { found: true, declaredAt: 'packages/kit/kit/Index.ets', entries };
}

let report;
try {
  const index = existsSync(INDEX_FILE) ? readJson(INDEX_FILE) : { styles: [] };
  const styles = Array.isArray(index.styles) ? index.styles : [];
  const layers = COMPONENT_LAYERS.map((layer) => {
    const files = listEts(join(KIT_ETS, layer));
    const structs = structsOf(files);
    return { layer, files: files.length, components: structs.map((s) => s.name).sort(), count: structs.length };
  });
  const tokens = styles.map((id) => tokenStats(id));
  const v = versionOf();
  report = {
    ok: true,
    version: v.version,
    harVersion: v.harVersion,
    defaultStyle: index.default || null,
    styles,
    layerOrder: LAYER_ORDER,
    layers,
    componentCount: layers.reduce((sum, l) => sum + l.count, 0),
    tokens,
    materialSupport: materialSupportOf(),
    generatedAt: new Date().toISOString()
  };
} catch (error) {
  report = { ok: false, error: String(error && error.message ? error.message : error) };
}

if (process.argv.includes('--json')) {
  console.log(JSON.stringify(report, null, 2));
} else if (report.ok) {
  console.log('arkui-kit 现状（本次现算，不是入库快照）');
  console.log('  版本：kit ' + report.version + (report.harVersion ? ' / HAR_VERSION ' + report.harVersion : ''));
  console.log('  层序：' + report.layerOrder.join(' < '));
  for (const l of report.layers) {
    console.log('  ' + l.layer + '：' + l.count + ' 个（' + l.components.join(', ') + '）');
  }
  console.log('  组件合计：' + report.componentCount);
  console.log('  风格：' + report.styles.join(', ') + '（默认 ' + report.defaultStyle + '）');
  for (const t of report.tokens) {
    if (t.error) {
      console.log('  token[' + t.style + ']：' + t.error);
      continue;
    }
    console.log('  token[' + t.style + '] upstream=' + t.upstreamVersion
      + ' 色角色=' + t.colorRoles + ' 色板=' + t.schemes + ' typescale=' + t.typography
      + ' elevation=' + t.elevation + ' motion=' + t.motionDuration + '+' + t.motionEasing
      + ' state=' + t.state + ' radius=' + t.radius + ' spacing=' + t.spacing);
  }
  const mats = report.materialSupport && Array.isArray(report.materialSupport.entries) ? report.materialSupport.entries : null;
  if (mats === null) {
    console.log('  材质支持矩阵：未找到');
  } else {
    for (const e of mats) {
      console.log('  材质[' + e.name + '] roles=' + (e.roles.length ? e.roles.join('/') : '-') + ' via=' + e.via);
    }
  }
} else {
  console.error('FAIL facts-report: ' + report.error);
}
process.exit(report.ok ? 0 : 1);