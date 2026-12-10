#!/usr/bin/env python3
"""Add the "In class" slides (Try-it-first exercises with a QR code) to the teaching decks.

Reads website/try-it-first.md (titles, questions, findings) and the do-files in website/play/
(the "Predict first" paragraph), adds one or two slides per deck on the Content layout, with speaker
notes. Nothing is invented: every sentence comes from the exercise page or its do-file.

usage: add_activity_slides.py <dir with restyled .pptx> <target dir> <qr dir>
(needs python-pptx, qrcode, Pillow; run restyle_slides.py first)
"""
import re, sys, os, copy
from pptx import Presentation
from pptx.util import Inches, Pt, Emu
from pptx.dml.color import RGBColor
from pptx.enum.text import PP_ALIGN, MSO_ANCHOR
from pptx.enum.shapes import MSO_SHAPE
from pptx.oxml.ns import qn
import qrcode

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
PLAY = os.path.join(ROOT, 'website', 'play')
sys.path.insert(0, HERE)
from restyle_slides import pkgs_for, PKG, mix  # noqa

# deck -> exercises (slugs), in the order of use; decks that are not listed have no matching exercise
MAP = {
    'session1_nwcommands_core': ['same-network', 'compared-with-what'],
    'session2_ergm_saom': ['ergm-ties', 'saom-steps'],
    'session3_relational_events': ['rem-next-event', 'dynam-choices'],
    'courseA_week01_relations': ['contagion'],
    'courseA_week03_pictures': ['same-network'],
    'courseA_week04_describing_a_whole_network': ['triangles'],
    'courseA_week05_paths_reachability': ['how-far'],
    'courseA_week06_centrality_brokerage': ['most-important', 'missing-link'],
    'courseA_week07_cohesion_communities': ['draw-the-groups'],
    'courseA_week08_positions_roles': ['who-could-replace'],
    'courseA_week09_ego_networks': ['how-far'],
    'courseA_week10_baselines': ['compared-with-what'],
    'courseA_week11_permutation_qap': ['like-with-like'],
    'courseB_week01_random_graphs_generators': ['growing'],
    'courseB_week02_networks_from_attributes': ['like-with-like'],
    'courseB_week05_ergm1_dependence': ['ergm-ties'],
    'courseB_week06_ergm2_closure_fit': ['triangles'],
    'courseB_week07_ergm3_simulation_degeneracy': ['alaam-contagion', 'sbm-sort'],
    'courseB_week09_saom': ['saom-steps'],
    'courseB_week11_event_models': ['rem-next-event', 'dynam-choices'],
    'courseC_day1_networks_as_data': ['same-network'],
    'courseC_day2_describing_positions': ['like-with-like', 'how-far'],
    'courseC_day3_groups_positions_ego': ['draw-the-groups', 'who-could-replace'],
    'courseC_day4_inference': ['compared-with-what'],
    'courseC_day5_first_model_am': ['ergm-ties'],
    'courseC_day5_first_model_pm_panel': ['saom-steps'],
}


def _tidy(pr):
    pr = pr.replace('Then add, before step 4 (while the data still have one row per person): ',
                    'Then add the commands above before step 4 of the do-file (while the data still have one row per person). ')
    pr = pr.replace("Then try nwrem's activity effects (as in Tutorial 1):",
                    "Then try the last command above, with nwrem's activity effects (as in Tutorial 1).")
    pr = pr.replace('for example:', 'for example the commands above.')
    pr = re.sub(r'then run$', 'then run the command above.', pr.strip())
    pr = re.sub(r'(\)|,)?\s*then$', lambda m: (m.group(1) or '') + ', then run the commands above.', pr.strip())
    return pr.replace(',,', ',')


