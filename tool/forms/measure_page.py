"""The PWD-888's page, measured from TPWD's PDF of the PWD-885 (S06-17 AC2,
AC3; design 5.7 and 6.4).

The steps:

1. **Which blocks the two forms share.** Each block of each Word file gets
   a signature: for a row, its cells (edges, padding where the cell prints
   something, vertical alignment, borders, merging), its table's borders,
   whether it floats, its minimum height and rule, whether it can split,
   and whether it is its table's first or last row; for every paragraph
   in it, its format (alignment, indents, spacing, tabs, keep flags) and
   what it prints (each character with its font, size, bold and italic,
   each tab, each field as its kind, type and length). Revision ids are
   left out. A PWD-888 block whose signature equals a PWD-885 block's, in
   order, is `measured`; every other block is `computed`.
2. **Where each PWD-885 block is on TPWD's PDF.** The Word file's printed
   characters are matched to the PDF's, in order. A row of a table with a
   side border takes its top and bottom from the border's segments, which
   Word draws one row at a time. Any other block is placed by its
   characters' baselines (or, for an empty paragraph, its mark, which the
   PDF prints as a space) less where the height rule puts them in the
   block. A block ends where the next one on its page starts.
3. **What each measured block draws,** read from the PDF inside the
   block: each label (its text from the PWD-888's Word file, where it
   starts and its baseline from the PDF), each blank (where its answer
   starts: its first en space), each box (its four edges), the rules and
   side borders, the shaded bands, the drawn lines and the logo.

`computed` blocks are laid out by the height rule (`word_model`), which
this module also checks against every measured block.
"""

import collections
import difflib
import statistics

import form_structure
import word_model as wm

REVISION_IDS = {0x6467, 0x646B, 0x6649}
TABLE_SPRMS_BY_GEOMETRY = {0xD632, 0xD634, 0x9602, 0xD608, 0x9407, 0x3403,
                           0x3466}
NEAR = 3.0  # how far (pt) a predicted position may be from the PDF's


def r2(v):
    return round(v + 0.0, 2)


class Form:
    """One Word file, read for measuring."""

    def __init__(self, doc):
        self.doc = doc
        self.fields, self.blocks = form_structure.form_fields(doc)
        self.by_begin = {f['field']['begin']: f for f in self.fields}
        self.tab = wm.default_tab(doc)
        self._model = {}
        self._pieces = {}

    def model(self, k):
        if k not in self._model:
            b = self.blocks[k]
            if b['kind'] == 'row':
                self._model[k] = wm.layout_row(self.doc, self.blocks, k,
                                               self.by_begin, self.tab)
            else:
                self._model[k] = wm.layout_paragraph_block(
                    self.doc, b, self.by_begin, self.tab)
        return self._model[k]

    def pieces(self, para):
        key = para['start']
        if key not in self._pieces:
            self._pieces[key] = wm.pieces(self.doc, para, self.by_begin)
        return self._pieces[key]

    def block_fields(self, k):
        """The block's form fields in document order."""
        return [f for f in self.fields if f['block'] == k]

    def signature(self, k):
        b = self.blocks[k]
        paras = []
        for p in b['paragraphs']:
            fmt = wm.para_format(self.doc, p)
            printed = []
            for piece in self.pieces(p):
                if piece[0] == 'text':
                    printed.append(('t', piece[1], piece[2][:4]))
                elif piece[0] == 'field':
                    f = piece[1]
                    printed.append(('f', f['kind'], wm.field_run(
                        self.doc, f)[:4], wm.field_result_chars(f)))
                elif piece[0] in ('tab', 'break'):
                    printed.append((piece[0],))
                elif piece[0] == 'mark':
                    printed.append(('m', piece[1][:4]))
            paras.append((tuple(sorted((k2, repr(v)) for k2, v in
                                       fmt.items())), tuple(printed)))
        if b['kind'] != 'row':
            return repr(('para', paras, self._shapes_in(b)))
        rf = wm.row_format(self.doc, b)
        first, last = wm.table_position(self.blocks, k)
        cells = []
        for ci, c in enumerate(rf['cells']):
            prints = any(piece[0] in ('text', 'field')
                         for p in (b['cells'][ci] if ci < len(b['cells'])
                                   else [])
                         for piece in self.pieces(p))
            cells.append((c['x0'], c['x1'], c['vAlign'],
                          tuple(sorted(c['borders'].items())), c['vMerge'],
                          tuple(c['pad']) if prints else None))
        other = tuple((op, a.hex()) for op, a in b['mark']['sprms']
                      if op not in REVISION_IDS
                      and op not in TABLE_SPRMS_BY_GEOMETRY)
        return repr(('row', cells, rf['tableBorders'], rf['floating'],
                     rf['minHeight'], rf['heightRule'], rf['cantSplit'],
                     first, last, other, paras))

    def _shapes_in(self, b):
        return b['text'].count('\x08')


