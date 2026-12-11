#!/usr/bin/env node
/**
 * check-component-purity.mjs —— 第 10 道门禁：组件目录的「纯度」。
 *
 * 为什么需要它：仓规是「组件目录不按风格分支」——组件只读 AppTheme 的语义值，风格差异一律在
 * theme/ 里分发（§2.11 的状态叠法 / 曲线入口就是这一条的落点）。这条约定此前只写在 spec 里，
 * 没有脚本、没有 CI，靠人眼守；样式判断一旦漏进组件，两套风格的差异就会散到 36 个文件里，
 * 再想靠 token 层收口就得回滚组件。本门禁把它变成可机械判定的一条。
 *
 * 判定口径（逐行文本匹配，命中的行连同行号一起报）：
 *   style-id          /harmony-next/        组件不得出现风格 id
 *   style-getter      /AppTheme\.style\b/   不得读当前风格（风格判断只能在 theme/）
 *   style-id-prop     /styleId/             不得读风格 / 色板 id
 *   curves            /curves\./            曲线一律走 AppTheme.easing(name)，不直连 curves
 *   font-family       /fontFamily\(/        字族字段当前恒空串，组件不调用 fontFamily
 *   immersive-style   /ImmersiveStyle\./    材质档位只在 AppMaterial 门面里取
 *   ui-material       /uiMaterial/          不得直连 uiMaterial，走 AppMaterial 门面（#49）
 *   overlay-mode      /overlayMode/         叠法判断在 theme，组件只说档位
 *   style-call        /style\(\)/            不得出现 style() 分支判断
 *
 * ── 第二维（#133，同一道门禁扩维、不新增脚本）：鸿蒙包 packages/harmony/ 禁自绘（ADR 0010 §6）──
 * 只扫 packages/harmony/kit-harmony/src/main/ets/ 下的 *.ets，先剥注释与字符串字面量再判（行号与原文对齐）：
 *   draw-primitive    /\b(Canvas|Path|Shape|Circle|Ellipse|Rect|Polyline|Polygon)\s*\(/
 *   overlay           /\.overlay\s*\(/           .overlay(builder) 自绘状态层 / 焦点环 / 指示条
 *   content-modifier  /\.contentModifier\s*\(/   换内容树
 *   draw-modifier     /\.drawModifier\s*\(/     自定义绘制
 * 白名单：SymbolGlyph / Row / Column / Stack / Flex / List / Tabs 等官方容器的正常使用**不拦**。
 * 盲区（静态判不出来 → 只 WARN @Builder 数量并登记为不可自动化项）：用 Row / Column / Stack 拼装
 * 仿造控件，在语法上与「官方容器 + 样式属性」同形，只能人审（docs/ci.md 第 10 道）。
 *
 * 白名单：kit/src/main/ets/theme/ 与 kit/src/main/ets/tokens/ 不扫（分发与数值真源本来就该出现这些词）。
 * 说明：`.style(options)`（如 Progress 的 `.style(this.linearStyle())`）是 ArkUI 的属性方法、不是风格分支，
 * 故 style-call 只匹配空参 `style()`（与 spec 的 `grep 'style()'` 判据同口径）。
 *
 * 用法：node scripts/check-component-purity.mjs [--json]；退出码 0=PASS / 1=FAIL。
 */
