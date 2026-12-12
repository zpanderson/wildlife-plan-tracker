/// The form's pages: TPWD's page, filled in (S06-10; design 6.5, 6.7; D49,
/// D52, D53, O62).
///
/// [layoutForm] flows the form file's blocks onto pages and places every
/// label, rule, box, band, the logo, TPWD's footer and each answer, in
/// points from the page's top left. An answer longer than its blank wraps
/// in the blank's width and grows its row by what no longer fits in the
/// blank's `room` (design 6.7, "How much a row grows"); what follows moves
/// down. Pages end by design 6.7's seven rules. It is pure: the fonts'
/// widths come in as [FormFonts], and what it places is what the PDF draws
/// (S06-11).
library;

import 'dart:math' as math;

import 'package:characters/characters.dart';

import 'font_metrics.dart';
import 'form_definition.dart';
import 'form_page_spec.dart';
import 'printable_text.dart';

/// A checked box's mark: an X in 8 pt Arial (Liberation Sans) regular,
/// centered in the box (design 6.7).
const checkMark = 'X';

/// The check mark's type.
const checkMarkType = FormType(FormFontFamily.arial, FormFontFace.regular, 8);

/// What a placed text is.
enum PlacedTextRole {
  /// A label of TPWD's page.
  label,

  /// A line of a field's answer.
  answer,

  /// A checked box's X.
  check,

  /// TPWD's footer text.
  footer,

  /// The page's number, in the footer.
  pageNumber,
}

/// Something placed on a form page, in points from the page's top left.
sealed class PlacedItem {
  const PlacedItem(this.block);

  /// The block it belongs to (`b1` to `b328`), or `footer`.
  final String block;
}

/// A line of text: [y] is its baseline. [type] is what the layout names;
/// [file] is the bundled font it prints in.
final class PlacedText extends PlacedItem {
  const PlacedText({
    required String block,
    required this.role,
    required this.text,
    required this.x,
    required this.y,
    required this.type,
    required this.file,
    this.field,
  }) : super(block);

  final PlacedTextRole role;
  final String text;
  final double x;
  final double y;
  final FormType type;
  final FormFontFile file;

  /// The field's full key, for an answer's line or a check's X.
  final String? field;
}

/// Where a field's answer goes: it prints nothing itself. [y] is its first
/// line's baseline, [lines] how many lines its answer has (0 when empty).
final class PlacedBlank extends PlacedItem {
  const PlacedBlank({
    required String block,
    required this.key,
    required this.x,
    required this.y,
    required this.width,
    required this.type,
    required this.room,
    required this.lines,
  }) : super(block);

  final String key;
  final double x;
  final double y;
  final double width;
  final FormType type;
  final double room;
  final int lines;
}

/// A box, its top left corner at ([x], [y]).
final class PlacedBox extends PlacedItem {
  const PlacedBox({
    required String block,
    required this.key,
    required this.option,
    required this.x,
    required this.y,
    required this.width,
    required this.height,
    required this.line,
    required this.checked,
  }) : super(block);

  final String key;
  final String? option;
  final double x;
  final double y;
  final double width;
  final double height;
  final double line;
  final bool checked;
}

/// A level rule; [y] is its top.
final class PlacedRule extends PlacedItem {
  const PlacedRule({
    required String block,
    required this.x0,
    required this.x1,
    required this.y,
    required this.thickness,
    required this.gray,
  }) : super(block);

  final double x0;
  final double x1;
  final double y;
  final double thickness;
  final double gray;
}

/// An upright rule, or a side border ([side]) from its block's top to its
/// bottom.
final class PlacedUpright extends PlacedItem {
  const PlacedUpright({
    required String block,
    required this.side,
    required this.x,
    required this.top,
    required this.bottom,
    required this.thickness,
    required this.gray,
  }) : super(block);

  final bool side;
  final double x;
  final double top;
  final double bottom;
  final double thickness;
  final double gray;
}

/// A shaded band.
final class PlacedBand extends PlacedItem {
  const PlacedBand({
    required String block,
    required this.x0,
    required this.x1,
    required this.top,
    required this.bottom,
    required this.gray,
  }) : super(block);

  final double x0;
  final double x1;
  final double top;
  final double bottom;
  final double gray;
}

/// TPWD's logo.
final class PlacedLogo extends PlacedItem {
  const PlacedLogo({
    required String block,
    required this.x,
    required this.y,
    required this.width,
    required this.height,
  }) : super(block);

