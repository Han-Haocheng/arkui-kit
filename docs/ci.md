# CI 与门禁

> 一句话：CI 只跑「不装 DevEco 也能判定」的十七道轻门禁（第 16 道要构建产物，CI 里显式 SKIP）；**编译、真机渲染、材质与动效观感一律不在 CI 里**，鸿蒙包（`@arkui-kit/harmony`）更只在本地编译（ADR 0010 §3，CI 里同样只有一个显式 SKIP 的占位 step）。

## 1. 这套 CI 是什么

- 触发：`push` 与 `pull_request`；同一分支连推时取消上一轮（`concurrency.cancel-in-progress`）。
- 运行环境：`ubuntu-latest` + Node 20（`actions/setup-node@v4`），`permissions: contents: read`（只读，不改仓、不发评论）。
- 形状：一个 job `light-gates (no build)`，十七个门禁 step + 1 个鸿蒙包构建占位 step（第 16 道与鸿蒙占位都只做脚本存在守卫并打印 SKIP，判据不在这里跑）；后面的 step 用 `if: ${{ !cancelled() }}` 而不是被前一个红短路，**一轮就能看到全部红点**。
- 耗时：本地十六道纯静态门禁全跑约 700 ms（含 16 次 node 启动 + 1 次集合校验启动；第 16 道要构建产物，在 `scripts/build.sh` 的 3/5 步跑，不计入），CI 上主要成本是 checkout + setup-node，目标 < 2 分钟，job 超时上限 5 分钟。
- 定义文件：`.github/workflows/ci.yml`；**本地等价入口是 `scripts/build.sh` 的「1/5 静态门禁」段**（跑满同样这 16 道，段尾再跑一次集合校验；另加构建后自动跑的第 16 道，见 §5）。两边集合必须相等的理由与判法见 §1.1。

| # | 门禁 | 命令 | 挡什么 | 红了怎么修 |
|---|---|---|---|---|
| 1 | token 数值源 hash + 跨风格键集 + 鸿蒙副本防漂移 | `node scripts/check-kit-tokens.mjs --json` | 改了 token 数值却没 bump 版本、没更新 hash、没写 CHANGELOG；新风格没登记进 `packages/md3/kit/src/main/ets/tokens/styles.index.json` 的静默分叉；**某风格的键集与默认风格不一致**（少/多键、`schemaVersion` 不同——`#47` 起逐条比键路径，`schemes` 段豁免）；**鸿蒙包 token 副本与真源分叉**（`packages/harmony/kit-harmony/src/main/ets/tokens/styles/harmony.tokens.json` 与 `shared/theme/harmony/harmony.tokens.json` 必须除顶层 `name` / `style` 外逐键相等，波 3a / #149——两份手维护的表一分叉，两个包的同名 token 就会在设备上出不同颜色） | bump `packages/md3/kit/oh-package.json5` 的 version → 写 CHANGELOG → 确认后更新 `shared/tokens.hash`；键集不一致就补齐两条 token 的同一组键，别放宽断言；鸿蒙副本分叉就按真源重拷、只把顶层 `name` / `style` 改成本包名（`harmony`），别只改一边的数值 |
| 2 | 导入边界 | `node scripts/check-kit-imports.mjs --json` | kit 包内 import 越出模块根；消费方相对路径引 kit 源码；`@arkui-kit/md3/atoms/...` 深路径 | 改成 `from '@arkui-kit/md3'`，或把引用点收进 kit 内部 |
| 3 | 层级依赖方向 | `node scripts/check-layer-deps.mjs --json` | 向上依赖（theme→atoms、atoms→molecules/organisms 等）、kit 引 demo、demo 绕过 `@arkui-kit/md3` 摸源码、`export *` | 把 import 换成同层或向下的目标；demo 一律 `from '@arkui-kit/md3'` |
| 4 | JSON / JSON5 可解析 | `node .github/scripts/check-json-validity.mjs --json` | 资源 JSON、`build-profile.json5`、`main_pages.json` 等写坏（多一个尾逗号、少一个括号） | 报错行有 `文件:行:列`，照行修 |
| 5 | 文档路径存在 | `node .github/scripts/check-doc-paths.mjs --json` | README / docs（递归，含 `docs/facts/`、`docs/decisions/`）/ ATOMIC 里反引号写的仓内路径指向已不存在的文件（文档漂移） | 改文档里的路径，**不放宽门禁** |
| 6 | 色板生成块漂移 | `node scripts/gen-schemes.mjs --check --json` | `tokens.schemes` 与 `AppTheme.ets` 生成块不一致（改了 tokens 没重跑生成，或生成块被手改） | 跑 `node scripts/gen-schemes.mjs` 重新生成，别手改生成块 |
| 7 | 事实页上游版本 | `node scripts/check-facts-version.mjs --json` | `docs/facts/md3-upstream-*.md` 的 `upstream:` 与 token 真源的 `upstreamVersion` 不一致（上游升级后旧事实页静默过期） | 两边一起改：事实页 front-matter + token 的 `upstreamVersion`，并同步 `shared/tokens.hash` |
| 8 | PR 卫生 | `node scripts/check-pr-hygiene.mjs --json` | PR body 缺 issue 关联——GitHub 官方关闭关键词（`close`/`closes`/`closed`、`fix`/`fixes`/`fixed`、`resolve`/`resolves`/`resolved`，大小写不敏感、关键词后允许冒号与标点）后跟 `#N`，本仓另沿用 `Refs #N` 作非关闭关联，没有关键词的裸 `#87` 不算关联（#98）；分支名不在 `^(feat|fix|refactor|docs|ci)/[a-z0-9-]+$`；提交信息不是 conventional commit；**「破坏性只由 `!` 表达」也不再只是文档声明**——本地模式把 `origin/main...HEAD` 的提交首行 `type(scope)!:` 与 `CHANGELOG.md` 里 `### Breaking` 段的增行做**双向对账**，只偏一边即红（`breaking-bang` 点名缺哪边）；PR / push 事件因 `fetch-depth: 1` 拿不到 diff，按既有跳过约定记 `skipped` | 补 issue 关联 / 按规范重建分支名 / 改 PR 标题（squash 后它就是主干提交信息）；`!` 与 `### Breaking` 只偏一边就补另一边（**不放宽判据**，也别指望人工打的 `breaking` 标签兜底） |
| 9 | 布局稳定性 | `node scripts/check-layout-stability.mjs --json` | 尺寸链缺宽 / 缺高的 `Stack` 里直接放 `.width('100%')` / `.height('100%')` 子节点：百分比按父尺寸解析、`Stack` 尺寸又取最大子节点，父子互决，按压多挂一层状态层就把按钮 / 菜单行 / 导航项撑大挤开邻居（#33） | 状态层 / 遮罩改 `.overlay()`（不进布局），或给 `Stack` 补确定的 `.width` / `.height` |
| 10 | 组件纯度 | `node scripts/check-component-purity.mjs --json` | 组件目录（`atoms`/`molecules`/`organisms`）出现风格判断：`harmony-next` 风格 id、`style()`、`AppTheme.style` / `styleId`、`curves.`、`fontFamily(`、`ImmersiveStyle.`、`uiMaterial`、`overlayMode`；**第二维（#133）**：鸿蒙包 `packages/harmony/` 出现自绘——`Canvas`/`Path`/`Shape`/`Circle`/`Ellipse`/`Rect`/`Polyline`/`Polygon` 图形绘制、`.overlay(...)` 自绘状态层/焦点环/指示条、`.contentModifier(...)` 换内容树、`.drawModifier(...)` | 改成读 `AppTheme` 的语义入口：状态层 `AppTheme.stateLayer*`、曲线 `AppTheme.easing(name)`、材质走 `AppMaterial`、层级线/阴影走 `AppTheme.levelDividerWidth` / `levelShadow` / `dividerColorIn`；`theme/` 与 `tokens/` 是白名单（分发与数值真源本来就该出现这些词） |
| 11 | 语义色对比度 | `node scripts/check-a11y-contrast.mjs --json` | 两套风格 × 明暗的语义色对低于 WCAG 2.x 门槛：正文（onSurface/surface、onSurfaceVariant/…、onPrimary/primary、onSecondaryContainer/…、onErrorContainer/surface 等）< 4.5，大字与图形（`outline/surface#control`、`error/surface#graphic`、primary/surface、inversePrimary/inverseSurface）< 3.0；半透明前景按 `#AARRGGBB` 合成到底色再算。也挡：新增 pair 没登记 `consumers`、注册的消费者行已搬走、token 静默变化导致基线比率漂移超 `max(0.05, 2%·ratio)`、基线条目腐烂（stale/过期/指向已移出判定的对）、`meta.entriesCeiling` 被突破、季度复审日期过期 | 先确认是不是取错了角色；确实是官方色缺陷就登记进 `scripts/a11y-contrast-baseline.json`（只降不升；每条必须带 `consumers` + `issue` + `expiresAt` + `why`，合成后仍不达标还要 `assumption`）并在 issue 里裁决；没有消费点的对按 `skipped(no-consumer)` 处理、不许进基线；修好 token 后删对应条目（stale 现在**会红**），并可给门禁加 `--strict` 改回硬红 |
| 12 | 公开 API 文档漂移（两包） | `node scripts/gen-api-docs.mjs --check --json` | `docs/api/`（md3）与 `docs/api-harmony/`（鸿蒙包）**各自**与自己包的组件源码不一致（同一份解析与渲染跑两遍；`--pkg kit|harmony` 只处理一包，缺省两包都跑、任一包漂移即 FAIL）：源码改了没重跑生成、文档被手改、组件删了但页面还在、或某组件的 props / slot 事件声明数与文档表行数不等（`problems[]` 里给「源码 N 条，文档 M 行」）。也挡「解析器遇到不认识的成员静默跳过」——不可靠的组件整体标 `TODO` 并进 `skipped[]`，漂移照样红；也挡 `@Link` / `@ObjectLink` 槽位**静默为空**与**口径失源**：`links=0` 是 ADR 0008 的 by-design，输出 `links=0 (by-design, ADR 0008)` + `binding=unidirectional` + 2 条 WARN（#83）；绑定口径被做成**不变量**——ADR 0008 的 `binding: unidirectional` 标记行必须存在（缺 → `binding-adr-missing` 红），源码 `@Link|@ObjectLink` 计数必须为 0（`--require-links` / `API_DOCS_REQUIRE_LINKS=1` 在 by-design 下**直接 FAIL 并提示「先改 ADR」**，记 `link-no-sample`），二者不一致 → `binding-contradicts-adr` 红；文档行漏写 `@Link` 装饰器（`link-decorator`）或漏写「无默认值」（`link-default`）同样红 | 跑 `node scripts/gen-api-docs.mjs` 重新生成（只重生成一包加 `--pkg <id>`）；若该组件被标 `TODO`，把成员写法收敛到 `@Prop name: T = 默认值;`，或扩展 `scripts/gen-api-docs.mjs` 的解析规则；要动双向绑定就先改 `docs/decisions/0008-unidirectional-binding-only.md` 的 binding marker（改判或新增 ADR 收窄它）并同笔改 `docs/arkui-kit-spec.md` §4.0，再补 `@Link` 样本（默认值列「无默认值」、装饰器列 `@Link`、示例带父级 `@State` + `$x`）；只加 `@Link` 不改 ADR 会被判 `binding-contradicts-adr` |
| 13 | 无障碍触控热区 + 标签 + 键盘可达 + 角色状态语义 | `node scripts/check-a11y-touch.mjs --json` | kit 组件里**可点元素**（链式修饰上出现 `onClick` / `onTouch` / `onChange` / `onSubmit` 的那个元素）的源码声明尺寸 < 48vp，或没有 `accessibilityText` / `accessibilityDescription`，或**可点元素没有键盘入口**（链上缺 `.focusable(...)` / `.onKeyEvent(...)`，`kind: 'keyboard'`，#89）；或**可开关 / 可选中 / 可调值的组件缺角色或状态语义**（`kind: 'role'`，#128：文件里没有 `.accessibilityRole(...)`，或没有该组件该有的状态调用——开关 / 复选是 `.accessibilityChecked(...)`、单选与页签是 `.accessibilitySelected(...)`、滑块是 `.accessibilityStateDescription(...)`；强制集是脚本里登记的 7 个组件 `Switch` / `Checkbox` / `Radio` / `Slider` / `Chip` / `SegmentedControl` / `Tabs`，**探针命中（声明了 `selected` / `checked` / `activeIndex` / `selectedIndex` 这类 `@Prop` 且有可点元素）却既没登记、也没写进 `SELECTION_OUT_OF_SCOPE` 的组件同样红**）；也挡：处理器挂在 `hitTestBehavior(HitTestMode.None)` 上（点了不响应）、新增缺口没登记 `consumers`、基线条目 stale（缺口补上了还挂着）、`expiresAt` 过期、`meta.entriesCeiling` 被突破、元素或处理器删改导致基线腐烂；一维已判 >= 48vp、另一维只有 `100%` / `.layoutWeight` 时记 `parentDetermined`（由父级/兄弟决定，是明确判定，**不**算 `unjudged`） | 宽和高都要写下界：`.constraintSize({ minWidth: touchMin(), minHeight: touchMin() })`——用 `constraintSize` 最小值、不把 `width` 写死（`.layoutWeight` 的元素仍自适应伸展，不锁死布局）；或补 `.accessibilityText(...)`、`.focusable(...)` / `.onKeyEvent(...)`（键盘维只判「元素在不在焦点链里」，键位顺序与焦点环**只能人测**）；角色维就补两行 `.accessibilityRole(AccessibilityRoleType.<SWITCH|CHECKBOX|RADIO|SLIDER|TABS|BUTTON>)` + 状态调用（`accessibilityChecked` / `accessibilitySelected` / `accessibilityStateDescription`），**`accessibilityText` 一律保留、不许用角色替换文案**；历史缺口登记进 `scripts/a11y-touch-baseline.json`（`issue` + `expiresAt` + `why` + `consumers`，只许缩小）。**不要**把 48 改小：本仓按 HarmonyOS 口径取 48，WCAG 2.5.8 的 24 只是 AA 下限 |
| 14 | 发布治理一致性 | `node scripts/check-release.mjs --json` | 版本串分叉：单一真源 `shared/version.json` 的 `version` 与 `packages` 两包版本不等（锁步）；`packages/md3/kit/BuildProfile.ets` 的 `HAR_VERSION` / 两包 `oh-package.json5` 的 `version` / `CHANGELOG.md` 顶部版本锚（同源面再加 demo lock 里对应包的 `version`——布局 P3 / #170 删掉第二个 app 后只剩 `demo/entry` 一处，与 `docs/api` 的版本标注）与 `shared/version.json` 登记值不等；版本**降级**（当前版本低于 CHANGELOG 已记录的发布版本或 bump 声明的目标）；`@deprecated` 与 `DEPRECATIONS.md` 不对应（新增未登记 / 已移除仍挂 stale / 符号或文件对不上 / 状态与计划版本矛盾）；也挡 CHANGELOG 顶部 `[Unreleased]` 段没有版本锚 | 把版本串一起改齐（四处同一次提交），降级就改回不低于历史最大值；废弃项在源码与 `DEPRECATIONS.md` 里同步增删；顶部补一行 `> 当前版本：x.y.z`。过期废弃项（`overdue`）与 CHANGELOG 结构缺陷默认只 warn，`--strict` 转红——**不要**为绿删条目或放宽判据 |
| 15 | 变体映射表 + spec 契约 | `node scripts/check-variant-map.mjs --json` | `docs/variants.md` 与组件源码脱节：表里的组件行与 `packages/md3/kit/src/main/ets/{atoms,molecules,organisms}` 的 `export struct` 枚举不一致（多一行 / 少一行 / 改名）、同一组件写两遍、「MD3 对应 / harmony-next 差异 / 限制或只能人测项」三列留空（只写 `-` / `—` 也算空）、表头缺列；**spec 段（#88）**：`docs/arkui-kit-spec.md` §4 每节的 `props` / `事件` 两行与源码不一致（已实现字段改名 / 多一个 / 少一个；源码侧取 `docs/api/kit-*.md` 的 props / slot / 事件，第 12 道保证它是源码的逐字节投影），未落地的组件或字段没在 §0.1 登记 `planned` + issue，§4 与 §0.1 双向覆盖不全（漏登记 / 幽灵登记），同一组件出现两张契约表 | 按源码枚举逐行补齐或删行；三列写实义内容（不确定就写「未验证」）；改名时「组件」列一起改；spec 段：把 §4 字段名改成源码名，或在 §0.1 登记 `planned` 并指向 issue（两者都不做才红）；**§1 分层计数（#99）**：§1 的「N 个基础组件」「§4.1–§4.19 的 a 个 + §4.20 的 b 个」与三层计数（`atoms` / `molecules` / `organisms`）必须等于源码枚举与 §4 的实际分层，不一致点名 `docs/arkui-kit-spec.md` 的具体行号（`文件:行` 形态），`--json` 里是 `specCounts` |
| 16 | 包元数据 × HAR 产物对账 | `node scripts/check-package.mjs --json`（需先有 `out/har/*.har`，即先跑 `bash scripts/build.sh`） | `packages/md3/kit/oh-package.json5` 的 `main` / `types` 指向的源码文件不存在（`main` 必选、指源码入口）；默认忽略项漏掉 `Index.ets` 或 `src/main/ets`（`files` 不是官方字段，写了只做前缀兜底）；HAR 里没有包内清单、或包内清单的 `main` / `types` 在包里找不到；源清单声明的入口在包里既非源码、也没有同名 `.d.ets`（byteCodeHAR 还缺 `ets/modules.abc`）；入口文件里某个相对 import、或 `styles.index.json` 列的某个 token 文件没被打进包 | 先 `bash scripts/build.sh` 产出 HAR 再看红在哪：缺文件就修产物来源（**别在脚本里绕过**）；「包里没有 `Index.ets`」是字节码 HAR 官方形态（只记 `note`），别为此删 `main`；要发布形态就用 `BUILD_MODE=release` 构建，debug 那条 `warn` 才会消；**CI 不跑判定**（判据输入是构建产物），step 16 只守脚本存在并打印 SKIP |
| 17 | 接口契约三方对拍（两包） | `node scripts/check-contract.mjs --json` | `shared/contract/index.contract.json` 与两包事实脱节：`packages.<pkg>.exported` 与对应包 `Index.ets` 的具名导出集不等（契约登记了包里没有 / 包导出了契约没登记）；`packages.harmony.notProvided` 的 `entries` 名字实际已由 harmony 导出、`renamed` / `harmonyOnly` 对不上、`counts` 与两包导出集现算值不等；`docs/api`（md3）或 `docs/api-harmony`（harmony）的组件页多一页 / 缺一页 / README 缺失（与契约组件集不一致）；**装配面（A + C1/C2/C3/C4）**：A 判 `demo/templates.json` 的 `installed` == demo 的 `@arkui-kit/*` 依赖集（且适配层 import ⊆ 依赖集），C1/C2 判门面 import 集 ⊆ `installed` 且 `installed` 每包都被门面 import，C3 判门面 `kitFaceStyle` 分支只指向 `installed`，C4 判伞工程 `dual` product 存在、`runtimeOS=HarmonyOS` 且模块覆盖 `md3` + `kit_harmony`；**字号体系**：两包 `KitTextScale` 15 档同名同值、每档都映到 `AppTheme.typography` 的一个档位、两包键集同键集，并把 `AppTheme.scaleType` 的对象字面量取出来真执行、验 scale = 1.15 / 2 时 size 与 lineHeight 线性 | 改 `shared/contract/index.contract.json` 的登记（**不从源码生成**）；文档页缺 / 多余先跑 `node scripts/gen-api-docs.mjs`（鸿蒙包加 `--pkg harmony`）重出；`notProvided` 只登记「harmony 确实不提供」的名字，改名写进 `renamed`（旧名不得再出现在 harmony 导出集）；**不放宽差集** |

