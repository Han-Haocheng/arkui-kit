# 0010 多包多风格：不同风格是不同的包，接口一致、只打包不同

> **状态：方向已定、细节待定。** 用户 2026-12-05 拍板「**不同的风格是不同的包，但接口一致，只是打包不同**」。
> 本条记录已取证的架构结论、已定的四条落地口径，以及 **3 处仍待用户拍板的 open**。未定项不阻塞本条成立，但阻塞实现 PR。

## 背景

现状是**一个包、两套风格**：`kit/` 一个 hvigor 工程，`md3` 与 `harmony-next` 两套 token 表在运行时按 `AppTheme.style` 切换，组件源码 0 行风格分支（门禁 10 守）。
用户的方向是「风格拆包」：消费方要哪种风格就装哪个包，接口一模一样。这带来四个必须先定的问题：包怎么放、`runtimeOS` 怎么分、接口怎么保证一致、风格怎么选。

## 决定

### 1 `kit/` 原地保留为 `@arkui-kit/md3`，不重命名

保持 `runtimeOS: OpenHarmony`、包名 `@arkui-kit/md3`、目录不搬不改名。

- 理由：重命名只打断 16 道门禁里的路径引用与 demo 的 `file:../kit` 依赖，**没有架构收益**——成本全在路径与配置，收益只有「名字好看」。
- 后果：`kit/` 同时是「md3 包」与「接口契约的来源之一」，但**不是唯一源**（见 §3）。

### 2 新增 `harmony/` 作为**独立 hvigor 工程**，承载 `@arkui-kit/harmony`

`harmony/` 是第二个包，`runtimeOS: HarmonyOS`，与 `kit/` **并列而不是嵌套**。

- 理由：`runtimeOS` 与 `compileSdkVersion` 是 **product 级**配置——一个 hvigor 工程只能有一套，两包无法同根共存；靠「同一个模块换 product」也不行，那仍是同一个工程、同一套 `runtimeOS`。
- 后果：两包各自独立构建、独立产物；共享的只有接口契约（§3）与生成脚本。

### 3 接口一致靠**单一源 `contract/`** + 新第 17 道 `check-contract.mjs`

- `contract/` 是两包 `Index.ets` 导出集与两包 API 文档的共同源：**两包导出集 == contract**，**两包 `docs/api/<pkg>/` == contract**。
- 新增第 17 道门禁 `check-contract.mjs`（实现时落地，本条只定口径）：contract 与两包导出集、两包 API 文档三方对拍，任一侧多出 / 缺少 / 改名即红；门禁数 **16 → 17**。
- **不采用「md3 为源」**：那会让 `@arkui-kit/md3` 变成特权包，harmony 的合法差异只能走「例外表」，而例外表会随时间腐化成第二套契约。单一源 + 三方对拍没有特权方。

### 4 风格切换从运行时变**编译期**

- `KitStyleId` 在各自包内收窄为**单字面量**（md3 包里是 `md3`，harmony 包是 `harmony-next`）：改传另一种风格在**类型层就不可达**，不再有「装了两套 token 只跑一套」的运行时分支。
- demo **只保留一个**：页面统一从生成桶 `kit.generated.ets` import，由 scripts/select-style.mjs（待建）按选定风格**重写**该桶指向哪个包。
- 后果：切换风格 = 换一个生成文件 + 重新构建；`AppTheme.style` 的运行时切换在拆包后退化为编译期常量，实现 PR 需同笔改 spec 口径。

### 5 HDS 能力边界（实测）

`@kit.UIDesignKit`（`/opt/deveco-sdk/HarmonySDK/26.0.0/hms/ets/kits/@kit.UIDesignKit.d.ts`，2026-12-05 取证）实测导出：`HdsTabs` / `HdsSnackBar` / `HdsSideMenu` / `HdsListItem` / `HdsNavigation` / `HdsSideBar` / `HdsActionBar` / `HdsListItemCard`。

- **没有** `HdsButton` / `HdsCheckbox` / `HdsRadio` / `HdsSlider` / `HdsSwitch` / `HdsChip` / `HdsProgress` / `HdsBadge` / `HdsDivider`。
- 即**约 8 个组件有对位**（#116 矩阵口径记 8/33；按当前组件数算约 8/31），其余仍自绘 + 换 token。HDS 不是「另一套全量组件库」，别按「全换 HDS」排期。

