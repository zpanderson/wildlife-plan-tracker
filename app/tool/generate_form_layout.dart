// Writes the form file's `layout` (assets/forms/pwd_888.json) and the tests'
// reference table (test/support/forms/pwd_888_reference.json) from the
// measured file of TPWD's PWD-888,
// docs/design/data/forms/pwd-888-measured.json (S06-17 AC6, AC7; design
// 6.4 and 6.7).
//
// The measured file numbers the form's fields by their place among the
// Word file's 476 fields; the form file's `parts` (S06-2) give each of
// those numbers its key (`wordField`). This ties every box and blank the
// page draws to its key, and fails when a box or blank is drawn twice, not
// at all, or has no key.
//
// The reference table is the blank form flowed into pages by design 6.7's
// rules (`flowForm`): every item at its place on its page, page by page,
// with TPWD's footer. S06-10's `layoutForm` is held to it.
//
// Run it from app/ after measuring the form again (tool/forms/), and commit
// both files:
//
//   dart run tool/generate_form_layout.dart
//
// A unit test fails when the committed files aren't what this writes.
import 'dart:convert';
import 'dart:io';

import 'package:wildlife_plan_tracker/core/catalog/form_file.dart';

/// The measured file, relative to app/.
const formMeasuredFile = '../docs/design/data/forms/pwd-888-measured.json';

/// The form file, relative to app/.
const formFile = 'assets/forms/pwd_888.json';

/// The reference table, relative to app/.
const formReferenceFile = 'test/support/forms/pwd_888_reference.json';

void main() {
  File read(String path) => File.fromUri(Platform.script.resolve('../$path'));
  final out = generateFormLayout(
    read(formMeasuredFile).readAsStringSync(),
    read(formFile).readAsStringSync(),
  );
  // What the app reads must pass its own parser.
  parseFormDefinition(out.formFile);
  read(formFile).writeAsStringSync(out.formFile);
  final reference = read(formReferenceFile);
  reference.parent.createSync(recursive: true);
  reference.writeAsStringSync(out.reference);
  stdout.writeln(
    'Wrote $formFile (${out.blocks} blocks) and $formReferenceFile '
    '(${out.pages} pages)',
  );
}

/// What [generateFormLayout] writes.
final class FormLayoutOutput {
  const FormLayoutOutput({
    required this.formFile,
    required this.reference,
    required this.blocks,
    required this.pages,
  });

  /// The form file's text with its `layout`.
  final String formFile;

  /// The reference table's text.
  final String reference;

  final int blocks;
  final int pages;
}

/// A drawn field's key: the field's full key and, for one box of a
/// `choice`, its option.
typedef _FieldKey = ({String key, String? option});

/// The form file's text with its `layout` written from [measuredJson], and
/// the reference table.
FormLayoutOutput generateFormLayout(String measuredJson, String formJson) {
  final measured = jsonDecode(measuredJson) as Map<String, Object?>;
  final form = parseFormDefinition(formJson);
  final keys = <int, _FieldKey>{};
  for (final field in form.allFields) {
    final word = field.wordField;
    if (word != null) keys[word] = (key: field.fullKey, option: null);
    for (final option in field.options) {
      keys[option.wordField] = (key: field.fullKey, option: option.key);
    }
  }
  final measuredBlocks = (measured['blocks']! as List<Object?>)
      .cast<Map<String, Object?>>();
  final drawn = <int>{};
  final blocks = <Map<String, Object?>>[];
  for (final b in measuredBlocks) {
    final draw = <Map<String, Object?>>[];
    for (final item
        in (b['draw']! as List<Object?>).cast<Map<String, Object?>>()) {
      draw.add(_layoutItem(item, keys, drawn));
    }
    blocks.add({
      'id': 'b${b['n']}',
      'height': b['height'],
      'basis': b['basis'],
      'startsPage': b['startsPage'],
      'canSplit': b['canSplit'],
      if (b['keepWithNext'] == true) 'keepWithNext': true,
      if (b['spaceBefore'] != null) 'spaceBefore': b['spaceBefore'],
      if (b['floating'] != null) 'floating': true,
      'draw': draw,
    });
  }
  final missing = keys.keys.where((n) => !drawn.contains(n)).toList()..sort();
  if (missing.isNotEmpty) {
    throw StateError('Fields with a key the page never draws: $missing');
  }
  final page = measured['page']! as Map<String, Object?>;
  final footer = (measured['footer']! as List<Object?>)
      .cast<Map<String, Object?>>();
  final layout = <String, Object?>{
    'page': page,
    'footer': footer,
    'blocks': blocks,
  };
  final flowed = flowForm(blocks);
  final pages = flowed.map((b) => b.page).reduce((a, b) => a > b ? a : b);
  return FormLayoutOutput(
    formFile: _withLayout(formJson, layout),
    reference: _reference(measured, blocks, flowed, footer, pages),
    blocks: blocks.length,
    pages: pages,
  );
}

