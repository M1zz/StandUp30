#!/bin/zsh
# 앱스토어 원본 캡처. 사용법: scripts/take_screenshots.sh <시뮬레이터 UDID> <StandUp30.app 디버그 빌드 경로> [언어=ko] [저장할 폴더]
# 한국어는 docs/screenshots/raw/, 다른 언어는 docs/screenshots/raw/<언어>/ 에 둔다.
# 못 찍은 그림이 있으면 끝 코드 1.
U=$1; APP=$2; LANG_CODE=${3:-ko}; RAW="$(cd "$(dirname "$0")/.." && pwd)/docs/screenshots/raw"; ID=com.leeo.StandUp30; n=1; bad=0
typeset -A REGION=(ko ko_KR en en_US)
[[ $LANG_CODE = ko ]] && OUT=$RAW || OUT=$RAW/$LANG_CODE
OUT=${4:-$OUT}
mkdir -p "$OUT"
xcrun simctl install $U "$APP" || exit 1
xcrun simctl status_bar $U override --time 9:41 --batteryState charged --batteryLevel 100 --cellularBars 4 --wifiBars 3
for x in home measure result history guide; do
  xcrun simctl launch --terminate-running-process $U $ID -ScreenshotScene $x -hasSeenGuide YES -AppleLanguages "($LANG_CODE)" -AppleLocale ${REGION[$LANG_CODE]:-$LANG_CODE} >/dev/null
  sleep $(( n == 1 ? 6 : 3 ))
  xcrun simctl io $U screenshot "$OUT/0$n-$x.png" >/dev/null 2>&1 || { echo "못 찍음: $x"; bad=1; }
  n=$((n+1))
done
xcrun simctl status_bar $U clear
exit $bad
