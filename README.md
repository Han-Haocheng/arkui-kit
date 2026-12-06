# ArkUI Kit · Material 3（第一版，可运行最小闭环）

本仓库是 **两个模板包 + 一个 demo** 的工程结构（ADR 0011）：`packages/md3/` 出 `@arkui-kit/md3`（HAR，`runtimeOS: OpenHarmony`），`packages/harmony/` 出 `@arkui-kit/harmony`（HAR，`runtimeOS: HarmonyOS`），`demo/` 是**唯一**可运行的 HAP——它经预构建 `.har` 消费所选模板包，页面只 `import … from '@arkui-kit/md3'`（切到鸿蒙模板后是 `@arkui-kit/harmony`），**不再拷源码**。`demo` 本身就是 HAR 依赖的活样例——装起来跑通即证明依赖成立；构建产物不入仓。
目标不是做完整组件库，而是给出「token → 主题 → 组件 → 演示页」一条能跑通、能对拍、能按同一套纪律扩件的闭环。

- 只读知识目录：不会被 `apk2hap` 的任何命令改写。
- 零第三方依赖：只用 ArkUI 内置能力与 `.ets` 源码，不新增 npm 依赖。
- 实测 API：API 26 / compileSdk 26.0.0（SDK `/opt/deveco-sdk/openharmony-sdk/26.0.0`），Stage 模型。

## 0 三包结构：`@arkui-kit/md3`、`@arkui-kit/harmony` 与 `@arkui-kit/core`

本仓从 0.19.0 起是**三个包 + 一个 demo**（ADR 0010 / ADR 0011）：两个模板包接口一致、只打包不同（`@arkui-kit/md3` 出 md3 风格、`@arkui-kit/harmony` 出鸿蒙风格；`@arkui-kit/core` 只出两套模板共用的契约类型、不含组件），`demo/` 是唯一可运行的 HAP。三个子工程各有一个构建入口；仓根另有**伞工程**（见 `docs/decisions/0011-project-structure.md` 的追加节），只服务 DevEco Studio 索引与本地多 product 调试。`runtimeOS` / `compileSdkVersion` 属 product 级、可在伞工程的 `products[]` 里按 product 各声明一份（ADR 0010 §9.1 更正了旧表述）；entry HAP 模块必须落在工程根内（hvigor `00306052`），所以三个子工程仍并列。

| 包 | 目录 | runtimeOS | 本地构建 | 现状 |
|---|---|---|---|---|
| `@arkui-kit/md3` | `packages/md3/kit/` | `OpenHarmony` | `bash scripts/build.sh`（17 道门禁 + HAR + demo HAP） | 0.19.0，31 个组件、两套风格 token |
| `@arkui-kit/harmony` | `packages/harmony/` | `HarmonyOS` | `bash packages/harmony/build.sh`（只出 HAR，不出 HAP、不装设备；demo 只有仓根 `demo/` 一个） | 0.19.0，29 个组件（与 md3 的差集登记在 `shared/contract/index.contract.json` 的 `notProvided`） |
| `@arkui-kit/core` | `packages/core/kit-core/` | `OpenHarmony` | 随 `bash scripts/build.sh` 一起编（无独立入口；它是 md3 的模块依赖） | 0.19.0，只出 `KitMode` / `KitCaps` / `KitConfig` / `KitTemplateInfo` 与中性数据接口，**不含组件** |

- **接口单一源**：`shared/contract/index.contract.json` 是人工维护的契约快照（引导），**不从 md3 生成**；`packages/harmony/` 每进一个组件，同笔更新它。
- **版本锁步（三包全等）**：`@arkui-kit/md3` / `@arkui-kit/harmony` / `@arkui-kit/core` 同版本，当前 **0.19.0**；单一 `shared/version.json` 为源（`version` 与 `packages` 三包登记者必须全等），第 14 道 `check-release.mjs` 判「只 bump 一包即 FAIL」。
- **仓根伞工程**：仓根 `build-profile.json5` 是伞工程（`products` 四个：`default` / `harmony` / `md3_harmony` / `dual`），`modules[].srcPath` 指到既有模块目录（`packages/md3/kit`、`packages/core/kit-core`、`packages/harmony/kit-harmony`、`demo/entry`），**真实模块位置未变**；命令与 Studio 打开方式见 §1.1。
- **第 17 道的四条判据（A + C1–C4）**：A 判 `demo/templates.json` 的 `installed` == demo 的 `@arkui-kit/*` 依赖集（且适配层 import ⊆ 依赖集）；C1/C2 判门面 import 集 ⊆ `installed` 且 `installed` 每包都被门面 import；C3 判门面 `kitFaceStyle` 分支只指向 `installed`；C4 判伞工程 `dual` product 存在、`runtimeOS=HarmonyOS` 且模块覆盖 `md3` + `kit_harmony`。导出集 / 差集 / 两包文档三方对拍照旧。
- **鸿蒙包禁自绘**：只允许「官方组件 + 样式属性」，禁 `Canvas` / `Path` / `Shape` 等绘制、禁 `.overlay(builder)` 自绘状态层、禁 `.contentModifier` / `.drawModifier`；第 10 道门禁已扩第二维守它。
- **CI 不编 harmony**：CI 只有显式 SKIP 的占位 step，编译只在本地（ADR 0010 §3）。三条构建命令与平台前置见下面 §1.1 / §1.2，事实与逐条依据见 `docs/ci.md` §10。

## 1 目录结构

```text
# ① 仓根（伞工程 + 三个子工程 + 唯一 demo + 文档 + 脚本）
build-profile.json5          # 伞工程：products = default / harmony / md3_harmony / dual
hvigorfile.ts  hvigor/  AppScope/  oh-package.json5
packages/core/                # 契约骨架包工程：@arkui-kit/core（只出类型，不含组件）
  kit-core/                   # HAR 模块：KitMode / KitCaps / KitConfig / KitTemplateInfo / 中性数据接口
    Index.ets  oh-package.json5  build-profile.json5  hvigorfile.ts  BuildProfile.ets
packages/md3/                # 模板包工程①：@arkui-kit/md3（runtimeOS: OpenHarmony）
  build-profile.json5  hvigorfile.ts  oh-package.json5  hvigor/  AppScope/
  build.sh                   # 单包入口：只出 HAR（编号门禁只在仓根 scripts/build.sh）
  kit/                       # HAR 模块：md3 包真源
    Index.ets                # 桶：对外 API 显式具名导出（export * 禁用）
    oh-package.json5  build-profile.json5  hvigorfile.ts  BuildProfile.ets
    src/main/ets/
      tokens/styles.index.json       # 风格索引：{"default":"md3","styles":["md3","harmony-next"]}
      tokens/styles/md3.tokens.json  # 每个风格一张表（唯一数值源）
      theme/AppTheme.ets  theme/AppMaterial.ets  theme/FocusRing.ets
      atoms/  molecules/  organisms/  # 11 / 9 / 11 个组件（清单用 node scripts/facts-report.mjs 现算）
packages/harmony/            # 模板包工程②：@arkui-kit/harmony（runtimeOS: HarmonyOS）
  build-profile.json5  hvigorfile.ts  oh-package.json5  hvigor/  AppScope/
  build.sh                   # 单包入口：只 assembleHar（不出 HAP、不签名、不上设备）
  kit-harmony/               # HAR 模块：鸿蒙风格包真源（同样 tokens/theme/atoms/molecules/organisms 五层）
    Index.ets  oh-package.json5  build-profile.json5  hvigorfile.ts
    src/main/ets/{tokens,theme,atoms,molecules,organisms}
demo/                        # 唯一可运行宿主：独立 HAP 工程（第三个 hvigor 工程）
  build.sh                   # select-style --check → ohpm install --all → assembleHap（零门禁调用）
  build-profile.json5  hvigorfile.ts  hvigor/  AppScope/  oh-package.json5  pages.manifest.json
  entry/                     # entry 模块（HAP 必须落在工程根内，否则 00306052）
    oh-package.json5         # 消费预构建 HAR：{"@arkui-kit/md3":"file:../../out/har/md3.har"}
    oh-package-lock.json5  build-profile.json5  src/main/ets/（pages/ 分页 + shared/ 页头与设置）
shared/                      # 跨包真源（仓根不再有 theme/、contract/、version.json）
  contract/index.contract.json   # 两包接口契约：人工维护的单一源，不从 md3 生成
  theme/harmony/                 # 鸿蒙风格 token 真源：harmony.tokens.json + HarmonyTheme.ets
  version.json  tokens.hash
scripts/                     # 唯一编号门禁入口 build.sh + 门禁/工具脚本（check-*.mjs / gen-*.mjs / select-style.mjs）
.github/                     # workflows/ci.yml（17 道轻门禁）+ scripts/（CI 专用第 4/5 道）
docs/                        # api/ api-harmony/ decisions/ facts/ + ci.md、arkui-kit-spec.md、variants.md
ATOMIC.md  CHANGELOG.md  CONTRIBUTING.md  DEPRECATIONS.md  HARMONY.md  README.md
```

### 1.1 构建命令（三个子工程 + 仓根伞工程）

三个子工程各有一个构建入口，互不影响（只共享 `shared/` 与仓根产物目录）；仓根伞工程是第四条路径，只在「一次编多个 product」时用（日常构建仍走子工程入口）：

| 命令 | 编的是 | 产物 | 说明 |
|---|---|---|---|
| `bash scripts/build.sh` | md3 包 + 仓根 demo | 仓根产物目录 `out` 下的 `md3.har` 与 HAP | **唯一整链入口**：16 道静态门禁（第 1–15 道与第 17 道）→ md3 HAR → 第 16 道产物对账 → demo HAP；`BUILD_MODE=release` 只作用于 HAR |
| `bash packages/harmony/build.sh` | harmony 包 | `packages/harmony/` 的产物目录 `out` 下的 `harmony.har` | 只 `assembleHar`：不出 HAP、不签名、不上设备；CI 只有 SKIP 占位（ADR 0010 §3） |
| `bash demo/build.sh` | 仓根 demo | `demo/` 的产物目录 `out` 下的 HAP | 只出 HAP：`select-style --check` → `ohpm install --all` → `assembleHap`；消费**已构建**的预构建 HAR |

