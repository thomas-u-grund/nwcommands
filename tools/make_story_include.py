#!/usr/bin/env python3
"""Writes website/_includes/story.html: the 22-second animation on the home page (an inline SVG whose elements are timed
with CSS animations; the styles are in website/_sass/custom/custom.scss, the start/pause logic in website/assets/js/nw.js).
Edit the scenes here and run this script again."""
import math, os

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'website', '_includes', 'story.html')
INK, PURPLE, TEAL, ORANGE = '#1c1b2b', '#7f15f3', '#009392', '#e29204'
DUR = 22.2
out = []
def add(s): out.append(s)
def T(t, e=None, cls='a', extra=''):
    st = '--t:%.2fs' % t + (';--e:%.2fs' % e if e is not None else '')
    return 'class="%s%s" style="%s"%s' % (cls, ' out' if e is not None else '', st, extra)

# ---- the network used in scenes 1-3
nodes = {  # name: (x, y, colour)
 'Ana': (700, 210, PURPLE), 'Ben': (820, 150, PURPLE), 'Cem': (960, 200, TEAL), 'Dee': (1100, 160, TEAL),
 'Eli': (1150, 305, TEAL), 'Fay': (1030, 340, TEAL), 'Gus': (880, 310, PURPLE), 'Hui': (740, 370, PURPLE),
 'Ivo': (860, 460, PURPLE), 'Jo': (1010, 480, ORANGE), 'Kai': (1120, 440, ORANGE)}
edges = [('Ana','Ben'),('Ana','Gus'),('Ana','Hui'),('Ben','Cem'),('Ben','Gus'),('Cem','Dee'),('Cem','Fay'),('Cem','Gus'),
         ('Dee','Eli'),('Eli','Fay'),('Fay','Gus'),('Fay','Jo'),('Gus','Ivo'),('Gus','Hui'),('Hui','Ivo'),('Ivo','Jo'),
         ('Jo','Kai'),('Kai','Eli'),('Fay','Kai')]
deg = {n: 0 for n in nodes}
for a, b in edges: deg[a] += 1; deg[b] += 1

def kicker(t, e, text, num):
    return '<g %s><text class="s-k" x="80" y="236">%s  %s</text></g>' % (T(t, e), num, text)
def head(t, e, lines):
    s = '<g %s>' % T(t, e)
    for i, l in enumerate(lines):
        s += '<text class="s-h" x="80" y="%d">%s</text>' % (312 + i * 76, l)
    return s + '</g>'
def chip(t, e, cmd, y=408 + 0):
    w = 58 + 16.6 * len(cmd)
    return ('<g %s><g class="s-chip"><rect x="80" y="%d" width="%.0f" height="58" rx="15"/><text x="104" y="%d"><tspan class="p">. </tspan>%s</text></g></g>'
            % (T(t + .35, e), y, w, y + 37, cmd))

# --- scene 1: import (0 - 4.2)
S = [(0.0, 4.2), (4.2, 8.4), (8.4, 12.6), (12.6, 16.4), (16.4, 20.3)]
add(kicker(0.2, S[0][1] - .1, 'IMPORT', '1'))
add(head(0.35, S[0][1] - .1, ['Start with who', 'is tied to whom.'])) 
add(chip(0.7, S[0][1] - .1, 'nwimport friends.txt, type(edgelist)', 470))
add(kicker(S[1][0], S[1][1] - .1, 'DRAW', '2'))
add(head(S[1][0] + .15, S[1][1] - .1, ['See the pattern.']))
add(chip(S[1][0] + .4, S[1][1] - .1, 'nwplot, color(group) size(indeg)', 396))
add(kicker(S[2][0], S[2][1] - .1, 'DESCRIBE', '3'))
add(head(S[2][0] + .15, S[2][1] - .1, ['Measure what', 'you see.']))
add(chip(S[2][0] + .4, S[2][1] - .1, 'nwsummarize', 470))
add(kicker(S[3][0], S[3][1] - .1, 'TEST', '4'))
add(head(S[3][0] + .15, S[3][1] - .1, ['Is it more', 'than chance?']))
add(chip(S[3][0] + .4, S[3][1] - .1, 'nwqap advice friends, plot', 470))
add(kicker(S[4][0], S[4][1] - .1, 'MODEL', '5'))
add(head(S[4][0] + .15, S[4][1] - .1, ['Then explain it.']))
add(chip(S[4][0] + .4, S[4][1] - .1, 'nwinstall, everything', 396))

# --- the network (scenes 1-3), fades out as scene 4 starts
add('<g %s>' % T(0.0, 12.4, 'a net'))
for i, (a, b) in enumerate(edges):
    xa, ya, _ = nodes[a]; xb, yb, _ = nodes[b]
    add('<path %s d="M%d %dL%d %d" pathLength="1"/>' % (T(2.0 + i * .09, cls='e draw'), xa, ya, xb, yb))
for i, (n, (x, y, c)) in enumerate(nodes.items()):
    k = 1 + deg[n] * 0.2
    t0 = 0.45 + i * .13
    add('<g transform="translate(%d %d)"><g %s><circle class="nd" r="11" style="--c:%s;--k:%.2f;--t2:4.8s;--t3:5.5s"/></g>' % (x, y, T(t0, cls='pop'), c, k))
    add('<text class="s-n" y="-%d" %s>%s</text></g>' % (22 + int(deg[n] * 2.5), T(t0 + .2), n))
