<!-- 本文件由 scripts/gen-api-docs.mjs 从组件源码生成，请勿手改（手改会被第 12 道门禁判漂移）。-->

# KitMenu

- 层：`molecules` · 契约组件
- 包：`@arkui-kit/harmony`（与 `@arkui-kit/md3` 互斥，props 同名同义；缺项与理由见 `shared/contract/index.contract.json`）
- 源码：`packages/harmony/kit-harmony/src/main/ets/molecules/Menu.ets` · 桶导出：`packages/harmony/kit-harmony/Index.ets`
- 重新生成：`node scripts/gen-api-docs.mjs --pkg harmony` · 校验：`node scripts/gen-api-docs.mjs --check`

## props

| 名称 | 类型 | 默认值 | 装饰器 | 说明 |
| --- | --- | --- | --- | --- |
| `show` | `boolean` | `false` | `@Prop` | — |
| `items` | `KitMenuItem[]` | `[]` | `@Prop` | — |
| `anchorX` | `number` | `0` | `@Prop` | 已废弃：位置改由 bindMenu 的绑定件决定，本 prop 无视觉效果，传任意值都不影响渲染；保留仅为不破坏调用方编译。 |
| `anchorY` | `number` | `0` | `@Prop` | 同上：已废弃，锚点由绑定件位置决定，传了不生效。 |
| `minMenuWidth` | `number` | `0` | `@Prop` | 菜单最小宽度（vp）；0 = 取 token 组合的默认值。prop 名避开 CustomComponent 的 minWidth 属性。 |

## slot（`@BuilderParam`）

（无）

## 事件

| 名称 | 签名 | 说明 |
| --- | --- | --- |
| `onSelect` | `(index: number) => void` | — |
| `onClose` | `() => void` | 关闭上报：系统点外 / Esc / 选中后的收起都会回调，调用方收到后把 show 置 false。 |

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
> 内部状态（`kitThemeRevision`）属实现细节，不是对外 API，故不列入上表。
