"""Derive transparent animation layers from the supplied 120 x 96 hero atlas.

Requires Pillow. Run after copying field.png into game/art/heroes.
Coordinates correspond to pixels in the user-provided source cells.
"""
from pathlib import Path
from math import hypot

from PIL import Image, ImageChops, ImageDraw

ART = Path(__file__).resolve().parent / "game" / "art" / "heroes"
CELL = (120, 96)
PIVOT = (60, 90)
SOURCE = Image.open(ART / "field.png").convert("RGBA")

BRAD_HEAD = [
    (45, 8), (76, 8), (76, 22), (72, 22), (72, 31), (67, 33),
    (64, 33), (60, 32), (58, 31), (54, 30), (53, 28), (50, 27),
    (48, 25), (47, 22), (44, 22),
]
HIKARI_HEAD = [
    (52, 12), (61, 12), (66, 15), (68, 15), (75, 19), (78, 23),
    (77, 29), (73, 34), (73, 36), (76, 38), (78, 43), (75, 46),
    (71, 41), (67, 40), (63, 37), (60, 35), (59, 33), (56, 33),
    (55, 34), (51, 32), (51, 25),
]
HIKARI_TAIL = [
    (24, 7), (63, 7), (64, 16), (58, 17), (54, 23), (53, 31),
    (52, 34), (50, 36), (49, 40), (51, 43), (48, 47), (45, 45),
    (41, 43), (40, 50), (37, 54), (29, 54), (23, 45), (23, 21),
]


def frame(column, row):
    x, y = column * CELL[0], row * CELL[1]
    return SOURCE.crop((x, y, x + CELL[0], y + CELL[1]))


def polygon(points):
    alpha = Image.new("L", CELL)
    ImageDraw.Draw(alpha).polygon(points, fill=255)
    return alpha


def mask(image, alpha):
    result = image.copy()
    result.putalpha(ImageChops.multiply(image.getchannel("A"), alpha))
    return result


def atlas(images, name):
    output = Image.new("RGBA", (len(images[0]) * CELL[0], len(images) * CELL[1]))
    for row, cells in enumerate(images):
        for column, image in enumerate(cells):
            output.paste(image, (column * CELL[0], row * CELL[1]))
    output.save(ART / name)


# Each intermediate uses the source silhouette above the belt and newly
# authored lower-body pixels in the same palette. Coordinates are native pixels.
UPPER = [
    [(25, 0), (119, 0), (119, 62), (81, 62), (76, 63), (70, 64),
     (65, 64), (61, 66), (55, 66), (51, 64), (47, 63), (45, 61), (42, 55),
     (25, 55)],
    [(0, 0), (119, 0), (119, 86), (80, 66), (76, 63), (73, 62),
     (68, 64), (64, 65), (58, 66), (54, 65), (49, 63), (45, 61), (0, 63)],
]
LEGS = [
    [
        (((56, 60), (49, 73), (39, 70), (-4, -4)), ((64, 61), (71, 75), (75, 86), (8, 0))),
        (((64, 61), (75, 70), (84, 86), (8, -2)), ((56, 61), (47, 70), (34, 74), (-2, 5))),
        (((63, 61), (76, 68), (82, 74), (7, -3)), ((58, 61), (55, 74), (57, 86), (7, 0))),
    ],
    [
        (((56, 59), (49, 72), (40, 68), (-5, 1)), ((64, 62), (72, 75), (75, 86), (6, 0))),
        (((65, 61), (78, 68), (86, 86), (8, -3)), ((56, 61), (47, 73), (33, 77), (-3, -2))),
        (((65, 60), (75, 64), (81, 73), (8, -3)), ((57, 61), (55, 74), (55, 86), (6, 0))),
    ],
]
INKS = [
    ["#0b0716", "#312830", "#443632", "#54443a", "#6b523e", "#a87750", "#c68c5f"],
    ["#0b0719", "#262138", "#584762", "#87769a", "#bbadc8", "#eee8f2", "#ffffff"],
]


def mix(a, b, v):
    return (a[0] + (b[0] - a[0]) * v, a[1] + (b[1] - a[1]) * v)


def pad(a, b, a_width, b_width, offset=0):
    vector = (b[0] - a[0], b[1] - a[1])
    length = hypot(*vector)
    axis = (vector[1] / length, -vector[0] / length)
    return [(round(p[0] + axis[0] * (sign * w + offset)),
             round(p[1] + axis[1] * (sign * w + offset)))
            for p, w, sign in [(a, a_width, -1), (a, a_width, 1),
                               (b, b_width, 1), (b, b_width, -1)]]


