/// TPWD's wildlife management plan form, the PWD-885, as data (S14-1;
/// plan-reading design 6.3, D97, D99): its 556 fields with what each fills,
/// and where its printed wording and its boxes and blanks are on TPWD's
/// page.
///
/// Three readers share it: Word fields by [PlanFormField.number], PDF text
/// and scans by each field's [PlanFormField.anchor] and side. Pure Dart. The
/// parser is `core/catalog/plan_form_file.dart`.
library;

import '../activity.dart';
import '../practice_unit.dart';

/// What a field of the form is.
enum PlanFormFieldKind {
  /// A check box: a one-line text field with a border, ticked by typing a
  /// character in it.
  box,

  /// A blank to type in.
  blank,

  /// A one-point field holding Word's help text. It prints nothing and
  /// takes no answer.
  hidden,
}

/// Where a box or blank is, seen from its anchor.
enum AnchorSide {
  /// Left of its anchor: every box.
  left,

  /// Right of its anchor, on its line: most blanks.
  right,

  /// Under its anchor: a blank with its label printed over it.
  under,

  /// Over its anchor: a blank with its label below the line, as a
  /// signature's date has.
  over,
}

/// The app's fields an answer can fill, each named in the form's file by its
/// table and column.
enum PlanField {
  planStartYear('plan.startYear'),
  planEndYear('plan.endYear'),
  planTargetSpecies('plan.targetSpecies'),
  planPreparer('plan.preparer'),
  planActivities('plan.activities'),
  propertyName('property.name'),
  propertyCounty('property.county'),
  propertyAdditionalCounties('property.additionalCounties'),
  propertyTotalAcres('property.totalAcres'),
  propertyEcoregion('property.ecoregion'),
  propertyLocationDescription('property.locationDescription'),
  propertyLegalDescription('property.legalDescription'),
  propertyHighFence('property.highFence'),
  propertyHighFenceNote('property.highFenceNote'),
  accountNumber('account.accountNumber'),
  ownerName('owner.name'),
  ownerMailingStreet('owner.mailingStreet'),
  ownerMailingCity('owner.mailingCity'),
  ownerMailingState('owner.mailingState'),
  ownerMailingZip('owner.mailingZip'),
  ownerPhone('owner.phone'),

  /// The practice itself: its item's box is ticked.
  practiceCatalogKey('practice.catalogKey'),
  practiceTargetAmount('practice.targetAmount');

  const PlanField(this.column);

  /// The table and column, such as `property.totalAcres`.
  final String column;

  static final _byColumn = {for (final field in values) field.column: field};

  /// The field whose [PlanField.column] is [column], or null.
  static PlanField? fromColumn(String column) => _byColumn[column];
}

/// Which of a practice's words an answer is, shown beside the practice and
/// filling nothing.
enum PracticeWords {
  /// When it is done, shown beside its months.
  dates,

  /// The item's "Additional Information".
  notes,

  /// Anything else the item asks: a method, a species, a length.
  words,
}

/// What a field's answer is for: it fills the app's fields in [fill], or it
/// is [beside] a practice.
final class PlanFormTarget {
  const PlanFormTarget({
    this.fill = const [],
    this.option,
    this.unit,
    this.unitOnForm = true,
    this.beside,
    this.catalogKeys = const [],
  });

  /// The fields the answer goes in: one, or the two or three one blank
  /// holds (a city, state and ZIP code). Empty when it is [beside].
  final List<PlanField> fill;

  /// The value a tick stands for: a high fence's or an activity's stored
  /// name, or a species as the app writes it. Null for a blank and for a
  /// practice's box.
  final String? option;

  /// An amount's unit, its practice's own.
  final PracticeUnit? unit;

  /// Whether the form's wording says [unit]. False where it asks only for a
  /// "Size" or a "Length", so a number there may be in another unit.
  final bool unitOnForm;

  final PracticeWords? beside;

  /// The practices this answer speaks for, when they aren't simply its
  /// item's [PlanFormItem.catalogKeys]. Empty for the item's. An item with
  /// such answers is a practice for sure only when one of them names it.
  final List<String> catalogKeys;
}

/// A rectangle on a page: points from the page's top left on TPWD's page, or
/// any unit in a reader's own.
final class FormRect {
  const FormRect(this.left, this.top, this.right, this.bottom);

  final double left;
  final double top;
  final double right;
  final double bottom;

  double get width => right - left;
  double get height => bottom - top;

  @override
  bool operator ==(Object other) =>
      other is FormRect &&
      other.left == left &&
      other.top == top &&
      other.right == right &&
      other.bottom == bottom;

  @override
  int get hashCode => Object.hash(left, top, right, bottom);

  @override
  String toString() => 'FormRect($left, $top, $right, $bottom)';
}

/// A run of the form's own wording on TPWD's page: words on one line with no
/// field, tab or wide gap between them. The runs are in the Word file's
/// order, which on a line with columns isn't PDFium's.
final class PlanFormAnchor {
  const PlanFormAnchor({
    required this.id,
    required this.page,
    required this.text,
    required this.place,
  });

  /// Its number, from 1.
  final int id;

  /// The page it is on, from 1.
  final int page;

  final String text;

  /// The smallest rectangle around its letters as PDFium draws them, so
  /// its height is its letters', not its line's.
  final FormRect place;
}

