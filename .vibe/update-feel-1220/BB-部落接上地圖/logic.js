// 部落接上地圖的原型規則：從 Z-迷霧地圖/logic.js 複製來改，不碰畫面。差別都在 LINK 那一段與標了「接線」的地方。
const SIZE = 11, MID = 5, HOME = MID * SIZE + MID;
const xy = i => [i % SIZE, Math.floor(i / SIZE)];
const at = (x, y) => (x < 0 || y < 0 || x >= SIZE || y >= SIZE ? -1 : y * SIZE + x);
const gap = (a, b) => { const [x, y] = xy(a), [u, v] = xy(b); return Math.abs(x - u) + Math.abs(y - v); };
const around = i => { const [x, y] = xy(i); return [at(x, y - 1), at(x + 1, y), at(x, y + 1), at(x - 1, y)].filter(n => n >= 0); };
const ALL = Array.from({ length: SIZE * SIZE }, (_, i) => i);
function dice32(seed) { let a = seed >>> 0; return () => { a = (a + 0x6D2B79F5) >>> 0; let t = a; t = Math.imul(t ^ (t >>> 15), t | 1); t ^= t + Math.imul(t ^ (t >>> 7), t | 61); return (t ^ (t >>> 14)) >>> 0; }; }
const dice = seed => { const next = dice32(seed); return () => next() / 4294967296; };
const LUCK = .1, RUSH = 8; // 接線：一趟會走更多格，留給隨機發現的格子也要多

// 名字、那句話、地形、動靜。有動靜的十樣固定在格子上，沒有的十四樣出發時抽
const THING = {
  campfire: ["營火", "一直都在。"], blade: ["石刀", "磨了兩天，第一刀先切了一顆果子。"], jar: ["水罐", "捏歪了一邊，倒水剛好順手。"],
  berries: ["野莓", "吃了一路，帶回來的只剩半籃。", "river"],
  glowfish: ["夜光魚", "火把一靠近，整條河都亮起來。", "river", "glow"],
  flute: ["蘆葦笛", "削了七根，只有一根會響。", "river"],
  water: ["甜水", "同一條河，只有那一段是甜的。", "river"],
  frog: ["三條腿的蛙", "牠跳得比四條腿的還遠。", "river", "sound"],
  prow: ["沉船的船頭", "沒有人知道這裡以前有船。", "river", "shadow"],
  crab: ["會夾人的老蟹", "三個人被夾，最後是牠自己跟回來的。", "river"],
  catfish: ["小鯰魚", "本來要煮，後來大家幫牠取了名字。", "river"],
  dog: ["會認路的狗", "牠走前面，回頭看他們跟上了沒。", "forest"],
  traveler: ["迷路的旅人", "他看到火就走過來，說已經繞了三天。", "forest", "smoke"],
  fruitTree: ["老果樹", "砍開藤蔓才看到它，還在結果子。", "forest", "shadow"],
  honey: ["蜂蜜", "被叮了十一下，每個人都說值得。", "forest"],
  nest: ["空鳥巢", "太大了，兩個人才抬得動。", "forest"],
  moths: ["蛾群", "圍著火把飛成一圈，天亮才散。", "forest", "glow"],
  stoneDoor: ["藤蔓底下的石門", "推不開，敲三下裡面會回三下。", "forest", "sound"],
  fawn: ["口渴的小鹿", "喝完水就睡在罐子旁邊。", "forest"],
  roundStone: ["圓得過頭的石頭", "推了一下午，還是沒人想到要做什麼。", "mountain", "shadow"],
  handprint: ["牆上的手印", "比過了，跟他們的手一樣大。", "mountain"],
  blueStone: ["藍色的石頭", "敲開外面那層灰的，裡面是天的顏色。", "mountain"],
  snow: ["山頂的雪", "到家只剩水，他們還是每個人喝了一口。", "mountain"],
  plume: ["一根大羽毛", "比人還高。沒有人想等那隻鳥回來。", "mountain"],
  singingCave: ["會唱歌的洞", "風吹進去是一個音，人走進去是另一個。", "mountain", "sound"],
  iceFlower: ["冰裡的花", "整塊鑿下來，一路捧著跑回家。", "mountain"],
  hotSpring: ["溫泉水", "還沒到家就有人把腳伸進去了。", "mountain", "smoke"],
};
const START = ["campfire"], KEEP = ["campfire", "blade", "jar"];
const FINDS = Object.keys(THING).filter(k => !KEEP.includes(k));

