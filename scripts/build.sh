#!/usr/bin/env bash
# build.sh —— 唯一构建入口：门禁 → kit 出 HAR → 包元数据×HAR 产物对账 → demo（消费 HAR）出 HAP。
#
# 产物：out/har/*.har、out/demo/*-unsigned.hap（签名装机走 scripts/sign-and-install.sh）。
# demo 是独立 HAP 工程（demo/，布局 P2a / #165）：它经预构建 HAR 消费 demo/entry/oh-package.json5 的
# "file:../../out/har/md3.har"，构建入口是 demo/build.sh（本脚本 4/5 段委托它）。
set -euo pipefail
REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SDK_HOME="${OHOS_BASE_SDK_HOME:-/opt/deveco-sdk/openharmony-sdk}"
HVIGOR_HOME="${HVIGOR_HOME:-/opt/deveco-sdk/cmdline-tools/hvigor}"
OHPM_HOME="${OHPM_HOME:-/opt/deveco-sdk/cmdline-tools/ohpm}"
NODE_HOME="${NODE_HOME:-/usr/bin}"

# 构建模式（#80）：官方参数是 -p buildMode={debug|release}，且**缺省构建 HAR 就是 debug**
# （hvigorw 文档「编译构建」扩展参数），所以本演练默认 debug；真发布必须显式 release：
#     BUILD_MODE=release bash scripts/build.sh
# 只作用于 kit HAR（发布物）；demo HAP 是本地演示宿主、不发布，仍按缺省 debug 构建。
BUILD_MODE="${BUILD_MODE:-debug}"
case "$BUILD_MODE" in
  debug | release) ;;
  *)
    echo "BUILD_MODE 只接受 debug|release，实际 '${BUILD_MODE}'" >&2
    exit 2
    ;;
esac

# 门禁 2/3/14 把 demo 消费方钉在 @arkui-kit/md3（第 2/3 道只许 from '@arkui-kit/md3'，第 14 道读 demo
# lock 里的 md3 条目），所以整链门禁只在 md3 落地态判：用 select-style 切到 harmony 验完必须切回再跑门禁
# （#168，口径见 docs/ci.md 的「切风格模板」一节）。这里只做一句前置，不碰任何门禁判据。
# 落地模板 = demo/templates.json 的 installed 集合（与 select-style 的 detectedTemplate 同一判据）：
# {md3} → md3；{harmony} → harmony；{md3,harmony} → dual（双包装配，W3 #192）。
LANDED_TEMPLATE="$(node -e '
const fs = require("fs");
let installed = null;
try {
  const parsed = JSON.parse(fs.readFileSync(process.argv[1], "utf8"));
  installed = Array.isArray(parsed.installed) ? parsed.installed : null;
} catch (err) {
  installed = null;
}
const key = installed === null ? "" : installed.slice().sort().join(",");
const table = { md3: "md3", harmony: "harmony", "harmony,md3": "dual" };
process.stdout.write(table[key] === undefined ? "unknown" : table[key]);
' "$REPO_ROOT/demo/templates.json")"
if [ "$LANDED_TEMPLATE" = harmony ]; then
  echo "FAIL demo 当前落地的是**纯鸿蒙模板**（demo/templates.json 的 installed=[harmony]）：" >&2
  echo "     第 2/3 道要求 demo 消费方在册的是 @arkui-kit/md3（第 14 道读 demo lock 的 md3 条目），" >&2
  echo "     纯鸿蒙档下这两道按现有判据必红；切回含 md3 的一档再跑门禁——" >&2
  echo "     node scripts/select-style.mjs --template md3 \&\& bash demo/build.sh（或 --template dual）" >&2
  exit 2
fi

