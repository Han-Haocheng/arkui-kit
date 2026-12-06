# 0005 沉浸光感是全局能力，不是风格的一部分

## 决定

沉浸光感（系统材质 / `systemMaterial`）按**全局能力**对待，与风格正交：

- 全局策略只有一处：`AppMaterial.setEnabled(on)` / `isEnabled()` / `supported()` / `level()` / `state()`，
  生效判定统一收口为 `AppMaterial.allows(role) = isEnabled() && supported() && role !== None`；
- **任何组件里都不出现风格判断**（不写 `if (style === 'harmony-next')`、不读 `AppTheme.style` 分支）：
  `md3` 与 `harmony-next` 下都必须能开材质；风格只决定底色 / 圆角 / 字阶；
- 材质只挂在**官方生效位**上：横向 Tabs 底部 TabBar（三条件）、`bindSheet` 半模态、
  官方弹窗（`CustomDialogControllerOptions.systemMaterial`）、Slider / Toggle / Select；
- 正文位组件（`KitTopBar` / `KitCard` / `KitNavigationBar`）**不提供 `material` prop**。

## 背景

`docs/decisions/0003-immersive-material-support-matrix.md` 定的「只在官方生效位暴露」仍然有效，但它把承载范围
缩到只有一个 `KitTabs` 切片，并把 `KitBottomSheet` / `KitDialog` 登记成空数组（因为它们是自绘面板）；
`docs/decisions/0004-multi-style-template.md` 又把「风格」定成可换 token 表的并列维度。

两条裁决落地后出现了一个错误读法：把材质当成某套风格的附属效果，或以为换风格就得关掉材质。

官方约束（`docs/facts/harmony-immersive-constraints.md`）里没有「风格」这个概念：生效区域是**位置属性**
（Navigation/NavDestination 标题栏、横向 Tabs 底栏、弹窗类 / 弹窗接口、Slider·Toggle·Select），
与色值 / 圆角 / 字阶无关。因此材质只能落在全局策略层，不能落进任何一套 token 表——否则换风格会连带改材质行为。

同时，自绘节点挂 `systemMaterial` 官方不生效。本期把 `KitBottomSheet` / `KitDialog` 的内部载体换成官方载体
（`bindSheet` / `@CustomDialog`）后，它们才真正进入生效位。

## 后果

- 生效位组件三个：`KitTabs`（`barFloatingStyle`）、`KitBottomSheet`（`bindSheet`）、`KitDialog`（`@CustomDialog`）。
  三者都只多了可选 `material: MaterialRole = MaterialRole.None`；默认 None 时外观与旧版一致。
- **行为变更**：`KitBottomSheet` / `KitDialog` 的内部载体从自绘 Stack 换成官方载体。对外 props 契约与调用方式不变
  （`visible` 仍单向驱动、`content` 仍由 `@BuilderParam` 注入、`onClose` / `onConfirm` / `onCancel` 语义不变），
  **调用方不需要改代码**；变化在内部——浮层由系统渲染、宿主节点 0 尺寸、遮罩点击与下拉关闭统一经系统回调回写。
- `kit/Index.ets` 的 `MATERIAL_SUPPORT` 矩阵：`KitBottomSheet` / `KitDialog` 从空数组改为五档全支持。
- demo 的材质演示**不单设页面**（#41 删除独立 Material 页）：开关与 `state()` / `level()` / `supported()` / `isEnabled()`
  读数并入页头齿轮面板（`demo/entry/src/main/ets/shared/DemoPageHeader.ets`）的「沉浸光感（全局）」区块，
  官方生效位分散在 Atoms / Organisms 页；两套风格下都能开。
- 材质层不许用进布局的叠层节点，需要叠层一律 `.overlay()`（#33 的教训）。

## 回链

- issue #34（沉浸光感改为全局能力并补齐生效位）
- `docs/decisions/0003-immersive-material-support-matrix.md`（生效位口径，本条的上级）
- `docs/decisions/0004-multi-style-template.md`（风格维度，与本条正交）
- `docs/facts/harmony-immersive-constraints.md`（官方约束取证页）
