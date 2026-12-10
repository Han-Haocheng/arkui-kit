#!/usr/bin/env node
/**
 * check-release.mjs —— 第 14 道门禁：发布治理一致性（#64）。
 *
 * 为什么需要这道：版本号由 shared/version.json 单一真源下发，落到多处——kit/BuildProfile.ets 的 HAR_VERSION、
 * kit/oh-package.json5 的 version、packages/harmony/kit-harmony/oh-package.json5 的版本（鸿蒙包的 BuildProfile.ets
 * 由 hvigor 生成、不入库，故不列为判据输入）、
 * demo 的 oh-package-lock.json5（布局 P3 / #170 删掉第二个 app 后只剩一处）、CHANGELOG.md 的顶部条目，
 * 以及 docs/api 的版本标注；
 * 废弃项的「计划移除版本」又只写在源码的 @deprecated 注释里。全靠人记的结果不是当场红，而是
 * 发布出去的产物自称另一个版本、或承诺的移除版本过期了没人发现。
 *
 * 五条判据（全部离线：无网络、不读 git、不依赖 tag）：
 *   0) 单一真源：shared/version.json 的 version == packages["@arkui-kit/md3"] == packages["@arkui-kit/harmony"]
 *      == packages["@arkui-kit/core"]（三包版本锁步，core 由 W1a 加入）；每个版本源必须等于
 *      shared/version.json 里该包的登记值——只 bump 一包即 FAIL。
 *   1) 版本对齐：HAR_VERSION == 包 oh-package.json5 的 version == CHANGELOG 顶部版本锚；
 *      同源面一并对齐：demo lock 里对应包的 version、docs/api 的版本标注（若有）。
 *   2) semver 单调不降：当前版本 >= CHANGELOG 里出现过的每一个发布版本（## [x.y.z] 标题），
 *      且每一次 bump 声明（版本 'a' → 'b'）必须 b > a（降级即 FAIL）；不依赖 tag，纯靠 CHANGELOG 历史判定。
 *   3) docs/api 顶部若标版本，必须与当前版本一致；不标（当前生成器不写版本）记 unversioned 通过。
 *   4) 源码 @deprecated 条数 == DEPRECATIONS.md 登记条数，且逐条对应：
 *      新增未登记 / 已移除仍挂（stale）/ 符号与文件对不上 / 状态与计划版本矛盾，都 FAIL。
 *
 * CHANGELOG 顶部版本锚（两种写法任一）：
 *   - 顶部标题直接是 ## [0.13.0] - YYYY-MM-DD；
 *   - 顶部标题是 ## [Unreleased] 时，段内必须有一行「当前版本：0.13.0」（门禁只认这一种锚点行）。
 *
 * 过期废弃项（overdue）与 CHANGELOG 结构缺陷（重复的 Unreleased 标题、发布标题逆序）默认只报 warning：
 * 0.15.0（#71）删完 10 个 Md3* 别名后本仓 deprecated=0 / registered=0 / overdue=0，不再有历史欠账；
 * --strict 下 warning 一律转 FAIL（与第 11 / 13 道同一套 --strict 口径）。
 *
 * 能力边界（本门禁不管）：版本号该取 minor 还是 patch、该不该发版、推不推 tag、上不上 ohpm
 * （TBD-7 仍待决策）、HAR/HAP 产物里的版本戳与内容是否一致、CHANGELOG 文案写得好不好。
 *
 * 用法：node scripts/check-release.mjs [--json] [--strict]
 * 输出：version=0.18.0 sources=8 fail=0 warn=0 deprecated=0 registered=0 overdue=0
 * 退出码：0 = PASS / 1 = FAIL。
 */
import { existsSync, readFileSync, readdirSync, statSync } from 'node:fs';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const ROOT = resolve(dirname(fileURLToPath(import.meta.url)), '..');

