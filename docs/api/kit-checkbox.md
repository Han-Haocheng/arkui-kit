<!-- 本文件由 scripts/gen-api-docs.mjs 从组件源码生成，请勿手改（手改会被第 12 道门禁判漂移）。-->

# KitCheckbox

- 层：`atoms` · 契约组件
- 源码：`packages/md3/kit/src/main/ets/atoms/Checkbox.ets` · 桶导出：`packages/md3/kit/Index.ets`
- 重新生成：`node scripts/gen-api-docs.mjs` · 校验：`node scripts/gen-api-docs.mjs --check`

## props

| 名称 | 类型 | 默认值 | 装饰器 | 说明 |
| --- | --- | --- | --- | --- |
| `checked` | `boolean` | `false` | `@Prop` `@Watch` | — |
| `indeterminate` | `boolean` | `false` | `@Prop` `@Watch` | MD3 三态中间态：为 true 时压过 checked 的勾，改画横杠。 |
| `label` | `ResourceStr` | `''` | `@Prop` | 可见标签（ResourceStr，兼容 $r 文案资源）；空串不占位、不参与布局。 |
| `disabled` | `boolean` | `false` | `@Prop` | — |

## slot（`@BuilderParam`）

（无）

## 事件

| 名称 | 签名 | 说明 |
| --- | --- | --- |
| `onChange` | `(v: boolean) => void` | — |

## 最小调用示例

```ets
@Entry
@Component
struct Demo {
  build() {
    KitCheckbox({
      checked: false,
      indeterminate: false,
      label: '示例',
      disabled: false,
      onChange: () => {}
    })
  }
}
```

> 表内 props 均有默认值，可按需省略；示例按默认口径写全，事件给空实现。
>
> 内部状态（`kitThemeRevision` / `pressed` / `hovered` / `focused` / `markProgress`）属实现细节，不是对外 API，故不列入上表。
