#!/usr/bin/env node
/**
 * check-a11y-touch.mjs —— 第 13 道门禁：可点元素的触控热区（>= 48vp）与 accessibilityText 覆盖。
 *
 * 为什么需要它：#33 之后「可点元素热区 >= 48vp」「可点元素要有无障碍标签」一直只靠人记 —— 没有机械检查。
 * 实测 32 个组件里只有 3 个（Switch / NavigationBar / NavigationRail）有 accessibilityText。
 * 本门禁纯 node 扫 packages/kit/kit/src/main/ets/{atoms,molecules,organisms}/*.ets（S6b-4a 已迁实现包根），按四条判据判定：
 *   1. 可点元素的最小触控尺寸 >= 48vp（HarmonyOS 人机交互的 touch target 下限；WCAG 2.5.8 的 24px 是
 *      AA 下限，本仓按平台口径取 48）；
 *   2. 可点元素必须自带 .accessibilityText(...)（或等价语义 .accessibilityDescription(...)）；
 *   3. 可点元素必须**键盘可达**（#89 新增维，kind: 'keyboard'）：链上出现 .focusable(...) 或 .onKeyEvent(...)。
 *      这一维只判「源码有没有把元素放进焦点链」，判不了键位语义与观感——↑↓ / Home / End / Enter / Esc 的
 *      真实移动顺序、焦点环是否看得见只能人测（#89 的人测点），门禁绿不代表手感达标。
 *   4. 可开关 / 可选中 / 可调值的组件必须给出**角色 + 状态**语义（#128 新增维，kind: 'role'）：
 *      文件里要有 .accessibilityRole(...) 与该组件该有的状态调用（开关 / 复选用 accessibilityChecked，
 *      单选 / 页签用 accessibilitySelected，滑块用 accessibilityStateDescription —— **SDK 26.0.0 没有**
 *      accessibilityValue / AccessibilityValue 类型，实测见下文常量处的取证）。
 *      这一维只判「组件文件里声明了角色与状态」，判不了挂在哪一层、读屏实际怎么念、角色是否被原生件覆盖
 *      —— 那些只能人测；门禁绿不代表读屏效果达标。
 *
 * 可点元素的判定规则（与 docs/ci.md 门禁 13 那一行同源，改这里必须同步文档）：
 *   链式修饰里出现 .onClick( / .onTouch( / .onChange( / .onSubmit( 的**那个元素**即一个可点目标。
 *   - 同一元素上的多个处理器（onTouch + onClick）合并成一个目标，多余的处理器记 skipped(merged-handler)；
 *   - 处理器挂在 .hitTestBehavior(HitTestMode.None) 的节点上 —— 点了也不响应（热区不生效），直接 FAIL。
 *
 * 尺寸解析规则（只判源码声明，判不了渲染）：
 *   - 取该元素链上的 .width( / .height( 与 .constraintSize({ minWidth | minHeight })；
 *   - 表达式只认「数字字面量 / kitCarrierSpacing(this.<style>, '<档>', <兜底值>) / 本文件里
 *     private x(): number { return <expr>; } 的单表达式返回」的 + - * / 与括号组合
 *     （S6b-4a 迁根：kit 的间距取值走 token 真源 tokens/CarrierTokens.ets 的 KIT_SPACING_<style> 查表，
 *     例：kitCarrierSpacing(this.kitStyle, 'xxl', 32) + kitCarrierSpacing(this.kitStyle, 'lg', 16) = 48；
 *     旧的 AppTheme.spacing.<档> 形态随旧根一起退场）；
 *   - 同一维度的多个声明取最大值（.height(32) + constraintSize.minHeight 48 => 48 才是下界）；
 *   - '100%' / .layoutWeight(n>0) 记 flex（尺寸由父级或兄弟决定，静态不判）；
 *     既无确定值也无 flex 记 unresolved（由内容或子节点撑开）。
 *   判定：
 *     任一维度算出确定值 < 48            => FAIL(below)       —— 真不达标；
 *     两个维度都没有确定值               => known(unresolved) —— 源码声明层面不可判；
 *     一维算出 >= 48、另一维 flex         => 通过，另一维记 parentDetermined（由父级/兄弟决定，
 *                                           是明确的判定结果，不是「未判」）；
 *     一维算出 >= 48、另一维 unresolved   => 通过，但计入 unjudged（静态不可判，只能人测）。
 *   flex 为什么单列 parentDetermined：'100%' 与 .layoutWeight 的宽度本来就是父级或兄弟给的，
 *   例如 KitButton 的 minWidth 是 `fullWidth ? '100%' : touchMin()`（条件分支含 100%）——
 *   静态只能判到「跟随父级」。把它混在 unjudged 里会让人误读成「门禁没判完」，所以分开计数，
 *   口径见 docs/ci.md 门禁 13。
 *   属性（@Prop/@State 字段）驱动的尺寸不计为确定值 —— 调用方可以传任意值，静态不可判。
 *
 * 已知缺口基线（scripts/a11y-touch-baseline.json，只许缩小的棘轮）：
 *   与第 11 道对比度门禁同源同一套纪律（复用，不另造）：
 *     - 每条 entry 必须绑 consumers[{path,line,usage}] + issue + expiresAt + why；
 *     - stale 转失败（缺口补上了却还挂在基线上 => FAIL，必须同 PR 删条目）；
 *     - expiresAt 过期 / meta.nextReviewBy 过期 => FAIL；
 *     - meta.entriesCeiling 单调不增（条目数不得超上限，缩了要一起下调）；
 *     - 基线腐烂（目标元素或处理器已不存在）=> FAIL；
 *     - 缺陷性质漂移（below <-> unresolved）=> FAIL，重新裁决并更新 why。
 *   条目分四类：
 *     kind: 'size' + reason: 'below'      —— 算出来真不达标（当前：SearchField 输入框 32vp）；
 *     kind: 'size' + reason: 'unresolved' —— 源码声明层面没有确定值（内容撑高 / 下界写在子节点 / 属性驱动）；
 *     kind: 'a11y'                        —— 可点元素没有 accessibilityText；
 *     kind: 'keyboard' + reason: 'missing' —— 可点元素没有 .focusable / .onKeyEvent（#89 的键盘基线）。
 *
 * 能力边界（一律不做，见 docs/decisions/0007-a11y-contrast-gate-scope.md 的 #63 追加节）：
 *   动态字号放大（系统字号 200%）、TalkBack 语义与朗读顺序、色弱模拟、真实渲染热区
 *   （父级裁剪 / 叠层遮挡 / scale 变换 / 拖拽热区）都不可算，只能人测。门禁绿只代表
 *   「源码声明的尺寸与标签齐了」，不代表真实手感达标。
 *
 * 用法：node scripts/check-a11y-touch.mjs [--json] [--strict]
 * 输出：targets=N fail=0 known=K skipped=S unjudged=U parentDetermined=D；失败逐条 path:line target。
 * 退出码：0 = PASS / 1 = FAIL。
 */
