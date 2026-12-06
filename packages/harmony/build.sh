#!/usr/bin/env bash
# packages/harmony/build.sh —— 鸿蒙风格包（@arkui-kit/harmony）与它自带 demo 宿主（demo_harmony）的唯一本地构建入口。
#
# 做两件事（波 3b-1 / #151 起），都在同一个独立 hvigor 工程里（runtimeOS: HarmonyOS）：
#   ① assembleHar → packages/harmony/out/har/harmony.har（包本身）
#   ② assembleHap → packages/harmony/out/demo/*-unsigned.hap（同工程内的 entry 宿主，源码依赖 file:../kit-harmony）
#   ③ 签名（默认）：用 HarmonyOS SDK 自带的「公开调试链」把 ② 签成
#      packages/harmony/out/demo/demo_harmony-default-signed.hap（材料全在 SDK 里，不落仓；见 packages/harmony/sign-and-install.sh）
# ② 之前先跑 scripts/select-style.mjs --check：宿主页面对生成桶的 import 名必须 ⊆ contract 的
# packages.harmony.exported，生成物过期或引到包内没有的名字就红（不自动改写，避免构建静默改工作区）。
# 开关（#155 起）：--no-sign 只出 unsigned HAP；--install 签名后再 hdc install -r + aa start。
# 默认**只出 HAR 与 signed HAP，不碰设备**；md3（OpenHarmony 工程）与仓根 demo 仍走 bash scripts/build.sh。
#
# 为什么必须单独一个工程：runtimeOS / compileSdkVersion 是 product 级配置，一个 hvigor 工程只能有一套
# （ADR 0010 §2）。SDK 解析走 DEVECO_SDK_HOME —— hvigor-ohos-plugin 的 sdk/lib/property-get.js 按 runtimeOS
# 二选一：HarmonyOS 读 DEVECO_SDK_HOME（hwsdk.dir），OpenHarmony 才读 OHOS_BASE_SDK_HOME。
# 本机 HarmonyOS SDK 在 /opt/deveco-sdk/HarmonySDK/<version>，sdk-pkg.json 的 path=HarmonySDK,<version>，
# 所以 DEVECO_SDK_HOME 指到 /opt/deveco-sdk（其下的 HarmonySDK 目录由 hvigor 的 hos-sdkmanager 解析）。
#
# 环境前提（2026-12-06 现状，见 docs/ci.md §10）：hvigor 6.26.21 内置的 HarmonyOS SDK 版本是 26.0.1，
# 本机已装 26.0.1。hvigor 按 sdk-pkg.json 的 stage: Beta1 找目录名 26.0.1-B1，Arch 包装出来的目录叫
# 26.0.1，故需一个 26.0.1-B1 -> 26.0.1 的软链目录（docs/ci.md §10）。版本名对不上时 hvigor 报
# 00303313 / 00303312 —— 这是环境问题，不是本仓代码问题，本脚本**不做任何绕过**（不手改 hvigor、
# 不伪造 SDK 版本），失败时打印定位与官方依据后原样退出。
set -euo pipefail

HARMONY_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SDK_HOME="${DEVECO_SDK_HOME:-/opt/deveco-sdk}"
HVIGOR_HOME="${HVIGOR_HOME:-/opt/deveco-sdk/cmdline-tools/hvigor}"
# ohpm 只用来给 demo 宿主解析本地模块依赖（file:../kit-harmony → oh_modules 软链），与仓根 scripts/build.sh 同口径。
OHPM_HOME="${OHPM_HOME:-/opt/deveco-sdk/cmdline-tools/ohpm}"
NODE_HOME="${NODE_HOME:-/usr/bin}"

# 构建模式：官方参数 -p buildMode={debug|release}，缺省构建 HAR 就是 debug（与 scripts/build.sh 同口径）。
BUILD_MODE="${BUILD_MODE:-debug}"
case "$BUILD_MODE" in
  debug | release) ;;
  *)
    echo "BUILD_MODE 只接受 debug|release，实际 '${BUILD_MODE}'" >&2
    exit 2
    ;;
esac

# 命令行开关：默认签名（材料来自 SDK，不需要任何仓库内凭据），--install 才真装设备。
SIGN=1
INSTALL=0
for arg in "$@"; do
  case "$arg" in
    --sign) SIGN=1 ;;
    --no-sign) SIGN=0 ;;
    --install) SIGN=1; INSTALL=1 ;;
    *)
      echo "未知参数 '$arg'（只接受 --sign | --no-sign | --install）" >&2
      exit 2
      ;;
  esac
done

# cmdline hvigorw 首次给新工程建 project_caches 缓存时会 ENOENT；直连 hvigor.js + NODE_PATH 可绕开
# （与 scripts/build.sh 同一手法，但链接建在 packages/harmony/ 自己的 node_modules 下，不污染仓根）。
mkdir -p "$HARMONY_ROOT/node_modules/@ohos"
ln -sfn "$HVIGOR_HOME/hvigor" "$HARMONY_ROOT/node_modules/@ohos/hvigor"
ln -sfn "$HVIGOR_HOME/hvigor-ohos-plugin" "$HARMONY_ROOT/node_modules/@ohos/hvigor-ohos-plugin"

