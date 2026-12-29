#!/bin/bash
# 把現在這個 worktree 的 HEAD 推到暫用分支跑雲端，不動工作樹、不動自己的分支。
# 兩種都先在本機跑 check.sh（約一分鐘），沒過就不推，省得 GitHub 一直寄失敗信。
# 用法：bash .vibe/batch-1228/ci.sh linux <名字>            格式、規矩、規則層測試。本機過了就算過，不上雲端；要上加 CLOUD=1
#       bash .vibe/batch-1228/ci.sh mac <名字> '<截圖編號正規式>'   約 40 分鐘：編譯、全部測試、截圖
#       Intel 排不到機器時前面加 MAC=macos-26
#       一次只准一輪 macOS：有別輪在跑或排隊就停，把幾包合起來再推。真的要同時跑加 FORCE=1
# 印出 run 編號。等結果：gh run watch <編號> --interval 60 --exit-status
set -euo pipefail
export MSYS_NO_PATHCONV=1
KIND="$1"; NAME="$2"; SHOTS="${3:-^0[2-5]-}"
W=.github/workflows/ios-native-ci.yml
L=.github/workflows/linux.yml
BR="ci-$KIND-$NAME"
bash "$(dirname "$0")/check.sh" HEAD || exit 1
if [ "$KIND" = linux ] && [ -z "${CLOUD:-}" ] && wsl -d swift-check -u check -- true > /dev/null 2>&1; then exit 0; fi
if [ "$KIND" = mac ] && [ -z "${FORCE:-}" ]; then
  BUSY=$(gh run list -w ios-native-ci.yml -L 40 --json databaseId,headBranch,status \
    -q '.[]|select(.status!="completed")|"\(.headBranch) run \(.databaseId)"')
  [ -z "$BUSY" ] || { echo "已經有 macOS 在跑或排隊，這次沒推。等它完，或把幾包合成一輪："; echo "$BUSY"; exit 1; }
fi
export GIT_INDEX_FILE="$(git rev-parse --git-dir)/ci-$KIND.index"
git read-tree HEAD
if [ "$KIND" = linux ]; then
  B=$(git hash-object -w .vibe/batch-1228/linux.yml)
  git update-index --force-remove "$W"
  git update-index --add --cacheinfo "100644,$B,$L"
else
  B=$(git show "HEAD:$W" | SHOTS="$SHOTS" python -c '
import os,sys
s=sys.stdin.buffer.read().decode("utf-8").replace("\r\n","\n")
def sub(a,b):
    global s
    assert s.count(a)==1,(a,s.count(a)); s=s.replace(a,b)
sub("runs-on: macos-26","runs-on: "+os.environ.get("MAC","macos-15-intel"))
sub("timeout-minutes: 75","timeout-minutes: 180")
sub("      - uses: actions/checkout@v4\n","""      - uses: actions/checkout@v4

      - name: 指到 Xcode 26
        working-directory: .
        run: |
          app="$(ls -d /Applications/Xcode_26*.app | sort -V | tail -1)"
          echo "DEVELOPER_DIR=$app/Contents/Developer" >> "$GITHUB_ENV"
""")
# 碰到編譯錯不停，一輪看到全部的錯
for k in ("build","test"):
    s=s.replace(f"xcodebuild {k} ",f"xcodebuild {k} -IDEBuildingContinueBuildingAfterErrors=YES ")
sub("bash scripts/screens.sh \"$APP\"","SHOTS_ONLY=\"%s\" bash scripts/screens.sh \"$APP\"" % os.environ["SHOTS"])
sys.stdout.buffer.write(s.encode("utf-8"))' | git hash-object -w --stdin)
  git update-index --cacheinfo "100644,$B,$W"
fi
C=$(git commit-tree "$(git write-tree)" -p HEAD -m "ci-$KIND：暫用，$NAME")
rm -f "$GIT_INDEX_FILE"; unset GIT_INDEX_FILE
git push -q --no-verify origin "+$C:refs/heads/$BR"
for _ in $(seq 1 20); do
  sleep 4
  R=$(gh run list -b "$BR" -L 10 --json databaseId,headSha -q ".[]|select(.headSha==\"$C\")|.databaseId" | head -1)
  [ -n "$R" ] && { echo "$BR run $R"; exit 0; }
done
echo "推上去了，還沒看到 run：$BR"; exit 1