import { existsSync, readFileSync, readdirSync } from 'node:fs';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const ROOT = resolve(dirname(fileURLToPath(import.meta.url)), '..');
const KIT = 'packages/kit/kit/src/main/ets';
const LAYERS = ['atoms', 'molecules', 'organisms'];
// 间距数值真源（S6b-4a 迁根）：kit 的生成物 CarrierTokens.ets 里的 KIT_SPACING_<style> 常量表。
// 旧的 theme/AppTheme.ets 已不在 kit 包内（取值改为运行期查表），故本门禁改读 token 真源。
const TOKEN_PATH = join(ROOT, KIT, 'tokens/CarrierTokens.ets');
const BASELINE_PATH = join(ROOT, 'scripts/a11y-touch-baseline.json');

/** 反引号：模板字符串定界符（这里用码点，免得本文件的注释/字符串把外层工具弄坏）。 */
const BT = String.fromCharCode(96);

/** HarmonyOS 人机交互的触控目标下限（vp）。 */
const MIN_TOUCH = 48;
/** 算进「可点目标」的处理器：显式触摸/点击，以及输入类控件的值变更回调。 */
const HANDLERS = ['onClick', 'onTouch', 'onChange', 'onSubmit'];
/** 等价无障碍语义：accessibilityText 或其说明性等价物。链路里出现任一即算覆盖。 */
const A11Y_CALLS = ['accessibilityText', 'accessibilityDescription'];
/** 键盘可达（#89）：链上出现任一即算「键盘能把焦点落到这个可点元素上」。 */
const KEYBOARD_CALLS = ['focusable', 'onKeyEvent'];

/** 角色语义（#128）：组件文件里出现它即算声明了无障碍角色。 */
const ROLE_CALL = 'accessibilityRole';
/** 状态语义（#128）：三种真实 API，按组件种类选一种（SDK 26.0.0 common.d.ts 实测行号）。 */
const STATE_CALLS = {
  checked: 'accessibilityChecked',      // 22260 行，@since 13：boolean，开关 / 复选
  selected: 'accessibilitySelected',    // 22273 行，@since 13：boolean，单选 / 页签选中
  value: 'accessibilityStateDescription' // 22691 行，@since 23：string | Resource，可调值
};
/**
 * 强制集：只有登记在这里的组件才被要求「角色 + 状态」。
 * 为什么是显式表而不是猜：可选中与否是**契约**（有的组件 selected 只是父级驱动的视觉态），
 * 猜不准就会把非开关控件判成缺角色。防漏网见 SELECTION_PROPS / SELECTION_OUT_OF_SCOPE。
 */
const SELECTABLE = [
  { path: KIT + '/atoms/Switch.ets', comp: 'KitSwitch', state: 'checked', why: '开关（开 / 关）' },
  { path: KIT + '/atoms/Checkbox.ets', comp: 'KitCheckbox', state: 'checked', why: '复选（勾 / 未勾）' },
  { path: KIT + '/atoms/Radio.ets', comp: 'KitRadio', state: 'selected', why: '单选（选中 / 未选中）' },
  { path: KIT + '/atoms/Slider.ets', comp: 'KitSlider', state: 'value', why: '可调值（当前值 / 范围）' },
  { path: KIT + '/molecules/Chip.ets', comp: 'KitChip', state: 'checked', why: 'filter chip 可切换' },
  { path: KIT + '/molecules/SegmentedControl.ets', comp: 'KitSegmentedControl', state: 'selected', why: '分段单选' },
  { path: KIT + '/organisms/Tabs.ets', comp: 'KitTabs', state: 'selected', why: '选中页签' }
];
/** 可选中 / 可开关的探针：组件文件里出现这些 @Prop 就算「可能是可选中组件」。 */
const SELECTION_PROPS = /@Prop[^\n]*\b(selected|checked|activeIndex|selectedIndex)\s*:/;
/**
 * 探针命中但**不在**这一轮强制集的组件：必须写明理由（否则门禁会把新加的可选中组件静默放过）。
 * 这些组件的选中态目前都由父级 / 导航框架驱动，角色语义要先定接口口径，故不在 #128 范围。
 */
const SELECTION_OUT_OF_SCOPE = new Map([
  [KIT + '/molecules/ListItem.ets', 'selected 只是行高亮、由父级驱动；角色要先定「导航项 vs 可选中行」口径（#128 范围外）'],
  [KIT + '/organisms/Card.ets', 'selected 是父级驱动的视觉态，卡片本身不是开关控件（#128 范围外）'],
  [KIT + '/organisms/NavigationBar.ets', '底部导航项选中态由导航框架驱动，待导航族统一裁决（#128 范围外）'],
  [KIT + '/organisms/NavigationRail.ets', '同 NavigationBar（#128 范围外）'],
  [KIT + '/organisms/SectionList.ets', 'selected 是父级驱动的视觉态，不是开关控件（#128 范围外）']
]);

const DATE_RE = /^\d{4}-\d{2}-\d{2}$/;
const ISSUE_RE = /^#\d+$/;

function localToday() {
  const d = new Date();
  const two = (v) => String(v).padStart(2, '0');
  return d.getFullYear() + '-' + two(d.getMonth() + 1) + '-' + two(d.getDate());
}
const TODAY = localToday();

function fail(message) {
  throw new Error(message);
}

// ---- 源码掩码：注释与字符串不参与结构判定 ---------------------------------

/**
 * 两次掩码（等长，行号列号都不动）：
 *   code   —— 去掉注释、保留字符串（用来取 100% 这类字面量）；
 *   struct —— 再去掉字符串内容（用来数括号深度与找修饰符，避免字符串里的 // { } 误判）。
 */
/** 掩码一段：只抹掉显式给出的字符，换行必须保留（否则行号会整体漂移）。 */
function blankRange(chars, text, from, to) {
  for (let k = from; k < to; k++) {
    if (text[k] !== '\n') chars[k] = ' ';
  }
}

