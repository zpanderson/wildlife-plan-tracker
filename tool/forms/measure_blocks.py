"""What each block of the PWD-888 draws (S06-17 AC2, AC3; design 6.4).

- A **measured** block: the PWD-885's same block, read on TPWD's PDF
  (`measure_page`), with the PWD-888's own text and field numbers. Each
  label's text is the PWD-888 Word file's (never the PDF's); where the PDF
  prints something else, the label says so in `pdfText`.
- A **computed** block: the height rule (`word_model`), with the borders
  its table gives, drawn the way the PDF shows Word drawing them.

Each drawn thing is placed from the block's top left: x across the page,
y down from the block's top (a label's and a blank's y is its baseline; a
box's, a rule's and a band's is its top).
"""

import measure_page as mp
import word_model as wm

r2 = mp.r2
NEAR = mp.NEAR


def _font(name):
    return 'Times New Roman' if name and 'Times' in name else 'Arial'


def _word_starts(text, printed):
    """Where TPWD's PDF starts each word of a label (S06-10 AC2: the test
    holds each word of the app's label within 0.75 pt of it): the x of the
    PDF's character that begins each of the label's words, matched by the
    characters that print (the PDF's own spaces inside a word don't
    count)."""
    marks = [ch for ch in printed if ch['t'].strip()]
    out, k = [], 0
    for i, ch in enumerate(text):
        if not ch.strip():
            continue
        if i == 0 or not text[i - 1].strip():
            out.append(r2(marks[k]['x']))
        k += 1
    return out


def measured_room(model, field, height):
    """A blank's `room` (design 6.4 and 6.7, S06-19): the height its
    answer may take before its row grows, by the Word model
    (`word_model.blank_room`), moved by how much taller (or shorter) the
    block is on TPWD's PDF than by the model when it was measured there
    (`height`; None for a computed block and a floating row, which keep
    the model's). Never less than one line of the blank's type."""
    room = wm.blank_room(model, field)
    if height is not None:
        run = field['field']['chp']
        pitch = wm.line_metrics(run['font'], run['size'])[1]
        room = max(pitch, room + height - model['height'])
    return r2(room)


def floating_box(form, k, place):
    """A floating row's area on the page: across, from its position and
    cells; down, from its anchor's top and its offset."""
    rf = wm.row_format(form.doc, form.blocks[k])
    fl = rf['floating']
    base = fl['x'] + (72.0 if fl['horizontal'] == 'column' else 0.0)
    x0 = base + rf['cells'][0]['x0']
    x1 = base + rf['cells'][-1]['x1']
    top = place[k]['top'] + fl['y']
    return x0 - 1.0, x1 + 1.0, top - 1.0, top + form.model(k)['height'] + 1.0


def _without(read, areas):
    """Leaves out what lies inside any of the areas (floating rows)."""
    def out(x0, x1, y0, y1):
        return any(x0 >= a[0] and x1 <= a[1] and y0 >= a[2] and y1 <= a[3]
                   for a in areas)
    return dict(
        chars=[c for c in read['chars']
               if not out(c['x'], c['x'], c['y'] - 1, c['y'])],
        boxes=[b for b in read['boxes']
               if not out(b['x0'], b['x1'], b['top'], b['bottom'])],
        shapes=[s for s in read['shapes']
                if not out(s['x0'], s['x1'], s['top'], s['bottom'])],
        strokes=read['strokes'], pictures=read['pictures'])