import { existsSync, readdirSync, readFileSync, statSync } from 'node:fs';
import { dirname, join, relative, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const ROOT = resolve(dirname(fileURLToPath(import.meta.url)), '..');
const KIT_ETS = join(ROOT, 'packages/kit/kit/src/main/ets'); // S6b-4b：两包退化为数据包，扫描面迁唯一实现包
// 第一维扫描根数组化（ADR 0012 决定 9）：唯一实现包 packages/kit 与 md3 同套 9 条规则，判据不变。
const KIT_ROOTS = [KIT_ETS, join(ROOT, 'packages/kit/kit/src/main/ets')];
const LAYERS = ['atoms', 'molecules', 'organisms'];
const SKIP_DIRS = new Set(['build', 'oh_modules', 'node_modules', '.git', '.hvigor']);

const RULES = [
  { id: 'style-id', re: /harmony-next/g, why: '组件不得出现风格 id（风格判断只能在 theme/）' },
  { id: 'style-getter', re: /AppTheme\.style\b/g, why: '不得读当前风格（用 AppTheme 的语义入口）' },
  { id: 'style-id-prop', re: /styleId/g, why: '不得读风格/色板 id' },
  { id: 'curves', re: /curves\./g, why: '曲线一律走 AppTheme.easing(name)，不直连 curves' },
  { id: 'font-family', re: /fontFamily\(/g, why: '字族字段当前恒空串，组件不调用 fontFamily' },
  { id: 'immersive-style', re: /ImmersiveStyle\./g, why: '材质档位只在 AppMaterial 门面里取' },
  { id: 'ui-material', re: /uiMaterial/g, why: '不得直连 uiMaterial，走 AppMaterial 门面' },
  { id: 'overlay-mode', re: /overlayMode/g, why: '叠法判断在 theme，组件只说档位' },
  { id: 'style-call', re: /style\(\)/g, why: '不得出现 style() 分支判断' }
];

function walk(dir, out) {
  for (const name of readdirSync(dir)) {
    if (SKIP_DIRS.has(name)) continue;
    const p = join(dir, name);
    const st = statSync(p);
    if (st.isDirectory()) walk(p, out);
    else if (name.endsWith('.ets')) out.push(p);
  }
  return out;
}

/**
 * 把源码里的注释与字符串字面量替换成空格（保留换行），使行号与原文逐行对齐。
 * 为什么需要：鸿蒙包的禁自绘规则要按「真正的代码」判，注释里写 `Canvas()` 或字符串里出现
 * `.overlay(` 都不算违规；同时不能因为剥注释而错位行号（FAIL 必须点名到 file:line）。
 */
function maskSource(text) {
  let out = '';
  let i = 0;
  const n = text.length;
  let state = 'code';
  while (i < n) {
    const c = text[i];
    const d = text[i + 1];
    if (state === 'code') {
      if (c === '/' && d === '/') { state = 'line'; out += '  '; i += 2; continue; }
      if (c === '/' && d === '*') { state = 'block'; out += '  '; i += 2; continue; }
      if (c === "'") { state = 'single'; out += ' '; i++; continue; }
      if (c === '"') { state = 'double'; out += ' '; i++; continue; }
      if (c === '`') { state = 'template'; out += ' '; i++; continue; }
      out += c;
      i++;
      continue;
    }
    if (state === 'line') {
      if (c === '\n') { state = 'code'; out += '\n'; i++; continue; }
      out += ' ';
      i++;
      continue;
    }
    if (state === 'block') {
      if (c === '*' && d === '/') { state = 'code'; out += '  '; i += 2; continue; }
      out += c === '\n' ? '\n' : ' ';
      i++;
      continue;
    }
    if (c === '\\') {
      out += ' ';
      out += d === '\n' ? '\n' : ' ';
      i += 2;
      continue;
    }
    const close = (state === 'single' && c === "'") || (state === 'double' && c === '"') || (state === 'template' && c === '`');
    if (close) { state = 'code'; out += ' '; i++; continue; }
    out += c === '\n' ? '\n' : ' ';
    i++;
  }
  return out;
}

// ── 第 10 道的第二维：鸿蒙包（harmony/）禁自绘（ADR 0010 §6）──
// 判据只认「额外节点 / 绘制」表达控件状态，不拦「官方节点 + 样式属性」表达容器与排版：
//   - 图形组件绘制：Canvas / Path / Shape / Circle / Ellipse / Rect / Polyline / Polygon 直接调用；
//   - .overlay(builder) 自绘状态层 / 焦点环 / 指示条；
//   - .contentModifier(...) 换内容树（ADR 0009 事实一：它换的是内容树、不是外框，但仍属自绘）；
//   - .drawModifier(...) 自定义绘制。
// 白名单（不拦）：SymbolGlyph / Row / Column / Stack / Flex / List / Tabs 等官方容器的正常使用。
// 盲区（静态判不出来，只 WARN 并登记为不可自动化项，见 docs/ci.md 第 10 道）：
//   用 Row/Column/Stack「拼装仿造控件」在语法上就是官方容器 + 样式属性，与允许的排版写法同形，
//   只能统计 @Builder 数量供人审，不能判红。
// S6b-4b：两包退化为数据包，鸿蒙风格 = token 数值维度（无第二份实现），本维与实现包同树。
const HARMONY_ETS = join(ROOT, 'packages/kit/kit/src/main/ets');
/**
 * 文件级白名单（S6b-5 裁定 #7608424136 (b)(ii)）：被列文件**仅跳过 draw-primitive 一条规则**，
 * overlay / content-modifier / draw-modifier 三条仍判（translate 方案用不到，若实现确需另行裁决）。
 * 只许经裁决增删条目；每项必须写 reason + 裁定链接。当前恰 1 项（MD3 波浪默认形态自绘例外获批）。
 */
const DRAW_PRIMITIVE_WHITELIST = [
  {
    file: 'packages/kit/kit/src/main/ets/organisms/ProgressWave.ets',
    reason: 'MD3 进度条波浪默认形态自绘（用户 2026-12-11 拍板；ADR 0012 追加节登记自绘例外的精确范围）',
    ruling: 'https://github.com/Han-Haocheng/arkui-kit/issues/209#issuecomment-7608424136'
  }
];
const DRAW_WHITELIST_FILES = new Set(DRAW_PRIMITIVE_WHITELIST.map((w) => w.file));

const HARMONY_RULES = [
  {
    id: 'draw-primitive',
    re: /\b(Canvas|Path|Shape|Circle|Ellipse|Rect|Polyline|Polygon)\s*\(/g,
    why: '鸿蒙包禁自绘：不得用 Canvas / Path / Shape / Circle / Rect 等图形组件绘制（ADR 0010 §6）'
  },
  { id: 'overlay', re: /\.overlay\s*\(/g, why: '鸿蒙包禁用 .overlay(builder) 自绘状态层 / 焦点环 / 指示条' },
  { id: 'content-modifier', re: /\.contentModifier\s*\(/g, why: '鸿蒙包禁用 .contentModifier(...) 换内容树' },
  { id: 'draw-modifier', re: /\.drawModifier\s*\(/g, why: '鸿蒙包禁用 .drawModifier(...) 自定义绘制' }
];

/** 扫 harmony/ 下的 .ets：先剥注释与字符串再跑禁自绘规则，同时统计 @Builder 数量（WARN）。 */
function scanHarmony() {
  if (!existsSync(HARMONY_ETS)) {
    return { present: false, scanned: 0, rules: HARMONY_RULES.map((r) => r.id), offenders: [], warnings: [] };
  }
  const files = walk(HARMONY_ETS, []).sort();
  const offenders = [];
  const warnings = [];
  for (const file of files) {
    const text = readFileSync(file, 'utf8');
    const masked = maskSource(text);
    const rawLines = text.split(/\r?\n/);
    const lines = masked.split(/\r?\n/);
    for (let i = 0; i < lines.length; i++) {
      const line = lines[i];
      for (const rule of HARMONY_RULES) {
        rule.re.lastIndex = 0;
        if (!rule.re.test(line)) continue;
        const relFile = relative(ROOT, file).split('\\').join('/');
        if (rule.id === 'draw-primitive' && DRAW_WHITELIST_FILES.has(relFile)) continue;
        offenders.push({
          file: relative(ROOT, file).split('\\').join('/'),
          line: i + 1,
          rule: rule.id,
          why: rule.why,
          text: (rawLines[i] || '').trim()
        });
      }
    }
    const builders = (masked.match(/@Builder\b/g) || []).length;
    if (builders > 0) {
      const rel = relative(ROOT, file).split('\\').join('/');
      warnings.push({ file: rel, builders });
    }
  }
  return {
    present: true,
    scanned: files.length,
    rules: HARMONY_RULES.map((r) => r.id),
    offenders,
    warnings
  };
}

let result;
try {
  const files = [];
  for (const root of KIT_ROOTS) {
    for (const layer of LAYERS) {
      const dir = join(root, layer);
      try {
        readdirSync(dir);
      } catch (err) {
        continue;
      }
      walk(dir, files);
    }
  }
  files.sort();
  const offenders = [];
  for (const file of files) {
    const text = readFileSync(file, 'utf8');
    const lines = text.split(/\r?\n/);
    for (let i = 0; i < lines.length; i++) {
      const line = lines[i];
      for (const rule of RULES) {
        if (!rule.re.test(line)) continue;
        offenders.push({
          file: relative(ROOT, file).split('\\').join('/'),
          line: i + 1,
          rule: rule.id,
          why: rule.why,
          text: line.trim()
        });
      }
    }
  }
  const harmony = scanHarmony();
  result = {
    ok: offenders.length === 0 && harmony.offenders.length === 0,
    scanned: files.length,
    layers: LAYERS,
    rules: RULES.map((r) => r.id),
    offenders,
    harmony: {
      present: harmony.present,
      scanned: harmony.scanned,
      rules: harmony.rules,
      offenders: harmony.offenders,
      warnings: harmony.warnings
    }
  };
  if (!result.ok) {
    result.hint = '组件目录只读 AppTheme 的语义入口：状态层用 AppTheme.stateLayer*，曲线用 AppTheme.easing(name)，'
      + '材质走 AppMaterial，分割线/阴影用 AppTheme.levelDividerWidth / levelShadow / dividerColorIn；'
      + '确需新增例外请写进本脚本的白名单并注明理由，不要放宽匹配。';
  }
  if (result.harmony.warnings.length > 0 && !result.ok) {
    // 只在红时提示，避免 PASS 噪声；完整 WARN 清单在 --json 的 harmony.warnings 里
    result.hint += ' 另：packages/harmony/ 里存在 @Builder（禁自绘的静态盲区，见 docs/ci.md 第 10 道）。';
  }
} catch (error) {
  result = { ok: false, error: String(error && error.message ? error.message : error) };
}

const harmonyBuilderCount = result.harmony
  ? result.harmony.warnings.reduce((sum, w) => sum + w.builders, 0)
  : 0;

if (process.argv.includes('--json')) {
  console.log(JSON.stringify(result, null, 2));
} else if (result.ok) {
  const harmonyNote = result.harmony.present
    ? ' harmony=' + result.harmony.scanned + ' files 0 selfdraw (warn @Builder=' + harmonyBuilderCount + ')'
    : ' harmony=absent';
  console.log('PASS check-component-purity scanned=' + result.scanned + ' layers=[' + result.layers.join(',') + '] rules=' + result.rules.length + harmonyNote);
} else if (result.error) {
  console.error('FAIL check-component-purity: ' + result.error);
} else {
  console.error('FAIL check-component-purity md3_offenders=' + result.offenders.length
    + ' harmony_offenders=' + (result.harmony ? result.harmony.offenders.length : 0));
  for (const o of result.offenders.slice(0, 40)) {
    console.error('  - ' + o.file + ':' + o.line + ' [' + o.rule + '] ' + o.why + ' → ' + o.text);
  }
  if (result.offenders.length > 40) console.error('  … 其余 ' + (result.offenders.length - 40) + ' 处见 --json');
  for (const o of (result.harmony ? result.harmony.offenders : []).slice(0, 40)) {
    console.error('  - ' + o.file + ':' + o.line + ' [' + o.rule + '] ' + o.why + ' → ' + o.text);
  }
  if (result.hint) console.error('  ' + result.hint);
}
process.exit(result.ok ? 0 : 1);
