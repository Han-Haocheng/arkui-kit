#!/usr/bin/env node
/**
 * check-contract.mjs —— 第 17 道门禁：两包接口契约三方对拍（#155 / ADR 0010 §3）。
 *
 * 为什么需要这道：shared/contract/index.contract.json 是人工维护的单一源（ADR 0010 §2），
 * 但它此前没有任何机器判据——写错、漏项、把包里没有的名字登记成「已导出」，或
 * 「不提供」的组件悄悄被 harmony 包导出，都不会红。第 12 道只保证「文档 == 各自源码」，
 * 不保证「契约 == 两包导出集」，两者之间可以整体错位。
 *
 * 四条判据（纯 node、离线、不读 git tag）：
 *   1) 导出集对拍：contract 的 packages.<pkg>.exported 各数组并集 == 该包 <barrel> 的具名导出集。
 *      多一个（契约登记了、包里没有）/ 少一个（包里导出、契约没登记）都 FAIL 并点名。
 *   2) 差集对拍：packages.harmony.notProvided.entries[].name 必须确实不在 harmony 导出集
 *      （且仍在 md3 导出集里）；renamed 的旧名不在 harmony、新名在 harmony；harmonyOnly 在 harmony；
 *      counts 声明必须等于现算值（手改差集的静默漂移）。
 *   3) 文档对拍：docs/api（md3）与 docs/api-harmony（harmony）的组件页集合 == 契约里该包的组件名集合
 *      （md3: contractComponents + internalPrimitives；harmony: components）；页文件名沿用
 *      gen-api-docs 的 kit-<kebab>.md 口径；多页 / 缺页 / README 缺失都 FAIL。
 *   4) 适配层对拍（#162）：demo/entry/src/main/ets/adapters/kit.generated.ets 的重导出名字 == 两包交集
 *      （notProvided / renamed 因此天然被拒）；每一行都在行白名单里（手塞一行即红）；两套风格的
 *      KIT_CAPS 必须等于真值表（md3 全 true / harmony 全 false，用 select-style.mjs --print-adapters 现算，
 *      不读磁盘，避免「磁盘只剩一种风格」的假绿）；磁盘内容 == 它自己声明风格的生成结果。
 *   5) demo 消费面（#182）：demo/templates.json 的 installed == demo/entry/oh-package.json5 的 @arkui-kit/* 依赖集；
 *      且适配层的 @arkui-kit/* import 集 ⊆ 依赖集（装配面三处必须同源，多装 / 少装都红并点名包名）。
 *   6) 门面装配面（#184 W2a）：demo/entry/src/main/ets/facade.generated.ets 的 @arkui-kit/* import 集 ⊆ installed，
 *      且 installed 里每个包都必须被门面 import（门面只许引用装了的包；多引 = 把没装的风格编进去）。
 *      C3（#186 W2b）：门面 kitFaceStyle 分支里出现的风格 id 也必须落在 installed（import 与 if 分支两处都判）。
 *   0) （原第 1 条）导出集对拍：contract 的 packages.<pkg>.exported 各数组并集 == 该包 <barrel> 的具名导出集。
 *      多一个（契约登记了、包里没有）/ 少一个（包里导出、契约没登记）都 FAIL 并点名。
 *   2) 差集对拍：packages.harmony.notProvided.entries[].name 必须确实不在 harmony 导出集
 *      （且仍在 md3 导出集里）；renamed 的旧名不在 harmony、新名在 harmony；harmonyOnly 在 harmony；
 *      counts 声明必须等于现算值（手改差集的静默漂移）。
 *   3) 文档对拍：docs/api（md3）与 docs/api-harmony（harmony）的组件页集合 == 契约里该包的组件名集合
 *      （md3: contractComponents + internalPrimitives；harmony: components）；页文件名沿用
 *      gen-api-docs 的 kit-<kebab>.md 口径；多页 / 缺页 / README 缺失都 FAIL。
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
    id: 'md3', contractKey: 'md3', name: MD3, barrel: 'packages/md3/kit/Index.ets', docs: 'docs/api',
    componentKeys: ['contractComponents', 'internalPrimitives']
  },
  {
    id: 'harmony', contractKey: 'harmony', name: HARMONY,
    barrel: 'packages/harmony/kit-harmony/Index.ets', docs: 'docs/api-harmony',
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

// ------------------------------------------------ 4) 适配层对拍（#162）
// demo 页面只许经适配层取组件与主题入口，所以适配层是「demo 能看见什么」的唯一闸口。四条判据：
//   4a) 名字集合：适配层的 export {...} from 块 == 两包交集（contract 两包导出集的现算交集）；
//       多一个（把包里有、对面没有的名字塞进来）/ 少一个都 FAIL 并点名——notProvided / renamed 的
//       名字因此天然被挡在外面（它们不在交集里）；
//   4b) 行白名单：本文件是生成的，允许出现的行形状是有限集合，白名单外即 FAIL（手塞一行也会红）；
//   4c) KIT_CAPS：两套风格的 KIT_CAPS 必须等于真值表（md3 全 true；harmony 仅 themeMode true，其余 false）——
//       用 select-style.mjs --print-adapters 现算，不读磁盘，避免「磁盘上刚好只有一种风格」的假绿；
//   4d) 生成物对账：磁盘上的适配层必须等于它自己声明的风格的生成结果（手改即红）。
const ADAPTER = 'demo/entry/src/main/ets/adapters/kit.generated.ets';
const ADAPTER_MEMBERS = [
  'KitMode',
  'KitThemeShell',
  'KitCaps',
  'KIT_PALETTES',
  'KIT_CAPS',
  'kitSetMode',
  'kitSetSystemDark',
  'kitMaterialOn',
  'kitMaterialSupported',
  'kitMaterialEnabled',
  'kitSetMaterialEnabled',
  'kitMaterialStateText',
  'kitFloatingTabBarStyle',
  'KitConfig',
  'kitSetFontScale',
  'kitFontScale',
  'kitApplyConfig'
];
// 行白名单：只放生成器真会产出的行形状。if (true) { } 这类手塞的行不在其中。
const ADAPTER_LINE_RULES = [
  /^\s*$/, // 空行
  /^\s*(?:\/\*\*|\*)/, // 注释行（含 ** 开 / * 续 / */ 收）
  /^\s*\/\//, // 行注释
  /^\s*import \{ [A-Za-z0-9_$, ]+ \} from '@(?:arkui-kit\/(?:md3|harmony)|kit\.ArkUI)';$/, // import
  /^export \{$/, // 重导出块开
  /^  [A-Za-z_$][A-Za-z0-9_$]*,?$/, // 重导出名单项
  /^\} from '@arkui-kit\/(?:md3|harmony)';$/, // 重导出块收
  /^\};?$/, // 顶层块收尾（对象字面量以 }; 收）
  /^export (?:enum|interface|struct) [A-Za-z_$][A-Za-z0-9_$]* \{$/, // enum / interface / struct
  /^export const [A-Za-z_$][A-Za-z0-9_$]*: [A-Za-z_$][A-Za-z0-9_$]*(?:\[\])? = .*$/, // 导出常量
  /^export function [A-Za-z_$][A-Za-z0-9_$]*\([^)]*\): .* \{$/, // 导出函数签名
  /^function [A-Za-z_$][A-Za-z0-9_$]*\([^)]*\): [A-Za-z_$][A-Za-z0-9_$]*(?:\[\])? \{$/, // 私有函数签名
  /^@Component$/, // 装饰器（顶层）
  /^  @(?:Prop|Builder|BuilderParam|State) (?:@Watch\('[A-Za-z0-9_$]+'\) )?[A-Za-z_$].*$/, // 装饰器（成员，允许 @Prop @Watch(...)）
  /^  @Builder$/, // @Builder 单独一行
  /^  [A-Za-z_$][A-Za-z0-9_$]*\(\)(?:: void)? \{$/, // 无参方法开（emptyContent / build / aboutToAppear）
  /^  [A-Za-z_$][A-Za-z0-9_$]*\([^)]*\): void \{$/, // 带参方法开（@Watch 回调）
  /^  [A-Za-z_$][A-Za-z0-9_$]*: (?:boolean|true|false|[A-Za-z_$][A-Za-z0-9_$]*(?:\[\])?|'[^']*')[,;]?$/, // interface 字段 / 对象字面量字段
  /^  [A-Za-z_$][A-Za-z0-9_$]*\?: (?:number|string|boolean|[A-Za-z_$][A-Za-z0-9_$]*);$/, // 可选 interface 字段（core 的 KitConfig 投影）
  /^  [A-Za-z_$][A-Za-z0-9_$]* = -?[0-9]+,?$/, // enum 成员
  /^  (?:if|for) \(.*\) \{$/, // 控制流开
  /^  \}.*$/, // 2 空格块收尾（含 else if）
  /^  (?:const|let|return) .*$/, // 局部变量 / return
  /^  [A-Za-z_$][A-Za-z0-9_$]*\(\);$/, // 无参调用语句（bumpHostRevision）
  /^  [A-Za-z_$][A-Za-z0-9_$]*[.;].*$/, // 方法调用 / 成员赋值语句
  /^  [A-Za-z_$][A-Za-z0-9_$]* = .*$/, // 赋值语句
  /^    \}$/, // 4 空格块收尾
  /^    \.(?:width|height)\('100%'\)$/, // 容器属性
  /^    (?:Column\(\) \{|Column \{|KitTheme\(.*\) \{|this\.content\(\)|out\.push\(.*\);|AppTheme\.setMode\(.*\);|kitSetMode\(this\.mode\);|bumpHostRevision\(\);|return .*;|name = .*;|systemMaterial: made)$/, // 4 空格语句
  /^      (?:this\.content\(\)|'.*)$/, // 6 空格语句
  // —— W5 / #196 起 dual 的主题段会产出的形状（每条都仍是生成器真会写出的具体行形状）——
  /^const [A-Za-z_$][A-Za-z0-9_$]*: [A-Za-z_$][A-Za-z0-9_$]* = \{$/, // 按包能力表（多行对象字面量的开）
  /^class [A-Za-z_$][A-Za-z0-9_$]* implements [A-Za-z_$][A-Za-z0-9_$]* \{$/, // 能力表类（getter 现算）
  /^  get [A-Za-z_$][A-Za-z0-9_$]*\(\): boolean \{$/, // 类内能力表 getter
  /^  @StorageProp\('[^']+'\) (?:@Watch\('[A-Za-z0-9_$]+'\) )?[A-Za-z_$][A-Za-z0-9_$]*: .*$/, // @StorageProp（可带 @Watch）成员
  /^    (?:if|for) \(.*\) \{$/, // 4 空格控制流开（方法体内的分支）
  /^    \}(?: else \{)?$/, // 4 空格块收尾（含 } else {）
  /^    [A-Za-z_$][A-Za-z0-9_$.]*\(.*\);?$/, // 4 空格调用语句
  /^      [A-Za-z_$][A-Za-z0-9_$.]*\(.*\);?$/ // 6 空格调用语句（分支内 / builder 调用）
];

/** 从适配层源码取所有 export {...} from 块里的名字。 */
function adapterExportNames(text) {
  const names = [];
  const re = /export\s*\{([\s\S]*?)\}\s*from\s*['"][^'"]+['"]/g;
  let m;
  while ((m = re.exec(text)) !== null) {
    for (const raw of m[1].split(',')) {
      const name = raw.replace(/\/\/[^\n]*/g, ' ').replace(/\/\*[\s\S]*?\*\//g, ' ').trim();
      if (name !== '') names.push(name);
    }
  }
  return names;
}

/** 从适配层源码取某张能力表（KIT_CAPS / KIT_CAPS_MD3 / KIT_CAPS_HARMONY）的键值对；取不到返回 null。 */
function adapterCapsNamed(text, name) {
  const head = 'const ' + name + ': KitCaps = {';
  const start = text.indexOf(head);
  if (start < 0) return null;
  const end = text.indexOf('\n};', start);
  if (end < 0) return null;
  const caps = {};
  const re = /([A-Za-z_$][A-Za-z0-9_$]*)\s*:\s*(true|false)/g;
  let m;
  while ((m = re.exec(text.slice(start, end))) !== null) caps[m[1]] = m[2] === 'true';
  return caps;
}

/** 单装两档的 KIT_CAPS 是静态字面量；dual 的是 getter（见 4c），这里取不到就返回 null。 */
function adapterCaps(text) {
  return adapterCapsNamed(text, 'KIT_CAPS');
}

/** 现算某个风格的适配层内容（不落盘）：走 select-style.mjs --print-adapters。 */
function printAdapters(template) {
  const res = spawnSync(process.execPath, [join(ROOT, 'scripts/select-style.mjs'), '--template', template, '--print-adapters'], {
    cwd: ROOT,
    encoding: 'utf8'
  });
  if (res.status !== 0) {
    fail('scripts/select-style.mjs', null, 'adapter-print', '--print-adapters --template ' + template + ' 失败（rc=' + String(res.status) + '）：' + String(res.stderr || res.stdout).slice(0, 400));
    return null;
  }
  return res.stdout;
}

const adapterAbs = join(ROOT, ADAPTER);
const adapterStats = { names: 0, lines: 0, caps: '' };
if (!existsSync(adapterAbs)) {
  fail(ADAPTER, null, 'adapter-missing', '适配层缺失（demo 页面只许经它取组件与主题入口）');
} else if (sets.has('md3') && sets.has('harmony')) {
  const text = readFileSync(adapterAbs, 'utf8');
  const md3Set = sets.get('md3').declared;
  const harmonySet = sets.get('harmony').declared;
  const inter = [...md3Set].filter((n) => harmonySet.has(n));
  const interSet = new Set(inter);
  const exported = adapterExportNames(text);
  adapterStats.names = exported.length;

  // 4a) 名字集合 == 交集（notProvided / renamed 因此天然被拒）
  const seen = new Set();
  for (const name of exported) {
    if (seen.has(name)) fail(ADAPTER, null, 'adapter-duplicate', name + ' 在适配层重导出里出现了两次');
    seen.add(name);
    if (!interSet.has(name)) {
      fail(ADAPTER, null, 'adapter-extra', '适配层重导出了 ' + name + '，但它不在两包交集里（' + inter.length + ' 个）——多出来的名字就是「另一套风格没有的东西」');
    }
  }
  for (const name of inter) {
    if (!seen.has(name)) {
      fail(ADAPTER, null, 'adapter-missing', '两包交集里的 ' + name + ' 没有在适配层重导出（demo 无从取它）');
    }
  }

  // 4b) 行白名单
  const lines = text.split('\n');
  adapterStats.lines = lines.length;
  lines.forEach((line, idx) => {
    if (ADAPTER_LINE_RULES.some((re) => re.test(line))) return;
    fail(ADAPTER, idx + 1, 'adapter-line', '行不在白名单里（适配层是生成物，只允许生成器产出的行形状）：' + JSON.stringify(line.trim().slice(0, 120)));
  });

  // 4c) KIT_CAPS 真值表（现算，不读磁盘）：
  //     md3 / harmony 单装档——静态字面量：md3 全 true；harmony 仅 themeMode=true（AppTheme.setMode /
  //     setSystemDark 已提供，#174 起由适配层真实接线），其余 false。
  //     styleSwitch（W3 / #192）只有 dual 为 true：单包装配产物里只有一套实现，「切风格」无从成立。
  //     dual（W5 / #196）——两套主题入口都在产物里，能力必须跟着**当前生效风格**走（色板 / 材质 harmony
  //     没有），所以 KIT_CAPS 不再是字面量，而是 7 个 getter 在两张按包能力表之间二选一。三条判据：
  //       ①KIT_CAPS_MD3 / KIT_CAPS_HARMONY 各自等于对应包的真值表（styleSwitch 在 dual 恒 true）；
  //       ②KIT_CAPS 本身不得退化成字面量（退化 = 切到 harmony 会渲染点了没反应的控件）；
  //       ③每个键的 getter 形状确实是「按 kitStyleIsMd3() 在两张表之间二选一」（写死 / 造第三张表都算违约）。
  const truth = {
    // wave（#200）：进度条波浪与轨道间隙是 md3 独有能力——鸿蒙包 KitProgress 只有 type/strokeWidth/boxSize，
    // m3 Expressive 的 waveAmplitude 在鸿蒙包不存在，故 md3/dual 为 true、harmony 为 false。
    // fontScale（B 域）：两包的 typography getter 都收口到同一套缩放（AppTheme.setFontScale），故三档都是 true。
    md3: { material: true, elevation: true, skeleton: true, tooltip: true, palettes: true, themeMode: true, styleSwitch: false, wave: true, fontScale: true },
    harmony: { material: false, elevation: false, skeleton: false, tooltip: false, palettes: false, themeMode: true, styleSwitch: false, wave: false, fontScale: true },
    dual: { material: true, elevation: true, skeleton: true, tooltip: true, palettes: true, themeMode: true, styleSwitch: true, wave: true, fontScale: true }
  };
  const CAP_KEYS = Object.keys(truth.md3);

  /** 逐键对真值表：want 登记的键必须全等，caps 里不许多出未登记键。 */
  const assertCapsEquals = (template, caps, want, where) => {
    for (const key of Object.keys(want)) {
      if (caps[key] !== want[key]) {
        fail(ADAPTER, null, 'adapter-caps', '--template ' + template + ' 的 ' + where + '.' + key + ' = ' + String(caps[key]) + '，应为 ' + String(want[key]) + '（两套风格的能力必须如实）');
      }
    }
    for (const key of Object.keys(caps)) {
      if (want[key] === undefined) {
        fail(ADAPTER, null, 'adapter-caps', '--template ' + template + ' 的 ' + where + ' 多出未登记的能力 ' + key + '（真值表在 check-contract.mjs 4c）');
      }
    }
  };

  for (const template of ['md3', 'harmony']) {
    const printed = printAdapters(template);
    if (printed === null) continue;
    const caps = adapterCaps(printed);
    if (caps === null) {
      fail(ADAPTER, null, 'adapter-caps', '--template ' + template + ' 的生成结果里找不到 KIT_CAPS 字面量');
      continue;
    }
    if (Object.keys(caps).length === 0) fail(ADAPTER, null, 'adapter-caps', '--template ' + template + ' 的 KIT_CAPS 是空的');
    assertCapsEquals(template, caps, truth[template], 'KIT_CAPS');
  }

  const dualPrinted = printAdapters('dual');
  if (dualPrinted !== null) {
    if (adapterCaps(dualPrinted) !== null) {
      fail(ADAPTER, null, 'adapter-caps', '--template dual 的 KIT_CAPS 退化成了静态字面量：dual 下能力必须随生效风格现算（否则切到 harmony 会渲染点了没反应的控件）');
    }
    for (const pkg of ['md3', 'harmony']) {
      const name = 'KIT_CAPS_' + pkg.toUpperCase();
      const table = adapterCapsNamed(dualPrinted, name);
      if (table === null) {
        fail(ADAPTER, null, 'adapter-caps', '--template dual 的生成结果里找不到 ' + name + '（两套主题入口都在时，能力必须按包各有一张表）');
        continue;
      }
      assertCapsEquals('dual', table, Object.assign({}, truth[pkg], { styleSwitch: true }), name);
    }
    for (const key of CAP_KEYS) {
      const shape = 'return kitStyleIsMd3() ? KIT_CAPS_MD3.' + key + ' : KIT_CAPS_HARMONY.' + key + ';';
      if (dualPrinted.indexOf('get ' + key + '(): boolean {') < 0 || dualPrinted.indexOf(shape) < 0) {
        fail(ADAPTER, null, 'adapter-caps', '--template dual 的 KIT_CAPS.' + key + ' 不是「按生效风格在两张表之间二选一」的 getter（写死 / 造第三张表都算违约）');
      }
    }
  }

  // 4d) 生成物对账：磁盘 == 它自己声明的风格的生成结果
  const declared = / \u98ce\u683c\uff1a([a-z0-9]+)\uff08/.exec(text);
  const declaredTemplate = declared === null ? null : declared[1];
  const capsText = (caps) => (caps === null ? '?' : Object.keys(caps).map((k) => k + '=' + (caps[k] ? '1' : '0')).join(','));
  const onDiskCaps = adapterCaps(text);
  if (onDiskCaps !== null) {
    adapterStats.caps = capsText(onDiskCaps);
  } else {
    // dual：能力表是两张（按包各一张），读数必须把两套都摆出来，不能留空。
    adapterStats.caps = 'md3[' + capsText(adapterCapsNamed(text, 'KIT_CAPS_MD3')) + '] harmony[' + capsText(adapterCapsNamed(text, 'KIT_CAPS_HARMONY')) + ']';
  }
  if (declaredTemplate === null || truth[declaredTemplate] === undefined) {
    fail(ADAPTER, null, 'adapter-style-header', '适配层头部找不到「风格：<id>」声明（或 id 不在 md3 / harmony 里）');
  } else {
    const printed = printAdapters(declaredTemplate);
    if (printed !== null && printed !== text) {
      fail(ADAPTER, null, 'adapter-drift', '磁盘上的适配层与 --template ' + declaredTemplate + ' 的生成结果不一致（手改过 / 没重新生成）');
    }
    const expectCaps = onDiskCaps === null ? null : adapterCaps(printed === null ? '' : printed);
    if (expectCaps !== null && onDiskCaps !== null) {
      for (const key of Object.keys(expectCaps)) {
        if (expectCaps[key] !== onDiskCaps[key]) {
          fail(ADAPTER, null, 'adapter-caps', '磁盘 KIT_CAPS.' + key + ' 与生成的 ' + declaredTemplate + ' 不一致');
        }
      }
    }
  }
}

// ------------------------------------------------ 5) demo 消费面 == templates.json（#182）
// demo 的装配面只有一套：「装了哪个风格包」必须写进 demo/templates.json。两条静态判据：
//   A) demo/entry/oh-package.json5 的 @arkui-kit/* dependencies 集合 == templates.json 的 installed 集合；
//   B) demo/entry/src/main/ets/adapters/kit.generated.ets 的 @arkui-kit/* import 集合 ⊆ dependencies 集合。
// 为什么放在契约门禁里：适配层是 demo 的唯一闸口，而「声明装了什么」此前只有 oh-package.json5 一处、
// 没有任何判据把它与 select-style 的产物钉在一起；A/B 让「声明装的」与「实际 import 的」必须同源。
const DEMO_ENTRY_PACKAGE = 'demo/entry/oh-package.json5';
const DEMO_TEMPLATES = 'demo/templates.json';
const TEMPLATE_PACKAGES = new Map([['md3', MD3], ['harmony', HARMONY]]);
const demoTemplateIds = [];
const demoInstalledPkgs = new Set();
const demoDepNames = new Set();
const demoImportNames = new Set();

const demoTemplatesAbs = join(ROOT, DEMO_TEMPLATES);
if (!existsSync(demoTemplatesAbs)) {
  fail(DEMO_TEMPLATES, null, 'demo-templates-missing', '缺失：demo 装了哪个风格包必须落在这个文件（形如 {"installed":["md3"]}；用 node scripts/select-style.mjs --template <id> 生成）');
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
    fail(DEMO_TEMPLATES, null, 'demo-templates-dep-missing', DEMO_TEMPLATES + ' 声明装了 ' + pkgName + '，但 ' + DEMO_ENTRY_PACKAGE + ' 的 @arkui-kit/* dependencies 里没有它（切模板请用 scripts/select-style.mjs 重新生成，别手改）');
  }
}
for (const pkgName of demoDepNames) {
  if (!demoInstalledPkgs.has(pkgName)) {
    fail(DEMO_ENTRY_PACKAGE, null, 'demo-templates-dep-extra', DEMO_ENTRY_PACKAGE + ' 依赖了 ' + pkgName + '，但 ' + DEMO_TEMPLATES + ' 的 installed=[' + demoTemplateIds.join(',') + '] 没有声明它');
  }
}

// B) 适配层 import 集 ⊆ 依赖集：适配层比声明多 import 一个包即红并点名那个包
if (existsSync(adapterAbs)) {
  const adapterText = readFileSync(adapterAbs, 'utf8');
  const importRe = /from\s+['"](@arkui-kit\/[^'"]+)['"]/g;
  let im;
  while ((im = importRe.exec(adapterText)) !== null) {
    const pkgName = im[1];
    if (demoImportNames.has(pkgName)) continue;
    demoImportNames.add(pkgName);
    if (!demoDepNames.has(pkgName)) {
      fail(ADAPTER, lineAt(adapterText, im.index), 'demo-import-undeclared', '适配层从 ' + pkgName + ' import，但 ' + DEMO_ENTRY_PACKAGE + ' 的 @arkui-kit/* dependencies 里没有它（installed=[' + demoTemplateIds.join(',') + ']）：切模板 / 换包必须走 scripts/select-style.mjs，让依赖、templates.json 与适配层同源');
    }
  }
}

// ------------------------------------------------ 6) 门面装配面（#184 W2a）
// 门面（demo/entry/src/main/ets/facade.generated.ets）是按 installed 集合生成的产物：它只许 import 装了的包。
//   C1) 门面的 @arkui-kit/* import 集 ⊆ installed：多引一个包 = 把没装的风格编进了宿主（「只装一个不编入」破了）；
//   C2) installed 里每个包都必须被门面 import：少引一个 = 声明装了却没接进面门，调用方仍只看得到单包。
// 两个方向都点名包名，不报「生成物过期」这种看不出根因的话。
const FACADE = 'demo/entry/src/main/ets/facade.generated.ets';
const facadeImportNames = new Set();
const facadeBranchIds = [];
const facadeAbs = join(ROOT, FACADE);
if (!existsSync(facadeAbs)) {
  fail(FACADE, null, 'facade-missing', '门面生成物缺失（用 node scripts/select-style.mjs --template <id> 产出）');
} else {
  const facadeText = readFileSync(facadeAbs, 'utf8');
  const facadeImportRe = /from\s+['"](@arkui-kit\/[^'"]+)['"]/g;
  let fm;
  while ((fm = facadeImportRe.exec(facadeText)) !== null) {
    const pkgName = fm[1];
    if (facadeImportNames.has(pkgName)) continue;
    facadeImportNames.add(pkgName);
    if (!demoInstalledPkgs.has(pkgName)) {
      fail(FACADE, lineAt(facadeText, fm.index), 'facade-import-undeclared', '门面从 ' + pkgName + ' import，但 ' + DEMO_TEMPLATES + ' 的 installed=[' + demoTemplateIds.join(',') + '] 没有声明它（门面只许 import installed 里的包：多引一个 = 把没装的风格编进宿主）');
    }
  }
  for (const pkgName of demoInstalledPkgs) {
    if (!facadeImportNames.has(pkgName)) {
      fail(FACADE, null, 'facade-package-missing', DEMO_TEMPLATES + ' 的 installed 声明装了 ' + pkgName + '，但门面没有 import 它（门面没把这个包接进装配面）');
    }
  }
  // C3) 门面的 kitFaceStyle 分支也必须只指向 installed 里的包。
  // 为什么单列一条：C1 只看 import 语句——生成器如果把「装了哪个包」（installed）和「分流到哪个包」（if 条件）
  // 两处真源写岔，import 仍是单一包、C1 绿，但宿主运行期会 if 到一个没编进来的实现。分支条件是另一处真源，必须单独判。
  const facadeBranchRe = /kitFaceStyle\s*===\s*'([^']+)'/g;
  let fb;
  while ((fb = facadeBranchRe.exec(facadeText)) !== null) {
    const id = fb[1];
    const pkgName = contract && contract.packages && contract.packages[id] ? contract.packages[id].name : null;
    if (pkgName === null) {
      fail(FACADE, lineAt(facadeText, fb.index), 'facade-branch-unknown', "门面 if 分支写了未登记的风格 id '" + id + "'（contract.packages 里没有它，风格 id 只认 contract 的包键）");
      continue;
    }
    if (!demoInstalledPkgs.has(pkgName)) {
      fail(FACADE, lineAt(facadeText, fb.index), 'facade-branch-undeclared', "门面 if 分支分流到 " + pkgName + "（kitFaceStyle === '" + id + "'），但 " + DEMO_TEMPLATES + ' 的 installed=[' + demoTemplateIds.join(',') + '] 没有声明它：分支指向了一个没装的包（import 集与分支条件必须同源）');
    }
    if (facadeBranchIds.indexOf(id) < 0) facadeBranchIds.push(id);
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
const TYPO_PACKAGES = [
  { id: 'md3', text: 'packages/md3/kit/src/main/ets/atoms/Text.ets', theme: 'packages/md3/kit/src/main/ets/theme/AppTheme.ets' },
  { id: 'harmony', text: 'packages/harmony/kit-harmony/src/main/ets/atoms/Text.ets', theme: 'packages/harmony/kit-harmony/src/main/ets/theme/AppTheme.ets' }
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

/** typeOf 的映射：分支（成员 → token 档位）+ 末尾默认分支（BodyMedium 走默认）。 */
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
  const typeOf = typoTypeOf(text);
  const table = typoTable(theme);
  const iface = typoIface(theme);
  if (typeOf === null || table === null || iface === null) {
    fail(pkg.text, null, 'typography-parse', pkg.id + ' 的 typeOf / TYPOGRAPHY / KitTypography 之一解析不到');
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

// ------------------------------------------------ 输出
const md3Count = sets.has('md3') ? sets.get('md3').declared.size : 0;
const harmonyCount = sets.has('harmony') ? sets.get('harmony').declared.size : 0;
const np = contract && contract.packages && contract.packages.harmony && contract.packages.harmony.notProvided;
const notProvidedCount = np && Array.isArray(np.entries) ? np.entries.length : 0;
const renamedCount = np && Array.isArray(np.renamed) ? np.renamed.length : 0;
const ok = problems.length === 0;

if (json) {
  console.log(JSON.stringify({ ok, md3: md3Count, harmony: harmonyCount, docs: docStats, notProvided: notProvidedCount, renamed: renamedCount, typography: typographyStats, problems }, null, 2));
} else if (ok) {
  console.log(
    'PASS check-contract md3=' + md3Count + ' harmony=' + harmonyCount + ' docs=' + docStats.join(',') + ' notProvided=' + notProvidedCount + ' renamed=' + renamedCount +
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
