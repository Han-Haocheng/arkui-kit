# arkui-kit 接手文档

> 读者：下一个接手本仓的会话（假设你完全不了解本项目）。
> 本文所有计数与读数都是 2026-12-07 在本机实跑得出，逐条对应文末「核实清单」；未亲自跑过的项已显式标注「未核实」。
> 与本文冲突时，以仓内代码、门禁脚本与 `docs/decisions/` 为准——那些是唯一真源，本文只是入口地图。

## 1 一句话定位

arkui-kit 是**多风格 UI 模板库**，不是单一应用的组件库：

- `@arkui-kit/md3` 与 `@arkui-kit/harmony` 是**两套风格模板包**，接口一致、只打包不同（前者 Material 3 风格，后者鸿蒙风格且**禁自绘**，只准官方组件 + 样式属性）；
- `@arkui-kit/core` 只出两套模板共用的契约类型与状态，**不含任何组件**；
- `demo/` 是仓里**唯一**的应用示例（HAP），经预构建 HAR 消费所选模板包。

目标不是「做完整组件库」，而是把 token → 主题 → 组件 → 演示页这条链跑通、可对拍、可按同一纪律扩件。

## 2 当前目录与工程结构

```text
arkui-kit/
├── build-profile.json5        伞工程：四个 product（default/harmony/md3_harmony/dual）
├── packages/
│   ├── md3/kit/               @arkui-kit/md3      HAR，runtimeOS=OpenHarmony
│   ├── harmony/kit-harmony/   @arkui-kit/harmony  HAR，runtimeOS=HarmonyOS，禁自绘
│   └── core/kit-core/         @arkui-kit/core     HAR，契约类型，零模板依赖
├── demo/entry/                唯一 HAP；消费预构建 HAR，不拷源码
├── shared/                    单一真源：version.json、contract、tokens、theme
├── scripts/                   门禁 + 构建入口
├── docs/                      api、api-harmony、decisions、facts、snapshots
└── .github/                   ci.yml（轻门禁）与两个 CI 专用校验脚本
```

| 目录 | 一句话职责 |
|---|---|
| 仓根 `build-profile.json5` | **伞工程**：只服务 IDE 索引与本地多 product 调试，不取代三个子工程的构建入口 |
| `packages/md3` / `packages/harmony` / `packages/core` | 三个独立 hvigor 子工程，各自有 `build.sh` 与 `oh-package.json5` |
| `demo/entry` | 唯一 HAP 模块；页面只 `import` 所选包，切风格靠换依赖 |
| `shared/contract/index.contract.json` | 人工维护的接口契约快照（第 17 道门禁判它与两包事实一致） |
| `shared/version.json` | 三包版本锁步的单一真源（当前 0.19.0） |
| `scripts/build.sh` | **唯一**完整构建入口：门禁 → md3 HAR → 包产物对账 → demo HAP |
| `docs/decisions/` | ADR，**只增不改**；口径更正一律「追加节」形式 |

伞工程四个 product（实测于 `build-profile.json5` 的 `app.products`）：

| product | runtimeOS | 用途 |
|---|---|---|
| `default` | OpenHarmony | md3 主线（门禁与 `scripts/build.sh` 的落地态） |
| `harmony` | HarmonyOS | 编 `@arkui-kit/harmony` |
| `md3_harmony` | HarmonyOS | 把**同一份 md3 源码**再编一份 HarmonyOS 版 HAR（跨 runtimeOS 不能混编） |
| `dual` | HarmonyOS | 两包同装，供 demo 运行期切风格 |

模块登记：`md3` / `core` / `demo` 挂到 `default`+`md3_harmony`+`dual`，`kit_harmony` 只挂 `harmony`+`dual`。

### 两条实测硬约束（踩过就会撞，别当建议）

1. **product 名必须有一个叫 `default`**。hvigor 强制存在该名字的 product，否则报 `00303040`「Configuration Error / Unable to find or load the default product」；实测即使显式传 `-p product=md3` 也救不回来。取证在 `build-profile.json5` 头部注释。
2. **伞工程内所有模块必须解析到同一份 hvigor-ohos-plugin**。各子工程的 `build.sh` 会往自己 `node_modules/@ohos` 建软链，一旦某模块的软链与仓根那份指向**不同物理副本**，模型类 instanceof 失效，报 `00308018` / `e.getModule is not a function`。对策二选一：统一 `HVIGOR_HOME` 后再跑子工程；或构建伞工程前删掉各模块的 `node_modules/@ohos`，让 node 向上解析到仓根那份（`scripts/build.sh` 走的是后者）。

