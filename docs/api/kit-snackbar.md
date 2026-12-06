<!-- 本文件由 scripts/gen-api-docs.mjs 从组件源码生成，请勿手改（手改会被第 12 道门禁判漂移）。-->

# KitSnackbar

- 层：`molecules` · 契约组件
- 源码：`packages/md3/kit/src/main/ets/molecules/Snackbar.ets` · 桶导出：`packages/md3/kit/Index.ets`
- 重新生成：`node scripts/gen-api-docs.mjs` · 校验：`node scripts/gen-api-docs.mjs --check`

## props

| 名称 | 类型 | 默认值 | 装饰器 | 说明 |
| --- | --- | --- | --- | --- |
| `show` | `boolean` | `false` | `@Prop` `@Watch` | 可见性（受控）。@Watch 同步计时器：show 变 true 起计时，变 false 立即清计时器。 |
| `message` | `ResourceStr` | `''` | `@Prop` | — |
| `actionLabel` | `string` | `''` | `@Prop` | 动作按钮文案；空串不出动作按钮（不渲染假按钮）。 |
| `duration` | `number` | `4000` | `@Prop` | 自动消失时长（毫秒）；<= 0 表示常驻，由调用方显式关。 |

## slot（`@BuilderParam`）

（无）

## 事件

| 名称 | 签名 | 说明 |
| --- | --- | --- |
| `onAction` | `() => void` | — |
| `onHide` | `() => void` | 计时到点回调：只上报「该关了」，show 由调用方回写。 |

## 最小调用示例

```ets
@Entry
@Component
struct Demo {
  build() {
    KitSnackbar({
      show: false,
      message: '示例',
      actionLabel: '示例',
      duration: 4000,
      onAction: () => {},
      onHide: () => {}
    })
  }
}
```

> 表内 props 均有默认值，可按需省略；示例按默认口径写全，事件给空实现。
>
> 内部状态（`kitThemeRevision` / `actionFocused` / `timerId`）属实现细节，不是对外 API，故不列入上表。
