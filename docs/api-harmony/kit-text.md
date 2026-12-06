<!-- 本文件由 scripts/gen-api-docs.mjs 从组件源码生成，请勿手改（手改会被第 12 道门禁判漂移）。-->

# KitText

- 层：`atoms` · 契约组件
- 包：`@arkui-kit/harmony`（与 `@arkui-kit/md3` 互斥，props 同名同义；缺项与理由见 `shared/contract/index.contract.json`）
- 源码：`packages/harmony/kit-harmony/src/main/ets/atoms/Text.ets` · 桶导出：`packages/harmony/kit-harmony/Index.ets`
- 重新生成：`node scripts/gen-api-docs.mjs --pkg harmony` · 校验：`node scripts/gen-api-docs.mjs --check`

## props

| 名称 | 类型 | 默认值 | 装饰器 | 说明 |
| --- | --- | --- | --- | --- |
| `content` | `string` | `''` | `@Prop` | — |
| `textScale` | `KitTextScale` | `KitTextScale.BodyMedium` | `@Prop` | — |
| `tone` | `KitTextTone` | `KitTextTone.OnSurface` | `@Prop` | — |
| `horizontalAlign` | `TextAlign` | `TextAlign.Start` | `@Prop` | — |
| `maxTextLines` | `number` | `0` | `@Prop` | — |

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
    KitText({
      content: '示例',
      textScale: KitTextScale.BodyMedium,
      tone: KitTextTone.OnSurface,
      horizontalAlign: TextAlign.Start,
      maxTextLines: 0
    })
  }
}
```

> 表内 props 均有默认值，可按需省略；示例按默认口径写全，事件给空实现。
>
> 内部状态（`kitThemeRevision`）属实现细节，不是对外 API，故不列入上表。
