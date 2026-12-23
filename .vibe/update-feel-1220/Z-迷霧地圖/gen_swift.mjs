// 把原型的配方、句子、地圖答案轉成 Swift，不用手抄。用法：node gen_swift.mjs（改了 logic.js 再跑一次）
// 地圖答案出貨之後不能再變：已出貨的地區，產生規則永遠不改（規格 2.1）
import fs from "node:fs";
const code = fs.readFileSync(new URL("./logic.js", import.meta.url), "utf8");
const L = new Function(code + ";return {makeWorld,THING,MIX,FINDS,SIGHT,SIGN,FLOP,ALIVE,FX,BASE_LINE,ALL}")();
const root = new URL("../../../ios-native/", import.meta.url);
const places = ["river", "forest", "mountain"], order = places.flatMap(p => L.FINDS.filter(f => L.THING[f][2] === p));
if (order.length !== 24) throw Error("不是 24 樣");
// 存檔用的編號定了不能改，先換成跟正式版名字對得上的
const RENAME = { gatekeeper: "guest", knocker: "doorChild", totem: "stumps", chatter: "bigChick", riverFlag: "pen" };
const id = m => RENAME[m] || m, made = new Set(L.MIX.map(m => m.id));
const item = k => k === "campfire" ? ".fire" : k === "blade" || k === "jar" ? `.keep(.${k})` : made.has(k) ? `.made(.${id(k)})`
  : `.find(TripFind(place: .${L.THING[k][2]}, number: ${order.filter(f => L.THING[f][2] === L.THING[k][2]).indexOf(k) + 1}))`;
const effect = { wheel: ".wheel", boat: ".boat", sight: ".sight", folk: ".folk", river: ".reveal(.river)", forest: ".reveal(.forest)", mountain: ".reveal(.mountain)" };
const HEAD = "/// 由 .vibe/update-feel-1220/Z-迷霧地圖/gen_swift.mjs 從原型轉出來，不手改。\n";
const out = {};
out["Douzhang/Core/MixTable.swift"] = `import Foundation

${HEAD}/// 湊出來的東西。rawValue 寫進存檔與雲端，定了就不能改。
enum MixKind: String, CaseIterable, Sendable {
${L.MIX.map(m => `    case ${id(m.id)}`).join("\n")}
}

extension MixRule {
    /// 二十八個配方。順序就是村民給提示的先後
    static let all: [MixRecipe] = [
${L.MIX.map(m => `        MixRecipe(
            made: .${id(m.id)},
            first: ${item(m.a)},
            second: ${item(m.b)},
            effect: ${m.fx ? effect[m.fx] : "nil"}
        ),`).join("\n")}
    ]

    /// 會自己動的：兩樣都是的時候，沒湊成的句子換一組
    static let alive: Set<TripItem> = [
${L.ALIVE.map(k => `        ${item(k)},`).join("\n")}
    ]
}
`;
out["Douzhang/Design/WordsMixLines.swift"] = `import Foundation

${HEAD}/// 湊出來的二十八樣：名字、那句話、湊成之前村民的提示。
extension WordsMix {
    struct Entry {
        var name: String
        var line: String
        var hint: String
    }

    static let entries: [MixKind: Entry] = [
${L.MIX.map(m => `        .${id(m.id)}: Entry(
            name: "${m.name}",
            line: "${m.line}",
            hint: "${m.hint}"
        ),`).join("\n")}
    ]
}
`;
const list = (a, pad) => a.map(s => `${pad}"${s}",`).join("\n");
const bio = { meadow: ".meadow", river: ".river", forest: ".forest", mountain: ".mountain" };
out["Douzhang/Design/WordsLandLines.swift"] = `import Foundation

${HEAD}/// 走到風景時的一句話、沒湊成時的一句話。{a}{b} 是兩樣的名字，{o} 是營火、石刀、水罐以外的那一樣。
extension WordsLand {
    static let sights: [LandBio: [String]] = [
${Object.entries(L.SIGHT).map(([k, v]) => `        ${bio[k]}: [\n${list(v, "            ")}\n        ],`).join("\n")}
    ]
}

extension WordsMix {
    static let flops: [MixFlop: [String]] = [
${Object.entries(L.FLOP).map(([k, v]) => `        .${k}: [\n${list(v, "            ")}\n        ],`).join("\n")}
    ]
}
`;
const letter = { meadow: "m", river: "r", forest: "f", mountain: "h" }, kind = { camp: "#", base: "^", track: "*", sight: "." };
const seeds = [0, 1, 7, 42, 1000, 65535, 123456789, 2147483648, 4294967295];
// SwiftFormat 的寫法：六位數以上每三位一個底線
const num = n => String(n).length < 6 ? String(n) : String(n).replace(/\B(?=(\d{3})+$)/g, "_");
// 一個型別不能超過 200 行，所以分兩段放
const halves = [["small", seeds.slice(0, 5)], ["large", seeds.slice(5)]];
const rows = (w, f) => Array.from({ length: 11 }, (_, y) => `            "${w.slice(y * 11, y * 11 + 11).map(f).join("")}",`).join("\n");
out["DouzhangTests/LandAnswers.swift"] = `@testable import Douzhang

${HEAD}/// 九個種子的完整地圖。這裡紅了就是有人改到產生規則：別人走過的地方會換掉，不准改答案，要改回程式。
/// lands：m 草地 r 河邊 f 森林 h 山上。things：# 家 ^ 平地 * 腳印 . 風景 a–x 固定的發現（TripFind.all 的順序）。
/// rolls：每一格的 roll 乘上第幾格（1 起）加總。
struct LandAnswer {
    var seed: UInt32
    var lands: [String]
    var things: [String]
    var rolls: Int

    static let all = small + large
}

${halves.map(([name, some]) => `extension LandAnswer {
    private static let ${name}: [LandAnswer] = [
${some.map(s => { const w = L.makeWorld(s); return `        LandAnswer(
            seed: ${num(s)},
            lands: [
${rows(w, t => letter[t.bio]).replace(/^ {12}/gm, "                ")}
            ],
            things: [
${rows(w, t => t.kind === "find" ? String.fromCharCode(97 + order.indexOf(t.id)) : kind[t.kind]).replace(/^ {12}/gm, "                ")}
            ],
            rolls: ${num(w.reduce((n, t, i) => n + t.roll * (i + 1), 0))}
        ),`; }).join("\n")}
    ]
}
`).join("\n")}`;
const target = process.argv[2] === "--check" ? null : root;
for (const [name, text] of Object.entries(out)) {
  const long = text.split("\n").filter(l => l.length > 100); if (long.length) throw Error(name + " 太長：" + long[0]);
  if (target) fs.writeFileSync(new URL(name, target), text);
  console.log(name, text.split("\n").length, "行");
}
