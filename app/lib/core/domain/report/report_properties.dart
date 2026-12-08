/// The built PDF's own properties (S06-11 AC6; design 6.8, "The PDF's
/// properties"; D55): what no form page says, the file says.
///
/// Pure Dart: the year, the property's name, the form and the app's version
/// are passed in. No owner's name, address or account number goes into
/// them; only the property's name, which the shared file's name carries
/// too (design 6.8).
library;

import '../about_texts.dart';
import 'form_definition.dart';

/// The PDF's title, creator, producer and subject.
final class ReportProperties {
  const ReportProperties({
    required this.title,
    required this.creator,
    required this.subject,
  });

  /// "2026 Wildlife Management Annual Report - Home Ranch".
  final String title;

  /// "Wildlife Plan Tracker 0.6.0": the program that made the file.
  final String creator;

  /// The producer is the creator ("Texts and labels").
  String get producer => creator;

  /// "TPWD form PWD 888-W7000 (07/08), filled in and printed by Wildlife
  /// Plan Tracker, with supporting records. Not a TPWD publication."
  final String subject;

  @override
  bool operator ==(Object other) =>
      other is ReportProperties &&
      other.title == title &&
      other.creator == creator &&
      other.subject == subject;

  @override
  int get hashCode => Object.hash(title, creator, subject);

  @override
  String toString() => 'ReportProperties($title; $creator; $subject)';
}

/// [appVersion] (`<name>+<build>`) without its build number: "0.6.0" for
/// `0.6.0+7` (Gaps 9: stored with it, shown without).
String appVersionName(String appVersion) {
  final plus = appVersion.indexOf('+');
  return plus < 0 ? appVersion : appVersion.substring(0, plus);
}

/// The properties of [year]'s report for the property named [propertyName],
/// printed on [form] by the app at [appVersion] (design 6.8).
ReportProperties reportProperties({
  required int year,
  required String propertyName,
  required FormDefinition form,
  required String appVersion,
}) {
  final app = '$appDisplayName ${appVersionName(appVersion)}';
  return ReportProperties(
    title: '$year Wildlife Management Annual Report - ${propertyName.trim()}',
    creator: app,
    subject:
        'TPWD form ${form.number} (${form.revision}), filled in and printed '
        'by $appDisplayName, with supporting records. Not a TPWD '
        'publication.',
  );
}
