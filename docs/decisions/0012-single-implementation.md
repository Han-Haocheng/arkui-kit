# 0012 单实现 + 双 token + 载体策略表：以鸿蒙官方 API 为基础重建组件层

> **状态：已生效（2026-12-07，裁决在 #209 评论区）。** 本条是 #209 架构调整的裁决记录，
> 回链 ADR 0009 / 0010 / 0011；三条旧裁决原文保留不动（`docs/decisions/README.md` 的「只增不改」）。
> 取证：#209 评论区三份只读分析（md3 域 / 鸿蒙域 / 总结构域）的可复算读数 + 本机 SDK 26.0.1 实测 API。

## 背景

2026-12-07 用户指明：当前设计不是建立在使用鸿蒙提供的 API 的基础上，需要架构调整，且这是当前首要任务。三条设计原则与一条处理口径：

1. 在鸿蒙官方 API / 官方组件的基础上进行设计。
2. 采用原子设计：令牌、原子、分子、模板。
3. 提供多种风格，但对外使用方式统一。
4. 架构类问题**删除对应源码后按原则重新实现**，不在原实现上打补丁。

现状实测（可复算，出处见 #209 三份分析）：

| 事实 | 读数 |
|---|---|
| md3 组件根节点是官方件的比例 | 31 个里 5 个（16%）；Button / Switch / Checkbox / Radio / Slider 五个核心互动原子的官方组件调用数均为 **0** |
| 两包实现规模 | md3 37 个 `.ets` / harmony 31 个 `.ets`，各一棵完整实现树；交集 49 名、差集 24 条 |
| 统一使用面在哪 | 不在任何包里：当时由 `demo/entry/src/main/ets/` 下的生成门面承载 29 个 struct，全仓 `@arkui-kit/core` 消费数 **0**（该生成物已在 S6b-2 删除；统一入口实装于 `packages/core/kit-core/Index.ets`） |
| 禁自绘门禁覆盖面 | 只有 harmony 一侧（`scripts/check-component-purity.mjs` 第二维）；md3 侧自绘合法且是默认写法 |
| 原子分层 | 五层（tokens / theme / atoms / molecules / organisms），**无模板层**；`ATOMIC.md` 明文排除 templates |

一句话根因：**把「用官方 API」（载体）和「多种风格」（外观）压成了同一根轴**，于是风格被编码成「包边界」，包边界只能承载令牌差异、承载不了载体差异，差额只能用「第二份实现 + 24 条差集」支付。

## 决定

1. **唯一实现 + 两套 token**。只保留一份组件实现，组件根节点 / 交互由官方件承载；风格差异只落两轴：**token 数值差**与**载体选型差**。
2. **载体选型以查表表达，不写风格分支**。每个组件在每个风格下用哪个官方件、映射哪些样式属性、哪些官方能力不承载，登记在「载体策略表」数据里；实现按表分派，代码 0 处 `if style`。第 10 道「禁风格 id / 禁 `style()` 分支」的判据精神不变（判的是分支，不是差异）。
3. **风格包退化为数据包**。两个风格包保留目录与包名，内容改为「token JSON + 载体策略表」，`Index.ets` 只导出 token 与策略数据，**不再导出组件**。
4. **原子设计四层，模板层新建**。用户语义的四层是令牌 / 原子 / 分子 / 模板：
   - `organisms` **保留原名与原职责**（功能区块聚合），#209 的「四层」不等于删除它；
   - `templates` 是**新层、不是改名**，落在实现包内 `templates/` 目录，**不是独立包**；
   - 单向依赖不变：tokens → atoms → molecules → organisms → templates；
   - 可执行形式：`scripts/check-layer-deps.mjs` 的层表在现有五项后**追加 `templates` 一行**（因为 `organisms` 目录不删），扫描面同时扩到实现包。
5. **官方载体池分三级，分层准入**：
   - ArkUI 基础组件（`ets/component/*.d.ts`）；
   - `@ohos.arkui.advanced.*`（官方高级组件）：**只承载行为，不承载风格**——其 d.ts 明文警告「通用属性可能不生效」，所以样式注入不作为保真手段；
   - HDS（`@kit.UIDesignKit`）：**只在 harmony 风格的载体策略表里登记**，md3 风格不引用（OpenHarmony 无 hms kits，引了就把 md3 锁死在 HarmonyOS）。
   - **边界条件（S4 冲突裁定确立）**：表分派候选必须在实现包 `runtimeOS` 编译可行——`pool: hds` 行只能登记在「该风格在 HarmonyOS runtime 下另有独立实现」的架构下；单实现包内 HDS 候选一律降为 `none` 或换成 OpenHarmony 可用件。
