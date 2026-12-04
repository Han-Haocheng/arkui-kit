binding: unidirectional

# 0008 唯一绑定形状：`@Prop` + 意图回调（不做双向绑定）

> 首行 `binding: unidirectional` 是**机器可读标记**，不是排版：第 12 道门禁（`scripts/gen-api-docs.mjs`）
> 只认这一行作为绑定口径的唯一声明源。要改口径就改这条 ADR，不要改门禁去迁就源码。

## 背景

官方 [@Link 限制条件](https://developer.huawei.com/consumer/cn/doc/harmonyos-guides/arkts-link) 第 2 / 4 条：
`@Link` **禁止本地初始化**（写默认值即编译期报错），且**必须**由父组件的状态变量初始化（原文「从父组件初始化和更新：必选」）；
`@ObjectLink` 同理，只能由父组件传入的 `@Observed` 类实例初始化。也就是说，任何 `@Link` prop 都**没有默认值**，
且每个调用点都必须改成 `$state` 传参。

本库 §4.0「props 记法」要求 `name: type = default`——props 一律有默认值、可按需省略（H3「无全局状态」的直接后果）。
两者不能同时成立：加一个 `@Link` prop 等于把该组件的**全部既有调用方**改成双向传参，是破坏性变更；而 32 个受控组件
正是按「props 全可选」发布的口径。

历史：#74 首次把「库内 `@Link` / `@ObjectLink` 0 处使用」从**静默 PASS** 改成显式报
`links=0 (no-sample)` + WARN。但那条改动的口径仍把 0 读作「空证据 / 欠账」——读文档的人无法区分
「还没做」与「决定不做」。本条把后者钉死：#83 的裁决是**维持单向受控为唯一模式**，`links=0` 从此是
**设计决定（by-design）**，并且是可机械检查的不变量，而不是待还的债。

## 决定

1. **唯一绑定形状**：父组件持 `@State`（唯一状态源）→ `@Prop` 传入子组件 → 子组件只上报意图
   （`onSelect` / `onChange` / `onToggle`）→ 父组件回写。双向效果在调用点用三行达成，不需要双向语法。
2. **不提供**以 `@Link` / `@ObjectLink` 为 prop 的组件；库内 `@Link` / `@ObjectLink` 的期望计数恒为 **0**。
3. 该预期是**不变量**，由第 12 道门禁机械检查（不新增第 17 道）三条判据：
   (a) 本文件首行 `binding: unidirectional` 标记行存在；(b) 源码 `@Link|@ObjectLink` 计数 == 0；
   (c) 二者不一致 → `binding-contradicts-adr` FAIL（标记行缺失同样 FAIL）。判据的声明源只有本 ADR 一处。
4. `--require-links`（或 `API_DOCS_REQUIRE_LINKS=1`）在 by-design 下**直接 FAIL 并提示「先改 ADR」**：
   在 unidirectional 下要求真实样本 = 要求改裁决，工具不替裁决下判断，也不静默降级。

## 后果

- `docs/api/README.md` 与门禁输出行从 `links=0 (no-sample)` 改为 `links=0 (by-design, ADR 0008)`，
  并同时输出 `binding=unidirectional`：0 是设计决定，不是空证据。两条 WARN 改为「为什么是 by-design」与「要双向先改 ADR」。
- 加一个 `@Link` prop 的代价明文化：必须同笔改本 ADR（改成 `binding: bidirectional`，或新增一条推翻本条并在正文回链）、
  同笔改 `docs/arkui-kit-spec.md` §4.0 契约口径，并接受既有调用点全部改成 `$state` 传参。
  「偷偷加 `@Link` 却不改 ADR」会被门禁判红（`binding-contradicts-adr`）。
- 单向受控不再被当成缺陷：`docs/variants.md` §4、`docs/arkui-kit-spec.md` §1「绑定口径」、
  `docs/ci.md` 门禁 12 与本节同口径，不再出现「届时门禁自动从 `links=0` 变 `links=N`」这类条件句。
- 不变的是能力：双向同步一直可做，只是形状固定为「父 `@State` + `@Prop` + 意图回调」；本条收窄的是
  **库对外契约的形状**，不是调用方的表达力。

## revisit 触发条件

- **表单密集消费方出现**，且「父 `@State` + `@Prop` + 意图回调」的回写样板在调用点成片重复（同一页面 >= 3 个字段各写一遍回写、
  或出现成组的数值步进 / 表单矩阵）时：**另开一条 ADR** 重新裁决，新 ADR 自己给出 marker 值并同笔收窄本条，
  不在本条上就地改判（`docs/decisions/README.md`「只增不改」）。
- **官方口径变更**（`@Link` 允许默认值、或允许非父级初始化、或 `@ObjectLink` 约束放宽）时，重新评估「互斥」这个前提；
  前提不再成立时本条自动失去理由，应新建 ADR 废止。
- **上游 token / 组件清单大改**（如 M3 新组件族自带双向语义）时复审一次，确认新组件族仍能用单向受控表达。

## 回链

- issue #83（本条裁决 + 门禁 12 不变量化 + 生成器口径改造）
- issue #74（`links=0` 首次显式报出，当时口径是「空证据」）
- `docs/arkui-kit-spec.md` §1「绑定口径」与 §4.0「统一约定」（可执行契约面）
- `docs/variants.md` §4「为什么不做双向绑定（ADR 0008）」
- `docs/ci.md` 门禁 12（判据与期望输出行）
- `scripts/gen-api-docs.mjs`（判据的可执行实现，脚本头注释与本 ADR 必须同步）
