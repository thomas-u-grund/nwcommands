#!/usr/bin/env python3
"""Give every slide of the teaching decks the colours and the logo of the package it is about.

A slide master has one colour theme, so for every package a deck uses this tool adds a copy of the
master (own theme with the package palette) with its own layouts:

    Title · <package>      top half white with the large logo, bottom half in the package colour
    Section · <package>    the same split for the section slides
    Content · <package>    white body, top line in the package colour, small logo in the footer
    Content-b · <package>  variant: the footer as a band in the package colour (logo, text, number)

and moves every slide to the layout of its package. Which package a slide belongs to is decided by
tools/package_keywords.tsv (keywords in the title, the code panel and the text, and the context rules
in the same file); tools/package_overrides.tsv overrides single slides.

The tool works on the files as they are (content, notes and code panels stay as they are) and can be run
again at any time: it first removes what an earlier run added, then builds everything again. The layouts
of the original master (DEFAULT, Title (dark), Section (dark), Content) stay in the file.

usage: package_colours.py [--content a|b] [--report FILE] [--dry] [--out DIR] DECK.pptx [DECK.pptx ...]
"""
import os, re, sys, zipfile, argparse, collections, html

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
LOGO_DIR = os.path.join(ROOT, 'website', 'assets', 'images', 'packages')

# accent = text-safe colour of the package (website/_data/package_styles.yml), tint = light panel colour;
# nwcommands: logo purple and the general look of the site. ratio = width / height of the logo image.
PKG = {
    'nwcommands': dict(accent='7F15F3', tint='F4ECFE', ratio=910 / 200),
    'nwergm': dict(accent='1E00E8', tint='EFEDFD', ratio=559 / 200),
    'nwsaom': dict(accent='007878', tint='EDF7F7', ratio=667 / 200),
    'nwdynam': dict(accent='BE00B3', tint='FAEDFA', ratio=812 / 200),
    'nwrem': dict(accent='CA0127', tint='FBEDF0', ratio=515 / 200),
    'nwalaam': dict(accent='027E29', tint='EDF8F1', ratio=673 / 200),
    'nwlsm': dict(accent='007A83', tint='EDFBFC', ratio=508 / 200),
    'nwsbm': dict(accent='986203', tint='FDF7ED', ratio=561 / 200),
}
ORDER = ['nwcommands', 'nwergm', 'nwsaom', 'nwrem', 'nwdynam', 'nwalaam', 'nwlsm', 'nwsbm']
SMOOTH = True          # generic slides between slides of one package take that package
FOOT = '5F6F7C'        # footer text and slide number on white (contrast 5.3; the grey 8A97A3 had 3.0)
THRESHOLD = 2          # score a slide needs to be assigned to a package by its own text
E = 914400
SW, SH = 12192000, 6858000
SEP = ' · '       # layout name: "<base layout> · <package>"
REL = 'http://schemas.openxmlformats.org/officeDocument/2006/relationships/'
CT = 'application/vnd.openxmlformats-officedocument.presentationml.'


def emu(x):
    return int(round(x * E))


def mix(h, other, t):
    a = [int(h[i:i + 2], 16) for i in (0, 2, 4)]
    b = [int(other[i:i + 2], 16) for i in (0, 2, 4)]
    return ''.join('%02X' % round(x * (1 - t) + y * t) for x, y in zip(a, b))


def lum(h):
    c = []
    for i in (0, 2, 4):
        v = int(h[i:i + 2], 16) / 255
        c.append(v / 12.92 if v <= 0.03928 else ((v + 0.055) / 1.055) ** 2.4)
    return 0.2126 * c[0] + 0.7152 * c[1] + 0.0722 * c[2]


def contrast(a, b):
    la, lb = sorted((lum(a), lum(b)), reverse=True)
    return (la + 0.05) / (lb + 0.05)


# ------------------------------------------------------------------ rules
def read_tsv(path):
    rows = []
    if os.path.exists(path):
        for line in open(path, encoding='utf8'):
            if line.strip() and not line.startswith('#'):
                rows.append(line.rstrip('\n').split('\t'))
    return rows


