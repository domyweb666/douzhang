import json, sys

REF = "ef71784d-a71e-44ad-8b1e-9b2a49132297"

STYLE = ("Use the attached reference image as the character model sheet: draw exactly the same tomato character with the same "
         "round slightly squat body, same green star-shaped calyx and short stem, same face, same proportions, same outline thickness "
         "and same colors. Do not copy the loose green leaf from the reference image; it is not part of the character. The character: one plump, round, slightly squat tomato body in ripe tomato red (#E5553C) with a darker red "
         "(#B83A26) shaded crescent along its lower side, two small dark dot eyes, a small smile, small soft pink-coral blush cheeks "
         "(#F59A85), and on top of its head the tomato's green star-shaped calyx of five pointed sepal leaves in leaf green (#6FAE52 and "
         "#4E8B3A) with one tiny short green stem. No legs; no arms unless the scene below asks for tiny stubby ones. Style: bold-outline "
         "cartoon sticker illustration. Thick, even, dark warm-brown outline (#3A1E1A) around every shape, flat color fills, only a couple "
         "of small highlights, playful and cheerful. Colors limited to tomato red #E5553C and #B83A26, leaf green #6FAE52 and #4E8B3A, "
         "pink-coral #F59A85, the dark brown outline, plus at most one accent color.")

END = ("Isolated on a fully transparent background. The tomato character is the main subject, large and centered; the props touch or "
       "overlap it so everything forms one connected silhouette. The whole group fully visible with generous empty margin on all sides, "
       "nothing cropped. No text, no letters, no numbers, no watermark. No border, no white outline, no sticker edge, no frame. No drop "
       "shadow, no ground shadow, no background scenery, no other objects besides those described.")

SCENES = {
    "beans10": "the tomato character sits snugly inside a small round woven bamboo basket in light straw tan (#D9B98C), three small red tomatoes tucked beside it in the basket, its face and calyx above the rim. Accent color: light straw tan.",
    "beans50": "the tomato character sits proudly beside a small open wooden crate filled halfway with small round red tomatoes, the crate made of plain light-wood slats with no markings, about as tall as the character and touching its body. Accent color: light wood brown (#D9B98C).",
    "beans100": "the tomato character holds up a small triangular pennant flag on a short wooden stick with one tiny stubby arm; the flag is bright yellow (#FFD84A) with one single simple five-pointed star on it in tomato red, no writing; one small sparkle beside the flag; proud happy smile. Accent color: bright yellow.",
    "beans300": "the tomato character stands proudly in front of a short row of tomato garden trellis behind it: three simple light-wood stakes with green tomato vines twined around them and a few small red tomatoes hanging, the trellis a little taller than the character and touching its back. Accent color: light wood brown (#D9B98C).",
    "days10": "the tomato character stands beside a small cream (#F8EAD2) desk calendar page with a tomato-red binding strip and two rings at the top; the page shows a simple grid of small squares, several of them filled with tiny red dots, no numbers and no letters; the calendar is a little smaller than the character and touches its body. Accent color: cream.",
    "day4": "four small cherry tomatoes, each with a tiny green calyx and no face, are arranged evenly in a ring around the tomato character, each touching the character's outline, the character smiling contentedly in the middle.",
    "day8": "the tomato character sits proudly beside a big round cream (#F8EAD2) plate heaped with a pile of small red tomatoes, the plate wider than the character and touching its body, happy satisfied smile. Accent color: cream.",
    "long50": "the tomato character does a big happy lazy stretch: its round body stretched a little taller than usual, both tiny stubby arms raised straight up overhead, eyes happily squeezed closed, a contented smile, two small curved motion lines on each side of its body.",
    "flow": "the tomato character is absorbed in reading an open book held with tiny stubby arms, focused calm expression with eyes looking down at the pages; the pages are plain cream with only a few faint grey lines, no letters; three small forward-pointing chevron arrows in leaf green (#6FAE52) float to its right in a row, pointing right, the first one touching the book. Accent color: cream.",
    "minutes1000": "the tomato character sits beside a small hourglass about two thirds of its height, the hourglass with a light wood frame and pale glass, tomato-red sand trickling into the bottom half, the hourglass touching its body; calm happy smile. Accent color: light wood brown (#D9B98C).",
    "minutes6000": "the tomato character stands proudly on the very top of a small rounded green hill, the hill in leaf green (#6FAE52) with a darker green (#4E8B3A) shaded side and a thick dark brown outline, wider than the character and forming the bottom of the picture; one tiny sparkle beside its head; proud happy smile.",
    "clue": "the tomato character holds a short yellow pencil with a pink eraser end in one tiny stubby arm, writing on a small bright yellow (#FFD84A) square sticky note beside it; the note is blank except for one short wavy scribble line, no letters; the note touches its body. Accent color: bright yellow.",
    "thought": "the tomato character with eyes happily closed, a small glowing pale-yellow light bulb floating just above its calyx, touching the leaves. Accent color: pale yellow.",
    "ping": "the tomato character with a calm, composed, relaxed small smile and steady eyes, completely unbothered; beside it a small rounded cream (#F8EAD2) speech bubble with three dark dots inside, the bubble's tail pointing toward the character and touching its side. Accent color: cream.",
    "tags3": "three small blank rectangular paper tags hang side by side from short dark strings tied to the character's calyx, dangling down beside its right side: one tag red (#D93B2B), one orange (#F5A03C), one yellow (#FFD84A), each with a tiny hole and no markings; the character looks pleased. Accent colors: orange and yellow.",
    "done": "the tomato character holds up a small triangular pennant flag on a short wooden stick with one tiny stubby arm; the flag is leaf green (#6FAE52) with one bold cream check mark on it; cheerful proud expression with eyes happily closed.",
}


def prompt(code):
    return f"{STYLE} Scene: {SCENES[code]} {END}"


def request(index, code):
    return {"index": index, "params": {
        "model": "auto", "aspect_ratio": "1:1", "background": "transparent", "output_format": "png",
        "quality": "low", "resolution": "1k", "use_unlim": False,
        "medias": [{"value": REF, "role": "image_references"}],
        "prompt": prompt(code)}}


if __name__ == "__main__":
    codes = sys.argv[1:]
    print(json.dumps([request(i, c) for i, c in enumerate(codes)], ensure_ascii=False))

REGEN = {
    "minutes6000": "the tomato character stands proudly on the pointed summit of a cartoon mountain below it; the mountain is a tall triangular peak in leaf green (#6FAE52) with a darker green (#4E8B3A) shaded side and a thick dark brown outline, wider than the character and taller than the character, filling the lower half of the picture, the character sitting right on the tip; one tiny sparkle beside its head; proud happy smile.",
    "ping": "the tomato character with a calm, unbothered expression: eyes gently half-closed and relaxed, a small serene smile, as if nothing can rush it; at its upper right a large rounded cream (#F8EAD2) speech bubble about as big as the character's face, with three bold dark dots inside, the bubble's tail touching the character's side. Accent color: cream.",
    "clue": "the tomato character holds a short yellow pencil with a pink eraser end, gripped in one tiny stubby red arm that sticks out from the side of its body outside the body outline, writing on a small bright yellow (#FFD84A) square sticky note beside it on the right; the note is blank except for two short wavy scribble lines, no letters; the note touches its body. No lines drawn on the belly. Accent color: bright yellow.",
}
SCENES_V1 = dict(SCENES)
SCENES.update(REGEN)
