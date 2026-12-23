"""Cuts launcher icons from the rendered art. Run after brand_test.dart: python3 tool/make_icons.py <shots dir>"""
import json, os, sys
from PIL import Image
S, R = sys.argv[1], os.path.join(os.path.dirname(__file__), '..')
icon, fg, bg = (Image.open(f'{S}/{n}.png') for n in ('icon', 'icon_fg', 'icon_bg'))
rgb = icon.convert('RGB')
def out(im, px, path):
    os.makedirs(os.path.dirname(path), exist_ok=True); im.resize((px, px), Image.LANCZOS).save(path, optimize=True)
res = f'{R}/android/app/src/main/res'
for d, k in (('mdpi', 1), ('hdpi', 1.5), ('xhdpi', 2), ('xxhdpi', 3), ('xxxhdpi', 4)):
    out(rgb, int(48 * k), f'{res}/mipmap-{d}/ic_launcher.png')
    out(fg, int(108 * k), f'{res}/mipmap-{d}/ic_launcher_foreground.png')
    out(bg.convert('RGB'), int(108 * k), f'{res}/mipmap-{d}/ic_launcher_background.png')
os.makedirs(f'{res}/mipmap-anydpi-v26', exist_ok=True)
open(f'{res}/mipmap-anydpi-v26/ic_launcher.xml', 'w').write('''<?xml version="1.0" encoding="utf-8"?>
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@mipmap/ic_launcher_background" />
    <foreground android:drawable="@mipmap/ic_launcher_foreground" />
</adaptive-icon>
''')
ios = f'{R}/ios/Runner/Assets.xcassets/AppIcon.appiconset'
for i in json.load(open(f'{ios}/Contents.json'))['images']:
    if 'filename' in i:
        out(rgb, round(float(i['size'].split('x')[0]) * int(i['scale'][0])), f"{ios}/{i['filename']}")
out(rgb, 512, f'{R}/store/play_icon_512.png'); out(rgb, 1024, f'{R}/store/app_store_icon_1024.png'); out(rgb, 256, f'{R}/docs/icon.png')
f = Image.open(f'{S}/feature.png').convert('RGB'); f.save(f'{R}/store/feature_graphic_1024x500.png', optimize=True); f.save(f'{R}/docs/feature.png', optimize=True)