只想要一个 md3 HAR 时用 `bash packages/md3/build.sh`（零门禁调用）。顺序不可倒：先出 HAR 再装 demo；要换模板先 `node scripts/select-style.mjs --template <md3|harmony|dual>`，**验完必须切回 md3** 再跑整链门禁（`scripts/build.sh` 开头有前置检查；dual 档本身可直接跑门禁）。

**仓根伞工程的命令**（档位见下表；统一前缀 `node $UMBRELLA_HVIGOR_HOME/hvigor/bin/hvigor.js --no-daemon --mode module -p product=<档位>`）：

| product | 用途 | 接的模块参数 |
|---|---|---|
| `default` | md3 的 OpenHarmony 版 HAR / demo HAP | `-p module=md3@default assembleHar` |
| `harmony` | 鸿蒙包的 HAR | `-p module=kit_harmony@default assembleHar` |
| `md3_harmony` | md3 的 HarmonyOS 版 HAR（dual 装配用） | `-p module=md3@default assembleHar` |
| `dual` | 双包装配的 HAP（两包同装） | `-p module=demo@default assembleHap` |

- **`UMBRELLA_HVIGOR_HOME`**（缺省 `/opt/deveco-studio/tools/hvigor`）：伞工程必须用 **DevEco Studio 自带**那份 hvigor——cmdline-tools 那份同为 6.26.21，但在伞工程上报 `00302013 Script Error / The root node is not yet available for build`；子工程继续用 `HVIGOR_HOME` 那份，行为不变。
- 日常不必手敲上表：`bash scripts/build.sh` 的 2/5b 段在 dual 落地态自动走 `-p product=md3_harmony`，`bash demo/build.sh` 在 dual 档自动走 `-p product=dual`。
- **用 DevEco Studio 打开仓根**（不是 `packages/md3`）：伞工程把四个模块挂进一个工程根，索引与多 product 切换才有全局视图。

### 1.2 平台前置（各构建路径共同）

- **Node / JDK**：本地脚本与 CI 都用 Node 20（门禁是零依赖 `.mjs`）；`JAVA_HOME` 指 JDK 17。
- **md3 / demo（OpenHarmony）**：`OHOS_BASE_SDK_HOME`（缺省 `/opt/deveco-sdk/openharmony-sdk`）；`HVIGOR_HOME` 必须指到能编 OpenHarmony 工程的 hvigor——本机 cmdline 版（`/opt/deveco-sdk/cmdline-tools/hvigor`）报 `00302013`，用 DevEco Studio 自带的那份（`/opt/deveco-studio/tools/hvigor`）。`compileSdkVersion` 26.0.0。
- **harmony（HarmonyOS）**：`DEVECO_SDK_HOME`（缺省 `/opt/deveco-sdk`；hvigor 按 runtimeOS 二选一读 `hwsdk.dir`）。hvigor 按 `sdk-pkg.json` 的 `stage: Beta1` 期望 SDK 目录名带 `-B1` 后缀，Arch 包装出来是 `26.0.1`，缺了报 `00303312` → 需一个 `26.0.1-B1` 指向 `26.0.1` 的软链；`/opt/deveco-sdk` 只读时在可写目录建同形 `HarmonySDK` 并用 `DEVECO_SDK_HOME` 指过去（不改仓内配置）。`compileSdkVersion` 故意省略（官方 00303-1）。
- **ohpm**：`~/.ohpm` 不可写时 `demo/build.sh` 把 ohpm 的 `HOME` 落到 `demo/` 的产物目录 `out` 下的 `ohpm-home`，不会在 install 阶段报系统错。
- **产物**：仓根 `out` 与三个工程各自的 `out` 目录都是构建产物（`.gitignore`），不入库——**文档里不要把它们写成反引号路径**（第 5 道会在没有产物的 CI checkout 上判缺失）。
- **伞工程（仓根）**：`UMBRELLA_HVIGOR_HOME` 与命令见 §1.1；另两条实测硬约束——必须有一个叫 `default` 的 product（否则 `00303040`）、所有模块必须解析到同一份 `hvigor-ohos-plugin`（否则 `00308018`），依据见 ADR 0011 的追加节。

## 2 接入步骤

1. **加依赖（HAR，不拷源码）**：宿主 `oh-package.json5` 加 `"@arkui-kit/md3": "file:../../out/har/md3.har"`（未发布阶段用本地路径，demo 即 `"file:../../out/har/md3.har"`；发布 ohpm 后改版本号 `"0.1.0"`）；宿主与 kit 两侧构建配置都要开 `useNormalizedOHMUrl: true`。**不要再把 `tokens/`、`theme/`、`atoms/`、`molecules/`、`organisms/` 拷进宿主**——HAR 之外的深路径 import（如 `../packages/md3/kit/atoms/Button`）不受支持。
2. **引用组件**：`import { KitButton, KitText, AppTheme, Md3ThemeMode } from '@arkui-kit/md3';`——只经包名入口（桶 `packages/md3/kit/Index.ets` 显式具名导出，`export *` 禁用），颜色圆角字号一律取 `AppTheme.*`，不要写回字面量。
3. **切换主题**（只改一处）：
   ```ts
   AppTheme.setMode(Md3ThemeMode.Light);   // 或 Dark / System
   ```
   组件通过 `@StorageProp('md3.revision')` 订阅版本号，切换后自动重建并重取颜色；宿主不需要逐组件下发。
4. **同步系统深色**（System 模式用），在 EntryAbility/页面 `onConfigurationUpdate` 里：
   ```ts
   const cfg = getContext(this).resourceManager.getConfigurationSync();
   AppTheme.setSystemDark(cfg.colorMode === ConfigurationConstant.ColorMode.COLOR_MODE_DARK);
   ```
   拿不到该 API 时保持默认（浅色），并在 README 里登记降级。
5. **演示页**：底栏 Tabs 导航——`pages/Home` 是 `Tabs(barPosition: BarPosition.End)` 主容器，底栏 4 项（组件分组 / Elevation / 设置 / 最小安装），页签用 `TabContent.tabBar(builder)` 自绘；组件分组仍按种类分 route——`pages/Atoms`、`pages/Molecules`、`pages/Organisms`、`pages/Elevation`。源码在 `demo/entry/src/main/ets/pages/`，公共页头与设置正文在 `demo/entry/src/main/ets/shared/`（`DemoPageHeader.ets` 齿轮半模态 + `SettingsPanel.ets` 底栏设置页共用同一份），最小接入正文在 `demo/entry/src/main/ets/MinimalInstallBody.ets`；沉浸光感是**全局能力、不单设页面**（§10.4）：开关与 `state/level/supported/enabled` 读数在设置面板（底栏「设置」页或页头齿轮半模态），生效位分散在 Atoms / Organisms 页与 Home 底栏。先在真机/模拟器上过一眼视觉，再谈业务接入。

## 3 主题 API（对外只读）

| 访问 | 类型 | 说明 |
|---|---|---|
| `AppTheme.color` | `KitColorScheme` | 当前一套颜色（**48 项语义色 + shadow/transparent，共 50 键**，见 §4.1） |
| `AppTheme.radius` | `KitRadius` | `none/xs/sm/md/lg/xl/full` |
| `AppTheme.spacing` | `KitSpacing` | `xs/sm/md/lg/xl/xxl` = 4/8/12/16/24/32 |
| `AppTheme.typography` | `KitTypography` | 官方 15 档字号，每档 `{size, lineHeight, tracking, weight, fontFamily}`（见 §4.4；`fontFamily` 是 #47 能力字段） |
| `AppTheme.elevation` | `KitElevation` | **`level0..5`** = `{radius(blur), offsetY, opacity, color, divider}`，官方 key shadow 几何 + 分割线字段（见 §4.5） |
| `AppTheme.motion` | `KitMotion` | `duration`（官方 16 档 50–1000ms）+ `easing`（已解析 ICurve，官方 10 条 cubic-bezier，见 §4.6） |
| `AppTheme.state` | `KitState` | **透明度唯一来源**：官方 `hover`/`focus`/`pressed`/`dragged` + `disabledContainer`/`disabledContent` + 本地扩展 `scrimSheet`/`scrimDialog` + `overlayMode`/`<role>Color`（#47 叠色）；K4：组件里不许写 `opacity` 字面量 |
| `AppTheme.style` / `AppTheme.styleIds` | `KitStyleId` / `KitStyleId[]` | 当前风格（`'md3'` / `'harmony-next'`）与可选风格列表 |
| `AppTheme.isDark` | `boolean` | 当前是否深色（System 模式看 `md3.systemDark`） |
| `AppTheme.setStyle / setMode / setScheme / setSystemDark / setReduceMotion` | 方法 | 唯一的写入口：换风格、切主题、换色板、同步系统色、减少动效 |
| `AppTheme.scheme(revision)` | `KitColorScheme` | **组件内必用**：传入 `@StorageProp('md3.revision')` 的值再取色（建立重建依赖） |
| `AppTheme.motionDuration(ms)` | `number` | 动效时长包装：`reduceMotion` 时返回 0 |
| `AppTheme.easingTokens` / `AppTheme.easing(name)` | `KitEasingTokens` / `string \| ICurve` | **token 原值**（md3 = cubic-bezier 字符串，harmony-next = spring 对象）与按名解析；两者都能直接喂 `AnimateParam.curve`（#47） |
| `AppTheme.dividerColor(divider)` | `string` | 把 `elevation.levelN.divider.color` 的颜色角色名解析成当前明暗色（#47） |

写入口只有五个（`setStyle` / `setMode` / `setScheme` / `setSystemDark` / `setReduceMotion`），getter 全部无副作用；组件里不要直接读 `AppStorage` 的 `md3.*`，用上面的只读面。

