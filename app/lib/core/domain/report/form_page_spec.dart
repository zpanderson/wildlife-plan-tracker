/// The form file's `layout`: TPWD's page as measured (S06-10 AC14, S06-17,
/// S06-19; design 6.4, "The file's names, format 1"; D6, D13, D16, D49).
///
/// What the file says, as domain types: the page and its text area,
/// TPWD's footer, and the form's blocks from top to bottom, each with what
/// it draws placed from the block's top left. `layoutForm` flows them into
/// pages. The parser is `core/catalog/form_page_file.dart`.
library;

/// How Word names a typeface (design 6.4). The app prints each in a
/// bundled file (`fontFileFor`, design 6.7). A name this build doesn't know
/// reads as [arial] (D16).
enum FormFontFamily {
  arial('Arial'),
  timesNewRoman('Times New Roman');

  const FormFontFamily(this.wordName);

  /// The name as the form file spells it.
  final String wordName;

  /// The family the file names [name], or [arial].
  static FormFontFamily fromName(String? name) => switch (name) {
    'Times New Roman' => timesNewRoman,
    _ => arial,
  };
}

/// A typeface's face (design 6.4). A name this build doesn't know reads as
/// [regular] (D16).
enum FormFontFace {
  regular,
  bold,
  italic,
  boldItalic;

  /// The face the file names [name], or [regular].
  static FormFontFace fromName(String? name) =>
      values.asNameMap()[name] ?? regular;
}

/// The type a label, a blank or a footer item is set in, as Word names it.
final class FormType {
  const FormType(this.family, this.face, this.size);

  final FormFontFamily family;
  final FormFontFace face;

  /// The nominal size, in points.
  final double size;

  @override
  bool operator ==(Object other) =>
      other is FormType &&
      other.family == family &&
      other.face == face &&
      other.size == size;

  @override
  int get hashCode => Object.hash(family, face, size);

  @override
  String toString() => '${family.wordName} ${face.name} $size';
}

/// What a drawn thing holds to when its block grows (design 6.4, 6.7). A
/// name this build doesn't know reads as [top] (D16).
enum FormHold {
  /// It keeps its distance from the block's top.
  top,

  /// It moves down by half the growth (Word's vertically centered cell).
  center,

  /// It keeps its distance from the block's bottom.
  bottom,

  /// Its top end keeps its distance from the block's top and its bottom
  /// end from the block's bottom (an upright rule, a band).
  stretch;

  /// The hold the file names [name], or [top].
  static FormHold fromName(String? name) => values.asNameMap()[name] ?? top;

  /// How far down it moves, as a share of its block's growth: 0 for [top]
  /// (and [stretch]'s top end), ½ for [center], 1 for [bottom].
  double get share => switch (this) {
    top || stretch => 0,
    center => 0.5,
    bottom => 1,
  };
}

/// The page and its text area, in points from the page's top left.
final class FormPageBox {
  const FormPageBox({
    required this.width,
    required this.height,
    required this.top,
    required this.bottom,
  });

  final double width;
  final double height;

  /// Where the text area starts down the page (72).
  final double top;

  /// Where it ends (720).
  final double bottom;

  /// The text area's height.
  double get textHeight => bottom - top;
}

/// One of TPWD's footer items: a text at [x], or the page's number centered
/// on [center]; [y] is its baseline.
final class FormFooterItem {
  const FormFooterItem.text({
    required String this.text,
    required double this.x,
    required this.y,
    required this.type,
  }) : pageNumber = false,
       center = null;

  const FormFooterItem.pageNumber({
    required double this.center,
    required this.y,
    required this.type,
  }) : pageNumber = true,
       text = null,
       x = null;

  final bool pageNumber;
  final String? text;
  final double? x;
  final double? center;
  final double y;
  final FormType type;
}

/// Where a block's numbers came from (design 5.7, 6.4): measured on
/// TPWD's PDF, or computed by the height rule. A name this build doesn't
/// know reads as [computed].
enum FormBasis {
  measured,
  computed;

  static FormBasis fromName(String? name) =>
      name == 'measured' ? measured : computed;
}

/// One block of the form: a table row, or a paragraph outside a table.
final class FormBlockSpec {
  FormBlockSpec({
    required this.id,
    required this.height,
    required this.basis,
    required this.startsPage,
    required this.canSplit,
    required this.keepWithNext,
    required this.spaceBefore,
    required this.floating,
    required List<FormDrawSpec> draw,
  }) : draw = List.unmodifiable(draw);

