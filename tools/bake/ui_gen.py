import re, os, subprocess, urllib.parse, tempfile
from PIL import Image, ImageDraw, ImageFilter

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..'))
OUT = os.path.join(ROOT, 'godot', 'assets', 'ui')
CHROME = os.environ.get('CHROME', 'C:/Program Files/Google/Chrome/Application/chrome.exe')
os.makedirs(OUT, exist_ok=True)

html = open(os.path.join(ROOT, 'index.html'), encoding='utf8').read()
m = re.search(r':root\{--card:url\("data:image/svg\+xml,(.*?)"\)\}', html)
card = m.group(1)

page = """<!doctype html><meta charset="utf-8"><style>
:root{--ink:#241a26;--parch:#e9dcc6;--gold:#c59b55;--card:url("data:image/svg+xml,CARD")}
*{box-sizing:border-box}html,body{margin:0;background:transparent}
button{font:19px/1.45 Georgia,serif;cursor:pointer;color:var(--ink);padding:8px 18px;min-height:42px;border:1px solid var(--gold)}
button,#banner{border:solid transparent;border-width:11px 18px;border-image:var(--card) 20 26 fill / 11px 18px stretch;background:none!important;box-shadow:none;padding:0 6px;color:#3b2414;font-weight:600;line-height:1.2;filter:drop-shadow(0 2px 2px #0007)}
.btn{border:solid transparent;border-width:11px 18px;border-image:var(--card) 20 26 fill / 11px 18px stretch;background:none!important;box-shadow:none;padding:0 6px;filter:drop-shadow(0 2px 2px #0007)}
.btn.hover{filter:brightness(1.08) drop-shadow(0 3px 4px #0009)}
.pin{border:solid transparent;border-width:7px 11px;border-image:var(--card) 20 26 fill / 7px 11px stretch;background:none!important;box-shadow:none;filter:drop-shadow(0 2px 2px #0007)}
.box{position:absolute;background:var(--parch);border:2px solid var(--ink);box-shadow:0 0 0 5px var(--parch),0 0 0 6px var(--gold),0 18px 60px #000a}
.story{position:absolute;overflow:visible;display:flex;flex-direction:column;padding:30px 36px;border:0;background:radial-gradient(ellipse at center,#f3e6ca,#e3cea4 72%,#c6a676);box-shadow:inset 0 0 40px #8a5a2a55,0 20px 60px #000a}
.story::before,.story::after{content:'';position:absolute;left:-14px;right:-14px;height:24px;border-radius:12px;border:2px solid #4a2f19;background:linear-gradient(#f6ebd2,#c6a675 55%,#7d5a35);box-shadow:0 5px 10px #0007}
.story::before{top:-14px}.story::after{bottom:-14px}
</style>
<div id="cardNormal" class="btn" style="position:absolute;left:80px;top:60px;width:280px;height:52px"></div>
<div id="cardHover" class="btn hover" style="position:absolute;left:80px;top:190px;width:280px;height:52px"></div>
<div id="pin" class="pin" style="position:absolute;left:80px;top:310px;width:220px;height:36px"></div>
<div class="box" id="box" style="left:80px;top:470px;width:300px;height:200px;padding:22px 30px"></div>
<div class="story" id="story" style="left:80px;top:880px;width:420px;height:300px"></div>

""".replace('CARD', card)
open(os.path.join(ROOT, 'tools', 'bake', 'ui.html'), 'w', encoding='utf8').write(page)

raw = os.path.join(ROOT, 'tools', 'bake', 'ui_sheet.png')
W, H = 640, 1320
subprocess.run([CHROME, '--headless=new', '--disable-gpu', '--hide-scrollbars', '--default-background-color=00000000',
                '--force-device-scale-factor=2', f'--window-size={W},{H}', f'--screenshot={raw}',
                'file:///' + os.path.join(ROOT, 'tools', 'bake', 'ui.html').replace('\\', '/')], check=True, capture_output=True)
sheet = Image.open(raw).convert('RGBA').resize((W, H), Image.LANCZOS)

rects = {
    'card_normal': (80, 60, 280, 52, (40, 40, 40, 28)),
    'card_hover': (80, 190, 280, 52, (40, 40, 40, 28)),
    'card_pin': (80, 310, 220, 36, (24, 24, 24, 28)),
    'panel_box': (80, 470, 300, 200, (70, 70, 70, 100)),
    'panel_story': (80, 880, 420, 300, (80, 80, 80, 100)),
}
meta = {}
for name, (x, y, w, h, pad) in rects.items():
    l, t, r, b = pad
    crop = sheet.crop((x - l, y - t, x + w + r, y + h + b))
    crop.save(os.path.join(OUT, name + '.png'))
    meta[name] = {'size': crop.size, 'pad': pad}
    print(name, crop.size)

