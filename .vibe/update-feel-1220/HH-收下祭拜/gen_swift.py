"""把 poses.py 的圖（every()）寫成 Swift 的 PixelSprite。改了 poses.py 就重跑這支，不要手改產生的檔。
用法：python gen_swift.py　（寫 ios-native/Douzhang/UI/PixelArtRite*.swift 三個檔）
"""

from pathlib import Path

from poses import BODY, FOLK, GOODS, every

OUT = Path(__file__).resolve().parents[3] / "ios-native/Douzhang/UI"
NAMES = {"runA": "runWide", "runB": "runNarrow"}
KIND = {"paint": "pigment"}
NOTE = {"villager": "村民", "farmer": "農夫", "smith": "鐵匠", "scholar": "書生"}
TAIL = "。\n/// 由 .vibe/update-feel-1220/HH-收下祭拜/gen_swift.py 從 poses.py 產生，不要手改。"
ART = every()


def rows(lines, pad):
    return "".join(f'{pad}    "{row}",\n' for row in lines)


def look(name):
    out = f"    /// {NOTE[name]}\n    static let {name} = PixelRiteLook(\n"
    parts = []
    for pose in BODY:
        parts.append(
            f"        {NAMES.get(pose, pose)}: PixelSprite([\n{rows(ART[f'{name}_{pose}'], '        ')}        ])"
        )
    return out + ",\n".join(parts) + "\n    )\n"


def folk(path, names, note):
    body = "\n".join(look(name) for name in names)
    path.write_text(f"/// {note}{TAIL}\nextension PixelArtRite {{\n{body}}}\n", encoding="utf-8", newline="\n")


names = list(FOLK)
folk(OUT / "PixelArtRiteFolk.swift", names[:2], "側面的村民與農夫，各八格")
folk(OUT / "PixelArtRiteFolkMore.swift", names[2:], "側面的鐵匠與書生，各八格")
goods = "".join(
    f"        .{KIND.get(kind, kind)}: PixelSprite([\n{rows(ART[f'good_{kind}'], '        ')}        ]),\n"
    for kind in GOODS
)
(OUT / "PixelArtRiteGoods.swift").write_text(
    f"/// 物資的小包：一包十份，疊成一堆。全部 7 格寬、5 格高{TAIL}\nextension PixelArtRite {{\n"
    f"    static let parcels: [TribeGoods: PixelSprite] = [\n{goods}    ]\n}}\n",
    encoding="utf-8",
    newline="\n",
)
print(len(ART), "張")
