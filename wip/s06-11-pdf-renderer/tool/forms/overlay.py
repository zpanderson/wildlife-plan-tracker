"""Lay each page of the app's blank PWD-888 over the reference page, in two
colors (S06-11 AC8; design 6.7, "how a test proves it", step 3).

The app's PDF is rasterized with poppler's `pdftoppm`; the reference page
is drawn from the reference table (`app/test/support/forms/
pwd_888_reference.json`): every label, rule, side border, band, box and
the logo at the table's place, in the app's own bundled fonts (so only
places differ, not letter shapes). A label of a measured block is drawn
word by word from where TPWD's PDF starts each word (the table's `words`);
the letters of a word, and a label with no `words`, by the font's widths,
with no kerning, as the app sets them.

In each picture: **red** is ink only in the app's PDF, **blue** ink only
on the reference page, and **black** ink on both. A page that matches is
black; half a point is one pixel at the default 144 dpi. The counts
printed are of pixels darker than half gray, and of those whose two
inks differ by more than half: the strongly red and blue ones. Counting pixels
is not a test (design 6.7): the pictures are for the eye, the owner's and
QA's.

Usage, from the repository root, with a new, empty folder outside the
repository for the pictures:

    python3 -I tool/forms/overlay.py <folder>/pwd888-blank.pdf <out folder> \\
        [--dpi 144]

Writes `<out folder>/overlay-page-<n>.png` for each page (and pdftoppm's
`app-<n>.png`). Needs `pdftoppm` and Pillow (`python3 -I -c "import PIL"`);
the scripts are run by hand, never in CI (O65).
"""

import json
import os
import subprocess
import sys

from PIL import Image, ImageChops, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
sys.dont_write_bytecode = True  # nothing is written beside the scripts
sys.path.insert(0, HERE)

import form_fonts  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(HERE))
REFERENCE = os.path.join(ROOT, 'app', 'test', 'support', 'forms',
                         'pwd_888_reference.json')
FORM = os.path.join(ROOT, 'app', 'assets', 'forms', 'pwd_888.json')


# Both pages are drawn this many times larger and then reduced the same
# way, so their edges are smoothed alike: a 0.24 pt rule is the same light
# gray on both, and a color in the picture is a difference of place.
SUPERSAMPLE = 4


