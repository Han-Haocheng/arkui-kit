#!/usr/bin/env node
/**
 * check-pr-hygiene.mjs —— PR 卫生门禁：关联 issue、分支命名、提交信息（conventional commit）。
 *
 * 三种模式（按环境自动选，不靠参数）：
 *   - pull_request（GITHUB_EVENT_NAME=pull_request）：PR body 必须含 issue 关联——GitHub 官方关闭关键词
 *     （close/closes/closed、fix/fixes/fixed、resolve/resolves/resolved，大小写不敏感、关键词后允许冒号与标点）
 *     后跟 #N，或本仓沿用的 Refs #N；没有关键词的裸 #87 不算关联（#98）；
 *     分支名（head.ref）必须匹配 ^(feat|fix|refactor|docs|ci)/[a-z0-9-]+$；
 *     PR 标题必须匹配 conventional commit（squash 后 main 上的提交信息就是 PR 标题）。
 *   - push（GITHUB_EVENT_NAME=push）：逐条校验 event.commits 的首行；分支名同样校验，
 *     但 refs/heads/main 与 refs/heads/master 跳过（squash 合并已过 PR 门禁）；tag 推送跳过。
 *   - 本地降级（无 GITHUB_*）：只校验当前分支名 + 相对 origin/main 的提交首行；main 上整体跳过。
 *
 * 「破坏性只由 ! 表达」不靠人自觉，靠双向对账（check `breaking-bang`，仅 local 模式）：
 * 提交首行的 `type(scope)!:` ⇔ `CHANGELOG.md` 的 `### Breaking` 段增行，只偏一边即 FAIL；
 * PR / push 事件因 actions/checkout 的 fetch-depth: 1 拿不到 origin/main 的 diff，按既有约定记 skipped（口径见 docs/ci.md 门禁 8）。
 *
 * 用法：node scripts/check-pr-hygiene.mjs [--json]；退出码 0=PASS / 1=FAIL。
 * --json 输出 { ok, mode, branch, checks: [{name, ok, skipped?, detail}], problems }
 */