6. **官方件承载不了的能力不做，不补自绘**。承载不了的形态降为 `KIT_CAPS` 能力位（消费方据此降级），仍然不行的从对外 API 移除；这是 ADR 0010 §6 推论一之二的原意。
7. **`@arkui-kit/core` 升级为唯一对外入口并被真实依赖**。消费方 `import { KitButton } from '@arkui-kit/core'`，风格由 `AppStorage('kit.style')` 决定，切换风格不改调用代码；统一面**随包发布**，不再由 demo 内的生成门面承担。
8. **契约收录口径升级**：从「两包都能不靠自绘实现的交集」改为「官方件能承载的能力」。差集 24 条按单实现重判：能承载的补回、不能的降能力位、仍不行的从对外 API 移除。
9. **门禁不新增脚本**：第 2 / 3 / 13 道的扫描面扩到唯一实现包；判据按单实现重写；总数仍是 17 道。

## 目标结构

```text
packages/core/    @arkui-kit/core     类型真源 + 统一对外入口 + KitRoot
packages/kit/     @arkui-kit/kit      唯一实现包（官方载体根节点 + 读载体策略表分派）
                                       四层目录：tokens/ atoms/ molecules/ templates/（+ 保留 organisms/）
shared/theme/     md3 与 harmony 的 token 真源（各自一份）
shared/theme/     载体策略表 carriers.<style>.json（每组件一行：官方件名 + 样式属性映射 + 不承载能力）
demo/             唯一 HAP 宿主，只 import core 的统一面
```

四条原则如何被满足：

| 原则 | 满足方式 | 判据（可机械判定的部分） |
|---|---|---|
| 基于官方 API | 组件根节点 / 交互 = 官方件；官方给不出的不做 | 实现包内官方组件调用数 > 0；「必须自绘」清单为空；第 10 道二维判据扩到实现包 |
| 原子设计 | tokens → atoms → molecules → organisms → templates 单向 | 第 3 道层表加 `templates` 并覆盖实现包 |
| 多种风格 | 风格 = token 数值 + 载体策略表数据 | 实现包内 `if style` / 风格 id 命中 0；第 10 道第一维不变 |
| 用法统一 | 唯一入口在 core，消费方只 import core | 第 17 道判「core 导出面 == 实现包导出面」，demo 的 `@arkui-kit/*` 依赖集必须含 core |

## 删除与保留

**删除（删源码重写，不在原实现上打补丁）：**

| 范围 | 理由 |
|---|---|
| md3 与 harmony 两包的组件实现（`atoms` / `molecules` / `organisms` 源码） | 根节点普遍是通用容器拼装（md3 22/31、harmony 19/29），重写为官方件承载 |
| `packages/md3/kit/src/main/ets/theme/HarmonyTheme.ets` | md3 包不应携带鸿蒙主题；生成链目标路径错（本属 BUG，随重写一并清） |
| demo 内的生成门面与适配层 | 统一面应随包发布（core 门面），不是宿主内生成物 |
| 契约里两包的组件条目 | 收录口径改为「官方件能承载」，重写后按新事实重填 |

**保留：**

| 范围 | 理由 |
|---|---|
| `shared/theme/harmony/harmony.tokens.json` 等 token 真源 | token 数值与风格轴无关，重写不动数值 |
| `shared/contract/` 与 `scripts/check-contract.mjs` 框架 | 工具保留，判据按单实现重写 |
| `scripts/` 全部门禁脚本文件 | 只改判据口径，不新增脚本 |
| `docs/decisions/` 全部旧 ADR | 只增不改，本条回链 0009 / 0010 / 0011 |
| `packages/core/kit-core/Index.ets` 现有导出 | 已是类型真源雏形，直接扩充 |

**属 BUG、直接修（不删重写）：**

| 项 | 证据 |
|---|---|
| `DEPRECATIONS.md` 自称「单一真源在 core 的 `kit.style`」但 core 无此键 | 全仓 `from '@arkui-kit/core'` 命中 0 |
| 两份 harmony token（shared 与包内副本） | diff 只差 `name` / `style` 两个字段，9909 vs 9919 字节 |
| ADR 0009 §3 把 `KitFormField` / `KitProgress` 记为 A 档，实际根节点是容器 | 端点实测根节点为 `Column`；不推翻 ADR，只在追加节修登记数据 |
| 第 2 / 3 / 13 道不扫鸿蒙包 | 三个脚本的扫描根都写死在 md3 路径 |

