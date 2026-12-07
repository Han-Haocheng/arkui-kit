<!-- 本文件由 scripts/gen-api-docs.mjs 从组件源码生成，请勿手改（手改会被第 12 道门禁判漂移）。-->

# KitTooltip

- 层：`molecules` · 契约组件
- 源码：`packages/kit/kit/src/main/ets/molecules/Tooltip.ets` · 桶导出：`packages/kit/kit/Index.ets`
- 重新生成：`node scripts/gen-api-docs.mjs` · 校验：`node scripts/gen-api-docs.mjs --check`

## props

| 名称 | 类型 | 默认值 | 装饰器 | 说明 |
| --- | --- | --- | --- | --- |
| `text` | `ResourceStr` | `''` | `@Prop` | — |
| `placement` | `KitTooltipPosition` | `KitTooltipPosition.Above` | `@Prop` | — |
| `duration` | `number` | `1500` | `@Prop` | — |
| `holdDuration` | `number` | `500` | `@Prop` | — |
| `isEnabled` | `boolean` | `true` | `@Prop` | — |

## slot（`@BuilderParam`）

| 名称 | 签名 | 默认值 | 说明 |
| --- | --- | --- | --- |
| `content` | `() => void` | `this.emptyContent` | — |

> 单槽组件也可以用尾随闭包：`KitTooltip({ /* props */ }) { /* 内容 */ }`。

## 事件

（无）

## 最小调用示例

```ets
@Entry
@Component
struct Demo {
  @Builder content() {
    Text('内容')
  }

  build() {
    KitTooltip({
      text: '示例',
      placement: KitTooltipPosition.Above,
      duration: 1500,
      holdDuration: 500,
      isEnabled: true,
      content: this.content
    })
  }
}
```

> 表内 props 均有默认值，可按需省略；示例按默认口径写全，事件给空实现。
>
> 内部状态（`kitStyle`）属实现细节，不是对外 API，故不列入上表。