**类型名**：v0.3.0 起对外类型统一为 `Kit*`（`KitColorScheme` / `KitRadius` / `KitElevation` / `KitState` …）；v0.4.0 起契约组件 struct 与组件级枚举也统一为 `Kit*`（`KitButton` / `KitTextTone` / `KitSection` …）。v0.15.0（breaking，#71）起 theme 层的 10 个 `Md3*` 类型别名已**全部删除**，只剩 `Md3SchemeId` / `Md3ThemeMode` / `Md3SchemeEntry` 这三个真类型；旧代码按 `Md3*` → `Kit*` 改名即可（对照见 `CHANGELOG.md` 的 `### Breaking` 与 `DEPRECATIONS.md` 的「已移除记录」）。

**风格 vs 色板（两个维度）**：风格维度的入口是 `AppTheme.setStyle(id)`（v0.3.0 落地；v0.7.0 起有 `'md3'` 与 `'harmony-next'` 两套），**色板只在 `style='md3'` 下有效**（`harmony-next` 不声明色板子维度）；**鸿蒙 NEXT 风格**（`harmony-next`，v0.7.0 落地）是第二套设计语言：品牌色 `sys.color.brand` = `#0A59F7`（明）/ `#317AF7`（暗），圆角/字阶/间距/动效曲线按官方档换表，**组件零改动**——只做到「数值对齐」，五项 token 表达不了的差异见 §4.7 与 `docs/facts/harmony-next-upstream.md`。另：品牌色官方值出处 `design-guides/color-0000001776857164`《系统基础与语义 Token 全量表》；`#007DFF` 是 TextInput 光标/手柄的默认值，**不是**品牌色。MD3 内部可换色板（`default` 紫 / `green` / `blue` / `orange`）——换色板只换 tokens 的 `scheme` 段；换风格才换 token 表 + theme 映射表，组件契约不动。

## 4 Token 表

### 4.1 颜色（`color.light` / `color.dark` 两套同构，48 项语义色 + shadow/transparent = 50 键）

数值来源：`androidx.compose.material3` 的 `ColorLightTokens/ColorDarkTokens + PaletteTokens`（androidx-main，2026-12-04 核对），即 M3 baseline ColorScheme 的 48 个语义色（含 fixed 12 项、surfaceContainer 五级、surfaceTint 1 项）；`shadow` / `transparent` 是本模板的本地扩展。2026-12-04 之前的旧表是 M3 2021 基线的 25 色，已按新基线整体替换（例如 `surface` 由 #FFFBFE 变为 #FEF7FF、dark `surface` 由 #1C1B1F 变为 #141218）。

注意：`surfaceVariant` 在新基线里仍然存在但已被 `surfaceContainer*` 取代，组件里的骨架块/次级底应优先用 `surfaceContainerHigh` 等层级色。

| token | light | dark | 用途 |
|---|---|---|---|
| `primary` | #6750A4 | #D0BCFF | 主按钮、选中指示 |
| `onPrimary` | #FFFFFF | #381E72 | 主色上的文字 |
| `primaryContainer` | #EADDFF | #4F378B | 主色容器（tonal 高亮） |
| `onPrimaryContainer` | #21005D | #EADDFF | 主色容器上的文字 |
| `inversePrimary` | #D0BCFF | #6750A4 | 反色主色 |
| `secondary` | #625B71 | #CCC2DC | 次级强调 |
| `onSecondary` | #FFFFFF | #332D41 | 次级强调上的文字 |
| `secondaryContainer` | #E8DEF8 | #4A4458 | 卡片选中、tonal 按钮 |
| `onSecondaryContainer` | #1D192B | #E8DEF8 | 容器上的文字 |
| `tertiary` | #7D5260 | #EFB8C8 | 第三强调（少量使用） |
| `onTertiary` | #FFFFFF | #492532 | 第三强调上的文字 |
| `tertiaryContainer` | #FFD8E4 | #633B48 | 第三容器 |
| `onTertiaryContainer` | #31111D | #FFD8E4 | 第三容器上的文字 |
| `error` | #B3261E | #F2B8B5 | 错误 |
| `onError` | #FFFFFF | #601410 | 错误上的文字 |
| `errorContainer` | #F9DEDC | #8C1D18 | 错误容器 |
| `onErrorContainer` | #410E0B | #F9DEDC | 错误容器上的文字 |
| `background` | #FEF7FF | #141218 | 应用底层背景（API 12+ 推荐用 surface） |
| `onBackground` | #1D1B20 | #E6E0E9 | 背景上的文字 |
| `surface` | #FEF7FF | #141218 | 页面底色 |
| `onSurface` | #1D1B20 | #E6E0E9 | 主文字 |
| `surfaceVariant` | #E7E0EC | #49454F | 骨架块、次级底（M3 已弃用，保留兼容） |
| `onSurfaceVariant` | #49454F | #CAC4D0 | 次级文字 |
| `surfaceDim` | #DED8E1 | #141218 | 暗层级底（层次区分） |
| `surfaceBright` | #FEF7FF | #3B383E | 亮层级底 |
| `surfaceContainerLowest` | #FFFFFF | #0F0D13 | 容器层级 0（最高浮起反差） |
| `surfaceContainerLow` | #F7F2FA | #1D1B20 | 容器层级 1 |
| `surfaceContainer` | #F3EDF7 | #211F26 | 卡片/列表底（层级 2） |
| `surfaceContainerHigh` | #ECE6F0 | #2B2930 | 容器层级 3 |
| `surfaceContainerHighest` | #E6E0E9 | #36343B | 容器层级 4（最贴底） |
| `inverseSurface` | #322F35 | #E6E0E9 | 反色浮层（snackbar） |
| `inverseOnSurface` | #F5EFF7 | #322F35 | 反色浮层文字 |
| `outline` | #79747E | #938F99 | 描边按钮、输入框边 |
| `outlineVariant` | #CAC4D0 | #49454F | 分隔线、弱描边 |
| `primaryFixed` | #EADDFF | #EADDFF | 固定主色（不随深浅变化） |
| `primaryFixedDim` | #D0BCFF | #D0BCFF | 固定主色-暗调 |
| `onPrimaryFixed` | #21005D | #21005D | 固定主色文字 |
| `onPrimaryFixedVariant` | #4F378B | #4F378B | 固定主色次级文字 |
| `secondaryFixed` | #E8DEF8 | #E8DEF8 | 固定次级色 |
| `secondaryFixedDim` | #CCC2DC | #CCC2DC | 固定次级色-暗调 |
| `onSecondaryFixed` | #1D192B | #1D192B | 固定次级色文字 |
| `onSecondaryFixedVariant` | #4A4458 | #4A4458 | 固定次级色次级文字 |
| `tertiaryFixed` | #FFD8E4 | #FFD8E4 | 固定第三色 |
| `tertiaryFixedDim` | #EFB8C8 | #EFB8C8 | 固定第三色-暗调 |
| `onTertiaryFixed` | #31111D | #31111D | 固定第三色文字 |
| `onTertiaryFixedVariant` | #633B48 | #633B48 | 固定第三色次级文字 |
| `scrim` | #000000 | #000000 | 遮罩 |
| `shadow` | #000000 | #000000 | 阴影（本地扩展） |
| `transparent` | #00000000 | #00000000 | 透明占位（本地扩展） |

### 4.2 圆角 `radius`

| none | xs | sm | md | lg | xl | full |
|---|---|---|---|---|---|---|
| 0 | 4 | 8 | 12 | 16 | 28 | 9999 |

### 4.3 间距 `spacing`（4 的倍数）

| xs | sm | md | lg | xl | xxl |
|---|---|---|---|---|---|
| 4 | 8 | 12 | 16 | 24 | 32 |

### 4.4 字号 `typography`（官方 15 档，含行高、字距与字重）

| token | size | lineHeight | tracking | weight | 典型用途 |
|---|---|---|---|---|---|
| `displayLarge` | 57 | 64 | -0.25 | 400 | 首页大标题（仅详情/空态页） |
| `displayMedium` | 45 | 52 | 0 | 400 | 超大屏标题（预留） |
| `displaySmall` | 36 | 44 | 0 | 400 | 空态大标题 |
| `headlineLarge` | 32 | 40 | 0 | 400 | 页面主标题（大） |
| `headlineMedium` | 28 | 36 | 0 | 400 | 页面主标题（中） |
| `headlineSmall` | 24 | 32 | 0 | 400 | 大标题、空状态图形字 |
| `titleLarge` | 22 | 28 | 0 | 400 | 顶栏标题 |
| `titleMedium` | 16 | 24 | 0.15 | 500 | 卡片标题、空状态标题 |
| `titleSmall` | 14 | 20 | 0.1 | 500 | 次级标题 |
| `bodyLarge` | 16 | 24 | 0.5 | 400 | 正文（大） |
| `bodyMedium` | 14 | 20 | 0.25 | 400 | 正文 |
| `bodySmall` | 12 | 16 | 0.4 | 400 | 辅助说明、时间戳 |
| `labelLarge` | 14 | 20 | 0.1 | 500 | 按钮、页签 |
| `labelMedium` | 12 | 16 | 0.5 | 500 | 小按钮、密集列表 |
| `labelSmall` | 11 | 16 | 0.5 | 500 | Badge、辅助说明、分组标题 |

数值逐档取自官方 `_md-sys-typescale.scss`（v0_192，1rem = 16fp 换算）。

每档另有 `fontFamily`（#47 能力字段）：本仓 `md3` 与 `harmony-next` **都是 `''`**，组件不调用 `fontFamily` 即走系统默认字体——
鸿蒙系统默认字体已是 HarmonyOS Sans；换非内置字族要 `registerFont` + 字体文件（不在本笔范围，见 `docs/facts/token-capability-fields.md`）。
### 4.5 阴影 `elevation`

### 4.5 阴影 `elevation`