  final double x;
  final double y;
  final double width;
  final double height;
}

/// A block, or a part of one, on a page: it starts at [top] (where the flow
/// has it) and takes [height]; [part] counts the parts of a divided block
/// from 0.
final class PlacedBlock {
  const PlacedBlock(this.id, this.top, this.height, this.part);

  final String id;
  final double top;
  final double height;
  final int part;
}

/// One form page.
final class FormPage {
  FormPage({
    required this.number,
    required List<PlacedBlock> blocks,
    required List<PlacedItem> items,
    required this.contentBottom,
  }) : blocks = List.unmodifiable(blocks),
       items = List.unmodifiable(items);

  /// From 1; the form's pages are the package's first pages.
  final int number;

  /// Its blocks and parts of blocks, in order.
  final List<PlacedBlock> blocks;

  /// What it draws, in paint order, its footer last.
  final List<PlacedItem> items;

  /// Where its last block ends (past the text area's end only for blocks
  /// after the last that draws, rule 7).
  final double contentBottom;
}

/// A row that grew, by how much, and the answers that made it grow.
final class RowGrowth {
  RowGrowth(this.block, this.growth, List<String> fields)
    : fields = List.unmodifiable(fields);

  final String block;
  final double growth;

  /// The fields whose answers needed more than their room.
  final List<String> fields;
}

/// What [layoutForm] gives.
final class FormPages {
  FormPages({
    required List<FormPage> pages,
    required Map<String, int> pageOfField,
    required List<RowGrowth> grown,
    required Map<String, List<UnprintableCharacter>> unprintable,
  }) : pages = List.unmodifiable(pages),
       pageOfField = Map.unmodifiable(pageOfField),
       grown = List.unmodifiable(grown),
       unprintable = Map.unmodifiable(unprintable);

  final List<FormPage> pages;

  /// The page each field is drawn on (its first line's, or its first
  /// box's), by full key (S06-8 AC8: the page to sign).
  final Map<String, int> pageOfField;

  /// The rows that grew, in the form's order (the advice: answers longer
  /// than their blanks).
  final List<RowGrowth> grown;

  /// The characters each answer had that its font lacks, replaced by "?".
  final Map<String, List<UnprintableCharacter>> unprintable;

  int get pageCount => pages.length;
}

/// Lays out [form]'s pages with [values], each field's value by full key
/// (a blank's text; `yes` for a checked box; a `choice`'s option key), in
/// [fonts].
///
/// [noEmptyLastPage] is design 6.7's rule 7: blocks after the last block
/// that draws never start a page. Only tests turn it off, to show the rule
/// still acts on the blank form (S06-10 AC2).
///
/// Throws a [StateError] when the form has no `layout`.
FormPages layoutForm(
  FormDefinition form,
  Map<String, String> values,
  FormFonts fonts, {
  bool noEmptyLastPage = true,
}) {
  final spec = form.layout;
  if (spec == null) throw StateError('The form file has no layout');
  return _Layout(spec, values, fonts, noEmptyLastPage).run();
}

/// Breaks [text] into lines no wider than [width] at [size] points in
/// [font]: at spaces; a word wider than [width] between its characters; a
/// typed line break (`\n`, `\r\n` or `\r`) starts a line. Spaces at a break
/// are dropped. An empty text has no lines.
List<String> wrapText(
  String text,
  double width,
  FontMetrics font,
  double size,
) {
  if (text.isEmpty) return const [];
  final lines = <String>[];
  bool fits(String s) => font.width(s, size) <= width + 1e-9;
  for (final paragraph in text.split(RegExp('\r\n|\r|\n'))) {
    var line = '';
    for (final word in paragraph.split(' ')) {
      final joined = line.isEmpty ? word : '$line $word';
      if (fits(joined)) {
        line = joined;
        continue;
      }
      if (line.isNotEmpty) {
        lines.add(line);
        line = '';
      }
      if (fits(word)) {
        line = word;
        continue;
      }
      // A word wider than the blank: between its characters.
      var piece = '';
      for (final character in word.characters) {
        if (piece.isNotEmpty && !fits('$piece$character')) {
          lines.add(piece);
          piece = '';
        }
        piece += character;
      }
      line = piece;
    }
    lines.add(line);
  }
  return lines;
}