// 湊出來的：[甲, 乙, 編號, 名字, 那句話, 村民的提示, 效果]
const MIX = [
  ["berries", "campfire", "jam", "焦掉的果醬", "煮焦一半，另一半搶光了。", "野莓放到明天就爛了，要不要弄熱？"],
  ["nest", "campfire", "chick", "一隻小雞", "巢底卡著一顆蛋，暖了一晚就破了。", "鳥巢摸起來冰冰的，好可憐。"],
  ["roundStone", "blade", "wheel", "石輪", "中間鑿個洞，終於有人想到要做什麼了。", "那顆圓石頭，中間要是有個洞呢？", "wheel"],
  ["dog", "roundStone", "bone", "刻紋骨片", "石頭滾下山，狗追下去，挖回來一根骨頭。", "狗整天想追東西，誰來滾一個給牠？"],
  ["prow", "blade", "boat", "補好的小船", "補了三個洞，還剩一個，有人負責舀水。", "船頭還很硬，削一削說不定能浮。", "boat"],
  ["glowfish", "jar", "lantern", "魚燈", "牠在罐子裡游，影子在每個人臉上跑。", "夜光魚要是能提著走就好了。", "sight"],
  ["crab", "blade", "headband", "剪得很直的頭帶", "刀割歪了，老蟹看不下去，自己剪了一條。", "老蟹一直盯著那把刀，好像不服氣。"],
  ["traveler", "campfire", "gatekeeper", "不走的旅人", "他坐下來烤火，烤到天亮，說不走了。", "那個旅人手好冰。", "folk"],
  ["traveler", "dog", "tablet", "旅人的地圖", "狗帶他走了一圈，他想起來了，畫了三個地方。", "旅人忘了路，誰的鼻子比較好？", "forest"],
  ["flute", "stoneDoor", "knocker", "門後的小孩", "笛子吹完門就開了。一直在裡面敲的是牠。", "石門只回敲門聲，換一種聲音試試？", "folk"],
  ["flute", "singingCave", "drum", "一面鼓", "洞唱低的，笛子吹高的，有人受不了，做了鼓來打拍子。", "山洞自己唱好寂寞，誰去陪它？"],
  ["frog", "drum", "totem", "三拍子的木樁", "蛙跳三下停一下，大家學會了第一支舞。", "鼓一響，池子邊有誰在跟著跳。"],
  ["frog", "hotSpring", "seat", "被佔走的坐石", "牠泡了一下午，那塊石頭現在是牠的。", "三條腿的走路很累，想泡一泡。"],
  ["catfish", "water", "well", "不會乾的井", "牠在甜水裡繞一圈，水就沒停過。", "小鯰魚嫌罐子裡的水不好喝。"],
  ["honey", "water", "market", "甜水攤", "隔壁山頭的人也來排隊，有人排了兩次。", "蜂蜜太稠了，直接吃會黏住。"],
  ["nest", "plume", "chatter", "巨鳥的小孩", "羽毛放進巢裡，隔天多了一隻。沒有人看到牠怎麼來的。", "這麼大的巢，配得上哪隻鳥的羽毛？", "sight"],
  ["handprint", "blueStone", "mural", "藍色的牆", "石頭磨成粉，舊手印旁邊多了七個新的。", "牆上那隻手，旁邊還空著，缺點顏色。"],
  ["snow", "hotSpring", "fountain", "剛好不燙的池子", "雪倒進去，大家泡到手指都皺了。", "溫泉太燙了，誰有冰的？"],
  ["iceFlower", "campfire", "field", "紅花田", "冰化了花沒謝，旁邊還冒出新的芽。", "冰裡那朵花，一直凍著也不是辦法。"],
  ["fruitTree", "blade", "carving", "木刻小像", "掉下來的枝子捨不得燒，刻成了種樹的人。", "老果樹掉了一根枝子，形狀好像人。"],
  ["fruitTree", "fawn", "stable", "鹿棚", "小鹿每天來等果子掉，後來帶了朋友。", "果子掉滿地，誰的個子剛好吃得到？", "folk"],
  ["moths", "singingCave", "sunstone", "太陽石", "蛾群飛進洞裡，全部停在一塊會發亮的石頭上。", "蛾往山洞那邊飛，裡面有光嗎？"],
  ["plume", "blueStone", "riverFlag", "藍色的筆", "羽毛沾了藍，畫第一筆的人手在抖。", "這根羽毛好像可以拿來畫。"],
  ["wheel", "sunstone", "armillary", "會轉的太陽", "太陽石裝上輪子，自己慢慢轉，指著還沒去過的地方。", "輪子上面要是放一個會發亮的？", "mountain"],
  ["knocker", "honey", "knots", "門後的口訣", "牠吃完蜂蜜，把門後面的字全背出來，大家打成結記著。", "門後的小孩一直舔手指，牠想吃甜的。", "river"],
  ["mural", "knots", "scriptorium", "說書的屋子", "口訣配上畫，看懂一半，剩下一半用編的。", "牆上的畫，好像跟門後的口訣是同一件事。"],
  ["boat", "lantern", "watchtower", "燈塔", "船晚上也划出去了，家裡的人就蓋了一座亮的。", "小船天黑就不敢划了。", "sight"],
  ["jam", "dog", "basket", "空的籃子", "果醬放在地上一下下而已。狗說不是牠。", "狗一直看著那鍋果醬。"],
].map(([a, b, id, name, line, hint, fx]) => ({ a, b, id, name, line, hint, fx }));
MIX.forEach(m => { THING[m.id] = [m.name, m.line]; });
const FX = {
  wheel: "一趟走兩格以上的時候，多走一格",
  boat: "走到河邊，會順著水多走一格",
  sight: "霧裡的動靜，再遠一格也看得到",
  forest: "森林裡的動靜，再遠都看得到",
  river: "河邊的動靜，再遠都看得到",
  mountain: "山上的動靜，再遠都看得到",
  folk: "部落多了一個人",
};

