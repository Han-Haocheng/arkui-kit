<!-- 本文件由 scripts/gen-api-docs.mjs 从组件源码生成，请勿手改（手改会被第 12 道门禁判漂移）。-->

# KitMenu

- 层：`molecules` · 契约组件
- 源码：`kit/src/main/ets/molecules/Menu.ets` · 桶导出：`kit/Index.ets`
- 重新生成：`node scripts/gen-api-docs.mjs` · 校验：`node scripts/gen-api-docs.mjs --check`

## props

| 名称 | 类型 | 默认值 | 装饰器 | 说明 |
| --- | --- | --- | --- | --- |
| `show` | `boolean` | `false` | `@Prop` | — |
| `items` | `KitMenuItem[]` | `[]` | `@Prop` | — |
| `anchorX` | `number` | `0` | `@Prop` | 锚点坐标（vp，相对宿主的 Stack 原点）：由调用方给，组件不做边缘探测。 |
| `anchorY` | `number` | `0` | `@Prop` | — |
| `minMenuWidth` | `number` | `0` | `@Prop` | 菜单最小宽度（vp）；0 = 取 token 组合的默认值。prop 名避开 CustomComponent 的 minWidth 属性。 |

## slot（`@BuilderParam`）

（无）

## 事件

| 名称 | 签名 | 说明 |
| --- | --- | --- |
| `onSelect` | `(index: number) => void` | — |
| `onClose` | `() => void` | Esc 的关闭上报（受控：组件不自行隐藏，调用方收到后把 show 置 false）。 |

## 最小调用示例

```ets
@Entry
@Component
struct Demo {
  build() {
    KitMenu({
      show: false,
      items: [],
      anchorX: 0,
      anchorY: 0,
      minMenuWidth: 0,
      onSelect: () => {},
      onClose: () => {}
    })
  }
}
```

> 表内 props 均有默认值，可按需省略；示例按默认口径写全，事件给空实现。
>
> 内部状态（`kitThemeRevision` / `pressedIndex` / `hoverIndex` / `focusedIndex` / `focusKeyPrefix`）属实现细节，不是对外 API，故不列入上表。
