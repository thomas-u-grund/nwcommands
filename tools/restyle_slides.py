#!/usr/bin/env python3
"""Restyle the teaching decks in website/book/teaching/slides/ with the package logos and colours.

Structured, not per shape: one theme (colours) and the layouts of each deck are rewritten
(top line in the package colour, footer with the logo, logo plate on the dark title and section
layouts); on the slides themselves only the decorative network glyph of title and section slides is
removed and the accent colour is lightened where it sits on the dark background.
Content, notes, alt text, slide order and file names are untouched.

usage: restyle_slides.py <source dir with the original .pptx> <target dir>
Always starts from the originals, so it can be run again.
"""
import re, sys, os, zipfile

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
LOGO_DIR = os.path.join(ROOT, 'website', 'assets', 'images', 'packages')

# accent = text-safe colour, tint = light panel background (website/_data/package_styles.yml);
# nwcommands: logo purple and the general look of the site
PKG = {
    'nwcommands': dict(accent='7f15f3', tint='f4ecfe', ratio=910 / 200),
    'nwergm': dict(accent='1e00e8', tint='efedfd', ratio=559 / 200),
    'nwsaom': dict(accent='007878', tint='edf7f7', ratio=667 / 200),
    'nwdynam': dict(accent='be00b3', tint='faedfa', ratio=812 / 200),
    'nwrem': dict(accent='ca0127', tint='fbedf0', ratio=515 / 200),
    'nwalaam': dict(accent='027e29', tint='edf8f1', ratio=673 / 200),
    'nwlsm': dict(accent='007a83', tint='edfbfc', ratio=508 / 200),
    'nwsbm': dict(accent='986203', tint='fdf7ed', ratio=561 / 200),
}


def pkgs_for(name):
    if name.startswith('session2'):
        return ['nwergm', 'nwsaom']
    if name.startswith('session3') or name.startswith('courseB_week11'):
        return ['nwrem', 'nwdynam']
    if re.match(r'courseB_week0[567]_', name) or name.startswith('courseC_day5_first_model_am') \
            or name.startswith('courseC_day5_first_model_pm_capstone'):
        return ['nwergm']
    if re.match(r'courseB_week(08|09|10)_', name) or name.startswith('courseC_day5_first_model_pm_panel'):
        return ['nwsaom']
    return ['nwcommands']


def mix(h, other, t):
    a = [int(h[i:i + 2], 16) for i in (0, 2, 4)]
    b = [int(other[i:i + 2], 16) for i in (0, 2, 4)]
    return ''.join('%02X' % round(x * (1 - t) + y * t) for x, y in zip(a, b))


E = 914400


def emu(x):
    return int(round(x * E))


def fill(c):
    if c.startswith('accent'):
        return '<a:solidFill><a:schemeClr val="%s"/></a:solidFill>' % c
    return '<a:solidFill><a:srgbClr val="%s"/></a:solidFill>' % c


def rect(i, name, x, y, w, h, clr, geom='rect', av='<a:avLst/>'):
    return ('<p:sp><p:nvSpPr><p:cNvPr id="%d" name="%s"/><p:cNvSpPr/><p:nvPr userDrawn="1"/></p:nvSpPr>'
            '<p:spPr><a:xfrm><a:off x="%d" y="%d"/><a:ext cx="%d" cy="%d"/></a:xfrm>'
            '<a:prstGeom prst="%s">%s</a:prstGeom>%s<a:ln><a:noFill/></a:ln></p:spPr>'
            '<p:txBody><a:bodyPr/><a:lstStyle/><a:p><a:endParaRPr lang="en-US"/></a:p></p:txBody></p:sp>'
            % (i, name, x, y, w, h, geom, av, fill(clr)))


def pic(i, name, rid, x, y, w, h, descr):
    return ('<p:pic><p:nvPicPr><p:cNvPr id="%d" name="%s" descr="%s"/><p:cNvPicPr><a:picLocks noChangeAspect="1"/></p:cNvPicPr>'
            '<p:nvPr userDrawn="1"/></p:nvPicPr><p:blipFill><a:blip r:embed="%s"/><a:stretch><a:fillRect/></a:stretch></p:blipFill>'
            '<p:spPr><a:xfrm><a:off x="%d" y="%d"/><a:ext cx="%d" cy="%d"/></a:xfrm><a:prstGeom prst="rect"><a:avLst/></a:prstGeom></p:spPr></p:pic>'
            % (i, name, descr, rid, x, y, w, h))


