#!/usr/bin/env node
/**
 * check-kit-imports.mjs —— 防分叉门禁：kit 包内不得越出模块根，消费方不得相对路径引用 kit 源码。
 *
 * 规则：
 *   1) kit/src/main/ets/** 的 import 若解析到 kit/ 之外 → FAIL（HAR 包内会出现越界 `..`）。
 *   2) demo/entry/src/main/ets/** 的 import 若解析到 kit/ 内 → FAIL（应改为 `from '@arkui-kit/md3'`）。
 *   3) 消费方裸包名只允许 `@arkui-kit/md3`，禁止 `@arkui-kit/md3/atoms/...` 这类深路径。
 * 用法：node scripts/check-kit-imports.mjs [--json]；退出码 0=PASS / 1=FAIL。
 */
import { readdirSync, readFileSync, statSync } from 'node:fs';
import { dirname, join, relative, resolve, sep } from 'node:path';
import { fileURLToPath } from 'node:url';

const ROOT = resolve(dirname(fileURLToPath(import.meta.url)), '..');
const KIT = join(ROOT, 'packages/md3/kit');
const SCAN = [
  { dir: join(KIT, 'src/main/ets'), kind: 'kit' },
  { dir: join(ROOT, 'demo/entry/src/main/ets'), kind: 'consumer' },
  { file: join(KIT, 'Index.ets'), kind: 'kit' }
];
const EXPORT_STAR_RE = /(?:^|\s)export\s*\*/;
const EXT = new Set(['.ets', '.ts']);
const SKIP_DIRS = new Set(['build', 'oh_modules', 'node_modules', '.git', '.hvigor']);
const IMPORT_RE = /(?:^|[^\w$])(?:import|export)\s+(?:[^'";]*?\sfrom\s+)?['"]([^'"]+)['"]/g;
const COMMENT_RE = /^\s*(?:\/\/|\*|\/\*)/;

function walk(dir, out) {
  for (const name of readdirSync(dir)) {
    if (SKIP_DIRS.has(name)) continue;
    const p = join(dir, name);
    const st = statSync(p);
    if (st.isDirectory()) walk(p, out);
    else if (EXT.has(name.slice(name.lastIndexOf('.')))) out.push(p);
  }
  return out;
}


/**
 * 消费方允许的裸包名集合 = demo/templates.json 的 installed（单包装配 1 个、双包装配 md3 + harmony）。
 * 为什么不写死 '@arkui-kit/md3'：W3（#192）起 demo 可以两包同装（dual 模板），门面必须同时 import 两包；
 * 「装了哪些包」的单一真源是 templates.json（第 17 道 A 也按它判依赖集），写死在门禁里就是第二处真源。
 * 深路径（@arkui-kit/md3/atoms/...）在任何装配下仍一律禁止。
 */
// S6b-2：demo 装配面改为 core + kit（ADR 0012 单实现），映射表随之扩两项；判据强度不变。
const PKG_OF_TEMPLATE_ID = { md3: '@arkui-kit/md3', harmony: '@arkui-kit/harmony', core: '@arkui-kit/core', kit: '@arkui-kit/kit' };
function installedPackages() {
  const set = new Set();
  try {
    const parsed = JSON.parse(readFileSync(join(ROOT, 'demo/templates.json'), 'utf8'));
    const installed = Array.isArray(parsed.installed) ? parsed.installed : [];
    for (const id of installed) {
      const pkg = PKG_OF_TEMPLATE_ID[id];
      if (pkg !== undefined) set.add(pkg);
    }
  } catch (err) {
    // templates.json 读不到 / 不合形状：回落历史口径（只有 md3），宁可少放行不乱放行。
    set.clear();
  }
  if (set.size === 0) set.add('@arkui-kit/md3');
  return set;
}
const CONSUMER_PACKAGES = installedPackages();

const violations = [];
let scanned = 0;
for (const site of SCAN) {
  const targets = site.file ? [site.file] : walk(site.dir, []);
  for (const file of targets) {
    scanned++;
    const relFile = relative(ROOT, file).split(sep).join('/');
    const lines = readFileSync(file, 'utf8').split('\n');
    lines.forEach((line, idx) => {
      if (COMMENT_RE.test(line)) return;
      if (site.kind === 'kit' && EXPORT_STAR_RE.test(line)) {
        violations.push({ file: relFile, line: idx + 1, specifier: 'export *', reason: 'kit 桶禁用 export *，须显式具名导出' });
      }
      IMPORT_RE.lastIndex = 0;
      let m;
      while ((m = IMPORT_RE.exec(line)) !== null) {
        const specifier = m[1];
        if (specifier.startsWith('.')) {
          const target = resolve(dirname(file), specifier);
          const insideKit = target === KIT || target.startsWith(KIT + sep);
          if (site.kind === 'kit' && !insideKit) {
            violations.push({ file: relFile, line: idx + 1, specifier, reason: 'kit 包内 import 越出模块根（解析到 kit/ 之外）' });
          }
          if (site.kind === 'consumer' && insideKit) {
            violations.push({ file: relFile, line: idx + 1, specifier, reason: '消费方相对路径引用 kit 源码，应改为包名入口（' + [...CONSUMER_PACKAGES].join(' / ') + '）' });
          }
        } else if (site.kind === 'consumer' && specifier.startsWith('@arkui-kit/')) {
          if (specifier.indexOf('/', '@arkui-kit/'.length) >= 0) {
            violations.push({ file: relFile, line: idx + 1, specifier, reason: '只允许包名入口，禁止深路径（当前装配允许：' + [...CONSUMER_PACKAGES].join(' / ') + '）' });
          } else if (!CONSUMER_PACKAGES.has(specifier)) {
            violations.push({ file: relFile, line: idx + 1, specifier, reason: '消费方 import 了 ' + specifier + '，但 demo/templates.json 的 installed 没登记它（装配面与 import 必须同源）' });
          }
        }
      }
    });
  }
}

const ok = violations.length === 0;
if (process.argv.includes('--json')) {
  console.log(JSON.stringify({ ok, scanned, violations }, null, 2));
} else if (ok) {
  console.log('PASS check-kit-imports scanned=' + scanned + ' violations=0');
} else {
  console.error('FAIL check-kit-imports violations=' + violations.length);
  for (const v of violations) console.error('  ' + v.file + ':' + v.line + " '" + v.specifier + "' — " + v.reason);
}
process.exit(ok ? 0 : 1);