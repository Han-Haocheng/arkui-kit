#!/usr/bin/env bash
# sign-and-install.sh —— 给 harmony 工程的 demo_harmony（entry HAP）签名，可选装模拟器并冷启动。
#
# 为什么不写 build-profile.json5 的 signingConfigs（同 scripts/sign-and-install.sh 的结论）：
#   DevEco 写进 build-profile 的 storePassword/keyPassword 是 IDE 自己加密的密文，CLI hvigor
#   无法解密，签不出 HAP。本机 ~/.ohos/config 那几套 DevEco 材料也不能直接用：
#     · default_arkui-kit_*.p12 的 storePassword 未知（不是 SDK 公开口令 123456，实测打不开）；
#     · Debug_arkui-kit_*.p7b 的 profile 里 bundle-name 是 com.example.arkuikit.harness，
#       与 harmony demo 的 com.example.arkuikit.harmony 不匹配；
#     · default_harmony_*.p12/.cer 只有 keystore 与应用证书，没有 .p7b profile，签不了 app。
#   故沿用本仓既有做法：用 HarmonyOS SDK 自带「公开调试链」现签（材料都在 /opt 下的 SDK 里，不进仓）：
#     keystore   <harmony-sdk>/openharmony/toolchains/lib/OpenHarmony.p12（口令 123456，公开材料）
#     leaf cert  UnsgnedDebugProfileTemplate.json 内嵌的 development-certificate
#     chain      leaf + Application CA + Application Root CA（顺序 leaf→CA→root）
#     profile    由模板改 bundle-name / 有效期 / uuid 后现签（profileType: debug）
#
# 用法：
#   bash harmony/sign-and-install.sh            只签名（出 harmonious signed HAP，不碰设备）
#   bash harmony/sign-and-install.sh --install  签名 + hdc install -r + aa start（冷启动）
# 环境变量（都可覆盖）：
#   HARMONY_TOOLCHAINS_LIB  SDK 签名工具目录（默认自动挑 /opt/deveco-sdk/HarmonySDK/*/openharmony/toolchains/lib）
#   HARMONY_BUNDLE / HARMONY_MODULE / HARMONY_ABILITY / HARMONY_DEVICE
set -euo pipefail

DO_INSTALL=0
case "${1:-}" in
  --install) DO_INSTALL=1 ;;
  ""|--sign) ;;
  *) echo "未知参数 '${1}'（只接受 --install）" >&2; exit 2 ;;
esac

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
HARMONY_ROOT="$REPO_ROOT/harmony"
BUNDLE="${HARMONY_BUNDLE:-com.example.arkuikit.harmony}"
MODULE="${HARMONY_MODULE:-demo_harmony}"
ABILITY="${HARMONY_ABILITY:-EntryAbility}"
DEVICE="${HARMONY_DEVICE:-127.0.0.1:5555}"

UNSIGNED_DIR="$HARMONY_ROOT/demo/build/default/outputs/default"
SIGN_DIR="$HARMONY_ROOT/out/sign"
SIGNED="$HARMONY_ROOT/out/demo/${MODULE}-default-signed.hap"

# SDK 签名工具目录：默认挑最新一个带 hap-sign-tool.jar 的 HarmonySDK 版本目录。
if [ -z "${HARMONY_TOOLCHAINS_LIB:-}" ]; then
  HARMONY_TOOLCHAINS_LIB="$(ls -1d "${DEVECO_SDK_HOME:-/opt/deveco-sdk}"/HarmonySDK/*/openharmony/toolchains/lib 2>/dev/null | sort -V | tail -1)"
