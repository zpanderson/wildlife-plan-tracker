/// TPWD's annual report form as data (S06-2; design 6.4, 7; D13, D39, D49):
/// what the form asks, part by part, item by item and field by field, in
/// TPWD's order and words, each field with a permanent key (D6).
///
/// Pure Dart: `layoutForm` (S06-10) and the year's report (S06-5) read
/// these types in the domain. The parser is `core/catalog/form_file.dart`.
library;

import '../activity.dart';
import 'form_page_spec.dart';

/// The longest `text` answer, in user-perceived characters (design 6.4).
const formTextMaxLength = 200;

/// The longest `longText` answer, in user-perceived characters.
const formLongTextMaxLength = 2000;

/// A key: segments of lowercase letters, digits, `_` and `-`, joined with
/// dots (design 6.4).
final _formKey = RegExp(r'^[a-z0-9_-]+(\.[a-z0-9_-]+)*$');

/// Whether [key] is a well-formed form key: lowercase letters, digits, `_`,
/// `-` and dots, with no empty segment. The form's parser and the answers'
/// validations (S06-4) both read keys with it.
bool isWellFormedFormKey(String key) => _formKey.hasMatch(key);

/// The segment after the form's id that starts an `item_for` answer,
/// `pwd888.item_for.<catalogKey>.<itemKey>` (design 6.4, 6.6; Q228). It is
/// reserved: no part or item key is, or starts with, it.
const itemForSegment = 'item_for';

/// Whether [key], a part's or an item's key, is reserved for the answers
/// (it is, or starts with, [itemForSegment]): the parser refuses it.
bool isReservedFormKey(String key) => key.startsWith(itemForSegment);

/// What kind of field a form field is (design 6.4). The kinds can grow
/// (D16): a kind this build doesn't know is [unknown], shown as its label
/// and left for the user.
enum FormFieldKind {
  /// One of the form's boxes: checked or not.
  check,

  /// One of the form's blanks, up to [formTextMaxLength] characters.
  text,

  /// A blank for a longer answer, up to [formLongTextMaxLength].
  longText,

  /// One of several boxes, such as Yes or No: a box for each option.
  choice,

  /// A kind this build doesn't know ([FormFieldDef.kindName] keeps its name).
  unknown;

  /// The kind stored as [name] in the form's file, or [unknown].
  static FormFieldKind fromName(String name) => switch (name) {
    'check' => check,
    'text' => text,
    'longText' => longText,
    'choice' => choice,
    _ => unknown,
  };
}

/// The fill rules this build knows (design 6.6). A rule's name is a wire
/// format of the form's file: never renamed or given a new meaning.
enum FillRuleName {
  /// Checked when the item's practices have work in the year, or a done
  /// mark; with `catalogKeys`, only those practices' work counts.
  workLogged,

  /// The year's total for the item's practices in `unit`.
  loggedAmount,

  /// The dates of the item's practices' work.
  workDates,

  /// The `number`th of those dates (1 is the first).
  workDate,

  /// How many features of `featureType` were on the year's map.
  featureCount,

  /// Checked when any feature of `featureType` was on the year's map: the
  /// box beside a [featureCount].
  featureAny,

  /// "3 entries, 42.5 acres, … See Work by activity."; with `scope`
  /// `activity`, for every practice of the part's activity.
  workSummary,

  /// Part II: checked when anything under `activity` is checked.
  anyChecked,

  /// Part I: the report's year.
  year,

  /// Part I: the property's appraisal accounts.
  accounts,

  /// Part I: the owners' names.
  ownerNames,

  /// Part I: the first owner's street.
  ownerStreet,

  /// Part I: the first owner's city, state and ZIP.
  ownerCityStateZip,

  /// Part I: the first owner's phone.
  ownerPhone,

  /// Part I: the tract's name.
  propertyName,

  /// Part I: the majority county.
  propertyCounty,

  /// Part I: the additional counties' names.
  propertyAdditionalCounties,

  /// Part V: the package's sections with their counts.
  attachments,

