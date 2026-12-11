#!/usr/bin/env node
/**
 * check-contract.mjs —— 第 17 道门禁：两包接口契约三方对拍（#155 / ADR 0010 §3）。
 *
 * 为什么需要这道：shared/contract/index.contract.json 是人工维护的单一源（ADR 0010 §2），
 * 但它此前没有任何机器判据——写错、漏项、把包里没有的名字登记成「已导出」，或
 * 「不提供」的组件悄悄被 harmony 包导出，都不会红。第 12 道只保证「文档 == 各自源码」，
 * 不保证「契约 == 两包导出集」，两者之间可以整体错位。
 *
 * 判据（纯 node、离线、不读 git tag）：
 *   1) 导出集对拍：contract 的 packages.<pkg>.exported 各数组并集 == 该包 <barrel> 的具名导出集。
 *      多一个（契约登记了、包里没有）/ 少一个（包里导出、契约没登记）都 FAIL 并点名。
 *      B 类迁移期分支：两包 Index 仍导出组件时，契约未登记的名字只记 WARN（见判据 1 内注释；
 *      两包入口导出删除后改回全等——归 S6b-4b）。
 *   2) 文档对拍：docs/api 的组件页集合 == core 契约的组件名集合（页文件名沿用 gen-api-docs 的
 *      kit-<kebab>.md 口径）；多页 / 缺页 / README 缺失都 FAIL。
 *   3) 生成物已退场（S6b-2 / S6b-3 终态）：适配层 kit.generated.ets 与门面 facade.generated.ets
 *      **存在即红**（生成链已拆除；统一入口实装于 packages/core/kit-core/Index.ets）。
 *   4) demo 消费面（#182 / 判据 5 A）：demo/templates.json 的 installed == demo/entry/oh-package.json5
 *      的 @arkui-kit/* 依赖集。
 *   5) 双包装配面（C4）：伞工程 dual product 存在、runtimeOS=HarmonyOS 且覆盖 md3 + kit_harmony。
 *   6) 字号体系：两包 KitTextScale 15 档同名同值、键集同键集，scaleType 线性可执行。
 *   注：packages.harmony.notProvided 的差集判据与登记数据已按 #7594608150 RC-1 整段退场。
 *
 * 能力边界：只判「名字集合」，不判同名接口的类型 / 默认值 / 语义是否等价（那靠 docs/api 与评审）；
 * 不判 harmony 包能不能编译（ADR 0010 §3，本地 bash packages/harmony/build.sh）。
 *
 * 用法：node scripts/check-contract.mjs [--json]
 * 退出码：0=PASS / 1=FAIL。
 */
import { spawnSync } from 'node:child_process';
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
    id: 'md3', contractKey: 'md3', name: MD3, barrel: 'packages/md3/kit/Index.ets', docs: null,
    // S6b-1：组件面已交 core（组件文档只留一份在 docs/api），本包契约只剩 token/数据/能力位，无组件文档页。
    componentKeys: [], libKind: 'style'
  },
  {
    id: 'harmony', contractKey: 'harmony', name: HARMONY,
    barrel: 'packages/harmony/kit-harmony/Index.ets', docs: 'docs/api-harmony',
    componentKeys: [], libKind: 'style'
  },
  {
    id: 'core', contractKey: 'core', name: '@arkui-kit/core',
    barrel: 'packages/core/kit-core/Index.ets', docs: 'docs/api',
    // 判据 3：docs/api 的组件页与 core 契约的组件数组一一对应（27 名）。
    componentKeys: ['components'], libKind: 'core'
  }
];

const json = process.argv.includes('--json');
const problems = [];
// 迁移期告警（不判红）：S6b-1 引入，S6b-3 随入口导出删除而清零。
const warnings = [];
function warn(file, line, kind, detail) {
  warnings.push({ file, line, kind, detail });
}

function fail(file, line, kind, detail) {
  problems.push({ file, line, kind, detail });
}

function lineAt(text, index) {
  let n = 1;
  for (let i = 0; i < index && i < text.length; i++) if (text.charCodeAt(i) === 10) n++;
  return n;
}

/** 把 // 行注释与块注释（斜杠星号 … 星号斜杠）替换成等长空白（保留换行与字符偏移，行号不变），再交给解析正则。
 *  字符串字面量（' " `）里的 // 不剥，避免把 URL 当成注释（#176）；注释里的引号也不会被当字符串起点。
 */
