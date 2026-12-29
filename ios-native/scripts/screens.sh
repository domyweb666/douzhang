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

# 名字  狀態  哪一頁  地窖看什麼  深色還是淺色
# 「地窖看什麼」只有 rack 那一頁讀：stats 是倉庫（stats-end 捲到最下面、stats-rares 停在「村民帶回來的」），其他都是日記：
# day 停在最上面、day-14 捲到 14 天前、month 是整個月（month-1 上個月）。
# 編號拿來對文件，定了不挪：不拍的那個號碼換成別的內容，新的往後面加
shots=(
  "01-home-empty      empty  home      day    light"
  "02-home-idle       idle   home      day    light"
  "03-home-focus      focus  home      day    light"
  "04-home-rest       rest   home      day    light"
  "05-bell            bell   home      day    light"
  "06-rack-empty      empty  rack      day    light"
  "07-rack-day        idle   rack      day    light"
  # 日記的整個月（GG5）：這個月、有蓋好東西的、那條線多的。原本這三號是 3 天、週、月，GG4 起都跟 07 一樣
  "08-month           idle      rack   month  light"
  "09-month-built     tribe-v2  rack   month  light"
  "10-month-tree      tree-mid  rack   month  light"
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
  # 整個月，部落關掉：沒有小圖、換到幾份、換什麼（原本這號是左上選單，GG4 起沒有了）
  "24-month-plain     idle   rack      month  light"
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
  # 部落（遊戲層「神之意志」）。12-24 起待機後面換回部落，01、02、13 直接看得到；
  # tribe-cover 是休息那張卡打開的整頁部落，這幾張留著看整頁的排法。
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
  # 設定裡把部落關掉：首頁沒有部落、物資列、左右上角的膠囊（名字 -plain 結尾的前後會改開關再還原，見下面）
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
  # 地圖 12-24 退場（CC 規格）、12-28 刪掉。
  # 留一份很滿的舊存檔看讀不讀得進來：九棟地圖建築自動拆掉、物資退回來、日記沒有地圖的紀錄
  "60-retire-home       old-trips   home         day  light"
  "61-retire-diary      old-trips   tribe-diary  day  light"
  # 科技樹（12-24）。情境要 make_state.py 有 tree-first、tree-mid、tree-join、tree-all、tree-rest；沒有的那幾張會跳過
  # 首頁兩態右上有「科技樹」
  "62-home-idle-tree    tree-mid    home         day  light"
  "63-home-rest-tree    rest        home         day  light"
  # 空地清單有「要先學會」那一列（第 3 塊是空地）；蓋好的房子寫它開出什麼
  "70-tribe-menu-learn  tree-mid    tribe-plot-3 day  light"
  "71-tribe-done-opened tribe-city  tribe-plot-8 day  light"
  # 選地模式：待機在首頁選；休息時樹頁收好才開整頁部落（三層接起來那條路）
  "72-tribe-planting    tree-mid    tribe-planting  day  light"
  "73-rest-planting     tree-rest   tribe-planting  day  light"
  # 祭典全部點過的部落
  "74-tribe-shows       tree-all    home         day  light"
  "75-tribe-shows-dark  tree-all    home         day  dark"
  # 換物資半頁（要學會以物易物）
  "76-swap-sheet        tree-all    tribe-swap   day  light"
  # 介面改版 DD2（12-24）：首頁三態換成像素介面。原本的 02、03、04、13、14、43、47、48、49、62、63 照舊拍
  # 最大字級：待機（物資條排成三格、牌子兩顆）、專注中、休息
  "77-home-idle-huge    tree-mid    home         day  light"
  "78-home-focus-huge   focus       home         day  light"
  "79-home-rest-huge    rest        home         day  light"
  # 部落關掉的專注中與休息：後面只鋪紙，沒有物資條、牌子、換幾份那一行
  "80-focus-plain       focus       home         day  light"
  "81-rest-plain        rest        home         day  light"
  # 像素樣本頁（DD1；設定頁自己開那張半頁）：淺色、深色
  "82-pixel-sample      idle        pixel-sample day  light"
  "83-pixel-sample-dark idle        pixel-sample day  dark"
  # 介面改版 DD8（12-24）：DD3 到 DD7 換皮之後缺的。前面的 05–11、15–29、31、33、35–46、56、57、64–76 照舊拍，直接變新樣子
  # DD3 半頁：地塊三張（空地的選單、蓋到一半、蓋好的）各一張深色；「蓋什麼」最大字級（有「要先學會」那一列的）
  "84-tribe-menu-dark   tribe-v2    tribe-plot-3 day  dark"
  "85-tribe-site-dark   tribe-v2    tribe-plot-1 day  dark"
  "86-tribe-done-dark   tribe-v2    tribe-plot-0 day  dark"
  "87-tribe-menu-huge   tree-mid    tribe-plot-3 day  light"
  # 首頁土層那排鈕開的半頁（頁名 home-*，跟用手點同一條路）：待機的背景音、選標籤；計時中的「結束這趟」
  "88-home-sound        idle        home-sound   day  light"
  "89-home-tag          idle        home-tag     day  light"
  "90-home-end          focus       home-end     day  light"
  # 鈴響：深色、最大字級、部落關掉（後面只鋪紙、大數字寫這趟的長度、沒有倉庫那一行）
  "91-bell-dark         bell        home         day  dark"
  "92-bell-huge         bell        home         day  light"
  "93-bell-plain        bell        home         day  light"
  # 延長過的一趟：左上那一行多「＋15」、沒有「再做一下」那一排；主按鈕滿寬；部落同 tribe-v2
  "94-bell-flow         bell-flow   home         day  light"
  # DD6 設定：最上面那一頁最大字級；成就卡最下面那一列開的「所有成就」
  "96-settings-huge     idle        settings     day  light"
  "97-achievements      idle        achievements day  light"
  # DD7 紀錄：月、分析各一張深色；分析最大字級
  "98-month-dark        tree-mid    rack         month  dark"
  "99-rack-stats-dark   idle        rack         stats  dark"
  "100-rack-stats-huge  idle        rack         stats  light"
  # 有學技術的那一份看天檢視：方塊右邊的「+N」與「這天換到」那一列。day-14 是 14 天前
  # （那天固定兩趟；「今天」那幾筆雲端在 UTC 清晨跑時是空的），再一張最大字級
  "101-rack-day-got     tree-mid    rack         day-14 light"
  "102-rack-day-huge    tree-mid    rack         day-14 light"
  # 整個月最大字級（原本這號是月曆的當天面板，GG4 起沒有了）
  "103-month-huge       tree-mid    rack         month  light"
  # DD3 剩下的半頁：在做什麼（待機）、記一筆與作廢的原因（計時中）、點大時間開的整頁刻度尺
  "104-home-doing       idle        home-doing   day  light"
  "105-home-note        focus       home-note    day  light"
  "106-home-void        focus       home-void    day  light"
  "107-home-dial        idle        home-dial    day  light"
  # 小工具（12-25）：樣本頁最下面那一區照實際大小畫桌面小的、中的與鎖定畫面的。
  # 用蓋了幾樣的那一份，中的那張的窗裡才有房子
  "108-widget-sample      tribe-v2  widget-sample  day  light"
  "109-widget-sample-dark tribe-v2  widget-sample  day  dark"
  # 新手的前兩趟：村民帶路（12-25）。第一次打開、收下第一趟的休息、點地只列一樣的選單、第一樣蓋好、深色
  "110-guide-first      empty       home         day  light"
  "111-guide-rest       rest-first  home         day  light"
  "112-guide-menu       rest-first  tribe-plot-1 day  light"
  "113-guide-built      rest-built  home         day  light"
  "114-guide-rest-dark  rest-first  home         day  dark"
  # 鈴響跟計時中同一個畫面（12-25）：有筆記的農耕部落（「今天」那條兩行）、城邦（六排，那條別蓋太多）、
  # 響了很久才回來（多一行、主按鈕是「收下這趟」）
  "115-bell-farm        bell-farm   home         day  light"
  "116-bell-city        bell-city   home         day  light"
  "117-bell-late        bell-late   home         day  light"
  # GG7 走查（12-26）：地窖那一輪缺的。整個月：很滿的上個月、沒有紀錄的月
  "118-month-full       tribe-city  rack         month-1  light"
  "119-month-none       idle        rack         month-9  light"
  # 部落關掉的日記、倉庫、行囊、選標籤
  "120-diary-plain      idle        rack         day    light"
  "121-store-plain      idle        rack         stats  light"
  "122-pack-plain       idle        settings     day    light"
  "123-tag-plain        idle        home-tag     day    light"
  # 選標籤（這趟為誰專注）與貼紙的深色、最大字級；首頁有「下一樣」那一顆的深色
  "124-tag-dark         tree-mid    home-tag     day    dark"
  "125-tag-huge         tree-mid    home-tag     day    light"
  "126-stickers-dark    idle        achievements day    dark"
  "127-stickers-huge    idle        achievements day    light"
  "128-home-goal-dark   tree-mid    home         day    dark"
  # 收下祭拜（HH，12-26）定格：物資剛落地、第一拜額頭貼地（光圈往外散）、起身物資跳進地窖。
  # 石器 1 人、農耕、城邦 8 人各至少一張，加一張深色
  "129-kneel-stone-land  rest-first  tribe-kneel-land   day  light"
  "130-kneel-farm-land   tribe-v2    tribe-kneel-land   day  light"
  "131-kneel-farm-down   tribe-v2    tribe-kneel-down   day  light"
  "132-kneel-city-down   tribe-city  tribe-kneel-down   day  light"
  "133-kneel-city-store  tribe-city  tribe-kneel-store  day  light"
  "134-kneel-farm-dark   tribe-v2    tribe-kneel-down   day  dark"
  # +N 剛碎成光點那一刻
  "135-kneel-farm-chips  tribe-v2    tribe-kneel-chips  day  light"
  # 收下後換頁換到一半：太陽在弧線終點與大時間中間、雲半淡，物資條滑到一半（物資條用它自己滑到一半那一刻，
  # 真的跑的時候它比太陽早停好）
  "136-kneel-farm-turn   tribe-v2    tribe-kneel-turn   day  light"
  # 蓋房子（HH）定格：最高的那一棟疊到一半（架子、離地的那一層、灰）、蓋好閃一下、村民輪流跳起來
  "137-raise-farm-stack  tribe-v2    tribe-raise-stack  day  light"
  "138-raise-farm-flash  tribe-v2    tribe-raise-flash  day  light"
  "139-raise-farm-hop    tribe-v2    tribe-raise-hop    day  light"
  # 整頁部落（休息打開的那一頁）與深色
  "140-raise-cover-stack  tree-rest  tribe-raise-stack  day  light"
  "141-raise-cover-hop    tree-rest  tribe-raise-hop    day  light"
  "142-raise-farm-dark    tribe-v2   tribe-raise-stack  day  dark"
  # 按開始（II 第二批，12-26）定格：0.45 秒太陽快沉完、天色是暮色；0.95 秒弧線的點冒到一半多、太陽剛從左邊升起
  "143-sunup-farm-fall   tribe-dawn        tribe-sunup-fall  day  light"
  "144-sunup-farm-rise   tribe-dawn        tribe-sunup-rise  day  light"
  "145-sunup-city-rise   tribe-city-focus  tribe-sunup-rise  day  light"
  "146-sunup-farm-dark   tribe-dawn        tribe-sunup-fall  day  dark"
  # 換時代（II 丙）定格，字是第幾秒的一百倍：0.75 舊的沉到一半、1.4 新的顏色擴到一半、2.3 新的牆立到一半、
  # 3.45 最大的一座落定而且布條剛展開、4.0 全村歡呼加煙火。農耕換青銅、鐵器換城邦、深色、最大字級、減少動態的布條
  "150-epoch-bronze-075  era-bronze  tribe-epoch-75     day  light"
  "151-epoch-bronze-140  era-bronze  tribe-epoch-140    day  light"
  "152-epoch-bronze-230  era-bronze  tribe-epoch-230    day  light"
  "153-epoch-bronze-345  era-bronze  tribe-epoch-345    day  light"
  "154-epoch-bronze-400  era-bronze  tribe-epoch-400    day  light"
  "155-epoch-city-140    era-city    tribe-epoch-140    day  light"
  "156-epoch-city-345    era-city    tribe-epoch-345    day  light"
  "157-epoch-dark        era-bronze  tribe-epoch-400    day  dark"
  "158-epoch-huge        era-bronze  tribe-epoch-400    day  light"
  "159-epoch-still       era-bronze  tribe-epoch-still  day  light"
  # 下地窖（II 乙）定格：走到四成（土層的鈕正要換成地窖的牌子）、八成五（兩層接起來沒有縫、沒有第二條草地）、
  # 停下來正在掉土（頂上的草地是現在那個時代的顏色）。農耕、城邦、深色、部落關掉、最大字級
  "160-cellar-farm-40     tribe-v2   cellar-40      day  light"
  "161-cellar-farm-85     tribe-v2   cellar-85      day  light"
  "162-cellar-farm-dust   tribe-v2   cellar-crumbs  day  light"
  "163-cellar-city-40     tribe-city cellar-40      day  light"
  "164-cellar-city-85     tribe-city cellar-85      day  light"
  "165-cellar-city-dust   tribe-city cellar-crumbs  day  light"
  "166-cellar-dark        tribe-v2   cellar-85      day  dark"
  "167-cellar-plain       idle       cellar-40      day  light"
  "168-cellar-huge        tribe-v2   cellar-85      day  light"
  # 鎖定畫面那張卡「夜裡的營火」（12-27）：樣本頁照實際大小畫專注中、到了、休息完三態與動態島展開。
  # 顏色是固定的：淺色、深色兩張的卡片要一模一樣；再一張最大字級
  "169-live-sample       idle  live-sample  day  light"
  "170-live-sample-dark  idle  live-sample  day  dark"
  "171-live-sample-huge  idle  live-sample  day  light"
  # 開包（KK，12-28）的樣本頁：真的場景上定格。鈴響時舉著籃子、四級光、字母剛蓋到、面板、
  # S 的輪著閃、亮相、三行、都拿過了的；深色、最大字級；技術那一行加上後面跪著的村民。215–229 留給首頁接好的
  "200-sack-bell         tribe-v2    sack-sample-A-bell    day  light"
  "201-sack-C-tier       tribe-v2    sack-sample-C-tier    day  light"
  "202-sack-C-hit        tribe-v2    sack-sample-C-hit     day  light"
  "203-sack-C-end        tribe-v2    sack-sample-C-end     day  light"
  "204-sack-B-tier       tribe-v2    sack-sample-B-tier    day  light"
  "205-sack-B-end        tribe-v2    sack-sample-B-end     day  light"
  "206-sack-A-tier       tribe-v2    sack-sample-A-tier    day  light"
  "207-sack-S-tier       tribe-city  sack-sample-S-tier    day  light"
  "208-sack-S-roll       tribe-city  sack-sample-S-roll    day  light"
  "209-sack-S-rare       tribe-city  sack-sample-S-rare    day  light"
  "210-sack-S-end        tribe-city  sack-sample-S-end     day  light"
  "211-sack-S-done       tribe-city  sack-sample-S-done    day  light"
  "212-sack-A-end-dark   tribe-v2    sack-sample-A-end     day  dark"
  "213-sack-S-end-huge   tribe-v2    sack-sample-S-tech    day  light"
  "214-sack-A-kneel      tribe-v2    sack-sample-A-kneel   day  light"
  # 首頁真的收下那一趟（KK 接線）：等級從紀錄算，最後那一趟是哪一級看情境的名字
  "215-home-sack-bell       bell-farm    home                day  light"
  "216-home-sack-A-tier     sack-a       tribe-sack-A-tier   day  light"
  "217-home-sack-A-end      sack-a       tribe-sack-A-end    day  light"
  "218-home-sack-S-end      sack-s       tribe-sack-S-end    day  light"
  "219-home-sack-A-kneel    sack-a       tribe-sack-A-kneel  day  light"
  "220-home-sack-rest       sack-a       home                day  light"
  "221-home-sack-idle       sack-a-idle  tribe-sack-A-end    day  light"
  "222-home-sack-dark       sack-a       tribe-sack-A-end    day  dark"
  "223-home-sack-huge       sack-s       tribe-sack-S-end    day  light"
  "224-diary-sack           sack-a       rack                day  light"
  "225-diary-sack-dark      sack-a       rack                day  dark"
  "226-diary-sack-huge      sack-a       rack                day-0  light"
  "227-store-rares          sack-a       rack                stats-end  light"
  "228-store-rares-huge     sack-a       rack                stats-rares  light"
  "229-home-sack-C-end      sack-c       tribe-sack-C-end    day  light"
  # 動畫第 3 批（12-28）：雲與樹梢定格在固定的幾秒（tribe-air-秒數）。三張同一個部落，
  # 0 秒在原位、樹直的；30.4 秒雲往左飄了 6 格、最左邊那棵樹往右歪一格；31 秒那棵往左歪
  "230-air-farm-0        tribe-v2   tribe-air-0      day  light"
  "231-air-farm-30       tribe-v2   tribe-air-30.4   day  light"
  "232-air-farm-31       tribe-v2   tribe-air-31     day  light"
  "233-air-city-dark     tribe-city tribe-air-30.4   day  dark"
  # 整頁部落的雲橫著飄過整個天空；按開始 0.12 秒，雲從飄到的地方淡掉
  "234-air-cover         tree-rest  tribe-air-90     day  light"
  "235-air-sunup-fade    tribe-dawn tribe-sunup-fade day  light"
  # 祭典一種一種看：房子掛燈透光、燈籠、營火與火星與螢火、天上的（極光、彩虹、風箏不壓到字與鈕）
  "236-show-glow         tree-all   tribe-show-glow  day  light"
  "237-show-glow-dark    tree-all   tribe-show-glow  day  dark"
  "238-show-lamps        tree-all   tribe-show-lamps day  light"
  "239-show-lamps-dark   tree-all   tribe-show-lamps day  dark"
  "240-show-fire         tree-all   tribe-show-fire  day  light"
  "241-show-fire-dark    tree-all   tribe-show-fire  day  dark"
  "242-show-sky          tree-all   tribe-show-sky   day  light"
  "243-show-sky-dark     tree-all   tribe-show-sky   day  dark"
  "244-show-sky-focus    tree-all-focus tribe-show-sky day light"
  # 換物資選份數：10 份、最多、大多不夠換；最大字級兩張
  "245-swap-ten          tree-all   tribe-swap-ten   day  light"
  "246-swap-most         tree-all   tribe-swap-most  day  light"
  "247-swap-short        tree-low   tribe-swap       day  light"
  "248-swap-most-huge    tree-all   tribe-swap-most  day  light"
  "249-swap-short-huge   tree-low   tribe-swap       day  light"
  # 週報月報（12-28）：倉庫的神諭卡點開那一頁。「地窖看什麼」寫哪一張：paid 是買了、free 是沒買；
  # paid-2 往回翻兩張、paid-month 翻到最近一張有「上個月」的；結尾 -end 停在最下面
  "250-weekly-paid        week-plain  weekly  paid            light"
  "251-weekly-free        week-plain  weekly  free            light"
  "252-weekly-few         week-few    weekly  paid            light"
  "253-weekly-back        week-back   weekly  paid            light"
  "254-weekly-month       week-plain  weekly  paid-month      light"
  "255-weekly-month-end   week-plain  weekly  paid-month-end  light"
  "256-weekly-dark        week-plain  weekly  paid            dark"
  "257-weekly-month-dark  week-plain  weekly  paid-month-end  dark"
  "258-weekly-huge        week-plain  weekly  paid            light"
  "259-weekly-end-huge    week-plain  weekly  paid-month-end  light"
  "260-weekly-free-huge   week-plain  weekly  free            light"
  "261-weekly-plain       week-plain  weekly  paid            light"
  "262-weekly-parts       week-plain  weekly  paid-2          light"
  "263-weekly-voids       week-plain  weekly  paid-3          light"
  "264-weekly-free-dark   week-plain  weekly  free            dark"
  # 倉庫的入口那張卡，部落開著與關掉（關掉叫「週報」）
  "265-weekly-door        week-plain  rack    stats-end       light"
  "266-weekly-door-plain  week-plain  rack    stats-end       light"
  # 匯出表格與寫進行事曆（12-28）：沒買、買了、權限被關掉（買了的只是畫成那樣）、深色、最大字級；付費頁清單的最下面
  "180-data-free         idle  settings-data              day  light"
  "181-data-owned        idle  settings-data-owned        day  light"
  "182-data-owned-dark   idle  settings-data-owned        day  dark"
  "183-data-owned-huge   idle  settings-data-owned-rows   day  light"
  "184-data-free-huge    idle  settings-data-rows         day  light"
  "185-data-denied       idle  settings-data-denied       day  light"
  "186-full-end          idle  full-end                   day  light"
  "187-full-end-dark     idle  full-end                   day  dark"
  "188-full-end-huge     idle  full-end                   day  light"
  "189-data-denied-huge  idle  settings-data-denied-rows  day  light"
  # 一棵樹的樹頁（12-29，LL 規格）：grove-* 是 make_grove.py 造的，276 起是點了一格的說明卡；
  # 279、297 是很久以前的存檔（第 3 版）升級上來的
  "270-grove-new          grove-new   tree        day  light"
  "271-grove-mid          grove-mid   tree        day  light"
  "272-grove-mid-dark     grove-mid   tree        day  dark"
  "273-grove-mid-huge     grove-mid   tree        day  light"
  "274-grove-open         grove-open  tree        day  light"
  "275-grove-all          grove-all   tree        day  light"
  "276-card-lack          grove-mid   tree-lack   day  light"
  "276b-card-lack-dark    grove-mid   tree-lack   day  dark"
  "276c-card-lack-huge    grove-mid   tree-lack   day  light"
  "277-card-ready         grove-mid   tree-ready  day  light"
  "278-card-shut          grove-new   tree-shut   day  light"
  "278b-card-built        grove-mid   tree-built  day  light"
  "279-card-site          tree-mid    tree-site   day  light"
  "280-grove-off          grove-off   tree        day  light"
  "280b-grove-off-huge    grove-off   tree        day  light"
  "281-grove-own          grove-own   tree        day  light"
  "297-grove-old-all      tree-all    tree        day  light"
  # 設定改回來、補上成就、使用說明、新功能（12-28）：很多紀錄的設定頁、兩頁的淺深與最大字級、部落關掉的使用說明
  "300-settings-city     tribe-city  settings  day  light"
  "301-guide-page        idle        guide     day  light"
  "302-guide-page-dark   idle        guide     day  dark"
  "303-guide-page-huge   idle        guide     day  light"
  "304-guide-page-plain  idle        guide     day  light"
  "305-news-page         idle        news      day  light"
  "306-news-page-huge    idle        news      day  light"
)

