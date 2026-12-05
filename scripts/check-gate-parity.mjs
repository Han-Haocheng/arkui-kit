#!/usr/bin/env node
/**
 * check-gate-parity.mjs —— 集合一致性校验（#104）：本地 `bash scripts/build.sh` 跑的静态门禁集合
 * 必须与 `.github/workflows/ci.yml` 调的集合**逐项相等**。
 *
 * 为什么要有这一道：本地与 CI 的判据一旦不一致，就会训练出「本地绿 ≠ 能合」。#102 就是实例 ——
 * build.sh 当时只跑 13 道（缺第 4 道 JSON 校验与第 5 道文档路径），实现者本地全绿，推到 CI 才被
 * 第 5 道 doc-paths 判红，白红一轮。这条不变量必须可机械判定，不能靠人记得。
 *
 * 解析口径（只认「直接调用」这一种形状，不做 AST / 不用 YAML 库，零依赖）：
 *   - `scripts/build.sh`：行首为 `node ` 且参数是 `"$REPO_ROOT/<路径>"` 的行（`#` 注释行天然不匹配）；
 *   - `.github/workflows/ci.yml`：行首为 `node ` 且参数是仓内 `.mjs` 路径的行（YAML `#` 注释行同理）。
 *   两边都只收 `.mjs`。若哪天有门禁改成循环 / 变量间接调用，本校验会解析不到 —— 判 FAIL 的
 *   「实跑静态数 == 分段描述数」那一半会先红，提示改描述或改本脚本的解析口径。
 *
 * 白名单（LOCAL_ONLY）：只在 build.sh 跑、CI 里不跑（或不跑判定）的脚本，每条必须写明理由。
 * 白名单是棘轮：条目一旦不再「只在一侧」即判过期 FAIL，不许静默留着。
 *
 * 另一条判据：build.sh 里「共 N 道」的分段描述，其 N 必须等于实跑的静态门禁数 ——
 * 加了门禁却忘改描述同样红（#104 的第 2 点）。
 *
 * 用法：node scripts/check-gate-parity.mjs [--json]
 * 退出码 0=PASS / 1=FAIL。
 */
import { existsSync, readFileSync } from 'node:fs';
import { dirname, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const ROOT = resolve(dirname(fileURLToPath(import.meta.url)), '..');
const BUILD_SH = 'scripts/build.sh';
const CI_YML = '.github/workflows/ci.yml';

const BUILD_RE = /^\s*node\s+"\$REPO_ROOT\/([^"]+\.mjs)"/;
const CI_RE = /^\s*node\s+((?:scripts|\.github\/scripts)\/[A-Za-z0-9._-]+\.mjs)\b/;
// 分段描述「共 N 道」里的 N（第 1–15 道 + 第 17 道这种非连号分段也能如实表达）。
const SEGMENT_RE = /共\s*(\d+)\s*道/;

const LOCAL_ONLY = new Map([
  [
    'scripts/check-package.mjs',
    '第 16 道：判据输入是构建产物 out/har/*.har，GitHub-hosted runner 没有 DevEco / hvigor、不构建；' +
      'CI 的 step 16 只守脚本存在并打印 SKIP（docs/ci.md §5、§7）',
  ],
  [
    'scripts/check-gate-parity.mjs',
    '本校验自身：它守的正是「本地 == CI」这条不变量，放在 build.sh 的 1/5 段尾即可；' +
      '要让它也进 CI 就得给 CI 再加一道 step，等于把 17 道门禁变成 18 道',
  ],
]);

function collect(relPath, re) {
  const abs = resolve(ROOT, relPath);
  if (!existsSync(abs)) return { path: relPath, ok: false, found: [] };
  const text = readFileSync(abs, 'utf8');
  const found = [];
  text.split('\n').forEach((line, index) => {
    const m = re.exec(line);
    if (m) found.push({ script: m[1], line: index + 1 });
  });
  return { path: relPath, ok: true, found, text };
}

function uniqueScripts(found) {
  const map = new Map();
  for (const item of found) {
    if (!map.has(item.script)) map.set(item.script, item.line);
  }
  return map;
}

