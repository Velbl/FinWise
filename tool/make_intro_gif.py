"""Builds docs/media/finwise-intro.gif (app intro + feature tour).

Usage: python3 tool/make_intro_gif.py   (needs Pillow)
Texts mirror the tour cards in lib/l10n/app_en.arb.
"""
from PIL import Image, ImageDraw, ImageFont
import textwrap

W, H = 540, 960
BG, ACC, MUTED, DOT = (20, 22, 31), (78, 205, 196), (156, 163, 175), (58, 63, 80)
FONT = "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf"
BOLD = "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"

SLIDES = [
    ("Welcome to FinWise", "Track income, spending, goals and investments, all backed by your own Google Sheet. You own your data.", "F"),
    ("Incomes", "Add your recurring salary and one-off income. It drives your budget and savings.", "+"),
    ("Outcomes", "Log everyday spending, keep fixed expenses in order and follow your loans, all in one tab.", "-"),
    ("Home", "Your control room: net worth, budget, goals and trends at a glance. Tap a tile to open the details.", "H"),
    ("Assets", "Track what you own, such as property or a car, and the loan linked to each asset.", "A"),
    ("Portfolio", "Follow investments, import IBKR trades, prepare the tax report and project future growth.", "P"),
    ("Ready to start?", "Set your monthly income and review the budget. Replay this tour anytime from the settings menu.", "✓"),
]

def font(path, size):
    return ImageFont.truetype(path, size)

def frame(i, shift=0):
    im = Image.new("RGB", (W, H), BG)
    d = ImageDraw.Draw(im)
    title, body, glyph = SLIDES[i]
    x = 48 + shift
    d.rounded_rectangle([x, 250, x + 110, 360], 28, fill=(30, 58, 62))
    g = font(BOLD, 60)
    d.text((x + 55, 305), glyph, font=g, fill=ACC, anchor="mm")
    d.text((x, 410), title, font=font(BOLD, 40), fill="white")
    y = 480
    for line in textwrap.wrap(body, 30):
        d.text((x, y), line, font=font(FONT, 24), fill=MUTED)
        y += 38
    n = len(SLIDES)
    total = n * 8 + 22 - 8 + (n - 1) * 8
    dx = (W - total) // 2
    for k in range(n):
        w = 22 if k == i else 8
        d.rounded_rectangle([dx, 860, dx + w, 868], 4, fill=ACC if k == i else DOT)
        dx += w + 8
    return im

frames, durations = [], []
for i in range(len(SLIDES)):
    frames.append(frame(i)); durations.append(2800 if i else 3200)
    if i + 1 < len(SLIDES):
        for s in (-90, -240):  # quick slide-out
            frames.append(frame(i, s)); durations.append(60)
frames[0].save("docs/media/finwise-intro.gif", save_all=True,
               append_images=frames[1:], duration=durations, loop=0, optimize=True)