  /// Census (S07-14; design 6.7): the species the item's surveys counted,
  /// most first ("White-tailed deer, Feral hog").
  censusSpecies,

  /// Census: the item's counts' route lengths ("7.70 miles"; with several
  /// routes, each by name).
  routeLength,

  /// Census: the item's counts' visible acres ("420.00 visible acres").
  routeVisibility,

  /// Census: the item's records, summed up with their figures ("3 counts,
  /// … See Census."); with no census record behind the item,
  /// [workSummary]'s sentence.
  censusSummary,

  /// Census: checked when one of the item's observations was made from
  /// `from` (an `observed_from` word).
  observedFrom,

  /// Census: checked when one of the item's harvest records has `what`:
  /// `deer`, `gameBirds` (a species' form box), `age`, `weight`, `sex`,
  /// `antlerData` or `harvestDate`.
  harvestHas,

  // What entries say about their work (S10-3; log-details.md 6.3). Each
  // reads the entries of the item's work, or of `catalogKeys`' practices
  // when it names them, and only those that meet `when`.

  /// Checked when an entry chose one of `options` in one of `details`; with
  /// no `options`, when one has an answer at all.
  detailChecked,

  /// Each different answer to `details` once, joined with "; ".
  detailText,

  /// A Yes or No box pair: yes when any entry says yes to `detail`.
  detailChoice,

  /// The numbers of `detail`, added.
  detailSum,

  /// One phrase per entry with an answer to `detail`, its amount and date
  /// after it as `with` says.
  detailEach,

  /// The entries' amounts in `unit`, added.
  amountWhere,

  /// The largest of the year's totals of the item's practices in `unit`:
  /// the size of something that stands, worked on under several practices.
  largestAmount,

  /// The places the item's work was at, each once whatever the practices
  /// (S13-2; map-work.md 4.4). With `unit`, what they measure, of the
  /// entries whose amount is their places; never less than
  /// [largestAmount], which it is when none is. With `featureType`, how
  /// many places of that type the entries name.
  placesAmount,

  /// The species the boxes on the year's map are for, each once (S17-8).
  boxTargetSpecies;

  /// The rule stored as [name], or null when this build doesn't know it.
  static FillRuleName? fromName(String name) => values.asNameMap()[name];
}

/// A rule's `when`: only the entries whose answer to [detail] has one of
/// [options].
final class FillCondition {
  FillCondition({required this.detail, required Iterable<String> options})
    : options = List.unmodifiable(options);

  final String detail;
  final List<String> options;
}

/// A field's `fill` rule as the file gives it. A rule this build doesn't
/// know has a null [known] and fills nothing (design 6.4, D16).
final class FillRule {
  const FillRule({
    required this.name,
    this.known,
    this.unit,
    this.number,
    this.featureType,
    this.activity,
    this.catalogKeys = const [],
    this.scope,
    this.from,
    this.what,
    this.details = const [],
    this.options = const [],
    this.when,
    this.withAmount = false,
    this.withDate = false,
    this.withNestBoxChecks = false,
  });

  /// The rule's name as stored.
  final String name;

  /// The rule, when this build knows it.
  final FillRuleName? known;

  /// The unit of `loggedAmount`, `largestAmount`, `amountWhere` and
  /// `placesAmount`, as a `PracticeUnit` name (`acres`, `miles`).
  final String? unit;

  /// `workDate`'s place among the dates, from 1.
  final int? number;

  /// The map feature type of `featureCount`, `featureAny` and
  /// `placesAmount`, as a `MapFeatureType` name.
  final String? featureType;

  /// `anyChecked`'s activity.
  final Activity? activity;

  /// `workLogged`'s practices, when only some of the item's count; the
  /// practices a detail rule reads, whatever item they are in.
  final List<String> catalogKeys;

  /// `workSummary`'s scope: null for the item's practices, `activity` for
  /// every practice of the part's activity.
  final String? scope;

  /// `observedFrom`'s place, as an `observed_from` word (`feeder`).
  final String? from;

  /// `harvestHas`'s datum (`deer`, `age`, `antlerData`, …).
  final String? what;

