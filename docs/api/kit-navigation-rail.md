<!-- 本文件由 scripts/gen-api-docs.mjs 从组件源码生成，请勿手改（手改会被第 12 道门禁判漂移）。-->

# KitNavigationRail

- 层：`organisms` · 契约组件
- 源码：`packages/kit/kit/src/main/ets/organisms/NavigationRail.ets` · 桶导出：`packages/kit/kit/Index.ets`
- 重新生成：`node scripts/gen-api-docs.mjs` · 校验：`node scripts/gen-api-docs.mjs --check`

## props

| 名称 | 类型 | 默认值 | 装饰器 | 说明 |
| --- | --- | --- | --- | --- |
| `items` | `KitNavItem[]` | `[]` | `@Prop` | — |
| `selectedIndex` | `number` | `0` | `@Prop` | — |
| `isExpanded` | `boolean` | `false` | `@Prop` | — |
| `showLabels` | `boolean` | `true` | `@Prop` | — |
| `isEnabled` | `boolean` | `true` | `@Prop` | — |

## slot（`@BuilderParam`）

（无）

## 事件

| 名称 | 签名 | 说明 |
| --- | --- | --- |
| `onSelect` | `(index: number) => void` | — |

## 最小调用示例

```ets
@Entry
@Component
struct Demo {
  build() {
    KitNavigationRail({
      items: [],
      selectedIndex: 0,
      isExpanded: false,
      showLabels: true,
      isEnabled: true,
      onSelect: () => {}
    })
  }
}
```

> 表内 props 均有默认值，可按需省略；示例按默认口径写全，事件给空实现。
>
> 内部状态（`kitStyle`）属实现细节，不是对外 API，故不列入上表。