const BUILD_PROFILE = 'packages/md3/kit/BuildProfile.ets';
const KIT_PACKAGE = 'packages/md3/kit/oh-package.json5';
const HARMONY_PACKAGE = 'packages/harmony/kit-harmony/oh-package.json5';
const CORE_PACKAGE = 'packages/core/kit-core/oh-package.json5';
const VERSION_JSON = 'shared/version.json';
const PACKAGE_MD3 = '@arkui-kit/md3';
const PACKAGE_HARMONY = '@arkui-kit/harmony';
const PACKAGE_CORE = '@arkui-kit/core';
const CHANGELOG = 'CHANGELOG.md';
const API_DIR = 'docs/api';
const DEMO_LOCK = 'demo/entry/oh-package-lock.json5';
const DEPRECATIONS = 'DEPRECATIONS.md';
// @deprecated 扫描根（S6b-2 / 裁定 7477379604）：单实现后新代码落在 packages/kit，
// 判定仍是「源码标记数 == DEPRECATIONS.md 登记数」，只是扫描面从单一目录扩为目录数组；
// 不存在的根直接过滤掉（未落地的包不该让本门禁红）。
const KIT_SRC_ROOTS = [
  'packages/md3/kit/src/main/ets',
  'packages/kit/kit/src/main/ets'
].filter((p) => existsSync(resolve(dirname(fileURLToPath(import.meta.url)), '..', p)));

/** 反引号（码点取，免得本文件自身的注释与字符串把外层工具弄坏）。 */
const BT = String.fromCharCode(96);
const TICK_RE = new RegExp(BT, 'g');

const SEMVER_RE = /^([0-9]+)\.([0-9]+)\.([0-9]+)$/;
/** 顶部 Unreleased 段里的版本锚行：当前版本：0.13.0 */
const ANCHOR_RE = /(?:^|[^0-9A-Za-z])当前版本[ \t]*[:：][ \t]*v?([0-9]+\.[0-9]+\.[0-9]+)/;
/** docs/api 的版本标注（只在每页顶部 20 行里认）。 */
const API_VERSION_RE = /(?:当前版本|发布版本|版本)[ \t]*[:：][ \t]*v?([0-9]+\.[0-9]+\.[0-9]+)/;
/** CHANGELOG 的 bump 声明：版本 'a' → 'b' */
const BUMP_RE = new RegExp('版本[ \\t]*' + BT + '?([0-9]+\\.[0-9]+\\.[0-9]+)' + BT + '?[ \\t]*→[ \\t]*'
  + BT + '?([0-9]+\\.[0-9]+\\.[0-9]+)' + BT + '?', 'g');
const HEADING_RE = /^##[ \t]+\[([^\]]+)\]/;
const STATUSES = ['planned', 'overdue', 'deferred'];

const strict = process.argv.includes('--strict');
const wantJson = process.argv.includes('--json');
const failures = [];
const warnings = [];

function abs(p) {
  return join(ROOT, p);
}

function readText(p) {
  if (!existsSync(abs(p))) throw new Error('缺少文件 ' + p + '（发布治理门禁的输入）');
  return readFileSync(abs(p), 'utf8');
}

function lineAt(text, index) {
  let n = 1;
  for (let i = 0; i < index && i < text.length; i++) if (text.charCodeAt(i) === 10) n++;
  return n;
}

function stripTick(s) {
  return String(s).split(BT).join('').trim();
}

function semver(v) {
  const m = v == null ? null : String(v).trim().match(SEMVER_RE);
  return m ? [Number(m[1]), Number(m[2]), Number(m[3])] : null;
}

function cmpSemver(a, b) {
  const x = semver(a);
  const y = semver(b);
  if (!x || !y) return null;
  for (let i = 0; i < 3; i++) if (x[i] !== y[i]) return x[i] < y[i] ? -1 : 1;
  return 0;
}

function fail(file, line, check, detail) {
  failures.push({ file: file, line: line, check: check, detail: detail });
}

// ------------------------------------------- 0) 单一真源：shared/version.json 与三包版本锁步

/** 版本源：{ key, pkg, file, line, version }；pkg 为包名，null 表示不绑单一包。 */
const sources = [];