function maskSource(text) {
  const codeChars = text.split('');
  const structChars = text.split('');
  const n = text.length;
  let i = 0;
  let state = 'code';
  while (i < n) {
    const c = text[i];
    if (state === 'code') {
      if (c === '/' && text[i + 1] === '/') {
        const s = i;
        while (i < n && text[i] !== '\n') i++;
        blankRange(codeChars, text, s, i);
        blankRange(structChars, text, s, i);
        continue;
      }
      if (c === '/' && text[i + 1] === '*') {
        const s = i;
        i += 2;
        while (i < n && !(text[i] === '*' && text[i + 1] === '/')) i++;
        i = Math.min(n, i + 2);
        blankRange(codeChars, text, s, i);
        blankRange(structChars, text, s, i);
        continue;
      }
      if (c === "'" || c === '"' || c === BT) {
        state = c === "'" ? 'sq' : c === '"' ? 'dq' : 'tpl';
        i++;
        continue;
      }
      i++;
      continue;
    }
    const close = state === 'sq' ? "'" : state === 'dq' ? '"' : BT;
    const s = i;
    while (i < n) {
      if (text[i] === '\\') { i += 2; continue; }
      if (text[i] === close) break;
      if (text[i] === '\n') break;
      i++;
    }
    const e = i;
    blankRange(structChars, text, s, e);
    if (i < n && text[i] === close) i++;
    state = 'code';
  }
  return { code: codeChars.join(''), struct: structChars.join('') };
}

// ---- 表达式求值：只认零依赖的确定值 ---------------------------------------

function collectSpacing() {
  const raw = readFileSync(TOKEN_PATH, 'utf8');
  // 每个风格一张表：KIT_SPACING_<STYLE>.set('<step>', <number>)（生成物，勿手改）。
  const re = /KIT_SPACING_([A-Za-z0-9_]+)\.set\('([A-Za-z0-9_]+)',\s*(-?[0-9]+(?:\.[0-9]+)?)\)/g;
  const byStyle = new Map();
  let m;
  while ((m = re.exec(raw))) {
    const style = m[1];
    if (!byStyle.has(style)) byStyle.set(style, new Map());
    byStyle.get(style).set(m[2], Number(m[3]));
  }
  const maps = [...byStyle.values()].filter((x) => x.size > 0);
  if (maps.length === 0) fail('读不到任何 KIT_SPACING_<style> 常量（CarrierTokens.ets 结构变了？）：' + TOKEN_PATH);
  const merged = new Map();
  const conflicts = [];
  for (const key of maps[0].keys()) {
    const values = maps.map((map) => map.get(key));
    if (values.some((v) => v === undefined)) continue;
    if (values.every((v) => v === values[0])) merged.set(key, values[0]);
    else conflicts.push(key);
  }
  return { spacing: merged, conflicts };
}

