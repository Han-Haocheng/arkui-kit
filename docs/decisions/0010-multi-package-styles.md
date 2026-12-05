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
