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
2. **上游值必须带版本锚**：`docs/facts/md3-upstream-*.md` 的 `upstream:` 必须等于 token 真源 `packages/md3/kit/src/main/ets/tokens/styles/md3.tokens.json` 的 `upstreamVersion`；两边不一致门禁 7 会红。
3. **本仓现状当场复算**：需要组件数 / 档数 / 版本号时跑 `node scripts/facts-report.mjs --json`，把输出贴 issue，不新增 `repo-structure.md` 这类会漂的页。
4. **裁决只增不改**：`docs/decisions/NNNN-*.md` 每条含「决定 / 背景 / 后果 / 回链 issue」；推翻旧裁决时**新增**一条并在正文回链，不修改历史条目。
5. **事实页与代码同一次提交**：改了上游版本锚或 token 的 `upstreamVersion`，事实页必须在同一笔提交里一起改，否则门禁 7 红在别人机器上。

## 2. 提交与 PR 纪律

- **一 issue 一分支一 PR**：分支名 `^(feat|fix|refactor|docs|ci)/[a-z0-9-]+$`（如 `docs/conventions-facts`），一个 PR 只解决一个 issue（`Closes #N`）。
- **分支前缀只标改动类型，不承载 breaking**：破坏性（对外 API / token 键名 / 版本语义）一律用提交信息的 `type(scope)!: …` + `CHANGELOG.md` 的 `### Breaking` 表达，分支名只取 `feat|fix|refactor|docs|ci`（`#71` 的 `refactor/remove-md3-aliases` + `refactor(kit)!:` 是正确形态，不是妥协）。这两侧由第 8 道门禁的 `breaking-bang` **双向对账**守住（只偏一边即红），不靠人自觉。
- **分支内可以高频小提交**，但每笔必须**同域**且**门禁可跑**；不能把「跑到一半会红」的提交推上去当检查点。
- **合并一律 squash**：`gh pr merge --auto --squash`；**明确不用 `--admin`**（不用管理员权限绕过检查）。`main` 的历史保持「一 issue 一条 squash 提交」，可 bisect、可单独 revert。
- **提交信息用 conventional commit**：`^(feat|fix|refactor|docs|ci|chore|perf|test)((.+))?!?: .+`；squash 后主干提交信息来自 **PR 标题**，所以 PR 标题自己就必须合规。
- **只 add 自己改的路径**：`git add <具体路径>`，**禁 `git add -A` / `git add -u`**；`out/`、`docs/snapshots/`、`.dsh-ops/`、`node_modules/`、`oh_modules/` 一律不入库。
- **推之前自己先把十七道门禁跑一遍**（见下；第 16 道要 HAR，跑 `bash scripts/build.sh` 会连带跑），CI 只挡形态不挡编译、第 16 道在 CI 里显式 SKIP。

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
node scripts/check-variant-map.mjs --json
node scripts/check-contract.mjs --json
```

上面十六条（第 1–15 道与第 17 道）全 exit 0，再跑 `bash scripts/build.sh`——它会连带跑第 16 道 `check-package`（判据输入是 HAR 产物，**CI 里 SKIP**；构建只能本地跑，CI 没有 DevEco SDK）。动了 `@arkui-kit/harmony` 时另跑 `bash packages/harmony/build.sh`（只出 HAR，同样只能本地，CI 只有 SKIP 占位；环境前提见 `docs/ci.md` §10）。涉及材质 / 动效 / 色板观感的改动，PR 里附真机或模拟器的浅色 + 深色截图。

**门禁调用只许留在 `scripts/build.sh`**（与 `.github/workflows/ci.yml`）：`scripts/check-gate-parity.mjs` 按「行首 `node ` + 仓内 `.mjs` 路径」解析这两处，两个集合不等即 FAIL 并点名缺在哪一侧（口径见 `docs/ci.md` §1.1）。`packages/md3/build.sh` / `packages/harmony/build.sh` / `demo/build.sh` 一律**零门禁调用**——把 `node scripts/check-*.mjs` 加进它们只会让集合对不上；而且 `demo/build.sh` 在 harmony 落地态也要能跑，那里第 2/3/14 道判据本来就红。

**三个工程各一个构建入口**，互不影响：`bash scripts/build.sh`（整链：17 道门禁 + md3 HAR + demo HAP，`BUILD_MODE=release` 只作用于 HAR）、`bash packages/harmony/build.sh`（只出 harmony HAR，不出 HAP、不签名、不上设备）、`bash demo/build.sh`（只出 HAP，消费已构建的预编译 HAR）。只想要一个 md3 HAR 时用 `bash packages/md3/build.sh`。

## 4. 改 token 真源要动的三件套

`packages/md3/kit/src/main/ets/tokens/styles/<id>.tokens.json` 任何内容变化（含 `upstreamVersion` 这种元数据字段）都必须同一次提交里：

1. bump `packages/md3/kit/oh-package.json5` 的 `version`（`packages/md3/kit/BuildProfile.ets` 的 `HAR_VERSION` 同步）；
2. 在 `CHANGELOG.md` 写清改了什么（数值改了要逐档说明，纯元数据要写明「数值零变更」）；
3. 重算 `shared/tokens.hash`（`sha256sum <token 文件>`，每风格一条）。

少任何一件，门禁 1 会红。新增风格还需登记 `packages/md3/kit/src/main/ets/tokens/styles.index.json`。

## 5. 包声明与发布用 release 构建

`packages/md3/kit/oh-package.json5` 的三条口径（#80 取证后定下来的，**别凭现象改字段**）：

1. `main` **必须保留**：官方 oh-package.json5 模块级字段表把它列为**必选**（「指定加载的入口文件」，省略时默认 `Index.ets`），它指**源码入口**；`types` 才是可选。
2. `types` **不在源清单声明**：它指向的 `Index.d.ets` 只在构建期生成。包内清单由 hvigor 写成 `"types": "Index.d.ets"`（字节码 HAR 里只有 `.d.ets` + `ets/modules.abc` + token + `src/main/module.json`），由门禁 16 的判据 4 对账。
3. **不声明 `files`**：ohpm 官方字段表里没有这个字段（只有 `oh-exports`，ohpm 6.1.1.816 起）；HAR 打包裁剪走 `packages/md3/kit/build-profile.json5` 的 `buildOption.packingOptions.asset.include/exclude` 或模块根 `.ohpmignore` / `.gitignore`。

发布用 release 构建（演练默认是 debug——官方缺省对 HAR 也是 debug）：

```bash
BUILD_MODE=release bash scripts/build.sh   # 等价 -p buildMode=release，只作用于 kit HAR
```

产物 `module.json` 为 `debug=false buildMode=release`，门禁 16 的 debug warn 归零；`demo` HAP 是本地演示宿主、不发布，仍按 debug 构建。

## 6. 目录速查

- `packages/core/kit-core/`：契约骨架包 `@arkui-kit/core`（HAR，只出 `KitMode` / `KitCaps` / `KitConfig` / `KitTemplateInfo` 与中性数据接口，**不含组件**；依赖方向 core ← 模板包 ← demo）。
- 仓根 `build-profile.json5` / `hvigorfile.ts` / `hvigor/` / `AppScope/`：**伞工程**（ADR 0011 追加节），只服务 DevEco Studio 索引与本地多 product 调试，`modules[].srcPath` 指到既有模块目录，不另存源码。
- `packages/md3/kit/`：HAR 包（`tokens` / `theme` / `atoms` / `molecules` / `organisms` 五层，层序单向，门禁 3 守）。
- `packages/harmony/`：第二个包（`@arkui-kit/harmony`，独立 hvigor 工程，`runtimeOS: HarmonyOS`）；本地 `bash packages/harmony/build.sh`，CI 只 SKIP。
- `packages/md3/build.sh` / `packages/harmony/build.sh` / `demo/build.sh`：三个工程的单包入口；**编号门禁只在 `scripts/build.sh`**（见 §3）。
- `shared/`：跨包真源——`contract/index.contract.json`（两包接口契约，人工维护、不从 md3 生成）、`theme/harmony/`（鸿蒙风格 token 真源）、`version.json`（两包版本锁步的单一真源）、`tokens.hash`。
- `demo/`：唯一可运行宿主（独立 HAP 工程，源码模块在 `demo/entry/`），只经 `@arkui-kit/md3` 桶导入（切模板后是 `@arkui-kit/harmony`）。
- `docs/facts/`：上游官方值（版本锚定，门禁 7 守）。
- `docs/decisions/`：裁决（只增不改）。
- `scripts/`：门禁与工具（`facts-report.mjs` 是工具，其余是门禁）；`.github/scripts/`：CI 专用门禁。
- `docs/snapshots/`：本地截图与临时产物，**不入库**。

## 7. 三包与三个子工程（md3 / harmony / core + demo）

- 三包 + 一个 demo、三个子工程（ADR 0011）：`packages/md3/`（`@arkui-kit/md3`，`runtimeOS: OpenHarmony`）、`packages/harmony/`（`@arkui-kit/harmony`，`runtimeOS: HarmonyOS`）、`packages/core/`（`@arkui-kit/core`，契约骨架、无组件）、`demo/`（HAP，`runtimeOS` 由 `scripts/select-style.mjs` 按模板写）；`runtimeOS` / `compileSdkVersion` 是 **product 级**配置——可在同一个伞工程的 `products[]` 里按 product 各声明一份（ADR 0010 §9.1 更正了旧表述），三个子工程仍各自保留入口；entry HAP 模块必须落在工程根内（hvigor `00306052`）。
- 接口以 `shared/contract/index.contract.json` 为**人工维护的单一源**（不从 md3 生成）；harmony 包每进一个组件，同笔更新 contract 与 `docs/api`。
- **鸿蒙包禁自绘**（ADR 0010 §6）：只调官方组件参数 / 样式属性；禁 `Canvas` / `Path` / `Shape` 等绘制、禁 `.overlay(builder)` 自绘状态层、禁 `.contentModifier` 换内容树、禁 `.drawModifier`。第 10 道门禁的第二维守它（只扫 `packages/harmony/`，剥注释与字符串后判红）。用容器拼装仿造控件静态判不出来，只 WARN `@Builder` 数量，靠人审。
- 三个构建入口互不影响：`bash scripts/build.sh`（md3 的 17 道门禁 + HAR + demo HAP）、`bash packages/harmony/build.sh`（harmony HAR，不安装、不上设备）、`bash demo/build.sh`（只出 HAP，消费已构建的预编译 HAR）。
- 版本锁步（三包全等）：`@arkui-kit/md3` / `@arkui-kit/harmony` / `@arkui-kit/core` 同版本（当前 **0.21.0**）、单一 `shared/version.json` 为源；只 bump 一个包等同于分叉，第 14 道门禁断言 `shared/version.json` 的 `version` 与 `packages` 三包版本全等、各版本源等于登记值，一包不同步即 FAIL。
- **仓根伞工程**（`docs/decisions/0011-project-structure.md` 的追加节）：`build-profile.json5` 的 `products` 四个（`default` / `harmony` / `md3_harmony` / `dual`），`modules[].srcPath` 指向 `packages/md3/kit` / `packages/core/kit-core` / `packages/harmony/kit-harmony` / `demo/entry`，真实模块位置未变；用 DevEco Studio 打开**仓根**。两条硬约束：必须有一个叫 `default` 的 product（否则 `00303040`）、所有模块必须解析到同一份 `hvigor-ohos-plugin`（否则 `00308018`）；伞工程必须用 DevEco 自带 hvigor（`UMBRELLA_HVIGOR_HOME`，cmdline-tools 报 `00302013`）。
- **dual 装配档**：`node scripts/select-style.mjs --template dual` 让 demo 同时消费两包 HAR（`installed=[md3,harmony]`）；dual 的 HAP 由伞工程 `-p product=dual -p module=demo@default assembleHap` 产出；运行期切风格写 `kit.style`，`KIT_CAPS.styleSwitch` 仅 dual 为 true。切换模板后必须重跑 `ohpm install --all`（`bash demo/build.sh` 已含）。
- 接口契约：`shared/contract/index.contract.json` 是人工维护的单一源，第 17 道 `check-contract.mjs` 判它与两包 `Index.ets` 具名导出集、`docs/api` / `docs/api-harmony` 组件页三方一致；`notProvided` 的差集与 `counts` 也必须对得上。
- **第 17 道的四条判据（A + C1–C4）**：A = `demo/templates.json` 的 `installed` == demo 的 `@arkui-kit/*` 依赖集（适配层 import ⊆ 依赖集）；C1 = 门面 import 集 ⊆ `installed`；C2 = `installed` 每包都被门面 import；C3 = 门面 `kitFaceStyle` 分支只指向 `installed`；C4 = 伞工程 `dual` product 存在、`runtimeOS=HarmonyOS` 且模块覆盖 `md3` + `kit_harmony`。
- CI 不编 harmony（ADR 0010 §3）：`.github/workflows/ci.yml` 只有显式 SKIP 的占位 step；本机 SDK 版本与 hvigor 内置版本不匹配的现状与依据见 `docs/ci.md` §10。