| token | radius(blur) | offsetY | opacity | color | 用途 |
|---|---|---|---|---|---|
| `level0` | 0 | 0 | 0 | #00000000 | 无层次（贴底内容、分割线容器） |
| `level1` | 2 | 1 | 0.3 | #4D000000 | 静置卡片、按压抬起 |
| `level2` | 2 | 1 | 0.3 | #4D000000 | elevated 卡片、滚动后的顶栏 |
| `level3` | 3 | 1 | 0.3 | #4D000000 | 浮层/对话框 |
| `level4` | 3 | 2 | 0.3 | #4D000000 | 悬浮操作、置顶卡片 |
| `level5` | 4 | 4 | 0.3 | #4D000000 | 模态弹层最高档 |

几何逐档取自官方 `elevation/internal/_elevation.scss` 的 key shadow（`0 <offsetY>px <blur>px 0`）与 `opacity: 0.3`；`color` 已按 0.3 预乘 alpha（0x4D）。

每档另有 `divider: { width, color }`（#47 能力字段）：`md3` 为 `{ width: 0, color: 'outlineVariant' }`（**不画**），
`harmony-next` 为 `{ width: 1, color: 'outlineVariant' }`（官方无 shadow 档，Z 轴用 1vp 分割线表达）。
`elevation` 段不分明暗，所以 `color` 存**颜色角色名**，实际色由 `AppTheme.dividerColor()` 现算（`outlineVariant` = 官方 `comp_divider`）。

### 4.6 动效 `motion`

### 4.6 动效 `motion`

| token | 值 | 用途 |
|---|---|---|
| `duration.short1..short4` | 50 / 100 / 150 / 200ms | 按压反馈、状态层、开关滑块 |
| `duration.medium1..medium4` | 250 / 300 / 350 / 400ms | 短过渡、Badge、指示条 |
| `duration.long1..long4` | 450 / 500 / 550 / 600ms | 弹窗/半模态进出、页面转场 |
| `duration.extraLong1..extraLong4` | 700 / 800 / 900 / 1000ms | 全屏转场 |
| `easing.standard` | cubic-bezier(0.2, 0, 0, 1) | 默认进出（官方 easing-standard） |
| `easing.standardDecelerate` | cubic-bezier(0, 0, 0, 1) | 松手回落 |
| `easing.standardAccelerate` | cubic-bezier(0.3, 0, 1, 1) | 退出/收起 |
| `easing.emphasized` / `emphasizedDecelerate` / `emphasizedAccelerate` | (0.2,0,0,1) / (0.05,0.7,0.1,1) / (0.3,0,0.8,0.15) | 强调转场（预留） |
| `easing.legacy` / `legacyDecelerate` / `legacyAccelerate` | (0.4,0,0.2,1) / (0,0,0.2,1) / (0.4,0,1,1) | 兼容既有平台动效 |
| `easing.linear` | cubic-bezier(0, 0, 1, 1) | 匀速（Loading 旋转） |

16 档时长与 10 条曲线逐条取自官方 `_md-sys-motion.scss`（v0_192），全部由 `curves.cubicBezierCurve(...)` 精确构造（不再用 `Curve.EaseInOut` 近似）。

`motion.easing.<name>` 在 token 里是**联合类型**（#47）：`md3` 存原 cubic-bezier 字符串，`harmony-next` 存
`{ spring: { response: 0.555, dampingFraction: 0.53 } }`（官方 Elastic 档）。取用入口 `AppTheme.easing(name)` 返回 `string | ICurve`，
两边都能直接喂 `AnimateParam.curve`；`AppTheme.motion.easing.*` 仍是解析后的 `ICurve`，旧写法不动。

### 4.7 第二套风格 `harmony-next`（鸿蒙 NEXT，v0.7.0 落地）

数值源：`shared/theme/harmony/harmony.tokens.json`（仓根独立目录 `shared/theme/harmony/`，ArkTS 投影见 `shared/theme/harmony/HarmonyTheme.ets`；键集与 `md3` 完全一致：50 色角色 / 圆角 7 / 间距 6 / 字阶 15（含 `fontFamily`）/ elevation 6（含 `divider`）/ motion 16+10（easing 可为 spring 对象）/ state 8 + `overlayMode` 与四档叠色；**不写 `schemes` 段**）。
官方出处：HarmonyOS Design guides —— `color-0000001776857164`《系统基础与语义 Token 全量表》（50 项语义色全表，2026-12-04 取证）、`typography-0000002622688363`、`corner-radius-parameter-0000002556468705`、`interval-parameter-0000002562577161`、`animation-attributes-0000001797117229`、`immersivelight-0000002612101053`。逐项取证与「存疑」条目见 `docs/facts/harmony-next-upstream.md`。

| 组 | md3 | `harmony-next` | 口径 |
|---|---|---|---|
| 色板子维度 | `default` / `green` / `blue` / `orange` 四套 | **无**（`schemes` 段不声明） | 色板只在 `style='md3'` 下有效 |
| 品牌/主色 | M3 baseline `#6750A4` | `primary`/`surfaceTint` = **#0A59F7**（明）/ **#317AF7**（暗） | 官方 `sys.color.brand` |
| 背景/文本 | M3 中性档 | `background`/`surface` = `background_primary`；`onSurface` = `font_primary`；`onSurfaceVariant` = `font_secondary`；`outline` = `font_tertiary`；`outlineVariant` = `comp_divider` | 官方语义色一对一 |
| 容器分层 | `surfaceContainer*` 五级 | = `background_secondary` / `tertiary` / `fourth` | 官方背景四级 |
| 语义色 | `error` 固定 M3 红 | `error` = **warning** `#E84026`/`#D94838`；`tertiary` = **confirm** `#64BB5C`/`#5BA854` | 官方警示/确认色；容器与 fixed 档由对应色族 tone 派生（官方无容器色） |
| 圆角 | 0/4/8/12/16/28/9999 | **0/4/8/16/20/32/9999** | 官方档 4/8/16/20/32 → xs/sm/md/lg/xl |
| 字阶 | M3 15 档（57/45/36…） | 15 档（56/48/38 · 30/24/20 · 18/16/14 · 16/14/12 · 12/10/10），字重 Light/Bold/Medium/Regular | 官方字号+字重；**行高与字距官方未定义**（按 1.15–1.4 给，非权威） |
| 间距 | 4/8/12/16/24/32 | 同值 | 官方 4/8 网格、`Padding_levelN ≈ 2N vp` |
| elevation | 6 档 key shadow + `divider.width 0` | **6 档全 0** + `divider.width 1`（`outlineVariant`） | 官方无 shadow 数值档，Z 轴由材质 + 1px 分割线表达 |
| motion | 16 档 50–1000ms + 10 曲线 | 16 档归并到官方 100/150/200/300/350 + `standard (0.40,0,0.20,1.00)` / `standardDecelerate (0,0,0.40,1.00)` | 官方动效属性表 |
| state | 0.08/0.12/0.12/0.16，`overlayMode: 'opacity'` | `hover 0.047`（0x0C/255）、`pressed 0.098`（0x19/255），`overlayMode: 'alpha'` + 叠色 `#0C000000`/`#19000000` | 官方 `interactive_hover`/`interactive_pressed` 的 alpha 与色值 |

**「token 表达不了」的五项现状**（#47 起前四类已成 token 能力字段，组件消费在 #48 / #49）：

1. **模糊材质**：仍是全局能力，走 `AppMaterial`，不进 token（token 不承担 blur 参数）；
2. **弹性曲线**：已字段化——`motion.easing.<name>` 可为 `{ spring: { response, dampingFraction } }`，取用走 `AppTheme.easing(name)`；
3. **字体族**：已字段化——`typography.<role>.fontFamily`（两套风格暂为 `''`，换非内置字族仍需 `registerFont`）；
4. **阴影 → 材质分层**：部分字段化——`elevation.levelN.divider` 承载 1vp 分割线，材质本身仍走 `AppMaterial`；
5. **状态层 alpha 合成**：已字段化——`state.overlayMode: 'opacity'|'alpha'` + `state.<role>Color`。

### 4.8 新增一套风格怎么加

1) 新建 `packages/md3/kit/src/main/ets/tokens/styles/<id>.tokens.json`，**键集与 md3 一致**（色角色 50 / 圆角 7 / 间距 6 / 字阶 15（含 `fontFamily`）/ elevation 6（含 `divider`）/ motion 16+10 / state 8 + `overlayMode` 与四档叠色；`schemes` 段可选）——不一致由 `scripts/check-kit-tokens.mjs` 的键集断言直接拦；
2) 登记 `packages/md3/kit/src/main/ets/tokens/styles.index.json` 的 `styles` 数组；
3) `shared/tokens.hash` 加一条 `<sha256>  packages/md3/kit/src/main/ets/tokens/styles/<id>.tokens.json`；
4) `packages/md3/kit/src/main/ets/theme/AppTheme.ets` 加该风格的镜像常量块（`HARMONY_NEXT_*` 同款，可参照 `scripts/gen-harmony-next-tokens.mjs`），并让 `AppTheme.*` getter 按 `AppTheme.style` 分发——tokens 不随包发布，**只改 JSON 取不到新值**；
5) bump `packages/md3/kit/oh-package.json5` + `packages/md3/kit/BuildProfile.ets` 的版本、写 CHANGELOG、跑十五道纯静态门禁 + `bash scripts/build.sh`（第 16 道包元数据 × HAR 对账在构建里跑）；
6) **atoms|molecules|organisms 必须 0 行改动**——若必须改组件才能换风格，说明组件里漏了 token。

## 5 组件 API

所有组件：props 带默认值、事件用回调（`onTap/onItemTap/onBack/onAction`）、不出现字面量颜色/圆角/字号。

### 5.1 KitButton（`components/Button.ets`）