  /// The detail keys a detail rule reads (`brush.method`): one for all but
  /// `detailChecked` and `detailText`.
  final List<String> details;

  /// `detailChecked`'s option keys; empty for any answer.
  final List<String> options;

  /// Which entries a detail rule or `amountWhere` reads; null for all.
  final FillCondition? when;

  /// `detailEach`'s `with`: whether each phrase has the entry's amount, and
  /// its date.
  final bool withAmount;
  final bool withDate;

  /// Whether the dates of the item's nest box checks follow (S17-8).
  final bool withNestBoxChecks;

  @override
  String toString() => 'FillRule($name)';
}

/// One option of a `choice` field: its own box. The stored answer is the
/// option's [key] (Q228's assumption), permanent like a field key.
final class FormOption {
  const FormOption({
    required this.key,
    required this.label,
    required this.wordField,
  });

  final String key;
  final String label;

  /// Its box's place among the Word file's 476 fields (1 to 476).
  final int wordField;

  @override
  String toString() => 'FormOption($key)';
}

/// One field of an item: a box, a blank, a choice of boxes, or a kind this
/// build doesn't know. Fields can hold fields (a box with its details).
final class FormFieldDef {
  const FormFieldDef({
    required this.key,
    required this.fullKey,
    required this.kind,
    required this.kindName,
    this.label,
    this.group,
    this.wordField,
    this.options = const [],
    this.carry = false,
    this.fill,
    this.fields = const [],
  });

  /// The field's own segment, such as `grubber`.
  final String key;

  /// The answer's key: the form, the item and the field, joined with dots,
  /// such as `pwd888.habitat.brush_management.mechanical.grubber`.
  final String fullKey;

  final FormFieldKind kind;

  /// The kind as the file names it (kept for a kind this build doesn't
  /// know).
  final String kindName;

  /// TPWD's words beside the field; null when the form prints none (the
  /// item's title or the field it belongs to says what it is).
  final String? label;

  /// TPWD's heading over a set of fields, such as "Seeding Method:", shown
  /// once before the first field that has it.
  final String? group;

  /// A box's or blank's place among the Word file's 476 fields (1 to 476);
  /// null for a `choice` (its options have theirs).
  final int? wordField;

  /// A `choice` field's options, in the form's order.
  final List<FormOption> options;

  /// Whether "Start from last year" copies the answer (design 6.6).
  final bool carry;

  /// The rule that proposes the app's value; null for none.
  final FillRule? fill;

  /// The fields under this one.
  final List<FormFieldDef> fields;

  /// The longest answer this field takes, in user-perceived characters:
  /// null for a box or a choice, and for a kind this build doesn't know.
  int? get maxLength => switch (kind) {
    FormFieldKind.text => formTextMaxLength,
    FormFieldKind.longText => formLongTextMaxLength,
    _ => null,
  };

  @override
  String toString() => 'FormFieldDef($fullKey)';
}

/// What an entry says to be placed in an item (S10-3; D87; log-details.md
/// 6.5): [option] chosen in [detail].
final class ItemPlace {
  const ItemPlace({required this.detail, required this.option});

  final String detail;
  final String option;
}

/// One item of a part: a practice line of Part IV, or a part's own lines.
final class FormItem {
  const FormItem({
    required this.key,
    required this.title,
    this.note,
    this.catalogKeys = const [],
    this.placeBy,
    this.fields = const [],
  });

  /// Such as `habitat.brush_management` (design 7).
  final String key;

  /// TPWD's title for the item, such as "Brush Management.".
  final String title;

  /// TPWD's instruction printed with the item, if any.
  final String? note;

  /// The catalog practices this item stands for (the catalog-to-form
  /// mapping, P5). A practice in several items' lists may belong in any of
  /// them (design 6.6).
  final List<String> catalogKeys;

  /// The answer that places an entry in this item, for one that shares its
  /// practices with other items; null otherwise.
  final ItemPlace? placeBy;

  final List<FormFieldDef> fields;

  @override
  String toString() => 'FormItem($key)';
}

