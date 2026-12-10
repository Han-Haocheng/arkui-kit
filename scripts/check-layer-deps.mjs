#!/usr/bin/env node
/**
 * check-layer-deps.mjs —— 层级依赖门禁：分层严格单向，禁止向上依赖 / kit→demo / demo 绕桶。
 *
 * 层序（下标越小越底层，只允许「同层 + 向下」）：
 *
 *   tokens  <  theme  <  atoms  <  molecules  <  organisms        （kit 包内五层）
 *   最上层是 demo（消费方）：只许经桶 @arkui-kit/md3 消费 kit。
 *
 * 规则：
 *   1) 向上依赖一律违规：theme → atoms、atoms → molecules/organisms、molecules → organisms …；
 *   2) kit/** 不得 import demo/**（方向只能是 demo → kit）；
 *   3) demo 引用 kit 只许 `from '@arkui-kit/md3'`：不得相对路径摸 kit 源码，不得 `@arkui-kit/md3/atoms/...` 深路径；
 *   4) 禁用 `export *`：桶必须显式具名导出（与 check-kit-imports.mjs 刻意重叠，双保险）。
 *
 * import 解析骨架（walk / IMPORT_RE / COMMENT_RE / SKIP_DIRS）复用 scripts/check-kit-imports.mjs，
 * 两条门禁对「一行 import/export from」的口径保持一致。已知同款局限：跨多行的 import/export 语句不参与
 * 判定（逐行扫描，与 check-kit-imports.mjs 同口径）。
 *
 * 用法：node scripts/check-layer-deps.mjs [--json]；退出码 0=PASS / 1=FAIL。
 * --json 输出 { ok, scanned, cases, violations: [{ file, line, specifier, from, to, reason }] }。
 */
import { existsSync, readdirSync, readFileSync, statSync } from 'node:fs';
import { dirname, join, relative, resolve, sep } from 'node:path';
import { fileURLToPath } from 'node:url';

const ROOT = resolve(dirname(fileURLToPath(import.meta.url)), '..');
const KIT_ETS = join(ROOT, 'packages/kit/kit/src/main/ets'); // S6b-4b：两包退化为数据包，扫描面迁唯一实现包
// 唯一实现包（ADR 0012 决定 9）：扫描根数组化，md3 与 packages/kit 同套层表与判据。
const KIT_ROOTS = [KIT_ETS, join(ROOT, 'packages/kit/kit/src/main/ets')].filter((p) => existsSync(p));
const KIT_BARREL = join(ROOT, 'packages/md3/kit/Index.ets');
const DEMO_ETS = join(ROOT, 'demo/entry/src/main/ets');

// 层序表：下标越小越底层。kit 包内六层（含 S3 新增的 templates）+ 顶层 demo。
// organisms 保留原职责（功能区块聚合），templates 是它之上的新层（ADR 0012 决定 4）。
const KIT_LAYERS = ['tokens', 'theme', 'atoms', 'molecules', 'organisms', 'templates'];
const DEMO_INDEX = KIT_LAYERS.length;
const BARREL = '@arkui-kit/md3';


/**
 * 消费方允许的裸包名集合 = demo/templates.json 的 installed（单包装配 1 个、双包装配 md3 + harmony）。
 * 为什么不写死 '@arkui-kit/md3'：W3（#192）起 demo 可以两包同装（dual 模板），门面必须同时 import 两包；
 * 「装了哪些包」的单一真源是 templates.json（第 17 道 A 也按它判依赖集），写死在门禁里就是第二处真源。
 * 深路径（@arkui-kit/md3/atoms/...）在任何装配下仍一律禁止。
 */
// S6b-2：装配面改为 core + kit（ADR 0012 单实现），映射表扩两项；判据强度不变。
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

