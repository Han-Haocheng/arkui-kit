<!-- 本文件由 scripts/gen-api-docs.mjs 从组件源码生成，请勿手改（手改会被第 12 道门禁判漂移）。-->

# KitSnackbar

- 层：`molecules` · 契约组件
- 包：`@arkui-kit/harmony`（与 `@arkui-kit/md3` 互斥，props 同名同义；缺项与理由见 `shared/contract/index.contract.json`）
- 源码：`packages/harmony/kit-harmony/src/main/ets/molecules/Snackbar.ets` · 桶导出：`packages/harmony/kit-harmony/Index.ets`
- 重新生成：`node scripts/gen-api-docs.mjs --pkg harmony` · 校验：`node scripts/gen-api-docs.mjs --check`

## props

| 名称 | 类型 | 默认值 | 装饰器 | 说明 |
| --- | --- | --- | --- | --- |
| `show` | `boolean` | `false` | `@Prop` `@Watch` | 可见性（受控）。@Watch 同步到 HDS：true → show()，false → dismiss()。 |
| `message` | `ResourceStr` | `''` | `@Prop` | — |
| `actionLabel` | `string` | `''` | `@Prop` | 动作按钮文案；空串不出文字按钮（官方操作区改给关闭按钮，见文件头）。 |
| `duration` | `number` | `4000` | `@Prop` | 自动消失时长（毫秒）；<= 0 表示常驻（HDS 的 duration 同为 <= 0 常驻）。 |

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
> 内部状态（`bar` / `timerId`）属实现细节，不是对外 API，故不列入上表。