**门禁 13 的两维口径（#72）**：

- 可点元素的**两个维度分开判**：任一维算出 `< 48vp` 即 FAIL；两维都算不出来才是 `known(unresolved)`。
- 一维已判 `>= 48vp`、另一维只有 `width('100%')` / `height('100%')` / `.layoutWeight(n>0)` 时记 `parentDetermined=N`——那是「由父级/兄弟决定」的**明确判定结果**，不是「门禁没判完」；输出里与 `unjudged` 分开计数，这条口径就是全仓标准。
- 一维已判、另一维源码声明层面算不出来（内容 / 子节点撑开、属性驱动）时仍记 `unjudged=U`——这部分只能人测。
- 收敛历史：`#69` 把 `known` 24 → 0；`#72` 给 14 处补 `.constraintSize({ minWidth: touchMin(), minHeight: touchMin() })`（宽 + 高都写，与既有 `minHeight` 同法），`unjudged` 14 → 0，只剩 `KitButton` 1 条 `parentDetermined`（它的 `minWidth` 是 `fullWidth ? '100%' : touchMin()`，条件分支含 `100%`，静态只能判到「跟随父级」）。
- **不锁死 flex**：补下界一律用 `constraintSize`（最小值），不把 `width` / `height` 写成固定值；`.layoutWeight` 的元素仍然自适应伸展，只是不再能窄于 48vp。

**门禁 13 的角色维（#128）**：

- 第四判据 `role`：可开关 / 可选中 / 可调值的组件必须**同时**有 `accessibilityText`（第三维已判）与「角色 + 状态」语义。判在读屏的两件事上——「这是什么控件」与「现在是什么状态」。
- **判定粒度是组件文件**，不是可点元素链：`KitTabs` 的选中态挂在页签项（`tabBar` 里的 `Column`）上，可点元素却是容器（`onChange` 所在的 `Tabs`），按链判定会判错；文件里出现 `.accessibilityRole(...)` 与状态调用即算声明。挂在哪个节点、读屏实际怎么念、角色会不会被原生件覆盖**只能人测**——与这条门禁「只判源码声明」的既有口径一致。
- **API 取证（SDK 26.0.0 `common.d.ts`，2026-12-05）**：`accessibilityRole(role: AccessibilityRoleType): T` 在 22099 行（`@since 18`）；`accessibilityChecked(isCheck: boolean): T` 在 22260 行（`@since 13`）；`accessibilitySelected(isSelect: boolean): T` 在 22273 行（`@since 13`）；`accessibilityStateDescription(description: string | Resource | undefined): T` 在 22691 行（`@since 23`）。**没有** `accessibilityValue` / `AccessibilityValue` 类型——两台 SDK 快照的 `ets` 树 grep 均 0 命中，可调值只能走 `accessibilityStateDescription`。
- 角色取值来自 `AccessibilityRoleType`（`common.d.ts:1961` 起，共 125 档，`ROLE_NONE = 124`）：`CHECKBOX = 13` / `RADIO = 78` / `SLIDER = 96` / `SWITCH = 103` / `TAB_CONTENT = 105` / `TAB_BAR = 106` / `TABS = 107` / `BUTTON = 5`。**没有「单个页签」档**（105/106/107 都是容器级），页签自身的角色由原生 `Tabs` 提供，本仓只补容器角色与页签选中态。枚举里**没有** `TOGGLE`（只有 `TOGGLER = 118`，那是开关组而非单个开关），不要臆造档位。

### 1.1 集合不变量：本地 `scripts/build.sh` 的静态门禁集合 == CI 集合

**不变量**：`bash scripts/build.sh` 的「1/5 静态门禁」段跑的**静态**门禁集合，必须与 `.github/workflows/ci.yml` 的 `light-gates` job 调的集合**逐项相等**（顺序也一致：token → imports → layer-deps → json-validity → doc-paths → schemes → … → variant-map）。

- **为什么要有这条**：判据不一致会训练出「本地绿 ≠ 能合」。#102 就是实例——实现者在文档里写了一句反引号路径，本地 `build.sh` 全绿（当时它只跑 13 道，缺第 4 道 JSON 校验与第 5 道 doc-paths），推到 CI 才被第 5 道判红，白红一轮。`build.sh` 是**唯一能同时跑 16 道静态 + 第 16 道产物检查**的地方，它少一道就等于把最该在本地拦下的问题推给 CI。
- **第 16 道是本地独有**：它的判据输入是构建产物 `out/har/*.har`，GitHub-hosted runner 没有 DevEco / hvigor、不构建，所以 CI 的 step 16 只守「脚本存在」并打印 `SKIP`（见 §5、§7）。它靠白名单豁免，不是「CI 也跑了」。
- **机械校验**：`node scripts/check-gate-parity.mjs`（`scripts/build.sh` 的 1/5 段**最后一行**自动跑，不编号、不算一道门禁）。它按「行首 `node ` + 仓内 `.mjs` 路径」解析 `scripts/build.sh` 与 `.github/workflows/ci.yml` 被调用的脚本清单，集合不等就 `FAIL` 并点名缺在哪一侧：
  - `CI 调用了但 build.sh 没跑：<路径>` —— 本地漏跑，正是 #102 的形状；
  - `build.sh 调用了但 CI 没跑：<路径>` —— 要么加进 `.github/workflows/ci.yml`，要么登记进白名单并写清为什么它是本地独有。
