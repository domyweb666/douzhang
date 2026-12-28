#!/bin/bash
# 錶的截圖走查：由 screens.sh 最後叫。用法：scripts/watch_screens.sh <DouzhangWatch.app> <截圖資料夾>
# 每張用環境變數擺出一態（DouzhangWatch/WatchShot.swift，只有開發版讀得到），不連手機。
# 機器上沒有錶的模擬器就跳過，不下載：那一包很大，錶有沒有編過由前面的編譯步驟看。
set -euo pipefail

APP="$1"
OUT="$2"
BUNDLE="org.domyweb.douzhang.watchkitapp"
# 名字  哪一態
shots=(
  "190-watch-idle idle"
  "191-watch-tags tags"
  "192-watch-focus focus"
  "193-watch-bell bell"
  "194-watch-rest rest"
  "195-watch-rest-own own"
  "196-watch-far far"
  "197-watch-locked locked"
  "198-watch-empty empty"
  "199-watch-idle-huge huge"
  "267-watch-bell-far bellFar"
  "268-watch-rest-far restFar"
)
picked=()
for shot in "${shots[@]}"; do
  if [[ -z "${SHOTS_ONLY:-}" || "${shot%% *}" =~ ${SHOTS_ONLY:-} ]]; then picked+=("$shot"); fi
done
[ "${#picked[@]}" -gt 0 ] || exit 0

# 最小的那種先看：放得下最小的，大的就放得下
UDID="$(xcrun simctl list devices available -j | python3 -c '
import json, sys
found = [(("40mm" not in d["name"]), d["name"], d["udid"])
         for runtime, devices in json.load(sys.stdin)["devices"].items() if "watchOS" in runtime
         for d in devices]
print(min(found)[2] if found else "")')"
if [ -z "$UDID" ]; then
  echo "沒有錶的模擬器，跳過錶的截圖"
  exit 0
fi
xcrun simctl boot "$UDID" 2>/dev/null || true
xcrun simctl bootstatus "$UDID" -b
xcrun simctl install "$UDID" "$APP"
for shot in "${picked[@]}"; do
  read -r name stage <<< "$shot"
  SIMCTL_CHILD_DOUZHANG_WRIST="$stage" xcrun simctl launch "$UDID" "$BUNDLE" >/dev/null
  sleep 8
  xcrun simctl io "$UDID" screenshot "$OUT/$name.png" >/dev/null
  xcrun simctl terminate "$UDID" "$BUNDLE" || true
  echo "截好 $name"
done
xcrun simctl shutdown "$UDID" || true
