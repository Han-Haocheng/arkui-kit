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
if grep -q '"@arkui-kit/harmony"' "$REPO_ROOT/demo/entry/oh-package.json5" 2>/dev/null; then
  echo "FAIL demo 当前落地的是 harmony 模板（demo/entry/oh-package.json5 依赖 @arkui-kit/harmony）：" >&2
  echo "     第 2/3/14 道判据把 demo 消费方钉在 @arkui-kit/md3，切回去再跑门禁——" >&2
  echo "     node scripts/select-style.mjs --template md3 \&\& bash demo/build.sh" >&2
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

echo "== 2/5 kit → HAR（-p module=md3@default assembleHar，buildMode=${BUILD_MODE}）=="
run_hvigor --mode module -p product=default -p module=md3@default -p "buildMode=${BUILD_MODE}" assembleHar
mkdir -p "$REPO_ROOT/out/har"
cp -f "$REPO_ROOT/packages/md3/kit/build/default/outputs/default/"*.har "$REPO_ROOT/out/har/"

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
