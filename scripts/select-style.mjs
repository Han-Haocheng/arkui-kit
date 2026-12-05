#!/usr/bin/env node
/**
 * select-style.mjs —— 风格选择（薄版：波 3b-1 / #151）。
 *
 * 现在只有**一个**宿主：鸿蒙风格的 demo（harmony/demo）。本脚本做两件事：
 *   1) 生成 harmony/demo/src/main/ets/kit.generated.ets —— 从 contract/index.contract.json 的
 *      packages.harmony.exported 读出导出集，写成**显式具名 re-export**（禁 export *，与两包 Index.ets 同口径）；
 *   2) 断言宿主页面对该生成桶的 import 名 ⊆ 该导出集，否则 exit 1——防止页面引到包内不存在的名字，
 *      也防止有人绕过生成桶直接 import '@arkui-kit/harmony'。
 *
 * 为什么「风格」要靠生成桶：ADR 0010 §4 把风格切换从运行时改成编译期——KitStyleId 在各自包里收窄成单字面量，
 * 宿主页面统一从生成桶取组件，换风格 = 换一个生成文件 + 重新构建。
 *
 * 用法：
 *   node scripts/select-style.mjs           生成（内容有变化时写盘）+ 断言页面 import
 *   node scripts/select-style.mjs --check   只校验（生成内容与磁盘一致 + 断言页面 import），不写盘；build.sh / CI 用这一档
 * 退出码：0=PASS / 1=FAIL。
 */
import { existsSync, readFileSync, readdirSync, statSync, writeFileSync } from 'node:fs';
import { dirname, join, relative, resolve, sep } from 'node:path';
import { fileURLToPath } from 'node:url';

const ROOT = resolve(dirname(fileURLToPath(import.meta.url)), '..');
const CONTRACT_PATH = 'contract/index.contract.json';
const HOST_ID = 'harmony';
const HOST_PKG = '@arkui-kit/harmony';
const GROUPS = ['components', 'dataTypes', 'theme'];
const HOST_ETS_DIR = join(ROOT, 'harmony/demo/src/main/ets');
const PAGES_DIR = join(HOST_ETS_DIR, 'pages');
const BARREL = join(HOST_ETS_DIR, 'kit.generated.ets');
const CHECK_ONLY = process.argv.includes('--check');
const IDENT_RE = /^[A-Za-z_$][A-Za-z0-9_$]*$/;
const SKIP_DIRS = new Set(['build', 'oh_modules', 'node_modules', '.git', '.hvigor', '.preview']);
// 一条 import 可能跨行（生成桶会被格式化工具拆行），所以按 {([\s\S]*?)\} 取名字清单。
const IMPORT_RE = /import\s+(?:type\s+)?\{([\s\S]*?)\}\s*from\s*['"]([^'"]+)['"]/g;

function fail(lines) {
  console.error('FAIL select-style ' + lines[0]);
  for (const line of lines.slice(1)) console.error('  ' + line);
  process.exit(1);
}

function readExported() {
  const abs = join(ROOT, CONTRACT_PATH);
  if (!existsSync(abs)) fail(['contract 缺失：' + CONTRACT_PATH]);
  let contract;
  try {
    contract = JSON.parse(readFileSync(abs, 'utf8'));
  } catch (e) {
    fail(['contract 不是合法 JSON：' + CONTRACT_PATH + ' — ' + e.message]);
  }
  const pkg = contract.packages && contract.packages[HOST_ID];
  if (!pkg || !pkg.exported) fail(['contract 缺 packages.' + HOST_ID + '.exported：' + CONTRACT_PATH]);
  const names = [];
  for (const group of GROUPS) {
    const list = pkg.exported[group];
    if (!Array.isArray(list)) fail(['contract 缺 packages.' + HOST_ID + '.exported.' + group + '：' + CONTRACT_PATH]);
    for (const name of list) names.push(name);
  }
  const seen = new Set();
  const dup = [];
  for (const name of names) {
    if (!IDENT_RE.test(name)) fail(['contract 导出名不是合法标识符：' + JSON.stringify(name)]);
    if (seen.has(name)) dup.push(name);
    seen.add(name);
  }
  if (dup.length > 0) fail(['contract 导出名重复：' + dup.join(', ')]);
  return names;
}

function render(names) {
  const head = [
    '/**',
    ' * kit.generated.ets —— 风格宿主的生成桶（**勿手改**）。',
    ' *',
    ' * 由 scripts/select-style.mjs 从 contract/index.contract.json 的 packages.' + HOST_ID + '.exported 生成（' + names.length + ' 个名字）。',
    ' * 风格：' + HOST_ID + '（包 ' + HOST_PKG + '）。显式具名 re-export，禁 export *（ADR 0010 §2 / §4）。',
    ' * 重新生成：node scripts/select-style.mjs；校验：node scripts/select-style.mjs --check',
    ' */'
  ];
  const clauses = names.map((name, i) => '  ' + name + (i === names.length - 1 ? '' : ','));
  return head.concat(['export {'], clauses, ["} from '" + HOST_PKG + "';", '']).join('\n');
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

const exported = readExported();
const wanted = render(exported);

// 断言 1：宿主页面对生成桶的 import 名必须 ⊆ contract 导出集；断言 2：页面不得直接 import 包名。
const violations = [];
let imports = 0;
const pages = existsSync(PAGES_DIR) ? walkEts(PAGES_DIR, []) : [];
for (const file of pages) {
  const rel = relative(ROOT, file).split(sep).join('/');
  const text = readFileSync(file, 'utf8');
  IMPORT_RE.lastIndex = 0;
  let m;
  while ((m = IMPORT_RE.exec(text)) !== null) {
    const specifier = m[2];
    if (specifier === HOST_PKG) {
      violations.push(rel + " 直接 import '" + HOST_PKG + "'——宿主页面必须经 './kit.generated' 生成桶取组件");
      continue;
    }
    const base = specifier.slice(specifier.lastIndexOf('/') + 1);
    if (base !== 'kit.generated') continue;
    for (const raw of m[1].split(',')) {
      const piece = raw.trim();
      if (piece.length === 0) continue;
      const name = piece.split(/\s+as\s+/)[0].trim().replace(/^type\s+/, '');
      imports++;
      if (!exported.includes(name)) {
        violations.push(rel + " 从生成桶 import 了 '" + name + "'，但 contract packages." + HOST_ID + '.exported 里没有这个名字');
      }
    }
  }
}
if (violations.length > 0) fail(['violations=' + violations.length, ...violations]);

// 生成物与磁盘对账：--check 只报漂移，缺省写盘。
const current = existsSync(BARREL) ? readFileSync(BARREL, 'utf8') : null;
if (current === null) {
  if (CHECK_ONLY) fail([relative(ROOT, BARREL).split(sep).join('/') + ' 不存在——先跑 node scripts/select-style.mjs 生成']);
  writeFileSync(BARREL, wanted, 'utf8');
} else if (current !== wanted) {
  if (CHECK_ONLY) {
    fail([relative(ROOT, BARREL).split(sep).join('/') + ' 与 contract 不一致（生成物过期）——跑 node scripts/select-style.mjs 重新生成']);
  }
  writeFileSync(BARREL, wanted, 'utf8');
}

console.log(
  'PASS select-style host=' + HOST_ID + ' exports=' + exported.length + ' pages=' + pages.length +
  ' imports=' + imports + (CHECK_ONLY ? ' mode=check' : ' mode=write')
);