echo "== 环境 =="
echo "   DEVECO_SDK_HOME=${SDK_HOME}"
echo -n "   本机 HarmonyOS SDK："
ls -1d "$SDK_HOME"/HarmonySDK/*/ 2>/dev/null | sed "s#.*/\([^/]*\)/#\1 #" || echo -n "(未找到 HarmonySDK 目录)"
echo

echo "== harmony → HAR（-p module=kit_harmony@default assembleHar，buildMode=${BUILD_MODE}）=="
mkdir -p "$HARMONY_ROOT/out"
set +e
( cd "$HARMONY_ROOT" && DEVECO_SDK_HOME="$SDK_HOME" NODE_HOME="$NODE_HOME" NODE_PATH="$HARMONY_ROOT/node_modules" \
    node "$HVIGOR_HOME/hvigor/bin/hvigor.js" --no-daemon --mode module -p product=default -p module=kit_harmony@default \
      -p "buildMode=${BUILD_MODE}" assembleHar ) 2>&1 | tee "$HARMONY_ROOT/out/build.log"
status=${PIPESTATUS[0]}
set -e

if [ "$status" -ne 0 ]; then
  echo "== 构建失败（exit ${status}）：完整日志在构建产物目录的 build.log ==" >&2
  if grep -qE '0030313|00303312' "$HARMONY_ROOT/out/build.log"; then
    cat >&2 <<'EOF'
定位：hvigor 的 HarmonyOS SDK 版本检查没过（00303313 = 显式 compileSdkVersion 与 DevEco 内置版本不符；
      00303312 = 在 SDK 路径下找不到对应版本）。
本机（2026-12-06）：Command Line Tools 26.0.1.290 / hvigor 6.26.21 内置 HarmonyOS SDK 26.0.1，
      本机已装 26.0.1；出现本错误说明 SDK 目录名与 hvigor 期望的版本名不一致
      （stage: Beta1 → 需 26.0.1-B1 软链，见 docs/ci.md §10）。
官方依据：ide-hvigor-errorcode-00303-1 —— HarmonyOS 工程的 compileSdkVersion 无需显式配置，
      默认用 DevEco 内置 SDK 版本（故解法是安装匹配的 HarmonyOS SDK 26.0.1，不是改本仓配置）。
不绕过：本脚本不手改 hvigor、不伪造 SDK 版本；详见 docs/ci.md §10。
EOF
  fi
  exit "$status"
fi

mkdir -p "$HARMONY_ROOT/out/har"
cp -f "$HARMONY_ROOT/kit-harmony/build/default/outputs/default/"*.har "$HARMONY_ROOT/out/har/harmony.har"

# ── demo 宿主（entry HAP；#151 波 3b-1）──────────────────────────────────────────────
# 生成桶校验先跑：它同时守「生成物与 contract 一致」与「宿主页面没引到包内不存在的名字」。
REPO_ROOT="$(cd "$HARMONY_ROOT/../.." && pwd)"
echo '== 生成桶校验（scripts/select-style.mjs --check）=='
node "$REPO_ROOT/scripts/select-style.mjs" --check

# 本地模块依赖（file:../kit-harmony）要 ohpm 生成 oh_modules 软链，否则 ArkTS 报
# 「Cannot find module '@arkui-kit/harmony'」——这是依赖解析，不是编译期可绕的（oh_modules 已 ignore）。
echo '== harmony demo 依赖解析（ohpm install --all，file:../kit-harmony）=='
( cd "$HARMONY_ROOT" && "$OHPM_HOME/bin/ohpm" install --all )

echo "== harmony demo → HAP（-p module=demo_harmony@default assembleHap，buildMode=${BUILD_MODE}）=="
mkdir -p "$HARMONY_ROOT/out"
set +e
( cd "$HARMONY_ROOT" && DEVECO_SDK_HOME="$SDK_HOME" NODE_HOME="$NODE_HOME" NODE_PATH="$HARMONY_ROOT/node_modules" \
    node "$HVIGOR_HOME/hvigor/bin/hvigor.js" --no-daemon --mode module -p product=default -p module=demo_harmony@default \
      -p "buildMode=${BUILD_MODE}" assembleHap ) 2>&1 | tee "$HARMONY_ROOT/out/build-demo.log"
demo_status=${PIPESTATUS[0]}
set -e

if [ "$demo_status" -ne 0 ]; then
  echo "== demo HAP 构建失败（exit ${demo_status}）：完整日志在 out/build-demo.log ==" >&2
  exit "$demo_status"
fi

mkdir -p "$HARMONY_ROOT/out/demo"
cp -f "$HARMONY_ROOT/demo/build/default/outputs/default/"*.hap "$HARMONY_ROOT/out/demo/"

if [ "$SIGN" = "1" ]; then
  echo '== 签名（packages/harmony/sign-and-install.sh：HarmonyOS SDK 公开调试链，材料不进仓）=='
  if [ "$INSTALL" = "1" ]; then
    bash "$HARMONY_ROOT/sign-and-install.sh" --install
  else
    bash "$HARMONY_ROOT/sign-and-install.sh"
  fi
else
  echo '== 跳过签名（--no-sign）：只出 unsigned HAP =='
fi

echo '== 产物 =='
ls -l "$HARMONY_ROOT/out/har" "$HARMONY_ROOT/out/demo"
echo '== 包内文件（tar 清单；不安装、不上设备）=='
tar -tzf "$HARMONY_ROOT/out/har/harmony.har"