- **白名单是棘轮，只有两条**：`scripts/check-package.mjs`（第 16 道，需构建产物，见上）与 `scripts/check-gate-parity.mjs`（本校验自身——它守的正是这条不变量，要让它也进 CI 就得再加一道 step，等于把 17 道门禁变成 18 道）。条目一旦不再「只在一侧」即判**过期 FAIL**，不许静默留着。
- **鸿蒙包构建不进集合**：`packages/harmony/build.sh` 不是门禁脚本（它不跑 `node ... .mjs`），本校验只解析 `scripts/build.sh` 与 `.github/workflows/ci.yml` 的 `node` 调用行，所以**白名单不需要为它扩条**；它的产物目录走 `.gitignore` 已有的 out 规则，不入库。CI 的鸿蒙占位 step 只 `test -f packages/harmony/build.sh`，没有 `node` 调用行，也不影响集合相等。
- **分段描述必须同数**：`scripts/build.sh` 里「共 N 道」的 N 必须等于实跑的静态门禁数（当前 16）——加了门禁却忘改描述同样 `FAIL`。段号 `1/5`…`5/5` 是**构建阶段**、不是门禁编号：第 1–15 道与第 17 道在 1/5 段，第 16 道在 3/5 段（HAR 刚落到 `out/har/` 之后）。
- **它挡不住什么**：它只比集合，不比判据强弱；也不判「同一道门禁两边传的参数是否一致」（当前 `build.sh` 用纯文本、CI 用 `--json`，是刻意的：本地要人读、CI 要结构化失败项）。

## 2. 能挡住什么

- **token 数值分叉**：token 真源与包版本、hash、CHANGELOG 三者不同步。
- **包边界腐蚀**：kit 内越界 import、消费方绕开 `@arkui-kit/md3` 直接摸源码或走深路径 —— 这类问题一旦合进来，HAR 接线就悄悄分叉了。
- **层级方向腐蚀**：theme 反向引 atoms、atoms 引 molecules/organisms（向上依赖），或 kit 反引 demo —— 分层一旦破口，组件复用顺序与包边界会一起烂。
- **配置语法错**：任何 `*.json` / `*.json5` 解析失败。它挡的是语法，不是语义。
- **文档路径漂移**：文档说「源文件在 X」，X 已经改名 / 挪目录。
- **生成块与真源漂移**：色板生成块被手改，或改了 tokens 忘了重跑 `scripts/gen-schemes.mjs`。
- **事实页过期**：上游版本升了、token 的 `upstreamVersion` 改了，但 `docs/facts/` 里的官方值页没跟上。
- **PR 卫生**：没有 issue 关联的 PR、野分支名、`update` 这类无法回溯的提交信息。它顺带挡住「破坏性只在一侧登记」：本地模式对提交首行的 `!` 与 `CHANGELOG.md` 的 `### Breaking` 段增行做双向对账，只偏一边就 `breaking-bang` 红——`breaking` 标签是人工打的、忘打就静默绿，不能当判据。
- **布局稳定性**：不确定尺寸的 `Stack` 里放按百分比撑满的子节点。这类写法在静态上就能判定「父子尺寸互决」，是 #33（按压把按钮撑开、挤走邻居）的成因形状。
- **语义色对比度**：两套风格 × 明暗的语义色对（前景/底）低于 WCAG 2.x 门槛 —— 正文 4.5、大字与图形 3.0。它把「换风格不降级」里唯一能静态判定的那一半变成 red/green：harmony-next 用半透明前景（`#AARRGGBB`）表达层级，不合成直接算会得到假绿，脚本先合成再算。装饰性色（`outlineVariant` 分割线、`scrim`、`shadow`、`transparent`）跳过并打印理由。
- **组件纯度**：组件目录里出现风格 id 判断 / `style()` / `curves.` 直连 / `uiMaterial` 直连 / `overlayMode` 判断。这类写法会让「换风格 = 换 token 表」的抽象在多套风格下失效：差异会散到 36 个文件里，再收口就得回滚组件。
- **公开 API 文档漂移**：`docs/api/`（md3）或 `docs/api-harmony/`（鸿蒙包）里写的 props / slot / 事件与各自包的组件源码对不上（源码改了没重生、文档被手改、组件删了页面还在）。它顺带守住「一个组件页的 props 行数 == 源码 `@Prop` 声明数」这条可机械判定的硬断言。
- **无障碍触控热区与标签**：可点元素的源码声明尺寸低于 48vp，或没有 `accessibilityText`。它把「热区 >= 48vp」「可点元素要有读屏语义」从口头约定变成 red/green：门禁扫到 18 个可点目标，#69 之后 0 条缺口（初始 24 条已知缺口全部修掉，基线 `meta.entriesCeiling` 24 → 0）；#72 之后 18 个目标的两个维度全部判完（`unjudged` 14 → 0，只剩 `KitButton` 1 条 `parentDetermined`——它的 `minWidth` 是 `fullWidth ? '100%' : touchMin()`，静态只能判到「跟随父级」）；真修不了的缺口只能留在基线并绑 issue + `expiresAt`，不为了绿而降门槛。
- **发布治理分叉**：`HAR_VERSION`、`oh-package.json5` 的 `version`、CHANGELOG 顶部版本锚三处不等，版本被改低（低于 CHANGELOG 已发布的版本），或源码加了 `@deprecated` 却没在 `DEPRECATIONS.md` 登记。它把「改版本要改全」「废弃项要有归宿」从口头约定变成 red/green。过期废弃项（`overdue`）与 CHANGELOG 结构缺陷默认只报 warning（`--strict` 才红）：0.15.0（#71）把最后 10 个 `Md3*` 别名删完后本仓 `deprecated=0 registered=0 overdue=0`，历史欠账清零，剩的 2 条 warn 是 CHANGELOG 的历史结构缺陷（与废弃项无关）。
- **变体映射表漂移**：`docs/variants.md` 的组件行与组件源码的 `export struct` 枚举不一致——组件加了、删了、改名了，而这张「哪套风格、差在哪」的表没跟上。它把这份成文答案钉在源码枚举上：多一行、少一行、改名、三列留空都红。同一道门禁的 spec 段（#88）把 `docs/arkui-kit-spec.md` §4 的 `props` / `事件` 两行也钉在源码上（`docs/api` 是源码投影）：已实现字段改名 / 多 / 少都红，未落地的组件或字段必须在 §0.1 登记 `planned` 并指向 issue——「规格说得到、源码没有」不再是静默漂移。

## 3. 挡不住什么（重要）

- **ArkTS / TS 编译错误**：runner 上没有 DevEco SDK 与 hvigor，CI 不构建，`ArkTS:ERROR` 一个也发现不了。
- **HAR / HAP 产物**：不打包、不签名、不校验产物结构与体积。
- **真机与模拟器渲染**：布局溢出、沉浸式、折叠屏适配、系统字体 200% 下截断 —— 都要设备。
- **材质与动效观感**：blur / elevation 实际投影、三档 MATERIAL 的视觉差、动效曲线手感。
- **token 数值本身是否正确**：门禁 1 只校验「当前数值 == 记录的 sha256」，不校验它等不等于 MD3 官方 spec；门禁 7 只校验**版本锚**一致，不校验页内每个数字。数值对不对靠 `docs/facts/` 对拍与真机看。
- **配置语义**：`module.json5` / `main_pages.json` 能解析 ≠ 页面注册正确、权限声明合法。
- **鸿蒙包能不能编译**：CI 不编 `@arkui-kit/harmony`（ADR 0010 §3），本地判据是 `bash packages/harmony/build.sh`。即使本地跑，也可能因 HarmonyOS SDK 与 hvigor 内置版本不匹配而失败——那是环境问题，不是代码问题，见 §10。
- **文档语义与写法**：门禁 12 只保证「文档 == 源码的形状」，不保证 prop 描述写得对、示例能编译；`@Link` / `@ObjectLink` 只保证「计数 + 装饰器 + 无默认值」这条形状，且 `links=0` 是 ADR 0008 的 by-design（输出 `links=0 (by-design, ADR 0008)` 与 `binding=unidirectional`）；门禁守的是「ADR 标记 == 源码计数 == 0」这条不变量，不判真实双向同步语义（只能人测）——`--require-links` 在 by-design 下问的不是「要不要样本」而是「先改 ADR」；`@BuilderParam` 之外的匿名槽（尾随闭包）只作说明，不进断言。
- **变体映射内容的正确性**：门禁 15 只保证「表里的行 == 源码组件、三列非空」与「§4 的 props / 事件字段 == 源码 props / slot / 事件」（spec 段，#88），不保证某一行的「harmony-next 差异」写得对，也不判字段类型 / 默认值 / 语义等价——那靠 `docs/facts/` 的事实页对拍与人审；标了「未验证 / 只能人测」的项，门禁也永远不会替你验。
- **无障碍与性能**：TalkBack 朗读顺序、触控热区（≥48vp）、色弱与低视力下的实际可读性、帧率与首帧 —— 需设备实测。门禁 11 只算 **token 层的语义对**、门禁 13 只判**源码声明**的尺寸与标签，都算不出「真实渲染时后面是什么」；能力边界与七类不可算项的登记见 `docs/decisions/0007-a11y-contrast-gate-scope.md`：

  | 不可算项 | 为什么 token 层算不出 |
  |---|---|
  | 真实渲染背景 / 半透明叠层 | 门禁按本 mode 的 `background`（缺失则黑/白）合成，真实底色由运行时决定 |
  | 模糊材质（`backgroundBlurStyle` / 沉浸光感） | 模糊后台是采样图像均值，随滚动内容变化 |
  | 图片与渐变底 | 对比度取决于任意像素，需整图最坏点采样 |
  | 动态字号放大（系统字号 200%） | 门槛档位与换行/截断一起变，静态无解 |
  | TalkBack 语义与朗读顺序 | 与色值无关，属语义树 |
  | 色弱模拟（protan/deutan/tritan） | 亮度公式不建模色相混淆 |
  | 2.5.8 触控热区（≥48vp）的真实热区 | 属尺寸且属渲染：门禁 13 只算源码声明，父级裁剪 / 叠层遮挡 / scale 变换后热区会变 |

  门禁的「半透明合成」本身是**假设**：`outline=#66000000` 只有按纯色 `surface`（light `#FFFFFF`）合成才是 2.85，表面一换叠层/图片/模糊材质即失真 —— 所以合成结果写进输出的 `compositionAssumptions` 与基线条目的 `assumption` 字段，不当观感结论用。**季度复审**：基线的 `meta.nextReviewBy`（当前 `2027-03-31`）到期未复审即红，复审动作固定两步——要么修 token 删条目，要么续期并重写 `why` 与 `expiresAt`。

- **包能不能装、装进去能不能编译**：门禁 16 只对账「声明的入口在不在包里」，不跑 `ohpm install`、不编译消费方；真消费验证仍要本地起 demo 或另开真机/模拟器实测。
- **门面装配面（#184 W2a → S6b-2 由 core 统一入口取代）**：门面生成物已在 S6b-2 删除，该判据由统一入口 `packages/core/kit-core/Index.ets` 承接——第 17 道判据 4a 的终态口径是 demo 的 `@arkui-kit/*` import 集必须 ⊆ **core ∪ kit 公开导出**（两包 `Index.ets` 的导出面任一命中即可）。原门面「按 `installed` 生成的产物（放 `packages/core` 会让「只装一个不编入」失效，见 ADR 0010 §1）；门面 struct 只转交 props，`@BuilderParam` 槽由 struct 持有再下传」作历史记录保留（ADR 0012）。
- **contract 的差集字段**：`packages.harmony.notProvided`（以及 `renamed` / `harmonyOnly` / `counts`）由人工维护，但**已由第 17 道 `check-contract.mjs` 断言**（#155）：差集项必须确实不在 harmony 导出集、`renamed` / `harmonyOnly` 与 `counts` 必须等于两包 `Index.ets` 导出集的现算值。它只判「名字集合」，不判同名接口的类型 / 默认值 / 语义是否等价——那仍靠评审与 `docs/api`。
- **发布动作本身**：门禁 14 只判「版本串一致 / semver 不降 / 废弃项登记齐」，不判版本号**该**取 minor 还是 patch、不推 tag、不上 ohpm（TBD-7 仍待决策）、也不读 HAR / HAP 产物里的版本戳——产物自称什么版本只能解包看，属发布流程与人测。

结论：**CI 绿只代表「形态没烂」，不代表「能跑、好看、对」**。构建与观感仍然必须本地 `scripts/build.sh` + 真机/模拟器过一遍（PR 模板里是硬勾选项）。

## 4. 本地等价运行（推之前先自己跑一遍）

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
# 第 16 道要构建产物：它在 `bash scripts/build.sh` 的 3/5 步自动跑，也可单跑（需先有 HAR）
node scripts/check-package.mjs
```

十六道静态门禁 + 第 16 道（要先有 HAR）都 exit 0 才推；17 道里只有第 16 道依赖构建产物。加 `--json` 是为了让失败项是结构化字段（`failed[]` / `problems[]` 里带 `file` / `line`），方便贴进 issue。

想看本仓现状（组件清单与数量、层序、token 档数、色角色数、风格列表、版本号）时跑 `node scripts/facts-report.mjs`（或 `--json`）——**现算，不落快照**。

### 4.1 本地降级（门禁 8 的特例）

`check-pr-hygiene.mjs` 按环境自动选模式，不需要参数：

| 环境 | 模式 | 校验内容 |
|---|---|---|
| CI 的 `pull_request` | `pull_request` | PR body 的关闭关键词 + `#N`（`close`/`closes`/`closed`、`fix`/`fixes`/`fixed`、`resolve`/`resolves`/`resolved`、`Refs`，大小写不敏感）+ 分支名 + **PR 标题**（squash 后主干提交信息就是它） |
| CI 的 `push` | `push` | `event.commits` 每条首行 + 分支名；`refs/heads/main`、`refs/heads/master` 跳过；tag 推送跳过 |
| 本地（无 `GITHUB_*`） | `local` | 当前分支名 + `git log origin/main..HEAD` 的提交首行；**在 main 上整体跳过** |

