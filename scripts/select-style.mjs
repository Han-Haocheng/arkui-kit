#!/usr/bin/env node
/**
 * select-style.mjs —— **已退场（S6b-3 起）**：风格选择 + 生成链已整体拆除。
 *
 * 历史职责（已删）：按 --template md3|harmony|dual 生成 demo 的四件配置文件、适配层
 * （adapters/kit.generated.ets）、风格门面（facade.generated.ets）、底栏 nav.generated.ets 与
 * main_pages.json，并提供 --print-adapters / --check 两档（第 17 道曾消费）。
 *
 * 为什么文件还在（不是生成链残留）：
 *   1. 调用面已空：demo/build.sh 自 S6b-3 起不再调本脚本（四件配置与 nav 均转手工维护终态），
 *      ci.yml 零引用，仓根 scripts/build.sh 只余注释；
 *   2. ADR 引用只增不改：docs/decisions/0010-multi-package-styles.md 等历史判决以
 *      `scripts/select-style.mjs` 形式引到本文件，删文件会让第 5 道（文档路径死链）转红
 *      （实测 6 处：ADR 0010 ×4 + docs/handover.md + docs/ci.md）；本文件因此保留为
 *      **零职责占位**，不含任何生成分支。
 * 本文件不得再新增生成逻辑；要恢复切模板能力请先过裁决（ADR 0012 决定 3/7 与 #7594608150 RC-2）。
 *
 * 用法：本脚本已无可用参数；被调用即 exit 2 并打印本说明（无参数或 --help 时只打印说明）。
 */
const WHY = 'select-style 生成链已退场（S6b-3 / #7594608150 RC-2）：四件配置与 nav 为手工维护终态，'
  + 'demo/build.sh 不再调用本脚本。';
if (process.argv.length <= 2 || process.argv.includes("--help")) {
  console.log(WHY);
  process.exit(0);
}
console.error('FAIL select-style: ' + WHY + ' 本文件是零职责占位，不接受 --template / --check / --print-adapters。');
process.exit(2);
