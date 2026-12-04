#!/usr/bin/env bash
# build.sh —— 唯一构建入口：门禁 → kit 出 HAR → 包元数据×HAR 产物对账 → demo（消费 HAR）出 HAP。
#
# 产物：out/har/*.har、out/demo/*-unsigned.hap（签名装机走 scripts/sign-and-install.sh）。
# 不再有 kit 目录拷贝：demo 只经 oh-package.json5 的 "file:../kit" 依赖消费 HAR。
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

echo '== 1/5 门禁（1–15 道：纯 node、离线，先于构建）=='
node "$REPO_ROOT/scripts/check-kit-tokens.mjs"
node "$REPO_ROOT/scripts/check-kit-imports.mjs"
# 层级依赖门禁：tokens < theme < atoms < molecules < organisms，禁向上依赖 / kit→demo / demo 绕桶 / export *。
node "$REPO_ROOT/scripts/check-layer-deps.mjs"
# 色板生成块漂移门禁：tokens.schemes ↔ AppTheme 生成块必须一致（不联网，只比对文本）。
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
# 发布治理门禁（第 14 道）：HAR_VERSION / kit oh-package.version / CHANGELOG 顶部版本锚（+ demo lock、docs/api 标注）必须相等；
# semver 单调不降；源码 @deprecated 条数 == DEPRECATIONS.md 登记行数。过期废弃项（10 个 Md3* 别名）默认只 warn，--strict 转 FAIL。
node "$REPO_ROOT/scripts/check-release.mjs"
# 变体映射表门禁（第 15 道）：docs/variants.md 的组件行必须与 atoms/molecules/organisms 的 export struct 枚举完全一致
# （多一行 / 少一行 / 改名都红），且「MD3 对应 / harmony-next 差异 / 限制或只能人测项」三列非空。
# 同笔的 spec 段（#88）把 docs/arkui-kit-spec.md §4 的 props / 事件两行与 docs/api（源码投影）对账，
# 未落地的组件或字段必须在 §0.1 登记 planned + issue。
node "$REPO_ROOT/scripts/check-variant-map.mjs"

# cmdline hvigorw 首次给新工程建 project_caches 缓存时会 ENOENT；直连 hvigor.js + NODE_PATH 可绕开。
mkdir -p "$REPO_ROOT/node_modules/@ohos"
ln -sfn "$HVIGOR_HOME/hvigor" "$REPO_ROOT/node_modules/@ohos/hvigor"
ln -sfn "$HVIGOR_HOME/hvigor-ohos-plugin" "$REPO_ROOT/node_modules/@ohos/hvigor-ohos-plugin"

run_hvigor() {
  ( cd "$REPO_ROOT" && OHOS_BASE_SDK_HOME="$SDK_HOME" NODE_HOME="$NODE_HOME" NODE_PATH="$REPO_ROOT/node_modules" \
      node "$HVIGOR_HOME/hvigor/bin/hvigor.js" --no-daemon "$@" )
}

echo "== 2/5 kit → HAR（-p module=md3@default assembleHar，buildMode=${BUILD_MODE}）=="
run_hvigor --mode module -p product=default -p module=md3@default -p "buildMode=${BUILD_MODE}" assembleHar
mkdir -p "$REPO_ROOT/out/har"
cp -f "$REPO_ROOT/kit/build/default/outputs/default/"*.har "$REPO_ROOT/out/har/"

# 第 16 道（唯一执行点）：包元数据 × HAR 产物对账。判定对象是上一步刚产出的 .har，只能构建之后跑；
# CI 没有构建产物，那里 step 16 显式 SKIP（口径见 docs/ci.md）。
echo '== 3/5 包元数据 × HAR 产物对账（第 16 道）=='
node "$REPO_ROOT/scripts/check-package.mjs"

echo '== 4/5 demo 依赖解析（ohpm install，file:../kit）=='
( cd "$REPO_ROOT/demo" && "$OHPM_HOME/bin/ohpm" install --all )

echo '== 5/5 demo → HAP（消费 @arkui-kit/md3）=='
run_hvigor --mode module -p product=default -p module=demo@default assembleHap
mkdir -p "$REPO_ROOT/out/demo"
cp -f "$REPO_ROOT/demo/build/default/outputs/default/"*.hap "$REPO_ROOT/out/demo/"

echo '== 产物 =='
ls -l "$REPO_ROOT/out/har" "$REPO_ROOT/out/demo"
