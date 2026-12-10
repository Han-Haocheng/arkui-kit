#!/usr/bin/env bash
# packages/core/build.sh —— core 包（@arkui-kit/core，runtimeOS: OpenHarmony）的最小构建入口。
#
# 只做一件事：assembleHar → packages/core/out/har/core.har（与 packages/md3/build.sh、packages/harmony/build.sh 同口径）。
# 零门禁调用：编号门禁只留在仓根 scripts/build.sh（check-gate-parity 只解析它和 ci.yml），本脚本不新增门禁。
# 用途：单独把契约骨架 HAR 打出来验证工程能出包；日常整链仍用 bash scripts/build.sh。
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

echo "== core → HAR（-p module=core@default assembleHar，buildMode=${BUILD_MODE}）=="
# 依赖解析（S6a）：core 现在对 @arkui-kit/kit 有 HAR 依赖，assembleHar 前必须 ohpm install。
# 与 demo/build.sh 同口径：~/.ohpm 只读时用工程内 HOME 兜底。
OHPM_HOME="${OHPM_HOME:-/opt/deveco-sdk/cmdline-tools/ohpm}"
echo '== core 依赖解析（ohpm install --all）=='
mkdir -p "$PKG_ROOT/out/ohpm-home"
# cwd 必须是包目录（与下面 hvigor 段同口径）：从仓根调用本脚本时，ohpm 会读仓根的 oh-package.json5，
# 那里没有 dependencies，于是 kit 的 HAR 依赖解析不到，报 "Fetch local file package error"。
if ! ( cd "$PKG_ROOT" && HOME="$PKG_ROOT/out/ohpm-home" "$OHPM_HOME/bin/ohpm" install --all ) > "$PKG_ROOT/out/ohpm-install.log" 2>&1; then
  if ! ( cd "$PKG_ROOT" && "$OHPM_HOME/bin/ohpm" install --all ) > "$PKG_ROOT/out/ohpm-install.log" 2>&1; then
    echo '== ohpm install 失败（完整日志在 packages/core/out/ohpm-install.log）==' >&2
    tail -20 "$PKG_ROOT/out/ohpm-install.log" >&2
    exit 1
  fi
fi

mkdir -p "$PKG_ROOT/out"
set +e
( cd "$PKG_ROOT" && OHOS_BASE_SDK_HOME="$SDK_HOME" NODE_HOME="$NODE_HOME" NODE_PATH="$PKG_ROOT/node_modules" \
    node "$HVIGOR_HOME/hvigor/bin/hvigor.js" --no-daemon --mode module -p product=default -p module=core@default \
      -p "buildMode=${BUILD_MODE}" assembleHar ) 2>&1 | tee "$PKG_ROOT/out/build.log"
status=${PIPESTATUS[0]}
set -e

if [ "$status" -ne 0 ]; then
  echo "== 构建失败（exit ${status}）：完整日志在 packages/core/out/build.log ==" >&2
  exit "$status"
fi

mkdir -p "$PKG_ROOT/out/har"
cp -f "$PKG_ROOT/kit-core/build/default/outputs/default/"*.har "$PKG_ROOT/out/har/core.har"
echo '== 产物 =='
ls -l "$PKG_ROOT/out/har"
