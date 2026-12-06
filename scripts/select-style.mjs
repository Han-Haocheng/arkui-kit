#!/usr/bin/env node
/**
 * select-style.mjs —— 风格选择（参数化版：布局 P0 / #158）。
 *
 * 仓里有多套风格包（`shared/contract/index.contract.json` 的 `packages.<id>`）。本脚本把 `--template <id>`
 * 选中的风格灌进 demo 宿主，产出三样生成物：
 *   ① `<host>/kit.generated.ets` —— 该风格包的显式具名 re-export（禁 `export *`，ADR 0010 §2 / §4）；
 *   ② `<host>/nav.generated.ets` —— 底栏导航项 = `demo/pages.manifest.json` ∩ 该风格导出集；
 *   ③ `demo/src/main/resources/base/profile/main_pages.json` —— 可用页（同 ②），编译不进去的页不写进路由。
 * 并断言：manifest 每页「所需导出 ⊆ 所选风格导出集」，缺就 exit 1 点名缺哪些名字。
 *
 * 为什么靠生成物选风格：ADR 0010 §4 把风格切换从运行时改成编译期——`KitStyleId` 在各包里收窄成单字面量，
 * 宿主页面统一从生成桶取组件，换风格 = 换一个生成文件 + 重新构建。
 *
 * 用法：
 *   node scripts/select-style.mjs --template md3           生成（demo 宿主，md3 风格）
 *   node scripts/select-style.mjs --template harmony       生成（demo 宿主，鸿蒙风格；需 manifest 先收敛）
 *   node scripts/select-style.mjs --check --template md3   只校验不写盘（build.sh / CI 用这一档）
 *   node scripts/select-style.mjs --host harmony-demo      只处理旧宿主（兼容期用）
 *   node scripts/select-style.mjs --check                  历史调用口径（如 harmony/build.sh）：demo=md3、旧宿主=harmony 各跑一次
 * 退出码：0=PASS / 1=FAIL。
 *
 * 宿主（`--host` 取 id 或 ETS 目录路径）：
 *   - `demo`（默认目标，单宿主方向）：出 ①②③；
 *   - `harmony-demo`（旧宿主 `harmony/demo`，P3 随目录删）：只兼容生成桶 ①，不产 nav / main_pages。
 *
 * 已知限制：
 *   - `--template harmony` 会把鸿蒙风格灌进 `demo/`，但 md3 demo 页面目前还直接 import `@arkui-kit/md3`；
 *     在页面迁到生成桶、manifest 收敛到两风格交集之前，这一步会按「缺导出」exit 1 点名（预期红灯）。
 *   - 旧宿主只做生成桶对账，不做 nav / main_pages（它页面自带导航，且随 P3 一起删）。
 */
import { existsSync, readFileSync, readdirSync, statSync, writeFileSync } from 'node:fs';
import { dirname, join, relative, resolve, sep } from 'node:path';
import { fileURLToPath } from 'node:url';

const ROOT = resolve(dirname(fileURLToPath(import.meta.url)), '..');
const CONTRACT_PATH = 'shared/contract/index.contract.json';
const MANIFEST_PATH = 'demo/pages.manifest.json';
const IDENT_RE = /^[A-Za-z_$][A-Za-z0-9_$]*$/;
const ROUTE_RE = /^pages\/[A-Za-z0-9_]+$/;
const SKIP_DIRS = new Set(['build', 'oh_modules', 'node_modules', '.git', '.hvigor', '.preview']);
// 生成物自己当然会 import 包名 / 互相 import，扫描页面 import 时跳过。
const GENERATED = new Set(['kit.generated.ets', 'nav.generated.ets']);
// 一条 import 可能跨行（生成桶会被格式化工具拆行），所以按 {([\s\S]*?)} 取名字清单。
const IMPORT_RE = /import\s+(?:type\s+)?\{([\s\S]*?)\}\s*from\s*['"]([^'"]+)['"]/g;

