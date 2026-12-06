<!-- 本文件由 scripts/gen-api-docs.mjs 从组件源码生成，请勿手改（手改会被第 12 道门禁判漂移）。-->

# KitTabs

- 层：`organisms` · 契约组件
- 包：`@arkui-kit/harmony`（与 `@arkui-kit/md3` 互斥，props 同名同义；缺项与理由见 `shared/contract/index.contract.json`）
- 源码：`packages/harmony/kit-harmony/src/main/ets/organisms/Tabs.ets` · 桶导出：`packages/harmony/kit-harmony/Index.ets`
- 重新生成：`node scripts/gen-api-docs.mjs --pkg harmony` · 校验：`node scripts/gen-api-docs.mjs --check`

## props

| 名称 | 类型 | 默认值 | 装饰器 | 说明 |
| --- | --- | --- | --- | --- |
| `tabs` | `string[]` | `[]` | `@Prop` | — |
| `activeIndex` | `number` | `0` | `@Prop` | — |
| `boxHeight` | `number` | `360` | `@Prop` | 盒子高度（vp）：真 Tabs 必须有界高度，默认 360 按「内容区 + 底部页签栏」估算。 不叫 height：CustomComponent 已继承 height 属性方法，同名 @Prop 会编译报「不可赋值」。 |

## slot（`@BuilderParam`）

| 名称 | 签名 | 默认值 | 说明 |
| --- | --- | --- | --- |
| `content` | `() => void` | `this.emptyContent` | — |

> 单槽组件也可以用尾随闭包：`KitTabs({ /* props */ }) { /* 内容 */ }`。

## 事件

| 名称 | 签名 | 说明 |
| --- | --- | --- |
| `onTabChange` | `(index: number) => void` | — |

## 最小调用示例

```ets
@Entry
@Component
struct Demo {
  @Builder content() {
    Text('内容')
  }

  build() {
    KitTabs({
      tabs: ['示例一', '示例二'],
      activeIndex: 0,
      boxHeight: 360,
      content: this.content,
      onTabChange: () => {}
    })
  }
}
```

> 表内 props 均有默认值，可按需省略；示例按默认口径写全，事件给空实现。
>
> 内部状态（`barHeight`）属实现细节，不是对外 API，故不列入上表。
