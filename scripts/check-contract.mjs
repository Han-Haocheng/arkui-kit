#!/usr/bin/env node
/**
 * check-contract.mjs —— 第 17 道门禁：两包接口契约三方对拍（#155 / ADR 0010 §3）。
 *
 * 为什么需要这道：shared/contract/index.contract.json 是人工维护的单一源（ADR 0010 §2），
 * 但它此前没有任何机器判据——写错、漏项、把包里没有的名字登记成「已导出」，或
 * 「不提供」的组件悄悄被 harmony 包导出，都不会红。第 12 道只保证「文档 == 各自源码」，
 * 不保证「契约 == 两包导出集」，两者之间可以整体错位。
 *
 * 三条判据（纯 node、离线、不读 git tag）：
 *   1) 导出集对拍：contract 的 packages.<pkg>.exported 各数组并集 == 该包 <barrel> 的具名导出集。
 *      多一个（契约登记了、包里没有）/ 少一个（包里导出、契约没登记）都 FAIL 并点名。
 *   2) 差集对拍：packages.harmony.notProvided.entries[].name 必须确实不在 harmony 导出集
 *      （且仍在 md3 导出集里）；renamed 的旧名不在 harmony、新名在 harmony；harmonyOnly 在 harmony；
 *      counts 声明必须等于现算值（手改差集的静默漂移）。
 *   3) 文档对拍：docs/api（md3）与 docs/api-harmony（harmony）的组件页集合 == 契约里该包的组件名集合
 *      （md3: contractComponents + internalPrimitives；harmony: components）；页文件名沿用
 *      gen-api-docs 的 kit-<kebab>.md 口径；多页 / 缺页 / README 缺失都 FAIL。
 *
 * 能力边界：只判「名字集合」，不判同名接口的类型 / 默认值 / 语义是否等价（那靠 docs/api 与评审）；
 * 不判 harmony 包能不能编译（ADR 0010 §3，本地 bash harmony/build.sh）。
 *
 * 用法：node scripts/check-contract.mjs [--json]
 * 退出码：0=PASS / 1=FAIL。
 */
import { existsSync, readFileSync, readdirSync } from 'node:fs';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const ROOT = resolve(dirname(fileURLToPath(import.meta.url)), '..');
const CONTRACT = 'shared/contract/index.contract.json';
const MD3 = '@arkui-kit/md3';
const HARMONY = '@arkui-kit/harmony';

/** 每包：契约键 / 桶导出 / 文档目录 / 哪些数组算「组件页」。 */
const PACKAGES = [
  {
    id: 'md3', contractKey: 'md3', name: MD3, barrel: 'kit/Index.ets', docs: 'docs/api',
    componentKeys: ['contractComponents', 'internalPrimitives']
  },
  {
    id: 'harmony', contractKey: 'harmony', name: HARMONY,
    barrel: 'harmony/kit-harmony/Index.ets', docs: 'docs/api-harmony',
    componentKeys: ['components']
  }
];

const json = process.argv.includes('--json');
const problems = [];

function fail(file, line, kind, detail) {
  problems.push({ file, line, kind, detail });
}

function lineAt(text, index) {
  let n = 1;
  for (let i = 0; i < index && i < text.length; i++) if (text.charCodeAt(i) === 10) n++;
  return n;
}

/** 桶导出 → Map<具名导出, 行号>。认两种形状：
 *  - export { A, B } from '...'（可跨行；行内 // 注释剥掉）；
 *  - export class/const/let/var/function/enum/interface/type Name（桶内就地声明）。
 */
