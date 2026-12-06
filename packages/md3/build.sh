#!/usr/bin/env bash
# packages/md3/build.sh —— md3 包（@arkui-kit/md3，runtimeOS: OpenHarmony）的最小构建入口。
#
# 只做一件事：assembleHar → packages/md3/out/har/md3.har（与 packages/harmony/build.sh 同口径）。
# 零门禁调用：编号门禁只留在仓根 scripts/build.sh（check-gate-parity 只解析它和 ci.yml）。
# 用途：单独把 HAR 喂给 demo 工程；日常整链仍用 bash scripts/build.sh（它跑完 17 道门禁再把产物收到仓根 out/）。
# 环境前提与 scripts/build.sh 相同：OHOS_BASE_SDK_HOME / HVIGOR_HOME / NODE_HOME 可覆盖。
set -euo pipefail

PKG_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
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

# cmdline hvigorw 首次给新工程建 project_caches 缓存时会 ENOENT；直连 hvigor.js + NODE_PATH 可绕开。
mkdir -p "$PKG_ROOT/node_modules/@ohos"
ln -sfn "$HVIGOR_HOME/hvigor" "$PKG_ROOT/node_modules/@ohos/hvigor"
ln -sfn "$HVIGOR_HOME/hvigor-ohos-plugin" "$PKG_ROOT/node_modules/@ohos/hvigor-ohos-plugin"

echo "== md3 → HAR（-p module=md3@default assembleHar，buildMode=${BUILD_MODE}）=="
mkdir -p "$PKG_ROOT/out"
set +e
( cd "$PKG_ROOT" && OHOS_BASE_SDK_HOME="$SDK_HOME" NODE_HOME="$NODE_HOME" NODE_PATH="$PKG_ROOT/node_modules" \
    node "$HVIGOR_HOME/hvigor/bin/hvigor.js" --no-daemon --mode module -p product=default -p module=md3@default \
      -p "buildMode=${BUILD_MODE}" assembleHar ) 2>&1 | tee "$PKG_ROOT/out/build.log"
status=${PIPESTATUS[0]}
set -e

if [ "$status" -ne 0 ]; then
  echo "== 构建失败（exit ${status}）：完整日志在 packages/md3/out/build.log ==" >&2
  exit "$status"
fi

mkdir -p "$PKG_ROOT/out/har"
cp -f "$PKG_ROOT/kit/build/default/outputs/default/"*.har "$PKG_ROOT/out/har/md3.har"
echo '== 产物 =='
ls -l "$PKG_ROOT/out/har"
