# 贡献指南（CONTRIBUTING）

> 两件事：**什么信息该写在哪**（事实分层），**改动怎么进主干**（提交与 PR 纪律）。
> 门禁清单与 CI 能力边界见 `docs/ci.md`；已定裁决见 `docs/decisions/`；上游官方值见 `docs/facts/`。

## 1. 事实分层：按「漂移速度」决定写到哪

同一条信息写错地方，比不写更糟——写进长期文档的值会悄悄过期。按漂移速度分四档：

| 事实类型 | 漂移速度 | 归属 | 为什么 |
|---|---|---|---|
| 可机械判定的现状（层序、包内导入、路径存在、token hash、生成块漂移、PR 卫生） | 0（违反即红） | **门禁断言**（`scripts/check-*.mjs`） | 不用记录，违反会自己报警 |
| 上游规范值（MD3 v0_192 官方 token 值、鸿蒙沉浸光感约束原文） | 慢（只在升级上游时变） | **`docs/facts/`**，页首 `upstream:` / `source_url:` / `fetched:` | 版本锚定后值不会自己变；升级时门禁 7 会让旧页变红 |
| 本仓现状（组件清单、依赖层序、token 档数、色角色数） | 快（每次改代码都可能变） | **`node scripts/facts-report.mjs --json`** 现算，**不入库散文/快照** | 存方法不存值，随时可复算 |
| 叙述性说明（为什么这么做、这轮取舍） | 不适用（历史陈述） | **issue / PR body**（+ `docs/decisions/` 只增不改的裁决） | 带上下文与时间，本来就不该被维护 |

落地规则：

1. **能判定的就别写文档**——先想「这条能不能做成门禁」，能就加门禁（并进 `scripts/build.sh` 与 CI）。
2. **上游值必须带版本锚**：`docs/facts/md3-upstream-*.md` 的 `upstream:` 必须等于 token 真源 `kit/src/main/ets/tokens/styles/md3.tokens.json` 的 `upstreamVersion`；两边不一致门禁 7 会红。
3. **本仓现状当场复算**：需要组件数 / 档数 / 版本号时跑 `node scripts/facts-report.mjs --json`，把输出贴 issue，不新增 `repo-structure.md` 这类会漂的页。
4. **裁决只增不改**：`docs/decisions/NNNN-*.md` 每条含「决定 / 背景 / 后果 / 回链 issue」；推翻旧裁决时**新增**一条并在正文回链，不修改历史条目。
5. **事实页与代码同一次提交**：改了上游版本锚或 token 的 `upstreamVersion`，事实页必须在同一笔提交里一起改，否则门禁 7 红在别人机器上。

## 2. 提交与 PR 纪律

- **一 issue 一分支一 PR**：分支名 `^(feat|fix|refactor|docs|ci)/[a-z0-9-]+$`（如 `docs/conventions-facts`），一个 PR 只解决一个 issue（`Closes #N`）。
- **分支内可以高频小提交**，但每笔必须**同域**且**门禁可跑**；不能把「跑到一半会红」的提交推上去当检查点。
- **合并一律 squash**：`gh pr merge --auto --squash`；**明确不用 `--admin`**（不用管理员权限绕过检查）。`main` 的历史保持「一 issue 一条 squash 提交」，可 bisect、可单独 revert。
- **提交信息用 conventional commit**：`^(feat|fix|refactor|docs|ci|chore|perf|test)((.+))?!?: .+`；squash 后主干提交信息来自 **PR 标题**，所以 PR 标题自己就必须合规。
- **只 add 自己改的路径**：`git add <具体路径>`，**禁 `git add -A` / `git add -u`**；`out/`、`docs/snapshots/`、`.dsh-ops/`、`node_modules/`、`oh_modules/` 一律不入库。
- **推之前自己先把十六道门禁跑一遍**（见下；第 16 道要 HAR，跑 `bash scripts/build.sh` 会连带跑），CI 只挡形态不挡编译、第 16 道在 CI 里显式 SKIP。

## 3. 提交前检查清单

```bash
node scripts/check-kit-tokens.mjs --json
node scripts/check-kit-imports.mjs --json
node scripts/check-layer-deps.mjs --json
node .github/scripts/check-json-validity.mjs --json
node .github/scripts/check-doc-paths.mjs --json
node scripts/gen-schemes.mjs --check --json
node scripts/check-facts-version.mjs --json
node scripts/check-pr-hygiene.mjs --json
node scripts/check-layout-stability.mjs --json
node scripts/check-component-purity.mjs --json
node scripts/check-a11y-contrast.mjs --json
node scripts/gen-api-docs.mjs --check --json
node scripts/check-a11y-touch.mjs --json
node scripts/check-release.mjs --json
```

十四条全 exit 0，再跑 `bash scripts/build.sh`（**构建只能本地跑**，CI 没有 DevEco SDK）。涉及材质 / 动效 / 色板观感的改动，PR 里附真机或模拟器的浅色 + 深色截图。

## 4. 改 token 真源要动的三件套

`kit/src/main/ets/tokens/styles/<id>.tokens.json` 任何内容变化（含 `upstreamVersion` 这种元数据字段）都必须同一次提交里：

1. bump `kit/oh-package.json5` 的 `version`（`kit/BuildProfile.ets` 的 `HAR_VERSION` 同步）；
2. 在 `CHANGELOG.md` 写清改了什么（数值改了要逐档说明，纯元数据要写明「数值零变更」）；
3. 重算 `tokens.hash`（`sha256sum <token 文件>`，每风格一条）。

少任何一件，门禁 1 会红。新增风格还需登记 `kit/src/main/ets/tokens/styles.index.json`。

## 5. 目录速查

- `kit/`：HAR 包（`tokens` / `theme` / `atoms` / `molecules` / `organisms` 五层，层序单向，门禁 3 守）。
- `demo/`：唯一消费方，只经 `@arkui-kit/md3` 桶导入。
- `docs/facts/`：上游官方值（版本锚定，门禁 7 守）。
- `docs/decisions/`：裁决（只增不改）。
- `scripts/`：门禁与工具（`facts-report.mjs` 是工具，其余是门禁）；`.github/scripts/`：CI 专用门禁。
- `docs/snapshots/`：本地截图与临时产物，**不入库**。