# 一棵樹丁一（LL 規格 4.2）：首頁的下一樣、兩種物資、開包面板的小牌、空地選單、選地。next-* 是 make_next.py 造的
shots+=(
  # 還差兩種（水井還差木頭 32、穀子 120）、蓋得起、不釘、都好了
  "282-next-short       next-short  home              day  light"
  "282b-next-short-dark next-short  home              day  dark"
  "283-next-ready       next-ready  home              day  light"
  "284-next-off         next-off    home              day  light"
  "285-next-done        next-done   home              day  light"
  "286-next-short-huge  next-short  home              day  light"
  # 專注中、鈴響：帶回木頭 15、穀子 10
  "287-next-focus       next-focus  home              day  light"
  "287b-next-focus-huge next-focus  home              day  light"
  "288-next-bell        next-bell   home              day  light"
  "288b-next-bell-huge  next-bell   home              day  light"
  # 面板兩種、三種（有房子給的、稀有的東西），下面有小牌
  "289-sack-two         next-two    tribe-sack-A-end  day  light"
  "289b-sack-three      next-three  tribe-sack-S-end  day  light"
  "289c-sack-two-dark   next-two    tribe-sack-A-end  day  dark"
  "290-sack-three-huge  next-three  tribe-sack-S-end  day  light"
  # 空地選單、蓋好的房子（兩種物資蓋的）
  "294-menu             next-menu   tribe-plot-2      day  light"
  "294b-menu-huge       next-menu   tribe-plot-2      day  light"
  "294c-house           next-menu   tribe-plot-1      day  light"
  "294d-house-huge      next-menu   tribe-plot-1      day  light"
  # 選地、新手第三句、地滿了
  "295-planting         next-ready  tribe-planting    day  light"
  "296-guide-next       rest-built  home              day  light"
  "296b-guide-next-huge rest-built  home              day  light"
  "299-land-full        next-full   tribe-planting    day  light"
)

