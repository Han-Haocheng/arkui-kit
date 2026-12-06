#!/usr/bin/env bash
# sign-and-install.sh —— 给 demo 模块产出的 unsigned HAP 签名、装模拟器、冷启动。
#
# 为什么不用 build-profile.json5 的 signingConfigs：DevEco 写进 build-profile 的
# keyPassword/storePassword 是 DevEco 自己加密的密文（形如 0000001A…），CLI hvigor 无法解密，
# 所以命令行构建只能出 *-unsigned.hap。装包改用 OpenHarmony SDK 自带「公开调试链」：
#   keystore   $SDK/lib/OpenHarmony.p12（口令 123456，公开材料）
#   leaf cert  $SDK/lib/UnsgnedDebugProfileTemplate.json 内嵌的 development-certificate
#   chain      leaf + Application CA + Application Root CA（顺序 leaf→CA→root）
#   profile    由模板改 bundle-name/有效期/uuid 后现签
# 这条链只被 OpenHarmony 设备/模拟器接受（真机走华为 CA，需用户自己的 p12/cer/p7b）。
#
# 用法：bash scripts/sign-and-install.sh [--build]
#   --build 先重跑 scripts/build.sh（门禁 → kit HAR → demo HAP）：只在 md3 落地态可用
#           （scripts/build.sh 开头会拒绝 harmony 模板）；鸿蒙模板先 bash demo/build.sh，再用默认档。
#   默认只用现有 unsigned HAP：demo/out/demo/demo-default-unsigned.hap（demo/build.sh 的产物）。
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DEMO="$REPO_ROOT/demo"
SDK_VERSION="${OHOS_SDK_VERSION:-26.0.0}"
SDK="${OHOS_BASE_SDK_HOME:-/opt/deveco-sdk/openharmony-sdk}/$SDK_VERSION/toolchains"
BUNDLE="${HARNESS_BUNDLE:-com.example.arkuikit.harness}"
ABILITY="${HARNESS_ABILITY:-EntryAbility}"
DEVICE="${HARNESS_DEVICE:-127.0.0.1:5555}"
KEYPWD="${HARNESS_KEY_PWD:-123456}"; STOREPWD="${HARNESS_STORE_PWD:-123456}"
APP_ALIAS="openharmony application release"
PROFILE_ALIAS="openharmony application profile debug"

OUT_DIR="$REPO_ROOT/out"
SIGN_DIR="$OUT_DIR/sign"
LOG_DIR="$OUT_DIR/logs"
# 产物落位按 P2a 布局（#165）：demo 是独立 HAP 工程，demo/build.sh 把 entry 的 HAP 收到 demo/out/demo/，
# scripts/build.sh 的 5/5 段再拷一份到仓根 out/demo/。这里取 demo/out/demo/ 那份：两种模板都必经
# demo/build.sh，仓根副本只在 md3 落地态才有，可能残留上一个模板的旧 HAP（装错风格）。
UNSIGNED="$DEMO/out/demo/demo-default-unsigned.hap"
SIGNED="$SIGN_DIR/demo-default-signed.hap"

if [ "${1:-}" = "--build" ]; then
  bash "$REPO_ROOT/scripts/build.sh"
fi

JAR="$SDK/lib/hap-sign-tool.jar"; P12="$SDK/lib/OpenHarmony.p12"
TEMPLATE="$SDK/lib/UnsgnedDebugProfileTemplate.json"; PROFILE_CERT="$SDK/lib/OpenHarmonyProfileDebug.pem"
HDC="$SDK/hdc"
for f in "$JAR" "$P12" "$TEMPLATE" "$PROFILE_CERT" "$HDC"; do
  [ -f "$f" ] || { echo "FAIL 缺文件: $f" >&2; exit 1; }
