"""Design 6.7's rules for where a form page ends, on a list of blocks
(S06-17 AC7). The app's own flow is S06-10's `layoutForm`; this one checks
the rules against TPWD's PDF of the PWD-885 (whose ten pages Word made from
the same kind of blocks), and app/tool/generate_form_layout.dart applies
the same rules to the PWD-888's blocks for the reference table.

1. The text area runs from 72 to 720 pt down the page.
2. A block that starts a page always starts one.
3. Otherwise a block goes on the current page when all of it fits, and
   starts the next page when it doesn't. A block that stays with the next
   moves with it (a floating row stays with the block after it).
4. A block that may split, or is taller than a page, splits between lines.
   (The blank forms need no split; a block that would is reported.)
5. A paragraph's space before it is dropped at the top of a page, as Word
   does.
"""

TOP, BOTTOM = 72.0, 720.0


def flow(blocks):
    """blocks: dicts with `height`, `startsPage`, `keepWithNext`,
    `spaceBefore` (paragraphs) and `floating`. Returns each block's page
    (from 1) and top, and the blocks that would have to split."""
    n = len(blocks)
    out = [None] * n
    page, y = 1, TOP
    splits = []

    def height_at(k, at_top):
        h = blocks[k]['height']
        if at_top:
            h -= blocks[k].get('spaceBefore', 0.0)
        return h

    k = 0
    while k < n:
        b = blocks[k]
        if b.get('startsPage') and y > TOP:
            page, y = page + 1, TOP
        # The group that must stay together: this block and those it keeps
        # with.
        group = [k]
        while (blocks[group[-1]].get('keepWithNext')
               or blocks[group[-1]].get('floating')) and group[-1] + 1 < n \
                and not blocks[group[-1] + 1].get('startsPage'):
            group.append(group[-1] + 1)
        need = sum(height_at(j, y == TOP and i == 0)
                   for i, j in enumerate(group))
        if y + need > BOTTOM + 0.01 and y > TOP:
            # The group doesn't fit: does the first block alone?
            first = height_at(k, False)
            if len(group) > 1 or y + first > BOTTOM + 0.01:
                page, y = page + 1, TOP
        h = height_at(k, y == TOP)
        if y + h > BOTTOM + 0.01:
            splits.append(k)
        out[k] = dict(page=page, top=round(y, 2))
        y += h
        k += 1
    return out, splits
