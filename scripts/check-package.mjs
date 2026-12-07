#!/usr/bin/env node
/**
 * check-package.mjs —— 第 16 道门禁：包元数据 × HAR 产物对账（#73）。
 *
 * 为什么需要这道：0.15.0 是破版，而 kit/oh-package.json5 的 main / types / files 与 hvigor 打出来的
 * md3.har 此前**从未对过账**——仓内 demo 走 file:../kit 直接消费源码，HAR 是「顺手产出、没人验证」的东西，
 * 所以「包里到底有什么、声明的入口在不在包里」从来没人查过。破版前暴露这条路径最便宜。
 *
 * 六条判据（离线：不联网、不读 git、不需要 DevEco，只要 build.sh 产出的 .har）：
 *   1) 产物存在：out/har/*.har（回落 kit/build/default/outputs/default/*.har）恰好一个，可解 gzip、条目 > 0。
 *   2) 源清单解析：kit/oh-package.json5 的 main / types 必须指向模块根下真实存在的文件。
 *   3) files 覆盖（兜底判据）：oh-package.json5 的**官方字段表里没有 files**（只有 oh-exports，ohpm 6.1.1.816 起），
 *      HAR 打包裁剪的正规入口是 build-profile.json5 的 buildOption.packingOptions.asset.include/exclude 或
 *      .ohpmignore / .gitignore；所以本仓不声明 files，只按默认忽略项确认 Index.ets 与 src/main/ets 没被漏掉。
 *      若日后真写了 files，本判据只拿它做前缀覆盖兜底，并记一条「非官方字段」warn。
 *   4) 包内清单：HAR 里的 package/oh-package.json5 必须存在，且它的 main / types（有哪个查哪个）
 *      在包内真实存在；两个都没有 = 消费者拿不到入口，FAIL。
 *   5) 入口形态对账：源清单声明的入口（Index.ets）要么原样在包里（源码 HAR），要么是 byteCodeHAR /
 *      混淆形态——后者必须有同名 .d.ets 与 ets/modules.abc。**字节码 HAR 是官方默认形态**（5.0.3.800 起，见
 *      ide-hvigor-build-har「字节码HAR」），源码剥离属预期，故只记 note 不记 warn；缺 .d.ets / modules.abc 仍 FAIL。
 *   6) 入口可达性：入口文件里每个相对 import 目标必须在包内存在，styles.index.json 列出的每个 token
 *      文件也必须在包里——「包里少文件」当面红，不在脚本里绕过。
 *
 * 只在本地 build.sh 里跑：判定对象是 hvigor 产物，GitHub-hosted runner 没有 SDK / hvigor；
 * CI 的 step 16 只做「脚本存在」守卫并显式打印 SKIP（不伪造通过），口径见 docs/ci.md。
 *
 * 能力边界（本门禁不管）：包能不能被真消费（那要真跑 ohpm install + 编译）、byteCodeHAR 的 ABI 兼容性、
 * 版本号对不对（第 14 道）、能不能发 ohpm（不真发布，TBD-7 仍未决策）、包体大小与混淆效果。
 *
 * 用法：node scripts/check-package.mjs [--json] [--har <path>]
 * 输出：PASS check-package har=out/har/md3.har mode=bytecode entries=45 files=default fail=0 warn=1
 * 退出码：0 = PASS / 1 = FAIL。
 */
import { existsSync, readFileSync, readdirSync, statSync } from 'node:fs';
import { dirname, join, posix, resolve } from 'node:path';
import { gunzipSync } from 'node:zlib';
import { fileURLToPath } from 'node:url';

const ROOT = resolve(dirname(fileURLToPath(import.meta.url)), '..');

// 包种类（S6a 裁定）：style = 风格包（md3），facade = 门面契约包（core）。
// 判据按种类取值：style 走 token 清单与条目覆盖，facade 走源码清单与入口可达性，不要求 styles.index.json。
// 种类由 --har 的路径或包内清单 name 反查，查不出的按 style 处理（保持历史行为）。
const STYLE_ROOT = 'packages/md3/kit';
const FACADE_ROOT = 'packages/core/kit-core';
const TOKEN_SOURCE_PREFIX = STYLE_ROOT + '/src/main/ets/tokens/styles/';
let KIT_ROOT = STYLE_ROOT;
let KIT_PACKAGE = STYLE_ROOT + '/oh-package.json5';
const HAR_DIRS = ['out/har', 'kit/build/default/outputs/default'];
const REQUIRED_COVERAGE = ['Index.ets', 'src/main/ets'];
const DEFAULT_EXCLUDES = ['build', 'oh_modules', 'node_modules', '.git', '.hvigor', '.dsh-ops', 'out'];
const STYLES_INDEX = 'ets/tokens/styles.index.json';