# 段号（1/5 … 5/5）是「构建阶段」，不是门禁编号：本段跑**第 1–15 道与第 17 道静态门禁**（共 16 道，
# 顺序与 .github/workflows/ci.yml 的 light-gates 逐项一致），第 16 道要构建产物、在 3/5 段跑。
# 本段最后一行是集合一致性校验（#104）：本地静态集合必须 == CI 集合，见 docs/ci.md §1.1。
echo '== 1/5 静态门禁（第 1–15 道 + 第 17 道，共 16 道：纯 node、离线，先于构建）=='
# token 数值源门禁（第 1 道）：shared/tokens.hash / 版本 / CHANGELOG 三处必须同步。
node "$REPO_ROOT/scripts/check-kit-tokens.mjs"
# 导入边界门禁（第 2 道）：kit 内不得越出模块根，消费方不得相对路径摸源码或走深路径。
node "$REPO_ROOT/scripts/check-kit-imports.mjs"
# 层级依赖门禁（第 3 道）：tokens < theme < atoms < molecules < organisms，禁向上依赖 / kit→demo / demo 绕桶 / export *。
node "$REPO_ROOT/scripts/check-layer-deps.mjs"
# JSON / JSON5 可解析门禁（第 4 道）：仓内所有 *.json / *.json5 必须能解析（json5 为近似校验：
# 去注释 + 去尾逗号）。此前本地漏跑（#104），于是「build 绿 ≠ CI 绿」。
node "$REPO_ROOT/.github/scripts/check-json-validity.mjs"
node "$REPO_ROOT/.github/scripts/check-doc-paths.mjs"
# 文档路径门禁（第 5 道）：README / ATOMIC / docs 下全部 .md 里反引号包裹的仓内相对路径必须真实存在。
# #102 就是在本地漏了这一道、推到 CI 才红，白红一轮——补齐它是 #104 的重点。
# 色板生成块漂移门禁（第 6 道）：tokens.schemes ↔ AppTheme 生成块必须一致（不联网，只比对文本）。
node "$REPO_ROOT/scripts/gen-schemes.mjs" --check
# 载体策略表 → ArkTS 生成物漂移检查（ADR 0012 / S3）：shared/theme 的 carriers.<style>.json 与
# token 数值 JSON 必须与 packages/kit 的 CarrierTokens.ets 一致。生成器不是门禁脚本（不占 17 道编号），
# 调用点在 2/5b 段（packages/kit/build.sh 内部），PASS 计数同样落在本脚本的构建输出里。
# 为什么不在这里直接 node 调用：check-gate-parity 比对 scripts/build.sh 与 ci.yml 的 node 脚本集合，
# 只在 build.sh 加一行会把它判红；经 kit 的构建入口触发则不改两侧集合。
# 事实页上游版本门禁：docs/facts/md3-upstream-*.md 的 upstream: 必须等于 token 的 upstreamVersion。
node "$REPO_ROOT/scripts/check-facts-version.mjs"
# PR 卫生门禁：分支名 + conventional commit；有 GITHUB_* 上下文时再加 PR body 的 issue 关联。
node "$REPO_ROOT/scripts/check-pr-hygiene.mjs"
# 布局稳定性门禁：禁「尺寸链缺宽/高的 Stack 里直接放 100% 子节点」——#33 按压撑开按钮的回归面。
node "$REPO_ROOT/scripts/check-layout-stability.mjs"
# 组件纯度门禁（第 10 道）：组件目录命中风格 id / style() / styleId / curves. / fontFamily( / ImmersiveStyle. / uiMaterial / overlayMode 即 FAIL。
node "$REPO_ROOT/scripts/check-component-purity.mjs"
# 语义色对比度门禁（第 11 道）：两套风格 × 明暗的语义色对按 WCAG 2.x 算对比度（正文 ≥4.5 / 大字与图形 ≥3.0）；
# harmony-next 官方色的已知缺口走 scripts/a11y-contrast-baseline.json 棘轮（只许缩小），新增不达标即 FAIL。
node "$REPO_ROOT/scripts/check-a11y-contrast.mjs"
# 公开 API 文档漂移门禁（第 12 道）：docs/api/ 必须与组件源码一致——每页 props / slot / 事件三张表 + 最小示例；
# 源码改了没重跑 scripts/gen-api-docs.mjs、文档被手改、或源码声明数 != 文档表行数，即 FAIL 并指出文件与缺失项。
node "$REPO_ROOT/scripts/gen-api-docs.mjs" --check
# a11y 触控热区门禁（第 13 道）：可点元素（链上有 onClick/onTouch/onChange/onSubmit 的元素）的源码声明尺寸必须 >= 48vp，
# 必须自带 accessibilityText / accessibilityDescription，且必须键盘可达（#89：链上 .focusable(...) 或 .onKeyEvent(...)，
# 否则记 kind: 'keyboard' 缺口）；已知缺口走 scripts/a11y-touch-baseline.json 棘轮（只许缩小，stale 转红）。
node "$REPO_ROOT/scripts/check-a11y-touch.mjs"
# 发布治理门禁（第 14 道）：shared/version.json 是单一真源——version 与 packages 两包版本必须全等（锁步）；
# 两包各版本源（HAR_VERSION / oh-package.version / 两个 demo lock / CHANGELOG 顶部锚 / docs/api 标注）必须等于登记值；
# semver 单调不降；源码 @deprecated 条数 == DEPRECATIONS.md 登记行数。过期废弃项默认只 warn，--strict 转 FAIL。
node "$REPO_ROOT/scripts/check-release.mjs"
# 变体映射表门禁（第 15 道）：docs/variants.md 的组件行必须与 atoms/molecules/organisms 的 export struct 枚举完全一致
# （多一行 / 少一行 / 改名都红），且「MD3 对应 / harmony-next 差异 / 限制或只能人测项」三列非空。
# 同笔的 spec 段（#88）把 docs/arkui-kit-spec.md §4 的 props / 事件两行与 docs/api（源码投影）对账，
# 未落地的组件或字段必须在 §0.1 登记 planned + issue。
node "$REPO_ROOT/scripts/check-variant-map.mjs"
# 接口契约门禁（第 17 道）：shared/contract/index.contract.json 是人工维护的单一源，判它与两包事实是否还一致——
# packages.<pkg>.exported == 两包 Index.ets 具名导出集；packages.harmony.notProvided 确实不在 harmony 导出集；
# docs/api 与 docs/api-harmony 的组件页 == 契约组件集。三方任何一侧多/少名字都点名（#155）。
node "$REPO_ROOT/scripts/check-contract.mjs"
# 集合一致性校验（#104；不编号、不算一道门禁）：解析本脚本与 .github/workflows/ci.yml 调用的门禁脚本清单，
# 两边集合必须相等——谁加门禁只加一边就红并点名缺哪道。第 16 道与本校验自身走白名单豁免（见 docs/ci.md §1.1）。
node "$REPO_ROOT/scripts/check-gate-parity.mjs"