### 6 验收可行性：本机模拟器就是 HarmonyOS，HDS 可在本机验收

此前假设「harmony 包只能上真机验收」——**已推翻**（2026-12-05 实测）：

- 本机模拟器 `127.0.0.1:5555` 实为 **HarmonyOS**：`const.product.os.dist.name=HarmonyOS`、`apiversion=26`；
- `syscap.json` 含 `SystemCapability.UIDesign.HDSComponent.Core` 与 `.Full`；
- 结论：**HDS 包可在本机验收**（编译 + 静态验收；触控与观感仍按既有纪律由用户人测）。

### 7 demo 必须消费**预构建 `.har`**

- 不能用 `file:` 源码依赖：源依赖会**继承消费工程的 `runtimeOS`**，`@hms.hds.*` 在 OpenHarmony 工程里编不过。
- 因此 demo 对两个包都按「预构建 `.har` + `ohpm install`」消费；这也反过来约束构建顺序：先出包，再装 demo。

## 待用户拍板（open，3 条）

| # | 决策点 | 候选 | 现状 |
|---|---|---|---|
| 1 | 两包版本是否**锁步** | ① 锁步：`0.18.0` 双包首发、版本号永远相同；② 独立演进 | 未定 |
| 2 | `contract/` 是**人工冻结的源**，还是「md3 为源 + 生成」 | ① 人工源（本条倾向）；② `kit/` 为源自动生成 | 未定（§3 已否掉「md3 为源」，仍需用户确认） |
| 3 | 是否接受「`harmony` 包编译只在本地跑、CI 记 SKIP」 | ① 接受（与第 16 道同口径）；② 不接受，必须让 CI 真编 | 未定 |

## 后果与边界

- **只增不改**：本条不修改 0001 / 0004 的历史正文。0004 记录「本仓是多风格模板」，本条把「多风格」从「运行时切」推进到「编译期拆包」——两者不冲突，但 0004 里的「换风格 = 换 token 表」在拆包后要按 §4 重新解释（实现 PR 同笔补 spec）。
- **风险**：接口一致一旦漏检，两包会静默分叉——所以第 17 道门禁是本条的**前提**，不是可选项。
- **不做**：不重命名 `kit/`、不做「一个工程两个 product」、不一次开三包以上（第二套风格先按 harmony 落地，再谈第三套）。
## 已定项（2026-12-05 用户拍板）

> 本节只追加，不改上文任何一条：上面「待用户拍板（open，3 条）」的原文与三处「未定」**保留不动**（本目录只增不改）。三条 open 已由用户 2026-12-05 拍板，口径以本节为准；本节与上文冲突时以本节为准（§5 逐条列出）。

### 1 版本锁步：两包同版本，首发对齐 0.18.0

- `@arkui-kit/harmony` 首发即对齐 **0.18.0**，与 `@arkui-kit/md3` **同版本号**，此后两包版本永远相同——open 第 1 行取候选 ①，否掉候选 ②「独立演进」。
- **单一 `shared/version.json` 为源**：两包版本只在一处维护，`oh-package.json5` 的 `version` 由它写入 / 校验，不再各自手改。
- 第 14 道发布治理门禁（`scripts/check-release.mjs`）**扩成「多包版本一致」**：只 bump 其中一个包即 FAIL。现行「`HAR_VERSION` ↔ `kit/oh-package.json5` ↔ CHANGELOG 顶部版本锚」三处对账保留，另加「两包 `oh-package.json5` 版本 ↔ `shared/version.json` ↔ 彼此相等」一类；**扩维不新增门禁脚本**，第 14 道仍是第 14 道。

### 2 `contract/` 冻结为人工维护的单一源