## 与既有裁决的关系

本条**推翻或收窄**下列旧结论，旧条原文一律不动，只在此处回链：

| 旧条 | 冲突点 | 本条处置 |
|---|---|---|
| ADR 0009 §2「10 个不可换组件」 | 单实现 + 官方承载 = 全部推翻「不换」结论 | 0009 作历史结论保留；保真下降逐项接受（见下节） |
| ADR 0010 §1「不同风格是不同包」 | 单实现后「包」只剩 token + 策略数据 | 包名保留、内容改写；「只打包不同」这句仍成立 |
| ADR 0010 §6 推论二「contract 只收两包都能不靠自绘实现的交集」 | 收录口径升级 | 改为「官方件能承载的能力」 |
| ADR 0011 §1「三个 hvigor 工程」 | 工程形状从「两模板包 + core」变为「core + 实现包 + token 数据」 | `runtimeOS` 仍是 product 级、entry 模块仍须在工程根内，工程级结论**不变**；包数量与归属由本条改写 |

## 保真下降的逐项登记（A-Q1）

用户已明确：原则是方向性指令、不是保真指令。以下五项按官方件真实能力**整体接受下降**，不再自绘补齐：

| 能力 | 官方件给不出的依据 | 本仓处置 |
|---|---|---|
| 状态层（按压 / hover / 焦点过渡） | 官方 `stateStyles` 无 transition / easing | 交系统状态效果，不再自绘 overlay |
| 焦点环（1vp primary 内侧描边） | 焦点框只有 margin / strokeColor / strokeWidth，关不掉也换不了形状 | 接受系统焦点环 |
| 动效节奏 | 官方动效曲线不受组件控制 | 接受系统节奏，`reduceMotion` 改为不承诺逐组件可控 |
| Checkbox 三态 | 官方只有 `select` / `shape`，无 indeterminate | 降 `KIT_CAPS` 能力位 |
| Progress 波浪 / 停止点 | 官方只有五种 `ProgressType`，无波浪字段 | 降 `KIT_CAPS` 能力位（#115 并此处） |

## 实现切片（一次一个 PR，串行）

| # | 切片 | 范围 | 依赖 |
|---|---|---|---|
| S1 | ADR 0012 落档 + 载体策略表 schema 定稿 | 本条文档（含 `docs/decisions/README.md` 索引）+ schema 定义文件 `shared/theme/carriers.schema.json`（只定 schema 与 KitButton 一行示例；全量行与每风格数据文件留 S2） | 无 |
| S2 | token + 载体策略表数据交付 | `shared/theme/carriers.md3.json` / `carriers.harmony.json`（各 31 行全量，含 `none` 行）+ schema 补 `pool: none` + 本节修订；两个包的 `Index.ets` 组件导出**不动**（并入 S6） | S1 |
| S3 | atoms 重写 | `packages/kit` 工程搭建（OpenHarmony，四层目录）+ **10 个**原子按官方件承载重写（`KitSkeletonBar` 登记能力位不实现）+ token 生成器 `scripts/gen-carrier-tokens.mjs`（JSON → ArkTS，查表取值）+ 伞工程与 `scripts/build.sh` 接线 | S2 |
| S4 | molecules 重写 | 9 个分子同上 | S3 |
| S5 | organisms 重写 + templates 空层 | **10 个**区块按官方件承载重写（`KitCard` 两档都无官方载体 → 不实现、登记 `card=false` 能力位）+ 两档分歧载体 5 行统一为 OpenHarmony 可实现件；`templates/` 空层已在 S3 建好，六层层表不变 | S4 |
| S6a | core 门面实装 + 构建接线 | `packages/core` 增加 27 个组件门面导出（同名 re-export 自 `@arkui-kit/kit`）、声明 kit 的 HAR 依赖、`scripts/build.sh` 顺序改为 kit → core → demo；**不触第 12/17 道判据面** | S5 |
| S6b | 原子切换：两包删组件导出 + demo 切 core | 两包 `Index` 删组件导出、contract 重写并加 `packages.core`、`check-contract` 扩三包对拍、docs 62 页重生成、demo 改 import core 并删两份生成物、`select-style` 改写 | S6a |

## 载体策略表 schema（S1 定稿，S2 修订）

