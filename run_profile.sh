#!/usr/bin/env bash
# run_profile.sh — Profile 모드 실행 + 무장서비스 자동 권한 부여
#
# 사용법:
#   ./run_profile.sh           # 기본 (첫 번째 연결된 기기)
#   ./run_profile.sh -s emulator-5554  # 특정 기기(adb 시리얼)
#
# 동작:
#   1. flutter build apk --profile
#   2. adb install -r (데이터 유지 재설치)
#   3. Settings.Secure에 접근성 서비스 등록 (권한 자동 부여)
#   4. 앱 실행
#   5. flutter attach (로그·핫리스타트 연결, Ctrl+C로 종료)

set -euo pipefail

PACKAGE="com.chat.chat_agent"
SERVICE_CLASS="com.chat.chat_agent.AgentAccessibilityService"
FULL_SERVICE="${PACKAGE}/${SERVICE_CLASS}"
APK_PATH="build/app/outputs/flutter-apk/app-profile.apk"

# ── 기기 선택 ──────────────────────────────────────────────────────────────
ADB_SERIAL=""
while [[ $# -gt 0 ]]; do
  case "$1" in
    -s|--serial) ADB_SERIAL="-s $2"; shift 2 ;;
    *) echo "Unknown argument: $1"; exit 1 ;;
  esac
done

ADB="adb ${ADB_SERIAL}"

# 연결된 기기 확인
DEVICES=$(adb devices | grep -v "^List" | grep -v "^$" | grep -c "device$" || true)
if [[ "$DEVICES" -eq 0 ]]; then
  echo "❌ 연결된 Android 기기가 없습니다. USB 디버깅을 확인하세요."
  exit 1
fi

# ── 빌드 ────────────────────────────────────────────────────────────────────
echo ""
echo "🔨 [1/4] Profile APK 빌드 중..."
flutter build apk --profile

# ── 설치 ────────────────────────────────────────────────────────────────────
echo ""
echo "📦 [2/4] APK 설치 중 (기존 데이터 유지)..."
$ADB install -r "$APK_PATH"

# ── 접근성 권한 부여 ─────────────────────────────────────────────────────────
echo ""
echo "🔑 [3/4] 무장애 접근성 서비스 권한 자동 부여..."

# 기존 활성화된 서비스 목록을 읽어 덮어쓰지 않도록 보존
CURRENT=$($ADB shell settings get secure enabled_accessibility_services 2>/dev/null || echo "")
# "null" 또는 비어있으면 무시
if [[ -z "$CURRENT" || "$CURRENT" == "null" ]]; then
  NEW_LIST="$FULL_SERVICE"
else
  # 이미 포함되어 있으면 추가 안 함
  if echo "$CURRENT" | grep -qF "$FULL_SERVICE"; then
    NEW_LIST="$CURRENT"
    echo "   (이미 목록에 있음, 그대로 유지)"
  else
    NEW_LIST="${CURRENT}:${FULL_SERVICE}"
  fi
fi

$ADB shell settings put secure enabled_accessibility_services "$NEW_LIST"
$ADB shell settings put secure accessibility_enabled 1

echo "   ✅ 접근성 서비스 등록 완료: $FULL_SERVICE"

# ── 앱 실행 ─────────────────────────────────────────────────────────────────
echo ""
echo "🚀 [4/4] 앱 실행 중..."
$ADB shell am start -n "${PACKAGE}/.MainActivity"

# 앱이 뜰 시간 확보
sleep 2

# ── Flutter attach (로그+핫리스타트) ─────────────────────────────────────────
echo ""
echo "📡 Flutter attach 시작 (Ctrl+C 로 종료)..."
echo "   - r : 핫 리스타트"
echo "   - q : 종료"
echo ""
flutter attach ${ADB_SERIAL:+--device-id ${ADB_SERIAL#-s }}
