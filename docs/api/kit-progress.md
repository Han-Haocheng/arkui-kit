<!-- 本文件由 scripts/gen-api-docs.mjs 从组件源码生成，请勿手改（手改会被第 12 道门禁判漂移）。-->

# KitProgress

- 层：`organisms` · 契约组件
- 源码：`packages/md3/kit/src/main/ets/organisms/Progress.ets` · 桶导出：`packages/md3/kit/Index.ets`
- 重新生成：`node scripts/gen-api-docs.mjs` · 校验：`node scripts/gen-api-docs.mjs --check`

## props

| 名称 | 类型 | 默认值 | 装饰器 | 说明 |
| --- | --- | --- | --- | --- |
| `value` | `number` | `0` | `@Prop` | 进度值 0..1（越界夹紧）；LinearIndeterminate 档忽略它。 |
| `type` | `KitProgressType` | `KitProgressType.Linear` | `@Prop` | — |
| `strokeWidth` | `number` | `0` | `@Prop` | 线宽 / 环宽（vp）；0 = token 默认 spacing.xs(4)。 |
| `boxSize` | `number` | `0` | `@Prop` | 环形直径（vp）；0 = token 默认 48（spacing.xl × 2，= v0_192 的 `md.comp.circular-progress-indicator.size` 48px；现行 M3 已改 40dp，本仓按 token 基线 v0_192 钉 48，见 docs/facts/md3-progress-indicator.md）。 避开内置 .size() 属性方法同名，故不叫 size。 |

## slot（`@BuilderParam`）

（无）

## 事件

（无）

## 最小调用示例

```ets
@Entry
@Component
struct Demo {
  build() {
    KitProgress({
      value: 0,
      type: KitProgressType.Linear,
      strokeWidth: 0,
      boxSize: 0
    })
  }
}
```

> 表内 props 均有默认值，可按需省略；示例按默认口径写全，事件给空实现。
>
> 内部状态（`kitThemeRevision` / `slide`）属实现细节，不是对外 API，故不列入上表。