| prop | 类型 | 默认 | 说明 |
|---|---|---|---|
| `label` | string | `''` | 按钮文字 |
| `variant` | KitButtonVariant | Filled | Filled / Tonal / Outlined / Text / Elevated |
| `isEnabled` | boolean | true | 禁用态（半透明、不响应） |
| `loading` | boolean | false | 加载态（左侧转圈、不响应点击） |
| `fullWidth` | boolean | false | 撑满父宽（minWidth 100%） |
| `onTap` | `() => void` | 空回调 | 点击回调（禁用/加载时不触发） |

### 5.2 KitCard（`components/Card.ets`）

| prop | 类型 | 默认 | 说明 |
|---|---|---|---|
| `variant` | KitCardVariant | Filled | Filled / Elevated / Outlined |
| `isEnabled` | boolean | true | 禁用态 |
| `selected` | boolean | false | 选中态（secondaryContainer 底） |
| `content` | `@BuilderParam` | 空 | 卡片内容 |
| `onTap` | `() => void` | 空回调 | 点击回调 |

### 5.3 KitListItem（`components/ListItem.ets`）

| prop | 类型 | 默认 | 说明 |
|---|---|---|---|
| `title` / `subtitle` | string | `''` | 主标题 / 副标题（空串不占位） |
| `trailing` | string | `''` | 尾部文字 |
| `showChevron` | boolean | true | 是否显示右侧箭头 |
| `showDivider` | boolean | true | 底部是否画分隔线 |
| `isEnabled` / `selected` | boolean | true / false | 禁用态 / 选中态 |
| `onItemTap` | `() => void` | 空回调 | 点击回调 |

### 5.4 KitTopBar（`components/TopBar.ets`）

| prop | 类型 | 默认 | 说明 |
|---|---|---|---|
| `title` | string | `''` | 标题 |
| `showBack` | boolean | true | 是否显示返回 |
| `backEnabled` | boolean | true | 返回是否可点 |
| `elevated` | boolean | false | 滚动后抬升（level2 阴影） |
| `busy` | boolean | false | 动作位显示转圈（替代 actions） |
| `onBack` | `() => void` | 空回调 | 返回回调 |
| `actions` | `@BuilderParam` | 空 | 右侧动作位 |

> §5.5 编号留空：原空态分子已于 0.17.0 移除（M3 无此组件、属首版扩展且无实际使用），编号保留不动；空态改由页面用 `KitText` + `KitButton` 组合，见 `CHANGELOG.md` 0.17.0 `### Breaking`。

### 5.6 KitLoading（`components/Loading.ets`）

| prop | 类型 | 默认 | 说明 |
|---|---|---|---|
| `mode` | KitLoadingMode | Spinner | Spinner / Skeleton / Inline |
| `label` | string | `''` | 图下说明文字 |
| `isEnabled` | boolean | true | 禁用态（变淡、不启动动画） |

### 5.7 KitSwitch（`atoms/Switch.ets`）

| prop | 类型 | 默认 | 说明 |
|---|---|---|---|
| `checked` | boolean | false | 受控开 / 关 |
| `onLabel` / `offLabel` | string | `''` | 读屏文案：选中取 onLabel、未选中取 offLabel（不渲染） |
| `disabled` | boolean | false | 禁用态（`state.disabledContent`） |
| `onChange` | `(v: boolean) => void` | 空回调 | 只上报意图，回写由调用方完成 |

### 5.8 KitCheckbox（`atoms/Checkbox.ets`）

| prop | 类型 | 默认 | 说明 |
|---|---|---|---|
| `checked` | boolean | false | 受控勾选 |
| `indeterminate` | boolean | false | 三态中间态（压过 checked，画横杠） |
| `label` | ResourceStr | `''` | 可见标签，空串不占位 |
| `disabled` | boolean | false | 禁用态 |
| `onChange` | `(v: boolean) => void` | 空回调 | 中间态点击上报 `true` |

### 5.9 KitRadio（`atoms/Radio.ets`）

| prop | 类型 | 默认 | 说明 |
|---|---|---|---|
| `value` | string | `''` | 本项标识 |
| `selectedValue` | string | `''` | 组内当前选中值（受控；同一 `selectedValue` 即为一组） |
| `label` | ResourceStr | `''` | 可见标签，空串不占位 |
| `disabled` | boolean | false | 禁用态 |
| `onChange` | `(v: string) => void` | 空回调 | 上报被点中的 `value` |

### 5.10 KitSlider（`atoms/Slider.ets`）

| prop | 类型 | 默认 | 说明 |
|---|---|---|---|
| `value` | number | 0 | 受控当前值 |
| `min` / `max` / `step` | number | 0 / 100 / 1 | 范围与步进（按 step 吸附） |
| `disabled` | boolean | false | 禁用态 |
| `onChange` | `(v: number) => void` | 空回调 | 拖动中连续上报 |
| `onChangeEnd` | `(v: number) => void` | 空回调 | 松手 / 点击一次上报（持久化只认这个） |

> 5.7–5.10 是 #13 增补的四个输入控件（spec §4.16）。共性：状态层叠 `onSurface`@`AppTheme.state.*`（不给整节点改透明度）、热区 ≥ 48vp、事件只上报意图。

### 5.11 KitSnackbar（`molecules/Snackbar.ets`）

| prop | 类型 | 默认 | 说明 |
|---|---|---|---|
| `show` | boolean | false | 可见性（**@Prop 单向受控**，不是 @Link） |
| `message` | ResourceStr | `''` | 正文（最多两行，超出省略） |
| `actionLabel` | string | `''` | 动作按钮文案；空串不出按钮（不渲染假按钮） |
| `duration` | number | 4000 | 自动消失毫秒数；**≤0 常驻** |
| `onAction` | `() => void` | 空回调 | 动作按钮点击 |
| `onHide` | `() => void` | 空回调 | 计时到点：只上报「该关了」，`show` 由调用方回写 |

> 受控口径：`show` 用 @Prop 而非 @Link——H3 禁止组件持有跨页状态，组件不间接持有页面可见性。
> 自绘而非系统 Toast：Toast 的时长、动作按钮、底部内缩都不可控，出不了 M3 的动作按钮形态。
> 组件自带 Bottom 对齐的 Stack，宿主把它放进页面根 Stack 的最后一个子节点即贴底。

### 5.12 KitTooltip（`molecules/Tooltip.ets`）

| prop | 类型 | 默认 | 说明 |
|---|---|---|---|
| `text` | ResourceStr | `''` | 气泡文案 |
| `placement` | KitTooltipPosition | Above | Above / Below 两档（不做任意像素定位；避开内置 `position` 属性同名） |
| `duration` | number | 1500 | 显示后自动收起毫秒数；≤0 常驻 |
| `holdDuration` | number | 500 | 触摸端长按判定毫秒数 |
| `isEnabled` | boolean | true | 关闭后悬停 / 长按都不弹 |
| `content` | `@BuilderParam` | 空 | 锚点内容（组件不自绘触发控件） |

> 悬停进即显、出即收；触摸端长按后显、松手即收，不抢 `onClick`。只用 `TransitionEffect` + motion token 淡入，不引动画库。

### 5.13 KitMenu（`molecules/Menu.ets`）

| prop | 类型 | 默认 | 说明 |
|---|---|---|---|
| `show` | boolean | false | 显隐（受控） |
| `items` | KitMenuItem[] | `[]` | `{ label, selected?, disabled?, divider? }`，纯数据 |
| `anchorX` / `anchorY` | number | 0 / 0 | **已废弃（#130）**：位置改由 `bindMenu` 的绑定件决定，传了不生效，保留只为不破坏调用方编译 |
| `minMenuWidth` | number | 0 | 0 = token 默认 160（`spacing.xxl × 5`）；避开内置 `minWidth` 属性同名 |
| `onSelect` | `(index: number) => void` | 空回调 | 点选上报；`show` 由调用方置 false |

> 选中态 = 叠一层 `onSurface`@`AppTheme.state.hover` 的状态层 + 前置 ✓（不引入第二套容器色）；分隔线用 `KitDivider`。
> 载体是官方 `bindMenu`（#130）：位置 / 边缘翻转 / 避让 / 点外关闭由系统托管，宿主只占 0 尺寸；关闭经 `onWillDisappear` 回写 `onClose`。
> **不做路由 / 页面跳转 / 关闭策略**（spec §4.0 禁业务耦合）：`show` 由调用方置 false 保持同步。

### 5.14 KitChip（`molecules/Chip.ets`）

| prop | 类型 | 默认 | 说明 |
|---|---|---|---|
| `label` | ResourceStr | `''` | 芯片文案 |
| `variant` | KitChipVariant | Assist | Assist / Filter |
| `selected` | boolean | false | **仅 filter 生效**（容器 secondaryContainer + 前置 ✓） |
| `isEnabled` | boolean | true | 禁用态（`state.disabledContent`，不派发事件） |
| `onTap` | `() => void` | 空回调 | assist 点击 |
| `onToggle` | `(selected: boolean) => void` | 空回调 | filter 点击：上报「点击后的目标值」，回写由调用方完成 |

> 5.11–5.14 是 #14 增补的四个反馈与菜单分子（spec §4.17）。共性：状态层叠 `onSurface`@`AppTheme.state.*`（不给整节点改透明度）、
> 禁用取 `state.disabledContent`、热区 ≥ 48vp、事件只上报意图；chip 视觉高 32 但热区由外层 Row 撑到 48。

### 5.15 KitNavigationRail（`organisms/NavigationRail.ets`）

| prop | 类型 | 默认 | 说明 |
|---|---|---|---|
| `items` | KitNavItem[] | `[]` | `{ label, symbol?, glyph?, badge?, badgeDot?, disabled? }`，纯数据 |
| `selectedIndex` | number | 0 | 受控选中下标（选中态由调用方回写） |
| `isExpanded` | boolean | false | false = 折叠档 80vp（图标在上、label 在下）；true = 展开档 256vp（pill + label 横排） |
| `showLabels` | boolean | true | false 时 label 只进读屏，不渲染（不留装饰性空白） |
| `isEnabled` | boolean | true | 整件禁用（变淡、全部 item 不派发） |
| `onSelect` | `(index: number) => void` | 空回调 | 点选上报；组件不导航 |

