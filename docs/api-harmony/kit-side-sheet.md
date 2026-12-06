<!-- 本文件由 scripts/gen-api-docs.mjs 从组件源码生成，请勿手改（手改会被第 12 道门禁判漂移）。-->

# KitSideSheet

- 层：`organisms` · 契约组件
- 包：`@arkui-kit/harmony`（与 `@arkui-kit/md3` 互斥，props 同名同义；缺项与理由见 `shared/contract/index.contract.json`）
- 源码：`packages/harmony/kit-harmony/src/main/ets/organisms/SideSheet.ets` · 桶导出：`packages/harmony/kit-harmony/Index.ets`
- 重新生成：`node scripts/gen-api-docs.mjs --pkg harmony` · 校验：`node scripts/gen-api-docs.mjs --check`

## props

| 名称 | 类型 | 默认值 | 装饰器 | 说明 |
| --- | --- | --- | --- | --- |
| `open` | `boolean` | `false` | `@Prop` | 受控开合：@Prop 单向（H3 禁组件持状态；关闭只上报 onClose，由调用方回写）。 |
| `isModal` | `boolean` | `false` | `@Prop` | true = 模态（侧栏遮罩）；false = 标准（常驻右侧，由宿主放进 Row 布局）。 |
| `title` | `string` | `''` | `@Prop` | 面板标题；空串不出标题行（文案由调用方给，H2）。 |
| `sheetWidth` | `number` | `0` | `@Prop` | 面板宽度（vp）：0 = 取默认 320；越界夹紧到 [240, 400]（与 md3 同口径）。 |

## slot（`@BuilderParam`）

| 名称 | 签名 | 默认值 | 说明 |
| --- | --- | --- | --- |
| `content` | `() => void` | `this.emptyContent` | — |

> 单槽组件也可以用尾随闭包：`KitSideSheet({ /* props */ }) { /* 内容 */ }`。

## 事件

| 名称 | 签名 | 说明 |
| --- | --- | --- |
| `onClose` | `() => void` | — |

## 最小调用示例

```ets
@Entry
@Component
struct Demo {
  @Builder content() {
    Text('内容')
  }

  build() {
    KitSideSheet({
      open: false,
      isModal: false,
      title: '示例',
      sheetWidth: 0,
      content: this.content,
      onClose: () => {}
    })
  }
}
```

> 表内 props 均有默认值，可按需省略；示例按默认口径写全，事件给空实现。
>
> 内部状态（`kitThemeRevision`）属实现细节，不是对外 API，故不列入上表。