def shared_blocks(f888, f885):
    """PWD-888 block index -> PWD-885 block index, for blocks the two Word
    files share (equal signatures, in order)."""
    s8 = [f888.signature(k) for k in range(len(f888.blocks))]
    s5 = [f885.signature(k) for k in range(len(f885.blocks))]
    sm = difflib.SequenceMatcher(None, s8, s5, autojunk=False)
    out = {}
    for m in sm.get_matching_blocks():
        for i in range(m.size):
            out[m.a + i] = m.b + i
    return out


# ---------------------------------------------------------------------------
# Where the PWD-885's blocks are on TPWD's PDF


def _mapped_chars(form, pages):
    """For each block, its printed (non-space) characters matched to the
    PDF's, in order: block -> [(cp, page index, char)]."""
    wchars = []
    for k, b in enumerate(form.blocks):
        for p in b['paragraphs']:
            for piece in form.pieces(p):
                if piece[0] == 'text' and not piece[1].isspace():
                    wchars.append((piece[1], k, piece[3]))
    pchars = []
    for pi, page in enumerate(pages):
        for c in page['chars']:
            if c['t'].strip() and c['size'] >= 2 and c['y'] < 725:
                pchars.append((c['t'], pi, c))
    sm = difflib.SequenceMatcher(None, ''.join(w[0] for w in wchars),
                                 ''.join(p[0] for p in pchars),
                                 autojunk=False)
    out = collections.defaultdict(list)
    for m in sm.get_matching_blocks():
        if m.size < 3:
            continue
        for i in range(m.size):
            w, p = wchars[m.a + i], pchars[m.b + i]
            out[w[1]].append((w[2], p[1], p[2]))
    return out


def _side_tiles(page):
    """Dark, thin, upright pieces: side borders, drawn row by row."""
    out = collections.defaultdict(list)
    for s in page['shapes']:
        w, h = s['x1'] - s['x0'], s['bottom'] - s['top']
        if s['gray'] < 0.5 and w <= 3.5 and h >= 0.05:
            out[round(s['x0'], 1)].append((s['top'], s['bottom']))
    for x in out:
        tiles = []
        for t, b in sorted(out[x]):
            if tiles and t < tiles[-1][1] - 0.01:
                if b > tiles[-1][1]:
                    tiles[-1] = (tiles[-1][0], b)
                continue
            tiles.append((t, b))
        out[x] = tiles
    return out


def _boundaries(tiles):
    """Every place a side border's segments meet or end."""
    out = set()
    for t, b in tiles:
        out.add(round(t, 2))
        out.add(round(b, 2))
    return sorted(out)


def _near(values, v, tol):
    best = None
    for u in values:
        if abs(u - v) <= tol and (best is None or abs(u - v) < abs(best - v)):
            best = u
    return best


