# CI 与门禁

> 一句话：CI 只跑「不装 DevEco 也能判定」的五道轻门禁；**编译、真机渲染、材质与动效观感一律不在 CI 里**。

## 1. 这套 CI 是什么

- 触发：`push` 与 `pull_request`；同一分支连推时取消上一轮（`concurrency.cancel-in-progress`）。
- 运行环境：`ubuntu-latest` + Node 20（`actions/setup-node@v4`），`permissions: contents: read`（只读，不改仓、不发评论）。
- 形状：一个 job `light-gates (no build)`，五个独立 step；后面的 step 用 `if: ${{ !cancelled() }}` 而不是被前一个红短路，**一轮就能看到全部红点**。
- 耗时：本地五道全跑约 189 ms（含 node 启动），CI 上主要成本是 checkout + setup-node，目标 < 2 分钟，job 超时上限 5 分钟。
- 定义文件：`.github/workflows/ci.yml`。

| # | 门禁 | 命令 | 挡什么 | 红了怎么修 |
|---|---|---|---|---|
| 1 | 按风格索引逐条校验 token hash | `node scripts/check-kit-tokens.mjs --json` | 改了 token 数值却没 bump 版本、没更新 hash；新风格没登记进 `kit/src/main/ets/tokens/styles.index.json` 的静默分叉 | bump `kit/oh-package.json5` 的 version → 写 CHANGELOG → 确认后更新 `tokens.hash` |
| 2 | 导入边界 | `node scripts/check-kit-imports.mjs --json` | kit 包内 import 越出模块根；消费方相对路径引 kit 源码；`@arkui-kit/md3/atoms/...` 深路径 | 改成 `from '@arkui-kit/md3'`，或把引用点收进 kit 内部 |
| 3 | 层级依赖方向 | `node scripts/check-layer-deps.mjs --json` | 向上依赖（theme→atoms、atoms→molecules/organisms 等）、kit 引 demo、demo 绕过 `@arkui-kit/md3` 摸源码、`export *` | 把 import 换成同层或向下的目标；demo 一律 `from '@arkui-kit/md3'` |
| 4 | JSON / JSON5 可解析 | `node .github/scripts/check-json-validity.mjs --json` | 资源 JSON、`build-profile.json5`、`main_pages.json` 等写坏（多一个尾逗号、少一个括号） | 报错行有 `文件:行:列`，照行修 |
| 5 | 文档路径存在 | `node .github/scripts/check-doc-paths.mjs --json` | README / docs / ATOMIC 里反引号写的仓内路径指向已不存在的文件（文档漂移） | 改文档里的路径，**不放宽门禁** |

## 2. 能挡住什么

- **token 数值分叉**：token 真源与包版本、hash、CHANGELOG 三者不同步。
- **包边界腐蚀**：kit 内越界 import、消费方绕开 `@arkui-kit/md3` 直接摸源码或走深路径 —— 这类问题一旦合进来，HAR 接线就悄悄分叉了。
- **层级方向腐蚀**：theme 反向引 atoms、atoms 引 molecules/organisms（向上依赖），或 kit 反引 demo —— 分层一旦破口，组件复用顺序与包边界会一起烂。
- **配置语法错**：任何 `*.json` / `*.json5` 解析失败。它挡的是语法，不是语义。
- **文档路径漂移**：文档说「源文件在 X」，X 已经改名 / 挪目录。

## 3. 挡不住什么（重要）

- **ArkTS / TS 编译错误**：runner 上没有 DevEco SDK 与 hvigor，CI 不构建，`ArkTS:ERROR` 一个也发现不了。
- **HAR / HAP 产物**：不打包、不签名、不校验产物结构与体积。
- **真机与模拟器渲染**：布局溢出、沉浸式、折叠屏适配、系统字体 200% 下截断 —— 都要设备。
- **材质与动效观感**：blur / elevation 实际投影、三档 MATERIAL 的视觉差、动效曲线手感。
- **token 数值本身是否正确**：门禁 1 只校验「当前数值 == 记录的 sha256」，不校验它等不等于 MD3 官方 spec；数值对不对靠 spec 对拍与真机看。
- **配置语义**：`module.json5` / `main_pages.json` 能解析 ≠ 页面注册正确、权限声明合法。
- **无障碍与性能**：contrast、TalkBack 朗读、帧率与首帧 —— 需设备实测。

结论：**CI 绿只代表「形态没烂」，不代表「能跑、好看、对」**。构建与观感仍然必须本地 `scripts/build.sh` + 真机/模拟器过一遍（PR 模板里是硬勾选项）。

## 4. 本地等价运行（推之前先自己跑一遍）

```bash
node scripts/check-kit-tokens.mjs --json
node scripts/check-kit-imports.mjs --json
node scripts/check-layer-deps.mjs --json
node .github/scripts/check-json-validity.mjs --json
node .github/scripts/check-doc-paths.mjs --json
```

五条都 exit 0 才推。加 `--json` 是为了让失败项是结构化字段（`failed[]` 里带 `file` / `line`），方便贴进 issue。

## 5. 门禁 4 / 5 的口径与边界

**门禁 4（JSON / JSON5）**：零依赖实现，避免 CI 装包。