const SIGHT = {
  meadow: ["草比人高，走在前面的人只剩一隻手。", "什麼都沒有。他們躺下來看了一陣子雲。", "地上有別人生過火的痕跡，很久了。", "風從左邊來，帽子從右邊走了。", "一整片小白花，沒有人捨得踩。", "有人在這裡打了瞌睡，沒有人叫他。"],
  river: ["水很淺，走過去只濕到腳踝。", "對岸有東西在看他們。看完就走了。", "石頭打水漂，最高紀錄七下。", "河在這裡轉彎，他們也跟著轉。", "撿到一只鞋，不是他們的。"],
  forest: ["樹太密，走了半天又看到同一棵。", "樹上刻了一個箭頭，指著另一個箭頭。", "有果子掉下來，砸到話最多的那個。", "一隻松鼠跟了一路，後來覺得無聊。", "很安靜，講話都變小聲。"],
  mountain: ["爬上去才發現還有一座。", "喊了一聲，回來兩聲。", "從這裡看得到家裡的煙，小小一條。", "石頭很燙，剛好拿來烤餅。", "雲從腳下過去，有人伸手去撈。"],
};
const BASE_LINE = "這裡地很平，他們先搭了起來。以後可以從這裡出發。";
const SIGN = {
  smoke: "那邊在冒煙。",
  glow: "那邊有一點一點的光。",
  sound: "那邊有聲音，斷斷續續的。",
  shadow: "霧裡有個很大的影子。",
};
const BIO = { meadow: "草地", river: "河邊", forest: "森林", mountain: "山上" };

