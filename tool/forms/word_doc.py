"""A reader of a Word 97-2003 binary document (.doc), from its bytes
(S06-17 AC4: structure comes from the Word file itself, not a conversion).

It reads only what measuring the PWD-888 needs, following Microsoft's
[MS-CFB] and [MS-DOC] specifications:

- the compound file and its streams;
- the main document's text, through the piece table;
- each paragraph's properties (its style's, then its own, including those
  kept in the Data stream by sprmPHugePapx), and with them each table row's
  (cell edges, borders, shading, minimum height, can't split);
- each character run's properties (its paragraph style's, its character
  style's, then its own): font, size, bold, italic, border;
- the section's page size and margins, the font table and the style sheet;
- form fields (FORMTEXT and FORMCHECKBOX) with their FFData;
- pictures: each PNG in the Data stream;
- the page count Word stored in the summary information.

The input is untrusted data: nothing in it is run, and every offset is
checked against the stream it points into. Run with `python3 -I`.
"""

import bisect
import hashlib
import struct

END_OF_CHAIN = 0xFFFFFFFC  # and above: free, end of chain, FAT, DIFAT


class FormatError(Exception):
    pass


def _need(cond, what):
    if not cond:
        raise FormatError(what)


# ---------------------------------------------------------------------------
# Compound file ([MS-CFB])


