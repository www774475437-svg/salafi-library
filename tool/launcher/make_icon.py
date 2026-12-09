"""The app icon from the owner's own picture: his two-books drawing, traced cleanly at full size, on his cream."""
import sys
import cv2, numpy as np
from PIL import Image
src = sys.argv[1]
im = np.array(Image.open(src).convert('L'))
crop = im[95:180, 60:150]                       # the two books in his picture
big = cv2.resize(crop, None, fx=24, fy=24, interpolation=cv2.INTER_CUBIC)
big = cv2.GaussianBlur(big, (0, 0), 14)
mask = (big < 128).astype(np.uint8) * 255       # dark = the books
ys, xs = np.where(mask > 0); mask = mask[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
BG = (252, 249, 242); INK = (27, 26, 25)        # his background and his black, taken from the picture
S = 2048
canvas = Image.new('RGB', (S, S), BG)
h, w = mask.shape; k = (S * 0.56) / max(h, w)
m = Image.fromarray(mask).resize((int(w * k), int(h * k)), Image.LANCZOS)
x, y = (S - m.width) // 2, (S - m.height) // 2
canvas.paste(Image.new('RGB', m.size, INK), (x, y), m)
canvas.resize((1024, 1024), Image.LANCZOS).save(sys.argv[2])
# Android: the books alone, smaller (safe zone), and the plain cream behind them
fg = Image.new('RGBA', (S, S), (0, 0, 0, 0)); m2 = m.resize((int(m.width * .72), int(m.height * .72)), Image.LANCZOS)
fg.paste(Image.new('RGBA', m2.size, INK + (255,)), ((S - m2.width) // 2, (S - m2.height) // 2), m2)
fg.resize((1024, 1024), Image.LANCZOS).save(sys.argv[3])
Image.new('RGB', (1024, 1024), BG).save(sys.argv[4])
