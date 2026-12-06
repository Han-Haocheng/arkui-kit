<!-- 本文件由 scripts/gen-api-docs.mjs 从组件源码生成，请勿手改（手改会被第 12 道门禁判漂移）。-->

# KitCard

- 层：`organisms` · 契约组件
- 源码：`packages/md3/kit/src/main/ets/organisms/Card.ets` · 桶导出：`packages/md3/kit/Index.ets`
- 重新生成：`node scripts/gen-api-docs.mjs` · 校验：`node scripts/gen-api-docs.mjs --check`

## props

| 名称 | 类型 | 默认值 | 装饰器 | 说明 |
| --- | --- | --- | --- | --- |
| `variant` | `KitCardVariant` | `KitCardVariant.Filled` | `@Prop` | — |
| `isEnabled` | `boolean` | `true` | `@Prop` | — |
| `selected` | `boolean` | `false` | `@Prop` | — |
| `accessibilityLabel` | `string` | `''` | `@Prop` | 读屏名字（可选）：卡片内容由 @BuilderParam 注入，组件看不到文字，名字只能由调用方给； 留空退回「卡片」+ 状态，保证可点区域不是无名节点（#69）。 |

## slot（`@BuilderParam`）

| 名称 | 签名 | 默认值 | 说明 |
| --- | --- | --- | --- |
| `content` | `() => void` | `this.emptyContent` | — |

> 单槽组件也可以用尾随闭包：`KitCard({ /* props */ }) { /* 内容 */ }`。

## 事件

| 名称 | 签名 | 说明 |
| --- | --- | --- |
| `onTap` | `() => void` | — |

## 最小调用示例

```ets
@Entry
@Component
struct Demo {
  @Builder content() {
    Text('内容')
  }

  build() {
    KitCard({
      variant: KitCardVariant.Filled,
      isEnabled: true,
      selected: false,
      accessibilityLabel: '示例',
      content: this.content,
      onTap: () => {}
    })
  }
}
```

> 表内 props 均有默认值，可按需省略；示例按默认口径写全，事件给空实现。
>
> 内部状态（`kitThemeRevision` / `pressed` / `focused`）属实现细节，不是对外 API，故不列入上表。