function readHarVersion(file, key, pkg) {
  const text = readText(file);
  const m = text.match(/export[ \t]+const[ \t]+HAR_VERSION[ \t]*=[ \t]*'([^']*)'/);
  if (!m) {
    fail(file, null, 'version', '找不到 export const HAR_VERSION = ...（HAR 的版本锚丢了）');
    return;
  }
  sources.push({ key: key, pkg: pkg, file: file, line: lineAt(text, m.index), version: m[1] });
}

function readPackageVersion(file, key, pkg) {
  const text = readText(file);
  const m = text.match(/"version"[ \t]*:[ \t]*"([^"]*)"/);
  if (!m) {
    fail(file, null, 'version', '找不到 "version": "..."');
    return;
  }
  sources.push({ key: key, pkg: pkg, file: file, line: lineAt(text, m.index), version: m[1] });
}

let versionJson = null;
if (!existsSync(abs(VERSION_JSON))) {
  fail(VERSION_JSON, null, 'version', '缺少 ' + VERSION_JSON + '（三包版本锁步的单一真源；发版只改本文件）');
} else {
  try {
    versionJson = JSON.parse(readText(VERSION_JSON));
  } catch (err) {
    fail(VERSION_JSON, null, 'version', 'JSON 解析失败：' + (err && err.message ? err.message : String(err)));
  }
}
const LOCKSTEP_PACKAGES = [PACKAGE_MD3, PACKAGE_HARMONY, PACKAGE_CORE];
if (versionJson) {
  if (typeof versionJson.version !== 'string') {
    fail(VERSION_JSON, null, 'version', '缺 "version": "x.y.z"（三包锁步的发布版本）');
  } else {
    sources.push({ key: 'shared/version.json', pkg: null, file: VERSION_JSON, line: null, version: versionJson.version });
  }
  const packages = versionJson.packages;
  if (!packages || typeof packages !== 'object') {
    fail(VERSION_JSON, null, 'version', '缺 "packages": { "<包名>": "x.y.z" }（三包版本必须都登记）');
  } else {
    const declared = Object.keys(packages).sort();
    const expected = LOCKSTEP_PACKAGES.slice().sort();
    if (JSON.stringify(declared) !== JSON.stringify(expected)) {
      fail(VERSION_JSON, null, 'version', '"packages" 的包名必须是 ' + expected.join(' / ')
        + '，实际 ' + (declared.length > 0 ? declared.join(' / ') : '（空）'));
    }
    for (const pkg of LOCKSTEP_PACKAGES) {
      if (typeof packages[pkg] !== 'string') {
        fail(VERSION_JSON, null, 'version', '"packages" 缺 ' + pkg + ' 的版本');
        continue;
      }
      sources.push({
        key: 'shared/version.json.packages[' + pkg + ']', pkg: pkg, file: VERSION_JSON, line: null, version: packages[pkg]
      });
    }
    const lockstep = LOCKSTEP_PACKAGES.map((pkg) => packages[pkg]).filter((v) => typeof v === 'string');
    if (typeof versionJson.version === 'string') lockstep.push(versionJson.version);
    if (new Set(lockstep).size > 1) {
      fail(VERSION_JSON, null, 'lockstep', '三包版本必须全等（版本锁步）：version=' + JSON.stringify(versionJson.version)
        + '、' + LOCKSTEP_PACKAGES.map((pkg) => pkg + '=' + JSON.stringify(packages[pkg])).join('、')
        + ' —— 只 bump 一个包等同分叉');
    }
  }
}

readHarVersion(BUILD_PROFILE, 'HAR_VERSION', PACKAGE_MD3);
readPackageVersion(KIT_PACKAGE, 'oh-package.version', PACKAGE_MD3);
readPackageVersion(HARMONY_PACKAGE, 'harmony.oh-package.version', PACKAGE_HARMONY);
readPackageVersion(CORE_PACKAGE, 'core.oh-package.version', PACKAGE_CORE);

