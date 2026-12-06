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
| `boxSize` | `number` | `0` | `@Prop` | 环形直径（vp）；0 = token 默认 `progress.circularSize`（48vp，= v0_192 的 `md.comp.circular-progress-indicator.size` 48px；现行 M3 的 40dp 是另一条基线，见 docs/facts/md3-progress-indicator.md）。 避开内置 .size() 属性方法同名，故不叫 size。 |
| `waveAmplitude` | `number` | `-1` | `@Prop` | 波浪振幅（vp）：-1 = 取 token（官方 `ActiveWaveAmplitude` 3vp）；**0 = 直线**；>0 = 覆盖。 真正的振幅还要乘官方包络（value ≤10% 或 ≥95% 时归 0），见 `waveAmp()`。环形档不参与（已知限制 2）。 |
| `trackGap` | `number` | `-1` | `@Prop` | 轨道与指示条之间的间隙（vp）：-1 = 取 token（官方 `TrackActiveSpace` 4vp）；0 = 贴合。 只作用于线性确定档（官方入口见头注释；不确定档与环形档的缺口见已知限制 1/2）。 |
| `barHeight` | `number` | `0` | `@Prop` | 线性档容器高（vp）：0 = 自动 = 轨道厚 + 2×振幅（默认 4+2×3 = 10vp = 官方 `LinearContainerHeight`）。 |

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
> 内部状态（`kitThemeRevision` / `slide` / `wavePhase` / `barWidth`）属实现细节，不是对外 API，故不列入上表。