> 计量：折叠 80vp / 展开 256vp、选中 pill 56×32、图标 24vp。四项是 **M3 组件级规格值**，不是 `md.sys` token
> （`@material/web@2.5.0` 无 navigation rail 组件，该包内对应路径实测 404），故本批不参与 token 对拍；
> 几何由 `spacing` 组合（80 = `xxl×2+lg`、256 = `xxl×8`、56 = `xxl+xl`、32 = `xxl`）。

### 5.16 KitNavigationBar（`organisms/NavigationBar.ets`）

| prop | 类型 | 默认 | 说明 |
|---|---|---|---|
| `items` | KitNavItem[] | `[]` | 3–5 项（M3 规定；组件不硬校验，数量由调用方负责） |
| `selectedIndex` | number | 0 | 受控选中下标 |
| `showLabels` | boolean | true | label 显隐；false 时只进读屏 |
| `isEnabled` | boolean | true | 整件禁用 |
| `onSelect` | `(index: number) => void` | 空回调 | 点选上报；组件不导航 |

> 容器高 80vp、选中 pill 64×32、图标 24vp（同 5.15 的规格值口径）。
> **与 KitTabs 的边界**：Tabs 是「同一页内切内容」（有内容槽、会换内容区）；本件是「切顶层目的地」——
> **不收内容槽**、不切换内容、只回调 `onSelect`。两者刻意不互相提供对方能力。

### 5.17 KitProgress（`organisms/Progress.ets`）

| prop | 类型 | 默认 | 说明 |
|---|---|---|---|
| `value` | number | 0 | 0..1（越界夹紧）；只对 Linear / Ring 生效 |
| `type` | KitProgressType | Linear | Linear（线性确定）/ LinearIndeterminate（线性不确定）/ Ring（环形确定） |
| `strokeWidth` | number | 0 | 线宽 / 环宽；0 = token `spacing.xs`(4) |
| `boxSize` | number | 0 | 环形直径；0 = token 48（避开内置 `.size()` 同名，故不叫 `size`） |

> **与 KitSpinner 的边界**：Spinner 只做不确定的**圆形**（系统 `LoadingProgress`，承载不了 value）；
> Progress 的 Ring 是**确定的圆形**、Linear 两档是线性进度。不确定的圆形继续用 Spinner。
> 三档合成一个 `type` 枚举而非 `type + indeterminate` 两个 prop：环形没有不确定档，多一个 prop 就是假 prop。
> 不确定档用 `animateTo(iterations:-1)` 只平移片段（不动 width，spec §5.2 禁动画 width/height）；
> `AppTheme.reduceMotion` 为真时不启动循环，片段停在起始位。

> 5.15–5.17 是 #15 增补的三个导航与进度有机体（spec §4.18）。共性：状态层叠 `onSurface`@`AppTheme.state.*`
> （不给整节点改透明度）、禁用取 `state.disabledContent`、热区 ≥ 48vp、事件只上报意图；**都不实现路由**。

### 5.18 KitDrawer（`organisms/Drawer.ets`）

| prop | 类型 | 默认 | 说明 |
|---|---|---|---|
| `open` | boolean | false | 受控开合（@Prop 单向）；关闭只上报 `onClose`，由调用方回写 |
| `isModal` | boolean | false | false = 标准常驻侧栏（无遮罩，宿主放进 Row）；true = 模态（系统侧边半模态 `bindSheet(SheetType.SIDE)` + 材质，覆盖在内容上） |
| `title` | string | '' | 面板标题；空串不出标题行 |
| `content` | @BuilderParam | 空 | 面板内容槽；导航项由宿主注入 |
| `onClose` | `() => void` | 空回调 | 点遮罩关闭上报；组件不自己关 |

> 计量：宽度**只有 360vp 一档**（M3 navigation drawer specs 的 Container width 360dp、Container shape 0,16,16,0dp；
> material-web v0_192 的 `labs/navigationdrawer/internal/_navigation-drawer.scss` 同为 360px / 0 16px 16px 0 / 0.25s standard easing），
> 故**不提供宽度入参**（H4）；圆角外 0 / 内 16 取 `radius.lg`，模态档 elevation level1。
> 动效：标准档取 `motion.duration.medium1`（官方 0.25s 的最近档）+ `motion.easing.standard`；模态档（#53）改系统侧边半模态，转场由系统接管、不可自定义。
> **不实现路由**：只出面板与开合语义，点选与跳转都在内容槽/宿主侧。

### 5.19 KitSideSheet（`organisms/SideSheet.ets`）

| prop | 类型 | 默认 | 说明 |
|---|---|---|---|
| `open` | boolean | false | 受控开合；关闭只上报 `onClose` |
| `isModal` | boolean | false | false = 标准常驻右侧（无遮罩、无投影）；true = 模态（系统侧边半模态 `bindSheet(SheetType.SIDE)` + 材质） |
| `title` | string | '' | 面板标题；空串不出标题行 |
| `sheetWidth` | number | 0 | 0 = 默认 320；越界硬夹紧到 [240, 400] |
| `content` | @BuilderParam | 空 | 内容槽（当前页的次要内容） |
| `onClose` | `() => void` | 空回调 | 点遮罩关闭上报 |

> 宽度依据：M3 side sheets specs 只给 **Max-width 400dp**、Margins 16dp、Start/end padding 24dp，未给固定宽度；
> `@material/web@2.5.0` 实测无 side sheet 组件与 token 文件（包内 side-sheet 文件 0 个）。
> 三段取值：**默认 320 / 下限 240 / 上限 400（官方 Max-width）**；默认与下限是**按行为规范自行定档**，
> 上限是上游值。夹紧后不放大到任意像素（H4 的受控例外）；内边距 `spacing.xl`(24) 对齐官方 Start/end padding。
> 动效：标准档 `motion.duration.medium1` + `motion.easing.emphasizedDecelerate`；模态档（#53）改系统侧边半模态，转场由系统接管。

> 5.18–5.19 是 #28 增补的两个抽屉与侧板有机体（spec §4.19）。共性：**都不实现路由**、不收导航数据、内容槽由宿主注入；
> 关闭只上报 `onClose`（H3）；模态档（#53）是官方侧边半模态 `bindSheet(SheetType.SIDE)`——遮罩、右滑关闭与转场
> 由系统接管、材质自动生效，标准档仍是常驻自绘面板；无字面色值 / 无裸 opacity / 无裸像素。

## 6 四态矩阵

| 组件 | normal | pressed | disabled | 第四态 |
|---|---|---|---|---|
| KitButton | 默认 | 按压叠状态层（`state.pressed`，无缩放） | `isEnabled:false`（0.5） | `loading:true`（转圈、不响应） |
| KitCard | 默认 | 按压叠状态层（`state.pressed`，无缩放） | `isEnabled:false` | `selected:true`（secondaryContainer 底） |
| KitListItem | 默认 | 底色 surfaceVariant | `isEnabled:false` | `selected:true`（与 pressed 同底但常驻） |
| KitTopBar | 默认 | 返回健按下 | `backEnabled:false`（返回变淡） | `elevated:true`（level2 阴影） |
| KitLoading | spinner | — | `isEnabled:false` | skeleton / inline |
| KitSwitch | 关 | 轨道叠 state layer | `disabled:true`（0.38） | `checked:true`（primary 轨道） |
| KitCheckbox | 未勾 | 晕圈叠 state layer | `disabled:true`（0.38） | `indeterminate:true`（横杠） |
| KitRadio | 未选 | 晕圈叠 state layer | `disabled:true`（0.38） | 选中（primary 内点） |
| KitSlider | 默认位置 | 拖动（handle state layer） | `disabled:true`（0.38） | hover（handle 状态层） |
| KitSnackbar | 隐藏（`show:false`） | 动作按钮按下 | `actionLabel:''`（不出按钮） | `show:true`（计时中 / `duration<=0` 常驻） |
| KitTooltip | 隐藏 | 长按中（松手收） | `isEnabled:false`（悬停 / 长按都不弹） | 悬停显示 / `duration<=0` 常驻 |
| KitMenu | 隐藏（`show:false`） | 项按压叠 state layer | 逐项 `disabled:true`（0.38） | 项选中（常驻 state layer + ✓） |
| KitChip | 默认（assist 描边 / filter 未选） | 叠 state layer | `isEnabled:false`（0.38） | filter `selected:true`（secondaryContainer + ✓） |
| KitNavigationRail | 折叠档 80vp | item 叠 state layer | 逐项 `disabled:true` 或 `isEnabled:false`（0.38） | selected（pill=secondaryContainer、图标 onSecondaryContainer、label onSurface）/ `isExpanded:true`（256vp） |
| KitNavigationBar | 底部栏（`showLabels:true`） | item 叠 state layer | 同上（0.38） | selected（pill=secondaryContainer）/ `showLabels:false`（label 只进读屏） |
| KitProgress | 线性确定（`value`） | —（只读展示，无交互） | 无（进度不存在禁用语义，不造假态） | 线性不确定（片段循环，reduceMotion 时静态）/ 环形确定 |
| KitDrawer | 标准常驻（`isModal:false`，无遮罩） | —（无内建可点控件） | —（容器不造假禁用态） | 模态（`isModal:true`：系统侧边半模态，材质自动生效） |
| KitSideSheet | 标准常驻右侧（无遮罩、无投影） | —（同上） | —（同上） | 模态（系统侧边半模态，材质自动生效）/ 宽度夹紧到 [240, 400] |

## 7 动效与「减少动效」

