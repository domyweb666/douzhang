// 用原型的規則走幾趟，把地圖現在的樣子印成 JSON，給 land_mock.py 畫。用法：node land_mock.mjs [種子] [幾趟]
import { readFileSync } from "node:fs";
const code = readFileSync(new URL("../Z-迷霧地圖/logic.js", import.meta.url), "utf8");
const rule = new Function(code + "\nreturn {makeWorld,newGame,walk,dice,frontier,signAt,isOpen,nextStep,ALL,HOME,xy,gap};")();
const seed = Number(process.argv[2] ?? 7), trips = Number(process.argv[3] ?? 18);
const world = rule.makeWorld(seed), game = rule.newGame(seed), roll = rule.dice(seed + 99);
for (let k = 0; k < trips; k++) rule.walk(game, world, k % 3 === 0, roll);
game.folk = 5;
const edge = rule.frontier(game);
const signs = rule.ALL.filter(i => rule.signAt(game, world, i));
game.target = signs.sort((a, b) => Math.min(...edge.map(e => rule.gap(e, b))) - Math.min(...edge.map(e => rule.gap(e, a))))[0] ?? -1;
const next = game.target < 0 ? -1 : rule.nextStep(game, world, () => 0);
console.log(JSON.stringify({
  seed, target: game.target, next, folk: game.folk,
  tiles: rule.ALL.map(i => ({ bio: world[i].bio, kind: world[i].kind, open: rule.isOpen(game, i), got: game.got[i], way: game.prints[i], sign: rule.signAt(game, world, i), edge: edge.includes(i) })),
}));