function main() {
  const json = process.argv.includes('--json');
  const problems = [];

  const build = collect(BUILD_SH, BUILD_RE);
  const ci = collect(CI_YML, CI_RE);
  for (const side of [build, ci]) {
    if (!side.ok) problems.push(`${side.path} 不存在（集合无从比对）`);
  }
  if (problems.length > 0) return report(json, { problems });

  const buildSet = uniqueScripts(build.found);
  const ciSet = uniqueScripts(ci.found);

  // 1) CI 调了、本地没跑 —— #102 的形状，最该拦的一种。
  for (const [script] of ciSet) {
    if (!buildSet.has(script)) {
      problems.push(
        `CI 调用了但 build.sh 没跑：${script}（${CI_YML}:${ciSet.get(script)}）—— 本地漏跑就会「本地绿、CI 红」白红一轮`,
      );
    }
  }
  // 2) 本地调了、CI 没跑 —— 要么加进 ci.yml，要么登记进白名单并写清理由。
  for (const [script] of buildSet) {
    if (ciSet.has(script)) continue;
    if (LOCAL_ONLY.has(script)) continue;
    problems.push(
      `build.sh 调用了但 CI 没跑：${script}（${BUILD_SH}:${buildSet.get(script)}）—— 要么加进 ${CI_YML}，要么登记进白名单并写明为什么它是本地独有`,
    );
  }
  // 3) 白名单过期：条目必须真的只在 build.sh 一侧。
  for (const [script, why] of LOCAL_ONLY) {
    if (!buildSet.has(script)) {
      problems.push(`白名单过期：${script} 已不在 ${BUILD_SH} 里（当年理由：${why}）`);
    } else if (ciSet.has(script)) {
      problems.push(`白名单过期：${script} 现在两边都跑，豁免必须删除`);
    }
  }
  // 4) 被调用的脚本必须真实存在（改名 / 挪目录时点名，而不是静默少一道）。
  for (const script of new Set([...buildSet.keys(), ...ciSet.keys()])) {
    if (!existsSync(resolve(ROOT, script))) {
      problems.push(`被调用的门禁脚本不存在：${script}`);
    }
  }
  // 5) 分段描述「第 1–N 道」的 N == 实跑静态门禁数。
  const staticScripts = [...buildSet.keys()].filter((script) => !LOCAL_ONLY.has(script));
  const segment = SEGMENT_RE.exec(build.text ?? '');
  const declared = segment ? Number(segment[1]) : null;
  if (declared !== null && declared !== staticScripts.length) {
    problems.push(
      `${BUILD_SH} 的分段描述写「共 ${declared} 道」，但实跑静态门禁是 ${staticScripts.length} 道 —— 加/删门禁时忘了改描述`,
    );
  }

  if (problems.length > 0) {
    return report(json, { problems, buildSet, ciSet, staticScripts, declared });
  }
  const exempt = [...LOCAL_ONLY.keys()].filter((script) => buildSet.has(script));
  if (json) {
    console.log(
      JSON.stringify(
        {
          ok: true,
          build: [...buildSet.keys()],
          ci: [...ciSet.keys()],
          static: staticScripts.length,
          declared,
          exempt: exempt.map((script) => ({ script, why: LOCAL_ONLY.get(script) })),
          problems: [],
        },
        null,
        2,
      ),
    );
  } else {
    console.log(
      `PASS check-gate-parity build=${buildSet.size} ci=${ciSet.size} static=${staticScripts.length} declared=${declared} exempt=${exempt.length} (${exempt.join(', ')})`,
    );
  }
  return 0;
}

function report(json, ctx) {
  const { problems } = ctx;
  if (json) {
    console.log(
      JSON.stringify(
        {
          ok: false,
          build: ctx.buildSet ? [...ctx.buildSet.keys()] : [],
          ci: ctx.ciSet ? [...ctx.ciSet.keys()] : [],
          static: ctx.staticScripts ? ctx.staticScripts.length : 0,
          declared: ctx.declared ?? null,
          problems,
        },
        null,
        2,
      ),
    );
  } else {
    console.log(`FAIL check-gate-parity problems=${problems.length}`);
    for (const problem of problems) console.log(`  - ${problem}`);
  }
  return 1;
}

process.exitCode = main();