- 按压反馈：`this.getUIContext().animateTo(...)` + `AppTheme.motionDuration(...)`，时长取 `motion.duration.short2/short4`，曲线取 `motion.easing.standard / standardDecelerate`（全局 `animateTo` 在 SDK 26 已标弃用，用 `UIContext` 版本，避免每条按压多一条 WARN）。
- Loading：spinner 旋转用 `this.getUIContext().animateTo({iterations:-1, curve: AppTheme.motion.easing.linear})`，周期取 `motion.duration.medium*` 的整数倍；骨架屏呼吸用 `playMode: PlayMode.Alternate`。两者都不写死毫秒字面量。
- **减少动效**：本批实现为「宿主可注入的开关」`AppTheme.setReduceMotion(true)`，打开后 `motionDuration()` 一律返回 0，组件跳过动画启动（见 `Loading.aboutToAppear` 的提前返回）。
  - **未接系统开关的原因（降级说明）**：API 12 的公共 ArkTS 面没有可靠的「移除动画/动画缩放」读取接口（`@ohos.accessibility` 提供的是屏幕朗读等能力，不含动画缩放；`@ohos.settings` 的动画缩放键非公开契约）。因此在「按系统开关」这一步降级为显式开关 + 常量 0，等平台给出稳定 API 后再补读取；接法在 `AppTheme.setReduceMotion` 一处。
  - 降级后行为：无缩放、无旋转、无呼吸，但状态切换立即生效，视觉层级不变。

## 8 新增组件必须遵守的三条

1. **只认 token**：颜色/圆角/间距/字号/阴影/动效只能从 `AppTheme.*` 取；文件里出现 `#RRGGBB`、裸圆角数字、裸 `fontSize` 数字即视为不合规（review 用 grep 卡）。
2. **无业务耦合**：组件只接收值 + 回调，不 import 数据层、不读写全局状态、不发网络请求；业务文案一律由调用方传入。
3. **四态齐全**：每个交互组件必须覆盖 normal / pressed / disabled + 一个自身状态（loading 或 selected），并在 §6 的四态矩阵里登记；缺态视为未完成。

**补充（2026-12-04 真机踩坑，主题响应式）**：`@StorageProp('md3.revision')` 只有被 build **真正读取**时才会触发重建。用静态 getter（`AppTheme.color.primary`）取色不会建立依赖——真机上点击 Dark 后状态已变（`isDark=true`）、个别元素重取到深色，但页面整体保持浅色。做法：组件内统一 `this.colors()`（`AppTheme.scheme(this.kitThemeRevision)`）取色；`@Builder` 里既不能调 `this.colors()`（this 绑定不可靠），也不能靠静态 getter 刷新，故把颜色/文案作为参数传入，或让 builder 内只放「自带 @StorageProp 的子组件」。另：`AppTheme` 模块加载时会预建 `md3.themeMode` / `md3.revision` 两个 AppStorage 键，删掉会退回「订阅不上」的老毛病。

**补充（2026-12-03 真机踩坑）**：`@Builder` 方法体内的 `this` 绑定不可靠——**不要在里面调用成员方法**（`this.toggleTheme()` 实测解析成 `undefined`，点击即抛 `TypeError` 把进程带崩），也不要写 `this.field = …`。要改状态就把动作内联成模块级调用（`AppTheme.setMode` / `AppStorage.setOrCreate`），或把回调作为参数传进 `@Builder`；成员字段只读可以照常用。

## 9 编译验证与剩余风险（DevEco SDK 26.0.0 实测）

实测命令（宿主工程按 HAR 接入后：`oh-package.json5` 加 `"@arkui-kit/md3": "file:../../out/har/md3.har"`、两侧开 `useNormalizedOHMUrl`，页面 `import { AppTheme, KitButton } from '@arkui-kit/md3'`；**不自建 `components/` 目录、不拷 `theme/`**。新增组件放进 kit 模块 `packages/md3/kit/src/main/ets/{atoms,molecules,organisms}/`，并在 `packages/md3/kit/Index.ets` 具名导出）：

```bash
hvigorw --mode module -p product=default -p buildMode=debug assembleHap --no-daemon
```

**发布 / 真机回归要用 release 的 HAR**：参数是 `-p buildMode=release`（省略时官方缺省对 HAR 就是 debug），仓内走 `BUILD_MODE=release bash scripts/build.sh`（只作用于 kit HAR；demo HAP 仍 debug）。包声明口径——`main` 必选但指源码入口、`types` 由 hvigor 写进包内清单、官方字段表没有 `files`、裁剪走 `buildOption.packingOptions.asset`——见 `docs/ci.md` §5 与 `packages/md3/kit/oh-package.json5` 的注释。

结果：`BUILD SUCCESSFUL`、`ArkTS:ERROR` 0 条、`ArkTS:WARN` 1 条（来自骨架自带 `EntryAbility.ets`，与模板无关）。修复前基线为 `COMPILE RESULT:FAIL {ERROR:13 WARN:9}`；编译器只在失败时打印 `COMPILE RESULT` 汇总行，成功时以 `BUILD SUCCESSFUL` + 0 条 `ArkTS:ERROR` 为准。

| 风险 | 位置 | 说明与规避 |
|---|---|---|
| `@StorageProp` 订阅键是字面量 | 六个组件 | 装饰器只接受字符串字面量，键 `'md3.revision'` 在组件里重复出现；改键要同时改 `AppTheme.revisionKey` 与全部组件 |
| 自定义组件上挂 `.onTouch/.onClick` 的状态写法 | Button/Card/ListItem | 用「根容器承接触摸 + `getUIContext().animateTo` 改 `@State`」而非 `stateStyles`，避免不同 API 版本对自定义组件 `stateStyles` 支持差异（已实测通过） |
| ~~三元表达式里的对象字面量~~（已实测通过） | Button/Card/TopBar | SDK 26 下 `.border(cond ? {width,color} : {width,color})` 按 `BorderOptions` 上下文推断通过，无需拆写 |
| ~~`.shadow()` 传自定义接口对象~~（已实测通过） | Card/TopBar | 按字段展开 `{radius,color,offsetY}` 后由 `ShadowOptions` 上下文推断，SDK 26 编译通过 |
| ~~`@Builder` 内调用成员方法~~（已修复，真机验证） | demo/Loading | `this.toggleTheme()` 在 @Builder 里解析成 undefined → 点击 Dark 抛 TypeError；改为内联模块级调用，`Loading` 的 `this.rowWidth(index)` 改成字段数组下标 |
| 主题切换后颜色不刷新 | 全部组件 + demo | 静态 `AppTheme.color` 不产生重建依赖；必须经 `this.colors()` 读 `@StorageProp` 版本号，@Builder 内改为参数传入或子组件承载（已真机验证：切 Dark 后页面变 #141218） |
| prop 名与 ArkUI 内置属性同名 | 全部组件 | `enabled` 会被识别为 `(value:boolean)=>CommonAttribute`、`onClick` 与 `CustomComponent` 内置事件同名，实测直接编译失败；组件 prop 必须避开内置属性名（已改 `isEnabled` / `onItemTap`；#14 又踩到 `position`→`placement`、`minWidth`→`minMenuWidth`，私有方法 `outline()` 同样与内置 `.outline()` 撞名，改 `chipOutline()`） |
| `animateTo` 的 `playMode` / `iterations` | Loading | API 12 均支持；若目标工程最低 API < 11，需退化为单次动画 |
| `strokeDashArray` 数值数组 | Loading | `Circle` 形状属性；若某版本不支持，改为两个 `Path` 或纯 `LoadingProgress` |
| `ConfigurationConstant` 与 `getConfigurationSync` | README 片段（宿主侧） | 需要 API 12；低版本用 `resourceManager.getConfiguration()`（异步）替代 |
| 文本字形 `←` / `›` | TopBar/ListItem | 为避免系统资源名跨版本差异，先用文本字形；生产建议换 `SymbolGlyph($r('sys.symbol.*'))`，换的时候只改这两个文件 |

本地验证口径：本目录是只读模板包，不含构建脚本；按 §2 以 HAR 依赖（`"@arkui-kit/md3": "file:../../out/har/md3.har"`）接入真实工程后跑 `hvigor assembleHap`（或 `apk2hap lint-arkts`）才算编译验证。

## 10 系统材质与光感（HarmonyOS 7 / API 26）

**材质是全局能力，与风格无关**：`md3` 与 `harmony-next` 下都能开，风格只决定底色 / 圆角 / 字阶（裁决见 `docs/decisions/0005-immersive-material-is-global.md`）。
**组件不提供 `material` prop**（0.8.0 破坏性变更，裁决见 `docs/decisions/0006-material-auto-at-effective-positions.md`）：
材质在官方生效位按组件内固定角色**自动生效**，调用方不传材质参数。
`packages/md3/kit/src/main/ets/theme/AppMaterial.ets` 把 `@ohos.arkui.uiMaterial`（起始 26.0.0，Stage 模型）包成**全局策略 + 解析器**：

```ts
AppMaterial.setEnabled(on) / isEnabled(): boolean         // 应用级总开关，默认开；宿主可整体关掉
AppMaterial.supported(): boolean                          // 设备是否支持（false 时挂材质无效果）
AppMaterial.level(): uiMaterial.MaterialLevel             // EXQUISITE(0) / GENTLE(1) / SMOOTH(2)
AppMaterial.state(): uiMaterial.MaterialState             // 系统开关读数：DEFAULT / ENABLE / DISABLE
AppMaterial.allows(role): boolean                         // 唯一生效判定 = 开 && 支持 && role !== None
AppMaterial.resolve(role: MaterialRole, interactive: boolean): uiMaterial.Material | undefined
// 总开关关 → uiMaterial.Material.empty（显式关掉生效位上的系统默认材质）；设备不支持 → undefined
```

用法（组件侧只用 `allows()` 判生效位，不写风格分支；**组件没有任何 material 参数**）：