def rasterize(pdf, out, dpi):
    """The app's pages as grayscale pictures, in page order: rasterized
    SUPERSAMPLE times larger by pdftoppm, then reduced."""
    prefix = os.path.join(out, 'app')
    subprocess.run(['pdftoppm', '-r', str(dpi * SUPERSAMPLE), '-gray',
                    '-png', pdf, prefix], check=True)
    names = sorted((n for n in os.listdir(out)
                    if n.startswith('app-') and n.endswith('.png')),
                   key=lambda n: int(n[4:-4]))
    pages = []
    for n in names:
        big = Image.open(os.path.join(out, n)).convert('L')
        pages.append(big.resize((big.width // SUPERSAMPLE,
                                 big.height // SUPERSAMPLE), Image.BOX))
    return pages


class Reference:
    """Draws the table's pages."""

    def __init__(self, dpi):
        self.scale = dpi / 72.0 * SUPERSAMPLE
        self.fonts = {}
        with open(FORM, encoding='utf-8') as f:
            logo = json.load(f).get('logo')
        self.logo = None
        if logo:
            self.logo = Image.open(os.path.join(ROOT, 'app', logo['asset']))

    def _font(self, item):
        key = (item['font'], item['face'], item['size'])
        if key not in self.fonts:
            self.fonts[key] = ImageFont.truetype(
                form_fonts.path_for(item['font'], item['face']),
                size=item['size'] * self.scale)
        return self.fonts[key]

    def _rect(self, draw, x0, y0, x1, y1, gray):
        # Whole pixels of the larger page, at least one.
        s = self.scale
        px0, py0 = round(x0 * s), round(y0 * s)
        px1 = max(px0, round(x1 * s) - 1)
        py1 = max(py0, round(y1 * s) - 1)
        draw.rectangle([px0, py0, px1, py1], fill=int(round(gray * 255)))

    def _text(self, draw, item, x):
        """Each letter at its place by the font's widths, from `x`, or each
        word from TPWD's starts when the table gives them."""
        metrics = form_fonts.font(item['font'], item['face'])
        text, size, s = item['text'], item['size'], self.scale
        starts = {}
        words = text.split()
        if item.get('words') and len(item['words']) == len(words):
            at = 0
            for word, start in zip(words, item['words']):
                at = text.index(word, at)
                starts[at] = start
                at += len(word)
        font = self._font(item)
        pen = x
        for i, ch in enumerate(text):
            if i in starts:
                pen = starts[i]
            if not ch.isspace():
                draw.text((pen * s, item['y'] * s), ch, font=font, fill=0,
                          anchor='ls')
            pen += metrics.width(ch, size)

    def page(self, page, size):
        big = (size[0] * SUPERSAMPLE, size[1] * SUPERSAMPLE)
        return self._draw(page, big).resize(size, Image.BOX)

    def _draw(self, page, size):
        img = Image.new('L', size, 255)
        draw = ImageDraw.Draw(img)
        items = page['items']
        # Bands first, as the app paints them under what they shade.
        for item in sorted(items, key=lambda i: 'band' not in i):
            if 'band' in item:
                self._rect(draw, item['band'][0], item['y'][0],
                           item['band'][1], item['y'][1], item['gray'])
            elif 'rule' in item:
                self._rect(draw, item['rule'][0], item['y'],
                           item['rule'][1], item['y'] + item['thickness'],
                           item['gray'])
            elif 'side' in item or 'vrule' in item:
                x = item.get('side', item.get('vrule'))
                self._rect(draw, x, item['y'][0], x + item['thickness'],
                           item['y'][1], item['gray'])
            elif 'box' in item:
                x, y, w, h, l = (item['x'], item['y'], item['width'],
                                 item['height'], item['line'])
                self._rect(draw, x, y, x + w, y + l, 0)
                self._rect(draw, x, y + h - l, x + w, y + h, 0)
                self._rect(draw, x, y, x + l, y + h, 0)
                self._rect(draw, x + w - l, y, x + w, y + h, 0)
            elif 'logo' in item and self.logo is not None:
                x, y, w, h = item['logo']
                s = self.scale
                pic = self.logo.convert('L').resize(
                    (max(1, round(w * s)), max(1, round(h * s))))
                img.paste(pic, (round(x * s), round(y * s)))
            elif 'text' in item:
                if item.get('pageNumber'):
                    width = form_fonts.font(item['font'], item['face']).width(
                        item['text'], item['size'])
                    self._text(draw, item, item['center'] - width / 2)
                else:
                    self._text(draw, item, item['x'])
        return img


def main(argv):
    args = argv[1:]
    dpi = 144
    if '--dpi' in args:
        i = args.index('--dpi')
        dpi = int(args[i + 1])
        args = args[:i] + args[i + 2:]
    if len(args) != 2:
        print(__doc__)
        return 64
    pdf, out = args
    if os.path.exists(out) and os.listdir(out):
        print('%s is not empty' % out)
        return 64
    os.makedirs(out, exist_ok=True)
    with open(REFERENCE, encoding='utf-8') as f:
        reference = json.load(f)
    app = rasterize(pdf, out, dpi)
    ref = Reference(dpi)
    pages = reference['pages']
    if len(app) != len(pages):
        print('The PDF has %d pages; the table has %d' % (len(app),
                                                          len(pages)))
    for n, (mine, page) in enumerate(zip(app, pages), 1):
        theirs = ref.page(page, mine.size)
        both = ImageChops.darker(mine, theirs)
        # Red where only the app inks, blue where only the reference does.
        picture = Image.merge('RGB', (theirs, both, mine))
        path = os.path.join(out, 'overlay-page-%d.png' % n)
        picture.save(path)
        a, b = mine.tobytes(), theirs.tobytes()
        inked = sum(1 for p in both.tobytes() if p < 128)
        only_app = sum(1 for p, q in zip(a, b) if q - p >= 128)
        only_ref = sum(1 for p, q in zip(a, b) if p - q >= 128)
        print('%s: %d inked pixels; %d strongly red (the app\'s only), %d '
              'strongly blue (the reference\'s only)'
              % (path, inked, only_app, only_ref))
    print('red: only the app\'s PDF; blue: only the reference page; black: '
          'both')
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv))