def load_rules():
    kw, ctx, ov = collections.OrderedDict(), [], {}
    for r in read_tsv(os.path.join(HERE, 'package_keywords.tsv')):
        if r[0].startswith('@'):
            ctx.append((r[0], re.compile(r[1], re.I)))
        else:
            kw.setdefault(r[0], []).append(re.compile(r[1], re.I))
    for r in read_tsv(os.path.join(HERE, 'package_overrides.tsv')):
        ov[(r[0], int(r[1]))] = r[2]
    return kw, ctx, ov


# ------------------------------------------------------------------ reading a deck
def xml_text(x):
    return ' '.join(html.unescape(t) for t in re.findall(r'<a:t>([^<]*)</a:t>', x))


def shape_text(x, name):
    out = []
    for m in re.finditer(r'<p:sp>(?:(?!</p:sp>).)*?</p:sp>', x, flags=re.S):
        if 'name="%s"' % name in m.group(0):
            out.append(xml_text(m.group(0)))
    return ' '.join(out)


def title_text(x):
    m = re.search(r'type="title".*?</p:sp>', x, flags=re.S)
    return xml_text(m.group(0)) if m else ''


def rel_map(text):
    rm = {}
    for m in re.finditer(r'<Relationship [^>]*>', text):
        t = m.group(0)
        rm[re.search(r'Id="([^"]+)"', t).group(1)] = re.search(r'Target="([^"]+)"', t).group(1)
    return rm


class Deck:
    def __init__(self, path):
        z = zipfile.ZipFile(path)
        self.order = z.namelist()
        self.files = {n: z.read(n) for n in self.order}
        z.close()

    def s(self, n):
        return self.files[n].decode('utf8')

    def put(self, n, text, binary=False):
        if n not in self.files:
            self.order.append(n)
        self.files[n] = text if binary else text.encode('utf8')

    def drop(self, n):
        if n in self.files:
            del self.files[n]
            self.order.remove(n)

    def drop_unused_media(self):
        used = set()
        for n in self.order:
            if n.endswith('.rels'):
                for t in re.findall(r'Target="([^"]+)"', self.s(n)):
                    used.add(os.path.basename(t))
        for n in [n for n in self.order if n.startswith('ppt/media/') and os.path.basename(n) not in used]:
            del self.files[n]
            self.order.remove(n)

    def save(self, path):
        self.drop_unused_media()
        with zipfile.ZipFile(path + '.tmp', 'w', zipfile.ZIP_DEFLATED) as zo:
            for n in self.order:
                zo.writestr(n, self.files[n])
        os.replace(path + '.tmp', path)

    def masters(self):
        rm = rel_map(self.s('ppt/_rels/presentation.xml.rels'))
        ids = re.findall(r'<p:sldMasterId [^>]*r:id="([^"]+)"', self.s('ppt/presentation.xml'))
        return [(r, 'ppt/' + rm[r]) for r in ids]

    def slides(self):
        rm = rel_map(self.s('ppt/_rels/presentation.xml.rels'))
        return ['ppt/' + rm[r] for r in re.findall(r'<p:sldId [^>]*r:id="([^"]+)"', self.s('ppt/presentation.xml'))]

    @staticmethod
    def rels_of(part):
        d, b = os.path.split(part)
        return d + '/_rels/' + b + '.rels'

    def targets(self, part, typ):
        rn = self.rels_of(part)
        if rn not in self.files:
            return []
        out = []
        for m in re.finditer(r'<Relationship [^>]*>', self.s(rn)):
            t = m.group(0)
            if typ in re.search(r'Type="([^"]+)"', t).group(1):
                tg = re.search(r'Target="([^"]+)"', t).group(1)
                out.append(os.path.normpath(os.path.join(os.path.dirname(part), tg)).replace('\\', '/'))
        return out

    def layout_name(self, part):
        return re.search(r'<p:cSld name="([^"]*)"', self.s(part)).group(1)