// 宿主：ets = ETS 源码根；resources = main_pages.json 所在目录（旧宿主没有）；manifest = 页面清单（旧宿主没有）。
const HOSTS = [
  {
    id: 'demo',
    ets: 'demo/src/main/ets',
    resources: 'demo/src/main/resources/base/profile',
    templates: ['md3', 'harmony'],
    manifest: MANIFEST_PATH,
  },
  {
    id: 'harmony-demo',
    ets: 'harmony/demo/src/main/ets',
    resources: null,
    templates: ['harmony'],
    manifest: null,
    legacy: true,
  },
];
// 不给 --template / --host 时的历史调用口径（harmony/build.sh 就是这么调的）：默认 demo 用 md3。
const LEGACY_PAIRS = [
  { host: 'demo', template: 'md3' },
  { host: 'harmony-demo', template: 'harmony' },
];

const CHECK_ONLY = process.argv.includes('--check');

function fail(lines) {
  console.error('FAIL select-style ' + lines[0]);
  for (const line of lines.slice(1)) console.error('  ' + line);
  process.exit(1);
}

function abs(p) {
  return join(ROOT, p);
}

function rel(p) {
  return relative(ROOT, p).split(sep).join('/');
}

function argValue(flag) {
  for (let i = 0; i < process.argv.length; i += 1) {
    const a = process.argv[i];
    if (a === flag) return process.argv[i + 1] === undefined ? null : process.argv[i + 1];
    if (a.startsWith(flag + '=')) return a.slice(flag.length + 1);
  }
  return null;
}

function readContract() {
  const path = abs(CONTRACT_PATH);
  if (!existsSync(path)) fail(['contract 缺失：' + CONTRACT_PATH]);
  try {
    return JSON.parse(readFileSync(path, 'utf8'));
  } catch (e) {
    fail(['contract 不是合法 JSON：' + CONTRACT_PATH + ' — ' + e.message]);
  }
  return null;
}

/** 读 packages.<template>.exported：按 contract 里的分组顺序拼成一份导出集（顺序即生成顺序）。 */
function exportedOf(contract, template) {
  const pkg = contract.packages && contract.packages[template];
  if (!pkg || !pkg.exported) fail(['contract 缺 packages.' + template + '.exported：' + CONTRACT_PATH]);
  const groups = Object.keys(pkg.exported);
  if (groups.length === 0) fail(['packages.' + template + '.exported 是空的：' + CONTRACT_PATH]);
  const names = [];
  const counts = {};
  for (const group of groups) {
    const list = pkg.exported[group];
    if (!Array.isArray(list)) fail(['contract 缺 packages.' + template + '.exported.' + group + '：' + CONTRACT_PATH]);
    counts[group] = list.length;
    for (const name of list) names.push(name);
  }
  const set = new Set();
  const dup = [];
  for (const name of names) {
    if (!IDENT_RE.test(name)) {
      fail(['contract 导出名不是合法标识符：' + JSON.stringify(name) + '（packages.' + template + '.exported）']);
    }
    if (set.has(name)) dup.push(name);
    set.add(name);
  }
  if (dup.length > 0) fail(['contract 导出名重复：' + dup.join(', ') + '（packages.' + template + '.exported）']);
  return { pkg, name: template, specifier: pkg.name, names, counts, groups, set };
}