def place_blocks(form, pages):
    """Each block's page (0-based), top and bottom on the PDF, with how its
    top was found:

    - `characters`: its printed characters, matched to the PDF's, less
      where the height rule puts them in the block (the median over the
      characters);
    - `side border`: a row whose table has a side border, snapped to where
      the border's segments meet;
    - `mark`: an empty paragraph or row, by its mark, which the PDF prints
      as a space;
    - `flow`: after the block before it, by the height rule.

    A block ends where the next block on its page starts; the last block
    on a page ends where its side border ends, or by the height rule.
    Blocks with no characters between two pages go where the height rule
    fits the next page's first anchored block best."""
    mapped = _mapped_chars(form, pages)
    tiles = [_side_tiles(p) for p in pages]
    n = len(form.blocks)
    model_h = [form.model(k)['height'] for k in range(n)]

    def floating(k):
        b = form.blocks[k]
        return b['kind'] == 'row' and \
            wm.row_format(form.doc, b)['floating'] is not None

    def bounds_for(k, pg):
        b = form.blocks[k]
        if b['kind'] != 'row':
            return None
        rf = wm.row_format(form.doc, b)
        if rf['floating'] or not rf['tableBorders'][1]:
            return None
        sx = 72 + rf['cells'][0]['x0'] - 1.11
        cols = [x for x in tiles[pg] if abs(x - sx) < 0.7]
        if not cols:
            return None
        return _boundaries(tiles[pg][cols[0]])

    def char_anchor(k):
        m = form.model(k)
        offs = collections.defaultdict(list)
        for cp, pi, c in mapped.get(k, []):
            pos = m['positions'].get(cp)
            if pos is None or abs(c['x'] - pos[0]) > NEAR:
                continue
            offs[pi].append(c['y'] - pos[1])
        if not offs:
            return None
        pi = max(offs, key=lambda q: len(offs[q]))
        if len(offs[pi]) < 2:
            return None
        return pi, statistics.median(offs[pi])

    def mark_anchor(k, pg, expect):
        m = form.model(k)
        best = None
        for cp, (x, base, line) in m['positions'].items():
            piece = next((q for q in line['items'] if q[1][-1] == cp), None)
            if piece is None or piece[1][0] != 'mark':
                continue
            size = piece[1][1][1]
            for c in pages[pg]['chars']:
                if abs(c['x'] - x) > 1.5 or abs(c['size'] - size * 0.998) \
                        > 0.2:
                    continue
                y = c['y'] - base
                if abs(y - expect) > 2.0:
                    continue
                if best is None or abs(y - expect) < abs(best - expect):
                    best = y
        return best

    def snap_side(k, pg, top, tol):
        bounds = bounds_for(k, pg)
        if not bounds:
            return None
        return _near(bounds, top, tol)

    place = [None] * n
    # 0. Rows of tables with a side border: where the border's segments
    # meet, chosen so each row holds its characters and its height is
    # nearest the height rule's (dynamic programming over each run of
    # segments).
    char_page = {}
    for k in range(n):
        counts = collections.Counter(pi for _, pi, _ in mapped.get(k, []))
        if counts:
            char_page[k] = counts.most_common(1)[0][0]

    def column(k):
        b = form.blocks[k]
        if b['kind'] != 'row':
            return None
        rf = wm.row_format(form.doc, b)
        if rf['floating'] or not rf['tableBorders'][1]:
            return None
        return 72 + rf['cells'][0]['x0'] - 1.11

    def outside(k, pg, top, bottom):
        bad = 0
        for _, pi, c in mapped.get(k, []):
            if pi != pg:
                bad += 1
            elif c['y'] - 0.6 * c['size'] < top - 0.5 or c['y'] > bottom + 0.5:
                bad += 1
        return bad

    for pg, page_tiles in enumerate(tiles):
        for x, tl in page_tiles.items():
            runs, cur = [], []
            for t0, t1 in tl:
                if cur and t0 > cur[-1][1] + 1.0:  # a double border's gap
                    runs.append(cur)
                    cur = []
                cur.append((t0, t1))
            if cur:
                runs.append(cur)
            for run in runs:
                y0, y1 = run[0][0], run[-1][1]
                if y1 - y0 < 3:
                    continue
                req = [k for k in range(n)
                       if column(k) is not None and abs(column(k) - x) < 0.7
                       and char_page.get(k) == pg and place[k] is None
                       and outside(k, pg, y0, y1) == 0]
                if not req:
                    continue
                a, b = min(req), max(req)
                if any(column(k) is None or abs(column(k) - x) >= 0.7
                       for k in range(a, b + 1)):
                    continue
                before, after = [], []
                k = a - 1
                while k >= 0 and len(before) < 6 and place[k] is None and \
                        column(k) is not None and abs(column(k) - x) < 0.7 \
                        and k not in char_page:
                    before.append(k)
                    k -= 1
                k = b + 1
                while k < n and len(after) < 6 and place[k] is None and \
                        column(k) is not None and abs(column(k) - x) < 0.7 \
                        and k not in char_page:
                    after.append(k)
                    k += 1
                seq = before[::-1] + list(range(a, b + 1)) + after
                p0, p1 = len(before), len(before) + b - a
                bounds = _boundaries(run)
                q = len(bounds) - 1
                # Where a thin piece (a horizontal border's height) ends
                # is not a row's end: the border belongs to the row below
                # it (Word adds a row's top border to its height, 5.7).
                thin_end = {round(t1, 2) for t0, t1 in run
                            if t1 - t0 <= 3.1 and t1 < y1 - 0.01}
                inf = float('inf')
                cost = [[inf] * (q + 1) for _ in seq]
                back = [[None] * (q + 1) for _ in seq]

                def row_cost(j, i0, i1):
                    k = seq[j]
                    return abs(bounds[i1] - bounds[i0] - model_h[k]) + \
                        50 * outside(k, pg, bounds[i0], bounds[i1]) + \
                        (0.5 if round(bounds[i1], 2) in thin_end else 0.0)
                for j in range(len(seq)):
                    for i in range(1, q + 1):
                        if j <= p0:
                            c = row_cost(j, 0, i)
                            if c < cost[j][i]:
                                cost[j][i], back[j][i] = c, (None, 0)
                        if j > 0:
                            for i0 in range(1, i):
                                if cost[j - 1][i0] == inf:
                                    continue
                                c = cost[j - 1][i0] + row_cost(j, i0, i)
                                if c < cost[j][i]:
                                    cost[j][i], back[j][i] = c, (j - 1, i0)
                ends = [(cost[j][q], j) for j in range(p1, len(seq))
                        if cost[j][q] < inf]
                if not ends:
                    continue
                j = min(ends)[1]
                i = q
                while j is not None:
                    pj, i0 = back[j][i]
                    place[seq[j]] = dict(page=pg, top=bounds[i0],
                                         bottom=bounds[i],
                                         how='side border')
                    j, i = pj, i0

    # 1. Other blocks placed by their characters, in page order.
    last_page = 0
    for k in range(n):
        if place[k] is not None:
            last_page = max(last_page, place[k]['page'])
            continue
        if floating(k):
            continue
        a = char_anchor(k)
        if a is None or a[0] < last_page:
            continue
        pg, top = a
        if form.blocks[k]['kind'] != 'row':
            before_space = form.model(k)['format']['before']
            if top < 72.0 - 0.3 and abs(top + before_space - 72.0) < 0.3:
                # At the top of a page Word drops a paragraph's space
                # before it.
                top = 72.0 - before_space
        place[k] = dict(page=pg, top=top, how='characters')
        last_page = pg
    # 2. The blocks between them.
    anchored = [k for k in range(n) if place[k]]
    spans = []
    prev = None
    for k in anchored + [None]:
        lo = 0 if prev is None else prev + 1
        hi = n if k is None else k
        run = [j for j in range(lo, hi) if not floating(j)]
        if run:
            spans.append((prev, run, k))
        prev = k

    def fill(run, pg, cursor):
        for j in run:
            top, how = cursor, 'flow'
            s = snap_side(j, pg, cursor, 1.0)
            if s is not None:
                top, how = s, 'side border'
            else:
                mk = mark_anchor(j, pg, cursor)
                if mk is not None:
                    top, how = mk, 'mark'
            place[j] = dict(page=pg, top=top, how=how)
            cursor = top + model_h[j]

    for before, run, after in spans:
        if before is None:
            start_page, start = 0, 72.0
        else:
            start_page = place[before]['page']
            start = place[before].get(
                'bottom', place[before]['top'] + model_h[before])
        if after is None or place[after]['page'] == start_page:
            fill(run, start_page, start)
            continue
        end_page, end = place[after]['page'], place[after]['top']
        forced = [i for i, j in enumerate(run)
                  if '\x0c' in form.blocks[j]['text']]
        best = None
        for split in range(len(run) + 1):
            if forced and split > forced[0]:
                break
            head = sum(model_h[j] for j in run[:split])
            tail = sum(model_h[j] for j in run[split:])
            if '\x0c' in form.blocks[after]['text'] and split < len(run):
                cost = 99.0
            else:
                cost = abs(72.0 + tail - end) if end_page == start_page + 1 \
                    else 0.0
            if start + head > 720.5:
                cost += 50.0
            if best is None or cost < best[0] - 0.01:
                best = (cost, split)
        split = best[1]
        fill(run[:split], start_page, start)
        fill(run[split:], end_page, 72.0)
    # The first block on a page starts at the text area's top.
    seen_pages = set()
    for k in range(n):
        if place[k] is None or place[k]['page'] in seen_pages:
            continue
        seen_pages.add(place[k]['page'])
        if abs(place[k]['top'] - 72.0) < 0.3:
            place[k]['top'] = 72.0
    # 3. Bottoms.
    for k in range(n):
        p = place[k]
        if p is None:
            continue
        nxt = next((j for j in range(k + 1, n) if place[j]), None)
        bottom = p.get('bottom')
        if bottom is not None:
            pass
        elif nxt is not None and place[nxt]['page'] == p['page']:
            bottom = place[nxt]['top']
        else:
            bounds = bounds_for(k, p['page'])
            if bounds:
                bottom = _near(bounds, p['top'] + model_h[k], NEAR)
            if bottom is None:
                bottom = p['top'] + model_h[k]
        p['top'] = r2(p['top'])
        p['bottom'] = r2(bottom)
        p['height'] = r2(bottom - p['top'])
        p['ruleHeight'] = r2(model_h[k])
    # 4. A floating row sits on the block after it.
    for k in range(n):
        if place[k] is None and floating(k):
            nxt = next(j for j in range(k + 1, n) if not floating(j))
            place[k] = dict(floating=True, page=place[nxt]['page'],
                            top=place[nxt]['top'], bottom=place[nxt]['top'],
                            height=0.0, ruleHeight=0.0, anchor=nxt,
                            how='floating')
    return place