## 3 怎么构建（逐条可复制）

```bash
# ① 门禁 + md3 HAR + demo HAP（日常用这一条，约 3 分钟）
HVIGOR_HOME=/opt/deveco-studio/tools/hvigor DEVECO_SDK_HOME=/opt/deveco-sdk bash scripts/build.sh

# ② 只出鸿蒙风格包的 HAR（不出 HAP、不装设备）
DEVECO_SDK_HOME=<repo>/packages/harmony/out/sdkroot bash packages/harmony/build.sh

# ③ 伞工程单跑某个 product（<repo> 换成你的绝对路径）
UMBRELLA_HVIGOR_HOME=/opt/deveco-studio/tools/hvigor \
  node /opt/deveco-studio/tools/hvigor/hvigor/bin/hvigor.js --no-daemon \
  -p product=<default|harmony|md3_harmony|dual> -p module=<md3|kit_harmony|demo>@default \
  assembleHar   # 或 assembleHap

# ④ 切风格模板（改写依赖 / runtimeOS / lock / demo/templates.json 的 installed）
node scripts/select-style.mjs --template <md3|harmony|dual>
node scripts/select-style.mjs --check --template <md3|harmony|dual>   # 只校验不写

# ⑤ 签名 + 装模拟器 + 冷启动（材料取自 SDK 公开调试链，仓内零凭据）
bash scripts/sign-and-install.sh

# ⑥ ~/.ohpm 只读时的替代（ohpm HOME 落到仓内）
HOME=$PWD/out/ohpm-home bash demo/build.sh
```

要点：

- `scripts/build.sh` **只接受 md3 或 dual 落地态**：`demo/templates.json` 的 `installed` 若是纯鸿蒙档，脚本开头直接拒绝（第 2/3/14 道按判据必红）。当前 `installed` 实测是两包同装。
- 伞工程要的是 **DevEco Studio 自带**那份 hvigor（`UMBRELLA_HVIGOR_HOME`，缺省 `/opt/deveco-studio/tools/hvigor`）；cmdline-tools 那份同为 6.26.21，但在伞工程上报 `00302013`。子工程继续用 `HVIGOR_HOME`。
- 产物：HAR 落仓根 `out/har/`（dual 档另有 `out/har/md3_harmony/` 与 `out/har/harmony/`），demo HAP 落 `out/demo/`。这些路径**不入库**、也不要在文档里当反引号路径引用（第 5 道会按「仓内路径必须存在」判）。

## 4 门禁体系

**17 道编号门禁**：其中 16 道是纯 node 静态门禁（第 1–15 道 + 第 17 道），第 16 道 `check-package` 需要构建产物，只能在 HAR 产出之后跑。第 17 道之外还有一个**不编号**的集合一致性校验脚本 `check-gate-parity.mjs`。

| # | 脚本 | 判什么（一句话） |
|---|---|---|
| 1 | check-kit-tokens | token 数值源、版本、CHANGELOG 三处同步 |
| 2 | check-kit-imports | kit 内不得越出模块根；消费方不得相对路径摸源码 |
| 3 | check-layer-deps | tokens < theme < atoms < molecules < organisms，禁向上依赖 |
| 4 | check-json-validity | 仓内 json / json5 可解析 |
| 5 | check-doc-paths | 文档里反引号包裹的仓内相对路径必须真实存在 |
| 6 | gen-schemes --check | 色板生成块不得漂移 |
| 7 | check-facts-version | `docs/facts` 上游版本页 == token 的 upstreamVersion |
| 8 | check-pr-hygiene | 分支名 + conventional commit（CI 下追加 PR body 关联检查） |
| 9 | check-layout-stability | 禁「无确定尺寸 Stack + 100% 子节点」 |
| 10 | check-component-purity | 组件目录禁风格 id / 自绘 / 材质开关等 9 条规则（鸿蒙包另加一维） |
| 11 | check-a11y-contrast | 两风格 × 明暗语义色对 WCAG 对比度，缺口走棘轮基线 |
| 12 | gen-api-docs --check | `docs/api` 与源码 props / slot / 事件三表逐项一致 |
| 13 | check-a11y-touch | 可点元素 ≥48vp、带 accessibilityText、键盘可达 |
| 14 | check-release | `shared/version.json` 单一真源，三包锁步、semver 不降 |
| 15 | check-variant-map | `docs/variants.md` 与组件枚举一致 + spec 段对账 |
| 16 | check-package | 包元数据 × HAR 产物对账（**唯一需要产物的一道**） |
| 17 | check-contract | `shared/contract/index.contract.json` 与两包导出集 / 文档三方一致 |
| — | check-gate-parity | 本地静态集合 == CI 集合（不编号、不算一道） |