def ctype_remove(deck, part):
    c = deck.s('[Content_Types].xml')
    deck.put('[Content_Types].xml', re.sub(r'<Override PartName="/%s"[^>]*/>' % re.escape(part), '', c))


def ctype_add(deck, part, ctype):
    c = deck.s('[Content_Types].xml')
    if ('PartName="/%s"' % part) not in c:
        deck.put('[Content_Types].xml', c.replace('</Types>', '<Override PartName="/%s" ContentType="%s"/></Types>' % (part, ctype)))


# ------------------------------------------------------------------ remove what an earlier run added
def strip(deck):
    ms = deck.masters()
    base_master = ms[0][1]
    base_layouts = {deck.layout_name(l): l for l in deck.targets(base_master, '/slideLayout')}
    old = {}
    for rid, mp in ms[1:]:
        for lp in deck.targets(mp, '/slideLayout'):
            old[lp] = deck.layout_name(lp)
    # slides back to the layouts of the original master
    for sp in deck.slides():
        rn = deck.rels_of(sp)
        lp = deck.targets(sp, '/slideLayout')[0]
        if lp in old:
            base = old[lp].split(SEP)[0]
            base = {'Title': 'Title (dark)', 'Section': 'Section (dark)', 'Content-b': 'Content'}.get(base, base)
            new = base_layouts[base]
            deck.put(rn, re.sub(r'(Type="[^"]*/slideLayout" Target=")[^"]*"', r'\g<1>../slideLayouts/%s"' % os.path.basename(new), deck.s(rn)))
    for rid, mp in ms[1:]:
        for lp in deck.targets(mp, '/slideLayout'):
            deck.drop(lp); deck.drop(deck.rels_of(lp)); ctype_remove(deck, lp)
        for th in deck.targets(mp, '/theme'):
            deck.drop(th); ctype_remove(deck, th)
        deck.drop(mp); deck.drop(deck.rels_of(mp)); ctype_remove(deck, mp)
        p = deck.s('ppt/presentation.xml')
        deck.put('ppt/presentation.xml', re.sub(r'<p:sldMasterId [^>]*r:id="%s"/>' % rid, '', p))
        r = deck.s('ppt/_rels/presentation.xml.rels')
        deck.put('ppt/_rels/presentation.xml.rels', re.sub(r'<Relationship Id="%s"[^>]*/>' % rid, '', r))
    return base_master, base_layouts