const lockText = readText(DEMO_LOCK);
// S6b-2：demo 的消费面从 md3 切到 core+kit（单实现落地态）。lock 里先找 md3（历史装配面），
// 找不到再找 core（core 与 kit 同步发布，版本与 version.json 全等）；两者都找不到才算红——强度不变。
const lockMatch = lockText.match(/"@arkui-kit\/md3@[^"]*"[ \t]*:[ \t]*\{[\s\S]*?"version"[ \t]*:[ \t]*"([^"]*)"/)
  || lockText.match(/"@arkui-kit\/core@[^"]*"[ \t]*:[ \t]*\{[\s\S]*?"version"[ \t]*:[ \t]*"([^"]*)"/);
if (!lockMatch) {
  fail(DEMO_LOCK, null, 'version', '找不到 packages 里 @arkui-kit/md3 或 @arkui-kit/core 的 "version"（demo 消费的是哪个版本？）');
} else {
  sources.push({
    key: 'demo-lock.md3', pkg: PACKAGE_MD3, file: DEMO_LOCK, line: lineAt(lockText, lockMatch.index),
    version: lockMatch[1]
  });
}

// CHANGELOG 顶部条目版本锚
const clText = readText(CHANGELOG);
const clLines = clText.split(/\r?\n/);
const headings = [];
clLines.forEach((text, i) => {
  const m = text.match(HEADING_RE);
  if (m) headings.push({ label: m[1].trim(), line: i + 1 });
});

let changelogTop = null;
if (headings.length === 0) {
  fail(CHANGELOG, null, 'version', '找不到任何 ## [版本] 标题（CHANGELOG 顶部必须有版本锚）');
} else {
  const top = headings[0];
  if (semver(top.label)) {
    changelogTop = { version: top.label, line: top.line, form: 'heading' };
  } else {
    let end = clLines.length;
    for (const h of headings) {
      if (h.line - 1 > top.line - 1) { end = h.line - 1; break; }
    }
    for (let i = top.line; i < end; i++) {
      const m = clLines[i].match(ANCHOR_RE);
      if (m) { changelogTop = { version: m[1], line: i + 1, form: 'anchor' }; break; }
    }
    if (!changelogTop) {
      fail(CHANGELOG, top.line, 'version', '顶部 [' + top.label + '] 段缺少版本锚：加一行 '
        + BT + '当前版本：x.y.z' + BT + '，或把标题改成 ' + BT + '## [x.y.z] - YYYY-MM-DD' + BT);
    }
  }
}
if (changelogTop) {
  sources.push({
    key: 'changelog.top', file: CHANGELOG, line: changelogTop.line, version: changelogTop.version
  });
}

// docs/api 的版本标注（可选）
const apiPages = [];
if (existsSync(abs(API_DIR))) {
  for (const name of readdirSync(abs(API_DIR)).filter((n) => /\.md$/.test(n)).sort()) {
    const lines = readFileSync(join(abs(API_DIR), name), 'utf8').split(/\r?\n/);
    for (let i = 0; i < Math.min(lines.length, 20); i++) {
      const m = lines[i].match(API_VERSION_RE);
      if (m) apiPages.push({ file: API_DIR + '/' + name, line: i + 1, version: m[1] });
    }
  }
}
const docsApi = apiPages.length === 0
  ? { status: 'unversioned', pages: [] }
  : { status: 'versioned', pages: apiPages };

for (const s of sources) {
  if (!semver(s.version)) {
    fail(s.file, s.line, 'version', s.key + ' = ' + JSON.stringify(s.version)
      + ' 不是 x.y.z 形式的 semver（本仓口径：纯数字三段，不带预发布/构建元数据）');
  }
}

const current = sources.length > 0
  ? (sources.find((s) => s.key === 'HAR_VERSION') || sources[0]).version
  : null;
const reference = sources.find((s) => s.key === 'HAR_VERSION') || sources[0] || null;

const versionDivergences = [];
for (let i = 0; i < sources.length; i++) {
  for (let j = i + 1; j < sources.length; j++) {
    if (sources[i].version === sources[j].version) continue;
    versionDivergences.push({
      a: sources[i].key, aVersion: sources[i].version, b: sources[j].key, bVersion: sources[j].version
    });
  }
}
if (current) {
  const agreeing = sources.filter((s) => s.version === current);
  for (const s of sources) {
    if (s.version === current) continue;
    const against = agreeing.map((m) => m.key + ' = ' + m.version).join('、');
    fail(s.file, s.line, 'version', s.key + ' = ' + s.version + ' 与 ' + against
      + ' 不一致（' + agreeing.length + ' 处；发布治理要求这组版本串必须相等）');
  }
}
// 单包归属：每个版本源必须等于 shared/version.json 里该包的登记值（锁步的强判据，只 bump 一包必红）。
if (versionJson && versionJson.packages && typeof versionJson.packages === 'object') {
  for (const s of sources) {
    if (!s.pkg) continue;
    const declared = versionJson.packages[s.pkg];
    if (typeof declared !== 'string' || s.version === declared) continue;
    fail(s.file, s.line, 'lockstep', s.key + ' = ' + s.version + ' 与 ' + VERSION_JSON + ' 登记的 '
      + s.pkg + ' = ' + declared + ' 不一致（发版只改 ' + VERSION_JSON + ' 再同步各版本源；只 bump 一包等于分叉）');
  }
}
for (const page of apiPages) {
  if (!current) break;
  if (page.version !== current) {
    fail(page.file, page.line, 'version', 'docs/api 版本标注 = ' + page.version + '，当前版本 = ' + current
      + '（要么同步，要么删掉标注——生成器当前不写版本）');
  }
}

// ------------------------------------------------------- 2) semver 单调不降

const released = headings.filter((h) => semver(h.label)).map((h) => ({ version: h.label, line: h.line }));
const bumpPairs = [];
clLines.forEach((text, i) => {
  BUMP_RE.lastIndex = 0;
  let m;
  while ((m = BUMP_RE.exec(text)) !== null) bumpPairs.push({ from: m[1], to: m[2], line: i + 1 });
});

for (const pair of bumpPairs) {
  if (cmpSemver(pair.to, pair.from) === null) continue;
  if (cmpSemver(pair.to, pair.from) <= 0) {
    fail(CHANGELOG, pair.line, 'semver', '版本未升反降：' + pair.from + ' → ' + pair.to
      + '（bump 声明的目标必须严格大于来源）');
  }
}
if (current) {
  for (const rel of released) {
    if (cmpSemver(current, rel.version) === null) continue;
    if (cmpSemver(current, rel.version) < 0) {
      fail(CHANGELOG, rel.line, 'semver', 'CHANGELOG 已记录发布版本 ' + rel.version + '，高于当前版本 '
        + current + '：版本单调不降，包版本必须 >= 已发布过的版本');
    }
  }
  for (const pair of bumpPairs) {
    if (cmpSemver(current, pair.to) === null) continue;
    if (cmpSemver(current, pair.to) < 0) {
      fail(CHANGELOG, pair.line, 'semver', 'CHANGELOG 的 bump 声明目标 ' + pair.to + ' 高于当前版本 '
        + current + '：登记了却没有 bump 包版本');
    }
  }
}

const unreleasedHeads = headings.filter((h) => /^unreleased$/i.test(h.label));
if (unreleasedHeads.length > 1) {
  warnings.push({
    file: CHANGELOG, line: unreleasedHeads[1].line, check: 'changelog-structure',
    detail: 'CHANGELOG 里有 ' + unreleasedHeads.length + ' 个 [Unreleased] 标题（第 '
      + unreleasedHeads.map((h) => h.line).join(' / ') + ' 行）：只允许一个，历史条目该归到对应版本标题下'
  });
}
let orderBreak = null;
for (let i = 1; i < released.length; i++) {
  const c = cmpSemver(released[i].version, released[i - 1].version);
  if (c !== null && c > 0) { orderBreak = { prev: released[i - 1], cur: released[i] }; break; }
}
if (orderBreak) {
  warnings.push({
    file: CHANGELOG, line: orderBreak.cur.line, check: 'changelog-structure',
    detail: '发布标题逆序记录：' + orderBreak.cur.version + '（第 ' + orderBreak.cur.line + ' 行）排在 '
      + orderBreak.prev.version + '（第 ' + orderBreak.prev.line + ' 行）之后（约定是新的在上）'
  });
}

// ------------------------------------------------- 3) @deprecated ↔ DEPRECATIONS.md

function collectDeprecations() {
  const out = [];
  if (KIT_SRC_ROOTS.length === 0) throw new Error('没有任何 @deprecated 扫描根（期望至少 md3 或 packages/kit 存在）');
  const scanFile = (fileAbs, relPath) => {
    const text = readFileSync(fileAbs, 'utf8');
    const blockRe = /\/\*\*[\s\S]*?\*\//g;
    let m;
    while ((m = blockRe.exec(text)) !== null) {
      const at = m[0].indexOf('@deprecated');
      if (at < 0) continue;
      const tagLine = lineAt(text, m.index + at);
      const blockEnd = m.index + m[0].length;
      const rest = text.slice(blockEnd).split(/\r?\n/);
      let symbol = null;
      for (const raw of rest) {
        const t = raw.trim();
        if (!t) continue;
        if (t.startsWith('//') || t.startsWith('/*') || t.startsWith('*')) continue;
        // 装饰器行（@Component / @Deprecated 等）不是声明本体，跳过继续找下一行
        if (t.startsWith('@')) continue;
        // struct 是 ArkTS 的组件声明形态：对外契约里的组件级弃用必须能被登记（S6b-2 起）
        const dm = t.match(/export[ \t]+(?:declare[ \t]+)?(?:type|interface|const|let|var|class|enum|function|struct)[ \t]+([A-Za-z_$][\w$]*)/)
          || t.match(/export[ \t]+default[ \t]+(?:class|function)[ \t]+([A-Za-z_$][\w$]*)/);
        symbol = dm ? dm[1] : null;
        break;
      }
      if (!symbol) {
        fail(relPath, tagLine, 'deprecation', '@deprecated 之后找不到可识别的导出声明（export type / interface / const / class / enum / function）：门禁无法把它和 DEPRECATIONS.md 对上');
        continue;
      }
      out.push({ symbol: symbol, file: relPath, line: tagLine });
    }
  };
  const walk = (dirAbs, relPath) => {
    for (const name of readdirSync(dirAbs).sort()) {
      const childAbs = join(dirAbs, name);
      const childRel = relPath + '/' + name;
      if (statSync(childAbs).isDirectory()) walk(childAbs, childRel);
      else if (/\.ets$/.test(name)) scanFile(childAbs, childRel);
    }
  };
  // 每个根各自遍历，相对路径按自己的根计算（跨根不混前缀）
  for (const root of KIT_SRC_ROOTS) {
    walk(abs(root), root);
  }
  return out;
}

function parseDeprecations() {
  const text = readText(DEPRECATIONS);
  const lines = text.split(/\r?\n/);
  const heads = [];
  lines.forEach((t, i) => {
    const h = t.match(/^##[ \t]+(.*)$/);
    if (h) heads.push({ title: h[1].trim(), line: i + 1 });
  });
  const target = heads.find((h) => h.title.indexOf('登记') >= 0);
  if (!target) throw new Error(DEPRECATIONS + ' 缺少「登记」小节（形如 ## 2. 已废弃项登记）——它是表格的定位锚');
  let end = lines.length;
  for (const h of heads) if (h.line > target.line) { end = h.line - 1; break; }
  const rows = [];
  const badRows = [];
  let headerSeen = false;
  for (let i = target.line; i < end; i++) {
    const t = lines[i].trim();
    if (!t.startsWith('|')) continue;
    const cells = t.replace(/^\|/, '').replace(/\|$/, '').split('|').map((c) => stripTick(c));
    if (!headerSeen) { headerSeen = true; continue; }
    if (cells.every((c) => /^:?-{2,}:?$/.test(c) || c === '')) continue;
    if (cells.length !== 5) { badRows.push({ line: i + 1, cells: cells.length }); continue; }
    rows.push({
      symbol: cells[0], file: cells[1], planned: cells[2], status: cells[3].toLowerCase(), issue: cells[4],
      line: i + 1
    });
  }
  for (const bad of badRows) {
    fail(DEPRECATIONS, bad.line, 'deprecation', '表格列数应为 5（符号 / 文件 / 计划移除 / 状态 / issue），实际 '
      + bad.cells + ' 列');
  }
  return rows;
}

const srcDeps = collectDeprecations();
const regDeps = parseDeprecations();
const srcBySymbol = new Map();
for (const d of srcDeps) {
  if (srcBySymbol.has(d.symbol)) {
    fail(d.file, d.line, 'deprecation', '同一符号 ' + d.symbol + ' 有多个 @deprecated 标注（先去重再登记）');
    continue;
  }
  srcBySymbol.set(d.symbol, d);
}
const regBySymbol = new Map();
for (const r of regDeps) {
  if (!r.symbol) {
    fail(DEPRECATIONS, r.line, 'deprecation', '登记行的「符号」列为空');
    continue;
  }
  if (regBySymbol.has(r.symbol)) {
    fail(DEPRECATIONS, r.line, 'deprecation', '重复登记：' + r.symbol + '（已在第 ' + regBySymbol.get(r.symbol).line + ' 行）');
    continue;
  }
  regBySymbol.set(r.symbol, r);
}

for (const dep of srcBySymbol.values()) {
  if (!regBySymbol.has(dep.symbol)) {
    fail(dep.file, dep.line, 'deprecation', '新增 @deprecated 未在 ' + DEPRECATIONS + ' 登记：' + dep.symbol
      + '（同一次提交里补一行：符号 / 文件 / 计划移除 / 状态 / issue）');
  }
}

const overdue = [];
for (const row of regBySymbol.values()) {
  const dep = srcBySymbol.get(row.symbol);
  if (!dep) {
    fail(DEPRECATIONS, row.line, 'deprecation', 'stale：登记了 ' + row.symbol
      + '，但源码里已无该 @deprecated（已移除就同一次提交里删掉这一行）');
    continue;
  }
  if (row.file !== dep.file) {
    fail(DEPRECATIONS, row.line, 'deprecation', row.symbol + ' 的位置不一致：登记 ' + row.file
      + '，实际 ' + dep.file + ':' + dep.line);
  }
  if (!STATUSES.includes(row.status)) {
    fail(DEPRECATIONS, row.line, 'deprecation', row.symbol + ' 的状态 ' + JSON.stringify(row.status)
      + ' 不合法（只能是 ' + STATUSES.join(' / ') + '）');
    continue;
  }
  if (!/^#([0-9]+)$/.test(row.issue) && row.issue !== 'TBD') {
    fail(DEPRECATIONS, row.line, 'deprecation', row.symbol + ' 的 issue 列应为 #N 或 TBD，实际 '
      + JSON.stringify(row.issue));
  }
  if (row.planned !== 'TBD' && !semver(row.planned)) {
    fail(DEPRECATIONS, row.line, 'deprecation', row.symbol + ' 的「计划移除」应为 semver 或 TBD，实际 '
      + JSON.stringify(row.planned));
    continue;
  }
  const expired = row.planned !== 'TBD' && current ? cmpSemver(row.planned, current) !== null
    && cmpSemver(row.planned, current) <= 0 : false;
  if (expired && row.status === 'planned') {
    fail(DEPRECATIONS, row.line, 'deprecation', row.symbol + ' 已过期（计划移除 ' + row.planned
      + ' <= 当前 ' + current + '）但状态仍是 planned：要么移除，要么改成 overdue/deferred 并绑裁决 issue');
    continue;
  }
  if (!expired && row.status !== 'planned') {
    fail(DEPRECATIONS, row.line, 'deprecation', row.symbol + ' 的状态与计划版本矛盾：计划移除 ' + row.planned
      + ' 还没到（当前 ' + current + '）却标 ' + row.status);
    continue;
  }
  if (row.status !== 'planned' && row.issue === 'TBD') {
    fail(DEPRECATIONS, row.line, 'deprecation', row.symbol + ' 是 ' + row.status + '，必须绑一个裁决 issue，不能写 TBD');
    continue;
  }
  if (row.status !== 'planned') {
    overdue.push({
      symbol: row.symbol, file: dep.file, line: dep.line, planned: row.planned, status: row.status,
      issue: row.issue
    });
  }
}

for (const row of overdue) {
  warnings.push({
    file: DEPRECATIONS, line: row.line, check: 'deprecation',
    detail: row.status + '：' + row.symbol + '（' + row.file + ':' + row.line + '）计划移除 ' + row.planned
      + ' 已过（当前 ' + current + '），按裁决保留未删，待 ' + row.issue + ' 决策'
  });
}

const strictNewFailures = strict
  ? warnings.map((w) => ({ file: w.file, line: w.line, check: w.check, detail: '(--strict) ' + w.detail }))
  : [];

const detail = {
  ok: failures.length === 0 && strictNewFailures.length === 0,
  strict: strict,
  current: current,
  sources: sources,
  versionDivergences: versionDivergences,
  changelog: { top: changelogTop, released: released, bumpPairs: bumpPairs },
  docsApi: docsApi,
  deprecations: {
    source: srcDeps.length,
    registered: regBySymbol.size,
    overdue: overdue.length,
    entries: Array.from(regBySymbol.values()).map((r) => ({
      symbol: r.symbol, file: r.file, planned: r.planned, status: r.status, issue: r.issue, line: r.line
    }))
  },
  fail: failures.length + strictNewFailures.length,
  warn: warnings.length,
  failures: failures,
  strictFailures: strictNewFailures,
  warnings: warnings,
  hint: failures.length === 0 ? undefined :
    '发布治理五条：shared/version.json 单一真源（version 与 packages 三包版本全等，只 bump 一包即分叉）/ 各版本源'
    + '（' + BUILD_PROFILE + ' 的 HAR_VERSION、' + KIT_PACKAGE + ' 与 ' + HARMONY_PACKAGE + ' 的 version、两个 demo lock）'
    + '必须等于 shared/version.json 登记值 / ' + CHANGELOG + ' 顶部锚 / semver 单调不降 / docs/api 版本标注 / '
    + '@deprecated 与 ' + DEPRECATIONS + ' 逐条对应。红了一般是「改了版本没改全」或「加了废弃项没登记」，照上面逐条改，别放宽判据。'
};

if (wantJson) {
  console.log(JSON.stringify(detail, null, 2));
} else if (detail.ok) {
  console.log('PASS check-release version=' + detail.current + ' sources=' + sources.length
    + ' fail=0 warn=' + detail.warn + ' deprecated=' + detail.deprecations.source
    + ' registered=' + detail.deprecations.registered + ' overdue=' + detail.deprecations.overdue
    + ' (strict=' + strict + ', docsApi=' + detail.docsApi.status + ')');
  for (const w of warnings) console.log('  warn   ' + w.file + (w.line ? ':' + w.line : '') + ' ' + w.detail);
} else {
  console.error('FAIL check-release version=' + detail.current + ' fail=' + detail.fail
    + ' (deprecated=' + detail.deprecations.source + ', registered=' + detail.deprecations.registered + ')');
  for (const row of failures) {
    console.error('  - ' + (row.file || '?') + (row.line ? ':' + row.line : '') + ' [' + row.check + '] ' + row.detail);
  }
  for (const row of strictNewFailures) {
    console.error('  - ' + (row.file || '?') + (row.line ? ':' + row.line : '') + ' [' + row.check + '] ' + row.detail);
  }
  if (detail.hint) console.error('  ' + detail.hint);
}
process.exit(detail.ok ? 0 : 1);