done
if [ ! -f "$UNSIGNED" ]; then
  echo "FAIL 缺 unsigned HAP: ${UNSIGNED#"$REPO_ROOT"/}" >&2
  echo "     先跑 bash demo/build.sh（产物落 demo/out/demo/），或 bash scripts/build.sh 走完整链路" >&2
  exit 1
fi
mkdir -p "$OUT_DIR" "$SIGN_DIR" "$LOG_DIR"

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

# 2) sign-profile
P7B="$SIGN_DIR/debug.p7b"
java -jar "$JAR" sign-profile -mode localSign -keyAlias "$PROFILE_ALIAS" -keyPwd "$KEYPWD" \
  -keystorePwd "$STOREPWD" -keystoreFile "$P12" -signAlg SHA256withECDSA \
  -profileCertFile "$PROFILE_CERT" -inFile "$SIGN_DIR/profile.json" -outFile "$P7B" \
  > "$LOG_DIR/sign-profile.log" 2>&1 || { tail -3 "$LOG_DIR/sign-profile.log" >&2; exit 1; }

# 3) 三段证书链 leaf→CA→root
CHAIN="$SIGN_DIR/app-chain.pem"; LEAF="$SIGN_DIR/leaf.cer"; CA="$SIGN_DIR/ca.cer"; ROOT="$SIGN_DIR/root-ca.cer"
python3 - "$TEMPLATE" "$LEAF" <<'PY'
import json, sys
data = json.load(open(sys.argv[1], encoding="utf-8"))
open(sys.argv[2], "w", encoding="utf-8").write(data["bundle-info"]["development-certificate"])
PY
keytool -exportcert -rfc -alias "openharmony application ca" -keystore "$P12" -storetype PKCS12 -storepass "$STOREPWD" -file "$CA" >/dev/null 2>&1
keytool -exportcert -rfc -alias "openharmony application root ca" -keystore "$P12" -storetype PKCS12 -storepass "$STOREPWD" -file "$ROOT" >/dev/null 2>&1
cat "$LEAF" "$CA" "$ROOT" > "$CHAIN"
[ "$(grep -c "BEGIN CERTIFICATE" "$CHAIN")" = "3" ] || { echo "FAIL 证书链不是 3 段" >&2; exit 1; }

# 4) sign-app
java -jar "$JAR" sign-app -mode localSign -keyAlias "$APP_ALIAS" -keyPwd "$KEYPWD" \
  -keystorePwd "$STOREPWD" -keystoreFile "$P12" -signAlg SHA256withECDSA \
  -appCertFile "$CHAIN" -profileFile "$P7B" -inFile "$UNSIGNED" -outFile "$SIGNED" \
  > "$LOG_DIR/sign-app.log" 2>&1 || { tail -5 "$LOG_DIR/sign-app.log" >&2; exit 1; }
echo "sign-app OK -> $SIGNED ($(stat -c%s "$SIGNED") B)"

# 5) 安装 + 冷启动
"$HDC" list targets >/dev/null 2>&1 || { "$HDC" kill >/dev/null 2>&1 || true; "$HDC" start >/dev/null 2>&1 || true; sleep 2; }
INSTALL_LOG="$LOG_DIR/install.log"
"$HDC" -t "$DEVICE" install -r "$SIGNED" > "$INSTALL_LOG" 2>&1 || { tail -5 "$INSTALL_LOG" >&2; exit 1; }
grep -qi "install bundle successfully" "$INSTALL_LOG" || { tail -5 "$INSTALL_LOG" >&2; exit 1; }
echo "install OK: $(grep -i "install bundle successfully" "$INSTALL_LOG" | tail -1)"
"$HDC" -t "$DEVICE" shell aa force-stop "$BUNDLE" >/dev/null 2>&1 || true
START="$("$HDC" -t "$DEVICE" shell aa start -a "$ABILITY" -b "$BUNDLE" 2>&1 | tr -d "\r")"
echo "$START" | grep -q "start ability successfully" || { echo "FAIL 启动失败: $START" >&2; exit 1; }
echo "start OK: $START"