# ------------------------------------------------------------------ package of every slide
def classify(deck, name, base_layouts, kw, ctx, ov):
    inv = {v: k for k, v in base_layouts.items()}
    info = []
    for i, sp in enumerate(deck.slides(), 1):
        x = deck.s(sp)
        lp = deck.targets(sp, '/slideLayout')[0]
        kind = {'Title (dark)': 'title', 'Section (dark)': 'section'}.get(inv.get(lp, 'Content'), 'content')
        title, code, body = title_text(x), shape_text(x, 'code text'), xml_text(x)
        sc, pos = collections.Counter(), {}
        for p, rxs in kw.items():
            for r in rxs:
                sc[p] += 3 * len(r.findall(title)) + 2 * len(r.findall(code)) + len(r.findall(body))
                for m in r.finditer(title + ' ' + code + ' ' + body):
                    pos[p] = min(pos.get(p, 10 ** 9), m.start())
        sc = +sc
        own = None
        if sc and max(sc.values()) >= THRESHOLD:
            best = max(sc.values())
            own = min([p for p in sc if sc[p] == best], key=lambda p: (pos.get(p, 10 ** 9), ORDER.index(p)))
        if any(c == '@deck' and rx.search(title) for c, rx in ctx):
            own = None          # agenda slides list everything: no evidence for one package
        info.append(dict(i=i, part=sp, kind=kind, title=title, score=sc, own=own))
    # deck primary package: the package most content slides are about, when that is at least 25% of them (when
    # there are several: the one that comes first in the deck); nwcommands otherwise
    cnt, first, n_content = collections.Counter(), {}, 0
    for s in info:
        if s['kind'] != 'content':
            continue
        n_content += 1
        if s['own'] and s['own'] != 'nwcommands':
            cnt[s['own']] += 1
            first.setdefault(s['own'], s['i'])
    primary = 'nwcommands'
    big = [p for p in cnt if cnt[p] >= 0.25 * n_content]
    if big:
        primary = min(big, key=lambda p: first[p])
    if (name, 0) in ov:
        primary = ov[(name, 0)]      # slide 0 in the overrides: the primary package of the whole deck
    res = {}
    for k, s in enumerate(info):
        i = s['i']
        if (name, i) in ov:
            res[i] = (ov[(name, i)], 'override')
        elif s['kind'] == 'title':
            res[i] = (primary, 'deck')
        elif s['own']:
            res[i] = (s['own'], 'text')
        else:
            rule = next((c for c, rx in ctx if rx.search(s['title'])), None)
            if rule == '@deck':
                res[i] = (primary, 'deck')
            elif rule == '@prev' and k > 0:
                res[i] = (res[info[k - 1]['i']][0], 'previous slide')
            elif rule == '@next':
                nxt = next((t for t in info[k + 1:] if t['own']), None)
                res[i] = (nxt['own'], 'next slide') if nxt else ('nwcommands', 'generic')
            elif s['kind'] == 'section':
                sc = collections.Counter()
                for t in info[k + 1:k + 9]:
                    if t['kind'] != 'content':
                        break
                    sc.update(t['score'])
                if sc and max(sc.values()) >= THRESHOLD:
                    res[i] = (sorted(sc, key=lambda q: (-sc[q], ORDER.index(q)))[0], 'next slides')
                else:
                    res[i] = (primary, 'deck')
            else:
                res[i] = ('nwcommands', 'generic')
    if SMOOTH:
        # a slide without a package of its own between slides of one package (nearest ones on both sides, at most 3 slides
        # away) belongs to that package: the concept and recap slides of a model lecture
        for k, s in enumerate(info):
            i = s['i']
            if s['kind'] != 'content' or res[i][1] != 'generic':
                continue
            before = next((info[m]['own'] for m in range(k - 1, max(k - 4, -1), -1) if info[m]['own']), None)
            after = next((info[m]['own'] for m in range(k + 1, min(k + 4, len(info))) if info[m]['own']), None)
            if before and before == after and before != 'nwcommands':
                res[i] = (before, 'between slides of one package')
    return info, res, primary


# ------------------------------------------------------------------ building the parts
def theme_for(base_theme, pkg):
    acc, tint = PKG[pkg]['accent'], PKG[pkg]['tint']
    th = base_theme
    for tag, val in (('dk2', mix(acc, '000000', 0.55)), ('lt2', tint), ('accent1', acc),
                     ('accent2', mix(acc, '000000', 0.45)), ('hlink', acc)):
        th = re.sub(r'(<a:%s><a:srgbClr val=")[0-9A-Fa-f]{6}' % tag, r'\g<1>' + val, th)
    return th


def rect(i, name, x, y, w, h, clr, geom='rect', av='<a:avLst/>'):
    fill = ('<a:solidFill><a:srgbClr val="%s"/></a:solidFill>' if re.match(r'^[0-9A-F]{6}$', clr)
            else '<a:solidFill><a:schemeClr val="%s"/></a:solidFill>') % clr
    return ('<p:sp><p:nvSpPr><p:cNvPr id="%d" name="%s"/><p:cNvSpPr/><p:nvPr userDrawn="1"/></p:nvSpPr>'
            '<p:spPr><a:xfrm><a:off x="%d" y="%d"/><a:ext cx="%d" cy="%d"/></a:xfrm>'
            '<a:prstGeom prst="%s">%s</a:prstGeom>%s<a:ln><a:noFill/></a:ln></p:spPr>'
            '<p:txBody><a:bodyPr/><a:lstStyle/><a:p><a:endParaRPr lang="en-US"/></a:p></p:txBody></p:sp>'
            % (i, name, x, y, w, h, geom, av, fill))