本地降级的意义：分支上写 WIP 提交名会被拦下来，但 `main` 上直接跑 `scripts/build.sh` 不会因为「主干没有 issue 关联」而假红。

## 5. 门禁口径与边界（4 / 5 / 6 / 7）

**门禁 4（JSON / JSON5）**：零依赖实现，避免 CI 装包。

- `*.json`：严格 `JSON.parse`。
- `*.json5`：**近似校验** —— 先去掉 `//` 行注释与块注释（字符串内部的不算注释），再去掉对象/数组尾逗号，然后 `JSON.parse`。
- 不支持 JSON5 的单引号字符串、无引号键名、十六进制数、`+Infinity/-NaN`、多行续行；仓内 json5 目前没用到这些写法，一旦用上本条门禁会红 —— 正确做法是把写法收敛回严格 JSON 子集，而不是放宽门禁。
- 扫描跳过 `node_modules`、`build`、`oh_modules`、`.hvigor`、`out`（产物目录的 json 不参与判定）。

**门禁 5（文档路径）**：

- 只扫 `README.md`、`ATOMIC.md` 与 `docs/` 下全部 `.md`（递归，含 `docs/facts/`、`docs/decisions/`）；只看**围栏代码块之外**的行内代码（代码块里的路径不算声明）。
- docs/snapshots/ 是 `.gitignore` 的本地证据产物（截图页），不入库也不在 CI checkout 里；脚本跳过该目录，保证本地与 CI 的扫描集合一致（它不在仓内，故不写成反引号路径，避免本门禁把它当仓内路径判缺失）。
- 只认以仓库根目录真实条目开头的相对路径（如 `packages/`、`demo/`、`scripts/`、`docs/`、`.github/`）；`pages/Home`、`rules/xxx.md` 这类别仓或组件约定名直接跳过，不误报。
- 含空白、`<`、`>`、`@`、`*`、花括号、圆括号、引号、竖线等明显非路径字符的一律跳过；URL 跳过；`..` 开头的越界路径跳过。
- 路径末尾的 `:行` / `:行-行` 锚点先剥掉再判存在性。
- **历史路径的豁免边界（ADR 0011）**：本道只校验「首段是仓库根真实条目」的相对路径；拆包前的 `kit/src/…`、`harmony/build.sh` 这类首段已不存在的写法会被跳过，所以旧路径不会被本道兜住。这类旧路径只在**叙述性文档**（README / CONTRIBUTING / 本页 / `docs/arkui-kit-spec.md` / `docs/variants.md` / `docs/facts/`）随搬迁更新；**历史 ADR 与 CHANGELOG 一字不动**（只增不改）。

**门禁 6（色板生成块）**：纯文本比对，离线。`--check` 只读 tokens 与 `AppTheme.ets`，不装 `@material/material-color-utilities`、不联网；只有**重新生成**（不带 `--check`）才需要依赖。

**门禁 7（事实页版本）**：

- 扫描 `docs/facts/md3-upstream-*.md`，每页 front-matter 必须有 `upstream:` / `source_url:` / `fetched:`，`fetched` 形如 `YYYY-MM-DD`。
- `upstream:` 必须等于默认风格 token 表的 `upstreamVersion`（当前是 `material-web@v0_192`）。
- 它只保证「锚一致」，不保证页内每个数值正确；数值正确靠取证时贴官方原文与年份日期。

**门禁 10（组件纯度）的第二维（#133，同一道门禁扩维、不新增脚本，总数仍 16）**：

- 第一维（既有）：kit 组件目录不得出现风格判断（9 条规则，`theme/` 与 `tokens/` 白名单）。
- 第二维（#133）：只扫 `packages/harmony/kit-harmony/src/main/ets/` 下的 `.ets`，**先剥注释与字符串字面量**（保留换行，行号与原文逐行对齐）再判 4 条规则——图形组件直接绘制（`Canvas` / `Path` / `Shape` / `Circle` / `Ellipse` / `Rect` / `Polyline` / `Polygon` 后接 `(`）、`.overlay(`、`.contentModifier(`、`.drawModifier(`。白名单（不拦）：`SymbolGlyph` / `Row` / `Column` / `Stack` / `Flex` / `List` / `Tabs` 等官方容器的正常使用——「官方节点 + 样式属性」表达容器与排版是允许的。
- **盲区（不可自动化，登记为 WARN）**：用 `Row` / `Column` / `Stack` **拼装仿造控件**，在语法上与允许的排版写法完全同形，静态判不出来；门禁只统计 `@Builder` 数量写进 `--json` 的 `harmony.warnings` 供人审，不判红。
- 变异自测（2026-12-05 实测）：临时在 `packages/harmony/kit-harmony/src/main/ets/atoms/Divider.ets` 追加 `Canvas() { }` → `FAIL check-component-purity md3_offenders=0 harmony_offenders=1` 并点名 `packages/harmony/kit-harmony/src/main/ets/atoms/Divider.ets:35 [draw-primitive]`；还原后 `PASS ... harmony=4 files 0 selfdraw (warn @Builder=0)`。

**门禁 14（发布治理）**：纯 node、离线、不读 git、不依赖 tag。

- 版本源：单一真源 `shared/version.json`（`version` + `packages` 两包登记，三者必须全等——只 bump 一包即分叉）；各版本源是 `packages/md3/kit/BuildProfile.ets` 的 `HAR_VERSION`、两包 `oh-package.json5` 的 `version`、demo lock（布局 P3 / #170 删掉第二个 app 后只剩 `demo/entry` 一处）里对应包的 `version`、`CHANGELOG.md` 顶部版本锚，以及可选的两包 `docs/api` 版本标注（生成器当前不写版本 → `unversioned` 通过，不硬塞）。鸿蒙包的 `BuildProfile.ets` 由 hvigor 生成、不入库，不列判据输入。
- 顶部版本锚两种写法：标题直接是 `## [x.y.z] - YYYY-MM-DD`；或顶部是 `## [Unreleased]` 时，段内有一行 `> 当前版本：x.y.z`。本仓 0.18.0 起用前者（`## [0.18.0] - 2026-12-06`）。
- semver 单调不降 = 当前版本 >= CHANGELOG 里每个 `## [x.y.z]` 标题与每次 bump 声明的目标，且每对声明必须 `b > a`（降级即红）。
- `@deprecated` 只认**块注释里的 JSDoc 标签**（行注释里散文式提到 `@deprecated` 不计），条数必须等于 `DEPRECATIONS.md`「登记」小节的表格行数，并逐条校验符号 / 文件 / 计划移除 / 状态 / issue。
- `overdue` / `deferred` 条目、CHANGELOG 里重复的 `## [Unreleased]` 与发布标题逆序记 `warn`；`--strict` 下转 FAIL。

**门禁 15（变体映射表 + spec 契约）**：纯 node、离线、不读 git。

- 组件枚举取自 `packages/md3/kit/src/main/ets/{atoms,molecules,organisms}` 三个目录下每个 `.ets` 的 `export struct`（`theme/` 与 `tokens/` 不是组件，不扫）。
- 表的行取自 `docs/variants.md` 里那张「表头同时含 组件 / MD3 对应 / harmony-next 差异 / 限制或只能人测项」的表中、首列是 `KitXxx` 的行（允许反引号包裹）。
- 四条判据：表头四列齐全；行数 == 枚举数；集合相等（缺的 / 多的 / 疑似改名逐条点名）；三列非空（只写 `-` / `—` / `/` 或空白算空）。
- 它**不判内容对不对**：差异列的准确性归 `docs/facts/` 的事实页与 `docs/api` 的口径，靠人审与对拍守；这是本门禁的能力边界。
- spec 段（#88）：扫 `docs/arkui-kit-spec.md` 的 §4——`### 4.x 名称（…，`KitX`）` 的标题给组件名，字段 / 值表里的 `props` / `事件` 两行给字段；`### 4.16`–`### 4.20` 是行表（`名称 | 层 | props | 事件 | 状态`），逐行取组件与 props / 事件两列。
- 源码侧不重复实现 ArkTS 解析：取 `docs/api/kit-*.md` 的 props / slot / 事件三张表（第 12 道门禁保证它与源码逐字节一致，那边绿了这边就没有 stale 投影）。
- spec 段四条判据：§4 的组件必须能在源码找到，否则要么实现、要么在 §0.1 登记 planned；已实现组件的字段集合 == 源码集合（两侧多出的都点名「组件、字段、哪一侧」）；未落地字段必须 `planned` + issue（缺 issue 即红）；§0.1 与 §4 双向覆盖、同一组件只许一张契约表。
- spec §1 计数（#99）：扫 `docs/arkui-kit-spec.md` §1「分层与依赖方向」——「N 个基础组件」的总数、「§4.1–§4.19 的 a 个 + §4.20 的 b 个」的拆分、三层计数（`atoms 10 / molecules 7 / organisms 10`，写了才判）三项必须等于源码枚举与 §4 的实际分层；不一致点名 `docs/arkui-kit-spec.md` 的具体行号（`文件:行` 形态），`--json` 里是 `specCounts`。它挡住「加一个组件，§1 的计数静默失真」：加组件时 §1、§4、`docs/variants.md` 三处必须一起动。
- doc 段（#123）：扫 `docs/` 下全部 `.md`（跳过 `docs/decisions/`——该目录只增不改，旧 ADR 的历史计数不回改），把「`components=` / `rows=` / `source=` / `fields=` / 「N 个基础组件」/「N 个 export struct」/「N 个 struct」/「N 个受控组件」/「N 行 == 源码」」与三层计数（atoms / molecules / organisms）逐处对拍现算值（组件总数、三层计数、§4 字段数），围栏代码块里的数字不判（示例不是声明）；FAIL 逐条点名 `文件:行`。**能力边界**：散文里自由措辞的计数（如「31 个组件」）不判——没有唯一形态，硬判会误伤合法他值，登记为已知限制。
- spec 段的能力边界：只判**字段名与存在性**，不判类型 / 默认值 / 语义；`planned` 登记只用于单点缺口，当前为 0——§4.10 Toast 已判定并入 §4.17 `KitSnackbar`（#90，`superseded`），不再作为独立组件参与对账。

**门禁 16（包元数据 × HAR 产物对账）**：纯 node、离线，但**输入是构建产物**，所以只在 `scripts/build.sh` 的 3/5 步跑（HAR 刚复制到 `out/har/` 之后）；CI 的 step 16 只守「脚本存在」并打印 `SKIP`，不伪造通过——GitHub-hosted runner 没有 hvigor，硬跑必然永久红。