/** 读页面清单并校验形状（schemaVersion / route / title / exports 都是硬要求）。 */
function readManifest(path) {
  const file = abs(path);
  if (!existsSync(file)) fail([path + ' 不存在——demo 宿主的页面清单缺失（每页 → 所需导出名集合）']);
  let json;
  try {
    json = JSON.parse(readFileSync(file, 'utf8'));
  } catch (e) {
    fail([path + ' 不是合法 JSON — ' + e.message]);
  }
  if (json.schemaVersion !== 1) fail([path + ' 的 schemaVersion 必须是 1（当前 ' + JSON.stringify(json.schemaVersion) + '）']);
  if (!Array.isArray(json.pages) || json.pages.length === 0) fail([path + ' 的 pages 必须是非空数组']);
  const routes = new Set();
  const problems = [];
  const pages = [];
  for (const page of json.pages) {
    const route = page && page.route;
    const title = page && page.title;
    const exports = page && page.exports;
    if (typeof route !== 'string' || !ROUTE_RE.test(route)) {
      problems.push(path + ' 页 route 不合法：' + JSON.stringify(route) + '（须形如 pages/Home）');
      continue;
    }
    if (routes.has(route)) problems.push(path + ' 页 route 重复：' + route);
    routes.add(route);
    if (typeof title !== 'string' || title.trim() === '') problems.push(path + ' 页 ' + route + ' 缺 title');
    if (!Array.isArray(exports) || exports.length === 0) {
      problems.push(path + ' 页 ' + route + ' 的 exports 必须是非空数组');
      continue;
    }
    const bad = exports.filter((n) => typeof n !== 'string' || !IDENT_RE.test(n));
    if (bad.length > 0) problems.push(path + ' 页 ' + route + ' 的 exports 有非法标识符：' + bad.join(', '));
    pages.push({ route, title, exports });
  }
  if (problems.length > 0) fail(problems);
  return pages;
}

function renderBarrel(template, exp, legacy) {
  const composition = exp.groups.map((g) => exp.counts[g] + ' ' + g).join(' + ');
  // 旧宿主（harmony/demo，P3 随目录删）保持历史文案逐字不变，免得这一笔顺手改到 harmony/。
  const generated = legacy
    ? '由 scripts/select-style.mjs 从 shared/contract/index.contract.json 的 packages.' + template + '.exported 生成（' + exp.names.length + ' 个名字）。'
    : '由 scripts/select-style.mjs --template ' + template + ' 从 shared/contract/index.contract.json 的 packages.' + template + '.exported 生成（' + exp.names.length + ' 个名字：' + composition + '）。';
  const how = legacy ? 'node scripts/select-style.mjs' : 'node scripts/select-style.mjs --template ' + template;
  const check = legacy ? 'node scripts/select-style.mjs --check' : 'node scripts/select-style.mjs --check --template ' + template;
  const head = [
    '/**',
    ' * kit.generated.ets —— 风格宿主的生成桶（**勿手改**）。',
    ' *',
    ' * ' + generated,
    ' * 风格：' + template + '（包 ' + exp.specifier + '）。显式具名 re-export，禁 export *（ADR 0010 §2 / §4）。',
    ' * 重新生成：' + how + '；校验：' + check,
    ' */',
  ];
  const clauses = exp.names.map((name, i) => '  ' + name + (i === exp.names.length - 1 ? '' : ','));
  return head.concat(['export {'], clauses, ["} from '" + exp.specifier + "';", '']).join('\n');
}

function renderNav(template, exp, pages) {
  const head = [
    '/**',
    ' * nav.generated.ets —— 底栏导航的生成物（**勿手改**）。',
    ' *',
    ' * 由 scripts/select-style.mjs --template ' + template + ' 生成：底栏项 = demo/pages.manifest.json ∩ packages.' + template + '.exported（' + pages.length + ' 项）。',
    ' * 风格：' + template + '（包 ' + exp.specifier + '）。所需导出被裁掉的页面不在底栏里，也不进 main_pages.json。',
    ' * 重新生成：node scripts/select-style.mjs --template ' + template + '；校验：node scripts/select-style.mjs --check --template ' + template,
    ' */',
    '',
    '/** 底栏一项：route 与 main_pages.json 的 src 同值（如 pages/Home），title 为底栏文案。 */',
    'export interface KitNavEntry {',
    '  route: string;',
    '  title: string;',
    '}',
    '',
    '/** 当前风格下可用的页面，顺序与 demo/pages.manifest.json 一致。 */',
    'export const KIT_NAV_ENTRIES: KitNavEntry[] = [',
  ];
  const items = pages.map((page, i) => {
    const route = page.route.split("'").join("\\'");
    const title = String(page.title).split("'").join("\\'");
    return "  { route: '" + route + "', title: '" + title + "' }" + (i === pages.length - 1 ? '' : ',');
  });
  return head.concat(items, ['];', '']).join('\n');
}

