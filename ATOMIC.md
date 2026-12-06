# ATOMIC —— ArkUI Kit 原子设计分层

本目录只做**原子（atoms）/ 分子（molecules）/ 有机体（organisms）**三级，不含模板（templates）与页面（pages）。
页面级拼装由使用方在自己的 `pages/` 里完成；demo 页只是展示用，不属于组件库层级。

## 1 分层定义

| 层级 | 目录 | 定义 | 判定标准 |
|---|---|---|---|
| 原子 | `packages/md3/kit/src/main/ets/atoms/` | 单一职责、不可再拆、不组合任何分子/有机体 | 只做一件事（一个按钮、一段文字、一个图标）；props 是值 + 回调 |
| 分子 | `packages/md3/kit/src/main/ets/molecules/` | 由 2–5 个原子组合，一个明确用途 | 组合原子解决一个小场景（列表项、空状态、搜索框） |
| 有机体 | `packages/md3/kit/src/main/ets/organisms/` | 由分子/原子组合成功能区块 | 带布局与状态（顶栏、卡片、分组列表、Tab、弹层、对话框） |

## 2 依赖方向（硬约束，由 `scripts/check-layer-deps.mjs` 守卫）

```
tokens/  ←  theme/  ←  atoms  ←  molecules  ←  organisms
```

- `tokens`：最底层，只放数值真源（`../tokens/*.json`），不 import 任何代码层；
- `theme`：可 import `../tokens/*` 与**同层** theme；
- `atoms`：可 import `../tokens/*`、`../theme/*` 与**同层** atoms；
- `molecules`：可 import `../tokens/*`、`../theme/*`、atoms、**同层** molecules；
- `organisms`：可 import `../tokens/*`、`../theme/*`、atoms、molecules、**同层** organisms；
- 反向（theme→atoms、atoms→molecules/organisms、molecules→organisms）一律违规；
- 任何一层都不许 import `demo/`、`pages/` 或仓内其他目录。

守卫脚本扫描 `packages/md3/kit/src/main/ets/tokens`、`packages/md3/kit/src/main/ets/theme`、`packages/md3/kit/src/main/ets/atoms`、`packages/md3/kit/src/main/ets/molecules`、`packages/md3/kit/src/main/ets/organisms`、`packages/md3/kit/Index.ets` 与 `demo/entry/src/main/ets` 下全部 `.ets`/`.ts` 的 import，违规会点名 `文件:行` 与那条 import；demo 引用 kit 只许 `from '@arkui-kit/md3'`。

## 3 组件表

### 3.1 原子 atoms

| 组件 | 文件 | props 摘要 | 状态 |
|---|---|---|---|
| `KitText` | `packages/md3/kit/src/main/ets/atoms/Text.ets` | `content` / `textScale`(label/body/title/headline 五档) / `tone` / `horizontalAlign` / `maxTextLines` | normal / tone 变体 |
| `KitIcon` | `packages/md3/kit/src/main/ets/atoms/Icon.ets` | `symbol`(Resource) / `glyph`(文本字形兜底) / `iconSize` / `tone` | symbol / glyph |
| `KitBadge` | `packages/md3/kit/src/main/ets/atoms/Badge.ets` | `count` / `maxCount` / `dot` / `tone` | hidden / dot / count / overflow |
| `KitDivider` | `packages/md3/kit/src/main/ets/atoms/Divider.ets` | `vertical` / `insetStart` / `insetEnd` | horizontal / vertical |
| `KitSpinner` | `packages/md3/kit/src/main/ets/atoms/Spinner.ets` | `spinnerSize`(small/large) / `tone` | small / large |
| `KitSkeletonBar` | `packages/md3/kit/src/main/ets/atoms/SkeletonBar.ets` | `widthValue` / `barHeight` / `barRadius` | 单条占位 |
| `KitButton` | `packages/md3/kit/src/main/ets/atoms/Button.ets` | `label` / `variant`(filled/tonal/outlined/text) / `isEnabled` / `loading` / `fullWidth` / `onTap` | normal / pressed / disabled / loading |

### 3.2 分子 molecules