# ---------------------------------------------------------------------------
# What a block draws, read from the PDF


def _boxes(shapes):
    """Check boxes: a 9.84 pt wide top and bottom edge of 0.48 pt, about
    10 pt apart, with what lies inside their outline."""
    # A box's edge may be drawn in pieces (corner, middle, corner): join
    # the 0.48 pt pieces that touch first.
    edges = _merge_rules([s for s in shapes
                          if abs(s['bottom'] - s['top'] - 0.48) < 0.03
                          and s['gray'] < 0.5])
    tops = [s for s in edges if abs(s['x1'] - s['x0'] - 9.84) < 0.1]
    out, used = [], set()
    for t in sorted(tops, key=lambda s: (s['top'], s['x0'])):
        if id(t) in used:
            continue
        for u in tops:
            if u is t or id(u) in used:
                continue
            if abs(u['x0'] - t['x0']) < 0.02 and 9.0 < u['top'] - t['top'] \
                    < 11.0:
                used.add(id(t))
                used.add(id(u))
                out.append(dict(x0=t['x0'], top=t['top'], x1=t['x1'],
                                bottom=u['bottom']))
                break
    inside = []
    for s in shapes:
        for bx in out:
            if s['x0'] >= bx['x0'] - 0.01 and s['x1'] <= bx['x1'] + 0.01 and \
                    s['top'] >= bx['top'] - 0.01 and \
                    s['bottom'] <= bx['bottom'] + 0.01:
                inside.append(id(s))
                break
    return out, set(inside)