- `contract/` **冻结为人工维护的单一源**，**不从 md3 生成**——open 第 2 行取候选 ①，且不留「先人工、以后再生成」的模糊态。
- 两条理由：
  1. 生成式（md3 → contract）会让 `@arkui-kit/md3` 变成**特权包**：md3 一改，harmony 侧契约被动跟变，「单一源 + 三方对拍」的意义随即消失（与上文 §3 否掉「md3 为源」同因）；
  2. 鸿蒙侧的官方组件差异**必须显式登记**：「这里鸿蒙只能这样」要写成 contract 里的一行，而不是生成脚本里的一个例外分支；默认跟 md3 等于把差异藏进脚本，几笔之后就是第二套契约。
- 因此第 17 道 `check-contract.mjs`（实现时落地，本条只定口径）判的是 contract 与两包导出集、两包 API 文档**三方逐字节相等**，**不是「与 md3 对齐」**。

### 3 `harmony` 编译只在本地、CI 记 SKIP

- open 第 3 行取候选 ①：**接受**「`@arkui-kit/harmony` 编译只在本地跑、CI 记 SKIP」。
- **CI 只守静态契约一致性**：两包 `Index.ets` 导出集与 props / slot / 事件名**逐字节相等**（第 17 道门禁）；CI 不编 harmony 包。
- **编译验证走本地**：`bash harmony/build.sh`；**PR 模板必填 hvigor 末行回执**（末行即结论行），人审据此判断这一笔是否真编过。
- **不做 SDK 镜像**：不为让 CI 能编而拉 OpenHarmony / HarmonyOS SDK 镜像；口径与第 16 道「本地构建产物对账」同族——本地能力缺的项记 SKIP，**不假装跑了**。

### 4 顺序调整：波次改为 harmony-first

用户同笔决定「**先推进鸿蒙风格，再推进 MD3**」，推进次序因此改为 **harmony-first**：

- **harmony 风格先行**：鸿蒙包骨架、HDS 对位与官方件差异登记按波次先推；
- **md3 侧只保留已在跑的收尾**，不再新开 md3 波次；已开的 md3 收尾项做完即止。
- 波次的**内容与判据不变**（见 0009 §6 的 W1 / W2 / W3 与 #116 可行性矩阵），变的只是**执行次序**；每条仍是一个 PR、可独立回滚。
- 本条不修改 §1–§7 的任何已定口径。

### 5 与上文的已知不一致（只声明，不回改）

- **门禁编号**：上文 §3 只说「新增第 17 道 `check-contract.mjs`、门禁 16 → 17」，没提第 14 道要**扩维**（多包版本一致）。两者不冲突——第 14 道改判据、不加脚本，第 17 道是新门禁，总数仍是 17——但「只提第 17 道」的表述已不完整，以本节 §1 为准。
- **索引行过时**：`docs/decisions/README.md` 第 17 行仍写「方向已定、细节待定，含 3 处 open」。本节落定后该句已过时；按只增不改未回改索引正文，留待索引维护笔同步。
### 6 鸿蒙包禁自绘（2026-12-05 追加，优先级最高）

> 本节是用户 2026-12-05 追加的决定，**优先级高于本节 §1–§4 与上文任何一条**；它收窄 §2 的「三方逐字节相等」口径（见本节末两条推论）。

- **禁自绘（2026-12-05 定死）**：在 `@arkui-kit/harmony` 里**只允许调整官方组件的参数 / 样式属性**。禁止：
  1. `Canvas` / `Path` / `Shape` / `Circle` / `Rect` 等图形组件绘制；
  2. 用 `Row` / `Column` / `Stack` 拼装仿造控件；
  3. `.overlay(builder)` 自绘状态层 / 焦点环 / 指示条；
  4. `contentModifier` 换内容树；
  5. `drawModifier`。