/* 產生地圖只用整數，之後 Swift 照這段寫，兩邊要一字不差 */
const FIXED = { river: ["glowfish", "frog", "prow"], forest: ["fruitTree", "moths", "stoneDoor"], mountain: ["roundStone", "singingCave", "hotSpring"] };
const isFixed = id => !!THING[id][3];
const RIM = [[33, 0], [32, 9], [29, 17], [23, 23], [17, 29], [9, 32]];
const spoke = n => { let [x, y] = RIM[n % 6]; for (let k = Math.floor(n / 6) % 4; k > 0; k--) [x, y] = [-y, x]; return [x, y]; };
const MAX_TURNS = 64;
function tryWorld(seed, turn) {
  const bits = dice32(Math.imul(seed, 131) + turn), roll = n => bits() % n;
  const names = roll(2) ? ["river", "forest", "mountain"] : ["river", "mountain", "forest"], spin = roll(24);
  const hubs = names.map((name, k) => { const [x, y] = spoke((spin + k * 8 + roll(3) + 23) % 24); return { name, x, y }; });
  const far = (i, h) => { const [x, y] = xy(i), dx = (x - MID) * 10 - h.x, dy = (y - MID) * 10 - h.y; return dx * dx + dy * dy; };
  const world = ALL.map(i => {
    let best = 1150, bio = "meadow";
    for (const h of hubs) { const d = far(i, h) + roll(500); if (d < best) { best = d; bio = h.name; } }
    return { bio, kind: "sight", roll: roll(1000) };
  });
  if (names.some(n => world.filter(t => t.bio === n).length < 12)) return null;
  world[HOME] = { bio: "meadow", kind: "camp", roll: 0 };
  const first = list => list.reduce((a, b) => (b[0] < a[0] || (b[0] === a[0] && b[1] < a[1]) ? b : a))[1];
  const forest = hubs.find(h => h.name === "forest"), put = [first(around(HOME).map(i => [far(i, forest), i]))];
  Object.assign(world[put[0]], { bio: "forest", kind: "find", id: "traveler" });
  for (const bio of ["river", "forest", "mountain"]) for (const id of FIXED[bio]) {
    const pool = ALL.filter(i => world[i].kind === "sight" && world[i].bio === bio && gap(i, HOME) >= 2 && put.every(j => gap(i, j) >= 2));
    if (!pool.length) return null;
    const i = first(pool.map(i => [gap(i, HOME) * 35 + roll(600), i]));
    put.push(i); Object.assign(world[i], { kind: "find", id });
  }
  const camps = [];
  for (const [, i] of ALL.filter(i => world[i].kind === "sight" && gap(i, HOME) >= 3).map(i => [roll(100000), i]).sort((a, b) => a[0] - b[0] || a[1] - b[1]))
    if (camps.length < 4 && camps.every(c => gap(c, i) >= 5)) camps.push(i);
  if (camps.length < 4) return null;
  camps.forEach(i => Object.assign(world[i], { kind: "base", id: "tent" }));
  world.forEach(t => {
    if (t.kind === "sight" && roll(10) < 4) t.kind = "track";
    t.sign = t.kind === "base" ? "smoke" : t.kind === "find" ? THING[t.id][3] : undefined;
  });
  return world;
}
function makeWorld(seed) {
  for (let turn = 0; turn < MAX_TURNS; turn++) { const w = tryWorld(seed, turn); if (w) { w.turn = turn; return w; } }
  throw Error("產生不出地圖 " + seed);
}

