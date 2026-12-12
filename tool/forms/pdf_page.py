"""A PDF's pages as what is drawn on them (S06-17 AC2), read with
pdfminer.six (pinned in requirements.txt).

Each page is a list of characters and a list of filled shapes, with
positions in points measured from the page's top left, as the form's
layout gives them:

- a character: its text, its font's base name, its size as set (the text
  matrix's scale, 10.98 for Word's 11 pt), where its origin is across the
  page (`x`), where its advance ends (`x1`), and its baseline (`y`);
- a filled shape: its box (`x0`, `top`, `x1`, `bottom`) and its gray
  (0 black, 1 white). Word draws every border, rule and shading as a
  filled rectangle;
- a picture: its box.

The input is untrusted data: pdfminer only parses it; nothing in it is run.
Run with `python3 -I`.
"""

from pdfminer.high_level import extract_pages
from pdfminer.layout import LTChar, LTCurve, LTImage, LTLine, LTRect


def _gray(color):
    if color is None:
        return 0.0
    if isinstance(color, (list, tuple)):
        if not color:
            return 0.0
        if len(color) == 3:  # RGB, as gray (Word's shading is neutral)
            return round(sum(float(c) for c in color) / 3, 3)
        if len(color) == 4:  # CMYK
            c, m, y, k = (float(v) for v in color)
            return round(1 - min(1, (c + m + y) / 3 + k), 3)
        color = color[0]
    return round(float(color), 3)


def _walk(o, height, chars, shapes, pictures, strokes):
    if isinstance(o, LTChar):
        a, b, c, d, e, f = o.matrix
        chars.append(dict(t=o.get_text(), font=o.fontname.split('+')[-1],
                          size=round(abs(a), 3), x=round(e, 3),
                          x1=round(e + o.adv * abs(a) if abs(a) else o.x1,
                                   3),
                          y=round(height - f, 3)))
        return
    if isinstance(o, LTImage):
        pictures.append(dict(x0=round(o.x0, 3), top=round(height - o.y1, 3),
                             x1=round(o.x1, 3),
                             bottom=round(height - o.y0, 3)))
        return
    if isinstance(o, (LTRect, LTCurve, LTLine)):
        box = dict(x0=round(o.x0, 3), top=round(height - o.y1, 3),
                   x1=round(o.x1, 3), bottom=round(height - o.y0, 3))
        if o.fill:
            box['gray'] = _gray(o.non_stroking_color)
            box['points'] = len(getattr(o, 'pts', []) or [])
            shapes.append(box)
        elif o.stroke:
            box['width'] = round(o.linewidth, 3)
            box['gray'] = _gray(o.stroking_color)
            strokes.append(box)
        return
    if hasattr(o, '__iter__'):
        for child in o:
            _walk(child, height, chars, shapes, pictures, strokes)


def read(path):
    """The PDF's pages, in order: each a dict of `chars`, `shapes`,
    `pictures` and `strokes` (stroked paths, which Word's PDF of the form
    has only on its last page)."""
    pages = []
    for page in extract_pages(path, laparams=None):
        chars, shapes, pictures, strokes = [], [], [], []
        for o in page:
            _walk(o, page.height, chars, shapes, pictures, strokes)
        pages.append(dict(width=page.width, height=page.height, chars=chars,
                          shapes=shapes, pictures=pictures, strokes=strokes))
    return pages