- 判据六条：产物恰好一个且可解（gzip + tar，根目录 `package/`）；源清单的 `main` / `types` 落地；`Index.ets` 与 `src/main/ets` 没被默认忽略项漏掉（**`files` 不是 oh-package.json5 的官方字段**——官方只有 `oh-exports`（ohpm 6.1.1.816 起），HAR 打包裁剪走 `packages/md3/kit/build-profile.json5` 的 `buildOption.packingOptions.asset.include/exclude` 或 `.ohpmignore` / `.gitignore`，所以本仓**不声明** `files`；真写了才拿它做前缀覆盖兜底并记一条「非官方字段」warn）；包内清单存在且它的 `main` / `types` 在包里；入口形态自洽（源码 HAR，或 byteCodeHAR 的 `.d.ets` + `ets/modules.abc`）；入口的相对 import 与 `styles.index.json` 的 token 文件都在包里。
- 当前产物形态是 **byteCodeHAR，这是官方默认**：5.0.3.800 起默认构建字节码 HAR（[构建HAR](https://developer.huawei.com/consumer/cn/doc/harmonyos-guides/ide-hvigor-build-har)「字节码HAR」节），包内只留 `.d.ets` + `ets/modules.abc` + token + `src/main/module.json`；包内清单由 hvigor 生成为 `"types": "Index.d.ets"`（`artifactType: obfuscation`、无 `main`）。**源清单的 `main` 必须保留**：[oh-package.json5 模块级字段说明](https://developer.huawei.com/consumer/cn/doc/harmonyos-guides/ide-oh-package-json5) 把 `main` 列为**必选**（「指定加载的入口文件」，`types` 才是可选），构建HAR 文档也写明「在 oh-package.json5 中 main 字段定义导出文件入口」——`main` 指源码入口、包内 `types` 指声明文件，官方口径下两者各自自洽，所以「包里没有 `Index.ets`」从 #80 起只记 `note`（不再是 `warn`）；`.d.ets` 或 `ets/modules.abc` 真缺了照样 FAIL。
- **发布用 release 构建**（演练默认是 debug）：官方参数是 `-p buildMode={debug|release}`，且「缺省构建 HAR 为 debug」（[hvigorw 命令行](https://developer.huawei.com/consumer/cn/doc/harmonyos-guides/ide-hvigor-commandline)「编译构建」扩展参数），所以演练默认就是 debug，真发布必须显式 release：

  ```bash
  BUILD_MODE=release bash scripts/build.sh   # 等价 -p buildMode=release，只作用于 kit HAR
  ```

  实测（#80）：release 产物 `module.json` 为 `debug=false buildMode=release`、HAR 221 KB → 143 KB，第 16 道由 `fail=0 warn=1` 变 `fail=0 warn=0`——debug 那条 warn 本来就是发布资格提示，不靠改判定消掉。
- 能力边界：**不判包能不能被真消费**（那要真跑 `ohpm install` + 编译）、不判 byteCodeHAR 的 ABI 兼容、不判版本号（第 14 道）、不判能否发 ohpm（不真发布，TBD-7 仍未决策）、不判包体大小与混淆效果。

**门禁 17（接口契约三方对拍， #155）**：`shared/contract/index.contract.json` 是人工维护的单一源（ADR 0010 §2）。本道把三侧钉在一起：① contract 的 `packages.<pkg>.exported` 各数组并集 == 该包 `Index.ets` 的具名导出集（`export { ... } from` 与桶内 `export const/class` 两种形状都认）；② `packages.harmony.notProvided` 的 `entries` 确实不在 harmony 导出集（且仍在 md3 导出集）、`renamed` 的旧名不再被 harmony 导出 / 新名在包里、`harmonyOnly` 在包里、`counts` == 现算值；③ `docs/api` 与 `docs/api-harmony` 的组件页集合 == 契约里的组件名集合（页名沿用第 12 道的 `kit-<kebab>.md` 口径）；④ **字号体系**（与 8a–8e 同源）：两包 `KitTextScale` 15 档（0–14）成员名 / 数值 / 顺序一致、每档都映到 typography 的一个档位（15 档全覆盖、无重复、无遗漏），两包 token 键集与映射逐项一致；再把 `AppTheme.scaleType` 的对象字面量取出来 `new Function` **真执行** —— scale = 1.15 / 2 时 size / lineHeight 必须线性、tracking / weight / fontFamily 原样，`scaledTypography` 每一档都必须经 `scaleType`（漏一档即红，点名包与档），并判 `FONT_SCALE_MIN/MAX/TOTAL_MAX` 三个边界与「叠加超系统级上限时压低库级因子」的 getter 形状（系统级 `Configuration.fontSizeScale` 是用户权利，不被替代）。能力边界：只判名字集合，不判同名接口的类型 / 默认值 / 语义等价；不判 harmony 能不能编译（ADR 0010 §3，本地 `bash packages/harmony/build.sh`）。

## 6. 当前状态（2026-12-06 实测，十七道）

> 读数是 **2026-12-06** 在 `main` 上按 §4 清单**逐条单跑**的逐字输出（第 16 道在 `bash scripts/build.sh` 里跑，见它的那一行）：每行开头的 `PASS …` 与脚本输出一字不差；标了「收敛历史」的段落只是背景，不是当前读数。

- 门禁 1：`PASS check-kit-tokens styles=[md3,harmony-next] default=md3 version=0.18.0 md3=bd1218281a75 harmony-next=e0b79bb81031` + `PASS key-set 一致：基准=md3 keys=275 md3=275✓ harmony-next=275✓` + `PASS harmony-copy 一致：harmony/kit-harmony/src/main/ets/tokens/styles/harmony.tokens.json == shared/theme/harmony/harmony.tokens.json（除 name/style 外逐键相等，keys=283 drift=0）`（token hash 与 `shared/tokens.hash` 一致，两套风格键集都是 275 键，version 0.18.0；鸿蒙包副本 283 键逐键等于真源，波 3a / #149）。
- 门禁 2：`PASS check-kit-imports scanned=51 violations=0`（kit / demo 共 51 个文件，导入无越界）。
- 门禁 3：`PASS check-layer-deps scanned=51 cases=168 violations=0`（层级单向 tokens < theme < atoms < molecules < organisms；0 向上依赖、0 `export *`）。
- 门禁 4：`PASS check-json-validity files=60`（仓内 60 个 `*.json` / `*.json5` 全部可解析）。
- 门禁 5：`PASS check-doc-paths checked=408 docs=54`（54 个文档里 408 处仓内相对路径全部存在）。
- 门禁 6：`PASS gen-schemes schemes=4 roles=50 每套角色数={"default":[50,50],"green":[50,50],"blue":[50,50],"orange":[50,50]}`（四套色板各 50 个角色 × 明暗两块，生成块与 tokens 逐字一致）。
- 门禁 7：`PASS check-facts-version upstream=material-web@v0_192 pages=1（md3-upstream-v0_192.md）`（事实页 `upstream: material-web@v0_192` == token `upstreamVersion`）。
- 门禁 8：`PASS check-pr-hygiene mode=local branch=main checks=3`（本地在 `main` 上三条检查全 skipped：分支名 / 提交首行 / `breaking-bang`——主干没有待判的提交；特性分支上三条才真判，`ci/breaking-bang-gate` 那轮读数是分支名合规、提交首行合规、`breaking-bang` = `非破坏性：无含 ! 的提交，且「### Breaking」段无增行`——本单是 `ci:` 提交，CHANGELOG 只加 `### Changed`、不新增 `### Breaking` 段，提交与 CHANGELOG 口径自洽；issue-link 只在 PR 事件里判，PR / push 事件里 `breaking-bang` 按 `fetch-depth: 1` 记 `skipped`）。
- 门禁 9：`PASS layout-stability: 36 个文件，0 处「无确定尺寸 Stack + 100% 子节点」`（修 #33 之前的基线是 4 处：`KitButton` / `KitChip` / `KitMenu` / `KitNavigationRail`）。
- 门禁 10：`PASS check-component-purity scanned=32 layers=[atoms,molecules,organisms] rules=9 harmony=4 files 0 selfdraw (warn @Builder=0)`（32 个 kit `.ets`、9 条规则、`theme/` 与 `tokens/` 白名单，0 处风格判断；#133 起加第二维，扫 `harmony/` 的 4 个 `.ets`、4 条禁自绘规则，0 处自绘、0 个 `@Builder`；盲区与变异自测见 §5）。
- 门禁 11：`PASS check-a11y-contrast styles=2 pairs=120 fail=0 known=2 skipped=3 excluded=4 composition=22 (strict=false, baseline=2/2, nextReviewBy=2027-03-31)`（2 风格 × 明暗 = 4 槽位 × 30 对 = 120 项；md3 全绿，harmony-next 的 2 条官方色缺口登记在 `scripts/a11y-contrast-baseline.json`（每条带 consumers/issue/expiresAt，`meta.entriesCeiling=2` 只许缩小），`--strict` 下 `fail=2` 并 exit 1）。判定对象按消费点定：30 对里 13 对当前无 consumer（达标照常计数，不达标降级 `skipped(no-consumer)`），`outline/surface` 与 `error/surface` 分别按「装饰边界 / 控件边界」「非文本图形 / 错误文本」拆成两条——见 `docs/decisions/0007-a11y-contrast-gate-scope.md`；错误语义的消费角色见 issue #59。
- 门禁 12：`PASS api-docs pkg=kit docs=docs/api components=27 props=113 slots=6 events=26 internal=28 links=0 (by-design, ADR 0008) binding=unidirectional files=32 drifted=0 problems=0 skipped=0` + 鸿蒙包同一形状的第二行（`pkg=harmony docs=docs/api-harmony`：props 118 / slot 6 / 事件 30 / internal 31 / files 30，`drifted=0 problems=0 skipped=0`）（两包各一行：md3 31 个组件 / 32 个文件、鸿蒙包 29 个组件 / 30 个文件；`internal` 旧读数写 78、重跑是 77，而 `docs/api` 逐字节未变——差的那 1 个是旧读数陈旧，不是本笔改动；**期望值一行**：`drifted=0 problems=0 links=0 (by-design) binding=unidirectional`，`skipped=0` + 2 条 WARN（by-design 口径，#83）；解析器对 0 个组件降级为 `TODO`）。
- 门禁 13：`PASS check-a11y-touch files=32 targets=18 fail=0 known=0 skipped=11 unjudged=0 parentDetermined=1 keyboard=0/0 role=7/7 (strict=false, minTouch=48vp, baseline=0/0, nextReviewBy=2027-03-31)`（32 个 `.ets`、`targets=18`（可点元素）；收敛历史：`fail=0 known=17 skipped=11 unjudged=0 parentDetermined=1 keyboard=17/17` 是 #89 刚加 `keyboard` 判据那轮的读数，`known` 从 24 条清零（#69）——15 个可点元素补齐 `accessibilityText`（Button / Checkbox / Radio / Slider / Chip / FormField / ListItem / Menu / SearchField 输入框与清除键 / SegmentedControl / Snackbar / Card / Tabs / TopBar），9 条 size 缺口全部改成门禁可解析且平台强制执行的 `.constraintSize({ minWidth / minHeight: touchMin() })`（真不达标的 SearchField 输入框 32vp 与 8 条 `unresolved` 一并收口）；`skipped` 11 条是同一元素上被合并的重复处理器（onTouch + onClick 只算一个目标）；`unjudged` 14 → 0（#72）——14 处补 `.constraintSize({ minWidth: touchMin(), minHeight: touchMin() })`（宽 + 高都写，一律 `constraintSize` 最小值、不锁死 flex），只剩 `KitButton` 1 条 `parentDetermined`（`minWidth` 是 `fullWidth ? '100%' : touchMin()`，条件分支含 `100%`，静态只能判到「跟随父级」）；`--strict` 下同样 `fail=0`；基线条目清零、`meta.entriesCeiling` 24 → 0，`nextReviewBy=2027-03-31`）；#89 再加第三判据 `keyboard`（同一条链上必须有 `.focusable(...)` 或 `.onKeyEvent(...)`）后一次性暴露 17 个他组件缺口，全部如实登记（`kind: 'keyboard'` + `issue: #92` + `expiresAt: 2027-03-31` + `consumers`），`meta.entriesCeiling` 0 → 17——**判据没有放宽**，补齐的组件必须同笔删条目并下调上限；Menu 自己已进焦点链，读数是 `keyboard=17/17`（17 条已知 / 17 条缺口）、`known=17`）。#92 收口：那 17 条 `keyboard` 缺口已全部补上 `.focusable(...)`（需要键位语义的按 MD3 补 `.onKeyEvent(...)`，Enter / Space / DPAD 中键走既有回调；Slider 用 ←/↓ 减一档、→/↑ 加一档、Home / End 跳两端；Tabs 是容器，焦点落在原生页签项、只显式声明可获焦），读数变成 `known=0 keyboard=0/0 baseline=0/0`、`meta.entriesCeiling` 17 → 0；**没有引入「容器类组件不算可点」的豁免**，可点元素判定规则与判据一字未改，焦点环统一走新抽的 `packages/md3/kit/src/main/ets/theme/FocusRing.ets`（`focusRingWidth` / `focusRingColor`，内部入口、不进 `Index.ets`）；门禁 11 的 PAIRS consumer 行号随源码位移同笔同步。#128 再加第四判据 `role`（`accessibilityRole` + 状态调用，强制集 7 个组件），读数 `role=7/7`——7 个可开关 / 可选中 / 可调值组件全部补齐：`KitSwitch`（`SWITCH` + `accessibilityChecked(this.checked)`）、`KitCheckbox`（`CHECKBOX` + `accessibilityChecked`，三态仍由文案「部分选中」承载，`accessibilityChecked` 只收 boolean）、`KitRadio`（`RADIO` + `accessibilitySelected(this.selected())`）、`KitSlider`（`SLIDER` + `accessibilityStateDescription` 报「当前值 / 范围」，名字回到 `accessibilityText` 以免同一句被念两遍）、`KitChip`（filter → `CHECKBOX`、assist → `BUTTON`，状态 `accessibilityChecked(this.isOn())`）、`KitSegmentedControl`（`RADIO` + `accessibilitySelected`）、`KitTabs`（容器 `TABS` + 页签 `accessibilitySelected(index === activeIndex)`）；`accessibilityText` **全部原样保留**，没有一处用角色替换文案；`known=0`、`meta.entriesCeiling` 仍 0（7 个组件一次补齐，没有新增缺口条目）。
- 门禁 14：`PASS check-release version=0.18.0 sources=8 fail=0 warn=0 deprecated=0 registered=0 overdue=0 (strict=false, docsApi=unversioned)`（版本单一真源 `shared/version.json`：`version` 与 `packages` 两包版本全等为 0.18.0；八处版本源齐——kit 的 `HAR_VERSION`、两包 `oh-package.version`、demo lock（布局 P3 / #170 起只剩一处）、CHANGELOG 顶部锚、`shared/version.json` 与它的两条 `packages` 登记，0 条降级；`deprecated=0 registered=0 overdue=0` 是 #71 删除 10 个 `Md3*` 类型别名后的收敛读数（删除前 `deprecated=10 registered=10 overdue=10 warn=12`）；`warn=0`——原 2 条 CHANGELOG 历史结构缺陷（重复的 `## [Unreleased]`、`0.5.0` 排在 `0.4.0` 之后）已由 #76 修复（只合并重复段、只挪条目块顺序，未改任何事件描述），与废弃项无关；`--strict` 下 `fail=0 warn=0`（**无 overdue**）。
- 门禁 15：`PASS  variants: rows=27 source=27（atoms 10 + molecules 7 + organisms 10）三列齐全、组件集合一致` + `PASS  spec: components=27 fields=145 planned=0 fail=0` + `PASS  spec-counts: §1 27 个 = 24 + 7（atoms 10 + molecules 7 + organisms 10）` + `PASS  doc-counts files=44 checked=18`（`docs/variants.md` 27 行 == 源码 27 个 `export struct`，`missing=0 extra=0 problems=0`，表头四列齐全、三列非空；spec 段 `components=27 fields=145 planned=0 fail=0`（27 个 implemented，#88；§4.10 Toast 已并入 `KitSnackbar`，#90）——§4 的 props / 事件字段与 `docs/api` 31 页 props / slot / 事件集合相等，§0.1 与 §4 双向覆盖。
- 门禁 16：`PASS check-package har=out/har/md3.har mode=bytecode entries=44 files=default deps=35 styles=2 fail=0 warn=1`（**取证日期与命令**：2026-12-05，`bash scripts/build.sh` 的第 3/5 步自动跑，也可单跑 `node scripts/check-package.mjs`（需先有 HAR）；包内 44 个文件条目、入口 `Index.d.ets` 的 35 个相对 import 全部落在包里、`styles.index.json` 的 2 个风格 token 文件都在；`warn=2` → `warn=1`（#80 收敛）：「包内无 `Index.ets`」按官方字节码 HAR 形态改记 `note`（`main` 必选指源码入口、包内清单只有 `types`，两者自洽，见 §5），只剩「演练产物是 debug 构建」这一条发布资格提示——`BUILD_MODE=release` 构建后实测 `fail=0 warn=0`（`entries=43`、`warn=0`），不在脚本里绕过；CI 里 SKIP，见 §5）。
- 门禁 17：`PASS check-contract md3=74 harmony=51 docs=md3=31/31,harmony=29/29 notProvided=24 renamed=1 typography=[tiers=15,tokens=15,probes=1.15/2,linear=ok] … problems=0`（contract 的 74 / 51 个具名导出与两包 `Index.ets` 逐名相等；两包 API 文档 31 / 29 页与契约组件集相等；`notProvided` 24 条 + 改名 1 条（`Md3ThemeMode` → `KitThemeMode`）确实不在 harmony 导出集；字号体系 15 档 × 15 token 档位同键集、scale 探针 1.15 / 2 线性。变异自测真跑（两处）：临时删 `harmony/kit-harmony/Index.ets` 的 `KitSideSheet` 导出 → rc=1 并点名；临时删 `md3` 的 `scaleType` 里 `lineHeight` 乘法 → rc=1，点名 `[typography-scale-linear] md3 的 scaleType(displayLarge, 1.15).lineHeight = 64，应为 73.6`；把 harmony 的 `titleSmall` 改成直通原值 → rc=1，点名 `[typography-scaled-tier] harmony 的 scaledTypography 里 titleSmall 不是「AppTheme.scaleType(src.titleSmall, s)」`；逐项还原 → rc=0、`problems=0`）。

- **对账发现与处置（#100）**：① §6 这行此前写 `entries=45`、`scripts/check-package.mjs:31` 的用法示例写 `entries=44`——实测 debug 产物是 `entries=45`，**文档是对的、脚本注释是旧的**，已把注释改成 45（本笔至多 1 处脚本注释改动）；② 本地 `scripts/build.sh` 的「1/5 门禁」段当时只跑 **13 道**（缺第 4 道 JSON 校验与第 5 道文档路径），所以「build 绿」不等于 15 道全绿——推之前按 §4 清单逐条单跑，本页读数正是逐条单跑取的。**该欠账已由 #104 销账**：1/5 段补齐这两道、现在跑满 16 道静态门禁，并由 `node scripts/check-gate-parity.mjs` 把「本地静态集合 == CI 集合」变成可判不变量（见 §1.1）。
- 变异自测（#89 键盘维）：① 删掉 Menu 的 `.focusable(...)` / `.onKeyEvent(...)` → 门禁 13 rc=1、`fail=1`，点名 `packages/md3/kit/src/main/ets/molecules/Menu.ets:300 Stack/onTouch [keyboard/missing]`（删掉 14 行后 onTouch 落在 300 行）；② 还原 → rc=0、`known=17 keyboard=17/17`；③ 在 `KitChip` 的标签 `Text` 上临时加 `.onClick(...)`（基线里没有的新可点元素）→ rc=1、`fail=3`，其中 `Chip.ets:153 Text/onClick [keyboard/missing]` 记「新增缺口」而不是被基线放行；④ 全部还原 → rc=0、`git diff` 干净。
- 变异自测（#128 角色维，真跑）：① 删掉 `KitSwitch` 的 `.accessibilityRole(AccessibilityRoleType.SWITCH)` 一行 → 门禁 13 rc=1、`fail=1`、`role=6/7`，点名 `packages/md3/kit/src/main/ets/atoms/Switch.ets:195 KitSwitch/role [role/missing-role]`；② 还原 → rc=0、`role=7/7`、`fail=0`；③ 把同一个缺口登记进基线（临时 `entriesCeiling=1`）→ rc=0、`known=1 role=6/7`，`known` 行点名同一条，证明「缺的记 known 绑 issue + expiresAt」这条路走得通；④ 把 `KitChip` 从脚本的 `SELECTABLE` 强制集里删掉 → rc=1、点名 `packages/md3/kit/src/main/ets/molecules/Chip.ets:1 Chip/role [role/unregistered]`（防漏网判据：新加的可选中组件不会被静默放过）；⑤ 全部还原 → rc=0、`role=7/7`、三份文件的 sha256 与变异前逐一相等、`git diff` 只剩正式改动。
- 变异自测：#20 实测——改事实页 `upstream` 为别的版本 → 门禁 7 rc=1；临时分支名 `tmp` → 门禁 8 rc=1；提交信息 `update` → 门禁 8 rc=1；还原后全绿。#33 实测——新增一个含「无尺寸 `Stack` + 100% 子节点」的临时 `.ets` → 门禁 9 rc=1 并打印 `文件:行号`；删掉临时文件 → `PASS offenders=0`。#54 实测——把 md3 `light.onSurface` 改成 `#FFFFFF` → 门禁 11 rc=1 并逐条打印 `md3/light onSurface/surface ratio=1.05 < 4.5` 等 6 对；`git checkout --` 还原 → rc=0、`fail=0 known=7`（token 文件 `git diff` 干净）。#58 实测——① 往 `PAIRS` 加一条不达标 pair（`outlineVariant/surface`，3.0 档）→ rc=1、`fail=4` 逐条点名 md3/harmony-next 明暗四槽；② 把基线里 `onError/error` light 的 `ratio` 4.04 改成 4.30 → rc=1、漂移 0.26 > 相对容差 0.0908；③ 把某条 `expiresAt` 设为 `2026-01-01` → rc=1「已过期」；④ 把一条已达标对（md3/light `onSurface/surface`）塞进基线 → rc=1「stale：已达标必须删除」（stale 转失败）；全部 `git checkout --` 还原 → rc=0、`fail=0 known=5 skipped=2`、`git diff` 干净。#59 实测——① 把 `KitText` tone=error 改回官方 `error` → rc=1「consumers 没有任何一行引用 onErrorContainer」；② 把 `onError/error` light 塞回基线（临时上调 ceiling）→ rc=1「基线条目指向无 consumer 的对」；还原后 rc=0、`fail=0 known=2 skipped=3`、`git diff` 干净。#63 实测——① 把 `KitSwitch` 的 `.height(this.touchMin())` 改成 `.height(AppTheme.spacing.xxl)`（32vp）→ 门禁 13 rc=1 并点名 `packages/md3/kit/src/main/ets/atoms/Switch.ets:168 height=32vp < 48`；`git checkout --` 还原 → rc=0、`fail=0 known=24`、`git diff` 干净。② 把基线里一条 `expiresAt` 改成 `2026-01-01` → rc=1「已过期」。③ 给一条 a11y 缺口对应的元素补上 `.accessibilityText(...)` → rc=1「stale：该缺口已补上」。三项都 `git checkout --` 还原。#64 实测——① 只把 `packages/md3/kit/oh-package.json5` 的 version 改成 0.13.1 → rc=1，一行里点名三处分歧（`oh-package.version = 0.13.1 与 HAR_VERSION = 0.13.0、demo-lock.md3 = 0.13.0、changelog.top = 0.13.0 不一致（3 处）`）；② 把 CHANGELOG 顶部锚改成 0.12.0 → rc=1 并点名 `changelog.top = 0.12.0 与 HAR_VERSION = 0.13.0 不一致`；③ 从 `DEPRECATIONS.md` 删掉 `Md3Motion` 那一行 → rc=1 并点名 `新增 @deprecated 未在 DEPRECATIONS.md 登记：Md3Motion`（该例随 0.15.0 / #71 删除全部别名后已无适用样本，仅存历史）。三项都 `git checkout --` 还原 → rc=0、`fail=0 warn=12`、`git diff` 干净。#65 实测——① 删掉 `KitBadge` 那一行 → rc=1「映射表缺 1 行：KitBadge」并点名 `packages/md3/kit/src/main/ets/atoms/Badge.ets`；② 把行内 `KitBadge` 改成 `KitBadeg` → rc=1「缺 1 行 KitBadge / 多 1 行 KitBadeg / 疑似改名」；③ 把 `KitButton` 行第三列清空 → rc=1「第 61 行（KitButton）的「限制或只能人测项」列为空」；三项还原后（sha256 逐一核对）rc=0、`missing=0 extra=0`、`git diff` 干净。#69 实测——① 删掉 `KitMenu` 的 `.accessibilityText(this.a11yText(item))` → 门禁 13 rc=1 并点名 `packages/md3/kit/src/main/ets/molecules/Menu.ets:157 Stack/onTouch [a11y/missing]`「可点元素没有 .accessibilityText」；② 把 `KitSearchField` 输入框的 `.constraintSize({ minHeight: this.touchMin() })` 改回 `.height(AppTheme.spacing.xxl)` → rc=1 点名 `packages/md3/kit/src/main/ets/molecules/SearchField.ets:54 TextInput/onChange [size/below] height=32vp < 48`；两项还原后 rc=0、`fail=0 known=0`、`git diff` 只剩正式改动。#72 实测——① 把 `KitCard` 的 `minWidth` 从 48 改成 32vp → rc=1 并点名 `packages/md3/kit/src/main/ets/organisms/Card.ets:157 Column/onTouch [size/below] width=32vp < 48`；② 删掉 `KitSnackbar` 动作键的 `minWidth` → `unjudged` 0 → 1（unresolved 仍如实进 `unjudged`，没被挪进 `parentDetermined`）；③ 把 `KitButton` 的 `'100%'` 分支去掉（`minWidth` 固定成 `touchMin()`）→ `parentDetermined` 1 → 0（该维变成 `value 48`，证明这个计数器是从 flex 派生的真计数，不是写死的常数）；三项还原后 rc=0、`fail=0 known=0 unjudged=0 parentDetermined=1`、`git diff` 只剩正式改动。#73 实测——① 把 `packages/md3/kit/oh-package.json5` 的 `main` 改成 `IndexMissing.ets` → rc=1 并两处点名：`packages/md3/kit/oh-package.json5`「main = "IndexMissing.ets" 指向的文件不存在」+ `out/har/md3.har`「包内既无 IndexMissing.ets 也无 IndexMissing.d.ets」；② 解包后删 `ets/modules.abc` 与 `harmony-next.tokens.json` 再重打包、`--har` 指向它 → rc=1 逐条点名「byteCodeHAR 缺 ets/modules.abc」与「styles.index.json 列出的风格 harmony-next 缺 …/harmony-next.tokens.json」；两项还原后 rc=0、`fail=0 warn=2`、`git diff` 只剩正式改动。#80 实测——① 把 `packages/md3/kit/oh-package.json5` 的 `types` 加成不存在的 `IndexMissing.d.ets` → rc=1 并点名「types = "IndexMissing.d.ets" 指向的文件不存在（应为 kit/IndexMissing.d.ets）」；② 把 `main` 改成 `IndexMissing.ets`（回归 #73 的样本）→ rc=1 同时点名源清单与包内两处；③ `BUILD_MODE=release bash scripts/build.sh` 的产物 → `module.json` `debug=false buildMode=release`、`fail=0 warn=0`；全部还原后 rc=0、`fail=0 warn=1`、`git diff` 只剩正式改动。

- 门禁 8 双向对账变异实测（#86）——① 在 `### Breaking` 段加一行、提交首行写 `docs: 变异1` → rc=1 并点名「有 `### Breaking` 段增行但对侧缺失——没有 `type(scope)!:` 提交首行」；② 空提交首行 `refactor(kit)!: 变异2`、CHANGELOG 不加行 → rc=1 并点名「有含 ! 的破坏性提交但对侧缺失——`### Breaking` 段没有增行」；③ 两边都改（`refactor(kit)!: 变异3` + `### Breaking` 增行）→ rc=0、`breaking-bang` = `双向一致`；④ 普通 `ci:` 提交、CHANGELOG 只加 `### Changed` → rc=0、`breaking-bang` = `非破坏性`；⑤ 分支名 `breaking/mutation5` → rc=1（`branch-name` 仍按 `^(feat|fix|refactor|docs|ci)/[a-z0-9-]+$` 判，未偷偷放行 `breaking/` 前缀）。五项都在 `ci/mutation-scratch` 上用临时提交真跑、每次 `git reset --hard` 回基线，`git diff` 与分支都还原。
- 门禁 15 的 spec 段变异实测（#88）——① 把 §4.1 props 的 `label` 改成 `text` → rc=1，点名「spec 侧多出字段：KitButton.text（§4.1；源码 `docs/api/kit-button.md` 无此 props/slot/事件）」+「源码侧多出字段：KitButton.label」；② 删掉 §0.1 的 `KitSnackbar` 行 → rc=1，点名「§0.1 未登记组件：KitSnackbar（§4 有契约行，登记表缺行）」；③ 新增一行 `| KitButton | size | planned | — |`（无 issue）→ rc=1，点名「§0.1 第 34 行：planned 缺 issue（KitButton.size）」+「planned 字段不在 §4 契约里」。三项都现场还原 → rc=0、`PASS spec: components=27 fields=145 planned=0 fail=0`、`git diff` 只剩正式改动。

- 门禁 12 绑定不变量实测（#83；#74 的 `no-sample` 口径已被 by-design 取代，旧样本的三个形状断言 `link-decorator` / `link-default` / `linkInitial` 仍在）——① 临时给 `KitBadge` 加一个 `@Link count: number = 0;` → `--check` 报 `links=1 binding=unidirectional`、`problems=4`，点名 `COUNT docs/decisions/0008-unidirectional-binding-only.md [binding-contradicts-adr]`（另两条是该页 `link-decorator` / `link-default` 形状断言）、rc=1；② 删掉 ADR 0008 的 `binding: unidirectional` 行 → `binding=(missing)`、`COUNT … [binding-adr-missing]`、rc=1；③ `--check --require-links` → rc=1 并点名 `COUNT docs/api [link-no-sample]`「先改 ADR 0008（marker 改判或新增 ADR）再补样本」；三项全部还原后 `links=0 (by-design, ADR 0008) binding=unidirectional` + 2 条 WARN、rc=0、`git diff` 干净。

## 7. 升级路径：接 self-hosted runner 做真构建

GitHub-hosted runner 上装 DevEco SDK 不现实（体积大、许可与网络受限、每次运行重建环境）。需要「CI 真的能构建」时按下面顺序升级：

1. 在一台内网机器（Linux x86_64，装好 DevEco Studio / Command Line Tools + hvigor + JDK 17）注册 self-hosted runner，标签如 `self-hosted, harmonyos, sdk-26`。
2. 新增 job（例如 `build`），`runs-on: [self-hosted, harmonyos, sdk-26]`，步骤：`scripts/build.sh`，并 grep 构建日志里的 `ArkTS:ERROR` 判 0。
3. 门禁分档：`pull_request` 只跑 `light-gates` + 构建 + lint-arkts；`push` 到 main 追加完整用例与 HAR 打包。
4. 缓存：把 `~/.hvigor` 与各模块的 `oh_modules` 做成持久目录（self-hosted runner 天然保留），避免每次重新拉依赖。
5. 串行化：构建机会被并发抢占，给 build job 加 `concurrency` 或 runner 侧锁，避免同时跑 hvigor。
6. 分支保护把新 job 加进必需检查；旧的十六道纯静态轻门禁继续保留（便宜、快、失败定位准）；接上构建 job 后第 16 道就能从 SKIP 转成真跑（构建 job 已产出 HAR，把 step 16 的 SKIP 换成 `node scripts/check-package.mjs` 即可）。

真机构建之外还想跑视觉回归，就再往上一档：把 `apk2hap ui-check` 之类的截图比对挂到 self-hosted runner 上（需设备或模拟器 + 固定分辨率）。那一步才真正覆盖「材质 / 动效观感」，GitHub-hosted runner 永远做不到。

## 8. 分支保护建议（仓库设置，不由本文件生效）

- main 保护：禁止直推，必须走 PR（裁决见 `docs/decisions/0002-pr-only-flow.md`）。
- 必需状态检查：`ci / light-gates (no build)`；接入 self-hosted 后追加 build job 的检查名。
- 合并方式统一 squash，PR 头提交名按 conventional commit 写；合并命令只用 `gh pr merge --auto --squash`，不用 `--admin`。

## 9. issue / PR / 标签

- `.github/ISSUE_TEMPLATE/bug_report.yml`：现象 / 复现步骤 / **影响风格、色板还是组件** / 是否已跑 `scripts/build.sh` / 复现环境 / 工具链版本。
- `.github/ISSUE_TEMPLATE/feature_request.yml`：动机 / 期望形态与接口 / 影响范围 / 是否与 MD3 官方规格对齐 / 是否已跑 build.sh。
- `.github/ISSUE_TEMPLATE/config.yml`：关闭空白 issue，引导先读本文件与 spec。
- `.github/pull_request_template.md`：token 三件套（bump version + `shared/tokens.hash` + CHANGELOG）、只从 `@arkui-kit/md3` 导入、文档路径同步、已跑 build.sh、视觉截图、JSON 可解析、事实页/裁决同步、PR 卫生。
- `CONTRIBUTING.md`：事实分层规则（能判定的写门禁 / 上游值写 facts 页带版本锚 / 本仓现状用 facts-report 现算 / 说明放 issue）与提交纪律（一 issue 一分支一 PR、squash、path-scoped add）。
- `.github/labels.yml`：标签表（数据文件，当前没有自动同步 workflow）。首次初始化标签时手动跑一次：

```bash
gh label create "style/md3"          --color 6750A4 --description "MD3 风格与视觉口径" --force
gh label create "area/tokens"        --color 1E88E5 --description "tokens 真源与 hash" --force
gh label create "area/theme"         --color 7B1FA2 --description "AppTheme / 色板 / 动效时长" --force
gh label create "area/components"    --color 2E7D32 --description "atoms / molecules / organisms" --force
gh label create "area/demo"          --color EF6C00 --description "demo 演示页" --force
gh label create "area/docs"          --color 00838F --description "README / ATOMIC / docs" --force
gh label create "area/ci"            --color 455A64 --description "workflow / 门禁脚本 / 模板" --force
gh label create "breaking"           --color B00020 --description "破坏性变更" --force
gh label create "needs-device-test"  --color FBC02D --description "必须真机或模拟器实测" --force

## 10. 三工程结构与鸿蒙包编译（本地判据 / CI SKIP / 本机阻塞）

- **三工程 = 两个 HAR 模板包 + 一个 HAP demo**（ADR 0011）：仓根不再是 hvigor 工程。`packages/md3/`（`@arkui-kit/md3`，`runtimeOS: OpenHarmony`，入口 `bash scripts/build.sh`）与 `packages/harmony/`（`@arkui-kit/harmony`，`runtimeOS: HarmonyOS`，**独立 hvigor 工程**，入口 `bash packages/harmony/build.sh`）各带一个 HAR 模块（`kit/` / `kit-harmony/`），只出 HAR；`demo/` 是第三个工程（HAP），入口 `bash demo/build.sh`。`runtimeOS` / `compileSdkVersion` 是 product 级配置，一个工程只能有一套，所以两包必须两个工程（ADR 0010 §2）；两包版本锁步、接口以 `shared/contract/index.contract.json` 为单一源（ADR 0010 §1、§2）。
- **demo 是第三个工程（布局 P2a / #165）**：`demo/` 是独立 HAP 工程（`runtimeOS: OpenHarmony`、`compileSdkVersion` 26.0.0），源码模块在 `demo/entry/`（原 `demo/src/` 用 `git mv` 搬入），工程壳是 `demo/build-profile.json5` / `demo/hvigorfile.ts` / `demo/hvigor/` / `demo/AppScope/`。为什么必须独立：hvigor 的 entry HAP 模块必须落在工程根内，挂在 `packages/md3/` 下会报 `00306052 Cannot depend on HAP modules outside of this project`。依赖口径是**预构建 HAR**：`demo/entry/oh-package.json5` → `file:../../out/har/md3.har`，**不写**源码 `file:` 依赖（源码依赖会继承消费工程 runtimeOS，ADR 0010 §7）。入口 `bash demo/build.sh`（select-style --check → ohpm install --all → assembleHap，零门禁调用）；`scripts/build.sh` 的 4/5 段委托它，5/5 段把 HAP 收到仓根产物目录。
- **CI 形态**：`.github/workflows/ci.yml` 加了 `harmony build rehearsal (needs HarmonyOS SDK, skipped)` step，只守 `packages/harmony/build.sh` 存在并打印 `SKIP`，**不编、也不假装编过**（ADR 0010 §3）。它不满足 `node ... .mjs` 的解析形状，所以不进入第 1.1 节的集合校验，白名单无需扩条。
- **两包导出集差集（contract 新字段，波 3a / #149）**：`shared/contract/index.contract.json` 的 `packages.harmony.notProvided` 记录「md3 有、鸿蒙包不提供」的 24 个导出名与理由，`reasonEnum` 只允许两种取值——`官方无对应件`、`必须自绘（违禁自绘约束）`；`renamed`（当前 1 条：`Md3ThemeMode` → `KitThemeMode`）与 `harmonyOnly`（当前 2 条）把两侧导出集的差集账做平：`counts` 里写死 `73 − 51 = 25 = 24（entries）+ 1（renamed）`，`onlyInHarmony` = 3（其中 1 个是改名目标名）。差集按两包 `Index.ets` 的**实际**导出集现算，不按组件清单抄。
- **本地判据**：`bash packages/harmony/build.sh` → 产出 `harmony.har`（构建产物目录，走 `.gitignore` 的 out 规则）并打印包内 tar 清单；**不安装、不上设备**。SDK 解析走 `DEVECO_SDK_HOME`：hvigor 按 runtimeOS 二选一（HarmonyOS 读 `DEVECO_SDK_HOME` 的 `hwsdk.dir`，OpenHarmony 才读 `OHOS_BASE_SDK_HOME`，见 `hvigor-ohos-plugin/src/sdk/lib/property-get.js`）。
- **三条命令的共同前置**：Node 20 + JDK 17；`OHOS_BASE_SDK_HOME`（md3 / demo，缺省 `/opt/deveco-sdk/openharmony-sdk`）、`DEVECO_SDK_HOME`（harmony，缺省 `/opt/deveco-sdk`）、`HVIGOR_HOME`（缺省取 cmdline 版；编 OpenHarmony 工程需指到 DevEco Studio 自带的那份，否则 `00302013`）；`~/.ohpm` 不可写时 `demo/build.sh` 把 ohpm 的 `HOME` 落到 `demo/` 的产物目录 `out` 下的 `ohpm-home`。
- **门禁的路径口径**（三工程落地后）：第 5 道扫 `README.md`、`ATOMIC.md` 与 `docs/` 全部 `.md`（规则见 §5）；第 14 道的版本源 8 处含 `demo/entry/oh-package-lock.json5`；第 16 道只吃 md3 的 `out/har/*.har`；第 17 道吃两包 `Index.ets` 与 `docs/api` / `docs/api-harmony`。
- **本机构建状态（2026-12-05 实测，已跑通；两个环境前提都不改仓配置）**：
  - 工具链：Command Line Tools `26.0.1.290` + hvigor `6.26.21`，内置 HarmonyOS SDK `26.0.1`；本机已装 `deveco-sdk 26.0.1.290-6`（`/opt/deveco-sdk/HarmonySDK/26.0.1/sdk-pkg.json`，`displayName: HarmonyOS 26.0.1`）。`compileSdkVersion` 仍按官方 00303-1 省略，由内置 SDK 决定。
  - 前提一（SDK 目录名）：`hos-sdkmanager-common/build/src/hos/loader/hos-location-mapper.js` 的 `generateSdkName()` 按 `sdk-pkg.json` 的 `stage: Beta1` 把期望目录名算成 `26.0.1-B1`，而 Arch 包装成 `26.0.1` → `00303312 SDK_COMPONENT_NOT_FOUND`。环境侧修法（不入仓）：`ln -s 26.0.1 /opt/deveco-sdk/HarmonySDK/26.0.1-B1`。
  - 前提二（hvigor 来源）：本机 cmdline hvigor（`/opt/deveco-sdk/cmdline-tools/hvigor`，同为 6.26.21）直连编 OpenHarmony 工程报 `00302013 root node is not yet available`；`HVIGOR_HOME=/opt/deveco-studio/tools/hvigor` 下同一版本可正常构建，两个入口都在该 HVIGOR_HOME 下通过。
  - 实测产物：`bash packages/harmony/build.sh` → `packages/harmony/out/har/*.har`（24.3 KB / 30 tasks）；`bash scripts/build.sh` → 门禁全绿 + `out/har/md3.har` + `out/demo/*.hap`。**未绕过**：不改 `runtimeOS`、不伪造 SDK 版本、不跳门禁。
- **本机 2026-12-06 现状（#157 装机实测，仍不改仓配置）**：
  - 前提一的失败形态升级：`/opt/deveco-sdk` 所在挂载现在**只读**，`ln -s 26.0.1 /opt/deveco-sdk/HarmonySDK/26.0.1-B1` 直接报「只读文件系统」，故 `bash packages/harmony/build.sh` 在本机会停在 `00303312`。替代（同一个 SDK，只换目录名与查找根）：在可写目录建 `<root>/HarmonySDK/26.0.1-B1 -> /opt/deveco-sdk/HarmonySDK/26.0.1`（如 `packages/harmony/out/sdkroot`，已被 out 忽略），构建时 `DEVECO_SDK_HOME=<root> bash packages/harmony/build.sh`。
  - **第二个 app 已删除（布局 P3 / #170，ADR 0010 §8）**：`packages/harmony/` 下的 `demo/` 目录（module `demo_harmony`）随本笔退场，`packages/harmony/build-profile.json5` 只剩 `kit_harmony` 一个模块，`bash packages/harmony/build.sh` **只出 HAR、不出 HAP、不签名、不上设备**（原 `sign-and-install.sh` 在 `packages/harmony/` 下，因唯一消费方是那个 HAP 而一并删除）。要看鸿蒙风格的运行画面走三步：`bash packages/harmony/build.sh` → `node scripts/select-style.mjs --template harmony` → `bash demo/build.sh`；整链门禁仍只在 md3 落地态判（切完必须切回）。
  - 版本口径：`compatibleSdkVersion` / `targetSdkVersion` 是产物 `module.json` 的 `minAPIVersion` 来源，不是装饰。本机模拟器 `const.product.software.version=260000`：写 26.0.1 → 产物 `minAPIVersion=260001026` → `hdc install` 报 `9568297 older sdk version in the device`；写 26.0.0 → `260000026` → 实装 + `aa start` 冷启动通过（签名 901,115 B）。`compileSdkVersion` 仍省略，显式写编不过（`26.0.1` → 00303312、`26.0.1(26)` → 00303313）。
- **仓根伞工程（W3 / #191、#193；ADR 0011 的追加节）**：仓根 `build-profile.json5` 变成**伞工程**，`products` 四个——`default`（OpenHarmony，挂 `md3` / `core` / `demo`）、`harmony`（HarmonyOS，挂 `kit_harmony`）、`md3_harmony`（HarmonyOS，再编一份 md3 HAR，挂 `md3` / `core` / `demo`）、`dual`（HarmonyOS，两包同装，挂 `md3` / `core` / `kit_harmony` / `demo`）。`modules[].srcPath` 指到既有工程里的**模块目录**（`packages/md3/kit`、`packages/core/kit-core`、`packages/harmony/kit-harmony`、`demo/entry`），**真实模块位置未变**；它只服务 IDE 索引与多 product 调试，不取代三个子工程的构建入口。
  - 两条硬约束：① **必须有一个叫 `default` 的 product**，否则 `00303040 Configuration Error / Unable to find or load the default product`（显式传别的 product 名也救不回来）；② **伞工程内所有模块必须解析到同一份 `hvigor-ohos-plugin`**，否则 `00308018 e.getModule is not a function`（模块级 `node_modules/@ohos` 软链指向不同物理副本即触发，双向可复现）——动伞工程前清掉模块级软链，让 node 统一向上解析。
  - **`UMBRELLA_HVIGOR_HOME`**（缺省 `/opt/deveco-studio/tools/hvigor`）：伞工程必须用 **DevEco Studio 自带**那份 hvigor；cmdline-tools 那份同为 6.26.21，但在伞工程上报 `00302013 Script Error / The root node is not yet available for build`。子工程继续用 `HVIGOR_HOME`，行为不变。
  - 日常不需要手敲伞工程命令：`scripts/build.sh` 的 2/5b 段在 dual 落地态自动跑 `-p product=md3_harmony -p module=md3@default assembleHar`，`demo/build.sh` 在 dual 档自动跑 `-p product=dual -p module=demo@default assembleHap`。

```

## 11. 切风格模板（demo 的 md3 ↔ harmony）

`demo/` 是**单模板落地**：一个 hvigor 工程只能有一套 `runtimeOS`，所以换风格 = 重写生成物 + 重新构建，不是运行时切换（ADR 0010 §4）。入口只有 `scripts/select-style.mjs`：

```bash
node scripts/select-style.mjs --template harmony        # 切到鸿蒙风格包（写盘）
node scripts/select-style.mjs --template md3            # 切回 md3（写盘）
node scripts/select-style.mjs --check --template md3    # 只校验、不写盘（demo/build.sh 用这一档）
```

一次切换重写**三件必须同源的文件**（都标了「由 select-style 生成，勿手改」）：

| 文件 | 内容 | 不同源的后果 |
|---|---|---|
| `demo/entry/oh-package.json5` | 只依赖所选包的**预构建 HAR**：md3 → `file:../../out/har/md3.har`；harmony → `file:../../out/har/harmony/harmony.har` | ohpm 解析不到包 / 装到的还是另一个包 |
| `demo/build-profile.json5` | `products[0].runtimeOS` 随模板（md3 → `OpenHarmony`，harmony → `HarmonyOS`）；`compileSdkVersion` **只在 OpenHarmony 写**（HarmonyOS 工程省略，官方 00303-1，见 §10）；`compatibleSdkVersion` / `targetSdkVersion` 恒 `26.0.0` | HAR 的 `compatibleSdkType` 与工程 runtimeOS 对不上：编不过，或装机报兼容性错 |
| `demo/entry/oh-package-lock.json5` | 按所选 HAR 内层 `package/oh-package.json5` 的 version 重写（HAR 还没构建出来时回落 `shared/version.json` 的登记值） | 第 14 道读到的版本与真源不一致 |

`--check` 只校验不写盘，并且判「三件与所选模板同源」：显式给 `--template` 时还要求盘上落地的就是这个模板；依赖 / `runtimeOS` / lock 任一不符即 rc=1，点名文件、当前值与应为值（例：`demo/build-profile.json5 与所选模板 harmony 不符：当前 runtimeOS=OpenHarmony（应为 HarmonyOS）`）。

**切换后必须重跑的两步**（都不会自动发生）：

- `ohpm install --all`：依赖换了，`oh_modules` 与 lock 都要重解析。`bash demo/build.sh` 已含这一步，所以换完模板**重跑它**即可。
- **第 14 道** `node scripts/check-release.mjs`：它读 `demo/entry/oh-package-lock.json5` 里 `@arkui-kit/md3` 的条目；切成 harmony 后那条目不存在，这一道按现有判据会红。**判据不改**——整链门禁只在 md3 落地态判：`scripts/build.sh` 开头加了前置，看出 demo 落地 harmony 就直接退出并提示切回。

同理第 2 / 3 道（消费方只许 `from '@arkui-kit/md3'`）在 harmony 落地态也会红：适配层会 `import '@arkui-kit/harmony'`。所以**验完 harmony 必须切回 md3 再跑门禁**。

### 11.1 完整验证链（本机实测命令）

```bash
# ① md3 侧
node scripts/select-style.mjs --check --template md3
bash demo/build.sh                    # → demo/out/demo/*-unsigned.hap
# 签名 + hdc install -r + aa start（签名链见 §10；未签名 HAP 取 demo/out/demo/demo-default-unsigned.hap，
# 签名产物落 out/sign/demo-default-signed.hap）
bash scripts/sign-and-install.sh

# ② harmony 侧（先出 HAR，再出 HAP；SDK 目录名前见 §10）
node scripts/select-style.mjs --check --template harmony
DEVECO_SDK_HOME=<root> bash packages/harmony/build.sh
DEVECO_SDK_HOME=<root> bash demo/build.sh

# ③ 切回 md3 再验一次，然后跑整链门禁
node scripts/select-style.mjs --template md3
bash demo/build.sh
bash scripts/build.sh                 # 十七道门禁 + 产物
```

| 步骤 | 判据 |
|---|---|
| `--check --template <模板>` | rc=0（PASS 行末尾报 `switch=<模板>`） |
| `bash demo/build.sh` | `BUILD SUCCESSFUL` + demo/out/demo/ 下出 `*-unsigned.hap` |
| 装机 | `hdc install -r` 打 `install bundle successfully`，`aa start` 打 `start ability successfully`（只装与启动，不模拟触控、不截图） |
| `bash scripts/build.sh` | 十七道门禁全 PASS（md3 落地态；2026-12-06 实测 `fail=0`） |

`demo/build.sh` 不再假定 md3：它从 `demo/entry/oh-package.json5` 的依赖反推模板，据此选 `OHOS_BASE_SDK_HOME` / `DEVECO_SDK_HOME`、按模板找 HAR 落位（harmony 缺件时从 packages/harmony/out/har/harmony.har 拷一份到仓根），并让 `select-style --check` 按同一模板校验。

### 11.2 上一笔登记的两个阻塞（已打通）

- **harmony 落地态下 `bash demo/build.sh` 出 HAP**：原阻塞是 `demo/entry/src/main/ets/pages/Home.ets` 静态 import 了 `demo/entry/src/main/ets/ElevationLadder.ets`（`select-style` 的 `MD3_ONLY_ALLOW` 唯一豁免，用 md3 独有的 `AppTheme.elevation` / `KitShadow`），ArkTS 按可达源集编译 → `10505001 Cannot find module '@arkui-kit/md3'`。现在 Home 不再引它：elevation 页签只留一行提示 + 复用页内已有的路由入口 this.open 跳到 pages/Elevation。正文仍只在那一页里（md3 侧功能不变），鸿蒙侧该页签本来就被 `KIT_CAPS.elevation` 整块裁掉。
- **`scripts/sign-and-install.sh` 的未签名 HAP 路径**：已从 P2a 之前的 demo/build 下 outputs 改到 demo 内的 demo/out/demo/（`demo/build.sh` 的产物，两种模板都出这一份），签名产物落 out/sign/；缺件时的报错也点名该跑哪条命令。

### 11.3 dual 装配档（两包同装 + 运行期切风格）

`dual` 是第三档模板：demo **同时**消费两包 HAR，运行期按 `kit.style` 切组件实现（ADR 0010 §9.2）。

```bash
bash scripts/build.sh                            # 2/5 出 md3(OpenHarmony) HAR；dual 落地态时 2/5b 另出 md3_harmony 版
bash packages/harmony/build.sh                   # 鸿蒙包 HAR
node scripts/select-style.mjs --template dual    # 写依赖 / runtimeOS / lock / installed
bash demo/build.sh                               # dual 档走伞工程 -p product=dual -p module=demo@default assembleHap
node scripts/select-style.mjs --check --template dual   # 只校验：三件同源 + 落地档 == dual
```

| 判据 | 期望 |
|---|---|
| `--check --template dual` | rc=0（`installed=[md3,harmony]`、依赖两条、`runtimeOS=HarmonyOS` 且不写 `compileSdkVersion`） |
| `bash scripts/build.sh` | 十七道 PASS；第 17 道 C4 判 `dual` product（`runtimeOS=HarmonyOS` + 覆盖 `md3` / `kit_harmony`） |
| HAP 内 `pkgContextInfo.json` | 同时列 `@arkui-kit/md3` 与 `@arkui-kit/harmony`（两套实现都编进了宿主） |

- **切换只作用于组件实现**：适配层只装一套主题入口（`AppTheme` / `KitTheme` / 色板取 md3），设置页的主题模式 / 色板 / 沉浸光感**不受**风格影响（ADR 0010 §9.5）。
- **两条保不住项**（ADR 0010 §9.4）：`@BuilderParam` 槽两包合计 9 处、门面只承载 6 处；切风格必然重建子树。
- 切到别的档之后再跑整链门禁要先切回：`scripts/build.sh` 开头会拦下「纯 harmony 落地」的档（第 2/3/14 道按 md3 消费方判），dual 档本身可直接跑。