| 组件 | 文件 | props 摘要 | 状态 |
|---|---|---|---|
| `KitListItem` | `packages/md3/kit/src/main/ets/molecules/ListItem.ets` | `title` / `subtitle` / `trailing` / `showChevron` / `showDivider` / `isEnabled` / `selected` / `onItemTap` | normal / pressed / disabled / selected |
| `KitSearchField` | `packages/md3/kit/src/main/ets/molecules/SearchField.ets` | `placeholder` / `value` / `isEnabled` / `onChange` / `onSubmit` / `onClear` | normal / focused / filled / disabled |
| `KitCardHeader` | `packages/md3/kit/src/main/ets/molecules/CardHeader.ets` | `title` / `subtitle` / `badgeCount` / `actionLabel` / `isEnabled` / `onAction` | normal / withBadge / withAction / disabled |
| `KitFormField` | `packages/md3/kit/src/main/ets/molecules/FormField.ets` | `label` / `value` / `placeholder` / `helper` / `error` / `isEnabled` / `onChange` | normal / focused / error / disabled |
| `KitSegmentedControl` | `packages/md3/kit/src/main/ets/molecules/SegmentedControl.ets` | `items` / `selectedIndex` / `isEnabled` / `onSelect` | normal / selected / unselected / disabled |

### 3.3 有机体 organisms

| 组件 | 文件 | props 摘要 | 状态 |
|---|---|---|---|
| `KitTopBar` | `packages/md3/kit/src/main/ets/organisms/TopBar.ets` | `title` / `showBack` / `backEnabled` / `elevated` / `busy` / `material` / `onBack` / `actions`(@BuilderParam) | normal / elevated / busy / disabled-back |
| `KitCard` | `packages/md3/kit/src/main/ets/organisms/Card.ets` | `variant`(filled/elevated/outlined) / `isEnabled` / `selected` / `material` / `content`(@BuilderParam) / `onTap` | normal / pressed / disabled / selected |
| `KitSectionList` | `packages/md3/kit/src/main/ets/organisms/SectionList.ets` | `sections`(`KitSection[]`) / `selected` / `onItemTap` | normal / 有选中 / 空分组 |
| `KitTabs` | `packages/md3/kit/src/main/ets/organisms/Tabs.ets` | `tabs` / `activeIndex` / `material`(沉浸光感，默认 None) / `boxHeight`(默认 360) / `content`(@BuilderParam) / `onTabChange` | normal / active / inactive / 材质生效 / 材质回落 |
| `KitBottomSheet` | `packages/md3/kit/src/main/ets/organisms/BottomSheet.ets` | `visible` / `title` / `content`(@BuilderParam) / `onClose` | hidden / visible（面板挂 THICK 材质） |
| `KitDialog` | `packages/md3/kit/src/main/ets/organisms/Dialog.ets` | `visible` / `title` / `message` / `confirmLabel` / `cancelLabel` / `onConfirm` / `onCancel` | hidden / visible / confirm / cancel |

> 材质（沉浸光感）支持矩阵见 `packages/md3/kit/Index.ets` 的 `MATERIAL_SUPPORT`：本批只有 `KitTabs` 真承载；
> 登记空数组 = 本批不承载，也**不提供**该 prop（不做存在却 no-op 的假 prop）。

## 4 波次计划

| 波次 | 范围 | 内容 |
|---|---|---|
| wave 1（本次） | 骨架 + 三层初始组件 | 目录分层、依赖守卫、7 原子 + 6 分子 + 6 有机体、demo 三节展示 |
| wave 2 | 补原子 | Checkbox、Radio、Switch、Slider、Tooltip、IconButton、Avatar、ProgressBar、Chip |
| wave 3 | 补分子 | ListItem 变体（Avatar 版、Switch 版）、NumberStepper、DateField、Rating、Toast、Banner |
| wave 4 | 补有机体 | NavigationBar、SideSheet、SnackbarHost、Table/DataGrid、Carousel、Calendar 区块 |

每一波都沿用同一守卫：新增组件先放对层，再跑 `node --test tests/arkui-kit-layers.test.ts`。

## 5 反例（会被守卫测试抓住）

```ts
// atoms/Badge.ets
import { KitListItem } from '../molecules/ListItem'; // ❌ atoms 反向 import molecules
```

```
atoms/Badge.ets:8 非法 import'../molecules/ListItem'（atoms → molecules，违反依赖方向）
```
