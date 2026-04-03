#!/usr/bin/env bash
# grant_accessibility.sh — 이미 실행 중인 앱에 접근성 권한을 즉시 부여
#
# 사용법:  ./grant_accessibility.sh
#           ./grant_accessibility.sh -s emulator-5554
#
# 언제 쓰나:
#   flutter run --profile 을 직접 실행한 뒤 앱이 시작되면 이 스크립트를 실행하면
#   설정 앱으로 이동하지 않고 자동으로 접근성 권한이 부여됩니다.

set -euo pipefail

PACKAGE="com.chat.chat_agent"
SERVICE_CLASS="com.chat.chat_agent.AgentAccessibilityService"
FULL_SERVICE="${PACKAGE}/${SERVICE_CLASS}"

ADB_SERIAL=""
while [[ $# -gt 0 ]]; do
  case "$1" in
    -s|--serial) ADB_SERIAL="-s $2"; shift 2 ;;
    *) echo "Unknown argument: $1"; exit 1 ;;
  esac
done

ADB="adb ${ADB_SERIAL}"

echo "🔑 접근성 서비스 권한 부여 중..."

CURRENT=$($ADB shell settings get secure enabled_accessibility_services 2>/dev/null || echo "")

if [[ -z "$CURRENT" || "$CURRENT" == "null" ]]; then
  NEW_LIST="$FULL_SERVICE"
else
  if echo "$CURRENT" | grep -qF "$FULL_SERVICE"; then
    echo "✅ 이미 권한이 부여되어 있습니다."
    exit 0
  fi
  NEW_LIST="${CURRENT}:${FULL_SERVICE}"
fi

$ADB shell settings put secure enabled_accessibility_services "$NEW_LIST"
$ADB shell settings put secure accessibility_enabled 1

echo "✅ 완료! 접근성 서비스 활성화되었습니다."
echo "   앱을 재시작하거나 설정을 다시 확인하면 연결 상태가 표시됩니다."