/** 按绝对路径判定所属层；越出 kit/demo 的返回 null（那类问题归 check-kit-imports.mjs）。 */
function siteOf(abs) {
  if (abs === KIT_ETS) return null;
  for (const root of KIT_ROOTS) {
    if (!abs.startsWith(root + sep)) continue;
    const top = abs.slice(root.length + 1).split(sep)[0];
    const idx = KIT_LAYERS.indexOf(top);
    if (idx >= 0) return { kind: 'kit', layer: top, index: idx };
    // 未分层目录按最高 kit 层处理：可向下依赖全部 kit 层。
    return { kind: 'kit', layer: 'kit-root', index: KIT_LAYERS.length - 1 };
  }
  if (abs === DEMO_ETS || abs.startsWith(DEMO_ETS + sep)) {
    return { kind: 'demo', layer: 'demo', index: DEMO_INDEX };
  }
  return null;
}

/** 被扫描文件自身的层：kit 根桶单独一档，可向下依赖所有 kit 层。 */
function scanSiteOf(abs) {
  if (abs === KIT_BARREL) return { kind: 'kit', layer: 'kit-barrel', index: KIT_LAYERS.length - 1 };
  return siteOf(abs);
}

const violations = [];
const sources = [
  ...KIT_ROOTS.flatMap((root) => walk(root, [])),
  ...(existsSync(KIT_BARREL) ? [KIT_BARREL] : []),
  ...walk(DEMO_ETS, [])
];
let scanned = 0;
let cases = 0;

for (const file of sources) {
  const src = scanSiteOf(file);
  if (!src) continue;
  scanned += 1;
  const relFile = relative(ROOT, file).split(sep).join('/');
  const lines = readFileSync(file, 'utf8').split('\n');
  lines.forEach((line, idx) => {
    if (COMMENT_RE.test(line)) return;
    if (EXPORT_STAR_RE.test(line)) {
      violations.push({
        file: relFile,
        line: idx + 1,
        specifier: 'export *',
        from: src.layer,
        to: '*',
        reason: '禁用 export *，桶必须显式具名导出'
      });
    }
    IMPORT_RE.lastIndex = 0;
    let m;
    while ((m = IMPORT_RE.exec(line)) !== null) {
      const specifier = m[1];
      cases += 1;
      const push = (to, reason) => violations.push({ file: relFile, line: idx + 1, specifier, from: src.layer, to, reason });
      if (specifier.startsWith('.')) {
        const tgt = siteOf(resolve(dirname(file), specifier));
        if (!tgt) continue; // 越出 kit/demo：归 check-kit-imports.mjs，不重复报
        if (src.kind === 'kit' && tgt.kind === 'demo') {
          push('demo', 'kit 包内不得 import demo（依赖方向只允许 demo → kit）');
        } else if (src.kind === 'kit' && tgt.kind === 'kit' && tgt.index > src.index) {
          push(tgt.layer, '向上依赖（只允许同层或向下：tokens < theme < atoms < molecules < organisms）');
        } else if (src.kind === 'demo' && tgt.kind === 'kit') {
          push(tgt.layer, 'demo 只许经包名入口消费 kit（' + [...CONSUMER_PACKAGES].join(' / ') + '），不得相对路径引 kit 源码');
        }
      } else if (specifier.startsWith('@arkui-kit/')) {
        if (specifier.indexOf('/', '@arkui-kit/'.length) >= 0) {
          push(specifier, "只允许包名入口，禁止深路径（当前装配允许：" + [...CONSUMER_PACKAGES].join(' / ') + '）');
        } else if (!CONSUMER_PACKAGES.has(specifier)) {
          push(specifier, '消费方 import 了 ' + specifier + '，但 demo/templates.json 的 installed 没登记它（装配面与 import 必须同源）');
        }
      }
    }
  });
}

const ok = violations.length === 0;
if (process.argv.includes('--json')) {
  console.log(JSON.stringify({ ok, scanned, cases, violations }, null, 2));
} else if (ok) {
  console.log('PASS check-layer-deps scanned=' + scanned + ' cases=' + cases + ' violations=0');
} else {
  console.error('FAIL check-layer-deps violations=' + violations.length);
  for (const v of violations) {
    console.error('  ' + v.file + ':' + v.line + " '" + v.specifier + "' (" + v.from + ' → ' + v.to + ') — ' + v.reason);
  }
}
process.exit(ok ? 0 : 1);