def paint_leg(row, leg, key_light):
    hip, knee, ankle, toe = leg
    tip = (ankle[0] + toe[0], ankle[1] + toe[1])
    surface = Image.new("RGBA", CELL)
    draw = ImageDraw.Draw(surface)
    ink, shadow, dark, mid, lit, bright, gleam = INKS[row]
    if not key_light:
        bright, gleam = (lit, bright)
    upper = (5.5, 4.6) if row == 0 else (4.2, 3.6)
    lower = (4.2, 3.2) if row == 0 else (3.5, 2.7)
    draw.polygon(pad(hip, knee, *upper), fill=dark, outline=ink)
    draw.polygon(pad(mix(hip, knee, .09), mix(hip, knee, .81), upper[0]-1.8, upper[1]-1.3, .35),
                 fill=mid if row == 0 else "#c07355")
    draw.polygon(pad(mix(hip, knee, .35), mix(hip, knee, .64), 2.4, 1.3, .45),
                 fill=lit if row == 0 else "#ef8873")
    draw.polygon(pad(knee, ankle, *lower), fill=mid if row == 0 else lit, outline=ink)
    draw.polygon(pad(mix(knee, ankle, .16), mix(knee, ankle, .87), lower[0]-1.5, lower[1]-1.1, .45),
                 fill=lit if row == 0 else bright)
    draw.polygon(pad(mix(knee, ankle, .41), mix(knee, ankle, .72), .8, .7, 1.4),
                 fill=bright if row == 0 else gleam)
    draw.polygon(pad(ankle, tip, 3.2, 1.7), fill=dark, outline=ink)
    draw.polygon(pad(mix(ankle, tip, .06), mix(ankle, tip, .86), 1.4, .5, .35),
                 fill=mid if row == 0 else bright)
    draw.polygon(pad(mix(ankle, tip, .27), mix(ankle, tip, .96), .7, .38, .85),
                 fill=lit if row == 0 else gleam)
    draw.polygon(pad(mix(hip, knee, .73), mix(knee, ankle, .22), upper[1]-.7, lower[0]-.4),
                 fill=bright if row == 0 else "#a65d46", outline=shadow)
    draw.polygon(pad(mix(hip, knee, .82), mix(knee, ankle, .12), 2.3, 1.7, .2),
                 fill=gleam if row == 0 else "#ffbe7f")
    for v in [.34, .89]:
        location = mix(knee, ankle, v)
        draw.polygon(pad(mix(knee, ankle, v-.04), mix(knee, ankle, v+.05),
                         lower[0] - v, lower[0] - v), fill=dark if row == 0 else "#a65d46")
    return surface


def stride_frames(row):
    source = frame(2, row)
    body = mask(source, polygon(UPPER[row]))
    poses = []
    for far, near in LEGS[row]:
        image = Image.new("RGBA", CELL)
        image.alpha_composite(paint_leg(row, far, False))
        image.alpha_composite(paint_leg(row, near, True))
        image.alpha_composite(body)
        image.paste((0, 0, 0, 0), (0, PIVOT[1], CELL[0], CELL[1]))
        poses.append(image)
    return poses


def dye_mask(image, row, pose):
    result = Image.new("RGBA", CELL)
    pixels = result.load()
    for y in range(CELL[1]):
        for x in range(CELL[0]):
            red, green, blue, alpha = image.getpixel((x, y))
            if not alpha:
                continue
            if row == 0:
                # Brown and olive textile/straps, avoiding skin and weapon tones.
                low = 29 if pose == 4 else 15
                active = (x < 76 and y >= low and red > blue + 8
                          and green > blue + 4 and red < 170 and red < green * 1.60)
                # Aircraft headset/skin/held rifle remain original.
                active = active and not (y < (51 if pose == 4 else 35) and x > 59)
                active = active and not (y >= 34 and y <= 54 and x > 67)
            else:
                # Blue fabric and ribbon. Saturated cold iris/white steel stay original.
                active = ((blue - red >= 9 and blue - green >= 8 and blue <= 150)
                          and not (y < 35 and x >= 61)
                          and (x <= 77 or pose == 2 and x <= 86))
            if active:
                pixels[x, y] = (255, 255, 255, alpha)
    return result


def main():
    heads = [[mask(frame(column, row), polygon(BRAD_HEAD if row == 0 else HIKARI_HEAD))
              for column in range(2)] for row in range(2)]
    atlas(heads, "rig_heads.png")
    mask(frame(0, 1), polygon(HIKARI_TAIL)).save(ART / "rig_tail.png")
    original_masks = [[dye_mask(frame(column, row), row, column) for column in range(5)]
                      for row in range(2)]
    atlas(original_masks, "field_uniform_mask.png")
    runs = [stride_frames(row) for row in range(2)]
    atlas(runs, "run.png")
    atlas([[dye_mask(image, row, 2) for image in runs[row]] for row in range(2)],
          "run_uniform_mask.png")


if __name__ == "__main__":
    main()