> 修订（2026-12-07，S2 裁定）：`pool` 枚举补 `none`。`none` = 该风格下**官方无对应件**（ADR 0009 §2 ①组：KitCard / KitCardHeader / KitSkeletonBar），属登记事实、不是载体；该行 `name` 必须为空串、`root` 必须 false、`notCarried` 必须非空。保 `none` 的理由是「表 == 组件全集」这条全量不变量：组件从表里消失就分不清「故意不做」与「忘了登记」。

载体策略表是「风格 → 官方载体」的唯一数据面：两个风格包各出一份 `carriers.<style>.json`（S2 填全量），实现包在 S3–S5 读它决定每个组件用哪个官方件、样式怎么映射、哪些能力不承载。schema 定义落在 `shared/theme/carriers.schema.json`（JSON Schema 2020-12）；**S1 只定 schema 与一行示例（KitButton），不填 31 行**。

行级字段（每组件一行）：

| 字段 | 必填 | 类型 | 含义 |
|---|---|---|---|
| `component` | 是 | string（`^Kit[A-Za-z0-9]+$`） | 组件名，必须与实现包的 `export struct` 同名 |
| `carrier` | 是 | object | 官方载体：`pool` ∈ `arkui` / `advanced` / `hds` / `none`（分层准入见决定 5）、`name` 官方件名、`root` 是否作根节点、`module` 来源模块（`advanced` / `hds` 必填） |
| `styleMap` | 是 | object<string, string\|number\|boolean> | 样式属性映射：键 = 中性样式位，值 = 官方属性 + token 引用 |
| `notCarried` | 是 | string[] | 不承载能力清单，键名与 `KIT_CAPS` 一致 |
| `styles` | 是 | string[] | 风格限定：本行允许被哪些风格使用（HDS 行只能含 `harmony`） |

文件级字段：`style`（风格 id，须等于文件名里的风格段）、`version`（本表 schema 版本）、`components`（行数组）。

示例行（`KitButton`，md3 档；与 schema 文件 `examples` 一致）：

```json
{
  "component": "KitButton",
  "carrier": { "pool": "arkui", "name": "Button", "root": true },
  "styleMap": {
    "container": "backgroundColor:<token>.primary",
    "label": "fontColor:<token>.onPrimary",
    "shape": "borderRadius:<token>.shapeCornerFull",
    "stateLayer": "stateEffect:true"
  },
  "notCarried": ["hoverShadow"],
  "styles": ["md3"]
}
```

判据边界（不给结论、只给口径）：schema 只判结构合法性（字段齐备、枚举、必填、风格限定），不判「该官方件是否真的承载得了」——后者由 S3–S5 逐组件实测，判据落在第 10 道与 (`docs/variants.md`) 的既有口径内，不新增脚本。

## 待落地细节（不改变本裁决）

1. **core 与实现包的 import 方向**：core 是唯一对外入口，但 core 又持有 `KitMode` / `KitCaps` 等类型；若实现包也 import core 会成环。方向在 S2 定（倾向：实现包不 import core，core 单向依赖实现包并在门面里转出类型），本条只锁「消费方只经 core」。
2. **载体策略表的生成与校验方式**（S3 已实化）：生成器 = `scripts/gen-carrier-tokens.mjs`，把 `shared/theme/carriers.<style>.json` + token 数值 JSON 投影成 `packages/kit` 的 `CarrierTokens.ets`（只读常量 + 表查），`--check` 挂 `scripts/build.sh`；它不是门禁脚本，不占 17 道编号。
3. **24 条差集的逐条重判**（S2 / S3）：补回、降能力位、移出对外 API 三选一。
4. **`KIT_CAPS` 新增能力位的键名**（S3）。
5. **HDS 组件在 OpenHarmony 档的降级形态**：md3 不引 HDS，对应组件在 md3 策略表里只能落官方基础件或降能力位（S3 逐组件定）。

## 未验证

- 本轮无任何设备 / 模拟器实测：官方件换过去的真实观感、焦点环是否真的不可隐藏、`stateStyles` 是否够用、`bindMenu` / `bindSheet` 定位，全部是静态 d.ts 判断。
- 官方能力判断部分沿用 ADR 0009 记录的行号，本轮未逐个重新打开 d.ts 复验。
- 「官方件能承载」的判定是按组件逐条设备无关推的，尚未按 MD3 官方规范逐项量化保真差距。
- 下游消费方（legado-harmony）的迁移成本未量化。
### 追加（S6b-4b 终局，2026-12-11）