def read_block(page, top, bottom, xrange=None):
    """What the PDF draws from `top` to `bottom` (and, for a floating row,
    inside `xrange`): characters, boxes, rules, side borders, bands, drawn
    lines and pictures, each with y measured from `top`."""
    def inside_x(x0, x1):
        if xrange is None:
            return True
        return x0 >= xrange[0] - 1 and x1 <= xrange[1] + 1

    chars = [c for c in page['chars']
             if top - 0.01 <= c['y'] - 0.3 * c['size'] < bottom - 0.01
             and inside_x(c['x'], c['x'])]
    shapes = [s for s in page['shapes']
              if top - 0.01 <= (s['top'] + s['bottom']) / 2 < bottom - 0.01
              and inside_x(s['x0'], s['x1'])]
    boxes, in_boxes = _boxes(shapes)
    rest = [s for s in shapes if id(s) not in in_boxes]
    strokes = [s for s in page['strokes']
               if top <= (s['top'] + s['bottom']) / 2 < bottom
               and inside_x(s['x0'], s['x1'])]
    pictures = [p for p in page['pictures']
                if top - 0.01 <= p['top'] < bottom and
                inside_x(p['x0'], p['x1'])]
    return dict(chars=chars, boxes=boxes, shapes=rest, strokes=strokes,
                pictures=pictures)


