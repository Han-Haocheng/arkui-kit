#!/usr/bin/env bash
# packages/kit/build.sh —— 唯一实现包（@arkui-kit/kit）的最小构建入口。
#
# 只做两件事：跑 token 生成器对拍（--check，生成器不是门禁、不占 17 道编号）+ assembleHar。
# 产物：packages/kit/out/har/kit.har（与 packages/core/build.sh 同口径）。
# 环境前提与 scripts/build.sh 相同：OHOS_BASE_SDK_HOME / HVIGOR_HOME / NODE_HOME 可覆盖。
set -euo pipefail

PKG_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$PKG_ROOT/../.." && pwd)"
SDK_HOME="${OHOS_BASE_SDK_HOME:-/opt/deveco-sdk/openharmony-sdk}"
HVIGOR_HOME="${HVIGOR_HOME:-/opt/deveco-sdk/cmdline-tools/hvigor}"
NODE_HOME="${NODE_HOME:-/usr/bin}"

BUILD_MODE="${BUILD_MODE:-debug}"
case "$BUILD_MODE" in
  debug | release) ;;
  *)
    echo "BUILD_MODE 只接受 debug|release，实际 '${BUILD_MODE}'" >&2
    exit 2
    ;;
esac

# token 生成物必须与 shared/theme 真源一致（生成器带 --check，见 scripts/gen-carrier-tokens.mjs）。
# scripts/build.sh 已单独跑过同一 --check（那里是整链的 PASS 计数点），经该入口调用时用
# KIT_SKIP_TOKEN_CHECK=1 跳过，避免同一判据在一次构建里打印两条 PASS。
if [ "${KIT_SKIP_TOKEN_CHECK:-0}" != "1" ]; then
  node "$REPO_ROOT/scripts/gen-carrier-tokens.mjs" --check
fi

# cmdline hvigorw 首次给新工程建 project_caches 缓存时会 ENOENT；直连 hvigor.js + NODE_PATH 可绕开。
mkdir -p "$PKG_ROOT/node_modules/@ohos"
ln -sfn "$HVIGOR_HOME/hvigor" "$PKG_ROOT/node_modules/@ohos/hvigor"
ln -sfn "$HVIGOR_HOME/hvigor-ohos-plugin" "$PKG_ROOT/node_modules/@ohos/hvigor-ohos-plugin"

echo "== kit → HAR（-p module=kit@default assembleHar，buildMode=${BUILD_MODE}）=="
( cd "$PKG_ROOT" && OHOS_BASE_SDK_HOME="$SDK_HOME" NODE_HOME="$NODE_HOME" NODE_PATH="$PKG_ROOT/node_modules" \
    node "$HVIGOR_HOME/hvigor/bin/hvigor.js" --no-daemon --mode module -p product=default -p module=kit@default \
    -p "buildMode=${BUILD_MODE}" assembleHar )

mkdir -p "$PKG_ROOT/out/har"
cp -f "$PKG_ROOT/kit/build/default/outputs/default/"*.har "$PKG_ROOT/out/har/kit.har"
echo '== 产物 =='
ls -l "$PKG_ROOT/out/har"