def pix_icon(rows, color='#3b2414', scale=12):
    rows = rows.split()
    w, h = len(rows[0]), len(rows)
    im = Image.new('RGBA', (w * scale, h * scale), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    rgb = tuple(int(color[i:i+2], 16) for i in (1, 3, 5))
    for yy, row in enumerate(rows):
        for xx, ch in enumerate(row):
            if ch == '#':
                d.rectangle([xx * scale, yy * scale, (xx + 1) * scale - 1, (yy + 1) * scale - 1], fill=rgb + (255,))
    return im

icons = {
    'icon_map': '.#####. ##...## ##.#.## ##...## .##.##. ..###.. ...#...',
    'icon_board': '.###... #...#.. #...#.. #...#.. .###... ....##. .....##',
    'icon_bag': '..###.. .#...#. ####### #.....# #..#..# #.....# #######',
    'icon_menu': '####### ....... ####### ....... #######',
    'icon_speaker_on': '....#.... ...##..#. ####.#..# ####..#.# ####..#.# ####.#..# ...##..#. ....#....',
    'icon_speaker_off': '....#.... ...##.... ####.#.#. ####..#.. ####.#.#. ####..... ...##.... ....#....',
    'icon_lock': '..###.. .#...#. .#...#. ####### ###.### ###.### #######',
}
for name, rows in icons.items():
    pix_icon(rows).save(os.path.join(OUT, name + '.png'))

def down(im, size):
    return im.resize(size, Image.LANCZOS)

ss = 4
track = Image.new('RGBA', (14 * ss, 48 * ss), (0, 0, 0, 0))
d = ImageDraw.Draw(track)
d.rectangle([6 * ss, 0, 8 * ss - 1, 48 * ss - 1], fill=(138, 98, 54, 102))
down(track, (14, 48)).save(os.path.join(OUT, 'scroll_track.png'))

def grabber(color_mid):
    im = Image.new('RGBA', (14 * ss, 44 * ss), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    x0, x1 = 2 * ss, 12 * ss - 1
    y0, y1 = 0, 44 * ss - 1
    for yy in range(y0, y1 + 1):
        t = (yy - y0) / (y1 - y0)
        # rounded pill: clip rows near ends
        inset = 0
        rr = 5 * ss
        if yy < y0 + rr:
            dy = (y0 + rr) - yy
            inset = rr - int((rr * rr - dy * dy) ** 0.5)
        elif yy > y1 - rr:
            dy = yy - (y1 - rr)
            inset = rr - int((rr * rr - dy * dy) ** 0.5)
        for xx in range(x0 + inset, x1 - inset + 1):
            u = (xx - x0) / (x1 - x0)
            if u < 0.5:
                c = [int(0x6b + (0xc5 - 0x6b) * (u / 0.5)), int(0x4a + (0x9b - 0x4a) * (u / 0.5)), int(0x2c + (0x55 - 0x2c) * (u / 0.5))]
            else:
                v = (u - 0.5) / 0.5
                c = [int(0xc5 + (0x6b - 0xc5) * v), int(0x9b + (0x4a - 0x9b) * v), int(0x55 + (0x2c - 0x55) * v)]
            edge = xx <= x0 + inset + ss or xx >= x1 - inset - ss or yy <= y0 + ss or yy >= y1 - ss
            im.putpixel((xx, yy), (59, 36, 20, 255) if edge else (c[0], c[1], c[2], 255))
    return down(im, (14, 44))

grabber('#c59b55').save(os.path.join(OUT, 'scroll_grabber.png'))
grabber('#c59b55').save(os.path.join(OUT, 'scroll_grabber_hover.png'))

def progress_bg():
    im = Image.new('RGBA', (32 * ss, 12 * ss), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.rounded_rectangle([0, 0, 32 * ss - 1, 12 * ss - 1], radius=6 * ss, fill=(217, 194, 148, 255), outline=(59, 36, 20, 255), width=ss)
    return down(im, (32, 12))

def progress_fill():
    im = Image.new('RGBA', (32 * ss, 12 * ss), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.rounded_rectangle([ss, ss, 32 * ss - 1 - ss, 12 * ss - 1 - ss], radius=5 * ss, fill=(197, 155, 85, 255))
    grad = Image.new('RGBA', (32 * ss, 12 * ss), (0, 0, 0, 0))
    gd = ImageDraw.Draw(grad)
    for yy in range(12 * ss):
        t = yy / (12 * ss - 1)
        c = (int(0xc5 + (0x6b - 0xc5) * t), int(0x9b + (0x4a - 0x9b) * t), int(0x55 + (0x2c - 0x55) * t), 255)
        gd.line([(0, yy), (32 * ss, yy)], fill=c)
    mask = Image.new('L', (32 * ss, 12 * ss), 0)
    ImageDraw.Draw(mask).rounded_rectangle([ss, ss, 32 * ss - 1 - ss, 12 * ss - 1 - ss], radius=5 * ss, fill=255)
    im.paste(grad, (0, 0), mask)
    return down(im, (32, 12))

progress_bg().save(os.path.join(OUT, 'progress_bg.png'))
progress_fill().save(os.path.join(OUT, 'progress_fill.png'))


os.remove(raw)
import json
open(os.path.join(OUT, 'ui_meta.json'), 'w').write(json.dumps(meta, indent=1))
print('ui assets done')