function stripComments(src) {
  let out = '';
  let i = 0;
  while (i < src.length) {
    const c = src[i];
    const next = src[i + 1];
    if (c === '"' || c === "'" || c === '`') {
      out += c;
      i += 1;
      while (i < src.length) {
        const d = src[i];
        if (d === '\\') { out += d + (src[i + 1] ?? ''); i += 2; continue; }
        out += d;
        i += 1;
        if (d === c) break;
      }
      continue;
    }
    if (c === '/' && next === '/') {
      while (i < src.length && src[i] !== '\n') { out += ' '; i += 1; }
      continue;
    }
    if (c === '/' && next === '*') {
      out += '  ';
      i += 2;
      while (i < src.length && !(src[i] === '*' && src[i + 1] === '/')) {
        out += src[i] === '\n' ? '\n' : ' ';
        i += 1;
      }
      if (i < src.length) { out += '  '; i += 2; }
      continue;
    }
    out += c;
    i += 1;
  }
  return out;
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
  // 先剥注释再匹配：被 // 注释掉的导出行不能算「有导出」（#176）。
  const code = stripComments(text);
  const names = new Map();
  const blockRe = /export\s*\{([\s\S]*?)\}\s*from\s*['"][^'"]+['"]/g;
  let m;
  while ((m = blockRe.exec(code)) !== null) {
    const line = lineAt(code, m.index);
    for (const raw of m[1].split(',')) {
      const name = raw.trim();
      if (name === '') continue;
      if (!/^[A-Za-z_$][A-Za-z0-9_$]*$/.test(name)) {
        fail(relPath, line, 'barrel-parse', '具名导出 ' + JSON.stringify(name) + ' 不是单个标识符（re-export 别名 / type 前缀请拆开写）');
        continue;
      }
      names.set(name, line);
    }
  }
  const inlineRe = /^[ \t]*export\s+(?:default\s+)?(?:declare\s+)?(?:class|const|let|var|function|enum|interface|type)\s+([A-Za-z_$][A-Za-z0-9_$]*)/gm;
  while ((m = inlineRe.exec(code)) !== null) names.set(m[1], lineAt(code, m.index));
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
          // 终态（S6b-4b / #7594055053 (c)⑦）：两包已退化为数据包，B 类迁移期分支删除，全等判据生效。
          fail(pkg.barrel, line, 'contract-missing', pkg.name + ' 导出了 ' + name + '，但 ' + CONTRACT + ' 的 packages.' + pkg.contractKey + '.exported 没登记');
        }
      }
    }
  }
}



// ------------------------------------------------ 4) 适配层生成物已退场（#162 终态）
// demo 页面曾只许经适配层取组件与主题入口；S6b-2 起统一入口随包发布（@arkui-kit/core ∪ @arkui-kit/kit），
// 生成物在 S6b-2 删除。终态判据：该生成物**存在即红**（生成链已退场，出现它说明有人在往回写生成物）。
// 原 4a/4b/4c/4d 四条生成物对拍判据随生成物一并退场（判据史见 git 与 #162 / #184）。
const DEMO_ENTRY_PACKAGE = 'demo/entry/oh-package.json5';
const ADAPTER = 'demo/entry/src/main/ets/adapters/kit.generated.ets';
const adapterStats = { names: 0, lines: 0, caps: '' };
if (existsSync(join(ROOT, ADAPTER))) {
  fail(ADAPTER, null, 'adapter-present', '适配层生成物已退场（S6b-2）：出现该文件即红——demo 的组件消费面由 @arkui-kit/core ∪ @arkui-kit/kit 承担');
}

// ------------------------------------------------ 5) demo 消费面 == templates.json（#182）
// demo 的装配面只有一套：「装了哪个风格包」必须写进 demo/templates.json。两条静态判据：
//   A) demo/entry/oh-package.json5 的 @arkui-kit/* dependencies 集合 == templates.json 的 installed 集合；
//   B) demo/entry/src/main/ets/adapters/kit.generated.ets 的 @arkui-kit/* import 集合 ⊆ dependencies 集合。
// 为什么放在契约门禁里：适配层是 demo 的唯一闸口，而「声明装了什么」此前只有 oh-package.json5 一处、
// 没有任何判据把它与已退场的生成物钉在一起；A/B 让「声明装的」与「实际 import 的」必须同源。
// 迁移期判定用：文件不存在时返回空串（不抛），存在时读原文。
function readTextSafe(relPath) {
  const target = join(ROOT, relPath);
  return existsSync(target) ? readFileSync(target, 'utf8') : '';
}
const DEMO_TEMPLATES = 'demo/templates.json';
// S6b-2：demo 的依赖集合从「两个风格包」变为「core + kit」（ADR 0012 单实现）。
// installed 仍必须等于 demo 的 @arkui-kit/* 依赖集（判据 5 语义不变），只是合法 id 集合扩为四个。
const TEMPLATE_PACKAGES = new Map([['md3', MD3], ['harmony', HARMONY], ['core', '@arkui-kit/core'], ['kit', '@arkui-kit/kit']]);
const demoTemplateIds = [];
const demoInstalledPkgs = new Set();
const demoDepNames = new Set();
const demoImportNames = new Set();

