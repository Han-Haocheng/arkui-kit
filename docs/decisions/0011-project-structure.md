# 0011 工程结构：两个 HAR 模板包 + 唯一 demo HAP + `shared/` 跨包真源

> **状态：已生效（布局重排 P1–P4 已落地，2026-12-06）。** 本条记录 70170c1 之后的目录形状与「为什么必须是三个 hvigor 工程」。
> 本条只增不改：后续推翻或收窄时新增一条并在正文回链，不改本条结论。

## 背景

拆包前是一个包、两套风格（`kit/` 单工程，`md3` / `harmony-next` 运行时切 token）。ADR 0010 定了「不同风格是不同包、接口一致只打包不同」，其 §2 只说了「两包各一个工程」、§7 说了「demo 消费预构建 .har」，但**没有把 demo 为什么必须是第三个工程、仓根共享物为什么必须收进 `shared/` 写成一条可引用的裁决**。布局重排把这条链路走完后（P1 共享物收进 `shared/`、P2 demo 适配层、P2a demo 独立 HAP 工程、P2b 切模板三件同源、P3 删第二个 app），形状已定型：

```text
packages/md3/       模板包（HAR 工程，runtimeOS: OpenHarmony）→ @arkui-kit/md3
packages/harmony/   模板包（HAR 工程，runtimeOS: HarmonyOS）→ @arkui-kit/harmony
demo/               唯一软件（HAP 工程 + entry 模块），被两模板驱动
shared/             contract / theme-harmony / version.json / tokens.hash
scripts/  docs/  .github/
```

## 决定

1. **三个 hvigor 工程**：`packages/md3/`、`packages/harmony/` 各出 HAR（只 `assembleHar`），`demo/` 出 HAP；仓根不再是 hvigor 工程。
2. **`shared/` 放跨包真源**：`contract/index.contract.json`（两包接口契约，人工维护、不从 md3 生成，ADR 0010 §2）、`theme/harmony/`（鸿蒙风格 token 真源）、`version.json`（两包版本锁步单一源，ADR 0010 §1）、`tokens.hash`。它们不属于任何单个工程，放仓根会让「仓根是不是工程」再次含混，故收进 `shared/`。
3. **每个工程一个构建入口，互不影响**：`bash scripts/build.sh`（整链：16 道静态门禁 + md3 HAR + 第 16 道产物对账 + demo HAP）、`bash packages/harmony/build.sh`（只出 harmony HAR）、`bash demo/build.sh`（只出 HAP，消费已构建的 HAR）；另有单包入口 `bash packages/md3/build.sh`。**编号门禁的调用行只留在 `scripts/build.sh` 与 `.github/workflows/ci.yml`**（`check-gate-parity.mjs` 按这两个文件解析集合，见 `docs/ci.md` §1.1）。

## 理由

### 1 `runtimeOS` 是 product 级配置，两模板包必须各一个工程

`runtimeOS` 写在 `build-profile.json5` 的 `app.products[0]` 上，与 `compileSdkVersion` 同属 **product 级**：一个 hvigor 工程只有一套 product，换 `runtimeOS` 是换工程而不是换模块。`packages/md3/build-profile.json5` 是 `OpenHarmony` + 显式 `compileSdkVersion 26.0.0`；`packages/harmony/build-profile.json5` 是 `HarmonyOS` 且**故意省略** `compileSdkVersion`（官方错误码 00303-1：HarmonyOS 工程默认用 DevEco 内置 SDK，显式写反而报 `00303312` / `00303313`，实测见该文件注释）。两包无法同根共存，也无法靠「同工程两个 product」分开——那只是同一个工程的两种配置，`runtimeOS` 仍只有一套语义。

### 2 entry HAP 模块必须落在工程根内（hvigor `00306052`）

