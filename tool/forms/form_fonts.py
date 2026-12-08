"""The app's bundled fonts, read from their own tables, for the read-back
and overlay scripts (S06-11 AC7, AC8; design 6.7).

The same mapping as the app's `fontFileFor` (S06-10): Word's `Arial` prints
in Liberation Sans by face, `Times New Roman` in Liberation Serif, and a
face the app doesn't bundle in its family's regular file (Q230). Widths
are the `hmtx` advances over units per em, as the app's `FontMetrics` reads
them; only the standard library is used.
"""

import os
import struct

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
FONTS = os.path.join(ROOT, 'app', 'assets', 'fonts')

FILES = {
    ('Arial', 'regular'): 'LiberationSans-Regular.ttf',
    ('Arial', 'bold'): 'LiberationSans-Bold.ttf',
    ('Arial', 'italic'): 'LiberationSans-Italic.ttf',
    ('Arial', 'boldItalic'): 'LiberationSans-BoldItalic.ttf',
    ('Times New Roman', 'regular'): 'LiberationSerif-Regular.ttf',
}


def file_for(font, face):
    """The bundled file `font` and `face` print in."""
    if (font, face) in FILES:
        return FILES[(font, face)]
    return FILES[('Times New Roman' if font == 'Times New Roman'
                  else 'Arial', 'regular')]


def path_for(font, face):
    return os.path.join(FONTS, file_for(font, face))


class Font:
    """A TrueType file's widths (`cmap`, `hmtx`) and vertical metrics
    (`head`, `hhea`)."""

    def __init__(self, path):
        with open(path, 'rb') as f:
            data = f.read()
        count = struct.unpack('>H', data[4:6])[0]
        tables = {}
        for i in range(count):
            tag, _, offset, length = struct.unpack(
                '>4sIII', data[12 + 16 * i:28 + 16 * i])
            tables[tag.decode('latin-1')] = (offset, length)
        head = tables['head'][0]
        self.units = struct.unpack('>H', data[head + 18:head + 20])[0]
        hhea = tables['hhea'][0]
        self.ascender, self.descender, self.line_gap = struct.unpack(
            '>hhh', data[hhea + 4:hhea + 10])
        metrics = struct.unpack('>H', data[hhea + 34:hhea + 36])[0]
        hmtx = tables['hmtx'][0]
        self.advances = [struct.unpack('>H', data[hmtx + 4 * g:hmtx + 4 * g + 2])[0]
                         for g in range(metrics)]
        self.glyphs = _cmap(data, tables['cmap'][0])

    def width(self, text, size):
        """The width of `text` at `size` points."""
        units = 0
        for ch in text:
            g = self.glyphs.get(ord(ch), 0)
            units += self.advances[min(g, len(self.advances) - 1)]
        return units * size / self.units

    def pdf_descent(self):
        """The descent `pdf` writes in the font's descriptor, in em: the
        `hhea` descender in whole thousandths, cut toward zero, as a PDF
        reader such as pdftotext takes it to find a word's bottom."""
        return int(self.descender * 1000 / self.units) / 1000


def _cmap(data, cmap):
    count = struct.unpack('>H', data[cmap + 2:cmap + 4])[0]
    fmt4 = fmt12 = None
    for i in range(count):
        platform, encoding, offset = struct.unpack(
            '>HHI', data[cmap + 4 + 8 * i:cmap + 12 + 8 * i])
        at = cmap + offset
        fmt = struct.unpack('>H', data[at:at + 2])[0]
        if platform == 0 or (platform == 3 and encoding in (1, 10)):
            if fmt == 12 and fmt12 is None:
                fmt12 = at
            if fmt == 4 and fmt4 is None:
                fmt4 = at
    glyphs = {}
    if fmt12 is not None:
        groups = struct.unpack('>I', data[fmt12 + 12:fmt12 + 16])[0]
        for g in range(groups):
            start, end, glyph = struct.unpack(
                '>III', data[fmt12 + 16 + 12 * g:fmt12 + 28 + 12 * g])
            for c in range(start, end + 1):
                glyphs[c] = glyph + c - start
        return glyphs
    segs = struct.unpack('>H', data[fmt4 + 6:fmt4 + 8])[0] // 2
    ends = fmt4 + 14
    starts = ends + 2 * segs + 2
    deltas = starts + 2 * segs
    ranges = deltas + 2 * segs
    for s in range(segs):
        end = struct.unpack('>H', data[ends + 2 * s:ends + 2 * s + 2])[0]
        start = struct.unpack('>H', data[starts + 2 * s:starts + 2 * s + 2])[0]
        delta = struct.unpack('>h', data[deltas + 2 * s:deltas + 2 * s + 2])[0]
        rng = struct.unpack('>H', data[ranges + 2 * s:ranges + 2 * s + 2])[0]
        for c in range(start, end + 1):
            if c == 0xFFFF:
                break
            if rng == 0:
                g = (c + delta) & 0xFFFF
            else:
                at = ranges + 2 * s + rng + 2 * (c - start)
                g = struct.unpack('>H', data[at:at + 2])[0]
                if g:
                    g = (g + delta) & 0xFFFF
            if g:
                glyphs[c] = g
    return glyphs


_cache = {}


def font(font_name, face):
    """The bundled font `font_name` and `face` print in, read once."""
    path = path_for(font_name, face)
    if path not in _cache:
        _cache[path] = Font(path)
    return _cache[path]