def measure_block(f888, k8, f885, k5, pages, place, floats):
    """What the PWD-888's block k8 draws, measured on the PDF where the
    PWD-885's block k5 is. Returns (height, draw items, problems)."""
    p = place[k5]
    page = pages[p['page']]
    problems = []
    if p.get('floating'):
        x0, x1, y0, y1 = floating_box(f885, k5, place)
        read = mp.read_block(page, y0, y1, (x0, x1))
        read['strokes'] = []
    else:
        read = mp.read_block(page, p['top'], p['bottom'])
        here = [a for (pg, kk), a in floats.items() if pg == p['page']]
        read = _without(read, here)
    top = p['top']
    height = p['height']
    m5, m8 = f885.model(k5), f888.model(k8)
    # A floating row's model is laid out at the margin: move it to where
    # the row floats.
    dx, dy = 0.0, 0.0
    if p.get('floating'):
        fl = wm.row_format(f885.doc, f885.blocks[k5])['floating']
        dx = fl['x'] + (72.0 if fl['horizontal'] == 'column' else 0.0) - 72.0
        dy = fl['y']
    draw = []
    used = set()
    # Labels: the PWD-888's text, placed where the PDF has it.
    for l5, l8 in zip(m5['labels'], m8['labels']):
        want_x, want_y = l5['x'] + dx, top + dy + l5['y']
        best = None
        for c in read['chars']:
            if c['t'] != l5['text'][0] or id(c) in used:
                continue
            if abs(c['y'] - want_y) > NEAR or abs(c['x'] - want_x) > NEAR:
                continue
            d = abs(c['y'] - want_y) + abs(c['x'] - want_x)
            if best is None or d < best[0]:
                best = (d, c)
        if best is None:
            problems.append('block %d: label %r not found on the PDF'
                            % (k8 + 1, l8['text']))
            continue
        c = best[1]
        line = sorted((d for d in read['chars']
                       if abs(d['y'] - c['y']) < 0.05
                       and d['x'] >= c['x'] - 0.01 and d['size'] >= 2),
                      key=lambda d: d['x'])
        width = wm.text_width(l8['text'], l8['font'], l8['bold'],
                              l8['italic'], l8['size'])
        printed = []
        for d in line:
            if d['x'] > c['x'] + width - 0.3:
                break
            if abs(d['size'] - c['size']) > 0.05 or d['font'] != c['font']:
                continue
            used.add(id(d))
            printed.append(d)
        item = dict(text=l8['text'], x=r2(c['x']), y=r2(c['y'] - top),
                    font=_font(l8['font']),
                    face=wm.face_name(l8['bold'], l8['italic']),
                    size=l8['size'], hold=l8['hold'])
        # Word's PDF writes a space of its own here and there inside a
        # word ("Majority C ounty:"): spaces don't count.
        pdf_text = ''.join(d['t'] for d in printed).strip()
        if ''.join(pdf_text.split()) != ''.join(l8['text'].split()):
            item['pdfText'] = ' '.join(pdf_text.split())
        else:
            words = _word_starts(l8['text'], printed)
            if len(words) > 1:
                item['words'] = words
        draw.append(item)
    # Fields: boxes and blanks, in the same order in both forms.
    f5 = [f for f in m5['fields'] if 'field' in f]
    f8 = [f for f in m8['fields'] if 'field' in f]
    if len(f5) != len(f8):
        problems.append('block %d: %d fields, the PWD-885 block has %d'
                        % (k8 + 1, len(f8), len(f5)))
    for a, b in zip(f5, f8):
        kind = a['field']['kind']
        if kind != b['field']['kind']:
            problems.append('block %d: field kinds differ' % (k8 + 1))
            continue
        if kind == 'hidden':
            continue
        n = b['field']['index']
        run = b['field']['chp']
        if kind == 'box':
            want_x = a['x'] + dx
            want_b = top + dy + a['y'] + wm.BOX_BOTTOM_BELOW_BASELINE
            best = None
            for bx in read['boxes']:
                d = abs(bx['x0'] - want_x) + abs(bx['bottom'] - want_b)
                if d < 2 * NEAR and (best is None or d < best[0]):
                    best = (d, bx)
            if best is None:
                problems.append('block %d: box %d not found' % (k8 + 1, n))
                continue
            bx = best[1]
            draw.append(dict(box=n, x=r2(bx['x0']), y=r2(bx['top'] - top),
                             width=r2(bx['x1'] - bx['x0']),
                             height=r2(bx['bottom'] - bx['top']),
                             line=wm.BOX_LINE, hold=b['hold']))
            continue
        want_x, want_y = a['x'] + dx, top + dy + a['y']
        best = None
        for c in read['chars']:
            if c['t'].strip() or abs(c['size'] - run['size'] * 0.998) > 0.2:
                continue
            if abs(c['x'] - want_x) > NEAR or abs(c['y'] - want_y) > NEAR:
                continue
            d = abs(c['x'] - want_x) + abs(c['y'] - want_y)
            if best is None or d < best[0]:
                best = (d, c)
        if best is None:
            problems.append('block %d: blank %d not found' % (k8 + 1, n))
            continue
        c = best[1]
        draw.append(dict(blank=n, x=r2(c['x']), y=r2(c['y'] - top),
                         width=r2(b['cellRight'] + dx - c['x']),
                         font=_font(run['font']),
                         face=wm.face_name(run['bold'], run['italic']),
                         size=run['size'], hold=b['hold'],
                         room=measured_room(m8, b, None if p.get('floating')
                                            else height)))
    for pic in read['pictures']:
        draw.append(dict(logo=[r2(pic['x0']), r2(pic['top'] - top),
                               r2(pic['x1'] - pic['x0']),
                               r2(pic['bottom'] - pic['top'])]))
    # Everything the PDF prints in the block is a label's.
    for c in read['chars']:
        if c['t'].strip() and c['size'] >= 2 and id(c) not in used:
            problems.append('block %d: %r at %.2f, %.2f is no label\'s'
                            % (k8 + 1, c['t'], c['x'], c['y']))
    draw += mp.lines_and_bands(read, top, height)
    return height, draw, problems