/// A placed item inside its block, before the block has a page: y from
/// the block's top. [top] and [bottom] are what a page end mustn't cut;
/// an item that [clips] (a side, an upright rule, a band) is cut instead,
/// and a side is drawn on every part.
final class _Local {
  _Local(this.item, this.top, this.bottom, {this.clips = false});

  final PlacedItem item;
  final double top;
  final double bottom;
  final bool clips;
}

final class _Layout {
  _Layout(this.spec, this.values, this.fonts, this.noEmptyLastPage);

  final FormPageSpec spec;
  final Map<String, String> values;
  final FormFonts fonts;
  final bool noEmptyLastPage;

  final _pages = <FormPage>[];
  final _pageOfField = <String, int>{};
  final _grown = <RowGrowth>[];
  final _unprintable = <String, List<UnprintableCharacter>>{};

  // The page being filled.
  var _blocks = <PlacedBlock>[];
  var _items = <PlacedItem>[];
  var _y = 0.0;
  var _bottom = 0.0;

  double get _textTop => spec.page.top;
  double get _textBottom => spec.page.bottom;

  FormPages run() {
    final blocks = spec.blocks;
    // Each block's growth, and its locals in its own frame.
    final growth = List<double>.filled(blocks.length, 0);
    final lines = <String, List<String>>{};
    for (final (k, block) in blocks.indexed) {
      var most = 0.0;
      final fields = <String>[];
      for (final draw in block.draw) {
        if (draw is! FormBlankSpec) continue;
        final font = fonts.forType(draw.type);
        final printable = printableText(values[draw.key] ?? '', font);
        if (printable.replaced.isNotEmpty) {
          _unprintable[draw.key] = printable.replaced;
        }
        final wrapped = wrapText(
          printable.text,
          draw.width,
          font,
          draw.type.size,
        );
        lines[draw.key] = wrapped;
        final pitch = font.pitch(draw.type.size);
        final need = math.max(1, wrapped.length) * pitch - _room(draw, pitch);
        if (need > 1e-9) {
          fields.add(draw.key);
          most = math.max(most, need);
        }
      }
      growth[k] = most;
      if (most > 0) _grown.add(RowGrowth(block.id, most, fields));
    }
    // A floating row takes no height: its growth is its next block's.
    final height = [
      for (final (k, block) in blocks.indexed)
        block.floating
            ? 0.0
            : block.height +
                  growth[k] +
                  (k > 0 && blocks[k - 1].floating ? growth[k - 1] : 0.0),
    ];
    final locals = [
      for (final (k, block) in blocks.indexed)
        _locals(
          block,
          block.floating ? growth[k] : height[k] - block.height,
          block.floating ? growth[k] : height[k],
          lines,
        ),
    ];

    var lastDrawing = blocks.length - 1;
    while (lastDrawing > 0 && blocks[lastDrawing].draw.isEmpty) {
      lastDrawing--;
    }
    bool keeps(int k) => blocks[k].keepWithNext || blocks[k].floating;
    double atTop(int k, bool top) =>
        top ? height[k] - blocks[k].spaceBefore : height[k];

    _newPage();
    (FormBlockSpec, List<_Local>)? floating;
    for (var k = 0; k < blocks.length; k++) {
      final block = blocks[k];
      final trailing = noEmptyLastPage && k > lastDrawing;
      if (block.floating) {
        // Rule 3: placed from its next block's top, on that block's page.
        floating = (block, locals[k]);
        continue;
      }
      // Rule 2, and rule 7: a block after the last that draws never
      // starts a page.
      if (block.startsPage && _y > _textTop && !trailing) _newPage();
      // Rule 3: a chain of blocks that stay with the next moves together,
      // never across a forced page start.
      final group = [k];
      while (keeps(group.last) &&
          group.last + 1 < blocks.length &&
          !blocks[group.last + 1].startsPage) {
        group.add(group.last + 1);
      }
      double need(bool top) {
        var sum = 0.0;
        for (final (i, j) in group.indexed) {
          sum += atTop(j, top && i == 0);
        }
        return sum;
      }

      if (!trailing && _y > _textTop && _y + need(false) > _textBottom + 0.01) {
        // A group that wouldn't fit on an empty page is flowed block by
        // block.
        final alone = group.length == 1 || need(true) > spec.page.textHeight;
        if (!alone ||
            (_y + atTop(k, false) > _textBottom + 0.01 &&
                !_mayDivide(block, atTop(k, false)))) {
          _newPage();
        }
      }
      _place(block, locals[k], height[k], trailing, floating);
      floating = null;
    }
    if (floating != null) {
      _placeFloating(floating, _y);
    }
    _closePage();
    return FormPages(
      pages: _pages,
      pageOfField: _pageOfField,
      grown: _grown,
      unprintable: _unprintable,
    );
  }