def pic(i, name, rid, x, y, w, h, descr):
    return ('<p:pic><p:nvPicPr><p:cNvPr id="%d" name="%s" descr="%s"/><p:cNvPicPr><a:picLocks noChangeAspect="1"/></p:cNvPicPr>'
            '<p:nvPr userDrawn="1"/></p:nvPicPr><p:blipFill><a:blip r:embed="%s"/><a:stretch><a:fillRect/></a:stretch></p:blipFill>'
            '<p:spPr><a:xfrm><a:off x="%d" y="%d"/><a:ext cx="%d" cy="%d"/></a:xfrm><a:prstGeom prst="rect"><a:avLst/></a:prstGeom></p:spPr></p:pic>'
            % (i, name, descr, rid, x, y, w, h))


def placeholder(i, ph, p, sz, bold, anchor):
    return ('<p:sp><p:nvSpPr><p:cNvPr id="%d" name="Text 0"/><p:cNvSpPr/><p:nvPr><p:ph %s hasCustomPrompt="1"/></p:nvPr></p:nvSpPr>'
            '<p:spPr><a:xfrm><a:off x="%d" y="%d"/><a:ext cx="%d" cy="%d"/></a:xfrm><a:prstGeom prst="rect"><a:avLst/></a:prstGeom><a:noFill/><a:ln/></p:spPr>'
            '<p:txBody><a:bodyPr wrap="square" rtlCol="0" anchor="%s"/><a:lstStyle><a:lvl1pPr algn="l" indent="0" marL="0"><a:buNone/>'
            '<a:defRPr lang="en-US" sz="%d"%s dirty="0"><a:solidFill><a:srgbClr val="FFFFFF"/></a:solidFill></a:defRPr></a:lvl1pPr></a:lstStyle>'
            '<a:p><a:pPr algn="l" indent="0" marL="0"><a:buNone/></a:pPr><a:endParaRPr lang="en-US" sz="%d" dirty="0"/></a:p></p:txBody></p:sp>'
            % ((i, ph) + tuple(p) + (anchor, sz, ' b="1"' if bold else '', sz)))


LAYOUT_HEAD = ("<?xml version='1.0' encoding='UTF-8' standalone='yes'?>\n"
               '<p:sldLayout xmlns:a="http://schemas.openxmlformats.org/drawingml/2006/main" '
               'xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships" '
               'xmlns:p="http://schemas.openxmlformats.org/presentationml/2006/main" preserve="1">'
               '<p:cSld name="%s"><p:bg><p:bgPr><a:solidFill><a:schemeClr val="bg1"/></a:solidFill><a:effectLst/></p:bgPr></p:bg><p:spTree>'
               '<p:nvGrpSpPr><p:cNvPr id="1" name=""/><p:cNvGrpSpPr/><p:nvPr/></p:nvGrpSpPr><p:grpSpPr><a:xfrm><a:off x="0" y="0"/>'
               '<a:ext cx="0" cy="0"/><a:chOff x="0" y="0"/><a:chExt cx="0" cy="0"/></a:xfrm></p:grpSpPr>')
LAYOUT_TAIL = '</p:spTree></p:cSld><p:clrMapOvr><a:masterClrMapping/></p:clrMapOvr></p:sldLayout>'

# positions (x, y, w, h in EMU) of the text of title and section slides, in the colour half
TITLE_POS = dict(title=(731520, emu(3.85), 9000000, emu(1.25)), body=(731520, emu(5.2), 9000000, emu(1.8)))
SECTION_POS = dict(number=(731520, emu(3.8), 2743200, emu(0.75)), title=(731520, emu(4.55), 9000000, emu(1.3)),
                   body=(731520, emu(5.95), 9000000, emu(0.95)))


