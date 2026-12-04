#!/usr/bin/env node
/**
 * check-doc-paths.mjs —— CI 轻门禁：文档里以反引号包裹的仓内相对路径必须真实存在。
 *
 * 扫描文件：README.md、ATOMIC.md、docs 目录下全部 .md（递归整棵 docs，含 docs/facts、docs/decisions、docs/snapshots）。
 * 只扫围栏代码块（三反引号行）之外的行内代码；围栏块里的代码不算路径声明。
 *
 * 判定为「仓内相对路径」的条件（全部满足才校验，否则跳过）：
 *   1) 含斜杠；2) 不以 #、..、/、~ 开头；3) 不是 URL（形如 scheme://）；
 *   4) 不含明显非路径字符：空白 < > @ * $ 花括号 圆括号 方括号 引号 竖线 问号 等号 分号 反斜杠；
 *   5) 首段是仓库根目录下的真实条目（如 kit/ demo/ scripts/ docs/ .github/）；
 *      因此 pages/Home、rules/xxx.md 这类「别仓 / 组件约定名」不在本门禁范围，不会误报。
 * 路径末尾的 :行 或 :行-行 锚点（形如 kit/Index.ets:24）先剥掉再判存在性。
 *
 * 失败信息：<文件>:<行>  <被引用路径>（缺失）—— 直接可定位到文档行。
 * 用法：node .github/scripts/check-doc-paths.mjs [--json]
 * 退出码 0=PASS / 1=FAIL。
 */
import { existsSync, readFileSync, readdirSync, statSync } from 'node:fs';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const ROOT = resolve(dirname(fileURLToPath(import.meta.url)), '../..');
const NOT_REPO_DIRS = new Set(['node_modules', 'build', 'oh_modules', '.hvigor', 'out', '.git', '.dsh-ops']);
const BAD_CHARS = /[\s<>@*$\{\}()"|?=;\\[\]]/;
const FENCE_RE = /^\s*(?:\x60{3,}|~{3,})/;
const INLINE_CODE_RE = /\x60([^\x60\n]+)\x60/g;
const ANCHOR_RE = /:(\d+)(?:-(\d+))?$/;
const URL_RE = /^[a-z][a-z0-9+.-]*:\/\//i;

function repoRoots() {
  return readdirSync(ROOT).filter((name) => !NOT_REPO_DIRS.has(name));
}

// docs/snapshots/ 是 .gitignore 的本地证据产物（截图页），不入库、不在 CI checkout 里；跳过它，本地与 CI 的扫描集合才一致。
const DOCS_SKIP_DIRS = new Set(['snapshots']);

function collectMarkdown(dir, prefix) {
  const files = [];
  for (const name of readdirSync(dir).sort()) {
    const abs = join(dir, name);
    const info = statSync(abs);
    if (info.isDirectory()) {
      if (DOCS_SKIP_DIRS.has(name)) continue;
      files.push(...collectMarkdown(abs, prefix + name + '/'));
    } else if (info.isFile() && name.endsWith('.md')) files.push(prefix + name);
  }
  return files;
}

function docFiles() {
  const files = [];
  for (const name of ['README.md', 'ATOMIC.md']) {
    if (existsSync(join(ROOT, name))) files.push(name);
  }
  const docsDir = join(ROOT, 'docs');
  if (existsSync(docsDir) && statSync(docsDir).isDirectory()) files.push(...collectMarkdown(docsDir, 'docs/'));
  return files;
}

const roots = repoRoots();
const docs = docFiles();
const failures = [];
let checked = 0;
let skipped = 0;

for (const doc of docs) {
  const lines = readFileSync(join(ROOT, doc), 'utf8').split(/\r?\n/);
  let inFence = false;
  for (let i = 0; i < lines.length; i += 1) {
    const line = lines[i];
    if (FENCE_RE.test(line)) {
      inFence = !inFence;
      continue;
    }
    if (inFence) continue;
    INLINE_CODE_RE.lastIndex = 0;
    let match;
    while ((match = INLINE_CODE_RE.exec(line)) !== null) {
      const token = match[1].trim();
      if (!token || !token.includes('/')) continue;
      if (token.startsWith('#') || token.startsWith('..') || token.startsWith('/') || token.startsWith('~')) continue;
      if (URL_RE.test(token)) continue;
      if (BAD_CHARS.test(token)) continue;
      const ref = token.replace(ANCHOR_RE, '');
      const head = ref.split('/')[0];
      if (!head || !roots.includes(head)) {
        skipped += 1;
        continue;
      }
      checked += 1;
      if (!existsSync(join(ROOT, ref))) failures.push({ file: doc, line: i + 1, ref: token });
    }
  }
}

const result = {
  ok: failures.length === 0,
  docs: docs.length,
  checked,
  skippedNotRepoPath: skipped,
  failed: failures,
};

if (process.argv.includes('--json')) {
  console.log(JSON.stringify(result, null, 2));
} else if (result.ok) {
  console.log('PASS check-doc-paths checked=' + checked + ' docs=' + docs.length);
} else {
  console.error('FAIL check-doc-paths: ' + failures.length + ' 处缺失（checked=' + checked + '）');
  for (const f of failures) console.error('  ' + f.file + ':' + f.line + '  ' + f.ref);
}
process.exit(result.ok ? 0 : 1);