def exercises():
    """slug -> dict(title, question, find, do, predict, cmds)"""
    ex = {}
    for line in open(os.path.join(ROOT, 'website', 'try-it-first.md'), encoding='utf8'):
        m = re.match(r'\| \[\*\*(.+?)\*\*\]\(/play/([a-z-]+)/\) \| (.+?) \| (.+?) \|', line)
        if m:
            ex[m.group(2)] = dict(title=m.group(1), question=m.group(3).strip(), find=m.group(4).strip())
    for slug, e in ex.items():
        d = os.path.join(PLAY, 'data' if slug == 'missing-link' else os.path.join(slug, 'data'))
        f = os.path.join(d, ('missing_link' if slug == 'missing-link' else slug) + '.do')
        e['do'] = os.path.basename(f)
        txt = open(f, encoding='utf8').read().split('\n')
        i = next(k for k, l in enumerate(txt) if l.startswith('* Predict first'))
        blk = []
        for l in txt[i:]:
            if l.startswith('*'):
                blk.append(l[1:].strip())
            elif blk:
                break
        cmds, para, cont = [], [], False
        for l in blk:
            if cont:
                cmds.append(('> ', l)); cont = l.endswith('///'); continue
            if re.match(r'^(nw[a-z0-9]+|summarize|list|generate|replace)\b', l) and (',' in l or l.startswith('nwpref') or ' ' in l) \
                    and not l.startswith(('Then', 'nwhierarchy sorts')):
                cmds.append(('. ', l)); cont = l.endswith('///')
            else:
                para.append(l)
        e['cmds'] = cmds
        e['predict'] = _tidy(' '.join(para)).replace('Predict first: ', '').replace(', Will', '. Will').replace(' Change the names above and rerun.', ' Rerun it.').strip()
    return ex


def qr_png(slug, color, outdir):
    os.makedirs(outdir, exist_ok=True)
    fn = os.path.join(outdir, 'qr_%s.png' % slug)
    q = qrcode.QRCode(error_correction=qrcode.constants.ERROR_CORRECT_M, box_size=12, border=4)
    q.add_data('https://nwcommands.org/play/%s/' % slug)
    q.make(fit=True)
    q.make_image(fill_color='#' + color, back_color='white').save(fn)
    return fn


def rgb(h):
    return RGBColor.from_string(h.upper())


def add_text(slide, x, y, w, h, paras, name, size=14, color='1B1F23', bold=False, align=None, font='Calibri',
             anchor=None, italic=False, code_like=False):
    tb = slide.shapes.add_textbox(Inches(x), Inches(y), Inches(w), Inches(h))
    tb.name = name
    tf = tb.text_frame
    tf.word_wrap = True
    tf.margin_left = tf.margin_right = Inches(0.05)
    tf.margin_top = tf.margin_bottom = Inches(0.03)
    if anchor:
        tf.vertical_anchor = anchor
    if isinstance(paras, str):
        paras = [paras]
    for k, p in enumerate(paras):
        para = tf.paragraphs[0] if k == 0 else tf.add_paragraph()
        if align:
            para.alignment = align
        if len(paras) > 1 and not code_like:
            para.space_after = Pt(8)
        runs = p if isinstance(p, list) else [(p, {})]
        for t, o in runs:
            r = para.add_run()
            r.text = t
            r.font.size = Pt(o.get('size', size))
            r.font.bold = o.get('bold', bold)
            r.font.italic = o.get('italic', italic)
            r.font.name = o.get('font', font)
            r.font.color.rgb = rgb(o.get('color', color))
    return tb


def add_card(slide, x, y, w, h, name, fill='bg2', code=False):
    s = slide.shapes.add_shape(MSO_SHAPE.ROUNDED_RECTANGLE, Inches(x), Inches(y), Inches(w), Inches(h))
    s.name = name
    s.adjustments[0] = 0.04
    s.line.fill.background()
    s.shadow.inherit = False
    s.fill.solid()
    from pptx.enum.dml import MSO_THEME_COLOR
    s.fill.fore_color.theme_color = MSO_THEME_COLOR.TEXT_2 if code else MSO_THEME_COLOR.BACKGROUND_2
    return s


def new_slide(prs, title):
    lay = next(l for l in prs.slide_layouts if l.name == 'Content')
    s = prs.slides.add_slide(lay)
    t = next(sh for sh in s.placeholders if 'TITLE' in str(sh.placeholder_format.type))
    t.text = title
    # sldNum copied from an existing slide
    src = prs.slides[1]
    for sh in src.shapes:
        if sh.is_placeholder and 'SLIDE_NUMBER' in str(sh.placeholder_format.type):
            el = copy.deepcopy(sh._element)
            s.shapes._spTree.append(el)
    return s