class CompoundFile:
    def __init__(self, data):
        _need(data[:8] == bytes.fromhex('d0cf11e0a1b11ae1'),
              'not a compound file')
        self.data = data
        self.ssz = 1 << struct.unpack_from('<H', data, 30)[0]
        self.msz = 1 << struct.unpack_from('<H', data, 32)[0]
        (nfat, dirstart, _, self.cutoff, minifat0, _nminifat, difat0,
         ndifat) = struct.unpack_from('<IIIIIIII', data, 44)
        difat = list(struct.unpack_from('<109I', data, 76))
        nxt, seen = difat0, 0
        while nxt < END_OF_CHAIN and seen < ndifat:
            vals = struct.unpack('<%dI' % (self.ssz // 4), self._sector(nxt))
            difat += vals[:-1]
            nxt = vals[-1]
            seen += 1
        self.fat = []
        for s in difat[:nfat]:
            if s < END_OF_CHAIN:
                self.fat += struct.unpack('<%dI' % (self.ssz // 4),
                                          self._sector(s))
        dirb = self._chain_bytes(dirstart)
        self.entries = {}
        for i in range(len(dirb) // 128):
            e = dirb[i * 128:(i + 1) * 128]
            nl = struct.unpack_from('<H', e, 64)[0]
            if nl < 2 or nl > 64:
                continue
            name = e[:nl - 2].decode('utf-16le')
            typ = e[66]
            start = struct.unpack_from('<I', e, 116)[0]
            size = struct.unpack_from('<Q', e, 120)[0]
            self.entries[name] = (typ, start, size)
        root = self.entries['Root Entry']
        self.mini = self._chain_bytes(root[1])[:root[2]]
        self.minifat = []
        for s in self._chain(minifat0):
            self.minifat += struct.unpack('<%dI' % (self.ssz // 4),
                                          self._sector(s))

    def _sector(self, i):
        start = 512 + i * self.ssz
        _need(start + self.ssz <= len(self.data), 'sector out of range')
        return self.data[start:start + self.ssz]

    def _chain(self, s):
        out = []
        while s < END_OF_CHAIN:
            _need(s < len(self.fat) and len(out) <= len(self.fat),
                  'bad FAT chain')
            out.append(s)
            s = self.fat[s]
        return out

    def _chain_bytes(self, s):
        return b''.join(self._sector(i) for i in self._chain(s))

    def has(self, name):
        return name in self.entries

    def stream(self, name):
        typ, start, size = self.entries[name]
        _need(typ == 2, '%s is not a stream' % name)
        if size < self.cutoff:
            out, s, n = [], start, 0
            while s < END_OF_CHAIN:
                _need(s < len(self.minifat) and n <= len(self.minifat),
                      'bad mini FAT chain')
                out.append(self.mini[s * self.msz:(s + 1) * self.msz])
                s = self.minifat[s]
                n += 1
            return b''.join(out)[:size]
        return self._chain_bytes(start)[:size]


# ---------------------------------------------------------------------------
# Property modifiers (sprms)


def parse_sprms(g):
    """A grpprl as a list of (sprm, operand bytes), in order."""
    i, out = 0, []
    while i + 2 <= len(g):
        op = struct.unpack_from('<H', g, i)[0]
        i += 2
        spra = op >> 13
        if spra in (0, 1):
            n = 1
        elif spra in (2, 4, 5):
            n = 2
        elif spra == 3:
            n = 4
        elif spra == 7:
            n = 3
        elif op in (0xD608, 0xD606):  # sprmTDefTable(10): 2-byte cb, +1
            if i + 2 > len(g):
                break
            n = struct.unpack_from('<H', g, i)[0] - 1
            i += 2
        elif op == 0xC615:  # sprmPChgTabs: cb 255 means "count it"
            n = g[i]
            i += 1
            if n == 255:
                cdel = g[i]
                cadd = g[i + 1 + 4 * cdel]
                n = 1 + 4 * cdel + 1 + 3 * cadd
        else:
            if i >= len(g):
                break
            n = g[i]
            i += 1
        out.append((op, g[i:i + n]))
        i += n
    return out


def _u8(b):
    return b[0] if b else 0


def _i16(b):
    return struct.unpack('<h', b[:2])[0]


def _u16(b):
    return struct.unpack('<H', b[:2])[0]


# ---------------------------------------------------------------------------
# The document


SPRM_P_HUGE_PAPX = 0x6646
SPRM_C_PIC_LOCATION = 0x6A03
SPRM_C_ISTD = 0x4A30


class Document:
    def __init__(self, data):
        self.bytes = data
        self.sha256 = hashlib.sha256(data).hexdigest()
        self.cfb = CompoundFile(data)
        wd = self.wd = self.cfb.stream('WordDocument')
        _need(_u16(wd[0:2]) == 0xA5EC, 'not a Word document')
        flags = struct.unpack_from('<H', wd, 10)[0]
        _need(not flags & 0x0100, 'encrypted')
        self.table = self.cfb.stream('1Table' if flags & 0x0200 else '0Table')
        self.data = (self.cfb.stream('Data') if self.cfb.has('Data')
                     else b'')
        # FibRgLw97 starts at 64; its counts of characters per story.
        (self.ccp_text, self.ccp_ftn, self.ccp_hdd) = struct.unpack_from(
            '<III', wd, 76)
        self._read_pieces()
        self._read_fonts()
        self._read_styles()
        self._read_papx()
        self._read_chpx()
        self._read_section()

    # FibRgFcLcb97 starts at 154: (fc, lcb) pairs.
    def fclcb(self, i):
        return struct.unpack_from('<II', self.wd, 154 + 8 * i)

    def _table_bytes(self, i):
        fc, lcb = self.fclcb(i)
        _need(fc + lcb <= len(self.table), 'table stream range')
        return self.table[fc:fc + lcb]

    # -- text ---------------------------------------------------------------

    def _read_pieces(self):
        clx = self._table_bytes(33)
        i = 0
        while clx[i] == 1:  # Prc entries come first
            i += 3 + struct.unpack_from('<H', clx, i + 1)[0]
        _need(clx[i] == 2, 'no piece table')
        lcb = struct.unpack_from('<I', clx, i + 1)[0]
        plc = clx[i + 5:i + 5 + lcb]
        n = (lcb - 4) // 12
        cps = struct.unpack_from('<%dI' % (n + 1), plc, 0)
        self.pieces = []
        parts = []
        for k in range(n):
            fc = struct.unpack_from('<I', plc, 4 * (n + 1) + 8 * k + 2)[0]
            compressed = bool(fc & 0x40000000)
            fc &= 0x3FFFFFFF
            if compressed:
                fc //= 2
            a, b = cps[k], cps[k + 1]
            self.pieces.append((a, b, fc, compressed))
            if compressed:
                parts.append(self.wd[fc:fc + (b - a)].decode('cp1252'))
            else:
                parts.append(self.wd[fc:fc + 2 * (b - a)].decode('utf-16le'))
        self.text = ''.join(parts)
        self.main = self.text[:self.ccp_text]

    def cp_to_fc(self, cp):
        for a, b, fc, compressed in self.pieces:
            if a <= cp < b:
                return fc + (cp - a) * (1 if compressed else 2)
        raise FormatError('cp %d outside the pieces' % cp)

    # -- fonts and styles -----------------------------------------------------

    def _read_fonts(self):
        b = self._table_bytes(15)
        self.fonts = []
        if not b:
            return
        c = _u16(b[0:2])
        p = 2
        if c == 0xFFFF:
            c = _u16(b[2:4])
            p = 4
        p += 2  # cbExtra
        for _ in range(c):
            cch = b[p]
            ffn = b[p + 1:p + 1 + cch]
            name = ffn[39:].decode('utf-16le', 'replace').split('\x00')[0]
            self.fonts.append(name)
            p += 1 + cch

    def _read_styles(self):
        b = self._table_bytes(1)
        cb_stshi = _u16(b[0:2])
        stshi = b[2:2 + cb_stshi]
        cstd = _u16(stshi[0:2])
        cb_base = _u16(stshi[2:4])
        self.default_ftc = _u16(stshi[12:14])
        p = 2 + cb_stshi
        self.styles = []
        for _ in range(cstd):
            cb = _u16(b[p:p + 2])
            std = b[p + 2:p + 2 + cb]
            p += 2 + cb
            if cb == 0:
                self.styles.append(None)
                continue
            sti_word = _u16(std[0:2])
            w2 = _u16(std[2:4])
            stk, base = w2 & 0xF, w2 >> 4
            w3 = _u16(std[4:6])
            cupx = w3 & 0xF
            q = cb_base
            nch = _u16(std[q:q + 2])
            name = std[q + 2:q + 2 + 2 * nch].decode('utf-16le', 'replace')
            q += 2 + 2 * nch + 2
            upx = []
            for _k in range(cupx):
                if q % 2:
                    q += 1
                cbu = _u16(std[q:q + 2])
                upx.append(std[q + 2:q + 2 + cbu])
                q += 2 + cbu
            papx, chpx = [], []
            if stk == 1 and len(upx) >= 2:  # paragraph style
                papx = parse_sprms(upx[0][2:])
                chpx = parse_sprms(upx[1])
            elif stk == 2 and upx:  # character style
                chpx = parse_sprms(upx[0])
            self.styles.append(dict(
                name=name, sti=sti_word & 0xFFF, kind=stk,
                base=None if base == 0xFFF else base, papx=papx, chpx=chpx))

    def _style_chain(self, istd):
        chain, seen = [], set()
        while istd is not None and istd < len(self.styles) and \
                istd not in seen:
            seen.add(istd)
            s = self.styles[istd]
            if s is None:
                break
            chain.append(s)
            istd = s['base']
        return list(reversed(chain))

    def style_name(self, istd):
        if istd is None or istd >= len(self.styles) or \
                self.styles[istd] is None:
            return None
        return self.styles[istd]['name']

    # -- paragraphs -----------------------------------------------------------

    def _read_papx(self):
        plc = self._table_bytes(13)
        n = (len(plc) - 4) // 8
        pns = struct.unpack_from('<%dI' % n, plc, 4 * (n + 1))
        runs = []
        for pn in pns:
            pg = self.wd[pn * 512:(pn + 1) * 512]
            crun = pg[511]
            rgfc = struct.unpack_from('<%dI' % (crun + 1), pg, 0)
            for k in range(crun):
                bo = pg[4 * (crun + 1) + 13 * k] * 2
                istd, grpprl = 0, b''
                if bo:
                    cb = pg[bo]
                    if cb == 0:
                        blob = pg[bo + 2:bo + 2 + pg[bo + 1] * 2]
                    else:
                        blob = pg[bo + 1:bo + 1 + cb * 2 - 1]
                    istd = _u16(blob[0:2])
                    grpprl = blob[2:]
                sprms = parse_sprms(grpprl)
                huge = [a for op, a in sprms if op == SPRM_P_HUGE_PAPX]
                if huge:
                    off = struct.unpack('<I', huge[0][:4])[0]
                    _need(off + 2 <= len(self.data), 'huge papx range')
                    cbg = _u16(self.data[off:off + 2])
                    sprms = parse_sprms(self.data[off + 2:off + 2 + cbg])
                runs.append((rgfc[k], rgfc[k + 1], istd, sprms, bool(huge)))
        runs.sort()
        self._papx = runs
        self._papx_starts = [r[0] for r in runs]

    def _papx_at_fc(self, fc):
        k = bisect.bisect_right(self._papx_starts, fc) - 1
        if k >= 0 and self._papx[k][1] > fc:
            return self._papx[k]
        return None

    def paragraphs(self):
        """The main text's paragraphs, in order: each a dict with its cp
        range, text (with the mark), style, resolved paragraph sprms (a
        dict, last wins) and whether its properties came from the Data
        stream."""
        out = []
        start = 0
        for cp, ch in enumerate(self.main):
            if ch not in '\r\x07':
                continue
            entry = self._papx_at_fc(self.cp_to_fc(cp))
            istd, sprms, huge = (entry[2], entry[3], entry[4]) if entry \
                else (0, [], False)
            props = {}
            for s in self._style_chain(istd):
                for op, a in s['papx']:
                    props[op] = a
            direct = {}
            for op, a in sprms:
                props[op] = a
                direct[op] = a
            out.append(dict(start=start, end=cp + 1,
                            text=self.main[start:cp + 1], istd=istd,
                            style=self.style_name(istd), props=props,
                            direct=direct, sprms=sprms, huge=huge))
            start = cp + 1
        return out

    # -- characters -------------------------------------------------------------

    def _read_chpx(self):
        plc = self._table_bytes(12)
        n = (len(plc) - 4) // 8
        pns = struct.unpack_from('<%dI' % n, plc, 4 * (n + 1))
        runs = []
        for pn in pns:
            pg = self.wd[pn * 512:(pn + 1) * 512]
            crun = pg[511]
            rgfc = struct.unpack_from('<%dI' % (crun + 1), pg, 0)
            for k in range(crun):
                bo = pg[4 * (crun + 1) + k] * 2
                grpprl = b''
                if bo:
                    grpprl = pg[bo + 1:bo + 1 + pg[bo]]
                runs.append((rgfc[k], rgfc[k + 1], parse_sprms(grpprl)))
        runs.sort()
        self._chpx = runs
        self._chpx_starts = [r[0] for r in runs]

    def direct_chp(self, cp):
        fc = self.cp_to_fc(cp)
        k = bisect.bisect_right(self._chpx_starts, fc) - 1
        if k >= 0 and self._chpx[k][1] > fc:
            return self._chpx[k][2]
        return []

    def chp(self, cp, para_istd):
        """The character properties at cp, resolved: font name, size in
        points, bold, italic, underline, border, hidden, and the raw
        direct sprms."""
        st = dict(ftc=self.default_ftc, hps=20, bold=False, italic=False,
                  kul=0, border=False, vanish=False, caps=False)

        def apply(sprms, style_state):
            for op, a in sprms:
                if op == 0x4A4F:
                    st['ftc'] = _u16(a)
                elif op == 0x4A43:
                    st['hps'] = _u16(a)
                elif op in (0x0835, 0x0836, 0x083C, 0x083B):
                    key = {0x0835: 'bold', 0x0836: 'italic',
                           0x083C: 'vanish', 0x083B: 'caps'}[op]
                    v = _u8(a)
                    if v in (0, 1):
                        st[key] = bool(v)
                    elif v == 0x80:
                        st[key] = style_state[key]
                    elif v == 0x81:
                        st[key] = not style_state[key]
                elif op == 0x2A3E:
                    st['kul'] = _u8(a)
                elif op in (0x6865, 0xCA72):
                    st['border'] = any(a)

        for s in self._style_chain(para_istd):
            apply(s['chpx'], dict(st))
        direct = self.direct_chp(cp)
        cistd = [a for op, a in direct if op == SPRM_C_ISTD]
        if cistd:
            for s in self._style_chain(_u16(cistd[-1])):
                apply(s['chpx'], dict(st))
        style_state = dict(st)
        apply(direct, style_state)
        font = self.fonts[st['ftc']] if st['ftc'] < len(self.fonts) else None
        return dict(font=font, size=st['hps'] / 2, bold=st['bold'],
                    italic=st['italic'], underline=st['kul'],
                    border=st['border'], hidden=st['vanish'],
                    caps=st['caps'], direct=direct)

    # -- the section ------------------------------------------------------------

    def _read_section(self):
        plc = self._table_bytes(6)
        n = (len(plc) - 4) // 16
        self.sections = []
        for k in range(n):
            sed = plc[4 * (n + 1) + 12 * k:4 * (n + 1) + 12 * (k + 1)]
            fc_sepx = struct.unpack_from('<i', sed, 2)[0]
            props = {}
            if fc_sepx >= 0:
                cb = _u16(self.wd[fc_sepx:fc_sepx + 2])
                for op, a in parse_sprms(self.wd[fc_sepx + 2:
                                                 fc_sepx + 2 + cb]):
                    props[op] = a
            self.sections.append(props)

    def page(self):
        """The first section's page in points (twips / 20): Word's defaults
        where the section doesn't say."""
        s = self.sections[0] if self.sections else {}

        def tw(op, default):
            return (_u16(s[op]) if op in s else default) / 20

        def tws(op, default):
            return (_i16(s[op]) if op in s else default) / 20
        return dict(width=tw(0xB01F, 12240), height=tw(0xB020, 15840),
                    left=tw(0xB021, 1800), right=tw(0xB022, 1800),
                    top=tws(0x9023, 1440), bottom=tws(0x9024, 1440),
                    header=tw(0xB017, 720), footer=tw(0xB018, 720))

    # -- fields -----------------------------------------------------------------

    def fields(self):
        """Every field of the main text, in document order (by where it
        begins): its cps, instruction, result text and, for a form field,
        its FFData."""
        out, stack = [], []
        for cp, ch in enumerate(self.main):
            if ch == '\x13':
                stack.append(dict(begin=cp, sep=None))
            elif ch == '\x14' and stack:
                stack[-1]['sep'] = cp
            elif ch == '\x15' and stack:
                f = stack.pop()
                f['end'] = cp
                sep = f['sep'] if f['sep'] is not None else cp
                f['code'] = self.main[f['begin'] + 1:sep]
                f['result'] = self.main[sep + 1:cp] if f['sep'] else ''
                f['ffdata'] = self._ffdata(f)
                out.append(f)
        out.sort(key=lambda f: f['begin'])
        return out

    def _ffdata(self, f):
        code = f['code']
        if 'FORMTEXT' not in code and 'FORMCHECKBOX' not in code:
            return None
        k = code.find('\x01')
        if k < 0:
            return None
        cp = f['begin'] + 1 + k
        locs = [a for op, a in self.direct_chp(cp)
                if op == SPRM_C_PIC_LOCATION]
        if not locs:
            return None
        loc = struct.unpack('<I', locs[-1][:4])[0]
        d = self.data
        _need(loc + 68 + 10 <= len(d), 'FFData range')
        cb_header = _u16(d[loc + 4:loc + 6])
        _need(cb_header == 0x44, 'FFData header')
        p = loc + 68
        _need(d[p:p + 4] == b'\xff\xff\xff\xff', 'FFData version')
        bits, cch, hps = struct.unpack_from('<HHH', d, p + 4)
        p += 10

        def xstz():
            nonlocal p
            n = _u16(d[p:p + 2])
            s = d[p + 2:p + 2 + 2 * n].decode('utf-16le', 'replace')
            p += 2 + 2 * n + 2
            return s
        itype = bits & 3
        out = dict(location=loc, type=('text', 'checkbox', 'dropdown',
                                       'unknown')[itype],
                   maxLength=cch, checkboxHps=hps,
                   textType=(bits >> 11) & 7)
        out['name'] = xstz()
        if itype == 0:
            out['default'] = xstz()
        else:
            out['default'] = _u16(d[p:p + 2])
            p += 2
        out['format'] = xstz()
        out['help'] = xstz()
        out['status'] = xstz()
        return out

    # -- pictures and summary ---------------------------------------------------

    def pngs(self):
        """Each PNG stored in the Data stream: its offset, bytes and size."""
        out, i, d = [], 0, self.data
        sig = b'\x89PNG\r\n\x1a\n'
        while True:
            j = d.find(sig, i)
            if j < 0:
                return out
            i = j + 1
            p = j + 8
            width = height = None
            while p + 8 <= len(d):
                ln, ty = struct.unpack_from('>I4s', d, p)
                if ty == b'IHDR':
                    width, height = struct.unpack_from('>II', d, p + 8)
                p += 12 + ln
                if ty == b'IEND':
                    break
            out.append(dict(offset=j, bytes=d[j:p], width=width,
                            height=height))

    def picture_chars(self):
        """Each picture character (0x01 outside a field's code, with a
        picture location): its cp, Data offset, and its picture's goal size
        and scale from the PICF."""
        out = []
        stack = []  # for each open field: True while in its code
        for cp, ch in enumerate(self.main):
            if ch == '\x13':
                stack.append(True)
            elif ch == '\x14' and stack:
                stack[-1] = False
            elif ch == '\x15' and stack:
                stack.pop()
            if ch != '\x01' or (stack and stack[-1]):
                continue
            locs = [a for op, a in self.direct_chp(cp)
                    if op == SPRM_C_PIC_LOCATION]
            if not locs:
                continue
            loc = struct.unpack('<I', locs[-1][:4])[0]
            d = self.data
            lcb, cb_header = struct.unpack_from('<IH', d, loc)
            dxa_goal, dya_goal, mx, my = struct.unpack_from('<hhHH', d,
                                                            loc + 28)
            out.append(dict(cp=cp, location=loc, lcb=lcb,
                            width=dxa_goal * mx / 1000 / 20,
                            height=dya_goal * my / 1000 / 20))
        return out

    def stored_page_count(self):
        """PIDSI_PAGECOUNT from the summary information, if stored."""
        name = '\x05SummaryInformation'
        if not self.cfb.has(name):
            return None
        s = self.cfb.stream(name)
        off = struct.unpack_from('<I', s, 28 + 16)[0]
        n = struct.unpack_from('<I', s, off + 4)[0]
        for k in range(n):
            pid, poff = struct.unpack_from('<II', s, off + 8 + 8 * k)
            if pid == 14:
                vt = struct.unpack_from('<I', s, off + poff)[0]
                if vt == 3:
                    return struct.unpack_from('<i', s, off + poff + 4)[0]
        return None
