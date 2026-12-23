"""The pictures of the store pages: each screen of the app on a tilted device over the library's
quiet ornament, with one line of words above it. Same drawing every time, so a new look of the
app only needs new raw pictures (taken by shoot.mjs or by hand).

    python3 tool/shots/compose.py RAW_DIR OUT_DIR

RAW_DIR holds phone_*.png (1290x2796) and ipad_*.png (2048x2732); OUT_DIR gets phone_01..06 and ipad_01..05.
Needs: pip install playwright, and Chrome (CHROME=/path/to/chrome, default /usr/bin/google-chrome).
"""
import asyncio
import math
import os
import sys
from pathlib import Path

from playwright.async_api import async_playwright

RAW = Path(sys.argv[1]).resolve()
OUT = Path(sys.argv[2]).resolve()
ROOT = Path(__file__).resolve().parents[2]
FONT = (ROOT / 'assets/fonts/Tajawal-Bold.ttf').as_uri()
ICON = (ROOT / 'assets/brand/icon.png').as_uri()

# name, kind, dark, the words, the front screen, the screen behind (or None)
PICS = [
    ('phone_01', 'phone', False, ['كتب أئمة أهل السنة في جيبك'], 'phone_01_home', 'phone_05_explore'),
    ('phone_02', 'phone', True, ['فوائد القرّاء: فائدة', 'بعد فائدة بمصدرها'], 'phone_02_feed', 'phone_07_mypage'),
    ('phone_03', 'phone', False, ['اقرأ كالكتاب المطبوع،', 'ولو بلا إنترنت'], 'phone_03_reader', 'phone_08_scholars'),
    ('phone_04', 'phone', False, ['ابحث في كتب العلماء كلها'], 'phone_04_search', 'phone_01_home'),
    ('phone_05', 'phone', False, ['فهرس وتسميع', 'وخطة ختم ودفتر بحث'], 'phone_05_explore', 'phone_08_scholars'),
    ('phone_06', 'phone', False, ['مرتّب وسهل،', 'ومجاني بلا إعلانات'], 'phone_06_settings', 'phone_04_search'),
    ('ipad_01', 'ipad', False, ['كتب أئمة أهل السنة في جيبك'], 'ipad_01_home', 'ipad_05_explore'),
    ('ipad_02', 'ipad', True, ['فوائد القرّاء: فائدة', 'بعد فائدة بمصدرها'], 'ipad_02_feed', None),
    ('ipad_03', 'ipad', False, ['ابحث في كتب العلماء كلها'], 'ipad_04_search', 'ipad_01_home'),
    ('ipad_04', 'ipad', False, ['فهرس وتسميع', 'وخطة ختم ودفتر بحث'], 'ipad_05_explore', 'ipad_06_settings'),
    ('ipad_05', 'ipad', False, ['مرتّب وسهل،', 'ومجاني بلا إعلانات'], 'ipad_06_settings', 'ipad_04_search'),
]

# the measures of each kind: canvas, the device's screen corner, its dark edge and blue rim,
# the icon and the words, and where the two devices stand for one line of words and for two
KIND = {
    'phone': dict(W=1290, H=2796, radius=184, bezel=34, rim=6, icon=148, icon_top=97, icon_r=36, font=86, line=124, words_mid=330,
                  front=dict(s=0.7393, a=6.0, x=278.7, y=(519.7, 635.7)), behind=dict(s=0.6796, a=13.2, x=-80.5, y=(867.0, 911.0))),
    'ipad': dict(W=2048, H=2732, radius=56, bezel=40, rim=7, icon=234, icon_top=96, icon_r=56, font=136, line=196, words_mid=426,
                 front=dict(s=0.5996, a=6.0, x=498.9, y=(656.2, 843.2)), behind=dict(s=0.5513, a=13.2, x=-172.3, y=(1050.0, 1120.9))),
}


def place(k, d, two, flip):
    """CSS transform of a device; every second picture is the mirror of the first."""
    s, a, x, y = d['s'], d['a'], d['x'], d['y'][1 if two else 0]
    if flip:
        w = s * k['W']
        x, y, a = k['W'] - (x + w * math.cos(math.radians(a))), y + w * math.sin(math.radians(a)), -a
    return f'translate({x:.1f}px,{y:.1f}px) rotate({a}deg) scale({s})'