def qr_card(slide, slug, ex, qrfile, acc, dark):
    add_card(slide, 9.0, 1.7, 3.7, 4.55, 'QR card')
    slide.shapes.add_picture(qrfile, Inches(9.55), Inches(1.9), Inches(2.6), Inches(2.6)).name = 'QR code %s' % slug
    pic = slide.shapes[-1]
    pic._element.nvPicPr.cNvPr.set('descr', 'QR code that opens https://nwcommands.org/play/%s/' % slug)
    add_text(slide, 9.1, 4.55, 3.5, 0.4, 'nwcommands.org/play/%s/' % slug, 'short URL', size=13, color=acc, bold=True,
             align=PP_ALIGN.CENTER)
    add_text(slide, 9.1, 4.95, 3.5, 0.3, 'Scan, or type the address', 'QR caption', size=12, color='45525C',
             align=PP_ALIGN.CENTER)
    add_text(slide, 9.1, 5.4, 3.5, 0.7, [[('Do-file: ', {'bold': True}), (ex['do'], {'font': 'Courier New', 'size': 12})],
                                         'on the exercise page, in the Stata step'], 'do-file', size=12, color='1B1F23',
             align=PP_ALIGN.CENTER)


def slide_a(prs, slug, ex, qrfile, acc, dark):
    s = new_slide(prs, 'In class: %s' % ex['title'])
    add_text(s, 0.6, 1.2, 8.2, 0.4, 'Try it first · in pairs · 5 to 10 minutes · no Stata needed', 'activity line', size=14,
             color=acc, bold=True)
    add_text(s, 0.6, 1.7, 8.2, 0.95, [[('The question. ', {'bold': True, 'color': acc}), (ex['question'], {})]], 'question', size=16)
    steps = [('1  Predict', 'Write down your guess before you touch anything.'),
             ('2  Try', 'Play the exercise in the browser, in pairs.'),
             ('3  See', 'Compare what the exercise shows with your guess.'),
             ('4  Name it', 'Only then does the idea get its name.')]
    for k, (h, t) in enumerate(steps):
        x = 0.6 + k * 2.08
        add_card(s, x, 2.75, 1.96, 1.55, 'step card %d' % (k + 1))
        add_text(s, x + 0.08, 2.82, 1.8, 0.4, h, 'step head', size=15, color=acc, bold=True)
        add_text(s, x + 0.08, 3.22, 1.8, 1.05, t, 'step body', size=13)
    add_text(s, 0.6, 4.5, 8.2, 1.7,
             [[('Discuss with your neighbour. ', {'bold': True, 'color': acc}),
               ('Where did your guess differ from what you saw? What would you tell a classmate who has not played it?', {})],
              [('You will find out: ', {'bold': True, 'color': acc}), (ex['find'], {})]], 'discuss', size=15)
    qr_card(s, slug, ex, qrfile, acc, dark)
    s.notes_slide.notes_text_frame.text = (
        'In class activity, about 8 minutes: 5 minutes in pairs on the exercise page, 3 minutes for the discussion. '
        'Students open nwcommands.org/play/%s/ on a laptop or a phone (the QR code on the slide leads there). No Stata is needed for this step.\n\n'
        'How to run it: ask for the guesses before anyone starts (show of hands or a poll), let the pairs play, then ask who was surprised and why. '
        'Do not explain the idea first; the exercise names it after the reveal.\n\n'
        'Question of the exercise: %s\n'
        'What students find out (from the exercise page): %s\n\n'
        'If time is short, run it as a demonstration on the projector and take the guesses from the room. '
        'The last step of the page shows the same network in Stata, with the do-file %s; use it as homework, '
        'or as a follow-up when Stata is open.' % (slug, ex['question'], ex['find'], ex['do']))


