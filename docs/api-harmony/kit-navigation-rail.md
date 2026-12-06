<!-- 本文件由 scripts/gen-api-docs.mjs 从组件源码生成，请勿手改（手改会被第 12 道门禁判漂移）。-->

# KitNavigationRail

- 层：`organisms` · 契约组件
- 包：`@arkui-kit/harmony`（与 `@arkui-kit/md3` 互斥，props 同名同义；缺项与理由见 `shared/contract/index.contract.json`）
- 源码：`packages/harmony/kit-harmony/src/main/ets/organisms/NavigationRail.ets` · 桶导出：`packages/harmony/kit-harmony/Index.ets`
- 重新生成：`node scripts/gen-api-docs.mjs --pkg harmony` · 校验：`node scripts/gen-api-docs.mjs --check`

## props

| 名称 | 类型 | 默认值 | 装饰器 | 说明 |
| --- | --- | --- | --- | --- |
| `items` | `KitNavItem[]` | `[]` | `@Prop` | — |
| `selectedIndex` | `number` | `0` | `@Prop` | — |
| `isExpanded` | `boolean` | `false` | `@Prop` | 展开档（256vp）；false = 折叠档 80vp（宽度取 spacing 组合，与 md3 同口径）。 |
| `showLabels` | `boolean` | `true` | `@Prop` | HDS 菜单项没有「隐藏 label」入口，本字段保留（见文件头差异 4）。 |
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
> 内部状态（`kitThemeRevision`）属实现细节，不是对外 API，故不列入上表。