- **两包已收窄为数据包**：`packages/md3` / `packages/harmony` 的 `atoms` / `molecules` / `organisms` 组件源码（62 个 `.ets`）删除，`Index.ets` 只导出 token 数值与类型（md3 24 名 / harmony 10 名）；md3 的 `AppMaterial` / `MaterialRole` / `MaterialSupport` / `MATERIAL_SUPPORT` / `KitTheme` 导出随本笔移除（材质实现留在 `@arkui-kit/kit` 的 `runtime/AppMaterial.ets`）。决定 3 的目标结构至此落地。
- **契约与门禁终态**：`shared/contract/index.contract.json` 的两包导出集按新事实重登记；`check-contract` 的 B 类迁移分支（`contract-missing-migration`）删除、恢复全等 FAIL 口径，全仓 `grep -rniE migration scripts/ shared/` 归 **0**；`check-layer-deps` / `check-component-purity` 扫描面迁唯一实现包；`check-a11y-contrast` 迁 `packages/kit` 根（消费点按实现包重指向，其中 15 处因官方载体原生渲染而无源码消费点，基线条目 2 → 1、`entriesCeiling` 2 → 1）。
- **`select-style.mjs` 退役占位为永久终态**（#7595028367 B 节 (i) 裁定）：27 行零职责占位，主登记在文件头、流程登记见 `docs/ci.md` §11、目录登记见 `README.md`；删除或复活必须先过新裁决，本笔与后续波次均不动（S6b-4b 的 B 类清零范围不含占位内文本——占位内无 `migration` 字面）。
- **版本**：两包组件导出移除属破坏性变更，按既有纪律走 minor 全包锁步 bump **0.20.0**（`shared/version.json` 单一真源 + 三包 `oh-package.json5` + `BuildProfile.HAR_VERSION` + CHANGELOG `### Breaking`）；`DEPRECATIONS.md` 的两条到期项（`Md3ThemeMode` / `KitStyleId`）同笔移除，读数 `deprecated=0 registered=0 overdue=0`。
- **`gen-schemes` 维持现状即终态（裁定 #7596323665 裁决项 1）**：对 `gen-schemes` 的「随收窄取消」支正式**废止**——触发前提「md3 `AppTheme` 写目标消失」未发生：`AppTheme` 保留为数据包的 token 数值面，生成块与 `tokens.schemes` 均为**活镜像**，`--check` 继续作为漂移守卫在列，门禁总数维持 **17 道**（`scripts/build.sh` 的「共 N 道」不动）。**token 真源终局布局＝维持现状**：md3 即 md3 风格 token 数据包，token JSON 留在包内与决定 3 一致；后续若迁 `shared/theme` 须新裁定。

### 未验证（需人测，累计）

- 两包退化为数据包后，消费方是否仍有依赖「从两包取组件」的旧写法（本仓内 0 处，仓外消费方未知）；`.d.ets` 投影在真实 IDE 的解析、a11y 读屏与 48vp 热区手感、底栏 `barFloatingStyle.systemMaterial` 材质观感均未人测。

---

## 追加：S6b-2 / S6b-3 落地登记（只增不改；依据 #209 评论区 #7593258785 / #7594055053 与实测）

### 落地事实

1. **统一入口已实装并随包发布**：`packages/core/kit-core/Index.ets` 转出唯一实现包 `@arkui-kit/kit` 的名字；demo 的 `@arkui-kit/*` 依赖集恰为 `{core, kit}`（`demo/templates.json` 的 `installed=["core","kit"]`），demo 源码 0 处直连 `@arkui-kit/md3` / `@arkui-kit/harmony`。
2. **demo 引用面 = core ∪ kit**（用户 2026-12-07 拍板，见补充裁定 #7583958333 §一）：不再要求「demo 只从 core 引入」，外部消费方仍只经 core（决定 7 不变）。demo 从 `@arkui-kit/kit` 取组件与运行时入口——core 的 `.d.ets` 转出在消费方解析为 `any`（实测：`KitText` 从 core 改 kit 后该文件错误清零）。
3. **overrides 落工程级**：`packages/core/kit-core/oh-package.json5` 的 kit 依赖用**版本号**声明（`"0.19.0"`；`file:` 会被写进 HAR 内嵌清单、消费方解包后失效），本地解析由**工程级** overrides 指到预构建 HAR：`packages/core/oh-package.json5` 与 `demo/oh-package.json5`。依据：ohpm 官方文档《oh-package.json5》overrides 节「overrides 必须配置在项目级别的 oh-package.json5 中，配置在模块级别……不会生效」（取证 2026-12-11，见 #7593258785 §B②）+ ohpm 实测 WARN `Only project-level "overrides" is supported`。裁定登记：#7478623982 §二的「demo 的 oh-package.json5 配 overrides」更正为「demo 工程级（`demo/oh-package.json5`）」，语义（指本地 HAR）不变。
4. **T3a 门限校准 = 15**：demo 下 `from '@arkui-kit/(core|kit)'` 的导入文件集 = 15，且 15/15 全命中（覆盖 100%）；`nav.generated.ets` 无任何 `@arkui-kit` import，故不可能命中——原 ≥16 门限用错分母（#7593258785 §B①）。
5. **第 17 道判据 4a 终态口径 = demo import ⊆ core ∪ kit 公开导出**（`docs/ci.md` 直写）；check-contract 的适配层 A 类迁移分支随生成物退场删除，B 类（两包入口仍导出 → 契约未登记只记 WARN）保留到删除波次。