  double _room(FormBlankSpec blank, double pitch) => blank.room ?? pitch;

  /// Whether [block], [height] tall, may divide between its lines at a
  /// page's end (rule 4): it may split, or it is taller than a page. A
  /// floating row is never divided.
  bool _mayDivide(FormBlockSpec block, double height) =>
      !block.floating &&
      (block.canSplit || height > spec.page.textHeight + 0.01);

  void _placeFloating((FormBlockSpec, List<_Local>) floating, double top) {
    _blocks.add(PlacedBlock(floating.$1.id, top, 0, 0));
    for (final l in floating.$2) {
      _add(_moved(l.item, top));
    }
  }

  /// Places [block], [height] tall, at the current position: whole, or
  /// divided between its lines across as many pages as it needs, its
  /// sides, upright rules and bands drawn on every part (rule 4).
  /// [floating] is the floating row before it, placed from its top. A
  /// [trailing] block (rule 7) is placed where the flow has it.
  void _place(
    FormBlockSpec block,
    List<_Local> locals,
    double height,
    bool trailing,
    (FormBlockSpec, List<_Local>)? floating,
  ) {
    var rest = locals;
    var restHeight = height;
    var part = 0;
    while (true) {
      // Rule 6: a block's space before it is dropped at a page's top.
      final before = part == 0 && _y == _textTop ? block.spaceBefore : 0.0;
      final origin = _y - before;
      final room = _textBottom - origin;
      var cut = restHeight;
      if (!trailing &&
          restHeight > room + 0.01 &&
          _mayDivide(block, restHeight - before)) {
        final at = _cutAt(rest, room);
        if (at == null && _y > _textTop) {
          // Not one of its lines fits here: it starts the next page.
          _newPage();
          continue;
        }
        // On an empty page, a line taller than the page is cut at its end.
        cut = at ?? room;
      }
      if (part == 0 && floating != null) _placeFloating(floating, origin);
      _blocks.add(PlacedBlock(block.id, origin + before, cut, part));
      if (cut >= restHeight) {
        for (final l in rest) {
          _add(_moved(l.item, origin));
        }
        _y = origin + restHeight;
        _bottom = _y;
        return;
      }
      final next = <_Local>[];
      for (final l in rest) {
        if (l.clips) {
          final here = _clipped(l, 0, cut);
          if (here != null) _add(_moved(here.item, origin));
          final later = _clipped(l, cut, restHeight);
          if (later != null) next.add(_shifted(later, -cut));
        } else if (l.top < cut - 1e-6) {
          _add(_moved(l.item, origin));
        } else {
          next.add(_shifted(l, -cut));
        }
      }
      _y = origin + cut;
      _bottom = _y;
      _newPage();
      rest = next;
      restHeight -= cut;
      part++;
    }
  }

  /// The lowest place, at or above [room] from the block's top, between
  /// two of the block's lines: a line's bottom that cuts no line, box,
  /// rule or logo; null when not one line fits above [room].
  double? _cutAt(List<_Local> locals, double room) {
    final solid = [
      for (final l in locals)
        if (!l.clips) l,
    ];
    final bottoms = {
      for (final l in solid)
        if (l.item is PlacedText && l.bottom > 1e-6 && l.bottom <= room + 1e-6)
          l.bottom,
    }.toList()..sort((a, b) => b.compareTo(a));
    for (final s in bottoms) {
      final cuts = solid.any((l) => l.top < s - 1e-6 && l.bottom > s + 1e-6);
      if (!cuts) return s;
    }
    return null;
  }

  /// The part of a side, an upright rule or a band from [from] to [to] in
  /// its block; null when it has none there. A side spans the part.
  _Local? _clipped(_Local l, double from, double to) {
    final a = math.max(l.top, from);
    final b = math.min(l.bottom, to);
    if (b - a <= 1e-6) return null;
    final item = switch (l.item) {
      final PlacedUpright u => PlacedUpright(
        block: u.block,
        side: u.side,
        x: u.x,
        top: a,
        bottom: b,
        thickness: u.thickness,
        gray: u.gray,
      ),
      final PlacedBand band => PlacedBand(
        block: band.block,
        x0: band.x0,
        x1: band.x1,
        top: a,
        bottom: b,
        gray: band.gray,
      ),
      final other => other,
    };
    return _Local(item, a, b, clips: true);
  }

