<!-- 本文件由 scripts/gen-api-docs.mjs 生成，请勿手改。 -->

# 公开 API 文档

本目录由 `node scripts/gen-api-docs.mjs` 从组件源码生成，**共 27 个组件**（atoms / molecules / organisms 三层）。每页三张表：props / slot（`@BuilderParam`）/ 事件，末附一段最小调用示例。

状态绑定样本：`@Link` / `@ObjectLink` 真实用例 **0 处**（`by-design` —— `docs/decisions/0008-unidirectional-binding-only.md` 已裁决唯一绑定形状为「父 `@State` + `@Prop` + 意图回调」，库内不用 `@Link` / `@ObjectLink` 是**设计决定**，不是空证据；revisit 触发条件见 `docs/variants.md` §4，门禁口径见 `docs/ci.md` 门禁 12）。

漂移判定：`node scripts/gen-api-docs.mjs --check` —— 源码改了没重生文档、或文档被手改，都会红并指出文件（第 12 道门禁）。

## 能力位与不提供项

组件经 `@arkui-kit/core` 消费；实现真源是 `packages/kit`。下面这些组件**不提供实现**（ADR 0012 决定 6：承载不了就不做假实现），消费方按能力位降级：

| 能力位 | 组件 | 取值 | 依据 |
| --- | --- | --- | --- |
| `skeleton` | `KitSkeletonBar` | `false` | 载体策略表 pool=none（ADR 0009 §2）+ ADR 0012 决定 6 |
| `snackbar` | `KitSnackbar` | `false` | 载体策略表 pool=none（ADR 0009 §2）+ ADR 0012 决定 6 |
| `cardHeader` | `KitCardHeader` | `false` | 载体策略表 pool=none（ADR 0009 §2）+ ADR 0012 决定 6 |
| `card` | `KitCard` | `false` | 载体策略表 pool=none（ADR 0009 §2）+ ADR 0012 决定 6 |
| `waveProgress` | — | `true（md3）/ false（harmony）` | MD3 进度条默认形态（S6b-5 裁定 (c)）：md3 自绘例外，harmony 走官方线性 |
| `indeterminate` | — | `false` | 官方件无此形态（ADR 0009 §2） |

约束：只覆盖 `export struct`（对外契约）；`@CustomDialog` 内部面板、`@State` 等实现细节不上表；解析不可靠的组件整件跳过并在表里标 `TODO`，不会输出错表。

## atoms（原子）

| 组件 | 契约 | props | slot | 事件 | 文档 |
| --- | --- | --- | --- | --- | --- |
| `KitBadge` | 契约 | 4 | 0 | 0 | [kit-badge.md](kit-badge.md) |
| `KitButton` | 契约 | 5 | 0 | 1 | [kit-button.md](kit-button.md) |
| `KitCheckbox` | 契约 | 4 | 0 | 1 | [kit-checkbox.md](kit-checkbox.md) |
| `KitDivider` | 契约 | 3 | 0 | 0 | [kit-divider.md](kit-divider.md) |
| `KitIcon` | 契约 | 4 | 0 | 0 | [kit-icon.md](kit-icon.md) |
| `KitRadio` | 契约 | 4 | 0 | 1 | [kit-radio.md](kit-radio.md) |
| `KitSlider` | 契约 | 5 | 0 | 2 | [kit-slider.md](kit-slider.md) |
| `KitSpinner` | 契约 | 2 | 0 | 0 | [kit-spinner.md](kit-spinner.md) |
| `KitSwitch` | 契约 | 4 | 0 | 1 | [kit-switch.md](kit-switch.md) |
| `KitText` | 契约 | 5 | 0 | 0 | [kit-text.md](kit-text.md) |

## molecules（分子）

| 组件 | 契约 | props | slot | 事件 | 文档 |
| --- | --- | --- | --- | --- | --- |
| `KitChip` | 契约 | 4 | 0 | 2 | [kit-chip.md](kit-chip.md) |
| `KitFormField` | 契约 | 6 | 0 | 1 | [kit-form-field.md](kit-form-field.md) |
| `KitListItem` | 契约 | 7 | 0 | 1 | [kit-list-item.md](kit-list-item.md) |
| `KitMenu` | 契约 | 5 | 0 | 2 | [kit-menu.md](kit-menu.md) |
| `KitSearchField` | 契约 | 3 | 0 | 3 | [kit-search-field.md](kit-search-field.md) |
| `KitSegmentedControl` | 契约 | 3 | 0 | 1 | [kit-segmented-control.md](kit-segmented-control.md) |
| `KitTooltip` | 契约 | 5 | 1 | 0 | [kit-tooltip.md](kit-tooltip.md) |

## organisms（有机体）

| 组件 | 契约 | props | slot | 事件 | 文档 |
| --- | --- | --- | --- | --- | --- |
| `KitBottomSheet` | 契约 | 2 | 1 | 1 | [kit-bottom-sheet.md](kit-bottom-sheet.md) |
| `KitDialog` | 契约 | 5 | 0 | 2 | [kit-dialog.md](kit-dialog.md) |
| `KitDrawer` | 契约 | 3 | 1 | 1 | [kit-drawer.md](kit-drawer.md) |
| `KitNavigationBar` | 契约 | 4 | 0 | 1 | [kit-navigation-bar.md](kit-navigation-bar.md) |
| `KitNavigationRail` | 契约 | 5 | 0 | 1 | [kit-navigation-rail.md](kit-navigation-rail.md) |
| `KitProgress` | 契约 | 7 | 0 | 0 | [kit-progress.md](kit-progress.md) |
| `KitSectionList` | 契约 | 2 | 0 | 1 | [kit-section-list.md](kit-section-list.md) |
| `KitSideSheet` | 契约 | 4 | 1 | 1 | [kit-side-sheet.md](kit-side-sheet.md) |
| `KitTabs` | 契约 | 3 | 1 | 1 | [kit-tabs.md](kit-tabs.md) |
| `KitTopBar` | 契约 | 5 | 1 | 1 | [kit-top-bar.md](kit-top-bar.md) |