/// One of the form's 556 fields.
final class PlanFormField {
  const PlanFormField({
    required this.number,
    required this.kind,
    required this.part,
    required this.key,
    required this.label,
    this.item,
    this.group,
    this.target,
    this.anchor,
    this.side,
    this.place,
  });

  /// Its place among the Word file's fields, from 1.
  final int number;

  final PlanFormFieldKind kind;

  /// Its part's key.
  final String part;

  /// Its item of Part VIII, or null outside it.
  final PlanFormItem? item;

  /// Its permanent key. In Part VIII it is the PWD-888's key for the same
  /// box or blank.
  final String key;

  /// The form's wording for it, as printed.
  final String label;

  /// What it is printed under, when its label alone doesn't say: "Seeding
  /// Method:" for "Broadcast".
  final String? group;

  /// What its answer is for. Null when the app has no field for it.
  final PlanFormTarget? target;

  /// The wording it sits beside. Null, as [side] and [place] are, only for
  /// a [PlanFormFieldKind.hidden] field.
  final PlanFormAnchor? anchor;

  final AnchorSide? side;

  /// On TPWD's page: a box's outer edges, or a blank's line of type, from
  /// where an answer starts to where its room ends.
  final FormRect? place;

  /// Where this field is on a page that has its anchor at [found]: the same
  /// distance from it, in units of the anchor's height. For a page that
  /// isn't tilted.
  FormRect placeBeside(FormRect found) {
    final from = anchor!.place;
    final to = place!;
    final scale = found.height / from.height;
    // A blank right of its anchor is measured from the anchor's end.
    final after = side == AnchorSide.right;
    final x = after ? found.right : found.left;
    final fromX = after ? from.right : from.left;
    return FormRect(
      x + (to.left - fromX) * scale,
      found.top + (to.top - from.top) * scale,
      x + (to.right - fromX) * scale,
      found.top + (to.bottom - from.top) * scale,
    );
  }
}

/// A heading of the form: one of its parts, or one of Part VIII's seven
/// activities.
final class PlanFormPart {
  const PlanFormPart({required this.key, required this.title});

  final String key;
  final String title;
}

/// One of Part VIII's 58 items: a practice's box and what goes with it, or
/// a row of methods for the items above it.
final class PlanFormItem {
  const PlanFormItem({
    required this.key,
    required this.part,
    required this.activity,
    required this.title,
    required this.catalogKeys,
    this.note,
  });

  final String key;
  final String part;
  final Activity activity;
  final String title;
  final String? note;

  /// The catalog practices its box can mean: one, or two or three to pick
  /// from. Empty for a row of methods, which has no box of its own.
  final List<String> catalogKeys;
}

/// One of TPWD's two files the form was read from.
final class PlanFormSource {
  const PlanFormSource({
    required this.name,
    required this.url,
    required this.sha256,
    required this.retrieved,
  });

  final String name;
  final String url;
  final String sha256;
  final DateTime retrieved;
}

/// The Word file's wording, by which a reader knows a document is this form
/// with its fields in place.
final class PlanFormShape {
  const PlanFormShape({required this.sha256, required this.wording});

  /// The SHA-256 of [wording], each entry as [comparableWording] gives it,
  /// joined with `|`.
  final String sha256;

  /// What is printed before each field, back to the field before it, and
  /// after the last: entry `n - 1` comes before field `n`.
  final List<String> wording;
}

/// [text] as wordings are compared: its letters a to z and digits,
/// lowercase. Spacing, punctuation and quotes differ between a `.doc`, a
/// `.docx`, a PDF and a scan of the same form; these don't.
String comparableWording(String text) =>
    text.toLowerCase().replaceAll(_notComparable, '');

final _notComparable = RegExp('[^a-z0-9]');

/// The form.
final class PlanForm {
  PlanForm({
    required this.version,
    required this.id,
    required this.number,
    required this.edition,
    required this.code,
    required this.name,
    required this.publisher,
    required this.title,
    required this.footer,
    required this.pages,
    required this.width,
    required this.height,
    required this.sources,
    required this.credit,
    required this.terms,
    required this.parts,
    required this.items,
    required this.anchors,
    required this.fields,
    required this.shape,
  });

  final int version;

  /// `pwd885`.
  final String id;

  /// "PWD 885-W7000".
  final String number;

  /// "07/08".
  final String edition;

  /// "PWD-885".
  final String code;

  final String name;
  final String publisher;

  /// The title's lines, on the first page. The PWD-888's differ.
  final List<String> title;

  /// What TPWD prints at the foot of every page before its number.
  final String footer;

  /// TPWD's pages, and their size in points.
  final int pages;
  final double width;
  final double height;

  /// TPWD's Word file and its PDF.
  final List<PlanFormSource> sources;

  final String credit;
  final String terms;
  final List<PlanFormPart> parts;
  final List<PlanFormItem> items;
  final List<PlanFormAnchor> anchors;

  /// In the Word file's order: field `n` is `fields[n - 1]`.
  final List<PlanFormField> fields;

  final PlanFormShape shape;

  late final Map<String, PlanFormField> _byKey = {
    for (final field in fields) field.key: field,
  };

  /// The field whose [PlanFormField.key] is [key], or null.
  PlanFormField? fieldByKey(String key) => _byKey[key];
}
