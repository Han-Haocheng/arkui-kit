<!-- 本文件由 scripts/gen-api-docs.mjs 从组件源码生成，请勿手改（手改会被第 12 道门禁判漂移）。-->

# KitIcon

- 层：`atoms` · 契约组件
- 包：`@arkui-kit/harmony`（与 `@arkui-kit/md3` 互斥，props 同名同义；缺项与理由见 `shared/contract/index.contract.json`）
- 源码：`packages/harmony/kit-harmony/src/main/ets/atoms/Icon.ets` · 桶导出：`packages/harmony/kit-harmony/Index.ets`
- 重新生成：`node scripts/gen-api-docs.mjs --pkg harmony` · 校验：`node scripts/gen-api-docs.mjs --check`

## props

| 名称 | 类型 | 默认值 | 装饰器 | 说明 |
| --- | --- | --- | --- | --- |
| `symbol` | `Resource | undefined` | `undefined` | `@Prop` | 系统符号资源；给出时优先走 SymbolGlyph；undefined = 未给。 |
| `glyph` | `string` | `''` | `@Prop` | 文本字形兜底：仅在未给 symbol 时渲染（不依赖系统符号表）。 |
| `iconSize` | `number` | `0` | `@Prop` | 0 表示取 spacing.xl。 |
| `tone` | `KitTextTone` | `KitTextTone.OnSurfaceVariant` | `@Prop` | — |

## slot（`@BuilderParam`）

（无）

## 事件

（无）

## 最小调用示例

```ets
@Entry
@Component
struct Demo {
  build() {
    KitIcon({
      symbol: undefined,
      glyph: '示例',
      iconSize: 0,
      tone: KitTextTone.OnSurfaceVariant
    })
  }
}
```

> 表内 props 均有默认值，可按需省略；示例按默认口径写全，事件给空实现。
>
> 内部状态（`kitThemeRevision`）属实现细节，不是对外 API，故不列入上表。
