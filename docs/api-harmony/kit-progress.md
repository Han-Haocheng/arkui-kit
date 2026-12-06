<!-- 本文件由 scripts/gen-api-docs.mjs 从组件源码生成，请勿手改（手改会被第 12 道门禁判漂移）。-->

# KitProgress

- 层：`organisms` · 契约组件
- 包：`@arkui-kit/harmony`（与 `@arkui-kit/md3` 互斥，props 同名同义；缺项与理由见 `shared/contract/index.contract.json`）
- 源码：`packages/harmony/kit-harmony/src/main/ets/organisms/Progress.ets` · 桶导出：`packages/harmony/kit-harmony/Index.ets`
- 重新生成：`node scripts/gen-api-docs.mjs --pkg harmony` · 校验：`node scripts/gen-api-docs.mjs --check`

## props

| 名称 | 类型 | 默认值 | 装饰器 | 说明 |
| --- | --- | --- | --- | --- |
| `value` | `number` | `0` | `@Prop` | 进度值 0..1（越界夹紧）；LinearIndeterminate 档忽略它。 |
| `type` | `KitProgressType` | `KitProgressType.Linear` | `@Prop` | — |
| `strokeWidth` | `number` | `0` | `@Prop` | 线宽 / 环宽（vp）；0 = token 默认 spacing.xs(4)。 |
| `boxSize` | `number` | `0` | `@Prop` | 环形直径（vp）；0 = token 默认 spacing.xl × 2（避开内置 .size() 属性方法同名，故不叫 size）。 |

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
> 内部状态（`kitThemeRevision`）属实现细节，不是对外 API，故不列入上表。
