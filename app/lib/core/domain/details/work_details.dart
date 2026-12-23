/// What Log work asks about a job, as the bundled `work_details.json`
/// defines it (S10-2; D85; docs/design/log-details.md 6.2). The parser is
/// `core/catalog/work_details_file.dart`.
///
/// Code knows kinds of question, never a practice: a new question or
/// practice is a change to the file.
library;

/// A set's, question's or option's key: a lowercase word. Keys are stored
/// with each entry's answers, so they are never renamed, reused or given a
/// new meaning (D6).
final _segment = RegExp(r'^[a-z][a-z0-9_]*$');

/// Whether [key] can be a set's, question's or option's key.
bool isDetailKeySegment(String key) => _segment.hasMatch(key);

/// Whether [key] is a well-formed `detail_key`: `<set>.<question>`, such as
/// `food_plot.crops`.
bool isWellFormedDetailKey(String key) {
  final parts = key.split('.');
  return parts.length == 2 && parts.every(isDetailKeySegment);
}

/// How a question is answered. The names are the file's.
enum DetailKind {
  /// A line of text.
  text,

  /// A number of 0 or more.
  number,

  /// Yes or no.
  yesNo,

  /// One of the options.
  choice,

  /// Any number of the options.
  choices;

  /// The kind the file calls [name], or null when this build doesn't know
  /// it (D16).
  static DetailKind? fromName(String name) => values.asNameMap()[name];
}

/// Where a question shows on the Log work form (design 6.7).
enum DetailAsk {
  /// Under the amount.
  first,

  /// Under "More details".
  more,
}

/// One answer a [DetailQuestion] offers.
final class DetailOption {
  const DetailOption({required this.key, required this.label});

  /// The key stored in the answer; permanent (D6).
  final String key;
  final String label;
}

/// The options a [DetailKind.yesNo] question offers; the file doesn't list
/// them.
const yesNoOptions = [
  DetailOption(key: 'yes', label: 'Yes'),
  DetailOption(key: 'no', label: 'No'),
];

/// What reveals a question: one of [options] chosen in another question of
/// the same set.
final class DetailCondition {
  DetailCondition({required this.question, required Set<String> options})
    : options = Set.unmodifiable(options);

  /// The other question's [DetailQuestion.key], which comes earlier in the
  /// file.
  final String question;

  /// Option keys, or `yes` or `no`.
  final Set<String> options;
}

/// One question about a job.
final class DetailQuestion {
  DetailQuestion({
    required this.setKey,
    required this.key,
    required this.kind,
    required this.label,
    required this.ask,
    this.hint,
    this.help,
    List<DetailOption> options = const [],
    this.showWhen,
  }) : options = List.unmodifiable(
         kind == DetailKind.yesNo ? yesNoOptions : options,
       );

  /// The set's key.
  final String setKey;

  /// The question's key within its set.
  final String key;

  /// The key an answer is stored under (`entry_details.detail_key`).
  String get detailKey => '$setKey.$key';

  /// Null for a kind this build doesn't know: the question isn't asked and
  /// its answers aren't read (D16).
  final DetailKind? kind;
  final String label;

  /// An example shown in the empty field.
  final String? hint;

  /// One short sentence saying what to put in it, always in view under the
  /// control (S11-4); null when the label says enough.
  final String? help;

  /// Where it shows. A question an option reveals shows where the question
  /// that reveals it does.
  final DetailAsk ask;

  /// What can be chosen, in the file's order: [yesNoOptions] for
  /// [DetailKind.yesNo], none for a text or a number.
  final List<DetailOption> options;

  /// What reveals the question, or null when it always shows.
  final DetailCondition? showWhen;

  /// Whether it shows under the amount from the start: asked first, and not
  /// revealed by an option.
  bool get isAskedFirst => ask == DetailAsk.first && showWhen == null;
}

/// Lines of the form about the year's standing setup, asked together
/// (design 6.2's `yearFirst`).
final class YearLines {
  YearLines({this.label, required List<String> fields})
    : fields = List.unmodifiable(fields);

  /// Plain words for the lines, or null when the form's own label is used.
  final String? label;

  /// The fields' full keys (`pwd888.food.food_plots.size`). One that the
  /// form in use lacks is skipped.
  final List<String> fields;
}

/// What the entries of one or more catalog practices are asked.
final class DetailSet {
  DetailSet({
    required this.key,
    required List<String> catalogKeys,
    this.about,
    required List<DetailQuestion> questions,
    List<YearLines> yearFirst = const [],
  }) : catalogKeys = List.unmodifiable(catalogKeys),
       questions = List.unmodifiable(questions),
       yearFirst = List.unmodifiable(yearFirst);

  final String key;

  /// The practices asked, by their catalog keys. A practice is in at most
  /// one set.
  final List<String> catalogKeys;

  /// What the [yearFirst] lines are about: "your food plots".
  final String? about;

  /// The questions about a job, in the order they show: a question an
  /// option reveals comes after the one that reveals it. Empty when only
  /// [yearFirst] is asked.
  final List<DetailQuestion> questions;

  /// The form's lines about the year's setup to ask for first.
  final List<YearLines> yearFirst;

  /// The question whose key within the set is [key], or null.
  DetailQuestion? question(String key) {
    for (final question in questions) {
      if (question.key == key) return question;
    }
    return null;
  }
}

/// The questions file.
final class WorkDetails {
  WorkDetails({
    required this.format,
    required this.version,
    required this.updated,
    required this.form,
    required List<DetailSet> sets,
  }) : sets = List.unmodifiable(sets),
       _byCatalogKey = {
         for (final set in sets)
           for (final key in set.catalogKeys) key: set,
       },
       _byDetailKey = {
         for (final set in sets)
           for (final question in set.questions) question.detailKey: question,
       };

  final int format;
  final int version;
  final DateTime updated;

  /// The form that every [DetailSet.yearFirst] names the fields of.
  final String form;
  final List<DetailSet> sets;
  final Map<String, DetailSet> _byCatalogKey;
  final Map<String, DetailQuestion> _byDetailKey;

  /// What an entry under a practice with [catalogKey] is asked, or null for
  /// a practice asked nothing, one in the plan's own words and unplanned
  /// work.
  DetailSet? setFor(String? catalogKey) => _byCatalogKey[catalogKey];

  /// The question whose answers are stored under [detailKey], or null when
  /// this build doesn't know it.
  DetailQuestion? questionFor(String detailKey) => _byDetailKey[detailKey];
}
