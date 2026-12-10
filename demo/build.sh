#!/usr/bin/env bash
# demo/build.sh —— demo 宿主工程（HAP）的唯一本地构建入口（布局 P2a / #165；切模板 / #168；双包装配 / W3 #192）。
#
# demo 是**独立 hvigor 工程**：entry HAP 模块必须落在工程根内（跨工程挂载报 00306052
# Cannot depend on HAP modules outside of this project），所以 demo/ 自带 build-profile.json5 /
# hvigorfile.ts / hvigor/ / AppScope/，源码模块在 demo/entry/。
#
# 模板（md3 | harmony | dual）由 scripts/select-style.mjs 写进四件同源的文件：demo/entry/oh-package.json5
# 的依赖、demo/build-profile.json5 的 runtimeOS（+ compileSdkVersion）、demo/entry/oh-package-lock.json5、
# demo/templates.json 的 installed。本脚本**从 installed 反推模板**，据此选 SDK 环境与 HAR 落位，
# 并让 select-style 按同一模板校验：
#   ① select-style --check --template <模板>：适配层 / nav / main_pages 生成物 + 切模板四件同源（只校验不写盘）；
#   ② 取预构建 HAR：md3 → 仓根 out/har/md3.har；harmony → out/har/harmony/harmony.har；
#      dual → out/har/md3_harmony/md3.har + out/har/harmony/harmony.har（两包同装，两条依赖）；
#   ③ ohpm install --all：解析 entry 对预构建 HAR 的依赖；
#   ④ assembleHap → demo/out/demo/*-unsigned.hap。
#      **dual 走伞工程**（仓根 build-profile.json5 的 dual product）而不是 demo 自己的 product=default：
#      dual 是「两包同装」那一档，伞工程才有它的 product 定义（第 17 道 C4 判它存在且覆盖两包模块）。
# **零门禁调用**（编号门禁只留在仓根 scripts/build.sh：check-gate-parity 只解析它和 ci.yml）。
# SDK 口径：HarmonyOS 工程读 DEVECO_SDK_HOME，OpenHarmony 工程读 OHOS_BASE_SDK_HOME。
# 不签名、不装、不上设备（装机走 scripts/sign-and-install.sh；切模板的完整验证链见 docs/ci.md）。
set -euo pipefail

DEMO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$DEMO_ROOT/.." && pwd)"
HVIGOR_HOME="${HVIGOR_HOME:-/opt/deveco-sdk/cmdline-tools/hvigor}"
OHPM_HOME="${OHPM_HOME:-/opt/deveco-sdk/cmdline-tools/ohpm}"
NODE_HOME="${NODE_HOME:-/usr/bin}"

# 模板 = demo/templates.json 的 installed 集合（four 件里的判据）：{md3} / {harmony} / {md3,harmony}=dual。
# 为什么不用依赖判：dual 与「单装了 md3」的依赖首项相同，只看依赖区分不出来（见 select-style 的 detectedTemplate）。
ENTRY_PACKAGE="$DEMO_ROOT/entry/oh-package.json5"
TEMPLATES_JSON="$DEMO_ROOT/templates.json"
TEMPLATE="$(node -e '
const fs = require("fs");
let installed = null;
try {
  const parsed = JSON.parse(fs.readFileSync(process.argv[1], "utf8"));
  installed = Array.isArray(parsed.installed) ? parsed.installed : null;
} catch (err) {
  installed = null;
}
const key = installed === null ? "" : installed.slice().sort().join(",");
// S6b-2：core + kit（统一门面 + 唯一实现）是新的落地装配面
const table = { md3: "md3", harmony: "harmony", "harmony,md3": "dual", "core,kit": "s6b2" };
process.stdout.write(table[key] === undefined ? "unknown" : table[key]);
' "$TEMPLATES_JSON")"