def _merge_rules(pieces):
    out = []
    for s in sorted(pieces, key=lambda s: (round(s['top'], 2),
                                           round(s['bottom'] - s['top'], 2),
                                           s['gray'], s['x0'])):
        if out and abs(out[-1]['top'] - s['top']) < 0.01 and \
                abs(out[-1]['bottom'] - s['bottom']) < 0.01 and \
                out[-1]['gray'] == s['gray'] and \
                s['x0'] <= out[-1]['x1'] + 0.01:
            out[-1]['x1'] = max(out[-1]['x1'], s['x1'])
            continue
        out.append(dict(s))
    return out


def lines_and_bands(read, top, height):
    """Rules, side borders, upright rules and shaded bands of a block, each
    as the layout draws it (design 6.4), y from the block's top."""
    out = []
    dark = [s for s in read['shapes'] if s['gray'] < 0.5]
    gray = [s for s in read['shapes'] if 0.5 <= s['gray'] < 0.999]
    upright = collections.defaultdict(list)
    flat = []
    for s in dark:
        w, h = s['x1'] - s['x0'], s['bottom'] - s['top']
        if h > w or (w <= 3.5 and h >= w * 0.9):
            upright[(round(s['x0'], 2), round(w, 2))].append(s)
        else:
            flat.append(s)
    for (x0, w), segs in sorted(upright.items()):
        segs.sort(key=lambda s: s['top'])
        y0, y1 = segs[0]['top'], segs[0]['bottom']
        runs = []
        for s in segs[1:]:
            if s['top'] <= y1 + 0.01:
                y1 = max(y1, s['bottom'])
            else:
                runs.append((y0, y1))
                y0, y1 = s['top'], s['bottom']
        runs.append((y0, y1))
        for a, b in runs:
            if a <= top + 0.02 and b >= top + height - 0.02:
                out.append(dict(side=r2(x0), thickness=r2(w), gray=0.0))
            else:
                out.append(dict(vrule=r2(x0), y=[r2(a - top), r2(b - top)],
                                thickness=r2(w), gray=0.0,
                                hold=_upright_hold(a - top, b - top,
                                                   height)))
    for s in _merge_rules(flat):
        out.append(dict(rule=[r2(s['x0']), r2(s['x1'])], y=r2(s['top'] - top),
                        thickness=r2(s['bottom'] - s['top']),
                        gray=r2(s['gray']),
                        hold=_hold_at(s['top'] - top, s['bottom'] - top,
                                      height)))
    for s in read['strokes']:
        w = s['width']
        y = (s['top'] + s['bottom']) / 2
        out.append(dict(rule=[r2(s['x0']), r2(s['x1'])], y=r2(y - w / 2 - top),
                        thickness=r2(w), gray=r2(s['gray']), stroke=True,
                        hold='top'))
    seen = set()
    for s in sorted(gray, key=lambda s: (s['top'], s['x0'])):
        key = (round(s['x0'], 2), round(s['top'], 2), round(s['x1'], 2),
               round(s['bottom'], 2), s['gray'])
        if key in seen:
            continue
        seen.add(key)
        a, b = s['top'] - top, s['bottom'] - top
        hold = 'stretch' if a <= 0.1 + 2.3 and b >= height - 0.1 else \
            _hold_at(a, b, height)
        out.append(dict(band=[r2(s['x0']), r2(s['x1'])], y=[r2(a), r2(b)],
                        gray=r2(s['gray']), hold=hold))
    return out


def _hold_at(a, b, height):
    return 'top' if (a + b) / 2 <= height / 2 else 'bottom'


def _upright_hold(a, b, height):
    """An upright rule's hold (design 6.4, S06-19): `stretch` when its top
    end is in the block's top half and its bottom end in the bottom half,
    so that when the row grows its ends keep their distances from the
    block's top and bottom and the form's border doesn't open; otherwise
    `top` or `bottom` by where its middle is."""
    if a < height / 2 < b:
        return 'stretch'
    return _hold_at(a, b, height)