const demoTemplatesAbs = join(ROOT, DEMO_TEMPLATES);
if (!existsSync(demoTemplatesAbs)) {
  fail(DEMO_TEMPLATES, null, 'demo-templates-missing', '缺失：demo 装了哪个风格包必须落在这个文件（形如 {"installed":["md3"]}；四件配置是 S6b-3 起的手工维护终态）');
} else {
  let parsed = null;
  try {
    parsed = JSON.parse(readFileSync(demoTemplatesAbs, 'utf8'));
  } catch (err) {
    fail(DEMO_TEMPLATES, null, 'demo-templates-parse', 'JSON 解析失败：' + (err && err.message ? err.message : String(err)));
  }
  const installed = parsed && Array.isArray(parsed.installed) ? parsed.installed : null;
  if (parsed !== null && installed === null) {
    fail(DEMO_TEMPLATES, null, 'demo-templates-shape', '缺 installed 数组（形如 {"installed":["md3"]}）');
  }
  for (const id of installed || []) {
    if (typeof id !== 'string' || !TEMPLATE_PACKAGES.has(id)) {
      fail(DEMO_TEMPLATES, null, 'demo-templates-shape', 'installed 里的 ' + JSON.stringify(id) + ' 不是已登记的风格包 id（可用：md3 / harmony）');
      continue;
    }
    const pkgName = TEMPLATE_PACKAGES.get(id);
    if (demoInstalledPkgs.has(pkgName)) {
      fail(DEMO_TEMPLATES, null, 'demo-templates-duplicate', 'installed 里 ' + pkgName + ' 重复声明');
      continue;
    }
    demoTemplateIds.push(id);
    demoInstalledPkgs.add(pkgName);
  }
}

const demoEntryAbs = join(ROOT, DEMO_ENTRY_PACKAGE);
if (!existsSync(demoEntryAbs)) {
  fail(DEMO_ENTRY_PACKAGE, null, 'demo-package-missing', '缺失：demo entry 模块清单不存在（消费面无从对拍）');
} else {
  let parsed = null;
  try {
    parsed = JSON.parse(stripComments(readFileSync(demoEntryAbs, 'utf8')));
  } catch (err) {
    fail(DEMO_ENTRY_PACKAGE, null, 'demo-package-parse', '剥掉注释后仍不是合法 JSON：' + (err && err.message ? err.message : String(err)));
  }
  const deps = parsed && parsed.dependencies && typeof parsed.dependencies === 'object' ? parsed.dependencies : {};
  for (const name of Object.keys(deps)) if (name.indexOf('@arkui-kit/') === 0) demoDepNames.add(name);
}

// A) 依赖集 == installed（两个方向都点名：只是少写一条依赖也算不同源）
for (const pkgName of demoInstalledPkgs) {
  if (!demoDepNames.has(pkgName)) {
    fail(DEMO_TEMPLATES, null, 'demo-templates-dep-missing', DEMO_TEMPLATES + ' 声明装了 ' + pkgName + '，但 ' + DEMO_ENTRY_PACKAGE + ' 的 @arkui-kit/* dependencies 里没有它（四件配置自 S6b-3 起手工维护，改这里必须与 demo/entry/oh-package.json5 的依赖同源）');
  }
}
for (const pkgName of demoDepNames) {
  if (!demoInstalledPkgs.has(pkgName)) {
    fail(DEMO_ENTRY_PACKAGE, null, 'demo-templates-dep-extra', DEMO_ENTRY_PACKAGE + ' 依赖了 ' + pkgName + '，但 ' + DEMO_TEMPLATES + ' 的 installed=[' + demoTemplateIds.join(',') + '] 没有声明它');
  }
}

// B) 适配层 import 集 ⊆ 依赖集 —— 随适配层生成物退场（S6b-2）：生成物已删，本子判据无对象。
//    若该文件被重新写回，判据 4 的「存在即红」先红（见上）。

