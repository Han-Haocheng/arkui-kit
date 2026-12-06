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
            violations.push({ file: relFile, line: idx + 1, specifier, reason: "消费方相对路径引用 kit 源码，应改为 from '@arkui-kit/md3'" });
          }
        } else if (site.kind === 'consumer' && specifier.startsWith('@arkui-kit/') && specifier !== '@arkui-kit/md3') {
          violations.push({ file: relFile, line: idx + 1, specifier, reason: "只允许包名入口 @arkui-kit/md3，禁止深路径" });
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