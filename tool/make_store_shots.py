"""Adds headlines to the rendered screens. Run after shots_test.dart: python3 tool/make_store_shots.py <shots dir>"""
import os, sys
from PIL import Image, ImageDraw, ImageFont
S, R = sys.argv[1], os.path.join(os.path.dirname(__file__), '..')
SHOTS = [('desert', 'Drive through the horde'), ('garage', 'Build your war machine'), ('jump', 'Jump, flip, get paid'), ('boss', 'Beat five giant bosses'),
         ('snow', 'Fight through five regions'), ('marsh', 'Set off chain explosions'), ('map', 'Finish 20 stages'), ('harbour', 'Reach the last ship')]
YEL, INK, BONE = (255, 194, 26), (23, 19, 15), (241, 232, 214)
for size in sys.argv[2:] or ('play', 'iphone', 'ipad'):
    d = f'{R}/store/screenshots/{size}'; os.makedirs(d, exist_ok=True)
    for i, (n, line) in enumerate(SHOTS):
        im = Image.open(f'{S}/{size}/{n}.png').convert('RGB'); W, H = im.size
        out = Image.new('RGB', (W, H), YEL if i % 2 == 0 else INK); dr = ImageDraw.Draw(out)
        ft = ImageFont.truetype(f'{R}/assets/fonts/Oswald-SemiBold.ttf', int(H * (.095 if W / H > 1.5 else .07)))
        band = int(H * (.17 if W / H > 1.5 else .13))
        dr.text((W / 2, band / 2), line, font=ft, fill=INK if i % 2 == 0 else BONE, anchor='mm')
        k = (H - band - H * .03) / H; w, h = int(W * k), int(H * k); x, b = (W - w) // 2, int(H * .008)
        dr.rectangle((x - b, band - b, x + w + b, band + h + b), fill=INK if i % 2 == 0 else YEL)
        out.paste(im.resize((w, h), Image.LANCZOS), (x, band)); out.save(f'{d}/{i + 1}_{n}.png', optimize=True)
