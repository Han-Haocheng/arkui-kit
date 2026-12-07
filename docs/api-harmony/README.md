<!-- 本文件由 scripts/gen-api-docs.mjs 生成，请勿手改。 -->

# 公开 API 文档（@arkui-kit/harmony）

本目录由 `node scripts/gen-api-docs.mjs --pkg harmony` 从组件源码生成，**共 0 个组件**（atoms / molecules / organisms 三层）。每页三张表：props / slot（`@BuilderParam`）/ 事件，末附一段最小调用示例。

本目录是 `@arkui-kit/harmony` 的源码投影（源码根 `packages/harmony/kit-harmony/src/main/ets`，桶导出 `packages/harmony/kit-harmony/Index.ets`）；`@arkui-kit/md3` 的对应文档在 `docs/api`。两包组件 props 同名同义，本包**不提供**的条目与理由见 `shared/contract/index.contract.json` 的 `packages.harmony.notProvided`。

状态绑定样本：`@Link` / `@ObjectLink` 真实用例 **0 处**（`by-design` —— `docs/decisions/0008-unidirectional-binding-only.md` 已裁决唯一绑定形状为「父 `@State` + `@Prop` + 意图回调」，库内不用 `@Link` / `@ObjectLink` 是**设计决定**，不是空证据；revisit 触发条件见 `docs/variants.md` §4，门禁口径见 `docs/ci.md` 门禁 12）。

漂移判定：`node scripts/gen-api-docs.mjs --check` —— 源码改了没重生文档、或文档被手改，都会红并指出文件（第 12 道门禁）。

约束：只覆盖 `export struct`（对外契约）；`@CustomDialog` 内部面板、`@State` 等实现细节不上表；解析不可靠的组件整件跳过并在表里标 `TODO`，不会输出错表。
