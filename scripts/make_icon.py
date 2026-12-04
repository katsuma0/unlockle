"""Draws the placeholder app icon: a 3x3 letter-tile grid with an open padlock.
Run: python3 scripts/make_icon.py  (needs Pillow)"""
from PIL import Image, ImageDraw

S = 1024
img = Image.new("RGB", (S, S), (24, 28, 36))
d = ImageDraw.Draw(img)

teal, amber, slate = (46, 163, 140), (232, 170, 60), (78, 86, 102)
pattern = [
    [slate, amber, slate],
    [amber, teal, slate],
    [teal, teal, teal],
]
tile, gap = 220, 34
grid = tile * 3 + gap * 2
x0 = (S - grid) // 2
y0 = (S - grid) // 2 + 20
for r, row in enumerate(pattern):
    for c, col in enumerate(row):
        x = x0 + c * (tile + gap)
        y = y0 + r * (tile + gap)
        d.rounded_rectangle([x, y, x + tile, y + tile], radius=34, fill=col)

# Open padlock, sitting on the top-right of the grid.
bx, by, bw, bh = 600, 300, 300, 240
d.rounded_rectangle([bx, by, bx + bw, by + bh], radius=40, fill=(250, 250, 245))
# shackle, swung open to the right
sw = 38
d.arc([bx + 120, by - 210, bx + 120 + 230, by + 20], start=180, end=360, fill=(250, 250, 245), width=sw)
d.rectangle([bx + 120, by - 95, bx + 120 + sw, by + 10], fill=(250, 250, 245))
# keyhole
cx, cy = bx + bw // 2, by + bh // 2 - 10
d.ellipse([cx - 26, cy - 26, cx + 26, cy + 26], fill=(24, 28, 36))
d.polygon([(cx - 14, cy + 10), (cx + 14, cy + 10), (cx + 20, cy + 70), (cx - 20, cy + 70)], fill=(24, 28, 36))

img.save("App/Assets.xcassets/AppIcon.appiconset/AppIcon.png")
