# 0002 PR-only 流程

## 决定

1. `main` 禁直推（分支保护），一切改动走「分支 → PR → squash 合并」；
2. 合并只用 `gh pr merge --auto --squash`，**明确不用 `--admin`**（不用管理员权限绕过检查）；
3. PR body 必须含 `Closes #N` 或 `Refs #N`；分支名匹配 `^(feat|fix|refactor|docs|ci)/[a-z0-9-]+$`；提交信息匹配 conventional commit；
4. bootstrap 首推（仓库刚建、`main` 还没有远端历史）是一次性例外，之后不再出现。

## 背景

`main` 上的历史必须一 issue 一提交、可 bisect、可单独 revert。直推会让「一条卡对应一条可回滚提交」失效；`--admin` 合并会让 CI 红灯也能进主干，检查形同虚设。
分支内允许高频小提交，但每笔必须同域、门禁可跑；合并时 squash 成一条。

## 后果

- 门禁 `scripts/check-pr-hygiene.mjs` 把上面 2、3 两条做成可执行检查：有 `GITHUB_*` 上下文时校验 PR body / PR 标题 / 分支名；本地降级只校验分支名与提交信息（`--json` 输出）。
- `main` 上的提交信息来自 PR 标题（squash），所以 PR 标题必须自己就是合规的 conventional commit。
- 回滚单位是 `main` 上的一条 squash 提交，不是分支内的某一笔。

## 回链

- issue #10（层级依赖门禁，第一条按此流程合并的卡）
- issue #20（把流程落成 CONTRIBUTING 与卫生门禁）