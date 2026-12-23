#!/bin/bash
# 模擬器截圖走查：把開發版裝進模擬器，一個情境一個情境開起來截圖。沒有 Mac 時由雲端跑（ios-native-ci.yml）。
# 用法：scripts/screens.sh <Douzhang.app 的路徑> <截圖要放的資料夾>
# 每個情境：造一份狀態檔 → 用環境變數叫 app 讀那份、停在哪一頁（App/LaunchOptions.swift，只有開發版讀得到）→ 等畫面穩定 → 截圖。
set -euo pipefail

APP="$1"
OUT="$2"
BUNDLE="org.domyweb.douzhang"
HERE="$(cd "$(dirname "$0")" && pwd)"
WORK="$(mktemp -d)"
mkdir -p "$OUT"

UDID="$(xcrun simctl list devices available -j | python3 -c '
import json, sys
devices = json.load(sys.stdin)["devices"]
for runtime in sorted(devices, reverse=True):
    for device in devices[runtime]:
        if device["name"] == "iPhone 17":
            print(device["udid"])
            raise SystemExit
')"
echo "模擬器：$UDID"
xcrun simctl boot "$UDID" 2>/dev/null || true
xcrun simctl bootstatus "$UDID" -b
xcrun simctl install "$UDID" "$APP"

