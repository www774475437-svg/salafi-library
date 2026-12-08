import sys
from PIL import Image, ImageDraw, ImageFilter
S = 4
IVORY = (248, 242, 228); INK = (26, 23, 21); PAGE = (251, 247, 238); WINE = (124, 36, 44); GOLD = (201, 163, 84)

def book(w, h, label):
    """One upright book, drawn flat, later slanted."""
    w, h = w * S, h * S
    im = Image.new('RGBA', (w, h), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    r = 34 * S
    d.rounded_rectangle([0, 0, w, h], radius=r, fill=INK)
    # the pages seen at the top, a cream band with a rounded foot
    t = 26 * S
    d.rounded_rectangle([t, t, w - t, t + 70 * S], radius=26 * S, fill=PAGE)
    for k in (0, 1, 2):
        yy = t + (20 + 16 * k) * S
        d.line([(t + 22 * S, yy), (w - t - 22 * S, yy)], fill=(196, 186, 168), width=3 * S)
    # the spine edge
    d.rounded_rectangle([0, 0, 22 * S, h], radius=r, fill=(48, 44, 40))
    d.rectangle([12 * S, t + 70 * S, 22 * S, h - r], fill=(48, 44, 40))
    # gold band near the foot
    d.rectangle([22 * S, h - 92 * S, w - 18 * S, h - 82 * S], fill=GOLD)
    if label:
        lx0, ly0 = w * 0.28, h * 0.36
        d.rectangle([lx0 - 6 * S, ly0 - 6 * S, w * 0.82 + 6 * S, ly0 + 66 * S], fill=GOLD)
        d.rectangle([lx0, ly0, w * 0.82, ly0 + 60 * S], fill=WINE)
    return im

def slant(im, k):
    """Raise the right side: y' = y - k*x."""
    w, h = im.size; extra = int(abs(k) * w)
    out = im.transform((w, h + extra), Image.AFFINE, (1, 0, 0, k, 1, -extra), resample=Image.BICUBIC)
    return out

W = 1024 * S
img = Image.new('RGB', (W, W), IVORY)
glow = Image.new('L', (W, W), 0); ImageDraw.Draw(glow).ellipse([W * .12, W * .1, W * .88, W * .9], fill=90)
glow = glow.filter(ImageFilter.GaussianBlur(W * .1))
img = Image.composite(Image.new('RGB', (W, W), (255, 252, 244)), img, glow).convert('RGBA')
back = slant(book(260, 470, False), 0.32)
front = slant(book(290, 505, True), 0.32)
shadow = Image.new('RGBA', front.size, (0, 0, 0, 0))
shadow.paste((0, 0, 0, 70), mask=front.split()[3]); shadow = shadow.filter(ImageFilter.GaussianBlur(14 * S))
img.alpha_composite(back, (232 * S, 236 * S))
img.alpha_composite(shadow, (482 * S, 292 * S))
img.alpha_composite(front, (476 * S, 272 * S))
img.convert('RGB').resize((1024, 1024), Image.LANCZOS).save(sys.argv[1])
# the foreground layer of Android's adaptive icon: the books alone, smaller, on nothing
fg = Image.new('RGBA', (W, W), (0, 0, 0, 0))
fg.alpha_composite(back, (232 * S, 236 * S)); fg.alpha_composite(shadow, (482 * S, 292 * S)); fg.alpha_composite(front, (476 * S, 272 * S))
fg = fg.resize((int(W * .68), int(W * .68)), Image.LANCZOS)
out = Image.new('RGBA', (W, W), (0, 0, 0, 0)); out.alpha_composite(fg, (int(W * .16), int(W * .16)))
out.resize((1024, 1024), Image.LANCZOS).save(sys.argv[2])
Image.new('RGB', (1024, 1024), IVORY).save(sys.argv[3])