def computed_block(form, k):
    """What block k draws by the height rule, with its table's borders as
    the PDF shows Word drawing them: the outer border centered on the
    cell edge; the table's top border at the first row's top and its
    bottom border at the last row's bottom; a cell's bottom border at the
    top of the row below it, from 0.36 pt left of the cell's edges, or,
    in a table's last row, at the row's bottom."""
    b = form.blocks[k]
    m = form.model(k)
    height = m['height']
    draw = []
    for lab in m['labels']:
        draw.append(dict(text=lab['text'], x=r2(lab['x']), y=r2(lab['y']),
                         font=_font(lab['font']),
                         face=wm.face_name(lab['bold'], lab['italic']),
                         size=lab['size'], hold=lab['hold']))
    for f in m['fields']:
        if 'picture' in f:
            draw.append(dict(logo=[r2(f['x']), r2(f['y']),
                                   r2(f['picture'][0]),
                                   r2(f['picture'][1])]))
            continue
        kind = f['field']['kind']
        n = f['field']['index']
        run = f['field']['chp']
        if kind == 'box':
            bottom = f['y'] + wm.BOX_BOTTOM_BELOW_BASELINE
            draw.append(dict(box=n, x=r2(f['x']),
                             y=r2(bottom - wm.BOX_HEIGHT),
                             width=r2(f['end'] - f['x']),
                             height=wm.BOX_HEIGHT, line=wm.BOX_LINE,
                             hold=f['hold']))
        elif kind == 'blank':
            draw.append(dict(blank=n, x=r2(f['x']), y=r2(f['y']),
                             width=r2(f['cellRight'] - f['x']),
                             font=_font(run['font']),
                             face=wm.face_name(run['bold'], run['italic']),
                             size=run['size'], hold=f['hold'],
                             room=measured_room(m, f, None)))
    if b['kind'] != 'row':
        return height, draw
    rf = m['format']
    first, last = wm.table_position(form.blocks, k)
    tb = rf['tableBorders']
    cells = rf['cells']

    def drawn(w):
        return round((w // wm.GRID) * wm.GRID, 2)
    left = drawn(tb[1]) if tb[1] else 0.0
    right = drawn(tb[3]) if tb[3] else 0.0
    x_left = 72 + cells[0]['x0'] - left / 2
    x_right = 72 + cells[-1]['x1'] - right / 2
    if left:
        draw.append(dict(side=r2(x_left), thickness=left, gray=0.0))
    if right:
        draw.append(dict(side=r2(x_right), thickness=right, gray=0.0))
    end = x_right + right
    if first and tb[0]:
        draw.append(dict(rule=[r2(x_left), r2(end)], y=0.0,
                         thickness=drawn(tb[0]), gray=0.0, hold='top'))
    if not first:
        prev = wm.row_format(form.doc, form.blocks[k - 1])
        for c in prev['cells']:
            w = c['borders'].get('bottom')
            if w:
                draw.append(dict(rule=[r2(72 + c['x0'] - 0.36),
                                       r2(72 + c['x1'] - 0.36)],
                                 y=0.0, thickness=drawn(w), gray=0.0,
                                 hold='top'))
    if last:
        if tb[2]:
            t = drawn(tb[2])
            draw.append(dict(rule=[r2(x_left), r2(end)], y=r2(height - t),
                             thickness=t, gray=0.0, hold='bottom'))
        else:
            for c in cells:
                w = c['borders'].get('bottom')
                if w:
                    t = drawn(w)
                    draw.append(dict(rule=[r2(72 + c['x0'] - 0.72),
                                           r2(72 + c['x1'])],
                                     y=r2(height - t), thickness=t, gray=0.0,
                                     hold='bottom'))
    return height, draw
