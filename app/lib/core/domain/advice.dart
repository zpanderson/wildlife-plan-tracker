/// Advice the app gives instead of blocking (NFR-15, S02-19): compliance
/// guidance and plausibility checks, each with its source or labeled
/// "Recommendation". Pure Dart, so the rules in `core/domain/` return advice
/// rather than bare strings.
library;

/// How much attention advice asks for, which sets its icon and colors.
enum AdviceLevel {
  /// `Icons.info_outline`.
  info,

  /// `Icons.info` (a filled "i", S08-1), in the advice amber.
  caution,

  /// `Icons.error_outline`, in the advice amber (S08-1, Q288); only the
  /// coverage banner for 0 to 2 activities.
  error,
}

/// What advice rests on (the shared labels' "Advice").
enum AdviceKind {
  /// A published source says it: the text, then "Source: <title>".
  sourced,

  /// No published source says it: "Recommendation", the text, and "Based
  /// on: <title>" when an underlying rule has a source.
  recommendation,

  /// What the app does with the data: the text alone.
  note,
}

/// A link given with the advice itself rather than through
/// `references.json`, e.g. a catalog practice's TPWD reference (S02-3).
final class AdviceLink {
  const AdviceLink({required this.title, required this.url});

  final String title;
  final String url;

  @override
  bool operator ==(Object other) =>
      other is AdviceLink && other.title == title && other.url == url;

  @override
  int get hashCode => Object.hash(title, url);
}

/// The ids of the references (`assets/catalog/references.json`) that the
/// app's advice cites.
abstract final class ReferenceIds {
  /// The Comptroller's guidelines, 96-354.
  static const comptroller96354 = 'comptroller_96_354';

  /// Tax Code §23.51(7)'s "at least three of seven" practices, as 96-354
  /// quotes it.
  static const threeOfSevenRule = 'three_of_seven_rule';

  /// TPWD's guidelines (Edwards Plateau and Cross Timbers & Prairies),
  /// Appendix A, "Census": three counts or 15 miles and the methods for
  /// deer (its page 1); the data asked of each deer harvested (its page 2)
  /// (S07-3 AC17, Q257).
  static const tpwdGuidelinesEpxtAppendixACensus =
      'tpwd_guidelines_epxt_appendix_a_census';

  /// Appendix L, spotlight surveys: the counting rules, visible acres, 250
  /// yards, measuring again.
  static const tpwdGuidelinesEpxtAppendixL = 'tpwd_guidelines_epxt_appendix_l';

  /// Appendix M, herd composition: 100 identified deer.
  static const tpwdGuidelinesEpxtAppendixM = 'tpwd_guidelines_epxt_appendix_m';

  /// The guidelines' "Census" (PDF page 35): spotlight counts on small
  /// acreages.
  static const tpwdGuidelinesEpxtCensus = 'tpwd_guidelines_epxt_census';

  /// "Deer Census Techniques" (PDF page 3): wind and cloud cover.
  static const tpwdDeerCensusTechniques = 'tpwd_deer_census_techniques';
}

/// One piece of advice: never a block, and it can't be dismissed.
final class Advice {
  /// Sourced advice: [text], then "Source: <title>" for [referenceId] or
  /// [link].
  const Advice.sourced(
    this.text, {
    this.level = AdviceLevel.info,
    this.referenceId,
    this.link,
  }) : kind = AdviceKind.sourced;

  /// A Recommendation: the label, [text], and "Based on: <title>" when
  /// [referenceId] or [link] names an underlying rule's source.
  const Advice.recommendation(
    this.text, {
    this.level = AdviceLevel.caution,
    this.referenceId,
    this.link,
  }) : kind = AdviceKind.recommendation;

  /// A note: the info icon and [text] only.
  const Advice.note(this.text)
    : kind = AdviceKind.note,
      level = AdviceLevel.info,
      referenceId = null,
      link = null;

  final AdviceKind kind;
  final AdviceLevel level;
  final String text;

  /// The reference in `references.json` the link opens, if any.
  final String? referenceId;

  /// A link given directly, used instead of [referenceId].
  final AdviceLink? link;

  @override
  bool operator ==(Object other) =>
      other is Advice &&
      other.kind == kind &&
      other.level == level &&
      other.text == text &&
      other.referenceId == referenceId &&
      other.link == link;

  @override
  int get hashCode => Object.hash(kind, level, text, referenceId, link);

  @override
  String toString() =>
      'Advice(${kind.name}, ${level.name}, "$text"'
      '${referenceId == null ? '' : ', $referenceId'})';
}