fi
[ -n "${HARMONY_TOOLCHAINS_LIB:-}" ] || { echo "FAIL 找不到 HarmonyOS SDK 的 openharmony/toolchains/lib（可用 HARMONY_TOOLCHAINS_LIB 指定）" >&2; exit 1; }
JAR="$HARMONY_TOOLCHAINS_LIB/hap-sign-tool.jar"
P12="$HARMONY_TOOLCHAINS_LIB/OpenHarmony.p12"
TEMPLATE="$HARMONY_TOOLCHAINS_LIB/UnsgnedDebugProfileTemplate.json"
PROFILE_CERT="$HARMONY_TOOLCHAINS_LIB/OpenHarmonyProfileDebug.pem"
for f in "$JAR" "$P12" "$TEMPLATE" "$PROFILE_CERT"; do
  [ -f "$f" ] || { echo "FAIL 签名材料缺失: $f" >&2; exit 1; }
done

# unsigned HAP：hvigor assembleHap 的产物名随模块名走，这里按 *.hap 取最新一个。
UNSIGNED="$(ls -1t "$UNSIGNED_DIR"/*.hap 2>/dev/null | grep -v -- '-signed\.hap$' | head -1)"
[ -n "${UNSIGNED:-}" ] || { echo "FAIL 找不到 unsigned HAP（先跑 bash harmony/build.sh）：$UNSIGNED_DIR" >&2; exit 1; }

mkdir -p "$SIGN_DIR" "$(dirname "$SIGNED")"

# 1) profile 模板：改 bundle-name / 有效期 / uuid
python3 - "$TEMPLATE" "$SIGN_DIR/profile.json" "$BUNDLE" <<'PY'
import json, sys, time, uuid
template, target, bundle = sys.argv[1], sys.argv[2], sys.argv[3]
data = json.load(open(template, encoding="utf-8"))
now = int(time.time())
data["bundle-info"]["bundle-name"] = bundle
data["validity"] = {"not-before": now - 3600, "not-after": now + 3 * 365 * 86400}
data["uuid"] = str(uuid.uuid4())
json.dump(data, open(target, "w", encoding="utf-8"), ensure_ascii=False, indent=1)
PY

# 2) sign-profile（profile 自身用 profile debug 私钥签）
P7B="$SIGN_DIR/debug.p7b"
if ! java -jar "$JAR" sign-profile -mode localSign \
    -keyAlias "openharmony application profile debug" -keyPwd 123456 -keystorePwd 123456 \
    -keystoreFile "$P12" -signAlg SHA256withECDSA -profileCertFile "$PROFILE_CERT" \
    -inFile "$SIGN_DIR/profile.json" -outFile "$P7B" > "$SIGN_DIR/sign-profile.log" 2>&1; then
  echo 'FAIL sign-profile：' >&2; tail -5 "$SIGN_DIR/sign-profile.log" >&2; exit 1
fi

# 3) 三段证书链 leaf→CA→root（HarmonyOS 与 OpenHarmony 的公开调试链在同一份 OpenHarmony.p12 里）
CHAIN="$SIGN_DIR/app-chain.pem"
python3 - "$TEMPLATE" "$SIGN_DIR/leaf.cer" <<'PY'
import json, sys
data = json.load(open(sys.argv[1], encoding="utf-8"))
open(sys.argv[2], "w", encoding="utf-8").write(data["bundle-info"]["development-certificate"])
PY
keytool -exportcert -rfc -alias "openharmony application ca" -keystore "$P12" -storetype PKCS12 -storepass 123456 -file "$SIGN_DIR/ca.cer" >/dev/null 2>&1
keytool -exportcert -rfc -alias "openharmony application root ca" -keystore "$P12" -storetype PKCS12 -storepass 123456 -file "$SIGN_DIR/root-ca.cer" >/dev/null 2>&1
cat "$SIGN_DIR/leaf.cer" "$SIGN_DIR/ca.cer" "$SIGN_DIR/root-ca.cer" > "$CHAIN"
[ "$(grep -c 'BEGIN CERTIFICATE' "$CHAIN")" = "3" ] || { echo 'FAIL 证书链不是 3 段' >&2; exit 1; }