case "$TEMPLATE" in
  md3 | harmony | dual | s6b2) ;;
  *)
    echo "FAIL 无法从 ${TEMPLATES_JSON#$REPO_ROOT/} 的 installed 判断落地模板（认 {md3} / {harmony} / {md3,harmony}）" >&2
    echo "     先跑 node scripts/select-style.mjs --template md3|harmony|dual" >&2
    exit 2
    ;;
esac

case "$TEMPLATE" in
  md3)
    HAR="$REPO_ROOT/out/har/md3.har"
    HAR_SRC="$REPO_ROOT/packages/md3/out/har/md3.har"
    HAR_HINT="先跑 bash scripts/build.sh（2/5 段产出）或 bash packages/md3/build.sh"
    SDK_HOME="${OHOS_BASE_SDK_HOME:-/opt/deveco-sdk/openharmony-sdk}"
    SDK_ENV_NAME=OHOS_BASE_SDK_HOME
    ;;
  harmony)
    HAR="$REPO_ROOT/out/har/harmony/harmony.har"
    HAR_SRC="$REPO_ROOT/packages/harmony/out/har/harmony.har"
    HAR_HINT="先跑 bash packages/harmony/build.sh（它出 packages/harmony/out/har/harmony.har）"
    SDK_HOME="${DEVECO_SDK_HOME:-/opt/deveco-sdk}"
    SDK_ENV_NAME=DEVECO_SDK_HOME
    ;;
  s6b2)
    # S6b-2 落地装配面：core（统一门面）+ kit（唯一实现），两个 HAR 都要拷到仓根 out/har，
    # 因为 select-style 为新模板登记的依赖路径指向仓根（见 DEMO_SWITCH.s6b2）。
    HAR_CORE="$REPO_ROOT/out/har/core.har"
    HAR_CORE_SRC="$REPO_ROOT/packages/core/out/har/core.har"
    HAR_KIT="$REPO_ROOT/out/har/kit.har"
    HAR_KIT_SRC="$REPO_ROOT/packages/kit/out/har/kit.har"
    HAR_HINT="先跑 bash scripts/build.sh（2/5b 出 kit.har、2/5c 出 core.har）"
    SDK_HOME="${DEVECO_SDK_HOME:-/opt/deveco-sdk}"
    SDK_ENV_NAME=DEVECO_SDK_HOME
    ;;
  dual)
    # dual 的两条依赖：md3 的 HarmonyOS 版 + 鸿蒙风格包（详见 select-style 的 DEMO_SWITCH.dual）。
    HAR_MD3="$REPO_ROOT/out/har/md3_harmony/md3.har"
    HAR_MD3_SRC="$REPO_ROOT/packages/md3/kit/build/md3_harmony/outputs/default/md3.har"
    HAR_HARMONY="$REPO_ROOT/out/har/harmony/harmony.har"
    HAR_HARMONY_SRC="$REPO_ROOT/packages/harmony/out/har/harmony.har"
    HAR_HINT="先跑 bash scripts/build.sh（2/5 段出 md3 的 HarmonyOS 版 + packages/harmony/build.sh 出鸿蒙包）"
    SDK_HOME="${DEVECO_SDK_HOME:-$REPO_ROOT/packages/harmony/out/sdkroot}"
    SDK_ENV_NAME=DEVECO_SDK_HOME
    ;;
esac

if [ "$TEMPLATE" = s6b2 ]; then
  echo "== demo 模板：s6b2（core + kit；HAR 落位 out/har/core.har + out/har/kit.har，SDK 走 $SDK_ENV_NAME）=="
  for pair in "$HAR_CORE:$HAR_CORE_SRC:core" "$HAR_KIT:$HAR_KIT_SRC:kit"; do
    dst="${pair%%:*}"; rest="${pair#*:}"; src="${rest%%:*}"; name="${rest#*:}"
    if [ ! -f "$dst" ] && [ -f "$src" ]; then
      mkdir -p "$(dirname "$dst")"
      cp -f "$src" "$dst"
      echo "   已从 ${src#$REPO_ROOT/} 拷到 ${dst#$REPO_ROOT/}"
    fi
  done
  for f in "$HAR_CORE" "$HAR_KIT"; do
    if [ ! -f "$f" ]; then
      echo "缺少预构建 HAR：${f#$REPO_ROOT/}（demo/entry/oh-package.json5 消费的就是它）" >&2
      echo "$HAR_HINT" >&2
      exit 2
    fi
  done
