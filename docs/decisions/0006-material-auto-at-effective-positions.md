# 0006 沉浸光感在官方生效位自动生效，组件不再有 `material` prop

## 决定

沉浸光感（系统材质 / `systemMaterial`）**只由全局策略驱动，组件上不留开关**：

- 删除全部 7 个 `material` prop：`KitTabs` / `KitBottomSheet` / `KitDialog`（真承载位），
  以及 `KitCard` / `KitTopBar` / `KitListItem` 与第 4 个空态分子（原 no-op，注释自称「保留仅为 API 兼容」；该分子已于 0.17.0 移除，见 `CHANGELOG.md`）；
- 生效位组件在组件内固定默认角色，调用方不传材质参数：`KitTabs` = `MaterialRole.Thin`（轻量浮起）、
  `KitBottomSheet` = `MaterialRole.Thick`、`KitDialog` = `MaterialRole.UltraThick`（需遮挡背景）；
- 总关走全局：`AppMaterial.setEnabled(false)` → `AppMaterial.resolve()` 返回 `uiMaterial.Material.empty`；
  `KitTabs` 例外——`barFloatingStyle.systemMaterial` 收不了 `Material.empty`，改为「不设 `barFloatingStyle`」；
- `kit/Index.ets` 的 `MATERIAL_SUPPORT` 三项保留，`roles` 改为组件内实际使用的单一角色，`via` 改为「自动生效」；
- 破坏性版本 `0.7.0` → `0.8.0`（`kit/oh-package.json5` 与 `kit/BuildProfile.ets` 的 `HAR_VERSION`），
  CHANGELOG 新增 `### Breaking`。

## 背景

上一轮的 `material: MaterialRole = MaterialRole.None` 是个**关不掉的旋钮**。

官方 `MaterialState` 三态（`@ohos.arkui.uiMaterial.d.ts`，68-115 行）：

- `DEFAULT = 0`：弹窗 / Toast / AlphabetIndexer 在未设底色·模糊·阴影时**默认已开**，其余组件由应用决定；
- `ENABLE = 1`：再默认开 `bindSheet`、`Select`、`Toggle`、菜单、`Slider`、`SegmentButton`、`Chip` 等；
- `DISABLE = 2`：全部禁，组件级设置也无效。

也就是说：`material = None` 在 DEFAULT / ENABLE 下只是「不表态」，`bindSheet` 与弹窗照样出材质；要真关必须显式传
`uiMaterial.Material.empty`（同文件 `Material.empty`，465-482 行）。一个组件级 prop 既表达不了「全局关」，
又把默认值写成了会误导的 `None`。

另外 4 个 no-op prop 与 `kit/Index.ets` 自己的约定「存在却 no-op 的假 prop 比不支持更糟」直接矛盾：
它们取值不影响任何外观，只让调用方以为自己能控制材质。

## 后果

- **调用方迁移**：删掉 `material: MaterialRole.Xxx,` 那一行即可；其余 props / 事件 / 内容槽不变（demo 已同步删参）。
- 行为变化：生效位组件从「默认不出材质」变成「默认按固定角色出材质」；要关就关全局 `setEnabled(false)`。
- 默认角色取值依据官方档位建议（`docs/facts/harmony-immersive-constraints.md` §5）：轻量浮起用 ULTRA_THIN·THIN，
  常规内容区用 REGULAR，需强调层次或遮挡背景用 THICK·ULTRA_THICK。
- `KitDrawer` / `KitSideSheet` 仍是自绘面板、不在生效位，登记空角色；改官方载体另行拆单。
- 一致性靠 `node scripts/facts-report.mjs --json` 的 `materialSupport.entries`（name / roles / via）现算，不写死静态值。

## 回链

- issue #40（沉浸光感按官方生效位自动生效，删除组件 `material` prop）
- `docs/decisions/0005-immersive-material-is-global.md`（材质是全局能力，本条的上级；只增不改）
- `docs/decisions/0003-immersive-material-support-matrix.md`（生效位口径）
- `docs/facts/harmony-immersive-constraints.md`（官方约束取证页）
