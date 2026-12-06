#!/usr/bin/env node
/**
 * check-facts-version.mjs —— 事实页上游版本与 token 真源 upstreamVersion 的一致性门禁。
 *
 * 为什么需要这道：docs/facts/ 里的上游值「版本锚定后不会自己变」，但上游升级时旧页会静默过期。
 * 这里把「事实页声明的 upstream」与「token 真源声明的 upstreamVersion」绑在一起——两边不同步就红。
 *
 * 校验项：
 *   1) docs/facts/md3-upstream-*.md 每页的 front-matter 必须有 upstream: / source_url: / fetched: 三个非空字段；
 *   2) fetched 必须形如 YYYY-MM-DD；
 *   3) 每个页面的 upstream 必须等于默认风格 token 表里的 upstreamVersion；
 *   4) 默认风格 token 表必须有 upstreamVersion（没有就说明锚丢了，按失败处理）。
 *
 * 用法：node scripts/check-facts-version.mjs [--json]；退出码 0=PASS / 1=FAIL。
 */
import { existsSync, readFileSync, readdirSync } from 'node:fs';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const ROOT = resolve(dirname(fileURLToPath(import.meta.url)), '..');
const FACTS_DIR = join(ROOT, 'docs/facts');
const INDEX_FILE = join(ROOT, 'packages/md3/kit/src/main/ets/tokens/styles.index.json');
const DATE_RE = /^\d{4}-\d{2}-\d{2}$/;
const REQUIRED_FIELDS = ['upstream', 'source_url', 'fetched'];

/** 解析页首页的 `---` 包围的 key: value 块；没有 front-matter 返回 null。 */
function frontMatter(text) {
  const lines = text.split(/\r?\n/);
  if (lines[0].trim() !== '---') return null;
  const end = lines.findIndex((line, i) => i > 0 && line.trim() === '---');
  if (end < 0) return null;
  const out = {};
  for (const line of lines.slice(1, end)) {
    const at = line.indexOf(':');
    if (at <= 0) continue;
    out[line.slice(0, at).trim()] = line.slice(at + 1).trim();
  }
  return out;
}

function tokenUpstreamVersions() {
  if (!existsSync(INDEX_FILE)) return { error: 'missing kit/src/main/ets/tokens/styles.index.json' };
  const index = JSON.parse(readFileSync(INDEX_FILE, 'utf8'));
  const styles = Array.isArray(index.styles) ? index.styles : [];
  const sources = (index && index.sources) || {};
  const byStyle = {};
  for (const id of styles) {
    const rel = typeof sources[id] === 'string' && sources[id] !== ''
      ? sources[id]
      : 'packages/md3/kit/src/main/ets/tokens/styles/' + id + '.tokens.json';
    const abs = join(ROOT, rel);
    if (!existsSync(abs)) { byStyle[id] = null; continue; }
    const tokens = JSON.parse(readFileSync(abs, 'utf8'));
    byStyle[id] = tokens.upstreamVersion !== undefined ? String(tokens.upstreamVersion) : null;
  }
  return { defaultStyle: index.default, styles, byStyle };
}

const problems = [];
const pages = [];
let result;
try {
  const tokenInfo = tokenUpstreamVersions();
  if (tokenInfo.error) throw new Error(tokenInfo.error);
  const defaultVersion = tokenInfo.byStyle[tokenInfo.defaultStyle];
  if (!defaultVersion) {
    problems.push('token 真源缺少 upstreamVersion：kit/src/main/ets/tokens/styles/' + tokenInfo.defaultStyle
      + '.tokens.json 需声明 upstreamVersion（形如 material-web@v0_192）');
  }
  if (!existsSync(FACTS_DIR)) {
    problems.push('missing docs/facts（事实页目录是这道门禁的入口）');
  }
  const files = existsSync(FACTS_DIR)
    ? readdirSync(FACTS_DIR).filter((name) => /^md3-upstream-.*\.md$/.test(name)).sort()
    : [];
  if (files.length === 0) problems.push('docs/facts 下没有任何 md3-upstream-*.md 事实页');

  for (const name of files) {
    const rel = 'docs/facts/' + name;
    const text = readFileSync(join(ROOT, rel), 'utf8');
    const meta = frontMatter(text);
    const pageProblems = [];
    let upstream = null;
    if (!meta) {
      pageProblems.push('缺少 front-matter（页首需 --- 包围的 upstream/source_url/fetched）');
    } else {
      upstream = meta.upstream || null;
      for (const field of REQUIRED_FIELDS) {
        if (!meta[field]) pageProblems.push('front-matter 缺字段 ' + field);
      }
      if (meta.upstream && !/^[a-z0-9._-]+@[A-Za-z0-9._-]+$/.test(meta.upstream)) {
        pageProblems.push('upstream 格式应为 项目@版本，实际=' + meta.upstream);
      }
      if (meta.source_url && !/^https?:\/\//.test(meta.source_url)) {
        pageProblems.push('source_url 必须是 http(s) 链接，实际=' + meta.source_url);
      }
      if (meta.fetched && !DATE_RE.test(meta.fetched)) {
        pageProblems.push('fetched 必须是 YYYY-MM-DD，实际=' + meta.fetched);
      }
      if (meta.upstream && defaultVersion && meta.upstream !== defaultVersion) {
        pageProblems.push('上游版本不一致：本页 upstream=' + meta.upstream + '，token upstreamVersion=' + defaultVersion);
      }
    }
    for (const p of pageProblems) problems.push(rel + '：' + p);
    pages.push({
      file: rel,
      upstream,
      source_url: meta ? meta.source_url || null : null,
      fetched: meta ? meta.fetched || null : null,
      ok: pageProblems.length === 0
    });
  }

  result = {
    ok: problems.length === 0,
    defaultStyle: tokenInfo.defaultStyle || null,
    tokensUpstreamVersion: defaultVersion || null,
    pages,
    problems
  };
} catch (error) {
  result = { ok: false, error: String(error && error.message ? error.message : error) };
}

if (process.argv.includes('--json')) {
  console.log(JSON.stringify(result, null, 2));
} else if (result.ok) {
  console.log('PASS check-facts-version upstream=' + result.tokensUpstreamVersion
    + ' pages=' + result.pages.length + '（' + result.pages.map((p) => p.file.replace('docs/facts/', '')).join(', ') + '）');
} else if (result.error) {
  console.error('FAIL check-facts-version: ' + result.error);
} else {
  console.error('FAIL check-facts-version：');
  for (const p of result.problems) console.error('  - ' + p);
}
process.exit(result.ok ? 0 : 1);