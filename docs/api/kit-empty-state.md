<!-- 本文件由 scripts/gen-api-docs.mjs 从组件源码生成，请勿手改（手改会被第 12 道门禁判漂移）。-->

# KitEmptyState

- 层：`molecules` · 契约组件
- 源码：`kit/src/main/ets/molecules/EmptyState.ets` · 桶导出：`kit/Index.ets`
- 重新生成：`node scripts/gen-api-docs.mjs` · 校验：`node scripts/gen-api-docs.mjs --check`

## props

| 名称 | 类型 | 默认值 | 装饰器 | 说明 |
| --- | --- | --- | --- | --- |
| `title` | `string` | `''` | `@Prop` | — |
| `description` | `string` | `''` | `@Prop` | — |
| `iconText` | `string` | `'◌'` | `@Prop` | — |
| `actionLabel` | `string` | `''` | `@Prop` | — |
| `compact` | `boolean` | `false` | `@Prop` | — |
| `isEnabled` | `boolean` | `true` | `@Prop` | — |

## slot（`@BuilderParam`）

（无）

## 事件

| 名称 | 签名 | 说明 |
| --- | --- | --- |
| `onAction` | `() => void` | — |

## 最小调用示例

```ets
@Entry
@Component
struct Demo {
  build() {
    KitEmptyState({
      title: '示例',
      description: '示例',
      iconText: '◌',
      actionLabel: '示例',
      compact: false,
      isEnabled: true,
      onAction: () => {}
    })
  }
}
```

> 表内 props 均有默认值，可按需省略；示例按默认口径写全，事件给空实现。
>
> 内部状态（`kitThemeRevision`）属实现细节，不是对外 API，故不列入上表。