**编号门禁的调用只许留在 `scripts/build.sh`**：`check-gate-parity.mjs` 只解析 `scripts/build.sh` 与 `.github/workflows/ci.yml` 两侧的脚本清单，把调用搬去别处（或只加一边）就判红并点名缺哪道。第 16 道与该校验自身走白名单豁免。

本次实测读数：`build=18 ci=16 static=16 declared=16 exempt=2`（18 = 17 道门禁 + 该校验自身；豁免两个 = `check-package.mjs` 与 `check-gate-parity.mjs`）。整链跑完输出 **26 行 PASS、0 行 FAIL、退出码 0**（有的脚本一次打印多行 PASS，所以 PASS 行数多于门禁数）。

**变异自测的做法**（口径，本文未复跑）：任取一处真值改坏，门禁必须立刻红并点名，再还原转绿。典型三个动作——改一个 token 数值（第 1、6 道红）、只 bump 单包版本（第 14 道红）、删一个导出（第 17 道红）。

## 5 架构现状（接手必读）

### 三包与交集

- md3 侧导出名 **74** 个：契约组件 27 + 内部原语 4 + 数据类型 12 + 主题 31。
- harmony 侧导出名 **51** 个：组件 29 + 数据类型 11 + 主题 11。
- 两包**交集 49 名**（`select-style --check` 实测 `intersection=49`），demo 门面文件 `facade.generated.ets` 里 **struct 共 30 个**、`import` 条目 72、风格分支 2 路、页面 6 个。
- 差集登记在契约的 `packages.harmony.notProvided`：**24 条**（必须自绘 3 条 + 官方无对应件 21 条；按类型是组件 3、数据类型 1、主题 20），另记改名 1 条（`Md3ThemeMode` → `KitThemeMode`）与 harmony 独有 2 个名字。契约 `counts` 自报 `onlyInKit=25`（24 条真不提供 + 1 条改名）。

### 门面（facade）

`scripts/select-style.mjs` 按 `demo/templates.json` 的 `installed` 生成门面到 demo，门面内部按 `kit.style` 分流到具体包。

**门面不能放进 core**：门面要 `import` 两个模板包，放进 core 就把 core 变成双包耦合，破坏「只装一个包就不编入另一个」这条底线。core 只放零模板依赖的契约类型与状态。

### 运行期切风格

- 单一真源是 `AppStorage('kit.style')`；每个门面各自 `@StorageProp` 订阅——**订阅必须下沉到每个 struct**，ArkUI 是局部更新，只在页面根订阅不会重建 props 未变的子组件。
- 能力差异由 `KIT_CAPS` 两张按包表表达（如 `styleSwitch` 只在 dual 为 true；单包档设置页整段不渲染，不留死开关）。
- 已知代价（ADR 0010 §9.4 / §9.5 已登记）：切风格必然整棵子树重建；主题入口只装 md3 那一套，所以切风格只切「组件实现」，不切主题 / 色板 / 沉浸光感。

### 五条已被推翻或收窄的旧结论（都在 ADR 追加节里，原文保留不回改）

1. 「`runtimeOS` 一个工程只能一套」→ 它是 **product 级**，可在 `products[]` 里按 product 各声明一份（`docs/decisions/0010-multi-package-styles.md` §9.1 更正）。
2. 「切风格 = 编译期换生成文件」→ 补了**运行期**一档：可装 1 或 N 个包，dual 档按 `kit.style` 分流（同上 §9.2）。
3. 「第 17 道 = 导出集 / 差集 / 文档三方对拍」→ 扩成 A + C1/C2/C3/C4 五组判据（同上 §9.3）。
4. 「两包版本锁步」→ **三包**锁步（同上 §9.6）。
5. 曾有两个 demo 宿主 → 第二个 app 已退场，demo 回归唯一（同上 §8）。

## 6 未完成事项（按优先级，附为什么没做）

> 说明：以下第 1、2 条在仓内**没有文档**（我在 `docs/` 里检索「单实现」「七问」均零命中），是派工与裁决过程中形成的口径。写在这里是因为接手者会立刻撞到；动手前请先向用户确认，不要把本文当结论。