# cmdline hvigorw 首次给新工程建 project_caches 缓存时会 ENOENT；直连 hvigor.js + NODE_PATH 可绕开。
mkdir -p "$REPO_ROOT/node_modules/@ohos"
ln -sfn "$HVIGOR_HOME/hvigor" "$REPO_ROOT/node_modules/@ohos/hvigor"
ln -sfn "$HVIGOR_HOME/hvigor-ohos-plugin" "$REPO_ROOT/node_modules/@ohos/hvigor-ohos-plugin"

run_hvigor() {
  ( cd "$REPO_ROOT/packages/md3" && OHOS_BASE_SDK_HOME="$SDK_HOME" NODE_HOME="$NODE_HOME" NODE_PATH="$REPO_ROOT/node_modules" \
      node "$HVIGOR_HOME/hvigor/bin/hvigor.js" --no-daemon "$@" )
}

# 伞工程（仓根 build-profile.json5）构建：**所有模块必须解析到同一份 hvigor-ohos-plugin**，否则
# 00308018 e.getModule is not a function（仓根 build-profile.json5 头部注释有完整取证）。
# 各子工程 build.sh 会在自己 node_modules/@ohos 下建软链；与仓根那份指向不同物理副本时 instanceof 判定失效，
# 故动伞工程前先清掉模块级软链（它们是生成物，各自 build.sh 会按需重建），让 node 统一向上解析到仓根那份。
DEVECO_SDK_ROOT="${DEVECO_SDK_HOME:-$REPO_ROOT/packages/harmony/out/sdkroot}"
# 伞工程要的是 **DevEco Studio 自带**那份 hvigor，而不是 cmdline-tools 那份（两者都报 6.26.21）：
# 实测 2026-12-06 同一份仓根 build-profile.json5 / hvigorfile.ts，
#   cmdline-tools 6.26.21 → 00302013 Script Error「The root node is not yet available for build」
#   deveco-studio 6.26.21 → BUILD SUCCESSFUL（本脚本 2/5b 与 demo/build.sh 的 dual 档都用它）
# 子工程（packages/md3、packages/harmony、demo 单包档）继续用 HVIGOR_HOME 那份，行为不变。
UMBRELLA_HVIGOR_HOME="${UMBRELLA_HVIGOR_HOME:-/opt/deveco-studio/tools/hvigor}"
run_umbrella() {
  rm -rf "$REPO_ROOT/packages/md3/node_modules/@ohos" \
         "$REPO_ROOT/packages/core/node_modules/@ohos" \
         "$REPO_ROOT/packages/harmony/node_modules/@ohos" \
         "$REPO_ROOT/packages/kit/node_modules/@ohos" \
         "$REPO_ROOT/demo/node_modules/@ohos"
  mkdir -p "$REPO_ROOT/node_modules/@ohos"
  ln -sfn "$UMBRELLA_HVIGOR_HOME/hvigor" "$REPO_ROOT/node_modules/@ohos/hvigor"
  ln -sfn "$UMBRELLA_HVIGOR_HOME/hvigor-ohos-plugin" "$REPO_ROOT/node_modules/@ohos/hvigor-ohos-plugin"
  ( cd "$REPO_ROOT" && DEVECO_SDK_HOME="$DEVECO_SDK_ROOT" NODE_HOME="$NODE_HOME" NODE_PATH="$REPO_ROOT/node_modules" \
      node "$UMBRELLA_HVIGOR_HOME/hvigor/bin/hvigor.js" --no-daemon "$@" )
}

