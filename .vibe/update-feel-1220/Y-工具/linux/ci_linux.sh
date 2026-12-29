# 用法：bash ci_linux.sh <暫用分支名> [-f]。從目前 HEAD 做一個只換 workflow 的 commit，推到暫用分支；工作資料夾不動
set -e
cd "$(dirname "$0")"
here=$(pwd); cd "$(git rev-parse --show-toplevel)"
tmp=$(mktemp -d); export GIT_INDEX_FILE="$tmp/index"
git read-tree HEAD
git update-index --force-remove .github/workflows/ios-native-ci.yml
blob=$(git hash-object -w "$here/linux.yml")
git update-index --add --cacheinfo 100644,$blob,.github/workflows/linux.yml
c=$(git commit-tree "$(git write-tree)" -p HEAD -m "暫用：Linux 先驗格式、規矩與規則層，用完刪分支")
bash "$(git rev-parse --show-toplevel)/.vibe/batch-1228/check.sh" "$c" || exit 1  # 本機沒過就不推
git push -q origin "$c:refs/heads/$1" ${2:-} 2>&1 | grep -v '^remote' || true
echo "pushed $c -> $1"
