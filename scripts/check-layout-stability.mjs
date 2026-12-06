#!/usr/bin/env node
/**
 * check-layout-stability.mjs —— 布局稳定性门禁：#33 的回归拦截面。
 *
 * 拦什么：一个 \`Stack\` 的尺寸链没有确定宽 / 高，它内部却直接放了 \`.width('100%')\` / \`.height('100%')\` 的子节点。
 * 为什么危险：百分比尺寸按「最近一个设置了确定尺寸的祖先」解析，而 \`Stack\` 自身尺寸又取最大子节点——
 * 父尺寸依赖子节点、子节点又依赖父尺寸，就成环了。ArkUI 的实际表现是「父尺寸随子节点改变」：
 * 按压时多挂一个 100% 状态层，按钮 / 菜单项 / 导航项就会被撑大，把邻居挤开（#33）。
 * 正确写法：状态层 / 遮罩用 \`.overlay()\`（不进布局，随宿主盒子走），或给 Stack 补齐确定的 \`.width/.height\`。
 *
 * 判定口径（保守，只报「直接子节点」）：
 *   1) 扫 kit/src/main/ets 下的全部 .ets；
 *   2) 找语句级 \`Stack(...) { ... }\`，读它 \`}\` 之后的属性链；
 *      有 \`.width(\` / \`.layoutWeight(\` ⇒ 宽确定；有 \`.height(\` / \`.layoutWeight(\` ⇒ 高确定；
 *   3) 在块内找 \`.width('100%')\` / \`.height('100%')\`；
 *   4) 只有「直接挂在 Stack 块下」的才算违规：\`if/else\`、\`ForEach/LazyForEach/Repeat\`、\`for/while/switch\`、
 *      箭头函数体这类不产生节点的块不改变「直接子节点」关系，往里嵌套一层真正的组件块就不再算直接子节点。
 *      这样 \`Stack > Column > Stack(内层 100%)\` 不会把外层的 Stack 误判成违规。
 *
 * 用法：node scripts/check-layout-stability.mjs [--json]；退出码 0=PASS / 1=FAIL。
 * --json 输出 { ok, scanned, offenders: [{ file, line, axis, stack, child }] }。
 */