const wantJson = process.argv.includes('--json');
const failures = [];
const warnings = [];
const notes = [];
let depsChecked = 0;
let stylesChecked = 0;

const abs = (p) => (p.charAt(0) === '/' ? p : join(ROOT, p));
const fail = (check, file, detail) => failures.push({ check, file, detail });
const warn = (check, file, detail) => warnings.push({ check, file, detail });

/** 近似 JSON5：去注释 + 去尾逗号后走 JSON.parse（仓内 json5 只用这两种扩展）。 */
function parseJson5(text, label) {
  let out = '';
  let quote = '';
  for (let i = 0; i < text.length; i++) {
    const c = text.charAt(i);
    if (quote) {
      out += c;
      if (c === '\\') { out += text.charAt(++i); continue; }
      if (c === quote) quote = '';
      continue;
    }
    if (c === '"' || c === "'") { quote = c; out += c; continue; }
    if (c === '/' && text.charAt(i + 1) === '/') {
      while (i < text.length && text.charAt(i) !== '\n') i++;
      out += '\n';
      continue;
    }
    if (c === '/' && text.charAt(i + 1) === '*') {
      i += 2;
      while (i < text.length && !(text.charAt(i) === '*' && text.charAt(i + 1) === '/')) i++;
      i++;
      continue;
    }
    out += c;
  }
  out = out.replace(/,\s*([}\]])/g, '$1');
  try {
    return JSON.parse(out);
  } catch (e) {
    throw new Error(label + ' 不可解析：' + e.message);
  }
}

/** 解 gzip + 极简 tar，返回 entries[] 与 read(path)（只认 ustar/pax 常规头，容忍 GNU 长文件名）。 */
function readHar(file) {
  const buf = gunzipSync(readFileSync(file));
  const map = new Map();
  const order = [];
  const cstr = (start, len) => {
    let s = '';
    for (let i = start; i < start + len && i < buf.length; i++) {
      if (buf[i] === 0) break;
      s += String.fromCharCode(buf[i]);
    }
    return s;
  };
  let off = 0;
  let longName = '';
  while (off + 512 <= buf.length) {
    const name = cstr(off, 100);
    const prefix = cstr(off + 345, 155);
    if (!name && !prefix) break;
    const size = parseInt(cstr(off + 124, 12).trim() || '0', 8) || 0;
    const flag = cstr(off + 156, 1);
    let path = longName || (prefix ? prefix.replace(/\/+$/, '') + '/' + name : name);
    if (longName) longName = '';
    if (flag === 'L') {
      longName = buf.slice(off + 512, off + 512 + size).toString('utf8').replace(/\0+$/, '');
    } else if (flag === '' || flag === '0' || flag === '7') {
      map.set(path, { start: off + 512, size });
      order.push(path);
    }
    off += 512 + Math.ceil(size / 512) * 512;
  }
  return {
    entries: order,
    has: (p) => map.has(p),
    read: (p) => {
      const row = map.get(p);
      return row ? buf.slice(row.start, row.start + row.size).toString('utf8') : '';
    }
  };
}

