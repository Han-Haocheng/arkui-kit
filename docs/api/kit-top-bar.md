<!-- 本文件由 scripts/gen-api-docs.mjs 从组件源码生成，请勿手改（手改会被第 12 道门禁判漂移）。-->

# KitTopBar

- 层：`organisms` · 契约组件
- 源码：`packages/md3/kit/src/main/ets/organisms/TopBar.ets` · 桶导出：`packages/md3/kit/Index.ets`
- 重新生成：`node scripts/gen-api-docs.mjs` · 校验：`node scripts/gen-api-docs.mjs --check`

## props

| 名称 | 类型 | 默认值 | 装饰器 | 说明 |
| --- | --- | --- | --- | --- |
| `title` | `string` | `''` | `@Prop` | — |
| `showBack` | `boolean` | `true` | `@Prop` | — |
| `backEnabled` | `boolean` | `true` | `@Prop` | — |
| `elevated` | `boolean` | `false` | `@Prop` | — |
| `busy` | `boolean` | `false` | `@Prop` | — |

## slot（`@BuilderParam`）

| 名称 | 签名 | 默认值 | 说明 |
| --- | --- | --- | --- |
| `actions` | `() => void` | `this.emptyActions` | — |

> 单槽组件也可以用尾随闭包：`KitTopBar({ /* props */ }) { /* 内容 */ }`。

## 事件

| 名称 | 签名 | 说明 |
| --- | --- | --- |
| `onBack` | `() => void` | — |

## 最小调用示例

```ets
@Entry
@Component
struct Demo {
  @Builder actions() {
    Text('内容')
  }

  build() {
    KitTopBar({
      title: '示例',
      showBack: true,
      backEnabled: true,
      elevated: false,
      busy: false,
      actions: this.actions,
      onBack: () => {}
    })
  }
}
```

> 表内 props 均有默认值，可按需省略；示例按默认口径写全，事件给空实现。
>
> 内部状态（`kitThemeRevision` / `backFocused`）属实现细节，不是对外 API，故不列入上表。