elif [ "$TEMPLATE" = dual ]; then
  echo "== demo 模板：dual（两包同装；HAR 落位 out/har/md3_harmony/md3.har + out/har/harmony/harmony.har，SDK 走 $SDK_ENV_NAME）=="
  if [ ! -f "$HAR_MD3" ] && [ -f "$HAR_MD3_SRC" ]; then
    mkdir -p "$(dirname "$HAR_MD3")"
    cp -f "$HAR_MD3_SRC" "$HAR_MD3"
    echo "   已从 ${HAR_MD3_SRC#$REPO_ROOT/} 拷到 ${HAR_MD3#$REPO_ROOT/}"
  fi
  if [ ! -f "$HAR_HARMONY" ] && [ -f "$HAR_HARMONY_SRC" ]; then
    mkdir -p "$(dirname "$HAR_HARMONY")"
    cp -f "$HAR_HARMONY_SRC" "$HAR_HARMONY"
    echo "   已从 ${HAR_HARMONY_SRC#$REPO_ROOT/} 拷到 ${HAR_HARMONY#$REPO_ROOT/}"
  fi
  for f in "$HAR_MD3" "$HAR_HARMONY"; do
    if [ ! -f "$f" ]; then
      echo "缺少预构建 HAR：${f#$REPO_ROOT/}（demo/entry/oh-package.json5 消费的就是它）" >&2
      echo "$HAR_HINT" >&2
      exit 2
    fi
  done
else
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
fi

echo '== 生成物 + 切模板四件校验（scripts/select-style.mjs --check --template '"$TEMPLATE"'）=='
node "$REPO_ROOT/scripts/select-style.mjs" --check --template "$TEMPLATE"

# ohpm 在 $HOME/.ohpm 下有缓存目录：不可写时（本机 ~/.ohpm 只读）落到工程内，免得到 install 才报系统错。
OHPM_HOME_DIR="$HOME"
if [ -d "$HOME/.ohpm" ] && [ ! -w "$HOME/.ohpm" ]; then
  mkdir -p "$DEMO_ROOT/out/ohpm-home"
  OHPM_HOME_DIR="$DEMO_ROOT/out/ohpm-home"
  echo "   ~/.ohpm 不可写：ohpm 的 HOME 改用 ${OHPM_HOME_DIR#$DEMO_ROOT/}"
fi

