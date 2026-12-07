# 裁决记录（docs/decisions/）

> **只增不改**。每条裁决记的是「某个时刻为什么这么定」，被推翻时新增一条新的、在正文里回链旧条；
> 不修改历史条目——改了就失去可追溯性。

| 编号 | 裁决 | 回链 issue |
|---|---|---|
| `docs/decisions/0001-style-vs-palette.md` | 风格与色板是两个正交维度 | #2、#16 |
| `docs/decisions/0002-pr-only-flow.md` | PR-only 流程（禁直推 main、squash-only、auto-merge） | #10、#20 |
| `docs/decisions/0003-immersive-material-support-matrix.md` | 沉浸光感只在官方生效位暴露，不可承载的组件不提供 prop | #11 |
| `docs/decisions/0004-multi-style-template.md` | 本仓定位是多风格模板，不为单一消费方裁剪 | #12、#16 |
| `docs/decisions/0005-immersive-material-is-global.md` | 沉浸光感是全局能力（与风格正交），只在官方生效位暴露 | #34 |
| `docs/decisions/0006-material-auto-at-effective-positions.md` | 沉浸光感在官方生效位自动生效，组件不再有 `material` prop | #40 |
| `docs/decisions/0007-a11y-contrast-gate-scope.md` | 对比度门禁只判 token 层静态可算对：按消费点定判定对象、装饰边界与控件边界拆开、基线绑定 consumers/issue/expiresAt 且 stale 转失败、七类不可算项只能人测 | #54、#58 |
| `docs/decisions/0008-unidirectional-binding-only.md` | 唯一绑定形状是 `@Prop` + 意图回调，不提供 `@Link` / `@ObjectLink` 组件；`links=0` 是 by-design，由门禁 12 按 `binding: unidirectional` 标记守成不变量 | #83 |
| `docs/decisions/0009-official-first.md` | 官方组件优先：A/B/C 三档判据、10 个不可换组件的清单与理由、W1/W2/W3 波次 | #116、#123 |
| `docs/decisions/0010-multi-package-styles.md` | 不同风格是不同包、接口一致只打包不同（方向已定、细节待定，含 3 处 open） | 用户方向性决策（2026-12-05） |
| `docs/decisions/0011-project-structure.md` | 工程结构：两个 HAR 模板包 + 唯一 demo HAP + `shared/` 跨包真源；三工程由「`runtimeOS` 是 product 级」与「entry 模块必须在工程根内（00306052）」决定，demo 消费预构建 `.har`；含「只增不改 vs 路径可随搬迁更新」的边界 | #172 |
| `docs/decisions/0012-single-implementation.md` | 单实现 + 双 token + 载体策略表：以鸿蒙官方 API 为基础重建组件层；风格差异只落 token 与载体选型两轴，`@arkui-kit/core` 升级为唯一对外入口，原子设计补 `templates` 层；官方件给不出的五项保真下降整体接受 | #209 |

## 什么时候该新建一条

- 出现**二选一且会影响后续多条卡**的取舍，且结论不会因为实现细节变化而变；
- 推翻或收窄已有裁决（新建一条并在正文回链旧条，**不改旧条**）。

不属于裁决的（实现细节、任务分析、一次性取舍）写进 issue 或 PR body，不占编号。