1. **单实现架构重构（正在裁决，未落文档）**。方向：把两套独立实现改成「一份基于鸿蒙官方 API 的实现 + 两套 token」，用户已明确允许「某组件在鸿蒙下换载体」这一处分支；设计原则是「基于鸿蒙 API + 原子设计 + 风格只差样式」，另需一层**应用接口层**。没做的原因：还在裁决，且这属于跨包结构改动，必须先定架构再动代码——否则两包会边改边分叉。
2. **demo 七问修复（部分可核实、部分未核实）**。可核实的现状：
   - `reduceMotion` 在全部 `.ets` 里**零命中**——减少动效开关在代码里根本不存在，所以「`reduceMotion` 未覆盖内容切换」这一条成立。
   - `FloatingTabBarStyle` 在 demo 侧有 4 处引用（适配层 2 + Home 页 2），底栏材质是接上的；但「悬浮开关缺失」属 UI 层，本文未逐行确认（**未核实**）。
   - 图标：`sys.symbol` 在 demo 侧共 8 处、分布在 3 个文件——有内建用法，但「只摆 2 个」的规模问题本文未逐项统计（**未核实**）。
   - 「鸿蒙风格下设置入口依赖 `KitTopBar.actions`」：harmony 侧 TopBar 源码里 `actions` 命中 5 处，属性存在；但「HDS 该槽不渲染 → 设置不可达」这条**未核实**（需要在设备上验，代理不得代点）。
   - 「材质等级只暴露布尔」：**未核实**。
   没做的原因：报告本身没写完——设备测试被中断（见第 6 条），缺陷表缺失，所以后续修复没有可派工的清单。
3. **文档缺口**：`docs/api` 有 32 个文件、`docs/api-harmony` 有 30 个文件，第 17 道实测两边组件页与契约全等（md3 31/31、harmony 29/29）；但 **core 与门面没有 API 文档**，theme 类型也不进 docs。没做的原因：生成器只投影组件源码，契约类型层与生成物不在它的输入面里。
4. **页面骨架层（原子设计第 4 层）未落地**：规格与目录都还没建；`docs/arkui-kit-spec.md` 里有提及，但本文未逐目录确认哪些已存在。裁决建议改名 `patterns/` 以免与「模板包」撞车，规格放 shared 由生成器投影。没做的原因：排在架构裁决之后，且要先定「模板包 vs 页面骨架」的命名边界。
5. **接口共性重构未做**：现状两包各自全量导自己的名字（74 / 51），`Index.ets` 并没有只导出交集。目标形态是「`Index.ets` 只导出交集，特性移 `Index.extensions.ets`，门禁断言两包 `Index.ets` 导出集全等」。没做的原因：这是破坏性 API 变更，与第 1 条重构同批做才不重复动调用方。
6. **设备测试报告缺失**：`out/test-20261206-2130/` 里实测 66 个文件，其中 jpeg 帧 36 张（其余是 json 探测结果与 sh 脚本），**没有缺陷表**。代理被中断，截图在但结论没落盘。没做的原因：设备侧验收按约定归用户本人，代理不得用 hdc / uitest 代点。

## 7 环境坑（把踩过的写全）

| 现象 | 原因与解法 |
|---|---|
| `00302013 root node is not yet available` | 用了 cmdline-tools 那份 hvigor 编 OpenHarmony / 伞工程。设 `HVIGOR_HOME=/opt/deveco-studio/tools/hvigor`（伞工程用 `UMBRELLA_HVIGOR_HOME` 指定同一份） |
| `00308018` / `e.getModule is not a function` | 见 §2 第二条硬约束：模块解析到不同物理副本的 hvigor-ohos-plugin |
| `00303040` 找不到 default product | 见 §2 第一条硬约束：product 名必须含 `default` |
| `9568297 older sdk version in the device` | `compatibleSdkVersion` 写成了 26.0.1。它决定产物 minAPIVersion：写 26.0.1 → `260001026` 装不上模拟器（设备是 `260000`），必须写 **26.0.0** |
| `00303312` / `00303313` 编不过 | 在 HarmonyOS product 里显式写了 `compileSdkVersion`。官方 00303-1 口径是**省略**，用 DevEco 内置 SDK 版本 |
| `00306052` | entry HAP 模块必须在工程根内，所以三个子工程只能并列、不能把 demo 塞进别的工程 |
| `~/.ohpm` 只读、ohpm 装不动 | `HOME=$PWD/out/ohpm-home`（`demo/build.sh` 已内建该兜底） |
| `/opt` 只读、装不了 26.0.1-B1 软链 | 用仓内 mirror 或 `/opt/deveco-sdk`；**不要为了迁就软链去改仓内配置** |
| 第 5 道在 CI 红、本地绿 | 文档里写了 `out/` 之类仓内产物路径。第 5 道只跳过 `.git`、`out`、`build`、`node_modules`、`oh_modules`、`.hvigor`、`.dsh-ops` 这些根名；写路径前先确认它**入库** |
| 第 15 道 doc-counts 红 | 文档里写了 `components=`、`rows=`、`fields=`、「N 个 struct / export struct / 基础组件」这类**带真值**的计数，且与现算不符。散文里自由措辞（如「组件 31 个」）不判 |