# 倉庫與日記六種物資那幾張（291、292、298）另外放一個檔
source "$HERE/screens_store.sh"
shots+=("${store_shots[@]}")

for shot in "${shots[@]}"; do
  read -r name scenario page rack look <<<"$shot"
  # 只重拍其中幾張：SHOTS_ONLY='^(95|97)-'
  [[ "$name" =~ ${SHOTS_ONLY:-.} ]] || continue
  # 部落的開關存在 UserDefaults（tribe.isOn）：只有 -plain 的關掉，拍完刪掉還原成預設的開
  if [[ "$name" == *-plain ]]; then
    xcrun simctl spawn "$UDID" defaults write "$BUNDLE" tribe.isOn -bool NO
  fi
  if [[ "$scenario" == next-* ]]; then
    python3 "$HERE/make_next.py" "$scenario" "$WORK/$name"
  elif [[ "$scenario" == user-* ]]; then
    # 假使用者：順便把這一份該出現的字（標準答案）跟截圖放在一起
    python3 "$HERE/make_users.py" "${scenario#user-}" "$WORK/$name" >/dev/null
    cp "$WORK/$name/expected.json" "$OUT/$name.expected.json"
  elif [[ "$scenario" == grove-* ]]; then
    python3 "$HERE/make_grove.py" "$scenario" "$WORK/$name"
  elif [[ "$scenario" == store-* ]]; then
    python3 "$HERE/make_store.py" "$scenario" "$WORK/$name"
  else
    # 情境還沒寫進 make_state.py 的那一張跳過，不要讓整輪截圖停在這裡
    if ! python3 "$HERE/make_state.py" "$scenario" "$WORK/$name"; then
      echo "跳過 $name：make_state.py 沒有 $scenario"
      continue
    fi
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
    # rack、settings 也是先在地面排好再換到地窖（GG1），慢的機器 6 秒還停在首頁
    rack | settings | cellar-* | \
      tribe-* | tree* | theme | rhythm | full* | update-* | settings-data* | support | guide | news | pixel-sample | \
      widget-sample | live-sample | \
      home-* | sack-* | achievements | weekly)
      layered=yes
      ;;
    *)
      layered=no
      ;;
  esac
  if [[ "$layered" == yes ]]; then
    xcrun simctl io "$UDID" screenshot "$OUT/$name.early.png" >/dev/null
    sleep 6
  fi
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

# 錶的截圖（190–199）：錶的 app 嵌在 iPhone app 裡，用錶的模擬器另外拍
WATCH="$APP/Watch/DouzhangWatch.app"
if [ -d "$WATCH" ]; then
  bash "$HERE/watch_screens.sh" "$WATCH" "$OUT"
fi