- `*.json`：严格 `JSON.parse`。
- `*.json5`：**近似校验** —— 先去掉 `//` 行注释与块注释（字符串内部的不算注释），再去掉对象/数组尾逗号，然后 `JSON.parse`。
- 不支持 JSON5 的单引号字符串、无引号键名、十六进制数、`+Infinity/-NaN`、多行续行；仓内 json5 目前没用到这些写法，一旦用上本条门禁会红 —— 正确做法是把写法收敛回严格 JSON 子集，而不是放宽门禁。
- 扫描跳过 `node_modules`、`build`、`oh_modules`、`.hvigor`、`out`（产物目录的 json 不参与判定）。

**门禁 5（文档路径）**：

- 只扫 `README.md`、`ATOMIC.md`、`docs/*.md`；只看**围栏代码块之外**的行内代码（代码块里的路径不算声明）。
- 只认以仓库根目录真实条目开头的相对路径（如 `kit/`、`demo/`、`scripts/`、`docs/`、`.github/`）；`pages/Home`、`rules/xxx.md` 这类别仓或组件约定名直接跳过，不误报。
- 含空白、`<`、`>`、`@`、`*`、花括号、圆括号、引号、竖线等明显非路径字符的一律跳过；URL 跳过；`..` 开头的越界路径跳过。
- 路径末尾的 `:行` / `:行-行` 锚点先剥掉再判存在性。

## 6. 当前状态（2026-12-04 实测）

- 门禁 1：PASS（token hash 与 `tokens.hash` 一致）。
- 门禁 2：PASS（kit / demo 导入无越界，实测 35 个文件）。
- 门禁 3：PASS（层级单向 tokens < theme < atoms < molecules < organisms，0 向上依赖、0 `export *`）。
- 门禁 4：PASS（仓内所有 `*.json` / `*.json5` 全部可解析）。
- 门禁 5：PASS（文档里的仓内相对路径全部存在）。
- 变异自测（本卡实测）：atoms 加一行 `../organisms/Card`、theme 加一行 `../atoms/Text`，门禁均 rc=1 并点名 `文件:行`；还原后 rc=0。

## 7. 升级路径：接 self-hosted runner 做真构建

GitHub-hosted runner 上装 DevEco SDK 不现实（体积大、许可与网络受限、每次运行重建环境）。需要「CI 真的能构建」时按下面顺序升级：

1. 在一台内网机器（Linux x86_64，装好 DevEco Studio / Command Line Tools + hvigor + JDK 17）注册 self-hosted runner，标签如 `self-hosted, harmonyos, sdk-26`。
2. 新增 job（例如 `build`），`runs-on: [self-hosted, harmonyos, sdk-26]`，步骤：`scripts/build.sh`，并 grep 构建日志里的 `ArkTS:ERROR` 判 0。
3. 门禁分档：`pull_request` 只跑 `light-gates` + 构建 + lint-arkts；`push` 到 main 追加完整用例与 HAR 打包。
4. 缓存：把 `~/.hvigor` 与各模块的 `oh_modules` 做成持久目录（self-hosted runner 天然保留），避免每次重新拉依赖。
5. 串行化：构建机会被并发抢占，给 build job 加 `concurrency` 或 runner 侧锁，避免同时跑 hvigor。
6. 分支保护把新 job 加进必需检查；旧的五道轻门禁继续保留（便宜、快、失败定位准）。

真机构建之外还想跑视觉回归，就再往上一档：把 `apk2hap ui-check` 之类的截图比对挂到 self-hosted runner 上（需设备或模拟器 + 固定分辨率）。那一步才真正覆盖「材质 / 动效观感」，GitHub-hosted runner 永远做不到。

## 8. 分支保护建议（仓库设置，不由本文件生效）

- main 保护：禁止直推，必须走 PR。
- 必需状态检查：`ci / light-gates (no build)`；接入 self-hosted 后追加 build job 的检查名。
- 合并方式统一 squash，PR 头提交名按 conventional commit 写。

## 9. issue / PR / 标签

- `.github/ISSUE_TEMPLATE/bug_report.yml`：现象 / 复现步骤 / **影响风格、色板还是组件** / 是否已跑 `scripts/build.sh` / 复现环境 / 工具链版本。
- `.github/ISSUE_TEMPLATE/feature_request.yml`：动机 / 期望形态与接口 / 影响范围 / 是否与 MD3 官方规格对齐 / 是否已跑 build.sh。
- `.github/ISSUE_TEMPLATE/config.yml`：关闭空白 issue，引导先读本文件与 spec。
- `.github/pull_request_template.md`：token 三件套（bump version + `tokens.hash` + CHANGELOG）、只从 `@arkui-kit/md3` 导入、文档路径同步、已跑 build.sh、视觉截图、JSON 可解析。
- `.github/labels.yml`：标签表（数据文件，当前没有自动同步 workflow）。首次初始化标签时手动跑一次：

```bash
gh label create "style/md3"          --color 6750A4 --description "MD3 风格与视觉口径" --force
gh label create "area/tokens"        --color 1E88E5 --description "tokens 真源与 hash" --force
gh label create "area/theme"         --color 7B1FA2 --description "AppTheme / 色板 / 动效时长" --force
gh label create "area/components"    --color 2E7D32 --description "atoms / molecules / organisms" --force
gh label create "area/demo"          --color EF6C00 --description "demo 演示页" --force
gh label create "area/docs"          --color 00838F --description "README / ATOMIC / docs" --force
gh label create "area/ci"            --color 455A64 --description "workflow / 门禁脚本 / 模板" --force
gh label create "breaking"           --color B00020 --description "破坏性变更" --force
gh label create "needs-device-test"  --color FBC02D --description "必须真机或模拟器实测" --force
```