/// One part of the form: Part I to III, Part IV's heading, one of Part
/// IV's seven activities, or Part V.
final class FormPart {
  const FormPart({
    required this.key,
    required this.title,
    this.activity,
    this.note,
    this.items = const [],
  });

  final String key;
  final String title;

  /// The activity of one of Part IV's seven parts.
  final Activity? activity;

  /// TPWD's instruction printed under the title, if any.
  final String? note;

  final List<FormItem> items;

  @override
  String toString() => 'FormPart($key)';
}

/// Where the form comes from and on what terms (D13, D39).
final class FormSource {
  const FormSource({
    required this.name,
    required this.publisher,
    required this.title,
    required this.code,
    required this.url,
    required this.sha256,
    required this.retrieved,
    required this.credit,
    required this.terms,
  });

  /// "Texas Parks and Wildlife Department: Wildlife Management Annual
  /// Report (PWD-888)".
  final String name;

  /// "Texas Parks and Wildlife Department".
  final String publisher;

  /// The form's title, "Wildlife Management Annual Report".
  final String title;

  /// The form's short name, "PWD-888".
  final String code;

  /// The address the source file was fetched from.
  final String url;

  /// The source file's SHA-256, in lowercase hex.
  final String sha256;

  /// The date it was retrieved, as a date-only UTC value.
  final DateTime retrieved;

  /// TPWD's credit line for its wording ("Information courtesy …").
  final String credit;

  /// TPWD's terms, as read.
  final String terms;
}

/// TPWD's logo as the form prints it: the picture inside TPWD's Word file,
/// shipped unchanged (O63). Drawn only on the form's first page.
final class FormLogo {
  const FormLogo({
    required this.asset,
    required this.sha256,
    required this.width,
    required this.height,
    required this.from,
    required this.credit,
  });

  /// The asset's path; the only place the app learns it (S06-2 AC6).
  final String asset;
  final String sha256;
  final int width;
  final int height;

  /// Where the picture came from.
  final String from;

  /// TPWD's credit line for artwork ("Artwork courtesy …").
  final String credit;
}

/// The form: its number, revision, source and terms, its logo if it
/// carries one, and its parts in order.
final class FormDefinition {
  FormDefinition({
    required this.format,
    required this.version,
    required this.form,
    required this.number,
    required this.revision,
    required this.source,
    required this.logo,
    required List<String> catalogNotOnForm,
    required List<FormPart> parts,
    this.layout,
  }) : catalogNotOnForm = List.unmodifiable(catalogNotOnForm),
       parts = List.unmodifiable(parts);

  /// The file's format (D13); the parser reads only its own.
  final int format;

  /// The data's revision (D13), which only goes up.
  final int version;

  /// The form's id and the first segment of every key: `pwd888`.
  final String form;

  /// "PWD 888-W7000".
  final String number;

  /// "07/08".
  final String revision;

  final FormSource source;

  /// Null when the file has no `logo` entry: its place stays empty.
  final FormLogo? logo;

  /// Catalog practices the form has no item for (design 7's gaps).
  final List<String> catalogNotOnForm;

  final List<FormPart> parts;

  /// What the form's pages look like (S06-10, S06-17): null when the file
  /// has no `layout`, and then nothing draws the form.
  final FormPageSpec? layout;

  /// Every field, depth first in the form's order, details after the field
  /// they belong to.
  Iterable<FormFieldDef> get allFields sync* {
    for (final part in parts) {
      for (final item in part.items) {
        yield* _walk(item.fields);
      }
    }
  }

  static Iterable<FormFieldDef> _walk(List<FormFieldDef> fields) sync* {
    for (final field in fields) {
      yield field;
      yield* _walk(field.fields);
    }
  }

  /// Every item, in the form's order.
  Iterable<FormItem> get allItems sync* {
    for (final part in parts) {
      yield* part.items;
    }
  }

  /// The field whose full key is [fullKey], or null.
  FormFieldDef? fieldByKey(String fullKey) {
    for (final field in allFields) {
      if (field.fullKey == fullKey) return field;
    }
    return null;
  }
}
