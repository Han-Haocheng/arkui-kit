# shared/theme/harmony —— 鸿蒙主题（style id `harmony-next`）的独立真源

第二套风格 `harmony-next`（鸿蒙 NEXT）从 md3 包里拆出来，放在仓根独立目录：

```text
shared/theme/harmony/
  harmony.tokens.json   # 鸿蒙主题全量数值（50 色角色 x 明暗 / 圆角 7 / 间距 6 / 字阶 15 / elevation 6 / motion 16+10 / state 8 + 叠色模式）
  HarmonyTheme.ets      # 同一份数据的 ArkTS 投影（仓根可读版）
  README.md             # 本页
```

## 数据流（谁生成、谁消费）

```text
scripts/gen-harmony-next-tokens.mjs     官方色表 OFFICIAL / ROLE_TONES / 非颜色常量（全部带官方出处注释）
        │  node scripts/gen-harmony-next-tokens.mjs
        ├──▶ shared/theme/harmony/harmony.tokens.json       数值真源（门禁 1 校验 hash / 键集）
        ├──▶ shared/theme/harmony/HarmonyTheme.ets          仓根可读版（给人看，不参与编译）
        └──▶ packages/md3/kit/src/main/ets/theme/HarmonyTheme.ets 编译投影（AppTheme.ets 从这里 import）

packages/md3/kit/src/main/ets/theme/AppTheme.ets   ← import HARMONY_NEXT_*；AppTheme.styleIds = ['md3','harmony-next']
packages/md3/kit/src/main/ets/tokens/styles.index.json ← {"sources":{"harmony-next":"shared/theme/harmony/harmony.tokens.json"}}
demo/entry/src/main/ets/shared/SettingsPanel.ets ← 读 AppTheme.styleIds 渲染「风格」切换（不手写第二份列表）
```

**改数值要改脚本，不要手改 JSON / .ets**：三份产物都由生成器写出，`node scripts/gen-harmony-next-tokens.mjs --check`
（第 1 道门禁 `check-kit-tokens` 会调它）比对不上就 FAIL。改完按仓规同步 `shared/tokens.hash`，token 数值变了才 bump 版本。

## 为什么 `.ets` 有两份

ArkTS 编译器**禁止跨模块相对导入**，kit 模块内不能直接 `import '../../shared/theme/harmony/HarmonyTheme'`：

```text
00309001 ArkTS Compiler Error
Cannot import files from an external module using relative paths.
Import statement: '../../../../../shared/theme/harmony/HarmonyTheme'.
→ https://developer.huawei.com/consumer/cn/doc/harmonyos-guides/ide-hvigor-errorcode-00309
```

（同一条约束也是第 2 道门禁 `check-kit-imports` 存在的原因：kit 包内 import 不得解析到 `packages/md3/kit/` 之外。）

所以：数值真源只有 `harmony.tokens.json` 一份，ArkTS 侧由生成器一次写两份、除 import 行外逐字节相同——
仓根这份供人阅读与对拍，kit 内那份参与编译。两份都由同一段渲染代码产出，不存在「手抄第二份」的漂移面。

## 与 md3 的键集关系

两套风格共用一套 schema，**键集必须完全一致（275 键）**，由第 1 道门禁 `check-kit-tokens` 逐路径比对：

| 段 | 键数 | 说明 |
|---|---|---|
| `color.light` / `color.dark` | 50 + 50 | 语义色角色，与 md3 同名同序 |
| `radius` | 7 | 官方档 4/8/16/20/32 |
| `spacing` | 6 | 4/8 网格 |
| `typography` | 15 | 官方 15 档；`fontFamily` 留空 = 系统默认（HarmonyOS Sans） |
| `elevation` | 6 | 官方无数值档，六档全 0，由 1vp 分割线表达 Z 轴 |
| `motion.duration` / `motion.easing` | 16 + 10 | easing 是 `{ spring }` 对象（md3 是 cubic-bezier 字符串） |
| `material` / `state` | — | 状态层叠法 `overlayMode='alpha'`（md3 是 `opacity`） |

**不声明 `schemes` 段**：色板（default/green/blue/orange）只在 `style='md3'` 下有效。

## 相关文档

- 逐项官方出处与「存疑」条目：`docs/facts/harmony-next-upstream.md`
- 能力字段（`fontFamily` / `divider` / `spring` / `overlayMode`）：`docs/facts/token-capability-fields.md`
- 风格与色板是两个维度：`docs/decisions/0001-style-vs-palette.md`
- 多风格 / 多包的裁决：`docs/decisions/0004-multi-style-template.md`、`docs/decisions/0010-multi-package-styles.md`