hvigor 的 `abstract-pre-build.js` → `PreBuild.checkOutModule` 在预构建阶段校验模块归属：`modules[].srcPath` 指向的 entry 模块若在工程根之外，直接报 `00306052 Cannot depend on HAP modules outside of this project`。所以 demo **不能**挂在 `packages/md3/` 的 `modules[]` 里（`srcPath: ../../demo`），必须有自己根内的 `demo/entry/`。这条限制与理由已写进 `packages/md3/build-profile.json5` 与 `demo/build-profile.json5` 的注释，`docs/ci.md` §10 同步登记。

### 3 demo 消费**预构建 `.har`**，不写源码 `file:` 依赖

源码 `file:` 依赖（`"@arkui-kit/md3": "file:../kit"`）会被 hvigor 当作**本工程的源码模块**参与编译，**继承消费工程的 `runtimeOS`**：把 OpenHarmony 的 kit 源码塞进 `runtimeOS: HarmonyOS` 的 demo 会编不过，反之亦然（ADR 0010 §7 已定此口径）。预构建 `.har` 是已完成编译的产物，demo 只从包里解析导出，不再按自己的 product 重编。

## 被否方案

| 方案 | 否决理由 |
|---|---|
| 仓根保留一个工程，demo 用 `srcPath: ../../demo` 挂进去 | 撞 `00306052`：entry 模块必须在工程根内；且仓根工程只能有一套 `runtimeOS`，两模板包仍然放不下 |
| 两个 demo app（一个包一个宿主） | 用户口径「模板包不是软件」；且第二个 app 要跟版本、跟 lock、在门禁里单列，退化成本高于收益（ADR 0010 §8 已把 `packages/harmony/` 下的第二个 app 删掉） |
| 源码 `file:` 依赖消费模板包 | 跨 `runtimeOS` 编不过（理由 3）；同 `runtimeOS` 下也会把包按消费工程重编，失去「装包即用」的验证意义 |

## 代价与约束

- **三份 `oh_modules`**：`packages/md3/`、`packages/harmony/`、`demo/` 各解析各的依赖（另加各工程自己的 `node_modules/@ohos` hvigor 软链），磁盘与 install 时间都按工程数线性增长。
- **构建顺序不可倒**：先出 HAR 再 `ohpm install` + 出 HAP；`demo/build.sh` 在缺 HAR 时只报错并提示该跑哪条命令，**不静默生成**。
- **切模板要重跑依赖与门禁**：`scripts/select-style.mjs --template <md3|harmony>` 重写三件同源文件（依赖 / `runtimeOS` / lock）后必须重跑 `ohpm install`（`demo/build.sh` 已含）与第 14 道；整链门禁只在 md3 落地态判，**验完 harmony 必须切回 md3**（`scripts/build.sh` 开头有前置检查）。
- **仓根不再是工程**：`.hvigor` 缓存、`oh_modules`、产物目录都下沉到各工程；仓根只保留 `out/` 收拢的发布物。

## 兼容规则：「只增不改」与「路径可随搬迁更新」的边界

`docs/decisions/README.md` 的「只增不改」约束的是**结论**，不是字符串。边界写死如下，以免以后再争：

1. **不动**：已生效 ADR 的「决定 / 理由 / 被否 / 后果」四类正文，以及判据、门禁编号、取舍结论。推翻或收窄只能**新增**一条并在正文回链旧条。
2. **可随搬迁更新**：顺着目录搬迁改**路径串与命令串**——例如把拆包前的 `kit/src/…` 改写成 `packages/md3/kit/src/main/ets/` 下的同名路径，把 `harmony/build.sh` 改写成 `packages/harmony/build.sh`。这类修改只让文档指向真实存在的文件，不改变该条主张的真假。
3. **历史页豁免**：`docs/decisions/` 里**已合入的历史 ADR 与 `CHANGELOG.md` 的历史条目一律不改路径**——它们记的是「当时的状态」，改了反而失真。本条即该豁免的登记处：现存仍带拆包前路径的历史条目按此豁免，不在后续文档收口里逐条重写。
4. **可判定的别靠人**：路径存在性由第 5 道 `check-doc-paths.mjs` 兜（只认首段是仓库根真实条目的相对路径）；首段已不存在的旧写法本道会跳过，所以历史豁免不会造成假红，也不会被假绿掩盖（口径见 `docs/ci.md` §5）。