  /// `b1` to `b328`.
  final String id;

  /// Its height on the blank form, in points (0 for a floating row).
  final double height;

  final FormBasis basis;

  /// One of the four rows the Word file starts on a new page.
  final bool startsPage;

  /// Whether it may divide across a page end.
  final bool canSplit;

  /// Whether it goes on the page its next block goes on.
  final bool keepWithNext;

  /// Space above it, dropped when it starts a page (design 6.7, rule 6).
  final double spaceBefore;

  /// A row Word positions beside the block after it: it takes no height,
  /// stays with that block and is placed from its top.
  final bool floating;

  /// What it draws, in paint order.
  final List<FormDrawSpec> draw;
}

/// A drawn thing of a block, placed from the block's top left: x across the
/// page, y down from the block's top.
sealed class FormDrawSpec {
  const FormDrawSpec();
}

/// A label: [y] is its baseline.
final class FormTextSpec extends FormDrawSpec {
  const FormTextSpec({
    required this.text,
    required this.x,
    required this.y,
    required this.type,
    required this.hold,
  });

  final String text;
  final double x;
  final double y;
  final FormType type;
  final FormHold hold;
}

/// A blank: where a field's answer starts ([x], its baseline [y]), the
/// [width] it may fill, its type, and its [room] (S06-19), the height its
/// answer may take before the row grows; null when the file doesn't say,
/// which reads as one line's pitch (design 6.4).
final class FormBlankSpec extends FormDrawSpec {
  const FormBlankSpec({
    required this.key,
    required this.x,
    required this.y,
    required this.width,
    required this.type,
    required this.hold,
    required this.room,
  });

  /// The field's full key.
  final String key;
  final double x;
  final double y;
  final double width;
  final FormType type;
  final FormHold hold;
  final double? room;
}

/// A box: its field's full key, and for a `choice` which [option] it is;
/// its top left corner, size and line.
final class FormBoxSpec extends FormDrawSpec {
  const FormBoxSpec({
    required this.key,
    required this.option,
    required this.x,
    required this.y,
    required this.width,
    required this.height,
    required this.line,
    required this.hold,
  });

  final String key;
  final String? option;
  final double x;
  final double y;
  final double width;
  final double height;
  final double line;
  final FormHold hold;
}

/// A level rule from [x0] to [x1]; [y] is its top.
final class FormRuleSpec extends FormDrawSpec {
  const FormRuleSpec({
    required this.x0,
    required this.x1,
    required this.y,
    required this.thickness,
    required this.gray,
    required this.hold,
  });

  final double x0;
  final double x1;
  final double y;
  final double thickness;
  final double gray;
  final FormHold hold;
}

/// A side border at [x]: from the block's top to its bottom, always.
final class FormSideSpec extends FormDrawSpec {
  const FormSideSpec({
    required this.x,
    required this.thickness,
    required this.gray,
  });

  final double x;
  final double thickness;
  final double gray;
}

/// An upright rule at [x] from [top] to [bottom].
final class FormUprightSpec extends FormDrawSpec {
  const FormUprightSpec({
    required this.x,
    required this.top,
    required this.bottom,
    required this.thickness,
    required this.gray,
    required this.hold,
  });

  final double x;
  final double top;
  final double bottom;
  final double thickness;
  final double gray;
  final FormHold hold;
}

/// A shaded band from [x0] to [x1] and from [top] to [bottom].
final class FormBandSpec extends FormDrawSpec {
  const FormBandSpec({
    required this.x0,
    required this.x1,
    required this.top,
    required this.bottom,
    required this.gray,
    required this.hold,
  });

  final double x0;
  final double x1;
  final double top;
  final double bottom;
  final double gray;
  final FormHold hold;
}

/// TPWD's logo: its box.
final class FormLogoSpec extends FormDrawSpec {
  const FormLogoSpec({
    required this.x,
    required this.y,
    required this.width,
    required this.height,
  });

  final double x;
  final double y;
  final double width;
  final double height;
}

/// The form file's `layout`.
final class FormPageSpec {
  FormPageSpec({
    required this.page,
    required List<FormFooterItem> footer,
    required List<FormBlockSpec> blocks,
  }) : footer = List.unmodifiable(footer),
       blocks = List.unmodifiable(blocks);

  final FormPageBox page;
  final List<FormFooterItem> footer;
  final List<FormBlockSpec> blocks;
}