// ------------------------------------------------ 6) 门面生成物已退场（#184 W2a 终态）
// 门面（facade.generated.ets）是按 installed 在宿主内生成的产物；S6b-2 起统一入口实装于
// packages/core/kit-core/Index.ets（随包发布），生成物删除。终态判据：**存在即红**。
const FACADE = 'demo/entry/src/main/ets/facade.generated.ets';
const facadeImportNames = new Set();
const facadeBranchIds = [];
if (existsSync(join(ROOT, FACADE))) {
  fail(FACADE, null, 'facade-present', '门面生成物已退场（S6b-2）：出现该文件即红——统一入口是 packages/core/kit-core/Index.ets');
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
  // S6b-1：docs 为 null 的包不承载组件文档页（如 md3：组件面已交 core）。
  if (pkg.docs === null) continue;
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

// ------------------------------------------------ 7) 伞工程 dual product（W3 / #192）
// 双包装配是一档**模板**（demo/templates.json 的 installed = md3 + harmony），但它的产物必须由仓根伞工程的
// dual product 构建出来：product 是 runtimeOS 的唯一开关（ADR 0010 §2），「两包同装」只可能落在 HarmonyOS
// 那一档。两条判据，都点名到具体 product / 模块：
//   C4a) 存在名为 dual 的 product，且 runtimeOS = HarmonyOS。写成 OpenHarmony 时鸿蒙风格包编不进来，
//        dual 会悄悄退化成「只有 md3 一套实现」，而 templates.json 仍声称两包同装；
//   C4b) dual 的模块覆盖**两个包模块**（md3 / kit_harmony）。漏一个 = 产物里少一套实现，
//        与 templates.json 的 installed 两处真源打架。
const UMBRELLA = 'build-profile.json5';
const DUAL_PRODUCT = 'dual';
const UMBRELLA_PACKAGE_MODULES = ['md3', 'kit_harmony'];
const dualStats = [];
const umbrellaAbs = join(ROOT, UMBRELLA);
if (!existsSync(umbrellaAbs)) {
  fail(UMBRELLA, null, 'umbrella-missing', '仓根伞工程配置缺失：product ' + DUAL_PRODUCT + ' 的存在性无从判（它是双包装配 HAP 的唯一构建入口）');
} else {
  let umbrella = null;
  try {
    umbrella = JSON.parse(stripComments(readFileSync(umbrellaAbs, 'utf8')));
  } catch (err) {
    fail(UMBRELLA, null, 'umbrella-parse', '剥掉注释后仍不是合法 JSON：' + (err && err.message ? err.message : String(err)));
  }
  const products = umbrella && umbrella.app && Array.isArray(umbrella.app.products) ? umbrella.app.products : [];
  const dualProduct = products.filter((p) => p && p.name === DUAL_PRODUCT)[0];
  if (dualProduct === undefined) {
    fail(UMBRELLA, null, 'dual-product-missing', '没有名为 ' + DUAL_PRODUCT + ' 的 product（双包装配的 HAP 由它构建：-p product=' + DUAL_PRODUCT + ' -p module=demo@default assembleHap）');
  } else if (dualProduct.runtimeOS !== 'HarmonyOS') {
    fail(UMBRELLA, null, 'dual-product-runtime', 'product ' + DUAL_PRODUCT + ' 的 runtimeOS = ' + JSON.stringify(dualProduct.runtimeOS) + '，应为 HarmonyOS（鸿蒙风格包只在 HarmonyOS runtime 下可编）');
  } else {
    dualStats.push('product=' + DUAL_PRODUCT + '@' + dualProduct.runtimeOS);
  }
  const modules = umbrella && Array.isArray(umbrella.modules) ? umbrella.modules : [];
  const covered = new Set();
  for (const mod of modules) {
    if (!mod || !Array.isArray(mod.targets)) continue;
    for (const tgt of mod.targets) {
      if (tgt && Array.isArray(tgt.applyToProducts) && tgt.applyToProducts.indexOf(DUAL_PRODUCT) >= 0) covered.add(mod.name);
    }
  }
  for (const name of UMBRELLA_PACKAGE_MODULES) {
    if (!covered.has(name)) {
      fail(UMBRELLA, null, 'dual-product-coverage', 'product ' + DUAL_PRODUCT + ' 没有覆盖模块 ' + name + '（必须同时挂 md3 与 kit_harmony 两个包模块：只挂一个等于产物里只有一套实现）');
    }
  }
  dualStats.push('modules=' + UMBRELLA_PACKAGE_MODULES.join('+'));
}

// ------------------------------------------------ 8) 字号体系（15 档 + 缩放线性）
// KitTextScale 是两包同名同值的公开枚举（contract 的 exported 里就有它），而 typography 是它的数值真源。
// 这一段把「枚举 ↔ token 档位 ↔ 缩放算术」钉在一起判，判据全部现算、不读 docs：
//   8a) 两包枚举成员名 / 数值 / 顺序一致，且是 15 档 0–14（追加成员不许改动既有 5 档的数值）；
//   8b) 每档都解析到 AppTheme.typography 的一个档位：映射 15 档全覆盖、无重复、无遗漏；
//       映射到的 token 键集 == 两包 KitTypography 的键集（同键集），且两包映射逐项一致；
//   8c) 缩放只乘 size / lineHeight：把 AppTheme.scaleType 的对象字面量取出来**真执行**（new Function），
//       在 s = 1.15 / 2 下逐档验 size / lineHeight 线性、tracking / weight / fontFamily 原样；
//   8d) 缩放不漏档：scaledTypography 的每一档都必须写成 AppTheme.scaleType(src.<tier>, s)；
//   8e) clamp 三个边界常量都在，且 fontScale getter 在「库级 × 系统级」超总上限时压低库级因子
//       ——系统级的 Configuration.fontSizeScale 是用户权利，本库不替代它。
// 变异自测：删掉某包 scaleType 的 lineHeight 乘法 → 8c 红；某档直通原值 → 8d 红（都点名包与档）。
// S6b-4b：两包退化为数据包（组件源码删除），映射真源改为**唯一实现包**的 Text.ets（scaleKey 表）；
// 每个包的 theme 仍是该包自己的 AppTheme.ets（token 投影面）。
const TYPO_TEXT = 'packages/kit/kit/src/main/ets/atoms/Text.ets';
const TYPO_PACKAGES = [
  { id: 'md3', text: TYPO_TEXT, theme: 'packages/md3/kit/src/main/ets/theme/AppTheme.ets' },
  { id: 'harmony', text: TYPO_TEXT, theme: 'packages/harmony/kit-harmony/src/main/ets/theme/AppTheme.ets' }
];
const TYPO_TIER_COUNT = 15;
const TYPO_PROBES = [1.15, 2];
const typographyStats = [];

/** head 之后、首个 tail 之前的块内文；任一侧缺失返回 null。 */
function typoBlock(text, head, tail) {
  const start = text.indexOf(head);
  if (start < 0) return null;
  const end = text.indexOf(tail, start + head.length);
  if (end < 0) return null;
  return text.slice(start + head.length, end);
}

/** KitTextScale 的成员（跳过注释行）：[{ name, value }]。 */
function typoMembers(text) {
  const body = typoBlock(text, 'export enum KitTextScale {', '\n}');
  if (body === null) return null;
  const out = [];
  for (const raw of body.split('\n')) {
    const line = raw.trim();
    if (line === '' || line.startsWith('/**') || line.startsWith('*') || line.startsWith('//')) continue;
    const m = /^([A-Za-z_$][A-Za-z0-9_$]*)\s*=\s*(-?\d+),?$/.exec(line);
    if (m !== null) out.push({ name: m[1], value: Number(m[2]) });
  }
  return out;
}

/**
 * scaleKey() 的映射（S6b-4b 终态源）：分支（成员名 → token 档位名）+ default 兜底。
 * 强度与旧 typeOf() 口径一致：每个 KitTextScale 成员都必须有分支（或唯一地走 default）、
 * 15 档一一对应不许碰撞、目标档必须在该包 KitTypography 接口与 TYPOGRAPHY 表里。
 */
function typoScaleKeyMap(text) {
  const body = typoBlock(text, 'function scaleKey(scale: KitTextScale): string {', '\n}');
  if (body === null) return null;
  const map = new Map();
  const re = /case KitTextScale\.([A-Za-z_$][A-Za-z0-9_$]*):\s*return\s*'([A-Za-z0-9_]+)'/g;
  let m;
  while ((m = re.exec(body)) !== null) map.set(m[1], m[2]);
  const fb = /default:\s*return\s*'([A-Za-z0-9_]+)'/.exec(body);
  if (fb === null) return null;
  return { map, fallback: fb[1] };
}

/** typeOf 的映射（历史形态，md3 侧旧实现）：分支（成员 → token 档位）+ 末尾默认分支（BodyMedium 走默认）。 */
function typoTypeOf(text) {
  const body = typoBlock(text, 'private typeOf(): KitTypeScale {', '\n  }');
  if (body === null) return null;
  const map = new Map();
  const re = /if \(this\.textScale === KitTextScale\.([A-Za-z_$][A-Za-z0-9_$]*)\) \{\s*\n\s*return AppTheme\.typography\.([A-Za-z_$][A-Za-z0-9_$]*);/g;
  let m;
  while ((m = re.exec(body)) !== null) map.set(m[1], m[2]);
  const fb = /return AppTheme\.typography\.([A-Za-z_$][A-Za-z0-9_$]*);\s*$/.exec(body.trim());
  return { map, fallback: fb === null ? null : fb[1] };
}

/** TYPOGRAPHY 表（数值真源）：Map<tier, { size, lineHeight, tracking, weight, fontFamily }>。 */
function typoTable(text) {
  const body = typoBlock(text, 'const TYPOGRAPHY: KitTypography = {', '\n};');
  if (body === null) return null;
  const table = new Map();
  const re = /([A-Za-z_$][A-Za-z0-9_$]*): \{ size: (-?[\d.]+), lineHeight: (-?[\d.]+), tracking: (-?[\d.]+), weight: (-?[\d.]+), fontFamily: '([^']*)' \},?/g;
  let m;
  while ((m = re.exec(body)) !== null) {
    table.set(m[1], { size: Number(m[2]), lineHeight: Number(m[3]), tracking: Number(m[4]), weight: Number(m[5]), fontFamily: m[6] });
  }
  return table;
}

/** KitTypography 接口的字段集合（同键集的源码侧）。 */
function typoIface(text) {
  const body = typoBlock(text, 'export interface KitTypography {', '\n}');
  if (body === null) return null;
  const keys = [];
  const re = /^\s*([A-Za-z_$][A-Za-z0-9_$]*): KitTypeScale;$/gm;
  let m;
  while ((m = re.exec(body)) !== null) keys.push(m[1]);
  return keys;
}

/** 取出 scaleType 的对象字面量并执行：(tier 对象, s) → 实际缩放结果。 */
function typoScaleFn(pkg, themeText) {
  const body = typoBlock(themeText, 'private static scaleType(t: KitTypeScale, s: number): KitTypeScale {', '\n  }');
  if (body === null) {
    fail(pkg.theme, null, 'typography-scale-type', pkg.id + ' 的 AppTheme 里找不到 scaleType（typography 缩放的唯一算术处）');
    return null;
  }
  const start = body.indexOf('return {');
  const end = body.indexOf('};', start);
  if (start < 0 || end < 0) {
    fail(pkg.theme, null, 'typography-scale-shape', pkg.id + ' 的 scaleType 不是返回对象字面量的形状（取不出可执行体）');
    return null;
  }
  const literal = body.slice(start + 'return '.length, end + 1);
  try {
    return new Function('t', 's', 'return ' + literal + ';');
  } catch (err) {
    fail(pkg.theme, null, 'typography-scale-eval', pkg.id + ' 的 scaleType 对象字面量执行不了：' + String(err && err.message ? err.message : err));
    return null;
  }
}

const typoSeen = [];
for (const pkg of TYPO_PACKAGES) {
  const textAbs = join(ROOT, pkg.text);
  const themeAbs = join(ROOT, pkg.theme);
  if (!existsSync(textAbs) || !existsSync(themeAbs)) {
    fail(pkg.text, null, 'typography-missing', pkg.id + ' 的 Text.ets / AppTheme.ets 不存在（字号体系判据无处落地）');
    continue;
  }
  const text = readFileSync(textAbs, 'utf8');
  const theme = readFileSync(themeAbs, 'utf8');

  // 8a) 枚举：15 档、按序 0–14
  const members = typoMembers(text);
  if (members === null) {
    fail(pkg.text, null, 'typography-enum', pkg.id + ' 的 Text.ets 里找不到 export enum KitTextScale');
    continue;
  }
  if (members.length !== TYPO_TIER_COUNT) {
    fail(pkg.text, null, 'typography-enum-count', pkg.id + ' 的 KitTextScale 有 ' + members.length + ' 个成员，应为 ' + TYPO_TIER_COUNT + ' 档（0–14）');
  }
  for (let i = 0; i < members.length; i += 1) {
    if (members[i].value !== i) {
      fail(pkg.text, null, 'typography-enum-value', pkg.id + ' 的 KitTextScale.' + members[i].name + ' = ' + members[i].value + '，按序应为 ' + i + '（追加成员不许改动既有数值）');
    }
  }

  // 8b) 映射与同键集
  const typeOf = typoScaleKeyMap(text);
  const table = typoTable(theme);
  const iface = typoIface(theme);
  if (typeOf === null || table === null || iface === null) {
    fail(pkg.text, null, 'typography-parse', pkg.id + ' 的 scaleKey / TYPOGRAPHY / KitTypography 之一解析不到');
    continue;
  }
  const mapping = new Map(typeOf.map);
  if (typeOf.fallback !== null) mapping.set('BodyMedium', typeOf.fallback);
  for (const member of members) {
    if (!mapping.has(member.name)) {
      fail(pkg.text, null, 'typography-unmapped', pkg.id + ' 的 KitTextScale.' + member.name + ' 没有解析分支（会静默落到默认档）');
    }
  }
  const mappedTiers = [...mapping.values()];
  const uniqueTiers = new Set(mappedTiers);
  if (uniqueTiers.size !== mappedTiers.length) {
    fail(pkg.text, null, 'typography-collision', pkg.id + ' 有两个枚举成员映到同一个 token 档位（15 档必须一一对应）');
  }
  for (const tier of mappedTiers) {
    if (!table.has(tier)) fail(pkg.text, null, 'typography-token', pkg.id + ' 的映射目标 typography.' + tier + ' 不在 TYPOGRAPHY 表里');
  }
  if (table.size !== TYPO_TIER_COUNT) {
    fail(pkg.theme, null, 'typography-token-count', pkg.id + ' 的 TYPOGRAPHY 有 ' + table.size + ' 档，应为 ' + TYPO_TIER_COUNT);
  }
  for (const tier of table.keys()) {
    if (!mappedTiers.includes(tier)) fail(pkg.theme, null, 'typography-token-unmapped', pkg.id + ' 的 TYPOGRAPHY.' + tier + ' 没有任何 KitTextScale 映射过去');
  }
  if (iface.slice().sort().join(',') !== [...table.keys()].sort().join(',')) {
    fail(pkg.theme, null, 'typography-interface', pkg.id + ' 的 KitTypography 接口字段与 TYPOGRAPHY 的键集不一致');
  }

  // 8c) 缩放算术：真执行 scaleType
  const scaleFn = typoScaleFn(pkg, theme);
  if (scaleFn !== null) {
    for (const s of TYPO_PROBES) {
      for (const entry of table) {
        const tier = entry[0];
        const src = entry[1];
        const out = scaleFn(src, s);
        for (const field of ['size', 'lineHeight', 'tracking', 'weight', 'fontFamily']) {
          const scaled = field === 'size' || field === 'lineHeight';
          const expect = scaled ? src[field] * s : src[field];
          if (out[field] !== expect) {
            fail(pkg.theme, null, 'typography-scale-linear', pkg.id + ' 的 scaleType(' + tier + ', ' + s + ').' + field + ' = ' + String(out[field]) +
              '，应为 ' + String(expect) + (scaled ? '（原值 × 倍数）' : '（原值不变）'));
          }
        }
      }
    }
  }

  // 8d) 不漏档
  const scaled = typoBlock(theme, 'private static scaledTypography(src: KitTypography, s: number): KitTypography {', '\n  }');
  if (scaled === null) {
    fail(pkg.theme, null, 'typography-scaled-missing', pkg.id + ' 的 AppTheme 里找不到 scaledTypography（整表缩放处）');
  } else {
    for (const tier of table.keys()) {
      if (scaled.indexOf(tier + ': AppTheme.scaleType(src.' + tier + ', s)') < 0) {
        fail(pkg.theme, null, 'typography-scaled-tier', pkg.id + ' 的 scaledTypography 里 ' + tier + ' 不是「AppTheme.scaleType(src.' + tier + ', s)」（这一档不会随倍数变）');
      }
    }
  }

  // 8e) clamp 与接线
  for (const name of ['FONT_SCALE_MIN', 'FONT_SCALE_MAX', 'FONT_SCALE_TOTAL_MAX']) {
    if (theme.indexOf('const ' + name + ': number =') < 0) {
      fail(pkg.theme, null, 'typography-clamp', pkg.id + ' 的 AppTheme 缺边界常量 ' + name + '（字号倍数必须有上下界）');
    }
  }
  if (!/return FONT_SCALE_TOTAL_MAX \/ system;/.test(theme)) {
    fail(pkg.theme, null, 'typography-clamp-total', pkg.id + ' 的 fontScale getter 没有「叠加超总上限时压低库级因子」（会与系统级放大双重放大）');
  }
  if (theme.indexOf('AppTheme.scaledTypography(') < 0 || theme.indexOf('AppTheme.fontScale') < 0) {
    fail(pkg.theme, null, 'typography-wired', pkg.id + ' 的 typography getter 没有走 AppTheme.scaledTypography(..., AppTheme.fontScale)');
  }

  typoSeen.push({ id: pkg.id, members, mapping, table });
}

// 两包一致：枚举、token 键集、映射
if (typoSeen.length === 2) {
  const a = typoSeen[0];
  const b = typoSeen[1];
  if (a.members.map((m) => m.name + '=' + m.value).join(',') !== b.members.map((m) => m.name + '=' + m.value).join(',')) {
    fail(PACKAGES[0].barrel, null, 'typography-enum-parity', '两包 KitTextScale 的成员 / 数值 / 顺序不一致（同名枚举必须逐枚对拍）');
  }
  if ([...a.table.keys()].sort().join(',') !== [...b.table.keys()].sort().join(',')) {
    fail(PACKAGES[0].barrel, null, 'typography-tier-parity', '两包 typography 的 token 键集不一致（15 档必须同键集）');
  }
  if ([...a.mapping.entries()].map((e) => e[0] + '->' + e[1]).sort().join(',') !== [...b.mapping.entries()].map((e) => e[0] + '->' + e[1]).sort().join(',')) {
    fail(PACKAGES[0].barrel, null, 'typography-mapping-parity', '两包「枚举成员 → token 档位」的映射不一致');
  }
  typographyStats.push('tiers=' + a.members.length, 'tokens=' + a.table.size, 'probes=' + TYPO_PROBES.join('/'), 'linear=ok');
} else {
  typographyStats.push('tiers=?', 'linear=?');
}

// ---- 4c'：能力位 per-style 真值表（S6b-5 裁定 #7608424136 (b) 连带；原 4a–4d 已随生成物退场）----
// 真值口径：KitCaps.ets 的 CAPS map 逐风格声明——能力位是「组件能否提供某形态」的唯一登记。
// waveProgress 是风格层能力：md3 = true（波浪 = MD3 进度条默认形态，(c)），harmony = false（鸿蒙禁自绘，走官方线性）。
const CAPS_TRUTH = [{ cap: 'waveProgress', md3: true, harmony: false }];
const CAPS_FILE = 'packages/kit/kit/src/main/ets/KitCaps.ets';
{
  const capsPath = join(ROOT, CAPS_FILE);
  const capsText = existsSync(capsPath) ? readFileSync(capsPath, 'utf8') : '';
  for (const row of CAPS_TRUTH) {
    for (const style of ['md3', 'harmony']) {
      const want = row[style];
      const m = new RegExp(style + "\\.set\\('" + row.cap + "', (true|false)\\)").exec(capsText);
      if (m === null) {
        fail(CAPS_FILE, null, 'caps-missing', style + ' 未登记能力位 ' + row.cap + '（真值表要求 ' + want + '）');
      } else if ((m[1] === 'true') !== want) {
        fail(CAPS_FILE, null, 'caps-truth', style + ' 的 ' + row.cap + ' = ' + m[1] + '，真值表要求 ' + want + '（S6b-5 裁定 (c)）');
      }
    }
  }
  // 两侧对拍（策略表运行面 ↔ KitCaps 登记面）：组件读不到 kit-root，故两个面必须逐风格同值。
  for (const style of ['md3', 'harmony']) {
    const carriersPath = join(ROOT, 'shared/theme/carriers.' + style + '.json');
    let slot = null;
    if (existsSync(carriersPath)) {
      const doc = JSON.parse(readFileSync(carriersPath, 'utf8'));
      const row = (doc.components || []).find((c) => c.component === 'KitProgress');
      slot = row && row.styleMap ? row.styleMap.waveEnabled : null;
    }
    const m = new RegExp(style + "\\.set\\('waveProgress', (true|false)\\)").exec(capsText);
    if (slot !== null && m !== null && (slot === 'true') !== (m[1] === 'true')) {
      fail(CAPS_FILE, null, 'caps-stylemap-drift', style + ' 的载体策略表 waveEnabled=' + slot + ' 与 KitCaps 的 waveProgress=' + m[1] + ' 不一致');
    }
  }
}


// ------------------------------------------------ 输出
const md3Count = sets.has('md3') ? sets.get('md3').declared.size : 0;
const harmonyCount = sets.has('harmony') ? sets.get('harmony').declared.size : 0;

const ok = problems.length === 0;

if (json) {
  console.log(JSON.stringify({ ok, md3: md3Count, harmony: harmonyCount, docs: docStats, typography: typographyStats, problems, warnings }, null, 2));
} else if (ok) {
  console.log(
    'PASS check-contract md3=' + md3Count + ' harmony=' + harmonyCount + ' docs=' + docStats.join(',') +
      ' typography=[' + typographyStats.join(',') + ']' +
      ' adapter=names:' + adapterStats.names + ',lines:' + adapterStats.lines + ',caps:' + adapterStats.caps
        + ' demo=installed:[' + demoTemplateIds.join(',') + '],deps:' + demoDepNames.size + ',imports:' + demoImportNames.size
        + ',facade=' + facadeImportNames.size + ',branches:' + facadeBranchIds.join('|')
        + ' dual=[' + dualStats.join(',') + '] problems=0',
  );
} else {
  console.log('FAIL check-contract problems=' + problems.length + ' md3=' + md3Count + ' harmony=' + harmonyCount);
  for (const p of problems) console.log('  - ' + (p.file || '?') + (p.line ? ':' + p.line : '') + ' [' + p.kind + '] ' + p.detail);
}
process.exit(ok ? 0 : 1);