## 与既有裁决的关系

- 承接 ADR 0010 §2（两包各一工程）、§7（demo 消费预构建 .har）、§8（第二个 app 退场、demo 回归唯一）；本条把「为什么是三个工程」「共享物为什么在 `shared/`」「只增不改的边界」补成可引用的完整版，**不改 0010 任何一句**。
- 与 ADR 0002（PR-only）、ADR 0008（单向绑定）无关，不涉及组件契约。
- 门禁总数不变（仍 17 道）：本笔只改文档与路径引用，不新增脚本、不放宽判据。

## 回链

- issue #172（布局重排 P4：README/CI/CONTRIBUTING 改写 + 新增 ADR 0011）。
- 落地提交：`70170c1`（删除第二个 app，布局 P3）之后的结构形状；P1 `shared/` 收拢、P2a demo 独立工程、P2b 切模板三件同源分别见 `CHANGELOG.md` 的对应条目。

## 追加：仓根伞工程（2026-12-06，W3 / #191、#193）

> 本节只追加，不改上文任何一句（含「三个 hvigor 工程」的结论）：三个子工程仍是唯一构建入口，仓根新增的是**索引与多 product 调试**用的伞工程。

- **仓根新增伞工程**：`build-profile.json5`（`products` 四个：`default` / `harmony` / `md3_harmony` / `dual`）+ `hvigorfile.ts` + `hvigor/` + `AppScope/` + `oh-package.json5`。它只服务 DevEco Studio 索引与本地多 product 调试；**真实模块位置未变**——`modules[].srcPath` 指到既有工程里的**模块目录**：`packages/md3/kit`、`packages/core/kit-core`、`packages/harmony/kit-harmony`、`demo/entry`，仓里没有第二份源码。
- **products 的分派**（`applyToProducts`）：`default`（OpenHarmony）挂 `md3` / `core` / `demo`；`harmony`（HarmonyOS）挂 `kit_harmony`；`md3_harmony`（HarmonyOS）挂 `md3` / `core` / `demo`（再编一份 HarmonyOS 版 md3 HAR）；`dual`（HarmonyOS）挂 `md3` / `core` / `kit_harmony` / `demo`（两包同装）。两个 `runtimeOS` 的模块因此永不落在同一个 product 里，避免跨 `runtimeOS` 混编。
- **硬约束一：必须有一个叫 `default` 的 product**，否则 `00303040 Configuration Error / Unable to find or load the default product`——显式传 `-p product=<别的名字>` 也救不回来。
- **硬约束二：伞工程内所有模块必须解析到同一份 `hvigor-ohos-plugin`**，否则模型类 `instanceof` 失效，报 `00308018 / e.getModule is not a function`；模块级 `node_modules/@ohos` 软链指向与工程根不同的物理副本就会触发（双向可复现，与模块名 / 模块依赖 / `module.json5` 无关）。对策：动伞工程前清掉模块级软链、统一 `HVIGOR_HOME`，或按 `scripts/build.sh` 的 `run_umbrella` 做法让 node 统一向上解析。
- **构建入口与判据不变**：上文「决定 3」仍成立，`bash scripts/build.sh` / `bash packages/harmony/build.sh` / `bash demo/build.sh` 的语义、判据、产物路径全部不动。伞工程要的是 **DevEco Studio 自带**那份 hvigor（cmdline-tools 那份同为 6.26.21，但在伞工程上报 `00302013 Script Error / The root node is not yet available for build`），可用 `UMBRELLA_HVIGOR_HOME` 覆盖。

