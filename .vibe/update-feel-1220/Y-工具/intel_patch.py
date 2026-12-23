"""把 ios-native-ci.yml 改成在 Intel 機器跑（arm64 排不到時用）。標準輸入進、標準輸出出。ci_snap.sh 在用。"""
import sys

text = sys.stdin.buffer.read().decode("utf-8")


def swap(old, new):
    global text
    assert text.count(old) == 1, old
    text = text.replace(old, new)


swap("runs-on: macos-26", "runs-on: macos-15-intel")
swap("timeout-minutes: 30", "timeout-minutes: 90")
swap(
    "      - uses: actions/checkout@v4\n\n      - name: 安裝 XcodeGen",
    "      - uses: actions/checkout@v4\n\n      - name: 選 Xcode 26\n        working-directory: .\n"
    '        run: echo "DEVELOPER_DIR=$(ls -d /Applications/Xcode_26*.app | sort -V | tail -1)'
    '/Contents/Developer" >> "$GITHUB_ENV"\n\n      - name: 安裝 XcodeGen',
)
sys.stdout.buffer.write(text.encode("utf-8"))
