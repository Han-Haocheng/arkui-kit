<!-- 本文件由 scripts/gen-api-docs.mjs 从组件源码生成，请勿手改（手改会被第 12 道门禁判漂移）。-->

# KitProgress

- 层：`organisms` · 契约组件
- 源码：`packages/kit/kit/src/main/ets/organisms/Progress.ets` · 桶导出：`packages/kit/kit/Index.ets`
- 重新生成：`node scripts/gen-api-docs.mjs` · 校验：`node scripts/gen-api-docs.mjs --check`

## props

| 名称 | 类型 | 默认值 | 装饰器 | 说明 |
| --- | --- | --- | --- | --- |
| `value` | `number` | `0` | `@Prop` | — |
| `type` | `KitProgressType` | `KitProgressType.Linear` | `@Prop` | — |
| `strokeWidth` | `number` | `0` | `@Prop` | — |
| `boxSize` | `number` | `0` | `@Prop` | — |
| `waveAmplitude` | `number` | `-1` | `@Prop` | — |
| `trackGap` | `number` | `-1` | `@Prop` | — |
| `barHeight` | `number` | `0` | `@Prop` | — |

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
      boxSize: 0,
      waveAmplitude: -1,
      trackGap: -1,
      barHeight: 0
    })
  }
}
```

> 表内 props 均有默认值，可按需省略；示例按默认口径写全，事件给空实现。
>
> 内部状态（`kitStyle` / `wavePhase` / `barWidth`）属实现细节，不是对外 API，故不列入上表。