/* ---- LINK：物資、據點、建築 ---- */
const GOODS = { short: 25, long: 50 };
const CAMP = [["帳篷", "tent"], ["草屋", "hut", 75, 1], ["石屋", "stonehouse", 150, 2]];
const CAMP_FX = ["", "附近的動靜看得遠一格，住在那裡的人會說配什麼剛好", "從它旁邊三格內出發，多走一格"];
// 湊出 from 才想得到怎麼蓋
const BUILD = [
  ["coop", "chick", "雞舍", "barn", 80, 1, "天沒亮就有人起床，比較常撿到意外的東西"],
  ["cart", "wheel", "推車棚", "workshop", 120, 1, "每趟多帶兩成物資回來"],
  ["wood", "carving", "木工棚", "smithy", 150, 1, "之後蓋東西都便宜兩成"],
  ["drums", "drum", "鼓樓", "longhouse", 150, 1, "湊成一樣之後，同一次休息可以再湊一樣"],
  ["paint", "mural", "畫圖的屋子", "tilehouse", 200, 1, "看得到的動靜，全都有人說得出配什麼剛好"],
  ["stall", "market", "換乾糧的攤子", "market", 200, 1, "出門前可以換乾糧，下一趟多走一格"],
  ["bath", "fountain", "澡堂", "fountain", 300, 3, "路過的人會進來坐，開始有客人上門"],
  ["books", "scriptorium", "講古的大屋", "library", 500, 2, "坐得下兩位客人，可以挑先招待誰"],
  ["sun", "sunstone", "看太陽的高台", "observatory", 600, 2, "整張地圖的動靜都看得到，客人也早一趟到"],
].map(([id, from, name, art, cost, folk, line]) => ({ id, from, name, art, cost, folk, line }));
const FOOD = 50, TEAM = [[20, 1], [10, 2], [5, 3]]; // 幾個人、幾趟多走一次
const haulers = g => Math.floor(g.folk / 10) * 5; // 每 10 個人，每趟多搬 5 份，沒有上限
/* 客人：[名字, 說的話, 東西在哪種地形, 東西, 那句話, 圖] */
const GUEST = [
  ["走錯路的商人", "「我的貨在山上，人在這裡。有吃的嗎？」", "mountain", "一副算盤", "珠子少兩顆，他說那兩顆是零頭。", "abacus"],
  ["砍柴的老伯", "「借坐一下。坐一下要配點東西。」", "forest", "堆得很直的柴", "沒有人敢抽第一根。", "woodpile"],
  ["找斧頭的人", "「斧頭掉進河裡了，我不敢說是哪一把。」", "river", "一把斧頭", "撈起來還在滴水。他說送你們，他買新的了。", "axe"],
  ["種麥子的姊妹", "「背袋破了，走了三天才發現。」", "meadow", "一小片麥子", "沿著她們走過的路長出來的。", "wheat"],
  ["怕高的信差", "「信要送到山頂，我想先吃飽再說。」", "mountain", "爬到一半的旗子", "他在半山腰插了旗，說到這裡也算。", "mountainFlag"],
  ["打鐵的學徒", "「師傅叫我把那個搬回家。太重了。」", "mountain", "丟在路邊的鐵砧", "四個人抬，抬到一半睡了個午覺。", "anvil"],
  ["不講話的樵夫", "他指指鍋子，再指指自己。", "forest", "空心的樹", "對著洞講話，它不會說出去。", "hollow"],
  ["舉旗子的人", "「走在最前面，回頭後面沒有人了。」", "meadow", "沒有字的旗子", "他說字要等想到再寫。", "standard"],
  ["忘東忘西的婆婆", "「枴杖借人了，借給誰我忘了。」", "river", "彎彎的手杖", "插在河邊，已經發芽了。", "cane"],
  ["追鳥的小孩", "「牠往那邊飛，我往這邊跌倒。」", "forest", "一根小羽毛", "他說大的那根不稀奇，這根是牠自己給的。", "feather"],
  ["剪樹的人", "「我只剪一棵，剪完就走。」", "forest", "剪尖的樹", "剪了一個下午，退後一步，又剪了一個下午。", "cypress"],
  ["石匠兩兄弟", "「蓋門蓋到吵架，一人蓋一半。」", "mountain", "接起來的石拱門", "兩邊差一根手指寬，塞了一顆石頭。", "arch"],
  ["賣鍋子的人", "「鍋子賣完了，只剩蓋子。」", "river", "一座舊窯", "裡面還有一個沒人來拿的碗。", "kiln"],
  ["等下雪的人", "「聽說這裡會下雪？我等三年了。」", "meadow", "光禿禿的樹", "他說先放一棵，雪來了比較像。", "bareTree"],
].map(([name, ask, bio, item, line, art]) => ({ name, ask, bio, item, line, art }));
const treat = g => Math.min(200, 80 + g.hosted * 10); // 招待一位要幾份，到 200 為止
const newsAt = (g, i) => g.news.find(n => n.i === i);
const guestsOpen = g => !!g.built.bath || !frontier(g).length || FINDS.every(id => g.bag.includes(id));
/** 走完一趟看有沒有客人來。客人會一直等，不會走 */
function knock(g) {
  g.came = -1;
  if (!guestsOpen(g) || g.wait.length >= (g.built.books ? 2 : 1)) return;
  if (g.trips - g.lastGuest < (g.built.sun ? 2 : 3)) return;
  const r = dice(g.seed + 77), order = GUEST.map((_, k) => [r(), k]).sort((a, b) => a[0] - b[0]).map(x => x[1]);
  g.came = order[g.met++ % GUEST.length]; // 都來過了，老客人會再來
  g.wait.push(g.came); g.lastGuest = g.trips;
}
/** 招待：他說哪裡有東西，地圖上走過的那格會亮 */
function host(g, world, k) {
  const cost = treat(g);
  if (!g.wait.includes(k) || g.goods < cost) return undefined;
  const free = opened(g).filter(i => i !== HOME && !newsAt(g, i) && !g.got[i] && world[i].kind !== "base"), same = free.filter(i => world[i].bio === GUEST[k].bio);
  const i = (same.length ? same : free).sort((a, b) => gap(b, HOME) - gap(a, HOME) || a - b)[0];
  if (i === undefined) return undefined;
  g.goods -= cost; g.used += cost; g.hosted++; g.wait = g.wait.filter(x => x !== k); g.news.push({ i, k });
  return { i, ...GUEST[k] };
}
/** 走過的路，一步就到 */
function fetch(g, world, n) {
  g.news = g.news.filter(x => x !== n); g.goodies.push(n.k); g.folk++; g.last = n.i;
  if (g.target === n.i) g.target = -1;
  const t = GUEST[n.k];
  return { i: n.i, bio: world[n.i].bio, art: t.art, name: t.item, line: g.goodies.filter(k => k === n.k).length > 1 ? "跟上次那個擺在一起，剛好一對。" : t.line, goody: true };
}
const price = (g, cost) => (g.built.wood ? Math.ceil(cost * .8) : cost);
const level = (g, i) => g.camp[i] || 0;
const camps = (g, world) => ALL.filter(i => i === HOME || (isOpen(g, i) && world[i].kind === "base"));
const plans = g => BUILD.filter(b => g.done.includes(b.from) && !g.built[b.id]);
const teamEvery = g => (TEAM.find(([n]) => g.folk >= n) || [])[1];
const pay = (g, cost) => { const p = price(g, cost); if (g.goods < p) return false; g.goods -= p; g.used += p; return true; };
function build(g, id) {
  const b = plans(g).find(x => x.id === id);
  if (!b || !pay(g, b.cost)) return undefined;
  g.built[id] = g.trips || 1; g.folk += b.folk;
  return b;
}
function raise(g, world, i) {
  const next = CAMP[level(g, i) + 1];
  if (!next || !camps(g, world).includes(i) || !pay(g, next[2])) return undefined;
  g.camp[i] = level(g, i) + 1; g.folk += next[3]; g.base = i;
  return { name: next[0], art: next[1], folk: next[3], line: CAMP_FX[g.camp[i]] };
}
function buyFood(g) {
  if (!g.built.stall || g.food || g.goods < FOOD) return false;
  g.goods -= FOOD; g.used += FOOD; return (g.food = true);
}
/** 有人說得出霧裡那樣配什麼剛好。undefined：沒有人知道；""：手上還沒有配得上的 */
function match(g, world, i) {
  if (world[i].kind !== "find" || !signAt(g, world, i)) return undefined;
  if (!g.built.paint && !Object.keys(g.camp).some(c => gap(+c, i) <= 4)) return undefined;
  const id = world[i].id, m = MIX.find(m => (m.a === id && g.bag.includes(m.b)) || (m.b === id && g.bag.includes(m.a)));
  return m ? (m.a === id ? m.b : m.a) : "";
}
const looseLeft = g => FINDS.filter(id => !isFixed(id) && !g.bag.includes(id));
/** 第二隊：從最後蓋的據點附近，自己走開一格 */
function team(g, world) {
  const every = teamEvery(g), edge = frontier(g);
  if (!every || g.trips % every || !edge.length) return undefined;
  const from = g.base, last = g.last;
  const i = edge.map(e => [gap(e, from) * 10 + (signAt(g, world, e) ? 0 : 5), e]).sort((a, b) => a[0] - b[0] || a[1] - b[1])[0][1];
  const s = openTile(g, world, i);
  g.last = last;
  return { ...s, team: g.folk >= 20 && g.trips % 2 ? "第三隊" : "第二隊" };
}