# 名字  狀態  哪一頁  番茄架看什麼  深色還是淺色
shots=(
  "01-home-empty      empty  home      day    light"
  "02-home-idle       idle   home      day    light"
  "03-home-focus      focus  home      day    light"
  "04-home-rest       rest   home      day    light"
  "05-bell            bell   home      day    light"
  "06-rack-empty      empty  rack      day    light"
  "07-rack-day        idle   rack      day    light"
  "08-rack-three      idle   rack      three  light"
  "09-rack-week       idle   rack      week   light"
  "10-rack-month      idle   rack      month  light"
  "11-rack-stats      idle   rack      stats  light"
  "12-settings        idle   settings  day    light"
  "13-home-idle-dark  idle   home      day    dark"
  "14-home-focus-dark focus  home      day    dark"
  "15-rack-day-dark   idle   rack      day    dark"
  # 分析頁驗證用的三份假使用者（make_users.py）：第 5 天、第 3 週、斷了一陣子回來。各拍鈴響頁與分析
  "16-day5-bell       user-day5-bell   home  day    light"
  "17-day5-stats      user-day5        rack  stats  light"
  "18-week3-bell      user-week3-bell  home  day    light"
  "19-week3-stats     user-week3       rack  stats  light"
  "20-back-bell       user-back-bell   home  day    light"
  "21-back-stats      user-back        rack  stats  light"
  # 付費頁：模擬器沒有測試商店，拍到的是正在讀價格或讀不到價格，截圖裡不會有金額
  "22-full            idle   full      day    light"
  "23-full-dark       idle   full      day    dark"
  # 番茄架左上選單打開（12-13 照抄蒜日子）
  "24-rack-menu       idle   rack      menu   light"
  # 主題頁（12-13 配色改用蒜日子七套）
  "25-theme           idle   theme     day    light"
  "26-settings-dark   idle   settings  day    dark"
  # 設定 → 番茄工作法 推進去的那頁（12-13 晚上：設定只留一列）
  "27-rhythm          idle   rhythm    day    light"
  "28-rhythm-dark     idle   rhythm    day    dark"
  # 分析捲到最下面：這兩週記了什麼、作廢的原因
  "29-rack-stats-end  idle   rack      stats-end  light"
  # 計時中走了八成多：番茄和外圈轉成橘黃（12-13 晚上 M：固定綠→黃→紅）
  "30-home-focus-late focus-late  home  day    light"
  # 設定捲到「資料」那區：匯出、匯入、清除（上架第 7 張）。iCloud 那列要買了才列，模擬器沒買，所以拍不到
  "31-settings-data   idle   settings-data  day  light"
  # 更新提示模組：有新版本那張卡、更新後的「新功能」頁（WhatsNewNotes 這一版寫的字；沒寫才是示範文字）
  "32-update-offer    idle   update-offer   day  light"
  "33-update-new      idle   update-new     day  light"
  "34-update-offer-dark idle update-offer   day  dark"
  # 部落（遊戲層「神之意志」）。12-23 起待機後面是迷霧地圖，部落要從左上打開整頁（tribe-cover）；
  # 01、02、13 看到的是還沒出過門的地圖。
  # 蓋了幾樣、一個工地、農耕時代開三排（make_state 的 tribe-v2 直接寫 tribe.v2.json）
  "35-tribe-built       tribe-v2  tribe-cover  day  light"
  "36-tribe-built-dark  tribe-v2  tribe-cover  day  dark"
  # 舊存檔（tribe.v1.json）升級後自動擺好、青銅時代開四排
  "37-tribe-bronze      tribe  tribe-cover  day  light"
  "38-tribe-bronze-dark tribe  tribe-cover  day  dark"
  # 右上角時代鈕打開的日記半頁
  "39-tribe-diary       tribe  tribe-diary  day  light"
  # 點地開的半頁三種：空地的選單、蓋到一半、蓋好的
  "40-tribe-menu        tribe-v2  tribe-plot-3  day  light"
  # 只收過一顆：休息畫面那張卡講部落點起了營火
  "41-rest-first        rest-first  home   day  light"
  "42-tribe-site        tribe-v2  tribe-plot-1  day  light"
  "43-rest-dark         rest        home   day  dark"
  "44-tribe-done        tribe-v2  tribe-plot-0  day  light"
  # 村民定格在舉手那一格、地上有光點
  "45-tribe-worship     tribe-v2  tribe-worship  day  light"
  # 休息時從那張卡打開的整頁部落
  "46-tribe-cover       rest  tribe-cover  day  light"
  # 設定裡把部落關掉：首頁沒有地圖、底板、左右上角的膠囊（名字 -plain 結尾的前後會改開關再還原，見下面）
  "47-home-plain        idle  home  day  light"
  # 計時中後面也是部落、天色跟著進度變亮（12-22 第二批）：剛開始太陽剛冒頭、清晨色；快到點太陽快到位。
  # 看時間與標籤壓在天空上、最下面那排圓鈕的小字壓在地面上清不清楚
  "48-focus-dawn        tribe-dawn  home  day  light"
  "49-focus-noon        tribe-noon  home  day  light"
  "50-focus-dawn-dark   tribe-dawn  home  day  dark"
  # 兩隻精怪都還在出沒：在兩排地中間走，不擋字
  "51-tribe-spirits     tribe-spirits  tribe-cover  day  light"
  # 半頁「這幾顆番茄蓋的」那一區看 44-tribe-done（蓋好的）與 42-tribe-site（蓋到一半），不另外拍
  # 部落第三批（12-22）：鐵器、城邦兩個新時代，地面排五排、六排，每條線多第 4、5 棟。
  # 鐵器（約 230 小時）：五排都有蓋、兩棟第 4 棟、第 6 排還沒開。看六排排不排得下、鐵器的天地、四種村民
  "52-tribe-iron        tribe-iron  tribe-cover  day  light"
  "53-tribe-iron-dark   tribe-iron  tribe-cover  day  dark"
  # 城邦（約 520 小時）：六排蓋了八成、三棟第 5 棟、六位神都有。看高房子蓋到後面那排好不好看
  "54-tribe-city        tribe-city  tribe-cover  day  light"
  "55-tribe-city-dark   tribe-city  tribe-cover  day  dark"
  # 城邦點一塊空地（第 9 塊）：選單裡要有第 4 棟（學習的渾天儀）與第 5 棟（運動的凱旋門）的名字與價錢
  "56-tribe-city-menu   tribe-city  tribe-plot-9  day  light"
  # 城邦點蓋好的第 5 棟（第 8 塊，工作的大熔爐）：20 格高的圖示沒被切、「這幾顆番茄蓋的」那一區
  "57-tribe-tall        tribe-city  tribe-plot-8  day  light"
  # 城邦、計時中走了一半：城邦的清晨色，時間與標籤壓在天空上清不清楚
  "58-focus-city        tribe-city-focus  home  day  light"
  # 設定 → 支援對話推進去的「我的回報」清單：還沒送過訊息時不連網，是空的那一頁
  "59-support-chat      idle  support  day  light"
  # 迷霧地圖（12-23）。情境在 make_state.py 的 trip-*，頁名在 LaunchOptions.TripShot
  # 第一次打開：四周都是霧，家旁邊看得到動靜
  "60-land-new          trip-new    home  day  light"
  # 走了 10 趟：霧跟地分得開、腳印、帳篷；底板的字壓得清不清楚
  "61-land-walk         trip-walk   home  day  light"
  "62-land-walk-dark    trip-walk   home  day  dark"
  # 選了遠的目標：目標框、虛線、「還要走幾格」
  "63-land-aim          trip-aim    home  day  light"
  # 看整張
  "64-land-whole        trip-walk   trip-whole  day  light"
  "65-land-whole-dark   trip-walk   trip-whole  day  dark"
  # 計時中：遠遠的人影走到中間、村裡只剩一個顧火
  "66-trip-focus        trip-focus  home  day  light"
  # 休息的見聞卡：固定的發現、腳印、平地搭帳篷、一趟兩格的第一格與第二格、不到 10 分紮營、第一趟
  "67-rest-find         trip-find   home  day  light"
  "68-rest-find-dark    trip-find   home  day  dark"
  "69-rest-track        trip-track  home  day  light"
  "70-rest-base         trip-base   home  day  light"
  "71-rest-pair         trip-pair   home  day  light"
  "72-rest-second       trip-pair   trip-rest-second  day  light"
  "73-rest-camp         trip-camp   home  day  light"
  "74-rest-trip-first   trip-first  home  day  light"
  # 提問：休息的卡片、選好之後看得到什麼、「有人找你」的半頁
  "75-rest-ask          trip-find   trip-rest-ask    day  light"
  "76-rest-reply        trip-find   trip-rest-reply  day  light"
  "77-trip-ask          trip-walk   trip-ask  day  dark"
  # 湊東西：清單與提示、湊成、沒湊成（還剩一次）
  "78-rest-mix          trip-mix    trip-rest-mix   day  light"
  "79-rest-made         trip-mix    trip-rest-made  day  light"
  "80-rest-flop         trip-mix    trip-rest-flop  day  dark"
  # 東西那頁，與從那頁湊
  "81-things            trip-walk   trip-things      day  light"
  "82-things-mix        trip-walk   trip-things-mix  day  light"
  # 地圖走完：待機、整張、24 樣都在的東西頁
  "83-land-done         trip-done   home        day  light"
  "84-land-done-whole   trip-done   trip-whole  day  light"
  "85-things-done       trip-done   trip-things  day  dark"
  # 最大字級（名字 -huge 結尾的前後會改字級再還原）：地圖至少三排、倒數與「回來了」都在
  "86-land-huge         trip-walk   home  day  light"
  "87-rest-huge         trip-find   home  day  light"
  # 走了 10 趟之後把部落關掉：沒有地圖，版面回到關掉的樣子
  "88-land-plain        trip-walk   home  day  light"
  # 部落接上地圖（12-23）。情境在 make_state.py 的 link-*
  # 用物資半頁：剛好夠第一間草屋；只有 25 份、每一列都寫「還差幾份」；一位客人在等、好幾個據點
  "89-spend-hut         link-hut    tribe-spend   day  light"
  "90-spend-short       trip-first  tribe-spend   day  light"
  "91-spend-guest       link-guest  tribe-spend   day  light"
  # 空地的選單最上面有「村民想到的」（湊成卡那一行「想到新的蓋法」看 79-rest-made）
  "92-craft-menu        link-craft  tribe-plot-3  day  light"
  # 點霧裡的動靜：會說配手上什麼剛好，旁邊有小「＋」
  "93-land-match        link-craft  trip-match    day  light"
  # 客人站在營火旁等，頭上的泡泡跟有問題要問的村民分得開
  "94-tribe-guest       link-guest  tribe-cover   day  light"
  # 地圖上有草屋、石頭屋、亮著的格子；沒點那格時底板那行怎麼講
  "95-land-camps        link-guest  home          day  light"
  "96-land-camps-dark   link-guest  trip-whole    day  dark"
  # 點了亮著的那格
  "97-land-lit          link-guest  trip-lit      day  light"
  # 見聞卡：第二隊走開的那格、拿到客人的東西、霧散光的一趟（這趟剛到一位客人、有多搬）
  "98-rest-team         link-team   trip-rest-second  day  light"
  "99-rest-goody        link-goody  home          day  light"
  "100-rest-clear       link-clear  home          day  light"
  # 部落很滿：九棟建築、14 樣客人的東西、兩位客人在等。看擋不擋點地、順不順眼
  "101-tribe-full       link-full   tribe-cover   day  light"
  "102-tribe-full-dark  link-full   tribe-cover   day  dark"
  # 點蓋好的建築（推車棚）：名字、效果、拆掉退多少
  "103-craft-done       link-full   tribe-plot-6  day  light"
  # 人很多的時候在拜。朝天空拜與那句話只有真的花了才有，這張是朝第一棟定格的
  "104-worship-full     link-full   tribe-worship  day  light"
  # 日記裡蓋建築、改據點、招待、拿到東西
  "105-diary-full       link-full   tribe-diary   day  light"
  # 兩位都來過了、據點都是石頭屋、還有乾糧那一列
  "106-spend-full-dark  link-full   tribe-spend   day  dark"
  # 全部走完、據點都是石頭屋的整張地圖
  "107-land-full        link-full   trip-whole    day  light"
  "108-rest-goody-dark  link-goody  home          day  dark"
  # 最大字級：用物資、空地的選單、客人東西的見聞卡、很滿的部落
  "109-spend-huge       link-guest  tribe-spend   day  light"
  "110-craft-menu-huge  link-craft  tribe-plot-3  day  light"
  "111-rest-goody-huge  link-goody  home          day  light"
  "112-tribe-full-huge  link-full   tribe-cover   day  light"
  # 花完物資：全部的人朝天空拜，上面那句話
  "113-rejoice          link-guest  tribe-rejoice  day  light"
)