- **理由（用户原话）**：「都鸿蒙风格了，最多调整组件的各个参数，为啥能自绘啊，自绘那还是鸿蒙风格吗？」——自绘出来的不是鸿蒙风格，而是「长得像鸿蒙的第三方仿制件」，与本包存在的理由（消费官方能力）相悖。原来的「`contentModifier` 之外是否算自绘、等 `ar-no-selfdraw` 裁决」这条待裁决项**随之关闭**：`contentModifier` 换内容树与 `drawModifier` 都已明确禁用。
- **推论一：现状里通用的「状态层 overlay + 自绘焦点环 + 自绘选中指示条」在鸿蒙包中一律不保留**，只能用官方组件自带的按压 / 焦点 / 选中反馈。
- **推论一之二：凡官方反馈不足、或官方无对应件的组件，鸿蒙包不实现**（待裁决确认清单，逐个落）：`KitSkeletonBar`（官方无骨架屏）、`KitProgress` 的波浪档（官方 `Progress` 无波浪）、`KitTooltip`（`bindTips` 只支持 hover，触屏长按提示只能自绘），以及任何靠 overlay 状态层 / 自绘焦点环才成立的组件。`ar-no-selfdraw` 出结论后按结论宣判。
- **推论二：两包 contract 改为「可实现的交集」，而非「完全相等」**。§2 与 §3 的「三方逐字节相等」按这条收窄：contract 只登记**两包都能不靠自绘实现**的接口；只有一侧能做（或必须自绘才能做）的组件**不进 contract**，也不以「例外表」塞回 harmony 包。
- **第 17 道门禁判据随之调整**：仍是 contract ↔ 两包导出集 ↔ 两包 API 文档三方对拍，但判据从「两包完全相等」改为「**contract == 两包都能实现的交集**」——harmony 侧缺的组件不在 contract 里，md3 侧多出的组件也不在 contract 里；这样仍能拦住「一侧多出 / 缺少 / 改名」的静默分叉，**不再把「两包完全相等」当判据**。
- **同笔登记（不假装已对齐）**：本条让 0009 §2 的「10 个不可换组件」在 harmony 包里的去留变成**逐条判定**——凡落在那 10 条里的（`KitCard` / `KitCardHeader` / `KitSkeletonBar` / `KitNavigationBar` / `KitListItem` / `KitChip` / `KitSegmentedControl` / `KitCheckbox` / `KitSnackbar`），都要按「官方件 + 样式属性」重判能否实现；重判结论另开 ADR 回链本条，**本节只定原则、不逐个宣判**。
- **与 §1–§5 的关系**：§1（版本锁步）、§3（CI 只守静态契约）、§4（harmony-first 次序）不受影响；§2 的「人工维护单一源」不变，变的是 contract 的**收录口径**（交集而非全集）。

### 7 demo 拆两宿主 + 生成桶选风格（2026-12-06 追加，波 3b-1 / #151）

> 本节只追加：不改 §1–§6 与上文任何一句；与上文冲突处以本节为准（差异见本节末两条）。

- **demo 拆成两个宿主**，一个包一个宿主，互不干扰：
  1. **md3 宿主**：仓根 `demo/`（entry `demo`），消费 `@arkui-kit/md3` 的**预构建 .har**（§7 口径不变）；
  2. **鸿蒙宿主**：`harmony/demo/`（module `demo_harmony`，entry HAP），在**同一个 hvigor 工程**里以源码依赖 `file:../kit-harmony` 消费 `@arkui-kit/harmony`。
