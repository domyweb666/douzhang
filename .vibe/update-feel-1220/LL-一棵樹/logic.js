// 一棵樹的規則參考答案（LL-一棵樹規格.md）。原型（src.html）與 check.mjs 都用這一份；Swift 的 Core/Grove*.swift 要對得上。
// 只算、不改傳進來的東西（做動作的回新的一份）。
(function (root) {
  "use strict";
  const GOODS = ["grain", "stone", "pigment", "wood", "hide", "clay"];
  const GODS = ["earth", "forge", "wisdom", "stars", "strength", "nameless"];
  const PRESET = { t1: 0, t2: 1, t3: 2, t4: 3, t5: 4 };
  const MAIN = [60, 240, 600, 1080, 1500], SIDE = [40, 160, 400, 720, 1000];
  const PAIR = [[5, 3, 1, 2, 0, 4], [3, 5, 4, 1, 0, 2], [3, 4, 5, 2, 0, 1], [1, 3, 4, 5, 2, 0], [4, 5, 3, 1, 2, 0]];
  const NAMES = [
    ["農田", "石斧", "壁畫", "曆法石", "狩獵場", "小屋"], ["水井", "窯", "結繩記事", "算數板", "馬廄", "長屋"],
    ["倉庫", "工坊", "文字石板", "觀星台", "競技場", "石屋"], ["水車磨坊", "鐵匠鋪", "抄書房", "渾天儀", "武器庫", "瓦房"],
    ["市集", "大熔爐", "圖書館", "天文塔", "凱旋門", "塔樓"]];
  const AUTO = "auto", OPEN_AT = 3, SMALL = 50, SMALL_CUT = 30, CUT_MOST = 30, OLD_HOUSE = [100, 300, 600, 900, 1200];
  // 蓋好就有的（鍵 "神:第幾棟"）
  const DAILY = ["earth:3", "wisdom:3", "stars:3", "nameless:3", "stars:2"], TRIP = GODS.map((g) => g + ":4");
  const CUT_OWN = { earth: 15, forge: 15, wisdom: 10, stars: 10, strength: 10, nameless: 10 };
  const CUT_ALL = ["forge:3", "forge:5", "wisdom:5", "stars:5"];
  // 以前付過的技術裡會多給物資的：節點 → 同一個來源的房子
  const oldGain = (key) => {
    if (key === "join:almanac") return { src: "stars:2", daily: 10 };
    const m = /^tech:([23]):(.+)$/.exec(key);
    if (!m) return null;
    const god = GODS[godOf(m[2])];
    if (m[1] === "3") return { src: god + ":4", trip: 3, tag: m[2] };
    return ["earth", "wisdom", "stars", "nameless"].includes(god) ? { src: god + ":3", daily: 10 } : null;
  };

  function godOf(tag) { return tag in PRESET ? PRESET[tag] : 5; }
  const goodOfTag = (tag) => GOODS[godOf(tag)];
  const goodOf = (word) => (GOODS.includes(word) ? word : goodOfTag(word));   // 換物資：新的寫物資、舊的寫標籤編號
  const split = (item) => { const [god, tier] = item.split(":"); return { g: GODS.indexOf(god), tier: +tier }; };
  const isItem = (item) => typeof item === "string" && /^[a-z]+:[0-5]$/.test(item) && GODS.includes(item.split(":")[0]);
  const nameOf = (item) => { const { g, tier } = split(item); return NAMES[tier - 1][g]; };
  const ITEMS = NAMES.flatMap((row, r) => row.map((_, g) => GODS[g] + ":" + (r + 1)));

  // 地上這一樣算 30 樣裡的哪一樣；小東西、自訂標籤的舊房子回 null
  function itemOf(p) {
    if (p.item) return split(p.item).tier > 0 ? p.item : null;
    return p.tier > 0 && p.typeId in PRESET ? GODS[PRESET[p.typeId]] + ":" + p.tier : null;
  }
  const oldPrice = (p) => p.cost ?? (p.tier === 0 ? SMALL : OLD_HOUSE[p.tier - 1]);
  const isDone = (p) => (p.item ? true : p.paid >= oldPrice(p));
  const paidOf = (p) => (p.item ? p.parts : { [goodOfTag(p.typeId)]: p.paid });

  function built(sheet) {                     // 蓋好的：哪一樣 → 蓋好的時刻
    const out = {};
    for (const p of Object.values(sheet.plots)) { const it = itemOf(p); if (it && isDone(p)) out[it] = p.doneAt ?? p.startedAt; }
    return out;
  }
  function basePrice(item) {
    const { g, tier } = split(item);
    return tier === 0 ? { [GOODS[g]]: SMALL } : { [GOODS[g]]: MAIN[tier - 1], [GOODS[PAIR[tier - 1][g]]]: SIDE[tier - 1] };
  }
  function price(item, have) {
    const { g, tier } = split(item), out = {};
    if (tier === 0) return { [GOODS[g]]: have[GODS[g] + ":1"] || have["nameless:5"] ? SMALL_CUT : SMALL };
    const all = 5 * CUT_ALL.filter((k) => have[k]).length;
    for (const [good, base] of Object.entries(basePrice(item))) {
      const god = GODS[GOODS.indexOf(good)];
      out[good] = Math.ceil((base * (100 - Math.min(CUT_MOST, all + (have[god + ":2"] ? CUT_OWN[god] : 0)))) / 100);
    }
    return out;
  }
  function siteOf(sheet, item) { return Object.values(sheet.plots).find((p) => itemOf(p) === item && !isDone(p)); }
  // 這一樣現在還要付什麼：舊的工地照它自己的價錢、只收它自己那一種
  function needs(sheet, item) {
    const site = siteOf(sheet, item);
    return site ? { [goodOfTag(site.typeId)]: oldPrice(site) - site.paid } : price(item, built(sheet));
  }

  function openRows(sheet) {                  // 開到第幾排（1...5）
    const have = built(sheet);
    let top = 1;
    for (let r = 1; r < 5; r++) if (GODS.filter((g) => have[g + ":" + r]).length >= OPEN_AT) top = Math.max(top, r + 1);
    for (const p of Object.values(sheet.plots)) if (!p.item) top = Math.max(top, p.tier);
    for (const key of Object.keys(sheet.nodes)) { const m = /^learn:(\d):/.exec(key); if (m) top = Math.max(top, +m[1] + 1); }
    return top;
  }
  const landRows = (sheet, eraRows) => Math.max(eraRows, Math.min(6, openRows(sheet) + 1));

  // ---------- 物資 ----------
  // trips：[{ key, time, tag, base, extra, first, long }]，照收下的先後；long＝滿 10 分鐘
  function bonus(sheet, trip) {
    if (!trip.long || trip.base <= 0) return 0;
    const have = built(sheet), daily = {}, per = {};
    for (const k of DAILY) if (have[k]) daily[k] = have[k];
    for (const k of TRIP) if (have[k]) per[k] = { time: have[k], tags: null };
    let sum = 0;
    const seen = new Set();
    for (const [key, buy] of Object.entries(sheet.nodes)) {
      const old = oldGain(key);
      if (!old) continue;
      if (old.daily) daily[old.src] = Math.min(daily[old.src] ?? Infinity, buy.time);
      else if (old.tag === trip.tag && trip.time >= buy.time) seen.add(old.src);
    }
    for (const [k, v] of Object.entries(per)) if (trip.time >= v.time) seen.add(k);
    sum += 3 * seen.size;
    if (trip.first) sum += 10 * Object.values(daily).filter((t) => trip.time >= t).length;
    return sum;
  }
  // 一趟分成哪幾種：照記的順序裝，裝不完的進標籤原本那種
  function spread(total, tag, carry) {
    const out = {};
    let left = total;
    for (const [good, upto] of carry || []) { const n = Math.min(left, upto); if (n > 0) { out[good] = (out[good] || 0) + n; left -= n; } }
    if (left > 0) { const g = goodOfTag(tag); out[g] = (out[g] || 0) + left; }
    return out;
  }
  const tripTotal = (sheet, t) => t.base + bonus(sheet, t) + (t.extra || 0);
  function raw(sheet, trips) {                // 每種物資：進來的減出去的，可能是負的
    const sum = Object.fromEntries(GOODS.map((g) => [g, 0]));
    for (const t of trips) for (const [g, n] of Object.entries(spread(tripTotal(sheet, t), t.tag, sheet.carry[t.key]))) sum[g] += n;
    for (const p of Object.values(sheet.plots)) for (const [g, n] of Object.entries(paidOf(p))) sum[g] -= n;
    for (const s of Object.values(sheet.swaps)) { const a = goodOf(s.from), b = goodOf(s.to); if (a !== b) { sum[a] -= s.gave; sum[b] += s.got; } }
    return sum;                               // nodes 付過的不算：等於全部退回
  }
  const balance = (sheet, trips) => Object.fromEntries(Object.entries(raw(sheet, trips)).map(([g, n]) => [g, Math.max(0, n)]));

  // ---------- 釘一樣 ----------
  function lacks(sheet, trips, item) {
    const have = raw(sheet, trips), out = {};
    for (const [g, n] of Object.entries(needs(sheet, item))) if (n > have[g]) out[g] = n - have[g];
    return out;
  }
  const total = (o) => Object.values(o).reduce((a, b) => a + b, 0);
  function choices(sheet, trips) {            // 還沒蓋的、開了的，差最少的在前
    const have = built(sheet), top = openRows(sheet);
    return ITEMS.filter((it) => !have[it] && split(it).tier <= top)
      .map((it, i) => ({ item: it, lack: lacks(sheet, trips, it), i }))
      .sort((a, b) => total(a.lack) - total(b.lack) || a.i - b.i);
  }
  // { item, how }：how 是 own（自己釘的）、auto（村民挑的）、off（選了不釘）、done（30 樣都蓋好）
  function pinned(sheet, trips) {
    const list = choices(sheet, trips);
    if (!list.length) return { item: null, how: "done" };
    if (sheet.pin && sheet.pin.item === "") return { item: null, how: "off" };
    if (sheet.pin && list.some((c) => c.item === sheet.pin.item)) return { item: sheet.pin.item, how: "own" };
    return { item: list[0].item, how: "auto" };
  }
  // 收下那一刻記的：缺多的先裝；不缺、沒釘就不記（undefined）
  function plan(sheet, trips) {
    const pin = pinned(sheet, trips);
    if (!pin.item) return undefined;
    const list = Object.entries(lacks(sheet, trips, pin.item)).sort((a, b) => b[1] - a[1] || GOODS.indexOf(a[0]) - GOODS.indexOf(b[0]));
    return list.length ? list : undefined;
  }

  // ---------- 動作 ----------
  const copy = (s) => JSON.parse(JSON.stringify(s));
  const empty = () => ({ v: 4, plots: {}, marks: {}, nodes: {}, swaps: {}, carry: {}, pin: null });
  function build(sheet, trips, item, plot, tag, now) {
    if (sheet.plots[plot]) return null;
    const have = built(sheet), { tier } = split(item);
    if (tier > 0 && (have[item] || siteOf(sheet, item) || tier > openRows(sheet))) return null;
    if (total(lacks(sheet, trips, item)) > 0) return null;
    const parts = price(item, have), next = copy(sheet);
    next.plots[plot] = { typeId: tag, tier, item, paid: total(parts), parts, startedAt: now, doneAt: now };
    next.marks[plot] = Math.max(now, (sheet.marks[plot] ?? 0) + 1);
    return next;
  }
  function give(sheet, trips, item, now) {    // 舊的工地：有多少送多少
    const next = copy(sheet), i = Object.keys(next.plots).find((k) => itemOf(next.plots[k]) === item && !isDone(next.plots[k]));
    if (i == null) return null;
    const p = next.plots[i], n = Math.min(oldPrice(p) - p.paid, balance(sheet, trips)[goodOfTag(p.typeId)]);
    if (n <= 0) return null;
    p.paid += n;
    if (isDone(p)) p.doneAt = now;
    next.marks[i] = Math.max(now, (sheet.marks[i] ?? 0) + 1);
    return next;
  }
  // item：三十樣之一、""＝不釘、"auto"＝讓村民挑。村民挑也要記時刻，別台舊的「不釘」才蓋不回來
  const isPin = (item) => item === "" || item === AUTO || (isItem(item) && split(item).tier > 0);
  function setPin(sheet, item, now) { const next = copy(sheet); next.pin = { item, time: Math.max(now, (sheet.pin?.time ?? 0) + 1) }; return next; }

  // ---------- 讀舊檔、合併 ----------
  // 讀：第 3 版沒有的欄位當空的，其他一個字都不動。沒有「換算」這個動作，所以讀幾次都一樣。
  function read(file) {
    if (!file || typeof file.v !== "number" || file.v > 4) return null;
    const s = { ...empty(), plots: file.plots || {}, marks: file.marks || {}, nodes: file.nodes || {}, swaps: file.swaps || {} };
    if (file.v === 4) { s.carry = file.carry || {}; s.pin = file.pin || null; }
    return tidy(copy(s));
  }
  function tidy(s) {
    for (const i of Object.keys(s.plots)) {
      const p = s.plots[i];
      if (p.item && !isItem(p.item)) { delete s.plots[i]; continue; }
      if (p.item) {
        const base = basePrice(p.item), parts = {};
        for (const g of Object.keys(base)) parts[g] = Math.min(base[g], Math.max(0, p.parts?.[g] ?? 0));
        p.parts = parts; p.paid = total(parts);
      } else { p.paid = Math.min(p.paid, oldPrice(p)); if (isDone(p)) p.doneAt ??= p.startedAt; }
      if (s.marks[i] == null) s.marks[i] = p.doneAt ?? p.startedAt;
    }
    s.plots = pick(Object.entries(s.plots), s.marks);
    if (s.pin && !isPin(s.pin.item)) s.pin = null;
    return s;
  }
  // 一塊地只留一樣、同一樣只留一塊：蓋好的先於工地，再來時刻晚的、編號小的、字大的。留的那一塊只會越來越新，
  // 被丟掉的時刻留著（空的），所以搬走之後碰到舊檔也不會兩塊一起不見。list：[編號, 地塊]，同一個編號可以有好幾樣
  function pick(list, marks) {
    const rank = ([i, p], [j, q]) => isDone(q) - isDone(p) || marks[j] - marks[i] || i - j || (deep(p) < deep(q) ? 1 : -1);
    const seen = new Set(), out = {};
    for (const [i, p] of [...list].sort(rank)) {
      const key = itemOf(p) || (p.tier > 0 ? p.typeId + "/" + p.tier : null);
      if (i in out || (key && seen.has(key))) continue;
      if (key) seen.add(key);
      out[i] = p;
    }
    return out;
  }
  // 每塊地只看時刻最晚的那幾份；同一刻空的沒有意見：真的拆掉、搬走一定比較晚，同一刻的空格只會是清理重複留下的。
  // 一起挑、不先兩兩分勝負：同一塊地的贏家因為重複被丟掉時，輪到輸的那一樣，再合一次才不會變
  function merge(a, b) {
    const out = copy(a);
    for (const [i, m] of Object.entries(b.marks)) out.marks[i] = Math.max(m, a.marks[i] ?? m);
    out.plots = pick([a, b].flatMap((s) => Object.entries(s.plots).filter(([i]) => s.marks[i] === out.marks[i])), out.marks);
    for (const [k, n] of Object.entries(b.nodes)) if (!out.nodes[k] || n.time < out.nodes[k].time || (n.time === out.nodes[k].time && deep(n) < deep(out.nodes[k]))) out.nodes[k] = n;
    for (const f of ["swaps", "carry"]) for (const [k, n] of Object.entries(b[f])) if (!out[f][k] || deep(n) < deep(out[f][k])) out[f][k] = n;
    if (b.pin && (!out.pin || b.pin.time > out.pin.time || (b.pin.time === out.pin.time && b.pin.item > out.pin.item))) out.pin = b.pin;
    return tidy(copy(out));
  }
  const deep = (x) => (Array.isArray(x) ? "[" + x.map(deep) + "]" : x && typeof x === "object" ? "{" + Object.keys(x).sort().map((k) => k + ":" + deep(x[k])) + "}" : String(x));

  const api = { GOODS, GODS, NAMES, ITEMS, AUTO, OPEN_AT, SMALL, MAIN, SIDE, PAIR, goodOfTag, split, nameOf, itemOf, isDone, built, basePrice, price, needs, siteOf,
    openRows, landRows, bonus, spread, tripTotal, raw, balance, lacks, total, choices, pinned, plan, empty, build, give, setPin, read, merge, deep };
  if (typeof module !== "undefined") module.exports = api; else root.L = api;
})(typeof self !== "undefined" ? self : this);