```ts
import { AppMaterial } from '@arkui-kit/md3';

KitTabs({ tabs: this.tabs, activeIndex: this.tabIndex });       // 自动 Thin → barFloatingStyle.systemMaterial
KitBottomSheet({ visible: this.sheetOpen, title: '操作' });      // 自动 Thick → SheetOptions.systemMaterial
KitDialog({ visible: this.dialogOpen, title: '删除这条记录？' }); // 自动 UltraThick → CustomDialogControllerOptions.systemMaterial
AppMaterial.setEnabled(false);                                  // 总关：三处都回落 token 外观
Text('state=' + AppMaterial.state() + ' level=' + AppMaterial.level())
```

生效位（官方口径，取证见 `docs/facts/harmony-immersive-constraints.md`）：

| 官方生效位 | 本仓组件 | 固定角色 | 材质挂在 |
|---|---|---|---|
| 横向 Tabs 底部 TabBar（`BarPosition.End` + `barOverlap(true)` + `vertical(false)` 三条件同时满足） | `KitTabs` | `Thin` | `barFloatingStyle.systemMaterial` |
| 半模态转场 | `KitBottomSheet` | `Thick` | `SheetOptions.systemMaterial` |
| 半模态转场（侧边 `SheetType.SIDE`，仅模态档） | `KitDrawer` / `KitSideSheet` | `Thick` | `SheetOptions.systemMaterial` |
| 弹窗类（CustomDialog） | `KitDialog` | `UltraThick` | `CustomDialogControllerOptions.systemMaterial` |
| Slider / Toggle / Select | `KitSlider` / `KitSwitch` / 系统 `Select` | 系统决定 | 应用级开启后系统自动出材质，组件侧无 prop |
| Navigation / NavDestination 标题栏 | —（`KitTopBar` 是正文自绘栏） | — | 不提供 prop |

**总关**：`AppMaterial.setEnabled(false)` → `resolve()` 返回 `uiMaterial.Material.empty`；`KitTabs` 例外（`barFloatingStyle.systemMaterial`
收不了 `Material.empty`），改为不设 `barFloatingStyle`。
**没有任何组件提供 `material` prop**：`KitTopBar` / `KitCard` / `KitListItem` 与第 4 个空态分子（0.17.0 已移除）的 no-op prop 已随 0.8.0 删除
——存在却 no-op 的假 prop 比没有更糟（`docs/decisions/0003-immersive-material-support-matrix.md`）。

### 10.1 角色映射（`MaterialRole` → `uiMaterial.ImmersiveStyle`）

| `MaterialRole` | ImmersiveStyle | 典型用途 |
|---|---|---|
| `UltraThin = 1` | `ULTRA_THIN` | 悬浮按钮、轻量提示 |
| `Thin = 2` | `THIN` | 覆盖层、菜单 |
| `Regular = 3` | `REGULAR` | 常规内容区、页签背板、弹窗 |
| `Thick = 4` | `THICK` | 需要强调层次的浮层 |
| `UltraThick = 5` | `ULTRA_THICK` | 强遮挡背景的浮层 |
| `None = 0` | `uiMaterial.Material.empty` | 显式关闭材质（总关时 `resolve()` 返回它） |

档位语义取自官方 `arkts-apis-uimaterial` 的 `ImmersiveStyle` 与 `arkts-immersive-light-sense-constraints` 的选档建议；
`material.lightEffect.color` = `#66FFFFFF`：interactive 材质的光感反馈色（作为 `ImmersiveOptions.lightEffect.color` 传入）。

### 10.2 降级规则

- `AppMaterial.supported() === false`：`resolve()` 返回 `undefined`，组件**不挂材质**，继续用 token 背景/描边/阴影（组件里 `materialOn()` 就是这个判据）。
- `AppMaterial.setEnabled(false)`（总关）：`resolve()` 返回 `uiMaterial.Material.empty`——不是「不设」，因为 DEFAULT / ENABLE 下
  `bindSheet` 与弹窗**默认就出材质**，只有显式 `empty` 才关得掉；`KitTabs` 例外，走「不设 `barFloatingStyle`」。
- 设备算力档位由系统决定：高/中算力（EXQUISITE/GENTLE）走 `materialFilter + shadow`；低算力（SMOOTH）改走 `backgroundColor / borderColor / borderWidth / shadow`。两种档位都不要**同时**硬设 `backgroundColor` 与 `systemMaterial`，组件已按 `materialOn()` 分支：材质生效 → 背景透明且不画 token 描边；未生效 → 原 token 外观。
- `colorInvert` 恒为 `false`：它只对 `$r('sys.color.*')` 这类特殊资源生效，我们的 token 是字面色（`#RRGGBB`），开了既无效果又会误导，所以固定关闭。
- 材质只在组件层级生效；Button / Loading 不加材质（按钮材质会干扰按压态与 loading 反馈）。
- 性能：`resolve()` 按 `(role, interactive)` 缓存 `Material` 实例，`supported()` / `level()` 同样缓存，禁止在 `build()` 里 `new uiMaterial.ImmersiveMaterial(...)`。

### 10.3 材质上的文字必须测对比度

材质会把背后内容模糊后透上来，文字对比度不再由 token 保证，**必须实测**，不能靠肉眼「看着更清楚」：

1. 真机截图后用取色工具取两个像素：文字笔画实心处、紧邻的背景（不要取到阴影/圆角抗锯齿）。
2. 按 WCAG 相对亮度算对比度：`L = 0.2126R + 0.7152G + 0.0722B`（RGB 先做 sRGB 线性化：`c ≤ 0.03928 ? c/12.92 : ((c+0.055)/1.055)^2.4`），`ratio = (L_亮 + 0.05) / (L_暗 + 0.05)`。
3. 门槛：正文 ≥ 4.5:1，大字号（≥ 18.66px 粗体或 ≥ 24px）≥ 3:1。
4. 达不到时按顺序试：先换更厚的材质档（THIN → REGULAR → THICK）、再用 `ImmersiveOptions.materialColor` 赋一个**带 alpha** 的颜色（纯不透明色会盖住滤镜，失去材质意义），最后才考虑改渐变/背景；**不要给文字加描边**糊弄。

取值口径：在**真正出材质的生效位**（Tabs 底栏 / 半模态 / 弹窗）截图，浅色、深色各取一次；本仓不写死实测数值——按上式现算，不达标项按上面的顺序调整后再测。

### 10.4 demo 对照

沉浸光感**不单设演示页**（#41 已删除独立 Material 页）：开关与 `state` / `level` / `supported` / `isEnabled` 四个真值都在页头齿轮面板的
「⑤ 沉浸光感（全局）」区块（`demo/entry/src/main/ets/shared/DemoPageHeader.ets`，落到 `AppMaterial.setEnabled()` 与 `demo.systemMaterial`），
生效位分散在既有分页里：Organisms 页的 `KitTabs` 底栏 / `KitBottomSheet` / `KitDialog`，Atoms 页的 `KitSlider` / `KitSwitch` / `Select`。
面板只给一行**静态**生效位清单（Tabs 底栏 / 半模态 / 弹窗 / Slider·Toggle·Select）——库不暴露「哪个组件已生效」，动态列表只能造假。
风格切到 `harmony-next` 后同样能开——这就是「材质与风格正交」的证据。设备不支持时看到的是降级后的 token 外观。

复现方式（HAR 依赖，**拷贝源码的旧做法已废弃**）：宿主 `oh-package.json5` 加 `"@arkui-kit/md3": "file:../../out/har/md3.har"`（发布后改 `"0.1.0"`），宿主与 kit 两侧构建配置都开 `useNormalizedOHMUrl: true`；页面按 `import { AppTheme, KitButton } from '@arkui-kit/md3';` 引入，不再把 `theme/`、`atoms/`、`molecules/`、`organisms/` 拷到 `entry/src/main/ets/`；`demo/entry/src/main/ets/pages/Home.ets` 等分页文件按 `main_pages.json` 的 `pages/*` 归档（`@Entry` 保留）。配置 `compileSdkVersion` 26.0.0 后执行上面的命令；预期 `BUILD SUCCESSFUL` 且 `ArkTS:ERROR` 为 0。

注意：`HVIGOR_USER_HOME` 要指到工作区内（如 `$PWD/.hvigor-home`），`JAVA_HOME` 用 JDK 17；`/usr/bin/hvigorw` 会联网自举 pnpm，离线环境不要用。

## 12 鸿蒙系统能力示例（HARMONY 节）

demo 页第 4 节 HARMONY 展示 8 项系统能力（SymbolGlyph、bindSheet、bindContentCover、bindMenu、Navigation+NavDestination、SegmentButtonV2、Refresh、LazyForEach），源码随 demo 分页提供（原独立 HarmonyShowcase 页已删除，能力分散在 `demo/entry/src/main/ets/pages/` 的各分页里）。
它们**不属于**原子/分子/有机体三层，也不参与依赖方向守卫；能力清单与「何时用系统、何时用自研」的取舍见 [HARMONY.md](./HARMONY.md)。

---

## 项目来源

本仓库由 `apk2hap-cli` 的设计资产拆分而来（2026-12-04），用 `git subtree split` 导出，保留了设计文件的提交历史。

- 导出源分支：`apk2hap-cli` 的 `feat/arkui-kit-md3`（当时以 `templates/` 下的宿主前缀导出；迁入本仓后该宿主目录已删除，kit 真源落在 `packages/md3/kit/`）
- 已迁入：`tokens/`、`theme/`、`atoms/`、`molecules/`、`organisms/`、`demo/`、`README.md`、`ATOMIC.md`、`HARMONY.md`（历史记录，现行接入见 §2 HAR 依赖）
- 另迁入规格文档：`docs/arkui-kit-spec.md`（原 `apk2hap-cli` 的 `skills/apk2hap/references/arkui-kit-spec.md`）

### 待处理

- 原文档指向 CLI 仓的引用（如 `../../../rules/ui-component-contracts.md`、`../../../src/device/ui-check.ts`）在新仓不再有效，需改成本仓路径或移除。
- 原子分层守卫测试原在 CLI 的 `tests/arkui-kit-layers.test.ts`，需在本仓重建（本仓尚无测试脚手架）。