- **为什么鸿蒙宿主可以用源码依赖**：§7 的约束是「跨 runtimeOS 的源依赖会继承消费工程的 runtimeOS」——`demo_harmony` 与 `kit_harmony` 同工程、同 `runtimeOS: HarmonyOS`，不存在继承问题。**跨工程**消费仍按 §7 走预构建 .har。
- **风格选择落成生成桶 + 生成器**（§4「编译期切风格」的最小实现）：`scripts/select-style.mjs` 从 `shared/contract/index.contract.json` 的 `packages.harmony.exported`（51 个名字：29 组件 + 11 数据类型 + 11 主题入口）读出导出集，生成 `harmony/demo/src/main/ets/kit.generated.ets`——**显式具名 re-export，禁 `export *`**（与两包 `Index.ets` 同口径）。
- **生成器同时是断言器**：宿主页面对生成桶的 `import` 名必须 ⊆ 该导出集，否则 `exit 1`；页面直接 `import '@arkui-kit/harmony'`（绕过生成桶）同样判红。`--check` 档还额外对账「生成物与 contract 一致」，被 `harmony/build.sh` 在出 HAP 之前调用（生成物过期即红，构建**不**静默改写工作区）。
- **不新增门禁**：第 10 道 `check-component-purity.mjs` 的鸿蒙维只扫 `harmony/kit-harmony/src/main/ets/`，新 demo 页不在其扫描面内；生成器校验挂在 `harmony/build.sh` 上（与 §3「harmony 编译只在本地、CI 记 SKIP」同族），门禁总数仍 17。
- **产物**：bash harmony/build.sh 一笔出两件——包 harmony/out/har/harmony.har 与宿主 harmony/out/demo/*-unsigned.hap（out/ 已 ignore，不随仓分发，故这里不写成仓内路径反引号：第 5 道 check-doc-paths 只认仓库里真实存在的文件）。不装、不上设备。

#### 7.1 与上文的已知不一致（只声明，不回改）

- **`KitStyleId` 的取值**：§4 原文写「harmony 包是 `harmony-next`」，**实际代码是单字面量 `'harmony'`**（`harmony/kit-harmony/src/main/ets/theme/AppTheme.ets` 第 86 行 `export type KitStyleId = 'harmony';`）。**以代码为准**：`harmony-next` 是拆包前「一个包两套 token」里的运行时风格 id，拆包后一个包只承载一种风格，风格 id 取包名而不是历史风格名。§4 的正文不改。
- **§4 说 demo「只保留一个」**：拆包后实际是**两个宿主**（md3 宿主 + 鸿蒙宿主），因为两个包的 `runtimeOS` 不同、不可能由同一份 entry 消费。§4 中「只保留一个 demo」在拆包后的准确含义是「**每个包一个宿主**，页面统一经生成桶取组件」，本次按后者落地；§4 正文不改。
- **`select-style.mjs` 当前只覆盖 harmony 一个宿主**：md3 宿主仍直接从 `'@arkui-kit/md3'` import（`harmony` 生成桶对 md3 不适用）。把 md3 也纳入生成桶属后续波次，本节只定「一个宿主一个生成桶」的形状。

### 8 第二个 app 退场：demo 回归唯一（2026-12-06 追加，布局 P3 / #170）

> 本节只追加：不改 §1–§7 与上文任何一句；与 §7 / §7.1 冲突处以本节为准。

- **决定**：删除 `packages/harmony/` 下的 `demo/` 目录（module `demo_harmony`、entry HAP）。`@arkui-kit/harmony` 与 `@arkui-kit/md3` 一样**只出 HAR**：`packages/harmony/build.sh` 只跑 `assembleHar`，不再出 HAP、不签名、不碰设备。demo 回归**唯一**——仓根 `demo/`，经 `scripts/select-style.mjs` 切模板后可编到任一包（md3 / harmony）。
- **当初为什么会拆两个**：§6 的禁自绘把鸿蒙包的接口面收窄成「与 md3 的交集」（§6 推论二），`KitShadow` / `AppTheme.elevation` 这类 md3 独有能力在鸿蒙包不存在；当时为了「鸿蒙包也能被看见」，又不想让单 demo 的页面出现编不过的引用，就按「一个包一个宿主 + 一个宿主一个生成桶」（§7）落了第二个 entry 工程。布局 P2a（#165）把 md3 宿主独立成 `demo/` 工程、P2b（#168）把切模板的三件落盘面（依赖 / runtimeOS / lock）收成生成器管的单一真源之后，「第二个 app」的唯一职责（让鸿蒙包可编译可运行）已由**同一个 demo 换模板**承担（2026-12-06 三阶段验证通过），它退化成第二份要跟版本、要跟 lock、要在门禁里单列的负担。
- **连带面同笔处理（不留悬空引用）**：`packages/harmony/build-profile.json5` 的 `demo_harmony` 模块条目、`packages/harmony/build.sh` 的 assembleHap / ohpm / 签名段、`sign-and-install.sh`（原在 `packages/harmony/` 下，唯一消费方就是那个 HAP，已随 HAP 一并删除）、`scripts/select-style.mjs` 的 `harmony-demo` 宿主与 `legacy` 分支、`scripts/check-release.mjs` 的 `HARMONY_DEMO_LOCK`（第 14 道版本源 9 处 → 8 处）。
- **`packages.harmony.entry` 不动**：contract 里该字段当前是 `packages/harmony/kit-harmony/Index.ets`——它**本来就指包入口**（HAR 的 `Index.ets`），不指任何 demo；第二个 app 从未被它引用，故既不指向 demo 也无需删除。日后若有人想把它改指 demo，请先读本条：demo 不是包的接口面，第 17 道对拍的是包 `Index.ets` 的具名导出集。
- **保不住的（如实登记）**：删掉第二个 app 后，仓里**没有**「直接编译即得的鸿蒙风格可运行 HAP」这种形态。要看鸿蒙风格的运行画面，必须人工按序三步：`bash packages/harmony/build.sh` 出 HAR → `node scripts/select-style.mjs --template harmony` 切 demo 的三件落盘面 → `bash demo/build.sh` 出 HAP。不再有「鸿蒙宿主一键出 HAP」的捷径；且切完模板后整链门禁（第 2/3 道消费方、第 14 道 lock）在 harmony 落地态会红，必须切回 md3 再判（`scripts/select-style.mjs` 头注释的已知限制仍成立）。
- **与上文的关系**：§7「demo 拆成两个宿主」与 §7.1 的「实际是两个宿主」被本条取代（只这两处；§7 的「生成桶 + 生成器 + 生成器即断言器」口径全部保留）；§6 的禁自绘与交集口径不受影响；§4 的 harmony-first 次序不变；门禁总数仍 17（第 14 道只删一处判据，不新增脚本）。

### 9 伞工程 + 运行期切风格 + 三包锁步（2026-12-06 追加，W3 / W4）

> 本节只追加：不改 §1–§8 与上文任何一句。上文与本节冲突处以本节为准，冲突逐条列在 §9.6。

#### 9.1 更正 §2 的「一个工程只能一套 `runtimeOS`」

§2 原文写「`runtimeOS` 与 `compileSdkVersion` 是 product 级配置——一个 hvigor 工程只能有一套，两包无法同根共存」——**前半句准确、后半句被实测证伪，本节更正它，§2 正文保留不动**（本目录只增不改）。

- 准确口径：`runtimeOS`（连同 `compileSdkVersion`）**属 product**，可以在 `build-profile.json5` 的 `app.products[]` 里**按 product 各声明一份**；hvigor 用 `-p product=<name>` 取其一编译。
- 实测证据（2026-12-06，W3 / issue #190、#192）：仓根伞工程的 `products` 里同时有 `default`（`runtimeOS: OpenHarmony`）与 `harmony`（`runtimeOS: HarmonyOS`），两者**各自出包成功**——`-p product=default -p module=md3@default assembleHar` 与 `-p product=harmony -p module=kit_harmony@default assembleHar` 均 `BUILD SUCCESSFUL`；W3 又加了 `md3_harmony`（同一份 md3 源码再编一份 HarmonyOS 版 HAR）与 `dual`（两包同装），截至本节 `products` 共**四个**。
- 因此「两包各自保留工程」的**结论不变、理由要换**：不是「一个工程放不下两个 `runtimeOS`」，而是**包产物要落在不同 `runtimeOS` 上、且三包各自保留自己的构建入口与独立性**；伞工程只服务 IDE 索引与本地多 product 调试，不取代三个子工程的构建入口（见 ADR 0011 的追加节）。

#### 9.2 §4 的风格口径：可选装 1 或 N 个模板 + 运行期 `kit.style`

§4 写的是「切换风格 = 换一个生成文件 + 重新构建」（编译期）。W3 之后补一档**运行期**：

- **装 1 个模板**（`md3` 或 `harmony` 单装）：风格是编译期常量，`KitStyleId` 在包内收窄为单字面量——与 §4 原文一致。
- **装 N 个模板**（`dual` 装配档：两包同装）：适配层把两套实现同时编进宿主，**运行期**按 `kit.style` 分流。门面里 29 个 struct 各自 `@StorageProp('kit.style')`，写该键即按新风格重跑 `build()`。订阅必须下沉到每个 struct：ArkUI 是局部更新，只在页面根放一个订阅不会重建 props 未变的子组件。
- 能力探测：`KIT_CAPS.styleSwitch` **只在 dual 为 true**；单包档 false，设置页「风格（运行期切换）」整段不渲染，不留死开关。
- 落盘面单一真源：`node scripts/select-style.mjs --template <md3|harmony|dual>` 重写依赖 / `runtimeOS` / lock / `demo/templates.json` 的 `installed`；后者是「装了哪几个包」的唯一真源（第 17 道的 A 与 C1 / C2 / C3 都判它）。

#### 9.3 §6 的第 17 道：从「三方对拍」演进为 A + C1/C2/C3/C4

§6 定的是「contract == 两包都能实现的交集」，只提导出集 / 差集 / 文档三方对拍。第 17 道落地后判据扩成下面五组（**脚本仍是同一个，门禁总数仍 17**）：

| 判据 | 判什么 |
|---|---|
| A | `demo/templates.json` 的 `installed` == `demo/entry/oh-package.json5` 的 `@arkui-kit/*` 依赖集；适配层的 `@arkui-kit/*` import 集 ⊆ 依赖集 |
| C1 | 门面 `packages/core/kit-core/Index.ets` 的 `@arkui-kit/*` import 集 ⊆ `installed`（多引一个包 = 把没装的风格编进了宿主） |
| C2 | `installed` 里每个包都必须被门面 import（少引一个 = 声明装了却没接进面） |
| C3 | 门面 `kitFaceStyle` 分支里出现的风格 id 也必须在 `installed`（import 与 if 分支是两处真源） |
| C4a / C4b | 伞工程存在名为 `dual` 的 product 且 `runtimeOS = HarmonyOS`；该 product 的模块覆盖 `md3` 与 `kit_harmony` 两个包模块 |

原来的导出集对拍、`notProvided` / `renamed` / `harmonyOnly` / `counts` 差集对拍、`docs/api` 与 `docs/api-harmony` 组件页对拍**全部保留**。

#### 9.4 两条保不住项（如实登记）

1. **`@BuilderParam` 槽跨包承载不全**：两包合计 **9** 个 `@BuilderParam` 槽形态，门面只承载其中 **6** 个（生成物 `packages/core/kit-core/Index.ets` 对应的门面里 `@BuilderParam` 计数 = 6）；余下 3 个是包内专有 builder，中性门面原样转交承载不了，双包装配下只能走各包自己的实现。9 / 6 的计数取自门面生成期对拍（W2b / issue #194），本节不重算。
2. **切风格必然重建子树**：`kit.style` 一变，29 个 struct 全部重新 `build()`，子树整体重建、状态层与动效从头开始。这是「运行期切风格」的固有代价；用局部更新保住子树状态的做法与 ArkUI 的更新模型相悖，不做补偿。

#### 9.5 当前限制：切换只作用于组件实现

- **适配层只装一套主题入口**：`AppTheme` / `KitTheme` / 色板全部取 **md3** 那一套；因此设置页的**主题模式 / 色板 / 沉浸光感**三段**不受** `kit.style` 影响——切风格只切「组件实现用哪个包」。
- **为什么不做两套主题入口**：把两套同名 `AppTheme` 同时进适配层等于把**风格塞进主题层**，与 §4「风格是包、主题是正交维度」相悖（ADR 0001 / 0005）。要让主题也跟着切，得先新增一条裁决，不在本节范围。
- 口径：`styleSwitch` 的语义是「组件实现可切」，**不是**「整套视觉可切」；文档不得表述成后者。

#### 9.6 与上文的已知不一致（只声明，不回改）

- §2 的「一个工程只能一套 `runtimeOS`」→ 见 §9.1 更正（原文保留）。
- §4 的「风格切换 = 编译期」→ 见 §9.2 补运行期一档（原文保留）。
- §6 的「第 17 道 = 三方对拍」→ 见 §9.3 扩成 A + C1/C2/C3/C4（原文保留）。
- 本节 §1 说的「两包锁步」→ 本节起为**三包锁步**：`@arkui-kit/md3` / `@arkui-kit/harmony` / `@arkui-kit/core` 版本全等，当前 **0.19.0**；第 14 道判据扩成三包全等，脚本不变。



- **路径更新登记（#209 / S6b-2）**：上文 C1 行与 §7 第 1 条里指向门面生成物的两处路径，已随该生成物退场改为其后继路径 `packages/core/kit-core/Index.ets`（仅路径跟随搬迁，判据与结论未改）。
