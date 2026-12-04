#!/usr/bin/env node
/**
 * check-json-validity.mjs —— CI 轻门禁：仓内所有 *.json / *.json5 必须能被解析。
 *
 * 扫描范围：仓库根递归，跳过 node_modules / build / oh_modules / .hvigor / out / .git。
 *
 * 校验口径（**近似校验**，不是完整 JSON5 实现）：
 *   - *.json  → JSON.parse（严格 RFC 8259）。
 *   - *.json5 → 先做两项容错，再交给 JSON.parse：
 *       (a) 去掉 // 行注释与「斜杠星号 … 星号斜杠」块注释（字符串内部的这些字符组合不算注释）；
 *       (b) 去掉对象/数组的尾逗号。
 *     不支持 JSON5 的其它扩展：单引号字符串、无引号键名、十六进制数、+Infinity/-NaN、多行续行。
 *     仓内 json5 目前只用到注释与尾逗号；一旦有人用别的扩展，本门禁会红 —— 此时应把写法收敛回
 *     严格 JSON 子集，而不是放宽门禁（刻意零依赖：CI 不装包，门禁不许引入新依赖）。
 *
 * 失败信息：<文件>:<行>:<列>  <解析器原文>，可直接定位到行。
 * 用法：node .github/scripts/check-json-validity.mjs [--json]
 * 退出码 0=PASS / 1=FAIL。
 */
import { readdirSync, readFileSync, statSync } from 'node:fs';
import { dirname, join, relative, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const ROOT = resolve(dirname(fileURLToPath(import.meta.url)), '../..');
const SKIP_DIRS = new Set(['node_modules', 'build', 'oh_modules', '.hvigor', 'out', '.git']);
const TARGET_RE = /\.(json|json5)$/i;

function walk(dir, out) {
  for (const name of readdirSync(dir).sort()) {
    if (SKIP_DIRS.has(name)) continue;
    const p = join(dir, name);
    let st;
    try {
      st = statSync(p);
    } catch {
      continue;
    }
    if (st.isDirectory()) walk(p, out);
    else if (st.isFile() && TARGET_RE.test(name)) out.push(p);
  }
  return out;
}

/** 去掉注释与尾逗号；换行原样保留，保证行号不漂移。 */
function forgivingJson(text) {
  // pass 1：剥注释（字符串内部不剥），块注释里的换行原样保留
  let noComments = '';
  let quote = null;
  for (let i = 0; i < text.length; i += 1) {
    const c = text[i];
    if (quote) {
      noComments += c;
      if (c === '\\') {
        noComments += text[i + 1] ?? '';
        i += 1;
      } else if (c === quote) {
        quote = null;
      }
      continue;
    }
    if (c === '"' || c === "'") {
      quote = c;
      noComments += c;
      continue;
    }
    if (c === '/' && text[i + 1] === '/') {
      while (i < text.length && text[i] !== '\n') i += 1;
      noComments += '\n';
      continue;
    }
    if (c === '/' && text[i + 1] === '*') {
      i += 2;
      while (i < text.length && !(text[i] === '*' && text[i + 1] === '/')) {
        if (text[i] === '\n') noComments += '\n';
        i += 1;
      }
      i += 1;
      continue;
    }
    noComments += c;
  }

  // pass 2：去掉 } 与 ] 之前的尾逗号（字符串内部不动）
  let out = '';
  quote = null;
  for (let i = 0; i < noComments.length; i += 1) {
    const c = noComments[i];
    if (quote) {
      out += c;
      if (c === '\\') {
        out += noComments[i + 1] ?? '';
        i += 1;
      } else if (c === quote) {
        quote = null;
      }
      continue;
    }
    if (c === '"' || c === "'") {
      quote = c;
      out += c;
      continue;
    }
    if (c === ',') {
      let j = i + 1;
      while (j < noComments.length && /\s/.test(noComments[j])) j += 1;
      if (noComments[j] === '}' || noComments[j] === ']') continue;
    }
    out += c;
  }
  return out;
}

function locate(text, rawMessage) {
  const lineCol = /line (\d+) column (\d+)/.exec(rawMessage);
  if (lineCol) return { line: Number(lineCol[1]), column: Number(lineCol[2]) };
  const posMatch = /position (\d+)/.exec(rawMessage);
  if (!posMatch) return { line: 0, column: 0 };
  const pos = Number(posMatch[1]);
  const head = text.slice(0, pos);
  return { line: head.split('\n').length, column: pos - head.lastIndexOf('\n') };
}

const files = walk(ROOT, []);
const failures = [];
for (const file of files) {
  const rel = relative(ROOT, file).split('\\').join('/');
  const raw = readFileSync(file, 'utf8');
  const candidate = /\.json5$/i.test(file) ? forgivingJson(raw) : raw;
  try {
    JSON.parse(candidate);
  } catch (error) {
    const message = String(error && error.message ? error.message : error);
    const { line, column } = locate(candidate, message);
    failures.push({ file: rel, line, column, message });
  }
}

const result = {
  ok: failures.length === 0,
  checked: files.length,
  json5Mode: 'approx: strip comments + trailing commas, then JSON.parse',
  failed: failures,
};

if (process.argv.includes('--json')) {
  console.log(JSON.stringify(result, null, 2));
} else if (result.ok) {
  console.log('PASS check-json-validity files=' + files.length);
} else {
  console.error('FAIL check-json-validity: ' + failures.length + '/' + files.length + ' 个文件解析失败');
  for (const f of failures) {
    console.error('  ' + f.file + ':' + f.line + ':' + f.column + '  ' + f.message);
  }
}
process.exit(result.ok ? 0 : 1);