import { readdirSync, readFileSync, statSync } from 'node:fs';
import { dirname, join, relative, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const ROOT = resolve(dirname(fileURLToPath(import.meta.url)), '..');
const KIT_ETS = join(ROOT, 'packages/md3/kit/src/main/ets');
const EXT = new Set(['.ets', '.ts']);
const SKIP_DIRS = new Set(['build', 'oh_modules', 'node_modules', '.git', '.hvigor']);

/** 不产生节点的块：往里走一层，里面的组件仍算外层 Stack 的「直接子节点」。 */
const TRANSPARENT_CALLS = new Set([
  'if', 'for', 'while', 'switch', 'catch',
  'ForEach', 'LazyForEach', 'Repeat'
]);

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
 * 一次扫描把源码里的注释抹成空格（保持长度不变，行号列号都不漂），
 * 并标出「这个字符是不是结构字符」：字符串内容与注释内容都不是。
 */
function scan(src) {
  const chars = src.split('');
  const structural = new Uint8Array(src.length);
  let i = 0;
  let state = 'code';
  while (i < src.length) {
    const ch = src[i];
    const nx = src[i + 1];
    if (state === 'code') {
      if (ch === '/' && nx === '/') { chars[i] = ' '; structural[i] = 0; chars[i + 1] = ' '; structural[i + 1] = 0; state = 'line'; i += 2; continue; }
      if (ch === '/' && nx === '*') { chars[i] = ' '; structural[i] = 0; chars[i + 1] = ' '; structural[i + 1] = 0; state = 'block'; i += 2; continue; }
      if (ch === "'") { structural[i] = 0; state = 'sq'; i += 1; continue; }
      if (ch === '"') { structural[i] = 0; state = 'dq'; i += 1; continue; }
      if (ch === '`') { structural[i] = 0; state = 'tpl'; i += 1; continue; }
      structural[i] = 1; i += 1; continue;
    }
    if (state === 'line') {
      if (ch === '\n') { structural[i] = 1; state = 'code'; i += 1; continue; }
      chars[i] = ' '; structural[i] = 0; i += 1; continue;
    }
    if (state === 'block') {
      if (ch === '*' && nx === '/') { chars[i] = ' '; structural[i] = 0; chars[i + 1] = ' '; structural[i + 1] = 0; state = 'code'; i += 2; continue; }
      if (ch === '\n') { structural[i] = 1; } else { chars[i] = ' '; structural[i] = 0; }
      i += 1; continue;
    }
    // 字符串体内：结构字符为 0，内容原样保留（后面要靠 '100%' 判尺寸）
    if (ch === '\\') { structural[i] = 0; if (i + 1 < src.length) structural[i + 1] = 0; i += 2; continue; }
    if ((state === 'sq' && ch === "'") || (state === 'dq' && ch === '"') || (state === 'tpl' && ch === '`')) {
      structural[i] = 0; state = 'code'; i += 1; continue;
    }
    structural[i] = 0; i += 1; continue;
  }
  return { code: chars.join(''), structural };
}

const IDENT_RE = /[A-Za-z0-9_$]/;

function isIdent(ch) { return ch !== undefined && IDENT_RE.test(ch); }

function makeHelpers(code, structural) {
  const at = (i) => (i >= 0 && i < code.length && structural[i] === 1 ? code[i] : undefined);

  function skipWs(i) {
    while (i < code.length && !(structural[i] === 1 && !/\s/.test(code[i]))) i += 1;
    return i;
  }

  /** 从开括号往后找配对的闭括号；跳过字符串与注释。 */
  function matchForward(open) {
    const o = at(open);
    const c = o === '(' ? ')' : o === '{' ? '}' : o === '[' ? ']' : undefined;
    if (!c) return -1;
    let depth = 0;
    for (let i = open; i < code.length; i += 1) {
      const ch = at(i);
      if (ch === undefined) continue;
      if (ch === o) depth += 1;
      else if (ch === c) { depth -= 1; if (depth === 0) return i; }
    }
    return -1;
  }

  function matchBackward(close) {
    const c = at(close);
    const o = c === ')' ? '(' : c === '}' ? '{' : c === ']' ? '[' : undefined;
    if (!o) return -1;
    let depth = 0;
    for (let i = close; i >= 0; i -= 1) {
      const ch = at(i);
      if (ch === undefined) continue;
      if (ch === c) depth += 1;
      else if (ch === o) { depth -= 1; if (depth === 0) return i; }
    }
    return -1;
  }

  /** 往回跳过空白后取到的结构字符下标。 */
  function prevToken(i) {
    let k = i - 1;
    while (k >= 0 && !(structural[k] === 1 && !/\s/.test(code[k]))) k -= 1;
    return k;
  }

  function identBefore(i) {
    let k = i;
    let end = k;
    while (end >= 0 && !isIdent(at(end))) end -= 1;
    if (end < 0) return '';
    let start = end;
    while (start - 1 >= 0 && isIdent(at(start - 1))) start -= 1;
    return code.slice(start, end + 1);
  }

  return { at, skipWs, matchForward, matchBackward, prevToken, identBefore };
}

/** 判断一个 '{' 是不是「不产生节点的块」。 */
function classifyBrace(h, openBrace) {
  const k = h.prevToken(openBrace);
  const ch = h.at(k);
  if (ch === ')') {
    const open = h.matchBackward(k);
    if (open < 0) return { transparent: true, name: '' };
    const name = h.identBefore(open - 1);
    return { transparent: TRANSPARENT_CALLS.has(name), name };
  }
  if (ch === '=' && h.at(k - 1) === '>') return { transparent: true, name: '=>' };
  return { transparent: true, name: '' };
}

function lineOf(src, idx) {
  let line = 1;
  for (let i = 0; i < idx && i < src.length; i += 1) if (src[i] === '\n') line += 1;
  return line;
}

const WIDTH_ATTRS = new Set(['width', 'layoutWeight']);
const HEIGHT_ATTRS = new Set(['height', 'layoutWeight']);

/** 解析一个文件的 Stack 违规项。 */
function checkFile(src) {
  const { code, structural } = scan(src);
  const h = makeHelpers(code, structural);
  const offenders = [];
  const braceCache = new Map();

  for (let i = 0; i < code.length; i += 1) {
    if (!(structural[i] === 1 && code.startsWith('Stack', i))) continue;
    if (isIdent(code[i - 1])) continue;
    if (code[i + 5] !== undefined && isIdent(code[i + 5])) continue;
    const openParen = h.skipWs(i + 5);
    if (h.at(openParen) !== '(') continue;
    const closeParen = h.matchForward(openParen);
    if (closeParen < 0) continue;
    const blockOpen = h.skipWs(closeParen + 1);
    if (h.at(blockOpen) !== '{') continue;
    const blockClose = h.matchForward(blockOpen);
    if (blockClose < 0) continue;

    // 读 Stack 自己的属性链
    const chain = new Map();
    let p = blockClose + 1;
    for (;;) {
      const dot = h.skipWs(p);
      if (h.at(dot) !== '.') break;
      const nameEnd = h.skipWs(dot + 1);
      let e = nameEnd;
      while (isIdent(h.at(e))) e += 1;
      const name = code.slice(nameEnd, e);
      const argOpen = h.skipWs(e);
      if (h.at(argOpen) !== '(') break;
      const argClose = h.matchForward(argOpen);
      if (argClose < 0) break;
      chain.set(name, code.slice(argOpen + 1, argClose));
      p = argClose + 1;
    }
    const hasWidth = [...chain.keys()].some((name) => WIDTH_ATTRS.has(name));
    const hasHeight = [...chain.keys()].some((name) => HEIGHT_ATTRS.has(name));

    // 找块内的 100% 子节点
    const hits = [];
    for (let j = blockOpen + 1; j < blockClose; j += 1) {
      if (structural[j] !== 1 || code[j] !== '.') continue;
      const nameEnd = j + 1;
      let e = nameEnd;
      while (isIdent(code[e])) e += 1;
      const attr = code.slice(nameEnd, e);
      const isW = attr === 'width';
      const isH = attr === 'height';
      if (!isW && !isH) continue;
      if (hasWidth && isW) continue;
      if (hasHeight && isH) continue;
      const argOpen = h.skipWs(e);
      if (h.at(argOpen) !== '(') continue;
      const argClose = h.matchForward(argOpen);
      if (argClose < 0) continue;
      const arg = code.slice(argOpen + 1, argClose).trim();
      if (arg !== "'100%'" && arg !== '"100%"') continue;
      // 必须是「直接挂在 Stack 块下」：向外走，遇到真正的组件块就停
      let depthIsDirect = true;
      let found = false;
      for (let b = blockOpen + 1; b < j; b += 1) {
        if (structural[b] !== 1 || code[b] !== '{') continue;
        const close = h.matchForward(b);
        if (close < 0 || close <= j) continue;
        if (!braceCache.has(b)) braceCache.set(b, classifyBrace(h, b));
        const kind = braceCache.get(b);
        if (!kind.transparent) { depthIsDirect = false; break; }
        found = true;
      }
      if (!depthIsDirect) continue;
      hits.push({ line: lineOf(src, j), attr });
    }
    if (hits.length > 0) {
      // 一个 Stack 一块只报一条：宽/高两轴一起报，避免同一处刷两行
      offenders.push({
        file: '',
        line: lineOf(src, i),
        stack: lineOf(src, i),
        axes: [...new Set(hits.map((x) => (x.attr === 'width' ? 'width' : 'height')))],
        children: hits,
        chain: hasWidth ? 'width-only' : hasHeight ? 'height-only' : 'no-size'
      });
    }
  }
  return offenders;
}

function main() {
  const json = process.argv.includes('--json');
  const files = walk(KIT_ETS, []);
  const offenders = [];
  for (const abs of files) {
    const src = readFileSync(abs, 'utf8');
    for (const o of checkFile(src)) {
      offenders.push({ ...o, file: relative(ROOT, abs) });
    }
  }
  const result = { ok: offenders.length === 0, scanned: files.length, offenders };
  if (json) {
    console.log(JSON.stringify(result, null, 2));
  } else if (result.ok) {
    console.log('PASS layout-stability: ' + result.scanned + ' 个文件，0 处「无确定尺寸 Stack + 100% 子节点」');
  } else {
    console.log('FAIL layout-stability: ' + offenders.length + ' 处「无确定尺寸 Stack + 100% 子节点」（' + result.scanned + ' 个文件）');
    for (const o of offenders) {
      const where = o.children.map((c) => ':' + c.line + ' ' + c.attr).join('、');
      console.log('  ' + o.file + ':' + o.line + '  Stack 尺寸链 ' + o.chain
        + '，直接子节点 ' + where + "('100%')");
    }
    console.log("修法：状态层 / 遮罩改 .overlay()（不进布局），或给 Stack 补确定的 .width/.height。");
  }
  process.exit(result.ok ? 0 : 1);
}

main();