def top_line(pk, light):
    W = 12192000
    if light:
        a1 = mix(PKG[pk[0]]['accent'], 'FFFFFF', 0.45)
        a2 = mix(PKG[pk[-1]]['accent'], 'FFFFFF', 0.45)
    else:
        a1, a2 = 'accent1', 'accent2'
    if len(pk) == 1:
        return rect(90, 'top line', 0, 0, W, emu(0.07), a1)
    return rect(90, 'top line 1', 0, 0, W // 2, emu(0.07), a1) + rect(91, 'top line 2', W // 2, 0, W - W // 2, emu(0.07), a2)


def restyle(src, dst):
    name = os.path.basename(src)[:-5]
    pk = pkgs_for(name)
    acc = PKG[pk[0]]['accent']
    acc2 = PKG[pk[1]]['accent'] if len(pk) > 1 else mix(acc, '000000', 0.45)
    dk2 = mix(acc, '000000', 0.55)   # dark tone of the package colour (titles, code panels, dark slides)
    light = mix(acc, 'FFFFFF', 0.62)  # accent colour on the dark background
    tint = PKG[pk[0]]['tint'].upper()
    zin = zipfile.ZipFile(src)
    order = zin.namelist()
    files = {n: zin.read(n) for n in order}

    th = files['ppt/theme/theme1.xml'].decode('utf8')
    for tag, val in (('dk2', dk2), ('lt2', tint), ('accent1', acc.upper()), ('accent2', acc2), ('hlink', acc.upper())):
        th = re.sub(r'(<a:%s><a:srgbClr val=")[0-9A-Fa-f]{6}' % tag, r'\g<1>' + val, th)
    files['ppt/theme/theme1.xml'] = th.encode('utf8')

    for p in set(pk):
        fn = 'ppt/media/logo_%s.png' % p
        files[fn] = open(os.path.join(LOGO_DIR, p + '.png'), 'rb').read()
        order.append(fn)

    layout_names = {}
    for n in list(files):
        if re.match(r'ppt/slideLayouts/slideLayout(\d+)\.xml$', n):
            layout_names[n] = re.search(r'<p:cSld name="([^"]*)"', files[n].decode('utf8')).group(1)

    def add_rels(layout_file, rids):
        rn = layout_file.replace('slideLayouts/', 'slideLayouts/_rels/') + '.rels'
        r = files[rn].decode('utf8')
        add = ''.join('<Relationship Id="%s" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/image" '
                      'Target="../media/logo_%s.png"/>' % (rid, p) for rid, p in rids)
        files[rn] = r.replace('</Relationships>', add + '</Relationships>').encode('utf8')

    LH = 0.26  # footer logo height, inches
    for lf, nm in layout_names.items():
        x = files[lf].decode('utf8')
        if nm == 'Content':
            shapes = top_line(pk, False)
            cx = emu(0.6)
            rids = []
            for k, p in enumerate(pk):
                w = emu(LH * PKG[p]['ratio'])
                rid = 'rIdLogo%d' % k
                rids.append((rid, p))
                shapes += pic(80 + k, 'footer logo %s' % p, rid, cx, 6537960 - emu(LH) // 2, w, emu(LH), 'Logo of %s' % p)
                cx += w + emu(0.18)
            x = re.sub(r'<a:off x="548640" y="6400800"/><a:ext cx="7315200"',
                       '<a:off x="%d" y="6400800"/><a:ext cx="%d"' % (cx, 8500000 - cx), x, count=1)
            x = x.replace('</p:spTree>', shapes + '</p:spTree>', 1)
            add_rels(lf, rids)
        elif nm.endswith('(dark)'):
            n_l = len(pk)
            lh, pw, pad, gap = 0.7, 3.5, 0.26, 0.22
            ph = pad * 2 + n_l * lh + (n_l - 1) * gap
            px, py = 9.4, 3.65 - ph / 2
            shapes = top_line(pk, True)
            shapes += rect(92, 'logo plate', emu(px), emu(py), emu(pw), emu(ph), 'FFFFFF', 'roundRect',
                           '<a:avLst><a:gd name="adj" fmla="val 10000"/></a:avLst>')
            rids, yy = [], py + pad
            for k, p in enumerate(pk):
                w = lh * PKG[p]['ratio']
                if w > pw - 0.5:
                    w = pw - 0.5
                h = w / PKG[p]['ratio']
                rid = 'rIdLogo%d' % k
                rids.append((rid, p))
                shapes += pic(81 + k, 'logo %s' % p, rid, emu(px + (pw - w) / 2), emu(yy + (lh - h) / 2), emu(w), emu(h), 'Logo of %s' % p)
                yy += lh + gap
            x = x.replace('</p:spTree>', shapes + '</p:spTree>', 1)
            add_rels(lf, rids)
        files[lf] = x.encode('utf8')

    for n in list(files):
        if not re.match(r'ppt/slides/slide\d+\.xml$', n):
            continue
        rel = files[n.replace('slides/', 'slides/_rels/') + '.rels'].decode('utf8')
        lay = re.search(r'slideLayouts/(slideLayout\d+\.xml)', rel).group(1)
        if not layout_names['ppt/slideLayouts/' + lay].endswith('(dark)'):
            continue
        s = files[n].decode('utf8')
        s = re.sub(r'<p:(sp|cxnSp)>(?:(?!</p:\1>).)*?name="glyph [^"]*".*?</p:\1>', '', s, flags=re.S)
        s = s.replace('<a:schemeClr val="accent1"/>', '<a:srgbClr val="%s"/>' % light)
        files[n] = s.encode('utf8')

    with zipfile.ZipFile(dst, 'w', zipfile.ZIP_DEFLATED) as zo:
        seen = set()
        for n in order:
            if n not in seen:
                seen.add(n)
                zo.writestr(n, files[n])


if __name__ == '__main__':
    s, d = sys.argv[1:3]
    os.makedirs(d, exist_ok=True)
    for f in sorted(os.listdir(s)):
        if f.endswith('.pptx'):
            restyle(os.path.join(s, f), os.path.join(d, f))
            print('restyled', f, pkgs_for(f[:-5]))