def slide_b(prs, slug, ex, qrfile, acc, dark, which=''):
    s = new_slide(prs, 'In class: %s (in Stata)' % ex['title'])
    add_text(s, 0.6, 1.2, 8.2, 0.4, 'In pairs · 5 to 10 minutes · with Stata', 'activity line', size=14, color=acc, bold=True)
    code = ['. do %s' % ex['do']] + [pre + c for pre, c in ex['cmds'][:5]]
    import math
    nl = sum(math.ceil(len(c) / 74) for c in code)
    h = 0.3 + 0.27 * nl
    add_card(s, 0.6, 1.7, 8.2, h, 'code panel', code=True)
    add_text(s, 0.75, 1.78, 7.9, h - 0.15, code, 'code text', size=12, color='FFFFFF', font='Courier New', code_like=True)
    y = 1.7 + h + 0.2
    add_text(s, 0.6, y, 8.2, 6.2 - y,
             [[('Task. ', {'bold': True, 'color': acc}), ('Predict first and write it down. ' + ex['predict'][0].upper() + ex['predict'][1:], {})],
              [('Look at. ', {'bold': True, 'color': acc}), (ex['find'], {})],
              [('Discuss with your neighbour. ', {'bold': True, 'color': acc}),
               ('Was your prediction right? Which line of the output shows it?', {})]], 'task', size=14)
    qr_card(s, slug, ex, qrfile, acc, dark)
    s.notes_slide.notes_text_frame.text = (
        'In class activity, 5 to 10 minutes, with Stata. Students download the data files and the do-file %s from the Stata step at nwcommands.org/play/%s/ '
        '(the QR code leads there), put them in one folder and run the do-file. Run it yourself before class and keep the log: the numbers they should see are in that log, '
        'and the page shows the same output.\n\n'
        'Facilitation: ask for the written prediction first; then the edit of the data file; then the rerun. Stronger students can try the variation '
        'named in the do-file; others only read the output of the unchanged file.\n\n'
        'Expected observation (from the exercise page): %s\n'
        'The prediction task is the one printed in the do-file: %s' % (ex['do'], slug, ex['find'], ex['predict']))


def move(prs, slide, index):
    lst = prs.slides._sldIdLst
    ids = list(lst)
    el = ids[-1]
    lst.remove(el)
    lst.insert(index, el)


def first_title(prs, i):
    for sh in prs.slides[i].placeholders:
        if 'TITLE' in str(sh.placeholder_format.type):
            return sh.text_frame.text
    return ''


def process(src, dst, qrdir, ex):
    name = os.path.basename(src)[:-5]
    slugs = MAP.get(name)
    if not slugs:
        return None
    prs = Presentation(src)
    pk = pkgs_for(name)
    acc = PKG[pk[0]]['accent']
    dark = mix(acc, '000000', 0.7)
    n0 = len(prs.slides)
    # opening activity after the agenda slide
    a = ex[slugs[0]]
    slide_a(prs, slugs[0], a, qr_png(slugs[0], dark, qrdir), acc, dark)
    move(prs, None, 2)
    # second activity before the first hands-on slide after the opening one, else before the last slide
    pos = None
    for i in range(3, n0 + 1):
        if first_title(prs, i).startswith('Hands-on') and i > 4:
            pos = i
            break
    if pos is None:
        pos = n0
    if len(slugs) > 1:
        b = ex[slugs[1]]
        slide_a(prs, slugs[1], b, qr_png(slugs[1], dark, qrdir), acc, dark)
    else:
        slide_b(prs, slugs[0], a, qr_png(slugs[0], dark, qrdir), acc, dark)
    move(prs, None, pos)
    prs.save(dst)
    return slugs


if __name__ == '__main__':
    src, dst, qrdir = sys.argv[1:4]
    os.makedirs(dst, exist_ok=True)
    ex = exercises()
    for f in sorted(os.listdir(src)):
        if f.endswith('.pptx'):
            r = process(os.path.join(src, f), os.path.join(dst, f), qrdir, ex)
            if r is None:
                import shutil
                shutil.copy(os.path.join(src, f), os.path.join(dst, f))
            print(f, r)