Map<String, Object?> _layoutItem(
  Map<String, Object?> item,
  Map<int, _FieldKey> keys,
  Set<int> drawn,
) {
  final out = Map<String, Object?>.of(item);
  for (final kind in const ['box', 'blank']) {
    final n = item[kind];
    if (n == null) continue;
    final key = keys[n as int];
    if (key == null) {
      throw StateError('Word field $n is drawn as a $kind but has no key');
    }
    if (!drawn.add(n)) throw StateError('Word field $n is drawn twice');
    out[kind] = key.key;
    if (key.option != null) {
      final rest = Map<String, Object?>.of(out)..remove(kind);
      return {kind: key.key, 'option': key.option, ...rest};
    }
  }
  out.remove('stroke');
  return out;
}

/// Where a block goes when the form is flowed into pages.
final class FlowedBlock {
  const FlowedBlock(this.page, this.top);

  /// The page, from 1.
  final int page;

  /// Its top on the page, in points.
  final double top;
}

/// The text area's top and bottom (design 6.7, rule 1).
const formTextTop = 72.0;
const formTextBottom = 720.0;

/// Flows [blocks] (the layout's blocks) into pages by design 6.7's rules,
/// for the blank form:
///
/// 1. The text area runs from 72 to 720 pt down the page.
/// 2. A block that starts a page always starts one.
/// 3. Otherwise a block goes on the current page when all of it fits, and
///    starts the next page when it doesn't; a block that stays with the
///    next moves with it, and a floating row stays with the block after
///    it.
/// 4. (A block that may split divides between lines: the blank form has
///    none that doesn't fit, and this throws if one doesn't.)
/// 5. A paragraph's space before it is dropped at the top of a page, as
///    Word does (TPWD's PDF of the PWD-885: "Part IV" at the top of its
///    page 2).
///
/// And one more, for the form's end (rule 7, checked before rule 2):
/// blocks at the end of the form that draw nothing (the paragraph holding
/// two one-point fields after TPWD's notice) never open a page of their
/// own, not even one that starts a page.
List<FlowedBlock> flowForm(List<Map<String, Object?>> blocks) {
  double h(int k, {required bool atTop}) {
    final b = blocks[k];
    final height = (b['height']! as num).toDouble();
    final before = (b['spaceBefore'] as num?)?.toDouble() ?? 0;
    return atTop ? height - before : height;
  }

  bool keeps(int k) =>
      blocks[k]['keepWithNext'] == true || blocks[k]['floating'] == true;
  bool empty(int k) => (blocks[k]['draw']! as List<Object?>).isEmpty;
  var lastDrawing = blocks.length - 1;
  while (lastDrawing > 0 && empty(lastDrawing)) {
    lastDrawing--;
  }

  final out = <FlowedBlock>[];
  var page = 1;
  var y = formTextTop;
  for (var k = 0; k < blocks.length; k++) {
    final b = blocks[k];
    final trailing = k > lastDrawing;
    // Rule 2, and the form's-end rule: a block after the last that draws
    // never starts a page, as `layoutForm` (design 6.7, rule 7).
    if (b['startsPage'] == true && y > formTextTop && !trailing) {
      page++;
      y = formTextTop;
    }
    final group = [k];
    while (keeps(group.last) &&
        group.last + 1 < blocks.length &&
        blocks[group.last + 1]['startsPage'] != true) {
      group.add(group.last + 1);
    }
    var need = 0.0;
    for (final (i, j) in group.indexed) {
      need += h(j, atTop: y == formTextTop && i == 0);
    }
    if (!trailing && y + need > formTextBottom + 0.01 && y > formTextTop) {
      page++;
      y = formTextTop;
    }
    final height = h(k, atTop: y == formTextTop);
    if (!trailing && y + height > formTextBottom + 0.01) {
      throw StateError('Block ${b['id']} is taller than a page');
    }
    out.add(FlowedBlock(page, double.parse(y.toStringAsFixed(2))));
    y += height;
  }
  return out;
}

/// A layout block without its labels' `words`: where TPWD's PDF starts each
/// word of a label is for the reference table only (S06-10 AC2), not a
/// name of the form file.
Map<Object?, Object?> _withoutWords(Map<Object?, Object?> block) => {
  ...block,
  'draw': [
    for (final item in block['draw']! as List<Object?>)
      {...item! as Map<Object?, Object?>}..remove('words'),
  ],
};