const newGame = seed => ({ goods: 0, used: 0, earn: 0, built: {}, camp: {}, base: HOME, food: false, again: false, wait: [], met: 0, hosted: 0, lastGuest: 0, came: -1, news: [], goodies: [],  seed, open: { [HOME]: 0 }, trips: 0, aimed: 0, dry: 0, bag: [...START], done: [], tried: [], tries: 0, asks: 0, fx: {}, folk: 2, target: -1, last: HOME, hints: [], got: {}, prints: {}, fresh: [] });
const opened = g => Object.keys(g.open).map(Number);
const isOpen = (g, i) => g.open[i] !== undefined;
const frontier = g => ALL.filter(i => !isOpen(g, i) && around(i).some(n => isOpen(g, n)));
function signAt(g, world, i) {
  if (isOpen(g, i) || !world[i].sign) return undefined;
  if (g.built.sun || (world[i].kind === "find" && g.fx[world[i].bio])) return world[i].sign;
  const reach = 2 + (g.fx.sight || 0);
  return opened(g).some(o => gap(o, i) <= reach + (world[o].kind === "base" ? 1 : 0) + (g.camp[o] ? 1 : 0)) ? world[i].sign : undefined;
}
/** 點了哪格就往哪格；沒點就往看得到的動靜，或腳印指的地方 */
function nextStep(g, world, roll) {
  if (newsAt(g, g.target)) return g.target;
  const edge = frontier(g);
  if (!edge.length) return -1;
  let goals = g.target >= 0 && !isOpen(g, g.target) ? [g.target] : [];
  const free = !goals.length;
  if (free) goals = ALL.filter(i => !isOpen(g, i) && (g.hints.includes(i) || signAt(g, world, i)));
  const score = i => (goals.length ? Math.min(...goals.map(t => gap(i, t))) * 10 : 0) + gap(i, g.last) + (free ? roll() * 3 : 0);
  return edge.map(i => [score(i), i]).sort((a, b) => a[0] - b[0] || a[1] - b[1])[0][1];
}
function heading(from, to) {
  const [x, y] = xy(from), [u, v] = xy(to), dx = u - x, dy = v - y;
  const sx = Math.abs(dx) * 2 >= Math.abs(dy) ? Math.sign(dx) : 0, sy = Math.abs(dy) * 2 >= Math.abs(dx) ? Math.sign(dy) : 0;
  return { sx, sy, name: (sx > 0 ? "東" : sx < 0 ? "西" : "") + (sy < 0 ? "北" : sy > 0 ? "南" : "") + "邊" };
}
function openTile(g, world, i) {
  const t = world[i];
  g.open[i] = g.trips; g.last = i;
  g.hints = g.hints.filter(h => h !== i);
  if (g.target === i) g.target = -1;
  if (t.kind === "find") return { i, bio: t.bio, ...bring(g, i, t.id) };
  if (t.kind === "base") return { i, bio: t.bio, art: t.id, name: "帳篷", line: BASE_LINE, base: true };
  if (t.kind === "track") {
    const goal = ALL.filter(j => !isOpen(g, j) && world[j].kind === "find").sort((a, b) => gap(a, i) - gap(b, i) || a - b)[0];
    if (goal !== undefined) {
      const way = heading(i, goal);
      if (!g.hints.includes(goal)) g.hints.push(goal);
      g.prints[i] = [way.sx, way.sy];
      return { i, bio: t.bio, name: "一排腳印", line: gap(i, goal) <= 3 ? `往${way.name}去了，土還是濕的。` : `往${way.name}去了，看不到盡頭。`, track: true };
    }
  }
  const lines = SIGHT[t.bio];
  return { i, bio: t.bio, name: BIO[t.bio], line: lines[t.roll % lines.length] };
}
function bring(g, i, id) { g.bag.push(id); g.fresh.push(id); g.got[i] = id; return { art: id, name: THING[id][0], line: THING[id][1], find: true }; }
/** 出發前抽：這趟有沒有隨機的一樣。第一趟、連兩趟沒發現、剩的格子快不夠送，一定有 */
function drawGift(g, bio, roll) {
  const left = FINDS.filter(id => !isFixed(id) && !g.bag.includes(id));
  const rush = left.length * RUSH >= SIZE * SIZE - opened(g).length;
  if (!left.length || !(g.trips === 1 || g.dry >= 2 || rush || roll() < (g.built.coop ? .25 : LUCK))) return undefined;
  const near = g.trips === 1 ? left.filter(id => id === "berries" || id === "nest") : left.filter(id => THING[id][2] === bio);
  const pool = near.length ? near : left;
  return pool[Math.floor(roll() * pool.length)];
}
/** 走一趟，回傳依序打開的格子與看到什麼 */
function walk(g, world, long, roll) {
  g.trips++; g.fresh = []; g.tries = 2; g.again = false;
  g.earn = Math.round((long ? GOODS.long : GOODS.short) * (g.built.cart ? 1.2 : 1)) + haulers(g); g.goods += g.earn;
  if (g.target >= 0) g.aimed++;
  const first = nextStep(g, world, roll), seen = [];
  const near = first >= 0 && Object.keys(g.camp).some(c => g.camp[c] > 1 && gap(+c, first) <= 3);
  let left = (long ? (g.fx.wheel ? 3 : 2) : 1) + (near ? 1 : 0) + (g.food ? 1 : 0), sailed = false;
  g.food = false;
  const gift = first >= 0 ? drawGift(g, world[first].bio, roll) : looseLeft(g)[0];
  while (left-- > 0) {
    // 選了亮著的那格就去拿；霧都散了，沒選也會去
    const n = newsAt(g, g.target) || (!frontier(g).length && g.news[0]);
    if (n) { seen.push(fetch(g, world, n)); continue; }
    const i = seen.length ? nextStep(g, world, roll) : first;
    if (i < 0) break;
    seen.push(openTile(g, world, i));
    if (g.fx.boat && !sailed && world[i].bio === "river") {
      const down = around(i).filter(n => !isOpen(g, n) && world[n].bio === "river");
      if (down.length) { sailed = true; seen.push(openTile(g, world, down[Math.floor(roll() * down.length)])); }
    }
  }
  // 有固定的發現就不送；第一趟例外，手上湊不成東西就照送，放在沒東西的那格
  if (gift && (!seen.some(s => s.find) || (g.trips === 1 && !ready(g).length))) {
    const s = seen.find(s => !s.find && !s.base && !s.goody) || seen.find(s => !s.goody);
    if (s) Object.assign(s, { extra: s.base ? "他們也在這裡搭了帳篷。" : s.track ? `旁邊還有一排腳印，${s.line}` : "" }, bring(g, s.i, gift));
    else { const i = opened(g).find(i => i !== HOME && !g.got[i]); seen.push({ i, bio: world[i].bio, ...bring(g, i, gift) }); }
  }
  const more = team(g, world);
  if (more) seen.push(more);
  g.dry = seen.some(s => s.find) ? 0 : g.dry + 1;
  knock(g);
  return seen;
}
/* 村民提問：原型只放前兩題，一天算四趟 */
const ASK = [
  { at: 2, line: "「撿到一塊好石頭跟一團好泥，先做哪個？」", picks: ["磨石刀", "捏水罐"] },
  { at: 6, line: "「剩下那樣也想做。讓誰來？」", picks: ["年輕人", "老人"] },
];
const question = g => (ASK[g.asks] && g.trips >= ASK[g.asks].at ? ASK[g.asks] : undefined);
function answer(g, pick) {
  const id = g.asks === 0 ? ["blade", "jar"][pick] : g.bag.includes("blade") ? "jar" : "blade";
  const more = g.asks === 1 && pick === 0;
  if (more) g.folk++;
  g.asks++; g.bag.push(id); g.fresh.push(id);
  return { id, more };
}
const pair = (a, b) => [a, b].sort().join("+");
const ready = g => MIX.filter(m => !g.done.includes(m.id) && g.bag.includes(m.a) && g.bag.includes(m.b));
/** 新到手的先給提示 */
const clue = g => { const list = ready(g); return list.find(m => g.fresh.includes(m.a) || g.fresh.includes(m.b)) || list[0]; };
const spent = (g, id) => MIX.filter(m => m.a === id || m.b === id).every(m => g.done.includes(m.id));
const ALIVE = ["frog", "crab", "catfish", "glowfish", "dog", "traveler", "moths", "fawn", "chick", "gatekeeper", "knocker", "chatter"];
const FLOP = {
  alive: ["{a}跟{b}互看了一下，各走各的。", "{a}聞了聞{b}，打了個噴嚏。", "{b}想當朋友，{a}還在考慮。"],
  fire: ["{o}離火遠遠的，叫也叫不過來。", "有人拿{o}靠近火，被大家一起拉回來。"],
  blade: ["刀才舉起來，{o}就被抱走了。", "對著{o}比劃了很久，最後切了一塊餅。"],
  jar: ["{o}塞不進水罐。試了三次，換三個人試。", "水罐說它裝水就好，{o}另外想辦法。"],
  any: ["{a}放在{b}旁邊，等了一晚。有人先去睡了。", "有人說{a}配{b}很好看。只有他這樣覺得。", "{a}碰一下{b}，沒事。再碰一下，還是沒事。", "大家圍著{a}跟{b}看，看到肚子餓。"],
};
function mix(g, world, a, b) {
  const hit = MIX.find(m => !g.done.includes(m.id) && pair(m.a, m.b) === pair(a, b));
  if (!hit) {
    g.tries--;
    if (!g.tried.includes(pair(a, b))) g.tried.push(pair(a, b));
    const own = KEEP.find(k => k === a || k === b), other = own === a ? b : a;
    const both = ALIVE.includes(a) && ALIVE.includes(b);
    const list = both ? FLOP.alive : own && !KEEP.includes(other) ? FLOP[own === "campfire" ? "fire" : own] : FLOP.any;
    const n = [...pair(a, b)].reduce((s, c) => s + c.charCodeAt(0), 0);
    return { ok: false, line: list[n % list.length].replace("{a}", THING[a][0]).replace("{b}", THING[b][0]).replace("{o}", THING[other][0]) };
  }
  g.done.push(hit.id); g.bag.push(hit.id); g.fresh.push(hit.id);
  g.tries = g.built.drums && !g.again ? 2 : 0; g.again = true;
  if (hit.fx === "folk") g.folk++;
  else if (hit.fx === "sight") g.fx.sight = (g.fx.sight || 0) + 1;
  else if (hit.fx) g.fx[hit.fx] = true;
  // 那種地形固定的都找完了，就不寫效果
  const used = BIO[hit.fx] && !ALL.some(i => !isOpen(g, i) && world[i].kind === "find" && world[i].bio === hit.fx);
  return { ok: true, ...hit, fx: used ? undefined : hit.fx };
}