# 4) sign-app
if ! java -jar "$JAR" sign-app -mode localSign \
    -keyAlias "openharmony application release" -keyPwd 123456 -keystorePwd 123456 \
    -keystoreFile "$P12" -signAlg SHA256withECDSA -appCertFile "$CHAIN" -profileFile "$P7B" \
    -inFile "$UNSIGNED" -outFile "$SIGNED" > "$SIGN_DIR/sign-app.log" 2>&1; then
  echo 'FAIL sign-app：' >&2; tail -8 "$SIGN_DIR/sign-app.log" >&2; exit 1
fi

# 5) 签名自证：verify-app 必须 Verify success（不是只看 sign-app 退出码）
if ! java -jar "$JAR" verify-app -inFile "$SIGNED" \
    -outCertChain "$SIGN_DIR/verify-chain.cer" -outProfile "$SIGN_DIR/verify-profile.p7b" \
    > "$SIGN_DIR/verify-app.log" 2>&1 || ! grep -q 'verify-app success' "$SIGN_DIR/verify-app.log"; then
  echo 'FAIL verify-app：' >&2; tail -8 "$SIGN_DIR/verify-app.log" >&2; exit 1
fi
echo "sign OK -> $SIGNED ($(stat -c%s "$SIGNED") B, bundle=$BUNDLE, module=$MODULE, profileType=debug)"

[ "$DO_INSTALL" = "1" ] || exit 0

# 6) 安装 + 冷启动（只 start，不点击不截图）
command -v hdc >/dev/null 2>&1 || { echo 'FAIL 找不到 hdc' >&2; exit 1; }
hdc list targets 2>/dev/null | grep -q . || { echo 'FAIL 没有在线设备（hdc list targets 为空）' >&2; exit 1; }
INSTALL_LOG="$SIGN_DIR/install.log"
if ! hdc -t "$DEVICE" install -r "$SIGNED" > "$INSTALL_LOG" 2>&1 || ! grep -qi 'install bundle successfully' "$INSTALL_LOG"; then
  echo "FAIL hdc install -r 失败（$DEVICE）：" >&2
  tail -3 "$INSTALL_LOG" >&2
  if grep -q '9568297' "$INSTALL_LOG"; then
    cat >&2 <<EOF
根因：设备 API 版本低于 HAP 的 minAPIVersion。
  本机模拟器：const.ohos.apiversion=$(hdc -t "$DEVICE" shell param get const.ohos.apiversion 2>/dev/null | tr -d '\r'),
            const.product.software.version=$(hdc -t "$DEVICE" shell param get const.product.software.version 2>/dev/null | tr -d '\r')
  HAP 的 minAPIVersion 取自 build-profile.json5 的 compatibleSdkVersion：
  写 26.0.1 时产物 minAPIVersion=260001026，设备 260000，故拒绝（#157 实测）。
  正路（不改 runtimeOS、不伪造 profile、不降 compile SDK）：
    把 compatibleSdkVersion/targetSdkVersion 写 26.0.0，compileSdkVersion 仍**省略**（跟随工具链 26.0.1）
    → 实测产物 minAPIVersion=260000026、hdc install -r 成功、aa start 成功。
  反例（别试）：显式写 compileSdkVersion 一律编不过——"26.0.1" → 00303312、"26.0.1(26)" → 00303313。
EOF
  fi
  exit 1
fi
echo "install OK: $(grep -i 'install bundle successfully' "$INSTALL_LOG" | tail -1)"

hdc -t "$DEVICE" shell aa force-stop "$BUNDLE" >/dev/null 2>&1 || true
START="$(hdc -t "$DEVICE" shell aa start -a "$ABILITY" -b "$BUNDLE" 2>&1 | tr -d '\r')"
echo "$START" | grep -q 'start ability successfully' || { echo "FAIL 启动失败: $START" >&2; exit 1; }
echo "start OK: $START"