String _withLayout(String formJson, Map<String, Object?> layout) {
  final text = StringBuffer()
    ..write('  "layout": {\n')
    ..write('    "page": ${jsonEncode(layout['page'])},\n')
    ..write('    "footer": [\n');
  final footer = layout['footer']! as List<Object?>;
  for (final (i, item) in footer.indexed) {
    text.write('      ${jsonEncode(item)}');
    text.write(i == footer.length - 1 ? '\n' : ',\n');
  }
  text.write('    ],\n    "blocks": [\n');
  final blocks = layout['blocks']! as List<Object?>;
  for (final (i, block) in blocks.indexed) {
    text.write('      ${jsonEncode(_withoutWords(block! as Map))}');
    text.write(i == blocks.length - 1 ? '\n' : ',\n');
  }
  text.write('    ]\n  },\n');
  const partsLine = '\n  "parts": [';
  final parts = formJson.indexOf(partsLine);
  if (parts < 0) throw StateError('The form file has no "parts" line');
  const layoutLine = '\n  "layout": {';
  final start = formJson.indexOf(layoutLine);
  final before = formJson.substring(0, start < 0 ? parts : start);
  return '$before\n$text${formJson.substring(parts + 1)}';
}

String _reference(
  Map<String, Object?> measured,
  List<Map<String, Object?>> blocks,
  List<FlowedBlock> flowed,
  List<Map<String, Object?>> footer,
  int pages,
) {
  double r2(num v) => double.parse(v.toStringAsFixed(2));
  final out = StringBuffer()
    ..write('{"format":1,\n')
    ..write(
      '"about":${jsonEncode('The blank PWD-888 as TPWD prints it, page by page: '
      'every label, blank, box, rule, side border, band and the logo at '
      'its place on its page, and TPWD\'s footer (design 6.7). A label '
      'of a measured block also gives where TPWD\'s PDF starts each of its '
      'words ("words"); a blank gives its "room", and an item that '
      'stretches with its block says so (S06-19). Written '
      'by tool/generate_form_layout.dart from '
      'docs/design/data/forms/pwd-888-measured.json; do not edit by '
      'hand. Items of a block whose basis is "computed" rest on the '
      'height rule, not on a page of TPWD\'s (S06-17 AC3, AC8).')},\n',
    )
    ..write(
      '"source":${jsonEncode({
        'sha256': (measured['source']! as Map)['sha256'],
        'measuredOn': [for (final s in measured['measuredOn']! as List<Object?>) (s! as Map)['sha256']],
      })},\n',
    )
    ..write('"pageCount":$pages,\n')
    ..write('"pages":[\n');
  for (var p = 1; p <= pages; p++) {
    final onPage = [
      for (var k = 0; k < blocks.length; k++)
        if (flowed[k].page == p) k,
    ];
    final items = <Map<String, Object?>>[];
    var bottom = formTextTop;
    var drawnBottom = formTextTop;
    for (final k in onPage) {
      final b = blocks[k];
      final top = flowed[k].top;
      final atTop = top == formTextTop;
      final before = atTop ? (b['spaceBefore'] as num?)?.toDouble() ?? 0 : 0;
      final origin = top - before;
      final height = (b['height']! as num).toDouble();
      bottom = origin + height;
      if ((b['draw']! as List<Object?>).isNotEmpty) {
        drawnBottom = origin + height;
      }
      for (final item
          in (b['draw']! as List<Object?>).cast<Map<String, Object?>>()) {
        items.add(_placed(item, b['id']! as String, origin, height, r2));
      }
    }
    for (final item in footer) {
      if (item['pageNumber'] == true) {
        items.add({...item, 'text': '$p', 'block': 'footer'});
      } else {
        items.add({...item, 'block': 'footer'});
      }
    }
    out.write('{"page":$p,');
    out.write(
      '"blocks":${jsonEncode([
        for (final k in onPage) {'id': blocks[k]['id'], 'top': flowed[k].top, 'basis': blocks[k]['basis']},
      ])},\n',
    );
    out.write(
      '"contentBottom":${r2(bottom)},"drawnBottom":${r2(drawnBottom)},\n'
      '"items":[\n',
    );
    for (final (i, item) in items.indexed) {
      out.write(jsonEncode(item));
      out.write(i == items.length - 1 ? '\n' : ',\n');
    }
    out.write(p == pages ? ']}\n' : ']},\n');
  }
  out.write(']}\n');
  return out.toString();
}

/// A layout item at its place on the page: x across the page as it was;
/// y from the page's top. A blank keeps its `room`, and an item that
/// stretches with its block keeps `"hold": "stretch"` (S06-19); no other
/// `hold` is kept, as the blank form doesn't grow.
Map<String, Object?> _placed(
  Map<String, Object?> item,
  String block,
  double top,
  double height,
  double Function(num) r2,
) {
  final out = <String, Object?>{...item, 'block': block};
  if (out['hold'] != 'stretch') out.remove('hold');
  if (item.containsKey('side')) {
    out['y'] = [r2(top), r2(top + height)];
  } else if (item['y'] is List) {
    final y = (item['y']! as List<Object?>).cast<num>();
    out['y'] = [r2(top + y[0]), r2(top + y[1])];
  } else if (item.containsKey('logo')) {
    final box = (item['logo']! as List<Object?>).cast<num>();
    out['logo'] = [box[0], r2(top + box[1]), box[2], box[3]];
  } else if (item['y'] is num) {
    out['y'] = r2(top + (item['y']! as num));
  }
  return out;
}