/** './x' 之类相对说明符 → 包内路径（不带扩展名）。 */
function resolveSpec(fromEntry, spec) {
  const dir = posix.dirname(fromEntry);
  return posix.normalize(posix.join(dir, spec)).replace(/^\.\//, '');
}

// ------------------------------------------------------------ 1) 产物定位
const harArgIndex = process.argv.indexOf('--har');
let harPath = harArgIndex > 0 ? process.argv[harArgIndex + 1] : null;
if (!harPath) {
  for (const dir of HAR_DIRS) {
    if (!existsSync(abs(dir))) continue;
    const found = readdirSync(abs(dir)).filter((f) => f.endsWith('.har')).sort();
    if (found.length >= 1) {
      if (found.length > 1) {
        fail('artifact', dir, '期望恰好 1 个 .har，实际 ' + found.length + ' 个（' + found.join(', ') + '）：先清掉旧产物再构建');
      }
      harPath = posix.join(dir, found[0]);
      break;
    }
  }
}

let har = { entries: [], has: () => false, read: () => '' };
const pkg = new Set();
let pkgPath = (p) => 'package/' + p;

if (!harPath || !existsSync(abs(harPath))) {
  fail('artifact', 'out/har', '找不到 HAR 产物：先跑 bash scripts/build.sh（本门禁判定对象是 hvigor 产出物，不自己构建）');
} else if (statSync(abs(harPath)).size === 0) {
  fail('artifact', harPath, 'HAR 是 0 字节');
} else {
  try {
    har = readHar(abs(harPath));
    for (const p of har.entries) if (p.indexOf('package/') === 0) pkg.add(p.slice(8));
    if (har.entries.length === 0) fail('artifact', harPath, 'tar 条目为 0：不是有效的 ohpm HAR（gzip + tar，根目录 package/）');
    else if (pkg.size === 0) fail('artifact', harPath, '包内没有 package/ 根：hvigor 产物形态变了？');
  } catch (e) {
    fail('artifact', harPath, '解压失败（不是 gzip/tar）：' + e.message);
  }
}

// ------------------------------------------------------------ 包种类
/** 包内清单的 name（解析失败返回空串）。 */
function innerPkgName() {
  if (!pkg.has('oh-package.json5')) return '';
  try {
    const parsed = parseJson5(har.read(pkgPath('oh-package.json5')), 'package/oh-package.json5');
    return typeof parsed.name === 'string' ? parsed.name : '';
  } catch (err) {
    return '';
  }
}
function resolveKind() {
  const name = innerPkgName();
  if (name === '@arkui-kit/core') return 'facade';
  if (name === '@arkui-kit/md3') return 'style';
  const p = (harPath || '').split('\\').join('/');
  if (p.indexOf('/packages/core/') >= 0) return 'facade';
  if (p.indexOf('/packages/md3/') >= 0) return 'style';
  return 'style';
}
const kind = resolveKind();
if (kind === 'facade') {
  KIT_ROOT = FACADE_ROOT;
  KIT_PACKAGE = FACADE_ROOT + '/oh-package.json5';
}

// ------------------------------------------------------------ 2/3) 源清单
let srcManifest = null;
if (!existsSync(abs(KIT_PACKAGE))) {
  fail('manifest', KIT_PACKAGE, '缺少包清单');
} else {
  try {
    srcManifest = parseJson5(readFileSync(abs(KIT_PACKAGE), 'utf8'), KIT_PACKAGE);
  } catch (e) {
    fail('manifest', KIT_PACKAGE, e.message);
  }
}

if (srcManifest) {
  for (const key of ['main', 'types']) {
    const declared = srcManifest[key];
    if (declared == null) {
      if (key === 'main') fail('manifest', KIT_PACKAGE, '未声明 main：消费者无法解析入口');
      else notes.push('源清单未声明 types（hvigor 会在包内清单补 types，见判据 4）');
      continue;
    }
    if (typeof declared !== 'string' || !declared.trim()) {
      fail('manifest', KIT_PACKAGE, key + ' 必须是字符串，实际 ' + JSON.stringify(declared));
      continue;
    }
    const target = KIT_ROOT + '/' + declared.replace(/^\.\//, '');
    if (!existsSync(abs(target))) {
      fail('entry', KIT_PACKAGE, key + ' = "' + declared + '" 指向的文件不存在（应为 ' + target + '）');
    }
  }

  const files = srcManifest.files;
  if (files == null) {
    notes.push('源清单未声明 files（官方字段表无此字段）→ 只确认默认忽略项没漏掉 Index.ets / src/main/ets');
    for (const need of REQUIRED_COVERAGE) {
      const top = need.split('/')[0];
      if (DEFAULT_EXCLUDES.indexOf(top) >= 0) {
        fail('files', KIT_PACKAGE, need + ' 落在默认忽略目录 ' + top + ' 里：默认打包会漏掉它');
      }
    }
  } else if (!Array.isArray(files) || files.length === 0) {
    fail('files', KIT_PACKAGE, 'files 必须是非空数组，实际 ' + JSON.stringify(files));
  } else {
    const norm = files.map((f) => String(f).replace(/^\.\//, '').replace(/\/+$/, ''));
    warn('files', KIT_PACKAGE, 'oh-package.json5 官方字段表没有 files：ohpm 不认这个字段，HAR 打包裁剪走 build-profile.json5 的 buildOption.packingOptions.asset 或 .ohpmignore；本门禁只拿它当前缀覆盖兜底');
    const globs = norm.filter((f) => f.indexOf('*') >= 0);
    if (globs.length) warn('files', KIT_PACKAGE, 'files 含 glob（' + globs.join(', ') + '）：本门禁只认前缀覆盖，已跳过');
    for (const need of REQUIRED_COVERAGE) {
      const covered = norm.some((f) => f.indexOf('*') < 0 && (f === need || need.indexOf(f + '/') === 0));
      if (!covered) fail('files', KIT_PACKAGE, 'files 未覆盖 ' + need + '（当前 [' + norm.join(', ') + ']）');
    }
  }
}

// ------------------------------------------------------------ 4/5) 包内清单与入口形态
let inner = null;
if (pkg.size) {
  if (!pkg.has('oh-package.json5')) {
    fail('inner-manifest', harPath, '包内没有 package/oh-package.json5');
  } else {
    try {
      inner = parseJson5(har.read(pkgPath('oh-package.json5')), 'package/oh-package.json5');
    } catch (e) {
      fail('inner-manifest', harPath, e.message);
    }
  }
}

if (inner) {
  const declaredKeys = ['main', 'types'].filter((k) => typeof inner[k] === 'string' && inner[k].trim());
  if (declaredKeys.length === 0) {
    fail('inner-manifest', harPath, '包内清单既没有 main 也没有 types：消费者拿不到入口');
  }
  for (const key of declaredKeys) {
    const target = inner[key].replace(/^\.\//, '');
    if (!pkg.has(target)) {
      fail('inner-manifest', harPath, '包内清单的 ' + key + ' = "' + inner[key] + '" 在包内不存在');
    }
  }
}

const declaredMain = srcManifest && typeof srcManifest.main === 'string'
  ? srcManifest.main.replace(/^\.\//, '')
  : null;
let mode = 'unknown';
if (declaredMain && pkg.size) {
  const byteCode = Boolean(
    (inner && inner.metadata && inner.metadata.byteCodeHar) || (inner && inner.artifactType === 'obfuscation')
  );
  const dEts = declaredMain.replace(/\.[^./]+$/, '') + '.d.ets';
  if (pkg.has(declaredMain)) {
    mode = 'source';
    if (!pkg.has(dEts)) notes.push('包内只有 ' + declaredMain + '、无 ' + dEts + '（源码 HAR 形态，声明文件可选）');
  } else if (byteCode && pkg.has(dEts)) {
    mode = 'bytecode';
    // 官方形态，不是缺陷（#80）：字节码 HAR 默认剥离源码、由同名 .d.ets 承担对外声明；
    // 源清单 main 的「必选」要求只作用于源码模块（ide-oh-package-json5 模块级字段说明），
    // 包内清单由 hvigor 生成为 types: <entry>.d.ets（#73 实测），两者按官方口径各自自洽。
    notes.push('包内无 ' + declaredMain + '（字节码 HAR 官方形态，源码已剥离），以 ' + dEts + ' 作为对外声明；'
      + '源清单 main 指源码入口，两者自洽（#80 取证，见 kit/oh-package.json5 注释）');
    if (!pkg.has('ets/modules.abc')) fail('entry', harPath, 'byteCodeHAR 缺 ets/modules.abc：消费者没有可执行字节码');
  } else if (byteCode) {
    fail('entry', harPath, '包内既无 ' + declaredMain + ' 也无 ' + dEts + '：声明的入口在包里完全不存在');
  } else {
    fail('entry', harPath, '包内缺源清单声明的入口 ' + declaredMain
      + '（artifactType=' + (inner && inner.artifactType) + '）');
  }
}

// ------------------------------------------------------------ 6) 入口可达性
if (pkg.size && (mode === 'bytecode' || mode === 'source')) {
  const entryFile = mode === 'bytecode'
    ? (declaredMain || 'Index.ets').replace(/\.[^./]+$/, '') + '.d.ets'
    : declaredMain;
  const entryText = pkg.has(entryFile) ? har.read(pkgPath(entryFile)) : '';
  const specs = [];
  const re = /(?:from|import)\s*\(?\s*['"](\.[^'"]+)['"]/g;
  let m;
  while ((m = re.exec(entryText)) !== null) specs.push(m[1]);
  const uniqSpecs = Array.from(new Set(specs));
  depsChecked = uniqSpecs.length;
  for (const spec of uniqSpecs) {
    const target = resolveSpec(entryFile, spec);
    const hit = pkg.has(target + '.d.ets') || pkg.has(target + '.ets') || pkg.has(target + '/index.ets');
    if (!hit) fail('reachability', harPath, entryFile + ' 引用的 ' + spec + ' 在包内缺失（应为 ' + target + '.d.ets）');
  }

  if (kind === 'facade') {
    // 门面契约包不含 token 清单：带了就是打包串了（M1 变异点）。
    if (pkg.has(STYLES_INDEX)) {
      fail('tokens', harPath, 'facade 包不应含 ' + STYLES_INDEX + '（门面契约包不含 token 清单）');
    }
  } else if (pkg.has(STYLES_INDEX)) {
    try {
      const index = JSON.parse(har.read(pkgPath(STYLES_INDEX)));
      const sources = (index && !Array.isArray(index) && index.sources) || {};
      const list = Array.isArray(index) ? index : (index.styles || index.entries || []);
      for (const row of list) {
        const id = typeof row === 'string' ? row : (row && (row.id || row.name));
        if (!id) continue;
        const p = 'ets/tokens/styles/' + id + '.tokens.json';
        stylesChecked++;
        const declared = typeof sources[id] === 'string' ? sources[id] : '';
        if (declared !== '' && declared.indexOf(TOKEN_SOURCE_PREFIX) !== 0) {
          // 真源在模块外（拆分后 harmony-next 的数值真源在 shared/theme/harmony/）：不随包发布。
          // 包里若仍带副本 = 旧文件没删干净或缓存串了，报错口径与「缺文件」分开。
          if (pkg.has(p)) fail('tokens', harPath, id + ' 的真源在 ' + declared + '（模块外、不随包发布），但包里仍有副本 ' + p);
          else notes.push(id + ' 的 token 真源在 ' + declared + '（模块外，不随包发布）');
          continue;
        }
        if (!pkg.has(p)) fail('tokens', harPath, STYLES_INDEX + ' 列出的风格 ' + id + ' 缺 ' + p);
      }
    } catch (e) {
      fail('tokens', harPath, STYLES_INDEX + ' 不可解析：' + e.message);
    }
  } else if (kind === 'style' && existsSync(abs(STYLE_ROOT + '/src/main/' + STYLES_INDEX))) {
    fail('tokens', harPath, '源码有 ' + STYLES_INDEX + '、包里没有：运行时取不到风格清单');
  }
}

  if (pkg.has('src/main/module.json')) {
    try {
      const mod = JSON.parse(har.read(pkgPath('src/main/module.json')));
      const app = (mod && mod.app) || {};
      const type = mod && mod.module && mod.module.type;
      if (type !== 'har') fail('inner-manifest', harPath, 'module.json 的 module.type 应为 har，实际 ' + type);
      if (app.debug || app.buildMode === 'debug') {
        warn('publish', harPath, '演练产物是 debug 构建（module.json debug=' + Boolean(app.debug)
          + ' buildMode=' + app.buildMode + '）：官方缺省构建 HAR 就是 debug（hvigorw -p buildMode 缺省值），'
          + '真发布要 BUILD_MODE=release bash scripts/build.sh（等价 -p buildMode=release）；本门禁不判发布资格');
      }
    } catch (e) {
      fail('inner-manifest', harPath, 'package/src/main/module.json 不可解析：' + e.message);
    }
  }

// ------------------------------------------------------------ 输出
const ok = failures.length === 0;
const detail = {
  ok,
  kind,
  har: harPath,
  mode,
  entries: har.entries.length,
  files: srcManifest ? (Array.isArray(srcManifest.files) ? srcManifest.files.length : 'default') : 'missing',
  sourceMain: srcManifest ? srcManifest.main : undefined,
  innerMain: inner ? inner.main : undefined,
  innerTypes: inner ? inner.types : undefined,
  artifactType: inner ? inner.artifactType : undefined,
  deps: depsChecked,
  styles: stylesChecked,
  fail: failures.length,
  warn: warnings.length,
  notes,
  failures,
  warnings,
  hint: failures.length === 0 ? undefined :
    '判据六条：产物存在（先 bash scripts/build.sh）、源清单 main/types 落地（main 必选、指源码入口）、'
    + '包内清单入口存在、入口形态自洽（源码 HAR / byteCodeHAR）、入口 import 与 token 文件都在包里。'
    + '红了先看包内到底缺哪个文件，别放宽判据，也别在脚本里绕过缺文件。'
};

if (wantJson) {
  console.log(JSON.stringify(detail, null, 2));
} else if (ok) {
  console.log('PASS check-package har=' + (harPath || '?') + ' kind=' + kind + ' mode=' + mode + ' entries=' + har.entries.length
    + ' files=' + detail.files + ' deps=' + depsChecked + ' styles=' + stylesChecked
    + ' fail=0 warn=' + warnings.length);
  for (const n of notes) console.log('  note   ' + n);
  for (const w of warnings) console.log('  warn   ' + w.file + ' ' + w.detail);
} else {
  console.error('FAIL check-package har=' + (harPath || '?') + ' mode=' + mode + ' entries=' + har.entries.length
    + ' fail=' + failures.length);
  for (const row of failures) console.error('  - ' + (row.file || '?') + ' [' + row.check + '] ' + row.detail);
  if (detail.hint) console.error('  ' + detail.hint);
}
process.exit(ok ? 0 : 1);