/** 单文件里的 private x(): number { return <expr>; }：只收单表达式返回，其余记 unresolved。 */
function collectMethods(structText) {
  const map = new Map();
  const re = /private\s+([A-Za-z_$][\w$]*)\s*\(\s*\)\s*:\s*number\s*\{/g;
  let m;
  while ((m = re.exec(structText))) {
    const name = m[1];
    const bodyStart = m.index + m[0].length;
    let depth = 1;
    let i = bodyStart;
    while (i < structText.length && depth > 0) {
      const c = structText[i];
      if (c === '{') depth++;
      else if (c === '}') depth--;
      i++;
    }
    const body = structText.slice(bodyStart, i - 1).trim();
    // 尾分号可选：kit 侧源码风格不写分号（md3 侧写），两种都要能取到同一表达式。
    const rm = /^return\s+([\s\S]+?)\s*;?$/.exec(body);
    if (rm) map.set(name, { expr: rm[1].trim() });
    else map.set(name, { expr: null });
  }
  return map;
}

/** 求值：失败（不可判）返回 null，绝不给猜测值。 */
function evalExpr(expr, ctx) {
  const s = String(expr).replace(/\s+/g, '');
  let pos = 0;
  const bail = () => { throw new Error('unresolved'); };
  function parseExpr() {
    let v = parseTerm();
    while (pos < s.length && (s[pos] === '+' || s[pos] === '-')) {
      const op = s[pos++];
      const r = parseTerm();
      v = op === '+' ? v + r : v - r;
    }
    return v;
  }
  function parseTerm() {
    let v = parseFactor();
    while (pos < s.length && (s[pos] === '*' || s[pos] === '/')) {
      const op = s[pos++];
      const r = parseFactor();
      v = op === '*' ? v * r : v / r;
    }
    return v;
  }
  function parseFactor() {
    if (pos >= s.length) bail();
    const c = s[pos];
    if (c === '(') {
      pos++;
      const v = parseExpr();
      if (s[pos] !== ')') bail();
      pos++;
      return v;
    }
    if (c === '-') { pos++; return -parseFactor(); }
    if (/[0-9]/.test(c)) {
      const m = /^[0-9]+(?:\.[0-9]+)?/.exec(s.slice(pos));
      if (!m) bail();
      pos += m[0].length;
      return parseFloat(m[0]);
    }
    if (s.startsWith('AppTheme.spacing.', pos)) {
      pos += 'AppTheme.spacing.'.length;
      const m = /^[A-Za-z_$][\w$]*/.exec(s.slice(pos));
      if (!m) bail();
      pos += m[0].length;
      const v = ctx.spacing.get(m[0]);
      if (v === undefined) bail();
      return v;
    }
    if (s.startsWith('kitCarrierSpacing(this.', pos)) {
      // S6b-4a 迁根：kit 的尺寸表达式不再用 AppTheme.spacing.<档>，改用 token 真源的运行期查表
      // kitCarrierSpacing(this.kitStyle, '<step>', <fallback>)：命中 token 表取表值，缺项回落 fallback。
      // 两者都能从源码确定才算「确定值」（与旧 AppTheme.spacing 分支同一口径，不放宽）。
      // 接收者字段名不限（kitStyle / tokensStyle 等）：取值只由 <step> 查表决定。
      const m = /^kitCarrierSpacing\(this\.[A-Za-z_$][\w$]*,'([A-Za-z0-9_]+)',(-?[0-9]+(?:\.[0-9]+)?)\)/.exec(s.slice(pos));
      if (!m) bail();
      pos += m[0].length;
      const hit = ctx.spacing.get(m[1]);
      return hit === undefined ? parseFloat(m[2]) : hit;
    }
    if (s.startsWith('this.', pos)) {
      pos += 'this.'.length;
      const m = /^[A-Za-z_$][\w$]*/.exec(s.slice(pos));
      if (!m) bail();
      pos += m[0].length;
      if (s.slice(pos, pos + 2) !== '()') bail();
      pos += 2;
      const fn = ctx.methods.get(m[0]);
      if (!fn || fn.expr === null) bail();
      if (ctx.stack.includes(m[0])) bail();
      ctx.stack.push(m[0]);
      const v = evalExpr(fn.expr, ctx);
      ctx.stack.pop();
      return v;
    }
    return bail();
  }
  try {
    const v = parseExpr();
    if (pos !== s.length || !Number.isFinite(v) || v < 0) return null;
    return Math.round(v * 1000) / 1000;
  } catch {
    return null;
  }
}

// ---- 链式修饰解析 ---------------------------------------------------------

/** 取 .name(args) 的 name 与括号内原文；不是修饰符调用则返回 null。 */
function parseModifier(codeText) {
  const text = codeText.trim();
  if (!text.startsWith('.')) return null;
  const m = /^\.\s*([A-Za-z_$][\w$]*)\s*\(/.exec(text);
  if (!m) return null;
  const open = m[0].length - 1;
  let depth = 0;
  let i = open;
  let inSq = false;
  let inDq = false;
  let inTpl = false;
  for (; i < text.length; i++) {
    const c = text[i];
    if (inSq) { if (c === "'" && text[i - 1] !== '\\') inSq = false; continue; }
    if (inDq) { if (c === '"' && text[i - 1] !== '\\') inDq = false; continue; }
    if (inTpl) { if (c === BT && text[i - 1] !== '\\') inTpl = false; continue; }
    if (c === "'") { inSq = true; continue; }
    if (c === '"') { inDq = true; continue; }
    if (c === BT) { inTpl = true; continue; }
    if (c === '(') depth++;
    else if (c === ')') {
      depth--;
      if (depth === 0) return { name: m[1], args: text.slice(open + 1, i).trim() };
    }
  }
  return { name: m[1], args: text.slice(open + 1).trim() };
}

/** 从 constraintSize({ minWidth: X, minHeight: Y }) 里取两个下界原文。 */
function parseConstraint(args) {
  const out = {};
  for (const key of ['minWidth', 'minHeight']) {
    const re = new RegExp('(^|[,{\\s])' + key + '\\s*:\\s*([^,}]+)');
    const m = re.exec(args);
    if (m) out[key] = m[2].trim();
  }
  return out;
}

// ---- 目标收集 -------------------------------------------------------------

function listComponentFiles() {
  const files = [];
  for (const layer of LAYERS) {
    const dir = join(ROOT, KIT, layer);
    if (!existsSync(dir)) fail('组件目录不存在：' + dir);
    for (const name of readdirSync(dir).sort()) {
      if (name.endsWith('.ets')) files.push({ layer, rel: KIT + '/' + layer + '/' + name, abs: join(dir, name) });
    }
  }
  return files;
}

function analyzeFile(file, spacing) {
  const raw = readFileSync(file.abs, 'utf8');
  const masked = maskSource(raw);
  const codeLines = masked.code.split('\n');
  const structLines = masked.struct.split('\n');
  const n = structLines.length;

  const cum = new Array(n);
  let depth = 0;
  for (let i = 0; i < n; i++) {
    for (const c of structLines[i]) {
      if (c === '(' || c === '{' || c === '[') depth++;
      else if (c === ')' || c === '}' || c === ']') depth--;
    }
    cum[i] = depth;
  }

  const linkStart = (end) => {
    let j = end - 1;
    while (j >= 0 && cum[j] > cum[end]) j--;
    return j + 1;
  };
  const linkEnd = (start) => {
    let j = start + 1;
    while (j < n && cum[j] > cum[start]) j++;
    return Math.max(start, j - 1);
  };
  /** 向上跳过空行/纯注释行（行号在往上找，必须 j--）。 */
  const skipBlankUp = (j) => {
    while (j >= 0 && structLines[j].trim() === '') j--;
    return j;
  };
  /** 向下跳过空行/纯注释行。 */
  const skipBlankDown = (j) => {
    while (j < n && structLines[j].trim() === '') j++;
    return j;
  };

  // S6b-4a 迁根：方法体的取值表达式改从 **code 掩码**（保留字符串）里取——kit 的尺寸表达式用
  // kitCarrierSpacing(this.kitStyle, '<step>', <fallback>) 这种带字符串键的查表调用，
  // struct 掩码会把 'xxl' 抹成空格从而永远判「不可判」。判据强度不变：仍要求解析出确定值。
  const methods = collectMethods(masked.code);
  const ctx = { spacing, methods, stack: [] };

  const targets = [];
  const merged = [];
  const seenHeads = new Map();

  for (let h = 0; h < n; h++) {
    const hm = /^\s*\.\s*(onClick|onTouch|onChange|onSubmit)\s*\(/.exec(structLines[h]);
    if (!hm) continue;

    const links = [];
    let i = h;
    let headIdx = -1;
    for (let guard = 0; guard < 500; guard++) {
      const s = linkStart(i);
      const t = structLines[s].trim();
      if (t.startsWith('.')) {
        links.unshift({ start: s, end: linkEnd(s) });
        if (s === 0) { headIdx = 0; break; }
        const up = skipBlankUp(s - 1);
        if (up < 0) { headIdx = 0; break; }
        i = up;
        continue;
      }
      headIdx = t === '}' ? linkStart(s) : s;
      break;
    }
    if (headIdx < 0) continue;

    let cursor = linkEnd(h) + 1;
    for (let guard = 0; guard < 200; guard++) {
      const j = skipBlankDown(cursor);
      if (j >= n || !structLines[j].trim().startsWith('.')) break;
      links.push({ start: j, end: linkEnd(j) });
      cursor = linkEnd(j) + 1;
    }

    const headLine = structLines[headIdx].trim();
    const headMatch = /^([A-Z][A-Za-z0-9_]*)\s*[<(]/.exec(headLine);
    const head = headMatch ? headMatch[1] : headLine.replace(/\s+/g, ' ').slice(0, 48);
    // key 带 head 行的实参（如 Button(this.cancelLabel)）：同一文件里两个同类元素用同名处理器时
    // 才分得开（Dialog 的取消/确认两个 Button 实测撞 key）。只加区分度，不放宽任何判据。
    const key = file.rel + '#' + headLine.replace(/\s+/g, '') + '/' + hm[1];

    if (seenHeads.has(file.rel + '#' + headIdx)) {
      merged.push({ path: file.rel, line: h + 1, head, handler: hm[1], target: seenHeads.get(file.rel + '#' + headIdx).key });
      continue;
    }

    const chainCode = links.map((l) => codeLines.slice(l.start, l.end + 1).join(' ')).join('\n');
    const chainStruct = links.map((l) => structLines.slice(l.start, l.end + 1).join(' ')).join('\n');

    const dims = {
      width: { definite: [], flex: false, unresolved: false },
      height: { definite: [], flex: false, unresolved: false }
    };
    const a11y = A11Y_CALLS.some((call) => new RegExp('\\.' + call + '\\s*\\(').test(chainStruct));
    // 键盘可达（#89）：在掩掉字符串后的链上找声明，空白归一后再匹配，避免换行/缩进误判。
    const keyboardChain = chainStruct.replace(/\s+/g, ' ');
    const keyboard = KEYBOARD_CALLS.some((call) => keyboardChain.indexOf('.' + call + '(') >= 0);
    let hitNone = false;

    for (const mod of chainCode.split('\n')) {
      const parsed = parseModifier(mod);
      if (!parsed) continue;
      const name = parsed.name;
      const args = parsed.args;
      if (name === 'width' || name === 'height') {
        const dim = dims[name];
        if (/'100%'|"100%"/.test(args)) dim.flex = true;
        else {
          const v = evalExpr(args, ctx);
          if (v === null) dim.unresolved = true;
          else dim.definite.push(v);
        }
      } else if (name === 'constraintSize') {
        const c = parseConstraint(args);
        for (const pair of [['minWidth', 'width'], ['minHeight', 'height']]) {
          const k = pair[0];
          const dimName = pair[1];
          if (!(k in c)) continue;
          const arg = c[k];
          if (/'100%'|"100%"/.test(arg)) dims[dimName].flex = true;
          else {
            const v = evalExpr(arg, ctx);
            if (v === null) dims[dimName].unresolved = true;
            else dims[dimName].definite.push(v);
          }
        }
      } else if (name === 'layoutWeight') {
        const v = evalExpr(args, ctx);
        if (v !== null && v > 0) dims.width.flex = true;
      } else if (name === 'hitTestBehavior' && /HitTestMode\.None/.test(args)) {
        hitNone = true;
      }
    }

    const resolveDim = (dim) => {
      if (dim.definite.length > 0) return { kind: 'value', value: Math.max.apply(null, dim.definite) };
      if (dim.flex) return { kind: 'flex' };
      return { kind: 'unresolved' };
    };

    const target = {
      key,
      path: file.rel,
      layer: file.layer,
      head,
      headLine: headIdx + 1,
      handler: hm[1],
      line: h + 1,
      a11y,
      keyboard,
      hitNone,
      width: resolveDim(dims.width),
      height: resolveDim(dims.height),
      expr: chainCode.replace(/\s+/g, ' ').slice(0, 120)
    };
    seenHeads.set(file.rel + '#' + headIdx, target);
    targets.push(target);
  }
  return { targets, merged };
}

function judgeTarget(target) {
  const defects = [];
  if (target.hitNone) {
    defects.push({
      kind: 'size',
      reason: 'hit-test-none',
      dimension: 'both',
      detail: '处理器挂在 hitTestBehavior(HitTestMode.None) 的节点上：点了不响应，热区不生效'
    });
    return defects;
  }
  const dims = [['width', target.width], ['height', target.height]];
  const below = [];
  for (const pair of dims) {
    if (pair[1].kind === 'value' && pair[1].value < MIN_TOUCH) below.push(pair);
  }
  if (below.length > 0) {
    defects.push({
      kind: 'size',
      reason: 'below',
      dimension: below.map((p) => p[0]).join(','),
      detail: below.map((p) => p[0] + '=' + p[1].value + 'vp < ' + MIN_TOUCH).join(', ')
    });
  } else if (dims.every((p) => p[1].kind !== 'value')) {
    defects.push({
      kind: 'size',
      reason: 'unresolved',
      dimension: dims.map((p) => p[0]).join(','),
      detail: '两个维度都没有确定值（' + dims.map((p) => p[0] + '=' + p[1].kind).join(', ') +
        '）：内容撑开 / 下界写在子节点 / 属性驱动，源码声明层面不可判'
    });
  }
  if (!target.a11y) {
    defects.push({
      kind: 'a11y',
      reason: 'missing',
      dimension: null,
      detail: '可点元素没有 .accessibilityText(...)/.accessibilityDescription(...)：读屏拿不到语义'
    });
  }
  if (!target.keyboard) {
    defects.push({
      kind: 'keyboard',
      reason: 'missing',
      dimension: null,
      detail: '可点元素没有 .focusable(...)/.onKeyEvent(...)：键盘与读屏焦点落不到它上面（#89 键盘基线）'
    });
  }
  return defects;
}

/** 角色维（#128）报错时的锚点：优先指向该文件里 accessibilityText 的行，找不到就是第 1 行。 */
function anchorLine(text, needle) {
  const lines = text.split('\n');
  for (let i = 0; i < lines.length; i++) {
    if (lines[i].indexOf(needle) >= 0) return i + 1;
  }
  return 1;
}

/**
 * 第四维：可开关 / 可选中 / 可调值的组件必须同时有 accessibilityText（既有 a11y 维已判）与角色 + 状态语义。
 * 判定粒度是**组件文件**：Tabs 的选中态挂在页签项（tabBar 里的 Column）上，可点元素却是容器（onChange
 * 所在的 Tabs），按可点元素的链判定会判错；挂在哪个节点、读屏怎么念只能人测，与本门禁既有口径一致。
 */
function judgeRoles(componentFiles, targets) {
  const defects = [];
  const targetsByFile = new Map();
  for (const t of targets) targetsByFile.set(t.path, (targetsByFile.get(t.path) || 0) + 1);
  const registered = new Set(SELECTABLE.map((e) => e.path));

  for (const entry of SELECTABLE) {
    if (!existsSync(join(ROOT, entry.path))) {
      defects.push({
        path: entry.path, line: 1, comp: entry.comp, reason: 'rot',
        detail: 'SELECTABLE 登记了不存在的组件文件：删登记或修路径'
      });
      continue;
    }
    const raw = readFileSync(join(ROOT, entry.path), 'utf8');
    const struct = maskSource(raw).struct;
    const hasRole = new RegExp('\\.' + ROLE_CALL + '\\s*\\(').test(struct);
    const stateCall = STATE_CALLS[entry.state];
    const hasState = new RegExp('\\.' + stateCall + '\\s*\\(').test(struct);
    if (!hasRole) {
      defects.push({
        path: entry.path, line: anchorLine(raw, 'accessibilityText'), comp: entry.comp, reason: 'missing-role',
        detail: entry.why + ' 却没有 .accessibilityRole(...)：读屏不知道它是什么控件'
      });
    }
    if (!hasState) {
      defects.push({
        path: entry.path, line: anchorLine(raw, 'accessibilityText'), comp: entry.comp, reason: 'missing-state',
        detail: entry.why + ' 却没有 .' + stateCall + '(...)：读屏读不出当前是什么状态'
      });
    }
  }

  for (const file of componentFiles) {
    if (registered.has(file.rel)) continue;
    if ((targetsByFile.get(file.rel) || 0) === 0) continue;
    if (SELECTION_OUT_OF_SCOPE.has(file.rel)) continue;
    if (!SELECTION_PROPS.test(readFileSync(file.abs, 'utf8'))) continue;
    defects.push({
      path: file.rel, line: 1, comp: file.rel.split('/').pop().replace('.ets', ''), reason: 'unregistered',
      detail: '声明了可选中 @Prop 且含可点元素，但既不在 SELECTABLE 也不在 SELECTION_OUT_OF_SCOPE：' +
        '补 .accessibilityRole(...) + 状态调用并登记进 SELECTABLE，或写明为什么不算可选中组件'
    });
  }
  return defects;
}

// ---- 基线 -----------------------------------------------------------------

function parseDate(value, where) {
  if (typeof value !== 'string' || !DATE_RE.test(value)) fail(where + ' 必须是 YYYY-MM-DD：' + JSON.stringify(value));
  const d = new Date(value + 'T00:00:00');
  if (Number.isNaN(d.getTime())) fail(where + ' 不是合法日期：' + value);
  return value;
}

const lineCache = new Map();
function fileLines(relPath) {
  if (!lineCache.has(relPath)) {
    lineCache.set(relPath, readFileSync(join(ROOT, relPath), 'utf8').split('\n'));
  }
  return lineCache.get(relPath);
}

function validateConsumers(list, where) {
  if (list === undefined) fail(where + ' 缺 consumers 字段：每条基线条目都必须显式登记消费点');
  if (!Array.isArray(list)) fail(where + ' 的 consumers 不是数组');
  if (list.length === 0) fail(where + ' 的 consumers 为空：缺口必须有真实消费点（可点元素自己）');
  for (let i = 0; i < list.length; i++) {
    const c = list[i];
    const at = where + ' consumers[' + i + ']';
    if (!c || typeof c !== 'object') fail(at + ' 不是对象');
    if (typeof c.path !== 'string' || c.path.length === 0) fail(at + ' 缺 path');
    if (!Number.isInteger(c.line) || c.line < 1) fail(at + ' 的 line 必须是 >=1 的整数');
    if (typeof c.usage !== 'string' || c.usage.length === 0) fail(at + ' 缺 usage（一句话说清这一行渲染了什么）');
    if (!existsSync(join(ROOT, c.path))) fail(at + ' 路径不存在：' + c.path);
    const lines = fileLines(c.path);
    if (c.line > lines.length) fail(at + ' 行号越界：' + c.path + ':' + c.line + '（文件只有 ' + lines.length + ' 行）');
  }
}

function loadBaseline() {
  if (!existsSync(BASELINE_PATH)) return { entries: [], meta: null, note: undefined };
  const raw = JSON.parse(readFileSync(BASELINE_PATH, 'utf8'));
  const entries = Array.isArray(raw.entries) ? raw.entries : [];
  const meta = raw.meta;
  if (!meta || typeof meta !== 'object') {
    fail('基线缺 meta 段：需要 entriesCeiling / lastReviewed / reviewCadence / nextReviewBy');
  }
  if (!Number.isInteger(meta.entriesCeiling) || meta.entriesCeiling < 0) {
    fail('基线 meta.entriesCeiling 必须是 >=0 的整数（单调不增的上限）');
  }
  if (entries.length > meta.entriesCeiling) {
    fail('基线条目数 ' + entries.length + ' 超过 meta.entriesCeiling=' + meta.entriesCeiling +
      '：棘轮只许缩小，要新增已知缺口先裁决并显式上调上限（review 会看到）');
  }
  parseDate(meta.lastReviewed, '基线 meta.lastReviewed');
  if (typeof meta.reviewCadence !== 'string' || meta.reviewCadence.length === 0) {
    fail('基线 meta.reviewCadence 必填（季度复审节奏要与 docs/ci.md §3 一致）');
  }
  const nextReviewBy = parseDate(meta.nextReviewBy, '基线 meta.nextReviewBy');
  if (nextReviewBy < TODAY) {
    fail('基线 meta.nextReviewBy=' + nextReviewBy + ' 已过期（今天 ' + TODAY +
      '）：按季度复审节奏重新裁决，更新记录与每条 expiresAt');
  }
  for (let i = 0; i < entries.length; i++) {
    const entry = entries[i];
    const at = '基线条目[' + i + ']';
    if (!entry || typeof entry !== 'object') fail(at + ' 不是对象');
    if (entry.kind !== 'size' && entry.kind !== 'a11y' && entry.kind !== 'keyboard' && entry.kind !== 'role') {
      fail(at + ' 的 kind 只能是 size / a11y / keyboard / role');
    }
    if (entry.kind === 'keyboard' && entry.reason !== 'missing') {
      fail(at + ' 的键盘条目 reason 只能是 missing（可点元素缺 .focusable / .onKeyEvent）');
    }
    if (entry.kind === 'role' &&
      entry.reason !== 'missing-role' && entry.reason !== 'missing-state' && entry.reason !== 'unregistered') {
      fail(at + ' 的角色条目 reason 只能是 missing-role / missing-state / unregistered');
    }
    if (typeof entry.path !== 'string' || !entry.path.startsWith(KIT + '/')) fail(at + ' 的 path 必须指向组件源码');
    if (!existsSync(join(ROOT, entry.path))) fail(at + ' 的 path 不存在：' + entry.path);
    if (typeof entry.target !== 'string' || entry.target.length === 0) fail(at + ' 缺 target（形如 Row/onClick）');
    if (entry.kind === 'size') {
      if (entry.reason !== 'below' && entry.reason !== 'unresolved' && entry.reason !== 'hit-test-none') {
        fail(at + ' 的 reason 只能是 below / unresolved / hit-test-none');
      }
      if (typeof entry.dimension !== 'string' || entry.dimension.length === 0) fail(at + ' 缺 dimension');
    }
    if (!ISSUE_RE.test(String(entry.issue || ''))) fail(at + ' 缺 issue（形如 #63）');
    if (typeof entry.why !== 'string' || entry.why.length === 0) fail(at + ' 缺 why（写清为什么不修）');
    const expiresAt = parseDate(entry.expiresAt, at + '.expiresAt');
    if (expiresAt < TODAY) {
      fail(at + '（' + entry.path + ' ' + entry.target + '）的 expiresAt=' + expiresAt +
        ' 已过期（今天 ' + TODAY + '）：到期必须重新裁决 —— 要么修掉删条目，要么续期并写理由');
    }
    validateConsumers(entry.consumers, at);
  }
  return { entries, meta, note: raw.note };
}

// ---- 主流程 ---------------------------------------------------------------

const strict = process.argv.includes('--strict');
let result;
try {
  const themeInfo = collectSpacing();
  const spacing = themeInfo.spacing;
  const conflicts = themeInfo.conflicts;
  const baseline = loadBaseline();
  if (conflicts.length > 0) {
    console.error('note: 两套风格的 spacing 档位不一致，下列档位不当作确定值：' + conflicts.join(', '));
  }

  const files = listComponentFiles();
  if (files.length === 0) fail('扫不到组件源码（kit/src/main/ets/{atoms,molecules,organisms}/*.ets）');

  const targets = [];
  const merged = [];
  for (const file of files) {
    const scanned = analyzeFile(file, spacing);
    for (const t of scanned.targets) targets.push(t);
    for (const m of scanned.merged) merged.push(m);
  }
  if (targets.length === 0) fail('一个可点元素都没扫到：处理器识别规则或源码结构变了，不要静默通过');

  const dupKeys = new Map();
  for (const t of targets) {
    if (dupKeys.has(t.key)) {
      fail('可点目标 key 重复：' + t.key + '（同一文件里同类型元素的同名处理器，需要给基线加区分手段）');
    }
    dupKeys.set(t.key, t);
  }

  const baselineMap = new Map();
  for (const entry of baseline.entries) {
    const k = entry.path + '#' + entry.target + '#' + entry.kind;
    if (baselineMap.has(k)) fail('基线条目重复：' + entry.path + ' ' + entry.target + ' ' + entry.kind);
    baselineMap.set(k, entry);
  }

  const roleDefects = judgeRoles(files, targets);
  const failures = [];
  const known = [];
  let keyboardGaps = 0;
  const unjudged = [];
  const parentDetermined = [];
  let defectTotal = 0;
  const defectKeys = new Set();

  for (const target of targets) {
    const defects = judgeTarget(target);
    for (const defect of defects) {
      defectTotal++;
      if (defect.kind === 'keyboard') keyboardGaps += 1;
      const dkey = target.key + '#' + defect.kind;
      defectKeys.add(dkey);
      const entry = baselineMap.get(dkey);
      const row = {
        path: target.path,
        line: target.line,
        headLine: target.headLine,
        target: target.key.split('#')[1],
        head: target.head,
        handler: target.handler,
        kind: defect.kind,
        reason: defect.reason,
        dimension: defect.dimension || null,
        detail: defect.detail,
        a11y: target.a11y,
        keyboard: target.keyboard,
        width: target.width,
        height: target.height,
        expr: target.expr
      };
      if (strict) {
        failures.push(Object.assign({}, row, { note: '--strict：忽略已知缺口基线' }));
        continue;
      }
      if (!entry) {
        failures.push(Object.assign({}, row, { note: '新增缺口：补尺寸 / 标签 / 键盘可达（.focusable / .onKeyEvent），或按 scripts/a11y-touch-baseline.json 登记（issue + expiresAt + why，只许缩小）' }));
        continue;
      }
      if (entry.kind === 'size' && entry.reason !== defect.reason) {
        failures.push(Object.assign({}, row, { note: '基线条目性质漂移 ' + entry.reason + ' → ' + defect.reason + '：重新裁决并更新基线' }));
        continue;
      }
      known.push(Object.assign({}, row, { issue: entry.issue, expiresAt: entry.expiresAt, note: entry.why }));
    }
    const dims = [target.width, target.height];
    const judged = dims.filter((d) => d.kind === 'value');
    if (!target.hitNone && judged.length > 0 && judged.length < 2) {
      const judgedOk = judged.some((d) => d.value >= MIN_TOUCH);
      if (judgedOk) {
        const open = [];
        if (target.width.kind !== 'value') open.push({ axis: 'width', kind: target.width.kind });
        if (target.height.kind !== 'value') open.push({ axis: 'height', kind: target.height.kind });
        const row = {
          path: target.path,
          line: target.line,
          target: target.key.split('#')[1],
          open: open,
          unjudged: open.map((d) => d.axis + '=' + d.kind).join(','),
          judged: judged.map((d) => d.value + 'vp').join(' / ')
        };
        // flex = 由父级/兄弟决定（'100%' / layoutWeight）：明确的判定结果，单独计数；
        // unresolved = 源码声明层面不可判，仍记 unjudged。
        if (open.every((d) => d.kind === 'flex')) parentDetermined.push(row);
        else unjudged.push(row);
      }
    }
  }

  for (const defect of roleDefects) {
    defectTotal++;
    const dkey = defect.path + '#' + defect.comp + '/role#role';
    defectKeys.add(dkey);
    const row = {
      path: defect.path,
      line: defect.line,
      target: defect.comp + '/role',
      kind: 'role',
      reason: defect.reason,
      dimension: null,
      detail: defect.detail
    };
    if (strict) {
      failures.push(Object.assign({}, row, { note: '--strict：忽略已知缺口基线' }));
      continue;
    }
    const entry = baselineMap.get(dkey);
    if (!entry) {
      failures.push(Object.assign({}, row, { note: '新增缺口：补 .accessibilityRole(...) 与状态调用（accessibilityChecked / accessibilitySelected / accessibilityStateDescription），或按 scripts/a11y-touch-baseline.json 登记（issue + expiresAt + why，只许缩小）' }));
      continue;
    }
    known.push(Object.assign({}, row, { issue: entry.issue, expiresAt: entry.expiresAt, note: entry.why }));
  }

  // 基线腐烂 / stale：条目必须仍然对应一个真实存在的缺口。
  const targetKeys = new Set(targets.map((t) => t.key));
  for (const entry of baseline.entries) {
    const k = entry.path + '#' + entry.target + '#' + entry.kind;
    if (defectKeys.has(k)) continue;
    if (entry.kind === 'role') {
      if (existsSync(join(ROOT, entry.path))) {
        failures.push({
          path: entry.path,
          line: entry.consumers[0] ? entry.consumers[0].line : null,
          target: entry.target,
          kind: entry.kind,
          reason: 'stale',
          detail: 'stale：该组件的角色 / 状态语义已补齐，基线条目必须删除'
        });
      } else {
        failures.push({
          path: entry.path,
          line: null,
          target: entry.target,
          kind: entry.kind,
          reason: 'rot',
          detail: '基线条目指向的组件文件已不存在：基线腐烂，删条目'
        });
      }
      continue;
    }
    if (!targetKeys.has(entry.path + '#' + entry.target)) {
      failures.push({
        path: entry.path,
        line: entry.consumers[0] ? entry.consumers[0].line : null,
        target: entry.target,
        kind: entry.kind,
        reason: 'rot',
        detail: '基线条目在组件里已不存在（元素或处理器被删/改名）：基线腐烂，删条目'
      });
      continue;
    }
    failures.push({
      path: entry.path,
      line: entry.consumers[0] ? entry.consumers[0].line : null,
      target: entry.target,
      kind: entry.kind,
      reason: 'stale',
      detail: 'stale：该缺口已补上（尺寸 >= 48 或已加 accessibilityText），基线条目必须删除'
    });
  }

  const ceilingNotice = baseline.meta && baseline.entries.length < baseline.meta.entriesCeiling
    ? '基线条目已缩到 ' + baseline.entries.length + ' 条，请把 meta.entriesCeiling 从 ' +
      baseline.meta.entriesCeiling + ' 一起下调（棘轮只许缩小）'
    : null;

  result = {
    ok: failures.length === 0,
    strict: strict,
    today: TODAY,
    minTouch: MIN_TOUCH,
    files: files.length,
    targets: targets.length,
    fail: failures.length,
    known: known.length,
    keyboardGaps: keyboardGaps,
    keyboardKnown: known.filter((row) => row.kind === 'keyboard').length,
    selectable: SELECTABLE.length,
    roleOk: SELECTABLE.length - roleDefects.filter((d) => d.reason === 'missing-role').length,
    roleGaps: roleDefects.filter((d) => d.reason !== 'rot').length,
    roleKnown: known.filter((row) => row.kind === 'role').length,
    skipped: merged.length,
    unjudged: unjudged.length,
    parentDetermined: parentDetermined.length,
    defects: defectTotal,
    baselineEntries: baseline.entries.length,
    baselineCeiling: baseline.meta ? baseline.meta.entriesCeiling : null,
    nextReviewBy: baseline.meta ? baseline.meta.nextReviewBy : null,
    handlers: HANDLERS,
    failures: failures,
    knownTargets: known,
    skippedTargets: merged,
    unjudgedTargets: unjudged,
    parentDeterminedTargets: parentDetermined,
    metaNotice: ceilingNotice || undefined,
    hint: failures.length === 0 ? undefined :
      '触控热区要 >= 48vp、可点元素要有 accessibilityText（本仓按 HarmonyOS 口径取 48，不是 WCAG 2.5.8 的 24）。' +
      '先看是不是漏了 .constraintSize({ minHeight: ... })、.accessibilityText(...) 或 .focusable(...)/.onKeyEvent(...)；' +
      '真的是历史缺口就登记进' +
      ' scripts/a11y-touch-baseline.json（issue + expiresAt + why + consumers，只许缩小），别放宽阈值。'
  };
} catch (error) {
  result = { ok: false, error: String(error && error.message ? error.message : error) };
}

if (process.argv.includes('--json')) {
  console.log(JSON.stringify(result, null, 2));
} else if (result.error) {
  console.error('FAIL check-a11y-touch: ' + result.error);
} else if (result.ok) {
  console.log('PASS check-a11y-touch files=' + result.files + ' targets=' + result.targets +
    ' fail=0 known=' + result.known + ' skipped=' + result.skipped + ' unjudged=' + result.unjudged +
    ' parentDetermined=' + result.parentDetermined +
    ' keyboard=' + result.keyboardKnown + '/' + result.keyboardGaps +
    ' role=' + result.roleOk + '/' + result.selectable +
    ' (strict=' + result.strict + ', minTouch=' + result.minTouch + 'vp, baseline=' +
    result.baselineEntries + '/' + result.baselineCeiling + ', nextReviewBy=' + result.nextReviewBy + ')');
  for (const row of result.knownTargets) {
    console.log('  known  ' + row.path + ':' + row.line + ' ' + row.target + ' [' + row.kind + '/' + row.reason + '] ' +
      row.detail + ' — ' + row.issue + ' 裁决，expiresAt=' + row.expiresAt);
  }
  for (const row of result.skippedTargets) {
    console.log('  skip   ' + row.path + ':' + row.line + ' ' + row.head + '/' + row.handler +
      ' 与同一元素上更早的处理器合并为同一个目标（不重复计数）');
  }
  for (const row of result.parentDeterminedTargets) {
    console.log('  parent  ' + row.path + ':' + row.line + ' ' + row.target + ' 已判 ' + row.judged +
      '，另一维 ' + row.unjudged + '（由父级/兄弟决定，不是缺口也不是未判）');
  }
  for (const row of result.unjudgedTargets) {
    console.log('  unjudged ' + row.path + ':' + row.line + ' ' + row.target + ' 已判 ' + row.judged +
      '，未判 ' + row.unjudged + '（静态不可判的那一维只能人测）');
  }
  if (result.metaNotice) console.log('  note   ' + result.metaNotice);
} else {
  const header = result.targets === undefined
    ? 'FAIL check-a11y-touch'
    : 'FAIL check-a11y-touch targets=' + result.targets + ' fail=' + result.fail +
      ' known=' + result.known + ' skipped=' + result.skipped + ' unjudged=' + result.unjudged +
      ' parentDetermined=' + result.parentDetermined +
      ' role=' + result.roleOk + '/' + result.selectable;
  console.error(header);
  for (const row of result.failures || []) {
    const at = row.path ? row.path + (row.line ? ':' + row.line : '') : '?';
    console.error('  - ' + at + ' ' + (row.target || '') + ' [' + (row.kind || '?') + '/' + (row.reason || '?') + '] ' +
      (row.detail || '') + (row.note ? ' — ' + row.note : ''));
  }
  if (result.metaNotice) console.error('  ' + result.metaNotice);
  if (result.hint) console.error('  ' + result.hint);
}
process.exit(result.ok ? 0 : 1);
