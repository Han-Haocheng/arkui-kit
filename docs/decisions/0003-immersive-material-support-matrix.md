# 0003 沉浸光感支持矩阵：只在官方生效位暴露

## 决定

材质（沉浸光感 / `systemMaterial`）**只在官方明确生效的位置暴露 prop**；官方不生效的位置**不提供 prop**——存在却 no-op 的假 prop 比没有更糟。
能力生效条件用 AND：`AppMaterial.supported()` && 应用级总开关开 && `material !== None`；任一不满足就**整块回落** token 外观，不做半透明半不透明的中间态。

## 背景

官方约束（见 `docs/facts/harmony-immersive-constraints.md`）：生效区域只有三类，其他组件仅在 Navigation/NavDestination 标题栏或横向 Tabs（`barOverlap(true)` + `vertical(false)` + `barPosition(End)` 三条件同时满足）的底部 TabBar 里生效；正文区设置不生效。
#11 的取舍是：先只做能真生效的 `KitTabs` 一个切片，`KitBottomSheet` / `KitDialog` 等改真 `bindSheet` / 系统弹窗后再分批，而不是先给所有组件加 prop 再说。

## 后果

- `kit/Index.ets` 的 `MATERIAL_SUPPORT` 是显式支持矩阵：`KitTabs` 登记实际支持的档位；`KitBottomSheet` / `KitDialog` 登记空数组（本批不承载）。文档与代码照抄同一张表，不再靠口头约定。
- `KitTabs` 只有 `@Prop material: MaterialRole = None`，默认 None；总开关关闭时 `AppMaterial.resolve()` 返回 `undefined`。
- `resolveImmersive()` 单独存在，因为 `barFloatingStyle.systemMaterial` 的字段类型是 `ImmersiveMaterial`，收不了 `Material.empty`。
- 对外 props 契约保持不变（只加可选 prop，不改既有 prop 语义）。

## 回链

- issue #11（KitTabs 支持沉浸光感，最小切片）