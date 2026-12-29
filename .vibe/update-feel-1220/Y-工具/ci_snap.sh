# 用法：[INTEL=1] bash ci_snap.sh <暫用分支名> [-f]。把工作資料夾現在的樣子（含沒 commit 的）做成一個 commit 推到暫用分支，
# 同時帶 Linux 先驗那份 workflow；macOS 那份照留，兩邊一起跑。INTEL=1 時 macOS 改在 Intel 機器跑（arm64 排不到時）。
# 工作資料夾、分支、暫存區都不動。用完刪分支
set -e
cd "$(dirname "$0")"
here=$(pwd); cd "$(git rev-parse --show-toplevel)"
f=.github/workflows/ios-native-ci.yml
tmp=$(mktemp -d); export GIT_INDEX_FILE="$tmp/index"
git read-tree HEAD
git add -A 2>/dev/null
blob=$(git hash-object -w "$here/linux/linux.yml")
git update-index --add --cacheinfo 100644,$blob,.github/workflows/linux.yml
if [ -n "$INTEL" ]; then
  git show ":$f" | python "$here/intel_patch.py" > "$tmp/ci.yml"
  blob=$(git hash-object -w --path="$f" "$tmp/ci.yml")
  git update-index --add --cacheinfo 100644,$blob,$f
fi
c=$(git commit-tree "$(git write-tree)" -p HEAD -m "暫用：工作資料夾快照，Linux 與 macOS 一起驗，用完刪分支")
bash "$(git rev-parse --show-toplevel)/.vibe/batch-1228/check.sh" "$c" || exit 1  # 本機沒過就不推
git push -q origin "$c:refs/heads/$1" ${2:-} 2>&1 | grep -v '^remote' || true
echo "pushed $c -> $1"