echo "== demo 依赖解析（ohpm install --all，entry → $(grep -o '"file:[^"]*"' "$ENTRY_PACKAGE" | tr '\n' ' ' | sed 's/ *$//')）=="
( cd "$DEMO_ROOT" && HOME="$OHPM_HOME_DIR" "$OHPM_HOME/bin/ohpm" install --all )

mkdir -p "$DEMO_ROOT/out"

if [ "$TEMPLATE" = dual ]; then
  # dual 的 HAP 由**伞工程**产出（dual product 定义在仓根 build-profile.json5）。
  # 伞工程硬前提：所有模块必须解析到**同一份** hvigor-ohos-plugin（否则 00308018 e.getModule is not a function）。
  # 各子工程 build.sh 会在自己 node_modules/@ohos 下建软链，与仓根那份指向不同物理副本时判定失效；
  # 故动伞工程前先清掉模块级软链（它们是生成物，各 build.sh 会按需重建），让 node 统一向上解析到仓根。
  # 伞工程统一 hvigor-ohos-plugin：**必须用 DevEco Studio 自带那份**（cmdline-tools 那份在伞工程上报
  # 00302013「The root node is not yet available for build」，两者版本号都是 6.26.21；实测见 scripts/build.sh
  # 的 run_umbrella 注释）。清掉模块级软链，让所有模块统一解析到仓根这一份。
  echo "== 伞工程统一 hvigor-ohos-plugin（DevEco Studio 那份；清模块级 node_modules/@ohos 软链）=="
  UMBRELLA_HVIGOR_HOME="${UMBRELLA_HVIGOR_HOME:-/opt/deveco-studio/tools/hvigor}"
  rm -rf "$REPO_ROOT/packages/md3/node_modules/@ohos" \
         "$REPO_ROOT/packages/core/node_modules/@ohos" \
         "$REPO_ROOT/packages/harmony/node_modules/@ohos" \
         "$DEMO_ROOT/node_modules/@ohos"
  mkdir -p "$REPO_ROOT/node_modules/@ohos"
  ln -sfn "$UMBRELLA_HVIGOR_HOME/hvigor" "$REPO_ROOT/node_modules/@ohos/hvigor"
  ln -sfn "$UMBRELLA_HVIGOR_HOME/hvigor-ohos-plugin" "$REPO_ROOT/node_modules/@ohos/hvigor-ohos-plugin"

  echo "== dual → HAP（伞工程 -p product=dual -p module=demo@default assembleHap，$SDK_ENV_NAME=$SDK_HOME）=="
  set +e
  ( cd "$REPO_ROOT" && env "$SDK_ENV_NAME=$SDK_HOME" NODE_HOME="$NODE_HOME" NODE_PATH="$REPO_ROOT/node_modules" \
      node "$UMBRELLA_HVIGOR_HOME/hvigor/bin/hvigor.js" --no-daemon --mode module -p product=dual -p module=demo@default assembleHap ) \
    2>&1 | tee "$DEMO_ROOT/out/build.log"
  status=${PIPESTATUS[0]}
  set -e
  HAP_DIR="$DEMO_ROOT/entry/build/dual/outputs/default"
else
  # cmdline hvigorw 首次给新工程建 project_caches 缓存时会 ENOENT；直连 hvigor.js + NODE_PATH 可绕开
  # （与 scripts/build.sh / packages/harmony/build.sh 同一手法，链接建在 demo/ 自己的 node_modules 下）。
  mkdir -p "$DEMO_ROOT/node_modules/@ohos"
  ln -sfn "$HVIGOR_HOME/hvigor" "$DEMO_ROOT/node_modules/@ohos/hvigor"
  ln -sfn "$HVIGOR_HOME/hvigor-ohos-plugin" "$DEMO_ROOT/node_modules/@ohos/hvigor-ohos-plugin"

  echo "== demo → HAP（-p module=demo@default assembleHap，$SDK_ENV_NAME=$SDK_HOME）=="
  set +e
  ( cd "$DEMO_ROOT" && env "$SDK_ENV_NAME=$SDK_HOME" NODE_HOME="$NODE_HOME" NODE_PATH="$DEMO_ROOT/node_modules" \
      node "$HVIGOR_HOME/hvigor/bin/hvigor.js" --no-daemon --mode module -p product=default -p module=demo@default assembleHap ) \
    2>&1 | tee "$DEMO_ROOT/out/build.log"
  status=${PIPESTATUS[0]}
  set -e
  HAP_DIR="$DEMO_ROOT/entry/build/default/outputs/default"
fi

if [ "$status" -ne 0 ]; then
  echo "== demo HAP 构建失败（exit ${status}）：完整日志在 demo/out/build.log ==" >&2
  exit "$status"
fi

mkdir -p "$DEMO_ROOT/out/demo"
cp -f "$HAP_DIR/"*.hap "$DEMO_ROOT/out/demo/"
echo '== 产物 =='
ls -l "$DEMO_ROOT/out/demo"