def title_layout(pkg, section):
    r = PKG[pkg]['ratio']
    lh = emu(1.6)
    lw = int(lh * r)
    if lw > emu(7):
        lw, lh = emu(7), int(emu(7) / r)
    ly = (SH // 2 - lh) // 2 + 30000
    pos = SECTION_POS if section else TITLE_POS
    x = LAYOUT_HEAD % (('Section' if section else 'Title') + SEP + pkg)
    x += rect(90, 'colour half', 0, SH // 2, SW, SH - SH // 2, 'accent1')
    x += rect(91, 'top line', 0, 0, SW, 64008, 'accent1')
    x += pic(81, 'logo %s' % pkg, 'rIdLogo0', 731520, ly, lw, lh, 'Logo of %s' % pkg)
    x += placeholder(2, 'idx="100" type="title"', pos['title'], 4000 if section else 4400, True, 'b')
    x += placeholder(3, 'idx="101" type="body"', pos['body'], 1800 if section else 2000, False, 't')
    if section:
        x += ('<p:sp><p:nvSpPr><p:cNvPr id="25" name="Slide Number Placeholder 0"/><p:cNvSpPr><a:spLocks noGrp="1"/></p:cNvSpPr>'
              '<p:nvPr><p:ph type="sldNum" sz="quarter" idx="4294967295"/></p:nvPr></p:nvSpPr><p:spPr><a:xfrm><a:off x="11155680" y="6355080"/>'
              '<a:ext cx="731520" cy="320040"/></a:xfrm><a:prstGeom prst="rect"><a:avLst/></a:prstGeom></p:spPr><p:txBody><a:bodyPr/>'
              '<a:lstStyle><a:lvl1pPr><a:defRPr sz="1000"><a:solidFill><a:srgbClr val="FFFFFF"/></a:solidFill></a:defRPr></a:lvl1pPr></a:lstStyle>'
              '<a:p><a:pPr algn="r"/><a:fld id="{F7021451-1387-4CA6-816F-3879F97B5CBC}" type="slidenum"><a:rPr b="0" lang="en-US"/><a:t>1003</a:t></a:fld>'
              '<a:endParaRPr lang="en-US"/></a:p></p:txBody></p:sp>')
    return x + LAYOUT_TAIL


def content_layout(base, pkg, variant):
    """base: XML of the original Content layout (its footer text and number placeholders are kept)."""
    x = re.sub(r'<p:sp><p:nvSpPr><p:cNvPr id="\d+" name="top line \d"/>.*?</p:sp>', '', base, flags=re.S)
    x = re.sub(r'<p:pic>.*?</p:pic>', '', x, flags=re.S)
    x = re.sub(r'<p:cSld name="[^"]*"', '<p:cSld name="%s"' % (('Content-b' if variant == 'b' else 'Content') + SEP + pkg), x, count=1)
    LH = emu(0.26)
    w = int(LH * PKG[pkg]['ratio'])
    shapes = rect(90, 'top line', 0, 0, SW, 64008, 'accent1')
    if variant == 'a':
        shapes += pic(80, 'footer logo %s' % pkg, 'rIdLogo0', emu(0.6), 6537960 - LH // 2, w, LH, 'Logo of %s' % pkg)
        fx = emu(0.6) + w + emu(0.18)
    else:
        pw = w + emu(0.3)
        shapes += rect(89, 'footer band', 0, 6309360, SW, SH - 6309360, 'accent1')
        shapes += rect(92, 'logo plate', emu(0.45), 6537960 - emu(0.2), pw, emu(0.4), 'FFFFFF', 'roundRect',
                       '<a:avLst><a:gd name="adj" fmla="val 22000"/></a:avLst>')
        shapes += pic(80, 'footer logo %s' % pkg, 'rIdLogo0', emu(0.6), 6537960 - LH // 2, w, LH, 'Logo of %s' % pkg)
        fx = emu(0.45) + pw + emu(0.2)
        x = x.replace('8A97A3', 'FFFFFF')
    if variant == 'a':
        x = x.replace('8A97A3', FOOT)
    x = re.sub(r'<a:off x="\d+" y="6400800"/><a:ext cx="\d+" cy="274320"/></a:xfrm><a:prstGeom prst="rect"><a:avLst/></a:prstGeom><a:noFill/>',
               '<a:off x="%d" y="6400800"/><a:ext cx="%d" cy="274320"/></a:xfrm><a:prstGeom prst="rect"><a:avLst/></a:prstGeom><a:noFill/>'
               % (fx, 8500000 - fx), x, count=1)
    if variant == 'b':   # the band is drawn first, below the footer text
        x = x.replace('<p:sp><p:nvSpPr><p:cNvPr id="3" name="Text 0"/>', shapes + '<p:sp><p:nvSpPr><p:cNvPr id="3" name="Text 0"/>', 1)
    else:
        x = x.replace('</p:spTree>', shapes + '</p:spTree>', 1)
    return x


def rels_xml(items):
    return ("<?xml version='1.0' encoding='UTF-8' standalone='yes'?>\n"
            '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">%s</Relationships>'
            % ''.join('<Relationship Id="%s" Type="%s%s" Target="%s"/>' % (i, REL, t, tg) for i, t, tg in items))


def next_num(deck, prefix):
    pat = re.compile(r'%s(\d+)\.xml$' % re.escape(prefix))
    return max([int(m.group(1)) for n in deck.files for m in [pat.search(n)] if m] + [0]) + 1


def restyle_slide(x, kind, pkg, variant):
    acc = PKG[pkg]['accent']
    if kind == 'content':
        def sn(m):   # slide number: white in the band variant, grey otherwise
            t = m.group(0).replace('8A97A3', 'FOOT').replace('5F6F7C', 'FOOT').replace('FFFFFF', 'FOOT')
            return t.replace('FOOT', 'FFFFFF' if variant == 'b' else FOOT)
        return re.sub(r'<p:sp><p:nvSpPr><p:cNvPr id="\d+" name="Slide Number Placeholder 0"/>.*?</p:sp>', sn, x, flags=re.S)
    pos = TITLE_POS if kind == 'title' else SECTION_POS
    pale = mix(acc, 'FFFFFF', 0.82)
    if contrast(pale, acc) < 4.5:
        pale = 'FFFFFF'

    def setpos(s, p):
        return re.sub(r'<a:off x="\d+" y="\d+"/><a:ext cx="\d+" cy="\d+"/>', '<a:off x="%d" y="%d"/><a:ext cx="%d" cy="%d"/>' % p, s, count=1)

    def fix(m):
        s = m.group(0)
        if 'type="title"' in s:
            s = setpos(s, pos['title'])
        elif 'type="body"' in s:
            s = setpos(s, pos['body'])
        elif 'name="block number"' in s:
            s = setpos(s, SECTION_POS['number'])
            return re.sub(r'<a:srgbClr val="[0-9A-Fa-f]{6}"/>', '<a:srgbClr val="%s"/>' % pale, s)
        return s.replace('D7DEE3', 'FFFFFF').replace('9AA8B3', 'FFFFFF')
    return re.sub(r'<p:sp>(?:(?!</p:sp>).)*?</p:sp>', fix, x, flags=re.S)


def apply(deck, name, kw, ctx, ov, variant, report=None):
    base_master, base_layouts = strip(deck)
    info, res, primary = classify(deck, name, base_layouts, kw, ctx, ov)
    used = [p for p in ORDER if any(v[0] == p for v in res.values())]
    base_theme = deck.s(deck.targets(base_master, '/theme')[0])
    base_master_xml = deck.s(base_master)
    prels = deck.s('ppt/_rels/presentation.xml.rels')
    nid, newmasters, layout_of = 2147483700, '', {}
    for pkg in used:
        mn, tn = next_num(deck, 'ppt/slideMasters/slideMaster'), next_num(deck, 'ppt/theme/theme')
        mpart, tpart = 'ppt/slideMasters/slideMaster%d.xml' % mn, 'ppt/theme/theme%d.xml' % tn
        logo = 'ppt/media/logo_%s.png' % pkg
        if logo not in deck.files:
            deck.put(logo, open(os.path.join(LOGO_DIR, pkg + '.png'), 'rb').read(), binary=True)
        deck.put(tpart, theme_for(base_theme, pkg))
        ctype_add(deck, tpart, 'application/vnd.openxmlformats-officedocument.theme+xml')
        lay, ids, mrels = {}, '', []
        for k, (key, xml) in enumerate([
                ('Title (dark)', title_layout(pkg, False)), ('Section (dark)', title_layout(pkg, True)),
                ('Content', content_layout(deck.s(base_layouts['Content']), pkg, 'a')),
                ('Content-b', content_layout(deck.s(base_layouts['Content']), pkg, 'b'))], 1):
            ln = next_num(deck, 'ppt/slideLayouts/slideLayout')
            lpart = 'ppt/slideLayouts/slideLayout%d.xml' % ln
            deck.put(lpart, xml)
            deck.put(deck.rels_of(lpart), rels_xml([('rId1', 'slideMaster', '../slideMasters/slideMaster%d.xml' % mn),
                                                    ('rIdLogo0', 'image', '../media/logo_%s.png' % pkg)]))
            ctype_add(deck, lpart, CT + 'slideLayout+xml')
            lay[key] = lpart
            nid += 1
            ids += '<p:sldLayoutId id="%d" r:id="rId%d"/>' % (nid, k)
            mrels.append(('rId%d' % k, 'slideLayout', '../slideLayouts/slideLayout%d.xml' % ln))
        mrels.append(('rId9', 'theme', '../theme/theme%d.xml' % tn))
        deck.put(mpart, re.sub(r'<p:sldLayoutIdLst>.*?</p:sldLayoutIdLst>', '<p:sldLayoutIdLst>%s</p:sldLayoutIdLst>' % ids, base_master_xml, flags=re.S))
        deck.put(deck.rels_of(mpart), rels_xml(mrels))
        ctype_add(deck, mpart, CT + 'slideMaster+xml')
        nid += 1
        rid = 'rIdM%d' % mn
        prels = prels.replace('</Relationships>', '<Relationship Id="%s" Type="%sslideMaster" Target="slideMasters/slideMaster%d.xml"/></Relationships>' % (rid, REL, mn))
        newmasters += '<p:sldMasterId id="%d" r:id="%s"/>' % (nid, rid)
        layout_of[pkg] = lay
    deck.put('ppt/presentation.xml', deck.s('ppt/presentation.xml').replace('</p:sldMasterIdLst>', newmasters + '</p:sldMasterIdLst>'))
    deck.put('ppt/_rels/presentation.xml.rels', prels)
    for s in info:
        pkg = res[s['i']][0]
        key = {'title': 'Title (dark)', 'section': 'Section (dark)'}.get(s['kind'], 'Content-b' if variant == 'b' else 'Content')
        rn = deck.rels_of(s['part'])
        deck.put(rn, re.sub(r'(Type="[^"]*/slideLayout" Target=")[^"]*"', r'\g<1>../slideLayouts/%s"' % os.path.basename(layout_of[pkg][key]), deck.s(rn)))
        deck.put(s['part'], restyle_slide(deck.s(s['part']), s['kind'], pkg, variant))
        if report is not None:
            report.append((name, s['i'], s['kind'], pkg, res[s['i']][1], s['title'][:60]))
    return primary, res


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('decks', nargs='+')
    ap.add_argument('--content', default='a', choices=['a', 'b'])
    ap.add_argument('--out')
    ap.add_argument('--report')
    ap.add_argument('--dry', action='store_true')
    a = ap.parse_args()
    kw, ctx, ov = load_rules()
    report = []
    for path in a.decks:
        name = os.path.basename(path)[:-5]
        deck = Deck(path)
        primary, res = apply(deck, name, kw, ctx, ov, a.content, report)
        n = collections.Counter(v[0] for v in res.values())
        print('%-48s primary %-10s %s' % (name, primary, dict(n)))
        if not a.dry:
            if a.out:
                os.makedirs(a.out, exist_ok=True)
            deck.save(os.path.join(a.out, os.path.basename(path)) if a.out else path)
    if a.report:
        with open(a.report, 'w', encoding='utf8') as f:
            f.write('deck\tslide\tkind\tpackage\treason\ttitle\n')
            for r in report:
                f.write('\t'.join(str(c) for c in r) + '\n')


if __name__ == '__main__':
    main()
