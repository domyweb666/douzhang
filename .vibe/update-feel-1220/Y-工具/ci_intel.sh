# 用法：bash intel.sh <暫用分支名>。從目前 HEAD 做一個只改機器的 commit，推到暫用分支；工作資料夾不動
set -e
f=.github/workflows/ios-native-ci.yml
tmp=$(mktemp -d); export GIT_INDEX_FILE="$tmp/index"
git read-tree HEAD
git show HEAD:$f | python -c "
import sys
s=sys.stdin.buffer.read().decode('utf-8')
def r(a,b):
    global s
    assert s.count(a)==1,a; s=s.replace(a,b)
r('runs-on: macos-26','runs-on: macos-15-intel'); r('timeout-minutes: 30','timeout-minutes: 90')
r('      - uses: actions/checkout@v4\n\n      - name: 安裝 XcodeGen','      - uses: actions/checkout@v4\n\n      - name: 選 Xcode 26\n        working-directory: .\n        run: echo \"DEVELOPER_DIR=\$(ls -d /Applications/Xcode_26*.app | sort -V | tail -1)/Contents/Developer\" >> \"\$GITHUB_ENV\"\n\n      - name: 安裝 XcodeGen')
sys.stdout.buffer.write(s.encode('utf-8'))" > "$tmp/ci.yml"
blob=$(git hash-object -w --path="$f" "$tmp/ci.yml")
git update-index --add --cacheinfo 100644,$blob,$f
c=$(git commit-tree "$(git write-tree)" -p HEAD -m "暫用：改 Intel 機器跑 CI，用完刪分支")
git diff HEAD $c | cat
bash "$(git rev-parse --show-toplevel)/.vibe/batch-1228/check.sh" "$c" || exit 1  # 本機沒過就不推
git push -q origin "$c:refs/heads/$1" ${2:-}
echo "pushed $c -> $1"