  _Local _shifted(_Local l, double dy) =>
      _Local(_moved(l.item, dy), l.top + dy, l.bottom + dy, clips: l.clips);

  void _add(PlacedItem item) {
    _items.add(item);
    final key = switch (item) {
      PlacedBlank(:final key) => key,
      PlacedBox(:final key) => key,
      _ => null,
    };
    if (key != null) _pageOfField.putIfAbsent(key, () => _pages.length + 1);
  }

  void _newPage() {
    if (_blocks.isNotEmpty || _items.isNotEmpty) _closePage();
    _blocks = [];
    _items = [];
    _y = _textTop;
    _bottom = _textTop;
  }

  void _closePage() {
    final number = _pages.length + 1;
    for (final f in spec.footer) {
      final file = fontFileFor(f.type);
      if (f.pageNumber) {
        final text = '$number';
        final width = fonts[file].width(text, f.type.size);
        _items.add(
          PlacedText(
            block: 'footer',
            role: PlacedTextRole.pageNumber,
            text: text,
            x: f.center! - width / 2,
            y: f.y,
            type: f.type,
            file: file,
          ),
        );
      } else {
        _items.add(
          PlacedText(
            block: 'footer',
            role: PlacedTextRole.footer,
            text: f.text!,
            x: f.x!,
            y: f.y,
            type: f.type,
            file: file,
          ),
        );
      }
    }
    _pages.add(
      FormPage(
        number: number,
        blocks: _blocks,
        items: _items,
        contentBottom: _bottom,
      ),
    );
    _blocks = [];
    _items = [];
  }

  /// What [block] places, in its own frame, after it grew by [growth] to
  /// [height].
  List<_Local> _locals(
    FormBlockSpec block,
    double growth,
    double height,
    Map<String, List<String>> lines,
  ) {
    final id = block.id;
    final out = <_Local>[];
    _Local text(PlacedText t) {
      final font = fonts[t.file];
      final bottom = t.y + font.descent(t.type.size);
      return _Local(t, bottom - font.pitch(t.type.size), bottom);
    }

    for (final draw in block.draw) {
      switch (draw) {
        case FormTextSpec():
          out.add(
            text(
              PlacedText(
                block: id,
                role: PlacedTextRole.label,
                text: draw.text,
                x: draw.x,
                y: draw.y + draw.hold.share * growth,
                type: draw.type,
                file: fontFileFor(draw.type),
              ),
            ),
          );
        case FormBlankSpec():
          final file = fontFileFor(draw.type);
          final pitch = fonts[file].pitch(draw.type.size);
          final answer = lines[draw.key] ?? const [];
          final extra = (math.max(1, answer.length) - 1) * pitch;
          final first = draw.y + draw.hold.share * (growth - extra);
          final blank = PlacedBlank(
            block: id,
            key: draw.key,
            x: draw.x,
            y: first,
            width: draw.width,
            type: draw.type,
            room: _room(draw, pitch),
            lines: answer.length,
          );
          final firstLine = text(
            PlacedText(
              block: id,
              role: PlacedTextRole.answer,
              text: '',
              x: draw.x,
              y: first,
              type: draw.type,
              file: file,
            ),
          );
          out.add(_Local(blank, firstLine.top, firstLine.bottom));
          for (final (i, line) in answer.indexed) {
            out.add(
              text(
                PlacedText(
                  block: id,
                  role: PlacedTextRole.answer,
                  text: line,
                  x: draw.x,
                  y: first + i * pitch,
                  type: draw.type,
                  file: file,
                  field: draw.key,
                ),
              ),
            );
          }
        case FormBoxSpec():
          final y = draw.y + draw.hold.share * growth;
          final value = values[draw.key];
          final checked = draw.option == null
              ? value == 'yes'
              : value == draw.option;
          out.add(
            _Local(
              PlacedBox(
                block: id,
                key: draw.key,
                option: draw.option,
                x: draw.x,
                y: y,
                width: draw.width,
                height: draw.height,
                line: draw.line,
                checked: checked,
              ),
              y,
              y + draw.height,
            ),
          );
          if (checked) {
            final file = fontFileFor(checkMarkType);
            final font = fonts[file];
            final size = checkMarkType.size;
            final width = font.width(checkMark, size);
            final baseline = y + draw.height / 2 + font.capHeightAt(size) / 2;
            out.add(
              _Local(
                PlacedText(
                  block: id,
                  role: PlacedTextRole.check,
                  text: checkMark,
                  x: draw.x + (draw.width - width) / 2,
                  y: baseline,
                  type: checkMarkType,
                  file: file,
                  field: draw.key,
                ),
                y,
                y + draw.height,
              ),
            );
          }
        case FormRuleSpec():
          final y = draw.y + draw.hold.share * growth;
          out.add(
            _Local(
              PlacedRule(
                block: id,
                x0: draw.x0,
                x1: draw.x1,
                y: y,
                thickness: draw.thickness,
                gray: draw.gray,
              ),
              y,
              y + draw.thickness,
            ),
          );
        case FormSideSpec():
          out.add(
            _Local(
              PlacedUpright(
                block: id,
                side: true,
                x: draw.x,
                top: 0,
                bottom: height,
                thickness: draw.thickness,
                gray: draw.gray,
              ),
              0,
              height,
              clips: true,
            ),
          );
        case FormUprightSpec():
          final (top, bottom) = _ends(draw.top, draw.bottom, draw.hold, growth);
          out.add(
            _Local(
              PlacedUpright(
                block: id,
                side: false,
                x: draw.x,
                top: top,
                bottom: bottom,
                thickness: draw.thickness,
                gray: draw.gray,
              ),
              top,
              bottom,
              clips: true,
            ),
          );
        case FormBandSpec():
          final (top, bottom) = _ends(draw.top, draw.bottom, draw.hold, growth);
          out.add(
            _Local(
              PlacedBand(
                block: id,
                x0: draw.x0,
                x1: draw.x1,
                top: top,
                bottom: bottom,
                gray: draw.gray,
              ),
              top,
              bottom,
              clips: true,
            ),
          );
        case FormLogoSpec():
          out.add(
            _Local(
              PlacedLogo(
                block: id,
                x: draw.x,
                y: draw.y,
                width: draw.width,
                height: draw.height,
              ),
              draw.y,
              draw.y + draw.height,
            ),
          );
      }
    }
    return out;
  }