function renderMainPages(pages) {
  // 与仓里既有的 main_pages.json 逐字节一致（无结尾换行），避免生成器带出无意义 diff。
  return JSON.stringify({ src: pages.map((page) => page.route) });
}

function walkEts(dir, out) {
  for (const name of readdirSync(dir)) {
    if (SKIP_DIRS.has(name)) continue;
    const p = join(dir, name);
    const st = statSync(p);
    if (st.isDirectory()) walkEts(p, out);
    else if (name.endsWith('.ets') || name.endsWith('.ts')) out.push(p);
  }
  return out;
}

/** 断言 1：从生成桶 import 的名字 ⊆ 导出集；断言 2（仅旧宿主）：页面不得直接 import 包名。 */
function scanHostImports(host, exp) {
  const rootDir = abs(host.ets);
  const result = { files: 0, barrelImports: 0, violations: [] };
  if (!existsSync(rootDir)) return result;
  for (const file of walkEts(rootDir, [])) {
    const base = file.slice(file.lastIndexOf(sep) + 1);
    if (GENERATED.has(base)) continue;
    result.files += 1;
    const text = readFileSync(file, 'utf8');
    IMPORT_RE.lastIndex = 0;
    let m;
    while ((m = IMPORT_RE.exec(text)) !== null) {
      const specifier = m[2];
      if (specifier === exp.specifier) {
        if (host.legacy) {
          result.violations.push(rel(file) + " 直接 import '" + exp.specifier + "'——页面必须经 '../kit.generated' 生成桶取组件");
        }
        continue;
      }
      if (specifier.slice(specifier.lastIndexOf('/') + 1) !== 'kit.generated') continue;
      for (const raw of m[1].split(',')) {
        const piece = raw.trim();
        if (piece === '') continue;
        const name = piece.split(/\s+as\s+/)[0].trim().replace(/^type\s+/, '');
        result.barrelImports += 1;
        if (!exp.set.has(name)) {
          result.violations.push(rel(file) + " 从生成桶 import 了 '" + name + "'，但 contract packages." + exp.name + '.exported 里没有这个名字');
        }
      }
    }
  }
  return result;
}

/** 一个 (宿主, 风格) 的全部生成物 + 全部断言结果；不写盘。 */
function evaluate(host, template, contract) {
  const exp = exportedOf(contract, template);
  const outputs = [];
  const violations = [];
  const pages = [];
  if (host.manifest) {
    const declared = readManifest(host.manifest);
    const trimmed = [];
    for (const page of declared) {
      const missing = page.exports.filter((name) => !exp.set.has(name));
      if (missing.length > 0) trimmed.push({ route: page.route, missing });
      else pages.push(page);
    }
    if (trimmed.length > 0) {
      violations.push(
        'packages.' + template + ' 下 ' + trimmed.length + '/' + declared.length + ' 页所需导出不全（需裁剪页面或补导出）：' +
          trimmed.map((t) => t.route).join(', '),
      );
      for (const t of trimmed) {
        violations.push(t.route + ' 需要 ' + declared.filter((p) => p.route === t.route)[0].exports.length + ' 个导出，packages.' + template + '.exported 缺：' + t.missing.join(', '));
      }
    }
    if (host.resources) {
      outputs.push({ path: join(host.ets, 'kit.generated.ets'), content: renderBarrel(template, exp, host.legacy === true) });
      outputs.push({ path: join(host.ets, 'nav.generated.ets'), content: renderNav(template, exp, pages) });
      outputs.push({ path: join(host.resources, 'main_pages.json'), content: renderMainPages(pages) });
    }
  }
  if (!host.resources && outputs.length === 0) {
    outputs.push({ path: join(host.ets, 'kit.generated.ets'), content: renderBarrel(template, exp, host.legacy === true) });
  }
  const scan = scanHostImports(host, exp);
  violations.push(...scan.violations);
  return { exp, outputs, violations, pages, scan };
}

