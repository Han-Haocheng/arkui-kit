<!-- 本文件由 scripts/gen-api-docs.mjs 从组件源码生成，请勿手改（手改会被第 12 道门禁判漂移）。-->

# KitCard

- 层：`organisms` · 契约组件
- 包：`@arkui-kit/harmony`（与 `@arkui-kit/md3` 互斥，props 同名同义；缺项与理由见 `shared/contract/index.contract.json`）
- 源码：`packages/harmony/kit-harmony/src/main/ets/organisms/Card.ets` · 桶导出：`packages/harmony/kit-harmony/Index.ets`
- 重新生成：`node scripts/gen-api-docs.mjs --pkg harmony` · 校验：`node scripts/gen-api-docs.mjs --check`

## props

| 名称 | 类型 | 默认值 | 装饰器 | 说明 |
| --- | --- | --- | --- | --- |
| `variant` | `KitCardVariant` | `KitCardVariant.Filled` | `@Prop` | — |
| `isEnabled` | `boolean` | `true` | `@Prop` | — |
| `selected` | `boolean` | `false` | `@Prop` | — |
| `accessibilityLabel` | `string` | `''` | `@Prop` | 读屏名字（可选）：内容由 @BuilderParam 注入，组件看不到文字；留空退回「卡片」+ 状态。 |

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
> 内部状态（`kitThemeRevision`）属实现细节，不是对外 API，故不列入上表。