for shot in "${shots[@]}"; do
  read -r name scenario page rack look <<<"$shot"
  # 只重拍其中幾張：SHOTS_ONLY='^(95|97)-'
  [[ "$name" =~ ${SHOTS_ONLY:-.} ]] || continue
  # 部落的開關存在 UserDefaults（tribe.isOn）：只有 -plain 的關掉，拍完刪掉還原成預設的開
  if [[ "$name" == *-plain ]]; then
    xcrun simctl spawn "$UDID" defaults write "$BUNDLE" tribe.isOn -bool NO
  fi
  if [[ "$scenario" == user-* ]]; then
    # 假使用者：順便把這一份該出現的字（標準答案）跟截圖放在一起
    python3 "$HERE/make_users.py" "${scenario#user-}" "$WORK/$name" >/dev/null
    cp "$WORK/$name/expected.json" "$OUT/$name.expected.json"
  else
    python3 "$HERE/make_state.py" "$scenario" "$WORK/$name"
  fi
  xcrun simctl ui "$UDID" appearance "$look"
  if [[ "$name" == *-huge ]]; then
    xcrun simctl ui "$UDID" content_size accessibility-extra-extra-extra-large
  fi
  SIMCTL_CHILD_DOUZHANG_DATA_DIR="$WORK/$name" \
    SIMCTL_CHILD_DOUZHANG_PAGE="$page" \
    SIMCTL_CHILD_DOUZHANG_RACK="$rack" \
    xcrun simctl launch "$UDID" "$BUNDLE" >/dev/null
  sleep 6
  # 打開後還要自己再開一層的（半頁、整頁、推進去的頁）：雲端模擬器慢的時候 6 秒還沒開完，
  # 12-22 那一輪 25、27、33、39、40、42 都拍到「還沒開」。先留一張 6 秒的（.early.png）再多等一次才拍正式的：
  # early 沒開、正式的有開＝只是慢；兩張都沒開＝真的開不了，要回頭查 app
  case "$page" in
    tribe-* | trip-* | theme | rhythm | full | update-* | settings-data | support)
      xcrun simctl io "$UDID" screenshot "$OUT/$name.early.png" >/dev/null
      sleep 6
      ;;
  esac
  xcrun simctl io "$UDID" screenshot "$OUT/$name.png" >/dev/null
  # 整片空白的不到 90 KB（有東西的都在 120 KB 以上）：app 還沒開完，多等再拍，最多四次
  for _ in 1 2 3 4; do
    [ "$(stat -f%z "$OUT/$name.png")" -lt 90000 ] || break
    sleep 5
    xcrun simctl io "$UDID" screenshot "$OUT/$name.png" >/dev/null
  done
  xcrun simctl terminate "$UDID" "$BUNDLE" || true
  if [[ "$name" == *-plain ]]; then
    xcrun simctl spawn "$UDID" defaults delete "$BUNDLE" tribe.isOn || true
  fi
  if [[ "$name" == *-huge ]]; then
    xcrun simctl ui "$UDID" content_size large
  fi
  echo "截好 $name"
done
xcrun simctl ui "$UDID" appearance light