add('<circle class="ring" cx="%d" cy="%d" r="36" style="--t:10.5s"/>' % nodes['Gus'][:2])
# stats pills (scene 3)
for i, (txt, tt) in enumerate([('11 people', 9.1), ('19 ties', 9.5), ('density 0.35', 9.9), ('most central: Gus', 10.5)]):
    w = 26 + len(txt) * 11.4
    xs = 586 + sum(26 + len(p) * 11.4 + 12 for p in ['11 people', '19 ties', 'density 0.35', 'most central: Gus'][:i])
    add('<g %s><rect class="s-pill" x="%d" y="566" width="%.0f" height="42" rx="21"/><text class="s-pt" x="%.0f" y="593">%s</text></g>'
        % (T(tt, 12.4), xs, w, xs + w / 2, txt))
add('</g>')

# --- scene 4: histogram of random networks vs the observed value
add('<g %s>' % T(12.7, 16.3, 'a'))
bars = [2, 4, 8, 14, 24, 36, 52, 66, 74, 70, 58, 42, 28, 17, 9, 5, 2]
x0, base = 660, 520
for i, h in enumerate(bars):
    add('<rect %s x="%d" y="%d" width="25" height="%d" rx="5"/>' % (T(13.0 + i * .05, cls='bar s-bar'), x0 + i * 31, base - h * 3.4, h * 3.4))
add('<text class="s-ax" x="%d" y="%d">networks drawn at random, ties as in the data</text>' % (x0, base + 40))
add('<path %s d="M1196 %d L1196 %d" pathLength="1"/>' % (T(14.2, cls='obs draw'), base + 6, base - 250))
add('<g %s><text class="s-ob" x="1196" y="%d">what we observe</text></g>' % (T(14.7), base - 266))
add('<g %s><rect class="s-pill p" x="1010" y="%d" width="150" height="46" rx="23"/><text class="s-pt w" x="1085" y="%d">p &lt; .01</text></g>' % (T(15.2), base - 200, base - 169))
add('</g>')

# --- scene 5: the family of model packages
cx, cy, R = 930, 330, 205
pk = [('nwergm', 'patterns', '#1e00e8'), ('nwlsm', 'maps', '#00ccdb'), ('nwsbm', 'roles', '#e29204'), ('nwalaam', 'outcomes', '#029831'),
      ('nwsaom', 'change', '#009392'), ('nwdynam', 'who acts next', '#be00b3'), ('nwrem', 'events', '#ca0127')]
add('<g %s>' % T(16.5, 20.2, 'a'))
for i, (n, w, c) in enumerate(pk):
    a = -math.pi / 2 + i * 2 * math.pi / 7
    x, y = cx + R * math.cos(a), cy + R * math.sin(a)
    add('<path %s d="M%d %dL%.0f %.0f" pathLength="1" style="--t:%.2fs;stroke:%s"/>' % ('class="e draw fam"', cx, cy, x, y, 17.0 + i * .22, c))
    lx = x + (38 if math.cos(a) >= -0.2 else -38); anc = 'start' if math.cos(a) >= -0.2 else 'end'
    if abs(math.cos(a)) < .2: lx, anc = x, 'middle'
    ly = y - 66 if abs(math.cos(a)) < .2 else y - 2
    add('<g %s><circle cx="%.0f" cy="%.0f" r="24" fill="%s"/><text class="s-pn" x="%.0f" y="%.0f" text-anchor="%s" fill="%s">%s</text><text class="s-pk" x="%.0f" y="%.0f" text-anchor="%s">%s</text></g>'
        % (T(17.1 + i * .22, cls='pop'), x, y, c, lx, ly, anc, c, n, lx, ly + 27, anc, w))
add('<g %s><circle cx="%d" cy="%d" r="54" fill="%s"/><text class="s-core" x="%d" y="%d">nwcommands</text></g>' % (T(16.7, cls='pop'), cx, cy, PURPLE, cx, cy + 90))
add('</g>')

# --- scene 6: the end (stays)
add('<g class="a fin" style="--t:20.5s">')
add('<text class="s-end" x="640" y="330" text-anchor="middle"><tspan fill="%s">nw</tspan><tspan fill="%s">commands</tspan></text>' % (PURPLE, INK))
add('<text class="s-sub" x="640" y="402" text-anchor="middle">Network analysis in Stata. Free and open source.</text>')
for i, (n, w, c) in enumerate(pk):
    add('<circle cx="%d" cy="450" r="9" fill="%s"/>' % (640 - 3 * 34 + i * 34, c))
add('<text class="s-url" x="640" y="528" text-anchor="middle">nwcommands.org</text>')
add('</g>')

svg = ('<svg viewBox="0 0 1280 720" role="img" aria-label="Animation, 22 seconds: a list of ties becomes a network, is drawn, described and tested against chance, '
       'and is modelled with the seven model packages of nwcommands for Stata." preserveAspectRatio="xMidYMid meet">' + ''.join(out) + '</svg>')
html = ('{%- comment -%} Generated by tools/make_story_include.py: do not edit by hand. {%- endcomment -%}\n'
        + '<div class="story" data-dur="' + str(int(DUR * 1000)) + '">' + svg + '<div class="story-bar"><i></i></div>'
        + '<button type="button" class="story-replay" aria-label="Play again" title="Play again">&#8635; Replay</button></div>\n')
open(OUT, 'w').write(html)
print('written', len(html), 'bytes')