echo "== 2/5 kit → HAR（-p module=md3@default assembleHar，buildMode=${BUILD_MODE}）=="
run_hvigor --mode module -p product=default -p module=md3@default -p "buildMode=${BUILD_MODE}" assembleHar
mkdir -p "$REPO_ROOT/out/har"
cp -f "$REPO_ROOT/packages/md3/kit/build/default/outputs/default/"*.har "$REPO_ROOT/out/har/"

# 双包装配（W3 #192）额外要一份**md3 的 HarmonyOS 版** HAR：demo 的 dual 产物是 HarmonyOS 工程，
# 只能吃同 runtimeOS 编出来的 md3（OpenHarmony 版进来等于跨 runtimeOS 混编）。产物落
# out/har/md3_harmony/md3.har，与 out/har/harmony/harmony.har 并列（一份 runtime 一个子目录）。
# 只在 dual 落地态做：其余档位不需要它，多编一次白等。
if [ "$LANDED_TEMPLATE" = dual ]; then
  echo "== 2/5b 双包装配：md3 的 HarmonyOS 版 HAR（伞工程 -p product=md3_harmony）=="
  run_umbrella --mode module -p product=md3_harmony -p module=md3@default assembleHar
  mkdir -p "$REPO_ROOT/out/har/md3_harmony"
  cp -f "$REPO_ROOT/packages/md3/kit/build/md3_harmony/outputs/default/"*.har "$REPO_ROOT/out/har/md3_harmony/md3.har"
fi

# 唯一实现包（ADR 0012 / S3）：packages/kit 出自己的 HAR，产物落 packages/kit/out/har/kit.har。
# 不拷进仓根 out/har —— 第 16 道的判据是「out/har 恰好 1 个 .har」（scripts/check-package.mjs:149），
# 多一份会把它判红。本段同时跑 gen-carrier-tokens --check（kit/build.sh 内），是生成器判据的唯一计数点。
echo '== 2/5b kit（唯一实现包）→ HAR =='
bash "$REPO_ROOT/packages/kit/build.sh"
# kit 编完立刻清掉它自己的模块级 @ohos 软链：伞工程（2/5b md3_harmony、4/5 demo 的 dual 档）要求所有模块
# 解析到同一份 hvigor-ohos-plugin，kit 若留着独立副本会让后续伞工程报 00308018 e.getModule is not a function
# （docs/handover.md §7 第二条硬约束）。清掉后 kit 与其它模块一样向上解析仓根那份。
rm -rf "$REPO_ROOT/packages/kit/node_modules/@ohos"

# 统一门面（S6a / ADR 0012 决定 7）：core 依赖 kit 的 HAR，故顺序必须是 kit → core → demo。
# 注意：本段**不**把 core.har 送进第 16 道——该道判据 6 的 token 清单检查把 KIT_ROOT（md3）的
# src/main/ets/tokens/styles.index.json 当通用前提（check-package.mjs:326），对门面包是结构性误报，
# 实测会 FAIL [tokens] '源码有 ets/tokens/styles.index.json、包里没有'。是否给该道加「包种类」豁免另待裁决。
echo '== 2/5c core（统一门面）→ HAR =='
bash "$REPO_ROOT/packages/core/build.sh"
# 第 16 道对 core.har 的检查：check-package 按「包种类」取值（style / facade），facade 不要求 token 清单。
node "$REPO_ROOT/scripts/check-package.mjs" --har "$REPO_ROOT/packages/core/out/har/core.har"

# 第 16 道（唯一执行点）：包元数据 × HAR 产物对账。判定对象是上一步刚产出的 .har，只能构建之后跑；
# CI 没有构建产物，那里 step 16 显式 SKIP（口径见 docs/ci.md）。
echo '== 3/5 包元数据 × HAR 产物对账（第 16 道）=='
node "$REPO_ROOT/scripts/check-package.mjs"

echo '== 4/5 demo → HAP（独立 HAP 工程：select-style --check → ohpm install → assembleHap，见 demo/build.sh）=='
# demo 不能沿用上面的 run_hvigor（它的 cwd 是 packages/md3）：HAP 模块必须落在自己工程根内（00306052）。
bash "$REPO_ROOT/demo/build.sh"

echo '== 5/5 收拢 demo 产物（demo/out/demo → 仓根 out/demo）=='
mkdir -p "$REPO_ROOT/out/demo"
cp -f "$REPO_ROOT/demo/out/demo/"*.hap "$REPO_ROOT/out/demo/"

echo '== 产物 =='
ls -l "$REPO_ROOT/out/har" "$REPO_ROOT/out/demo"
