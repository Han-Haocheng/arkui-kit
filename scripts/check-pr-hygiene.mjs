#!/usr/bin/env node
/**
 * check-pr-hygiene.mjs —— PR 卫生门禁：关联 issue、分支命名、提交信息（conventional commit）。
 *
 * 三种模式（按环境自动选，不靠参数）：
 *   - pull_request（GITHUB_EVENT_NAME=pull_request）：PR body 必须含 Closes #N 或 Refs #N；
 *     分支名（head.ref）必须匹配 ^(feat|fix|refactor|docs|ci)/[a-z0-9-]+$；
 *     PR 标题必须匹配 conventional commit（squash 后 main 上的提交信息就是 PR 标题）。
 *   - push（GITHUB_EVENT_NAME=push）：逐条校验 event.commits 的首行；分支名同样校验，
 *     但 refs/heads/main 与 refs/heads/master 跳过（squash 合并已过 PR 门禁）；tag 推送跳过。
 *   - 本地降级（无 GITHUB_*）：只校验当前分支名 + 相对 origin/main 的提交首行；main 上整体跳过。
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
const ISSUE_RE = /(?:^|\s)(?:Closes|Refs)\s+#\d+/;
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

try {
  if (eventName === 'pull_request' || eventName === 'pull_request_target') {
    mode = 'pull_request';
    const pr = (event && event.pull_request) || {};
    branch = pr.head && pr.head.ref ? pr.head.ref : (process.env.GITHUB_HEAD_REF || null);
    const body = pr.body || '';
    const title = pr.title || '';
    addCheck('issue-link', ISSUE_RE.test(body),
      'PR body 必须含 Closes #N 或 Refs #N（关联 issue，合并后自动关闭）');
    checkBranch();
    checkCommits([title], 'commits');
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