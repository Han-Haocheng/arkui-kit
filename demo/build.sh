#!/usr/bin/env bash
# demo/build.sh —— demo 宿主工程（HAP）的唯一本地构建入口（布局 P2a / #165；切模板 / #168）。
#
# demo 是**独立 hvigor 工程**：entry HAP 模块必须落在工程根内（跨工程挂载报 00306052
# Cannot depend on HAP modules outside of this project），所以 demo/ 自带 build-profile.json5 /
# hvigorfile.ts / hvigor/ / AppScope/，源码模块在 demo/entry/。
#
# 模板（md3 | harmony）由 scripts/select-style.mjs 写进三件同源的文件：demo/entry/oh-package.json5 的依赖、
# demo/build-profile.json5 的 runtimeOS（+ compileSdkVersion）、demo/entry/oh-package-lock.json5。
# 本脚本**从依赖反推模板**（不再假定 md3），据此选 SDK 环境与 HAR 落位，并让 select-style 按同一模板校验：
#   ① select-style --check --template <模板>：适配层 / nav / main_pages 生成物 + 切模板三件同源（只校验不写盘）；
#   ② 取预构建 HAR：md3 → 仓根 out/har/md3.har；harmony → 仓根 out/har/harmony/harmony.har
#      （packages/harmony/build.sh 落 packages/harmony/out/har/harmony.har，本脚本缺件时拷一份到仓根）；
#   ③ ohpm install --all：解析 entry 对预构建 HAR 的依赖；
#   ④ assembleHap → demo/out/demo/*-unsigned.hap。
# **零门禁调用**（编号门禁只留在仓根 scripts/build.sh：check-gate-parity 只解析它和 ci.yml）。
# SDK 口径：HarmonyOS 工程读 DEVECO_SDK_HOME，OpenHarmony 工程读 OHOS_BASE_SDK_HOME。
# 不签名、不装、不上设备（装机走 scripts/sign-and-install.sh；切模板的完整验证链见 docs/ci.md）。
set -euo pipefail

DEMO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$DEMO_ROOT/.." && pwd)"
HVIGOR_HOME="${HVIGOR_HOME:-/opt/deveco-sdk/cmdline-tools/hvigor}"
OHPM_HOME="${OHPM_HOME:-/opt/deveco-sdk/cmdline-tools/ohpm}"
NODE_HOME="${NODE_HOME:-/usr/bin}"

# 模板 = demo/entry/oh-package.json5 依赖的包名（select-style 写的三件里它是判据）。
ENTRY_PACKAGE="$DEMO_ROOT/entry/oh-package.json5"
if grep -q '"@arkui-kit/harmony"' "$ENTRY_PACKAGE"; then
  TEMPLATE=harmony
elif grep -q '"@arkui-kit/md3"' "$ENTRY_PACKAGE"; then
  TEMPLATE=md3
else
  echo "FAIL $ENTRY_PACKAGE 里既没有 @arkui-kit/md3 也没有 @arkui-kit/harmony 依赖（先跑 node scripts/select-style.mjs --template md3|harmony）" >&2
  exit 2
fi

if [ "$TEMPLATE" = harmony ]; then
  HAR="$REPO_ROOT/out/har/harmony/harmony.har"
  HAR_SRC="$REPO_ROOT/packages/harmony/out/har/harmony.har"
  HAR_HINT="先跑 bash packages/harmony/build.sh（它出 packages/harmony/out/har/harmony.har）"
  SDK_HOME="${DEVECO_SDK_HOME:-/opt/deveco-sdk}"
  SDK_ENV_NAME=DEVECO_SDK_HOME
else
  HAR="$REPO_ROOT/out/har/md3.har"
  HAR_SRC="$REPO_ROOT/packages/md3/out/har/md3.har"
  HAR_HINT="先跑 bash scripts/build.sh（2/5 段产出）或 bash packages/md3/build.sh"
  SDK_HOME="${OHOS_BASE_SDK_HOME:-/opt/deveco-sdk/openharmony-sdk}"
  SDK_ENV_NAME=OHOS_BASE_SDK_HOME
fi

echo "== demo 模板：${TEMPLATE}（HAR 落位 ${HAR#$REPO_ROOT/}，SDK 走 $SDK_ENV_NAME）=="

# 预构建 HAR：仓根没有就从上一步的产物目录拷一份（README 里手工 copy 的那步收敛到这里，少一只手抄错的路径）。
if [ ! -f "$HAR" ] && [ -f "$HAR_SRC" ]; then
  mkdir -p "$(dirname "$HAR")"
  cp -f "$HAR_SRC" "$HAR"
  echo "   已从 ${HAR_SRC#$REPO_ROOT/} 拷到 ${HAR#$REPO_ROOT/}"
fi
if [ ! -f "$HAR" ]; then
  echo "缺少预构建 HAR：${HAR#$REPO_ROOT/}（demo/entry/oh-package.json5 消费的就是它）" >&2
  echo "$HAR_HINT" >&2
  exit 2
fi

echo '== 生成物 + 切模板三件校验（scripts/select-style.mjs --check --template '"$TEMPLATE"'）=='
node "$REPO_ROOT/scripts/select-style.mjs" --check --template "$TEMPLATE"

# cmdline hvigorw 首次给新工程建 project_caches 缓存时会 ENOENT；直连 hvigor.js + NODE_PATH 可绕开
# （与 scripts/build.sh / packages/harmony/build.sh 同一手法，链接建在 demo/ 自己的 node_modules 下）。
mkdir -p "$DEMO_ROOT/node_modules/@ohos"
ln -sfn "$HVIGOR_HOME/hvigor" "$DEMO_ROOT/node_modules/@ohos/hvigor"
ln -sfn "$HVIGOR_HOME/hvigor-ohos-plugin" "$DEMO_ROOT/node_modules/@ohos/hvigor-ohos-plugin"

# ohpm 在 $HOME/.ohpm 下有缓存目录：不可写时（本机 ~/.ohpm 只读）落到工程内，免得到 install 才报系统错。
OHPM_HOME_DIR="$HOME"
if [ -d "$HOME/.ohpm" ] && [ ! -w "$HOME/.ohpm" ]; then
  mkdir -p "$DEMO_ROOT/out/ohpm-home"
  OHPM_HOME_DIR="$DEMO_ROOT/out/ohpm-home"
  echo "   ~/.ohpm 不可写：ohpm 的 HOME 改用 ${OHPM_HOME_DIR#$DEMO_ROOT/}"
fi

echo "== demo 依赖解析（ohpm install --all，entry → $(grep -o '"file:[^"]*"' "$ENTRY_PACKAGE" | head -1 | tr -d '"')）=="
( cd "$DEMO_ROOT" && HOME="$OHPM_HOME_DIR" "$OHPM_HOME/bin/ohpm" install --all )

echo "== demo → HAP（-p module=demo@default assembleHap，$SDK_ENV_NAME=$SDK_HOME）=="
mkdir -p "$DEMO_ROOT/out"
set +e
( cd "$DEMO_ROOT" && env "$SDK_ENV_NAME=$SDK_HOME" NODE_HOME="$NODE_HOME" NODE_PATH="$DEMO_ROOT/node_modules" \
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
