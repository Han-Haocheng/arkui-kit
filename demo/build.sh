#!/usr/bin/env bash
# demo/build.sh —— demo 宿主工程（HAP）的唯一本地构建入口（布局 P2a / #165）。
#
# demo 是**独立 hvigor 工程**：entry HAP 模块必须落在工程根内（跨工程挂载报 00306052
# Cannot depend on HAP modules outside of this project），所以 demo/ 自带 build-profile.json5 /
# hvigorfile.ts / hvigor/ / AppScope/，源码模块在 demo/entry/。
#
# 做三件事，**零门禁调用**（编号门禁只留在仓根 scripts/build.sh：check-gate-parity 只解析它和 ci.yml）：
#   ① select-style --check：适配层 / nav / main_pages 生成物与 contract 对账（只校验、不写盘）；
#   ② ohpm install --all：解析 entry 对预构建 HAR 的依赖（file:../../out/har/md3.har）；
#   ③ assembleHap → demo/out/demo/*-unsigned.hap。
# 前置：仓根 out/har/md3.har 必须已存在（scripts/build.sh 的 2/5 段产出；或 bash packages/md3/build.sh
# 后把 packages/md3/out/har/md3.har 复制到仓根 out/har/）。不签名、不装、不上设备。
set -euo pipefail

DEMO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$DEMO_ROOT/.." && pwd)"
SDK_HOME="${OHOS_BASE_SDK_HOME:-/opt/deveco-sdk/openharmony-sdk}"
HVIGOR_HOME="${HVIGOR_HOME:-/opt/deveco-sdk/cmdline-tools/hvigor}"
OHPM_HOME="${OHPM_HOME:-/opt/deveco-sdk/cmdline-tools/ohpm}"
NODE_HOME="${NODE_HOME:-/usr/bin}"
HAR="$REPO_ROOT/out/har/md3.har"

if [ ! -f "$HAR" ]; then
  echo "缺少预构建 HAR：仓根 out/har/md3.har（demo/entry/oh-package.json5 消费的就是它）" >&2
  echo "先跑 bash scripts/build.sh（2/5 段产出），或 bash packages/md3/build.sh 后复制到仓根 out/har/" >&2
  exit 2
fi

echo '== 生成物校验（scripts/select-style.mjs --check）=='
node "$REPO_ROOT/scripts/select-style.mjs" --check

# cmdline hvigorw 首次给新工程建 project_caches 缓存时会 ENOENT；直连 hvigor.js + NODE_PATH 可绕开
# （与 scripts/build.sh / packages/harmony/build.sh 同一手法，链接建在 demo/ 自己的 node_modules 下）。
mkdir -p "$DEMO_ROOT/node_modules/@ohos"
ln -sfn "$HVIGOR_HOME/hvigor" "$DEMO_ROOT/node_modules/@ohos/hvigor"
ln -sfn "$HVIGOR_HOME/hvigor-ohos-plugin" "$DEMO_ROOT/node_modules/@ohos/hvigor-ohos-plugin"

echo '== demo 依赖解析（ohpm install --all，entry → file:../../out/har/md3.har）=='
( cd "$DEMO_ROOT" && "$OHPM_HOME/bin/ohpm" install --all )

echo '== demo → HAP（-p module=demo@default assembleHap）=='
mkdir -p "$DEMO_ROOT/out"
set +e
( cd "$DEMO_ROOT" && OHOS_BASE_SDK_HOME="$SDK_HOME" NODE_HOME="$NODE_HOME" NODE_PATH="$DEMO_ROOT/node_modules" \
    node "$HVIGOR_HOME/hvigor/bin/hvigor.js" --no-daemon --mode module -p product=default -p module=demo@default assembleHap ) \
  2>&1 | tee "$DEMO_ROOT/out/build.log"
status=${PIPESTATUS[0]}
set -e

if [ "$status" -ne 0 ]; then
  echo "== demo HAP 构建失败（exit ${status}）：完整日志在 demo/out/build.log ==" >&2
  exit "$status"
fi

mkdir -p "$DEMO_ROOT/out/demo"
cp -f "$DEMO_ROOT/entry/build/default/outputs/default/"*.hap "$DEMO_ROOT/out/demo/"
echo '== 产物 =='
ls -l "$DEMO_ROOT/out/demo"
