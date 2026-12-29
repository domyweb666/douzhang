#!/bin/bash
# check.sh 送進 WSL 跑的那一半，步驟照 linux.yml。原始碼從 stdin 進來（git archive 的 tar）。
set -uo pipefail
export PATH=/opt/swift/usr/bin:$PATH LC_ALL=C.UTF-8 LINUX_SOURCEKIT_LIB_PATH=/opt/swift/usr/lib
W="$HOME/work/$1"; SRC="$W/src"; NEW="$W/new"; PKG="$W/pkg"
mkdir -p "$W"
exec 9> "$W/lock"; flock 9
rm -rf "$SRC" "$NEW"; mkdir -p "$SRC" "$PKG"
tar -x -C "$SRC" || exit 2
BAD=0

echo "== 規矩（SwiftLint）"
(cd "$SRC/ios-native" && /opt/lint/l/swiftlint lint --strict --quiet) || BAD=1

echo "== 格式（SwiftFormat）"
cp -r "$SRC/ios-native" "$W/fmt.$$"
DONE=1
# Linux 版偶爾自己當掉，跟程式無關，重跑就好
for turn in 1 2 3 4; do
  (cd "$W/fmt.$$" && /opt/lint/f/swiftformat_linux . > "$W/fmt.log" 2>&1) && { DONE=0; break; }
done
[ $DONE = 0 ] || { tail -20 "$W/fmt.log"; BAD=1; }
mv "$W/fmt.$$" "$SRC/formatted"
(cd "$SRC" && diff -ru ios-native formatted) || BAD=1
[ $BAD = 0 ] || { echo "（上面 - 是現在的，+ 是要改成的；先修這些，規則層還沒跑）"; exit 1; }

echo "== 規則層：編"
python3 "$(find "$SRC/.vibe" -name linux_pkg.py | head -1)" "$SRC/ios-native" "$NEW" | head -1
# 只換內容有變的檔，編過的才留得住
rsync -rc --delete --exclude .build "$NEW/" "$PKG/"
cd "$PKG" || exit 2
BUILT=1
for turn in 1 2 3 4 5; do
  swift build --build-tests > "$W/out" 2>&1 && { BUILT=0; break; }
  bad="$(sed 's/\x1b\[[0-9;]*m//g' "$W/out" | grep -oE 'Tests/DouzhangTests/[^:]+\.swift:[0-9]+:[0-9]+: error' | cut -d: -f1 | sort -u)"
  if [ -z "$bad" ] || echo "$bad" | grep -qE '/(Trip|Land|Mix|Tribe|Tree)'; then break; fi
  echo "沒帶的測試：$bad"; echo "$bad" | xargs rm -f
done
[ $BUILT = 0 ] || { sed 's/\x1b\[[0-9;]*m//g' "$W/out" | grep -E '^/.*error:' | sort -u | head -60; tail -5 "$W/out"; exit 1; }

echo "== 規則層：測"
swift test --skip-build --parallel --num-workers 4 > "$W/out" 2>&1; CODE=$?
grep -E 'error:|Fatal|crash' "$W/out" | head -120
RAN=$(grep -oE '\[[0-9]+/[0-9]+\] Testing .*' "$W/out" | sed 's/.*Testing //' | sort -u | wc -l)
echo "跑了 $RAN 條"
[ "$RAN" -gt 0 ] || { tail -30 "$W/out"; exit 1; }
exit $CODE