### 波次与边界（#7594055053 (7) 指令）

- 顺序：**S6b-3 清理笔 → S6b-4a kit a11y 补齐笔**（分析真缺 vs 官方原生承载 → 按 md3 同款判据补齐 → 迁 `check-a11y-touch` 根 → 门禁真绿）→ **S6b-4b 两包收窄笔**（删两包组件源码、Index 收窄、契约重登记、md3 `AppMaterial` 残留清、`DEPRECATIONS.md` 两条到期清、`check-a11y-contrast` 差集重判、`gen-schemes` 取消、B 类迁移标记清零、token 数据终局布局定案）。
- S6b-3 中间态：6 个 md3-only 扫描根中 3 个已迁到实现包根（`check-layout-stability` / `facts-report` / `check-variant-map`）；`check-a11y-touch` 留旧根（kit 17 组件 59 处 a11y 欠账，归 S6b-4a）；`check-a11y-contrast` 与 `gen-schemes` 随删除波次处理（token 数值真源不动）。
- spec §4 的 4 条 not-provided 契约（`KitCard` / `KitCardHeader` / `KitSkeletonBar` / `KitSnackbar`）与 §0.1 登记同笔删除，**编号保留空洞**；§4 头注保留可追溯的 not-provided 登记（能力位查 `KitCaps.ets` 与 `docs/api/README.md`，none 行见 `shared/theme/carriers.*.json`）。

### 未验证（需人测）

### 追加（S6b-5 波浪笔，2026-12-11；裁定 #7608424136）

1. **拍板登记（2026-12-11 用户）**：波浪是 MD3 进度条的**默认形态**、不是可替换样式——保真度缺口必须补齐；**自绘载体例外获批**。同时取代 2026-12-05「可选变体、默认关闭」旧工程定位（#7593258785 的波浪挂起项就此销账）。
2. **取代关系**：本拍板在「波浪」一项上取代**决定 6**（本文件 :43「官方件承载不了的能力不做，不补自绘」）与 **:119**（Progress 波浪行）；:43 / :119 原文不动，本节声明 supersede。
3. **例外范围精确**：仅 **KitProgress 的波浪轨道自绘**（md3 风格默认形态；唯一自绘文件 `packages/kit/kit/src/main/ets/organisms/ProgressWave.ets`，门禁 10 文件级白名单仅豁免 draw-primitive 一条规则）；决定 6 其余全部不动（其他官方承载不了的能力仍不做、不自绘）；**鸿蒙风格禁自绘不受影响**（harmony 档 `waveProgress=false`，走官方 Progress——单实现内按风格能力位查表降级）。
4. **停止点（stopIndicator）不在拍板范围**：维持 :119 处置与能力位 false，列后续待办。
5. **参数权威**：`docs/facts/md3-progress-indicator.md` §4（androidx-main 41.1.19，2026-12-06 取证：amplitude 3dp / wavelength 40·20dp / height 10dp / trackGap 4dp / waveCycleDuration 1000ms / waveSpeed = 1 波长/秒）。实现口径：Shape + `Path.commands` 正弦折线 + 整条波带 `translate` 推相位（**不对 d 插值**，SDK 未声明可插值）；零字面参数（全经 E6 通道 `kitCarrierWave` 取 token）；逃生口 `waveAmplitude=0` 收平回平轨。

- 本架构调整全程未做设备 / 模拟器实测：官方载体换过去的真实观感、a11y 读屏与 48vp 热区手感、底栏 `barFloatingStyle.systemMaterial` 的材质观感，均未验收。