function resolveHosts(hostArg) {
  if (!hostArg) return HOSTS;
  const norm = hostArg.split(sep).join('/').replace(/^\.\//, '').replace(/\/$/, '');
  const found = HOSTS.filter((h) => h.id === norm || h.ets === norm);
  if (found.length === 0) fail(['--host ' + hostArg + ' 未登记（可用：' + HOSTS.map((h) => h.id + ' = ' + h.ets).join(' / ') + '）']);
  return found;
}

function resolvePairs(contract, templateArg, hostArg) {
  const hosts = resolveHosts(hostArg);
  const pairs = [];
  if (templateArg) {
    if (!contract.packages || !contract.packages[templateArg]) {
      fail(['--template ' + templateArg + ' 不是 contract 里的包（可用：' + Object.keys((contract && contract.packages) || {}).join(' / ') + '）']);
    }
    for (const host of hosts) {
      // 不支持该风格的宿主直接跳过（--template md3 就只处理 demo）；但显式点名 --host 时算用法错。
      if (!host.templates.includes(templateArg)) {
        if (hostArg) fail(['宿主 ' + host.id + ' 不支持风格 ' + templateArg + '（支持：' + host.templates.join(' / ') + '）']);
        continue;
      }
      if (existsSync(abs(host.ets))) pairs.push({ host, template: templateArg });
    }
  } else if (hostArg) {
    for (const host of hosts) {
      if (existsSync(abs(host.ets))) pairs.push({ host, template: host.templates[0] });
    }
  } else {
    for (const legacy of LEGACY_PAIRS) {
      const host = HOSTS.filter((h) => h.id === legacy.host)[0];
      if (host && existsSync(abs(host.ets))) pairs.push({ host, template: legacy.template });
    }
  }
  if (pairs.length === 0) {
    fail(['没有任何可处理的宿主' + (templateArg ? '（风格 ' + templateArg + ' 无可用宿主' : '（demo / harmony-demo 目录都不存在？') + '）']);
  }
  const seen = new Set();
  return pairs.filter((p) => {
    const key = p.host.id + ':' + p.template;
    if (seen.has(key)) return false;
    seen.add(key);
    return true;
  });
}

const contract = readContract();
const pairs = resolvePairs(contract, argValue('--template'), argValue('--host'));

const violations = [];
const reports = [];
const planned = [];
for (const pair of pairs) {
  const result = evaluate(pair.host, pair.template, contract);
  violations.push(...result.violations);
  reports.push({
    host: pair.host.id,
    template: pair.template,
    exports: result.exp.names.length,
    pages: result.pages.length,
    nav: pair.host.resources ? result.pages.length : 0,
    imports: result.scan.barrelImports,
  });
  for (const out of result.outputs) planned.push({ path: rel(out.path), content: out.content });
}
if (violations.length > 0) fail(violations);

// 生成物与磁盘对账：--check 只报漂移，缺省写盘。
const drift = [];
for (const out of planned) {
  const target = abs(out.path);
  const current = existsSync(target) ? readFileSync(target, 'utf8') : null;
  if (current === out.content) continue;
  drift.push(out.path + (current === null ? ' 不存在' : ' 与 contract 不一致（生成物过期）'));
  if (!CHECK_ONLY) writeFileSync(target, out.content, 'utf8');
}
if (CHECK_ONLY && drift.length > 0) {
  const hints = pairs.map((p) => 'node scripts/select-style.mjs --template ' + p.template + (p.host.legacy ? ' --host ' + p.host.id : ''));
  fail(['生成物与 contract 不一致（' + drift.length + ' 个文件）—— 重新生成：' + hints.join('；'), ...drift]);
}

console.log(
  'PASS select-style ' +
    reports.map((r) => 'host=' + r.host + ' template=' + r.template + ' exports=' + r.exports + ' pages=' + r.pages + ' nav=' + r.nav + ' imports=' + r.imports).join(' | ') +
    (CHECK_ONLY ? ' mode=check' : ' mode=write'),
);