环境变量一览（缺省值都在脚本里，正常机器不用设）：

```text
OHOS_BASE_SDK_HOME     md3 / demo 基线 SDK，缺省 /opt/deveco-sdk/openharmony-sdk
DEVECO_SDK_HOME        harmony 与伞工程 SDK，缺省 /opt/deveco-sdk
HVIGOR_HOME            子工程 hvigor，编 OpenHarmony 必须指 DevEco Studio 那份
UMBRELLA_HVIGOR_HOME   伞工程 hvigor，缺省 /opt/deveco-studio/tools/hvigor
BUILD_MODE             debug|release，只作用于 kit HAR，缺省 debug
```

## 8 下一步建议（给接手者）

按「先定架构、再修缺陷」的顺序，别倒过来：

1. **先等 / 重跑单实现架构裁决**（第 6 节第 1 条）。用户已给三条设计原则，裁决没出表前不要动两包的组件实现——否则改一处、两包分叉一处。
2. **裁决出表后逐项确认保真度损失**。每个「换官方载体」的组件都要过「保不住的 MD3 特征清单」，宁可写「不换，理由如下」，也不要为换而接受视觉倒退（ADR 0009 的追加节就是这么记的）。
3. **再做七问里的 Q2（功能不可达）与 Q3（动效）**。Q2 是「设置入口点不到」，属功能不可达，优先级最高；但它必须先有设备侧结论——设备验收归用户本人，代理只能读到「未核实」为止。
4. **文档缺口与页面骨架层可并行**，都不阻塞架构裁决；页面骨架层动手前先定 `patterns/` 命名边界。

接手第一步的自检（三条命令，30 秒）：

```bash
git log --oneline -1 origin/main                    # 确认基线是本文记录的 commit
node scripts/check-gate-parity.mjs                  # 确认门禁集合没被改动
node scripts/select-style.mjs --check --template dual   # 确认 demo 落地态是两包同装
```

## 附：核实清单（命令 → 输出摘要）

| # | 命令 | 输出摘要 |
|---|---|---|
| 1 | `git log --oneline -1 origin/main` | `32b7752` feat(kit): 字号体系补到 15 档并加字号倍数钩子（Refs #206）(#207) |
| 2 | `git ls-files packages/**/oh-package.json5` + 逐个读 | 三模块：`@arkui-kit/md3` / `@arkui-kit/harmony` / `@arkui-kit/core`，均 0.19.0 |
| 3 | `shared/version.json` | `version: 0.19.0`，三包登记全 0.19.0 |
| 4 | `HVIGOR_HOME=… DEVECO_SDK_HOME=… bash scripts/build.sh` | 退出码 0；26 行 PASS、0 行 FAIL |
| 5 | `node scripts/check-gate-parity.mjs` | `build=18 ci=16 static=16 declared=16 exempt=2` |
| 6 | `git ls-files docs/api \| wc -l` / `docs/api-harmony` | 32 / 30 |
| 7 | 解析 `shared/contract/index.contract.json` | md3 导出 74（27+4+12+31）；harmony 导出 51（29+11+11）；notProvided 24 条（自绘 3 + 无对应件 21）；`counts.onlyInKit=25` |
| 8 | `grep -c 'export struct' demo/entry/src/main/ets/facade.generated.ets` | 30 |
| 9 | `node scripts/select-style.mjs --check --template dual` | `exports=74 intersection=49 facade=2 pages=6 imports=72` |
| 10 | `git branch -r` / `gh issue list --state open --json number` | 远端主线 `origin/main` 加多条 feature 分支；open issue **19** 条 |
| 11 | `git stash list \| wc -l` | 33 |
| 12 | `grep -cE '^PASS|^FAIL' 构建日志` | PASS 26 / FAIL 0 |
| 13 | `ls out/test-20261206-2130` | 66 个文件，其中 jpeg 36 个，无缺陷表（证明方式：目录内无 md） |
| 14 | `grep reduceMotion` 全 `.ets` | 0 命中 |
| 15 | `grep sys.symbol` demo 源码 | 8 处，分布 3 个文件 |

补充说明：第 12 条的状态行取自 `scripts/build.sh` 完整跑一遍的日志；第 13 条的目录名是本地产物目录（不入库），本文只把它当「报告缺失」的证据，不作为仓内路径引用。