import { execFileSync } from 'node:child_process';
import { existsSync, readFileSync } from 'node:fs';
import { dirname, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const ROOT = resolve(dirname(fileURLToPath(import.meta.url)), '..');
const BRANCH_RE = /^(feat|fix|refactor|docs|ci)\/[a-z0-9-]+$/;
const COMMIT_RE = /^(feat|fix|refactor|docs|ci|chore|perf|test)(\(.+\))?!?: .+/;
// 双向下标之一：破坏性提交（! 必填，其余同 COMMIT_RE）。
const BREAKING_RE = /^(feat|fix|refactor|docs|ci|chore|perf|test)(\(.+\))?!: .+/;
// 双向下标之二：CHANGELOG 的 ### Breaking 段标题（下一个一到四级标题即结束该段）。
const BREAKING_HEADING_RE = /^###\s+Breaking(\s|$)/;
// issue 关联（#98）：对齐 GitHub 官方关闭关键词——close/closes/closed、fix/fixes/fixed、
// resolve/resolves/resolved，大小写不敏感；关键词后允许冒号与前后标点（`关掉了，Closes: #87。` 也算）。
// 判据不放宽成「任意 #N 即关联」：`无关文本 #87` 没有关键词，仍然不算关联。
const ISSUE_RE = /\b(?:close[sd]?|fix(?:e[sd])?|resolve[sd]?|refs?)\b[\s:：,，、;；]*#\d+/i;
const PROTECTED = new Set(['main', 'master']);

function git(args) {
  return execFileSync('git', args, { cwd: ROOT, encoding: 'utf8' }).trim();
}

function readEvent() {
  const path = process.env.GITHUB_EVENT_PATH;
  if (!path || !existsSync(path)) return null;
  try {
    return JSON.parse(readFileSync(path, 'utf8'));
  } catch {
    return null;
  }
}

const problems = [];
const checks = [];
const eventName = process.env.GITHUB_EVENT_NAME || '';
const event = readEvent();
let mode = 'local';
let branch = null;

function addCheck(name, ok, detail, skipped) {
  checks.push(skipped ? { name, ok: true, skipped, detail } : { name, ok, detail });
  if (!ok) problems.push(name + '：' + detail);
}

function checkBranch() {
  if (!branch) {
    addCheck('branch-name', true, '没有分支上下文（游离 HEAD？）', 'no branch');
    return;
  }
  if (PROTECTED.has(branch)) {
    addCheck('branch-name', true, '受保护分支 ' + branch + ' 跳过（squash 已过 PR 门禁）', 'protected branch');
    return;
  }
  addCheck('branch-name', BRANCH_RE.test(branch),
    '分支名 ' + branch + ' 需匹配 ' + BRANCH_RE.source + '（如 docs/conventions-facts）');
}

function checkCommits(subjects, label) {
  const real = subjects.filter((s) => s && !/^Merge /.test(s));
  if (real.length === 0) {
    addCheck(label, true, '没有需要校验的提交', 'no commits');
    return;
  }
  const bad = real.filter((s) => !COMMIT_RE.test(s));
  addCheck(label, bad.length === 0,
    bad.length === 0
      ? '校验 ' + real.length + ' 条提交首行'
      : '不符合 conventional commit（feat|fix|refactor|docs|ci|chore|perf|test(scope)!: 描述）：' + bad.join(' / '));
}

/** HEAD 的 CHANGELOG.md 里 ### Breaking 段的实质行号（1 基；空行与标题行不算增行）。 */
function changelogBreakingLines() {
  const text = readFileSync(resolve(ROOT, 'CHANGELOG.md'), 'utf8');
  const lines = text.split(/\r?\n/);
  const set = new Set();
  let inBreaking = false;
  let inFence = false;
  for (let i = 0; i < lines.length; i += 1) {
    const line = lines[i];
    if (/^\s*(```|~~~)/.test(line)) inFence = !inFence;
    if (!inFence && /^#{1,4}\s/.test(line)) {
      inBreaking = BREAKING_HEADING_RE.test(line);
      continue;
    }
    if (inBreaking && line.trim() && !/^#{1,4}\s/.test(line)) set.add(i + 1);
  }
  return set;
}

/** origin/main...HEAD 对 CHANGELOG.md 的新侧增行行号（1 基）；unified=0 只有增删行、无上下文行。 */
function changelogAddedLines() {
  const diff = git(['diff', '--unified=0', 'origin/main...HEAD', '--', 'CHANGELOG.md']);
  const added = new Set();
  let line = 0;
  for (const raw of diff.split(/\r?\n/)) {
    const hunk = /^@@ -\d+(?:,\d+)? \+(\d+)(?:,\d+)? @@/.exec(raw);
    if (hunk) {
      line = Number(hunk[1]);
      continue;
    }
    if (!line) continue;
    if (raw.startsWith('+') && !raw.startsWith('+++')) {
      added.add(line);
      line += 1;
    }
  }
  return added;
}

/** 双向对账：type(scope)!: 提交首行 ⇔ CHANGELOG「### Breaking」段增行，只偏一边即 FAIL。 */
function checkBreakingBang(subjects) {
  const real = subjects.filter((s) => s && !/^Merge /.test(s));
  let addedInBreaking;
  try {
    const breakingLines = changelogBreakingLines();
    addedInBreaking = [...changelogAddedLines()].filter((n) => breakingLines.has(n)).length;
  } catch (error) {
    addCheck('breaking-bang', true,
      '无法取得 origin/main...HEAD 的 CHANGELOG.md 对账（'
      + String(error && error.message ? error.message : error) + '）',
      'no diff');
    return;
  }
  const bang = real.filter((s) => BREAKING_RE.test(s));
  if (bang.length > 0 && addedInBreaking > 0) {
    addCheck('breaking-bang', true,
      '双向一致：' + bang.length + ' 条含 ! 的提交 + 「### Breaking」段 ' + addedInBreaking + ' 行增行');
  } else if (bang.length > 0) {
    addCheck('breaking-bang', false,
      '有含 ! 的破坏性提交但对侧缺失——CHANGELOG.md 的「### Breaking」段没有增行：' + bang[0]
      + '（补一行到 ### Breaking，或去掉首行的 !）');
  } else if (addedInBreaking > 0) {
    addCheck('breaking-bang', false,
      'CHANGELOG.md 的「### Breaking」段有 ' + addedInBreaking + ' 行增行但对侧缺失——'
      + 'origin/main..HEAD 没有 type(scope)!: 提交首行（首行加 !，或把增行移出 ### Breaking）');
  } else {
    addCheck('breaking-bang', true, '非破坏性：无含 ! 的提交，且「### Breaking」段无增行');
  }
}

try {
  if (eventName === 'pull_request' || eventName === 'pull_request_target') {
    mode = 'pull_request';
    const pr = (event && event.pull_request) || {};
    branch = pr.head && pr.head.ref ? pr.head.ref : (process.env.GITHUB_HEAD_REF || null);
    const body = pr.body || '';
    const title = pr.title || '';
    addCheck('issue-link', ISSUE_RE.test(body),
      'PR body 必须含关闭关键词 + #N（close/closes/closed、fix/fixes/fixed、resolve/resolves/resolved，'
      + '大小写不敏感、允许冒号）或 Refs #N——合并后自动关闭所关联的 issue；没有关键词的裸 #N 不算关联');
    checkBranch();
    checkCommits([title], 'commits');
    addCheck('breaking-bang', true,
      'PR 事件拿不到 origin/main 的 diff（checkout fetch-depth: 1），按既有跳过约定记 skipped；'
      + '双向对账在本地 build.sh 执行',
      'no diff (fetch-depth: 1)');
  } else if (eventName === 'push') {
    mode = 'push';
    const ref = process.env.GITHUB_REF || '';
    branch = ref.startsWith('refs/heads/') ? ref.slice('refs/heads/'.length) : null;
    if (ref.startsWith('refs/tags/')) {
      mode = 'push-tag';
      addCheck('tag-push', true, 'tag 推送不做 PR 卫生校验', 'tag push');
    } else {
      const commits = (event && Array.isArray(event.commits)) ? event.commits : [];
      checkBranch();
      checkCommits(commits.map((c) => String(c.message || '').split(/\r?\n/)[0]), 'commits');
      addCheck('breaking-bang', true,
        'push 事件拿不到 origin/main 的 diff（checkout fetch-depth: 1），按既有跳过约定记 skipped；'
        + '双向对账在本地 build.sh 执行',
        'no diff (fetch-depth: 1)');
    }
  } else {
    mode = 'local';
    try {
      branch = git(['symbolic-ref', '--quiet', '--short', 'HEAD']);
    } catch {
      branch = null;
    }
    if (branch && PROTECTED.has(branch)) {
      addCheck('branch-name', true, '受保护分支 ' + branch + ' 跳过（本地不校验）', 'protected branch');
      addCheck('commits', true, '受保护分支 ' + branch + ' 跳过', 'protected branch');
      addCheck('breaking-bang', true, '受保护分支 ' + branch + ' 跳过（本地不校验）', 'protected branch');
    } else {
      checkBranch();
      let subjects = [];
      try {
        subjects = git(['log', '--pretty=%s', 'origin/main..HEAD']).split(/\r?\n/).filter(Boolean);
      } catch {
        try {
          subjects = [git(['log', '-1', '--pretty=%s'])];
        } catch {
          subjects = [];
        }
      }
      checkCommits(subjects, 'commits');
      checkBreakingBang(subjects);
    }
  }
} catch (error) {
  problems.push('执行失败：' + String(error && error.message ? error.message : error));
}

const result = {
  ok: problems.length === 0,
  mode,
  branch,
  checks,
  problems
};

if (process.argv.includes('--json')) {
  console.log(JSON.stringify(result, null, 2));
} else if (result.ok) {
  console.log('PASS check-pr-hygiene mode=' + result.mode + ' branch=' + (result.branch || '-')
    + ' checks=' + result.checks.length);
} else {
  console.error('FAIL check-pr-hygiene mode=' + result.mode + '：');
  for (const p of problems) console.error('  - ' + p);
}
process.exit(result.ok ? 0 : 1);