  /// A thing with two ends, after its block grew by [growth]: `stretch`
  /// keeps each end at its distance from its edge of the block; the rest
  /// move by their hold.
  (double, double) _ends(double top, double bottom, FormHold hold, double g) =>
      hold == FormHold.stretch
      ? (top, bottom + g)
      : (top + hold.share * g, bottom + hold.share * g);
}

/// [item] moved down by [dy].
PlacedItem _moved(PlacedItem item, double dy) => switch (item) {
  PlacedText() => PlacedText(
    block: item.block,
    role: item.role,
    text: item.text,
    x: item.x,
    y: item.y + dy,
    type: item.type,
    file: item.file,
    field: item.field,
  ),
  PlacedBlank() => PlacedBlank(
    block: item.block,
    key: item.key,
    x: item.x,
    y: item.y + dy,
    width: item.width,
    type: item.type,
    room: item.room,
    lines: item.lines,
  ),
  PlacedBox() => PlacedBox(
    block: item.block,
    key: item.key,
    option: item.option,
    x: item.x,
    y: item.y + dy,
    width: item.width,
    height: item.height,
    line: item.line,
    checked: item.checked,
  ),
  PlacedRule() => PlacedRule(
    block: item.block,
    x0: item.x0,
    x1: item.x1,
    y: item.y + dy,
    thickness: item.thickness,
    gray: item.gray,
  ),
  PlacedUpright() => PlacedUpright(
    block: item.block,
    side: item.side,
    x: item.x,
    top: item.top + dy,
    bottom: item.bottom + dy,
    thickness: item.thickness,
    gray: item.gray,
  ),
  PlacedBand() => PlacedBand(
    block: item.block,
    x0: item.x0,
    x1: item.x1,
    top: item.top + dy,
    bottom: item.bottom + dy,
    gray: item.gray,
  ),
  PlacedLogo() => PlacedLogo(
    block: item.block,
    x: item.x,
    y: item.y + dy,
    width: item.width,
    height: item.height,
  ),
};
