"""Draws the pictures of Lumen in media/, from the addon's real code.

    npm pack @fontsource/ysabeau@6.0.0 && tar xf fontsource-ysabeau-6.0.0.tgz     (a font like the game's)
    pip install lupa numpy pillow fonttools brotli
    python3 tools/screenshots.py package media            (or add the ones you want: 2 3 7)
"""
import os, sys, tempfile
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); sys.path.insert(0, ROOT + '/test')
import numpy as np
from PIL import Image, ImageDraw, ImageFont
from fontTools.ttLib import TTFont
import render as R
FONTS, OUT, WANT = os.path.abspath(sys.argv[1]), os.path.abspath(sys.argv[2]), sys.argv[3:]
os.chdir(ROOT)

def font(weight):
    f = TTFont(f'{FONTS}/files/ysabeau-latin-{weight}-normal.woff2'); f.flavor = None
    sub = {}                                             # full-height numbers, like the game's font
    for rec in f['GSUB'].table.FeatureList.FeatureRecord:
        if rec.FeatureTag == 'lnum':
            for i in rec.Feature.LookupListIndex:
                for st in f['GSUB'].table.LookupList.Lookup[i].SubTable: sub.update(getattr(getattr(st, 'ExtSubTable', st), 'mapping', {}))
    for t in f['cmap'].tables:
        for c in list(t.cmap):
            if c < 128 and t.cmap[c] in sub: t.cmap[c] = sub[t.cmap[c]]
    p = f'{tempfile.gettempdir()}/lumen-{weight}.ttf'; f.save(p); return p
PLAIN, BOLD = font(500), font(600)
o = R.o; o.f = PLAIN; o.ft = ImageFont.truetype(PLAIN, 120, layout_engine=ImageFont.Layout.BASIC)
o.k = sum(w / o.ft.getlength(s) * 120 / 12 / 10 for s, w in o.cal.items()) / len(o.cal)       # as wide as in the game

def pointer(im, l, top, w, h):
    S = 4; W, H = int(w * 1.3 * S), int(h * 1.3 * S); a = Image.new('RGBA', (W, H)); d = ImageDraw.Draw(a)
    q = [(x * w / 16 * S + S * 2, y * h / 16 * S + S * 2) for x, y in [(1, 1), (1, 13.2), (3.9, 10.6), (5.9, 15.2), (7.9, 14.3), (6, 9.9), (9.8, 9.6)]]
    d.polygon(q, fill=(244, 238, 222, 255)); d.line(q + q[:2], fill=(18, 16, 12, 255), width=int(w / 16 * S * .9), joint='curve')
    im.alpha_composite(a.resize((W // S, H // S), Image.LANCZOS), (int(l), int(top)))
R.LINE, R.POINT = .93, pointer

IVORY, DIM, CW, CH = (240, 234, 220), (170, 161, 143), 2560, 1440
def backdrop(glow, at=(1700, 720)):                      # a soft glow, dithered so it doesn't band
    y, x = np.mgrid[0:CH, 0:CW].astype(np.float32); g = np.exp(-(((x - at[0]) / 900) ** 2 + ((y - at[1]) / 820) ** 2))[..., None]
    a = np.array([17, 14, 11], np.float32) + g * np.array([v * .115 for v in glow], np.float32)
    return Image.fromarray(np.floor(a + np.random.default_rng(1).random((CH, CW, 1), np.float32)).clip(0, 255).astype(np.uint8))
def text(im, xy, s, z, c=IVORY, bold=False, anchor='la', w=None, lead=1.3):
    d = ImageDraw.Draw(im); f = ImageFont.truetype(BOLD if bold else PLAIN, z); (x, y), lines, cur = xy, [], ''
    for t in s.split(' '):
        n = (cur + ' ' + t).strip()
        if w and f.getlength(n) > w and cur: lines.append(cur); cur = t
        else: cur = n
    for l in lines + [cur]: d.text((x, y), l, font=f, fill=c, anchor=anchor); y += z * lead
    return y
def shot(rt, root, z, bg=(40, 34, 28)): R.Z = z; return R.draw(rt, root, bg)
def new(lua, window=True):
    rt = R.runtime('enUS'); rt.execute('LumenDB.notices.editor=true; NS.db.power.pipShape=1; ' + ('SlashCmdList.LUMEN("window"); ' if window else '') + lua); return rt
def save(name, im): im.save(f'{OUT}/{name}'); print(name)
def page(name, head, body, lua, glow):
    im = backdrop(glow); w = shot(new(lua), 'LumenOptions', 2); im.paste(w, (CW - w.width - 110, (CH - w.height) // 2))
    y = text(im, (130, 430), head, 104, bold=True, w=950, lead=1.12); text(im, (134, y + 36), body, 44, DIM, w=880, lead=1.42); save(name, im)
def want(n): return not WANT or n in WANT
OFF = 'for _,k in ipairs{"gcd","cast","swing","power"} do NS.db[k].enabled=false end '

if want('2'):
    page('2-settings.png', 'See every change as you make it', 'Your whole setup on one page. Click any part of the picture to edit it, and drag the ring to where you want it.',
         'NS.ApplyPreset(3); NS.db.swing.enabled=true; NS.db.power.enabled=true; NS.db.gcd.enabled=true; NS.OpenTab("Ring"); Tick(10)', (130, 255, 90))
if want('3'):
    page('3-looks.png', 'A look for your class, and fourteen more', 'Each one shows on your own setup as you click it. Share yours as a short code, and Undo brings the old one back.',
         'function UnitClass() return "Druid","DRUID",11 end ' + OFF + 'NS.ApplyPreset(NS.CLASS_LOOKS[9]); NS.OpenTab("Looks"); Tick(12)', (130, 230, 100))
if want('7'):                                            # each class's look on a moving cursor
    im = backdrop((150, 170, 255), (1280, 720)); text(im, (CW // 2, 44), 'A look for every class', 92, bold=True, anchor='ma')
    rt = new(OFF + '''UIParent._w,UIParent._h=400,196; LumenHost._w,LumenHost._h=400,196; LumenHost._pts={BOTTOMLEFT={"BOTTOMLEFT",UIParent,"BOTTOMLEFT",0,0}}
        function Sweep(n) for i=0,n do local u=i/n; CURSOR_X=52+u*284; CURSOR_Y=142-math.sin(u*3.14159*1.02)*100; Tick(1) end end math.randomseed(5)''', False)
    for i in range(9):
        rt.execute(f'NS.ApplyPreset(NS.CLASS_LOOKS[{i + 1}]); CURSOR_X,CURSOR_Y=52,142; Tick(130); Sweep({26 if i in (2, 5) else 46})')
        s = shot(rt, 'LumenHost', 2, (14, 15, 18)); x, y = 60 + i % 3 * 820, 184 + i // 3 * 412; im.paste(s, (x, y))
        ImageDraw.Draw(im).rectangle((x, y, x + s.width - 1, y + s.height - 1), outline=(62, 55, 46), width=2)
        text(im, (x + 26, y + s.height - 62), rt.eval(f'NS.PRESETS[NS.CLASS_LOOKS[{i + 1}]].name'), 40)
    save('7-class-looks.png', im)