function parseBarrel(relPath) {
  const abs = join(ROOT, relPath);
  if (!existsSync(abs)) {
    fail(relPath, null, 'barrel-missing', '桶导出文件不存在（契约对该包的导出集无从对拍）');
    return null;
  }
  const text = readFileSync(abs, 'utf8');
  const names = new Map();
  const blockRe = /export\s*\{([\s\S]*?)\}\s*from\s*['"][^'"]+['"]/g;
  let m;
  while ((m = blockRe.exec(text)) !== null) {
    const line = lineAt(text, m.index);
    for (const raw of m[1].split(',')) {
      const name = raw.replace(/\/\*[\s\S]*?\*\//g, ' ').replace(/\/\/[^\n]*/g, ' ').trim();
      if (name === '') continue;
      if (!/^[A-Za-z_$][A-Za-z0-9_$]*$/.test(name)) {
        fail(relPath, line, 'barrel-parse', '具名导出 ' + JSON.stringify(name) + ' 不是单个标识符（re-export 别名 / type 前缀请拆开写）');
        continue;
      }
      names.set(name, line);
    }
  }
  const inlineRe = /^[ \t]*export\s+(?:default\s+)?(?:declare\s+)?(?:class|const|let|var|function|enum|interface|type)\s+([A-Za-z_$][A-Za-z0-9_$]*)/gm;
  while ((m = inlineRe.exec(text)) !== null) names.set(m[1], lineAt(text, m.index));
  return names;
}

/** KitTopBar → kit-top-bar.md（与 scripts/gen-api-docs.mjs 的 docFile 同口径）。 */
function pageFile(structName) {
  const kebab = structName
    .replace(/^Kit/, '')
    .replace(/([a-z0-9])([A-Z])/g, '$1-$2')
    .replace(/([A-Z])([A-Z][a-z])/g, '$1-$2')
    .toLowerCase()
    .replace(/^-/, '');
  return 'kit-' + kebab + '.md';
}

function asSet(values) {
  const set = new Set();
  for (const v of values) set.add(v);
  return set;
}

const contractAbs = join(ROOT, CONTRACT);
let contract = null;
if (!existsSync(contractAbs)) {
  fail(CONTRACT, null, 'contract-missing', '契约单一源不存在');
} else {
  try {
    contract = JSON.parse(readFileSync(contractAbs, 'utf8'));
  } catch (err) {
    fail(CONTRACT, null, 'contract-parse', 'JSON 解析失败：' + (err && err.message ? err.message : String(err)));
  }
}

const sets = new Map();

if (contract) {
  const packages = contract.packages;
  if (!packages || typeof packages !== 'object') {
    fail(CONTRACT, null, 'contract-shape', '缺 packages 对象');
  } else {
    for (const pkg of PACKAGES) {
      const entry = packages[pkg.contractKey];
      if (!entry || typeof entry !== 'object') {
        fail(CONTRACT, null, 'contract-shape', '缺 packages.' + pkg.contractKey + '（' + pkg.name + '）');
        continue;
      }
      if (entry.name !== pkg.name) {
        fail(CONTRACT, null, 'contract-shape', 'packages.' + pkg.contractKey + '.name = ' + JSON.stringify(entry.name) + '，应为 ' + JSON.stringify(pkg.name));
      }
      if (entry.entry !== pkg.barrel) {
        fail(CONTRACT, null, 'contract-shape', 'packages.' + pkg.contractKey + '.entry = ' + JSON.stringify(entry.entry) + '，应为 ' + JSON.stringify(pkg.barrel));
      }
      const exported = entry.exported;
      if (!exported || typeof exported !== 'object') {
        fail(CONTRACT, null, 'contract-shape', 'packages.' + pkg.contractKey + '.exported 缺失');
        continue;
      }
      const declared = [];
      for (const [key, value] of Object.entries(exported)) {
        if (!Array.isArray(value)) {
          fail(CONTRACT, null, 'contract-shape', 'packages.' + pkg.contractKey + '.exported.' + key + ' 不是字符串数组');
          continue;
        }
        for (const name of value) {
          if (typeof name !== 'string') {
            fail(CONTRACT, null, 'contract-shape', 'packages.' + pkg.contractKey + '.exported.' + key + ' 里有非字符串项');
            continue;
          }
          declared.push({ name, key });
        }
      }
      const seen = new Map();
      for (const item of declared) {
        if (seen.has(item.name)) {
          fail(CONTRACT, null, 'contract-duplicate', item.name + ' 在 exported 里登记了两次（' + seen.get(item.name) + ' / ' + item.key + '）');
          continue;
        }
        seen.set(item.name, item.key);
      }
      const declaredSet = new Set(declared.map((d) => d.name));
      const barrel = parseBarrel(pkg.barrel);
      if (barrel === null) continue;
      sets.set(pkg.contractKey, { declared: declaredSet, barrel, pkg });
      for (const name of declaredSet) {
        if (!barrel.has(name)) {
          fail(CONTRACT, null, 'contract-extra', '契约登记了 ' + name + '（' + pkg.name + '），但 ' + pkg.barrel + ' 没有具名导出它');
        }
      }
      for (const [name, line] of barrel) {
        if (!declaredSet.has(name)) {
          fail(pkg.barrel, line, 'contract-missing', pkg.name + ' 导出了 ' + name + '，但 ' + CONTRACT + ' 的 packages.' + pkg.contractKey + '.exported 没登记');
        }
      }
    }
  }
}

// ------------------------------------------------ 2) 差集对拍（harmony.notProvided）
if (contract && contract.packages && contract.packages.harmony) {
  const harmonyEntry = contract.packages.harmony;
  const np = harmonyEntry.notProvided;
  const md3Set = sets.has('md3') ? sets.get('md3').declared : new Set();
  const harmonySet = sets.has('harmony') ? sets.get('harmony').declared : new Set();
  if (!np || typeof np !== 'object') {
    fail(CONTRACT, null, 'notProvided-shape', 'packages.harmony.notProvided 缺失（第 17 道要求它可判）');
  } else {
    const entries = Array.isArray(np.entries) ? np.entries : [];
    if (!Array.isArray(np.entries)) fail(CONTRACT, null, 'notProvided-shape', 'notProvided.entries 必须是数组');
    for (const row of entries) {
      if (!row || typeof row.name !== 'string') {
        fail(CONTRACT, null, 'notProvided-shape', 'notProvided.entries 有一行缺 name');
        continue;
      }
      if (!md3Set.has(row.name)) fail(CONTRACT, null, 'notProvided-unknown', 'notProvided 登记 ' + row.name + '，但 md3 导出集里没有它');
      if (harmonySet.has(row.name)) fail(CONTRACT, null, 'notProvided-provided', 'notProvided 登记 ' + row.name + '「不提供」，但 harmony 包实际导出了它');
    }
    const renamed = Array.isArray(np.renamed) ? np.renamed : [];
    for (const row of renamed) {
      if (!row || typeof row.md3 !== 'string' || typeof row.harmony !== 'string') {
        fail(CONTRACT, null, 'notProvided-shape', 'notProvided.renamed 有一行缺 md3 / harmony 名');
        continue;
      }
      if (!md3Set.has(row.md3)) fail(CONTRACT, null, 'notProvided-unknown', 'renamed 的 md3 名 ' + row.md3 + ' 不在 md3 导出集');
      if (!harmonySet.has(row.harmony)) fail(CONTRACT, null, 'renamed-missing', 'renamed 的 harmony 名 ' + row.harmony + ' 不在 harmony 导出集');
      if (harmonySet.has(row.md3)) fail(CONTRACT, null, 'renamed-still-provided', 'renamed 的 md3 旧名 ' + row.md3 + ' 仍在 harmony 导出集（已改名就不该再提供旧名）');
    }
    const harmonyOnly = Array.isArray(np.harmonyOnly) ? np.harmonyOnly : [];
    for (const row of harmonyOnly) {
      if (!row || typeof row.name !== 'string') {
        fail(CONTRACT, null, 'notProvided-shape', 'notProvided.harmonyOnly 有一行缺 name');
        continue;
      }
      if (!harmonySet.has(row.name)) fail(CONTRACT, null, 'harmonyOnly-missing', 'harmonyOnly 登记 ' + row.name + '，但 harmony 包没有导出它');
    }
    const onlyInKit = [...md3Set].filter((n) => !harmonySet.has(n));
    const onlyInHarmony = [...harmonySet].filter((n) => !md3Set.has(n));
    const computed = {
      kitExportNames: md3Set.size,
      harmonyExportNames: harmonySet.size,
      onlyInKit: onlyInKit.length,
      notProvidedEntries: entries.length,
      renamed: renamed.length,
      onlyInHarmony: onlyInHarmony.length
    };
    const declaredCounts = np.counts;
    if (!declaredCounts || typeof declaredCounts !== 'object') {
      fail(CONTRACT, null, 'notProvided-counts', 'notProvided.counts 缺失（它是差集的现算值，必须与导出集对得上）');
    } else {
      for (const [key, value] of Object.entries(computed)) {
        if (declaredCounts[key] !== value) {
          fail(CONTRACT, null, 'notProvided-counts', 'notProvided.counts.' + key + ' = ' + JSON.stringify(declaredCounts[key]) + '，现算 = ' + value);
        }
      }
      const covered = new Set([...onlyInKit.filter((n) => !renamed.some((r) => r && r.md3 === n))]);
      for (const row of entries) if (row && typeof row.name === 'string') covered.delete(row.name);
      for (const row of renamed) if (row && typeof row.md3 === 'string') covered.delete(row.md3);
      const uncovered = [...covered].filter((n) => !harmonySet.has(n));
      for (const name of uncovered) {
        fail(CONTRACT, null, 'notProvided-uncovered', 'md3 有、harmony 没有的 ' + name + ' 既不在 entries 也不在 renamed（差集漏登记）');
      }
    }
  }
}

// ------------------------------------------------ 3) 文档对拍（组件页集合）
const docStats = [];
for (const pkg of PACKAGES) {
  const entry = sets.get(pkg.contractKey);
  if (!entry) continue;
  const exported = contract.packages[pkg.contractKey].exported;
  const components = [];
  for (const key of pkg.componentKeys) {
    if (Array.isArray(exported[key])) components.push(...exported[key]);
  }
  const expected = new Set(components.map((name) => pageFile(name)));
  const docsAbs = join(ROOT, pkg.docs);
  if (!existsSync(docsAbs)) {
    fail(pkg.docs, null, 'docs-missing', '文档目录不存在（组件页无从对拍）');
    continue;
  }
  const actual = new Set(readdirSync(docsAbs).filter((n) => n.endsWith('.md') && n !== 'README.md'));
  if (!existsSync(join(docsAbs, 'README.md'))) fail(pkg.docs + '/README.md', null, 'docs-readme', '缺少索引页 README.md');
  for (const file of expected) {
    if (!actual.has(file)) fail(pkg.docs + '/' + file, null, 'docs-missing-page', '契约组件缺文档页（跑 node scripts/gen-api-docs.mjs' + (pkg.id === 'md3' ? '' : ' --pkg ' + pkg.id) + ' 重出）');
  }
  for (const file of actual) {
    if (!expected.has(file)) fail(pkg.docs + '/' + file, null, 'docs-extra-page', '文档页没有对应的契约组件（组件删了页面还在 / 页名写错）');
  }
  docStats.push(pkg.id + '=' + actual.size + '/' + expected.size);
}

// ------------------------------------------------ 输出
const md3Count = sets.has('md3') ? sets.get('md3').declared.size : 0;
const harmonyCount = sets.has('harmony') ? sets.get('harmony').declared.size : 0;
const np = contract && contract.packages && contract.packages.harmony && contract.packages.harmony.notProvided;
const notProvidedCount = np && Array.isArray(np.entries) ? np.entries.length : 0;
const renamedCount = np && Array.isArray(np.renamed) ? np.renamed.length : 0;
const ok = problems.length === 0;

if (json) {
  console.log(JSON.stringify({ ok, md3: md3Count, harmony: harmonyCount, docs: docStats, notProvided: notProvidedCount, renamed: renamedCount, problems }, null, 2));
} else if (ok) {
  console.log('PASS check-contract md3=' + md3Count + ' harmony=' + harmonyCount + ' docs=' + docStats.join(',') + ' notProvided=' + notProvidedCount + ' renamed=' + renamedCount + ' problems=0');
} else {
  console.log('FAIL check-contract problems=' + problems.length + ' md3=' + md3Count + ' harmony=' + harmonyCount);
  for (const p of problems) console.log('  - ' + (p.file || '?') + (p.line ? ':' + p.line : '') + ' [' + p.kind + '] ' + p.detail);
}
process.exit(ok ? 0 : 1);
