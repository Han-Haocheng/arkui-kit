<!-- 本文件由 scripts/gen-api-docs.mjs 从组件源码生成，请勿手改（手改会被第 12 道门禁判漂移）。-->

# KitRadio

- 层：`atoms` · 契约组件
- 源码：`packages/md3/kit/src/main/ets/atoms/Radio.ets` · 桶导出：`packages/md3/kit/Index.ets`
- 重新生成：`node scripts/gen-api-docs.mjs` · 校验：`node scripts/gen-api-docs.mjs --check`

## props

| 名称 | 类型 | 默认值 | 装饰器 | 说明 |
| --- | --- | --- | --- | --- |
| `value` | `string` | `''` | `@Prop` `@Watch` | 本项标识；与 selectedValue 相等即选中。 |
| `selectedValue` | `string` | `''` | `@Prop` `@Watch` | 组内当前选中值（受控）。 |
| `label` | `ResourceStr` | `''` | `@Prop` | 可见标签（ResourceStr，兼容 $r 文案资源）；空串不占位、不参与布局。 |
| `disabled` | `boolean` | `false` | `@Prop` | — |

## slot（`@BuilderParam`）

（无）

## 事件

| 名称 | 签名 | 说明 |
| --- | --- | --- |
| `onChange` | `(v: string) => void` | 事件只上报被点中的 value，回写由调用方完成。 |

## 最小调用示例

```ets
@Entry
@Component
struct Demo {
  build() {
    KitRadio({
      value: '示例',
      selectedValue: '示例',
      label: '示例',
      disabled: false,
      onChange: () => {}
    })
  }
}
```

> 表内 props 均有默认值，可按需省略；示例按默认口径写全，事件给空实现。
>
> 内部状态（`kitThemeRevision` / `pressed` / `hovered` / `focused` / `dotProgress`）属实现细节，不是对外 API，故不列入上表。
