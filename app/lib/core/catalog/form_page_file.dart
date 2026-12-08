// The reader of the form file's `layout` (S06-10 AC14; design 6.4, "The
// file's names, format 1"; D6, D13, D16). Pure Dart with only relative
// imports, so the form's layout generator under `tool/` can import it
// through `form_file.dart`.
//
// Its tolerance (D16): a property it doesn't know is ignored; a drawn
// thing whose first name it doesn't know is skipped, and so is a footer
// item that is neither a text nor the page's number; a `hold`, `font` or
// `face` it doesn't know reads as `top`, `Arial` and `regular`; a blank
// without `room` has none (`layoutForm` reads it as one line's pitch). A
// block, or a drawn thing it knows, without its required numbers makes the
// file unreadable (a FormatException), and the bundled file is used (D13).
import '../domain/report/form_page_spec.dart';

/// Reads the form file's `layout` entry, [json].
FormPageSpec parseFormPageSpec(Object? json) {
  final layout = _object(json, 'layout');
  final page = _object(layout['page'], 'layout "page"');
  return FormPageSpec(
    page: FormPageBox(
      width: _number(page, 'width', 'layout "page"'),
      height: _number(page, 'height', 'layout "page"'),
      top: _number(page, 'top', 'layout "page"'),
      bottom: _number(page, 'bottom', 'layout "page"'),
    ),
    footer: [
      for (final (i, item) in _list(layout, 'footer', 'layout').indexed)
        ?_footerItem(_object(item, 'layout footer item $i')),
    ],
    blocks: [
      for (final (i, block) in _list(layout, 'blocks', 'layout').indexed)
        _block(_object(block, 'layout block $i')),
    ],
  );
}

FormFooterItem? _footerItem(Map<String, Object?> json) {
  const where = 'layout footer item';
  if (json['pageNumber'] == true) {
    return FormFooterItem.pageNumber(
      center: _number(json, 'center', where),
      y: _number(json, 'y', where),
      type: _type(json, where),
    );
  }
  final text = json['text'];
  if (text is! String) return null;
  return FormFooterItem.text(
    text: text,
    x: _number(json, 'x', where),
    y: _number(json, 'y', where),
    type: _type(json, where),
  );
}

FormBlockSpec _block(Map<String, Object?> json) {
  final id = json['id'];
  if (id is! String || id.isEmpty) {
    throw const FormatException('A layout block has no "id"');
  }
  final where = 'layout block $id';
  return FormBlockSpec(
    id: id,
    height: _number(json, 'height', where),
    basis: FormBasis.fromName(_name(json['basis'])),
    startsPage: json['startsPage'] == true,
    canSplit: json['canSplit'] == true,
    keepWithNext: json['keepWithNext'] == true,
    spaceBefore: json['spaceBefore'] == null
        ? 0
        : _number(json, 'spaceBefore', where),
    floating: json['floating'] != null && json['floating'] != false,
    draw: [
      for (final (i, item) in _list(json, 'draw', where).indexed)
        ?_drawn(_object(item, '$where draw item $i'), '$where draw item $i'),
    ],
  );
}

/// A drawn thing, by its first name; null for one this build doesn't know.
FormDrawSpec? _drawn(Map<String, Object?> json, String where) {
  final hold = FormHold.fromName(_name(json['hold']));
  if (json.containsKey('text')) {
    final text = json['text'];
    if (text is! String) throw FormatException('$where "text" is not text');
    return FormTextSpec(
      text: text,
      x: _number(json, 'x', where),
      y: _number(json, 'y', where),
      type: _type(json, where),
      hold: hold,
    );
  }
  if (json.containsKey('blank')) {
    return FormBlankSpec(
      key: _key(json, 'blank', where),
      x: _number(json, 'x', where),
      y: _number(json, 'y', where),
      width: _number(json, 'width', where),
      type: _type(json, where),
      hold: hold,
      room: json['room'] == null ? null : _number(json, 'room', where),
    );
  }
  if (json.containsKey('box')) {
    final option = json['option'];
    return FormBoxSpec(
      key: _key(json, 'box', where),
      option: option is String && option.isNotEmpty ? option : null,
      x: _number(json, 'x', where),
      y: _number(json, 'y', where),
      width: _number(json, 'width', where),
      height: _number(json, 'height', where),
      line: _number(json, 'line', where),
      hold: hold,
    );
  }
  if (json.containsKey('rule')) {
    final x = _pair(json, 'rule', where);
    return FormRuleSpec(
      x0: x.$1,
      x1: x.$2,
      y: _number(json, 'y', where),
      thickness: _number(json, 'thickness', where),
      gray: _number(json, 'gray', where),
      hold: hold,
    );
  }
  if (json.containsKey('side')) {
    return FormSideSpec(
      x: _number(json, 'side', where),
      thickness: _number(json, 'thickness', where),
      gray: _number(json, 'gray', where),
    );
  }
  if (json.containsKey('vrule')) {
    final y = _pair(json, 'y', where);
    return FormUprightSpec(
      x: _number(json, 'vrule', where),
      top: y.$1,
      bottom: y.$2,
      thickness: _number(json, 'thickness', where),
      gray: _number(json, 'gray', where),
      hold: hold,
    );
  }
  if (json.containsKey('band')) {
    final x = _pair(json, 'band', where);
    final y = _pair(json, 'y', where);
    return FormBandSpec(
      x0: x.$1,
      x1: x.$2,
      top: y.$1,
      bottom: y.$2,
      gray: _number(json, 'gray', where),
      hold: hold,
    );
  }
  if (json.containsKey('logo')) {
    final box = json['logo'];
    if (box is! List<Object?> || box.length != 4 || box.any((v) => v is! num)) {
      throw FormatException('$where "logo" must be [x, y, width, height]');
    }
    final v = [for (final n in box.cast<num>()) n.toDouble()];
    return FormLogoSpec(x: v[0], y: v[1], width: v[2], height: v[3]);
  }
  return null;
}

FormType _type(Map<String, Object?> json, String where) => FormType(
  FormFontFamily.fromName(_name(json['font'])),
  FormFontFace.fromName(_name(json['face'])),
  _number(json, 'size', where),
);

String? _name(Object? value) => value is String ? value : null;

String _key(Map<String, Object?> json, String name, String where) {
  final value = json[name];
  if (value is! String || value.isEmpty) {
    throw FormatException('$where "$name" must be a field key');
  }
  return value;
}

double _number(Map<String, Object?> json, String name, String where) {
  final value = json[name];
  if (value is! num || !value.isFinite) {
    throw FormatException('$where "$name" must be a number');
  }
  return value.toDouble();
}

(double, double) _pair(Map<String, Object?> json, String name, String where) {
  final value = json[name];
  if (value is! List<Object?> ||
      value.length != 2 ||
      value.any((v) => v is! num || !v.isFinite)) {
    throw FormatException('$where "$name" must be two numbers');
  }
  return ((value[0]! as num).toDouble(), (value[1]! as num).toDouble());
}

Map<String, Object?> _object(Object? value, String where) {
  if (value is! Map<String, Object?>) {
    throw FormatException('$where must be a JSON object');
  }
  return value;
}

List<Object?> _list(Map<String, Object?> json, String name, String where) {
  final value = json[name];
  if (value is! List<Object?>) {
    throw FormatException('$where "$name" must be a list');
  }
  return value;
}