def ornament(W, H, dark):
    step = W / 5
    row = step * math.sqrt(3) / 2
    ink = 'rgba(255,255,255,.045)' if dark else 'rgba(60,70,90,.07)'
    out = []
    j = -1
    while j * row < H + step:
        i = -1
        while i * step < W + step * 2:
            out.append(f'<circle cx="{i * step + (step / 2 if j % 2 else 0):.1f}" cy="{j * row:.1f}" r="{step:.1f}"/>')
            i += 1
        j += 1
    return f'<svg width="{W}" height="{H}" style="position:absolute;inset:0" fill="none" stroke="{ink}" stroke-width="2">{"".join(out)}</svg>'


def page(name, kind, dark, words, front, behind, flip):
    k = KIND[kind]
    W, H = k['W'], k['H']
    two = len(words) > 1
    back = ('linear-gradient(180deg,#151D2B 0%,#10151F 55%,#0B0D13 100%)' if dark else
            'radial-gradient(110% 55% at 100% 96%,rgba(205,222,244,.95),rgba(205,222,244,0) 72%),linear-gradient(180deg,#F5F3EE 0%,#F3EFE7 52%,#F4F3F0 100%)')
    rim = '#9CC0EA' if dark else '#23466E'
    shade = 'rgba(0,0,0,.55)' if dark else 'rgba(24,40,70,.26)'

    def device(file, d, z):
        if not file:
            return ''
        return (f'<div style="position:absolute;left:0;top:0;width:{W}px;height:{H}px;transform-origin:0 0;z-index:{z};'
                f'transform:{place(k, d, two, flip)};border-radius:{k["radius"]}px;'
                f'box-shadow:0 0 0 {k["bezel"]}px #16110C,0 0 0 {k["bezel"] + k["rim"]}px {rim},0 {int(W * .05)}px {int(W * .11)}px {int(W * .03)}px {shade};">'
                f'<img src="{(RAW / (file + ".png")).as_uri()}" style="display:block;width:{W}px;height:{H}px;border-radius:{k["radius"]}px"></div>')

    top = k['words_mid'] - k['line'] / 2
    lines = ''.join(f'<div>{w}</div>' for w in words)
    return f'''<!doctype html><html lang="ar" dir="rtl"><head><meta charset="utf-8"><style>
@font-face{{font-family:T;src:url("{FONT}");font-weight:700}}
html,body{{margin:0;width:{W}px;height:{H}px;overflow:hidden}}
body{{position:relative;background:{back}}}
.words{{position:absolute;left:0;right:0;top:{top}px;text-align:center;font-family:T;font-weight:700;font-size:{k["font"]}px;line-height:{k["line"]}px;
color:{'#F6F1E6' if dark else '#182E4A'};z-index:5}}
.icon{{position:absolute;left:{(W - k["icon"]) / 2}px;top:{k["icon_top"]}px;width:{k["icon"]}px;height:{k["icon"]}px;border-radius:{k["icon_r"]}px;z-index:5}}
</style></head><body>{ornament(W, H, dark)}
<img class="icon" src="{ICON}"><div class="words">{lines}</div>
{device(behind, k['behind'], 1)}{device(front, k['front'], 2)}
</body></html>'''


async def main():
    OUT.mkdir(parents=True, exist_ok=True)
    async with async_playwright() as p:
        b = await p.chromium.launch(executable_path=os.environ.get('CHROME', '/usr/bin/google-chrome'), args=['--no-sandbox', '--allow-file-access-from-files'])
        count = {'phone': 0, 'ipad': 0}
        for name, kind, dark, words, front, behind in PICS:
            flip = count[kind] % 2 == 1
            count[kind] += 1
            k = KIND[kind]
            html = OUT / f'_{name}.html'
            html.write_text(page(name, kind, dark, words, front, behind, flip), encoding='utf-8')
            pg = await b.new_page(viewport={'width': k['W'], 'height': k['H']}, device_scale_factor=1)
            await pg.goto(html.as_uri(), wait_until='load')
            await pg.evaluate('document.fonts.ready')
            await pg.wait_for_timeout(400)
            await pg.screenshot(path=str(OUT / f'{name}.png'), type='png')
            await pg.close()
            html.unlink()
            print('made', name)
        await b.close()


asyncio.run(main())
