#!/bin/bash
# 推上雲端之前，先在本機跑雲端 Linux 那一套：規矩、格式、規則層編譯與測試。沒過回傳非 0。
# 用法：bash .vibe/batch-1228/check.sh [commit，預設 HEAD]     只看 commit 過的內容，不動工作樹
# 同一份 ios-native 過了一次就記住，不重跑。AGAIN=1 強制重跑。
# 靠 WSL 裡的 swift-check（Ubuntu 24.04、Swift 6.4.3、SwiftLint 0.65.1、SwiftFormat 0.64.0，版本要跟 linux.yml 一致）。
# 用一般身分 check 跑：root 不受檔案權限管，「刪不掉」那幾條測試會誤紅。
# 不要了就刪：wsl --unregister swift-check。沒有它的時候只提醒、放行，照舊靠雲端。
set -uo pipefail
export MSYS_NO_PATHCONV=1
REV=$(git rev-parse --verify "${1:-HEAD}^{commit}") || exit 2
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SEEN="$(cd "$(git rev-parse --git-common-dir)" && pwd)/swift-check-passed"
PKG=.vibe/update-feel-1220/Y-工具/linux/linux_pkg.py
KEY="$(git rev-parse "$REV:ios-native")-$(git rev-parse "$REV:$PKG")"
if [ -z "${AGAIN:-}" ] && grep -qxF "$KEY" "$SEEN" 2>/dev/null; then
  echo "本機檢查：這份程式過過了，不重跑"; exit 0
fi
if ! wsl -d swift-check -u check -- true > /dev/null 2>&1; then
  echo "本機檢查：這台沒有 swift-check，跳過，改靠雲端" >&2; exit 0
fi
# 每個 worktree 用自己的資料夾，編過的留著，下次只編改到的
SLOT=$(git rev-parse --show-toplevel | md5sum | cut -c1-8)
wsl -d swift-check -u check -- tee "/home/check/check-$SLOT.sh" < <(tr -d '\r' < "$HERE/check_linux.sh") > /dev/null
git -c core.autocrlf=false archive "$REV" ios-native "$PKG" \
  | wsl -d swift-check -u check -- bash "/home/check/check-$SLOT.sh" "$SLOT"
CODE=$?
if [ $CODE = 0 ]; then echo "$KEY" >> "$SEEN"; echo "本機檢查：全過"; else echo "本機檢查：沒過，沒有推上去" >&2; fi
exit $CODE
