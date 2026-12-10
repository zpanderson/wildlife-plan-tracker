/// The built PDF's own properties (S06-11 AC6; design 6.8, "The PDF's
/// properties"; D55): what no form page says, the file says.
///
/// Pure Dart: the year, the property's name, the form and the app's version
/// are passed in. No owner's name, address or account number goes into
/// them; only the property's name, which the shared file's name carries
/// too (design 6.8).
///
/// The title and the subject go through [propertyText] (O71): no emoji, and
/// the spaces tidied. The form's pages don't: they print "?" for a
/// character the fonts lack (S06-6 AC8).
library;

import 'package:characters/characters.dart';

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
  final name = propertyText(propertyName);
  final title = '$year Wildlife Management Annual Report';
  return ReportProperties(
    title: name.isEmpty ? title : '$title - $name',
    creator: app,
    subject: propertyText(
      'TPWD form ${form.number} (${form.revision}), filled in and printed '
      'by $appDisplayName, with supporting records. Not a TPWD '
      'publication.',
    ),
  );
}

/// [text] as the PDF's properties show it (S06-11 AC6; O71): its emoji
/// left out and its spaces tidied, in three steps.
///
/// 1. **Emoji go.** [text] is split into user-perceived characters
///    (grapheme clusters, as `package:characters` splits them). A cluster
///    is an emoji ([_isEmoji]) and goes whole, with every selector,
///    joiner, skin tone, tag and keycap mark in it, leaving a space.
/// 2. **Everything else stays**, among it what Unicode lists as emoji but
///    shows as text when typed without U+FE0F ("©", "™", "♥", "✔", a
///    digit). From a kept character the marks that only belong to an emoji
///    are left out ([_emojiMark]); a zero-width joiner stays. A character
///    that is text only because U+FE0E follows it (a deer typed as text)
///    keeps its U+FE0E, so that the text run again stays the same.
/// 3. **Spaces tidied.** Each character `\s` matches becomes a space, a
///    run of spaces becomes one, and the ends are trimmed.
///
/// Run twice, it gives the same text.
String propertyText(String text) {
  final out = StringBuffer();
  for (final cluster in text.characters) {
    final runes = cluster.runes.toList();
    if (_isEmoji(runes)) {
      out.write(' ');
    } else {
      final kept = [
        for (final rune in runes)
          if (!_emojiMark(rune)) rune,
      ];
      // A character that is text only by its U+FE0E (a deer or a watch
      // typed as text) keeps it, or the text run again would lose it.
      if (kept.isNotEmpty && _isEmoji(kept)) kept.insert(1, _textSelector);
      out.write(String.fromCharCodes(kept));
    }
  }
  return out.toString().replaceAll(_spaces, ' ').trim();
}

/// Unicode's `Emoji_Presentation`: shown as an emoji by default.
final _emojiPresentation = _property('Emoji_Presentation');

/// Unicode's `Extended_Pictographic`, which also holds the code points
/// reserved for future pictographs.
final _pictographic = _property('Extended_Pictographic');

/// A pattern matching one character with Unicode's property [name], from
/// the SDK's tables (Dart 3.14's hold Unicode 17.0's emoji). Built from a
/// name, as the analyzer's `valid_regexps` reads a literal without
/// `unicode: true` and refuses `\p{…}`.
RegExp _property(String name) => RegExp('^\\p{$name}\$', unicode: true);

/// White space, as Dart's RegExp reads `\s` (U+00A0, U+3000, U+FEFF and
/// the rest).
final _spaces = RegExp(r'\s+');

const _textSelector = 0xfe0e;
const _emojiSelector = 0xfe0f;
const _joiner = 0x200d;
const _keycapMark = 0x20e3;

bool _skinTone(int rune) => rune >= 0x1f3fb && rune <= 0x1f3ff;

bool _tag(int rune) => rune >= 0xe0020 && rune <= 0xe007f;

bool _has(RegExp property, int rune) =>
    property.hasMatch(String.fromCharCode(rune));

/// Whether the cluster [runes] is an emoji (O71's (a) to (d)).
bool _isEmoji(List<int> runes) {
  final first = runes.first;
  final asText = runes.contains(_textSelector);
  final pictographic = _has(_pictographic, first);
  // (a) Shown as an emoji by default: 🦌, ⌚, a regional indicator (every
  // flag), a skin tone alone.
  if (!asText && _has(_emojiPresentation, first)) return true;
  // (b) A pictograph past U+FFFF, so an emoji newer than the SDK's tables
  // still goes.
  if (!asText && pictographic && first > 0xffff) return true;
  // (c) A pictograph made an emoji by what follows it: ❤️, ✔️, 🏳️‍🌈, ⛹🏽.
  if (pictographic &&
      runes.any((r) => r == _emojiSelector || r == _joiner || _skinTone(r))) {
    return true;
  }
  // (d) A keycap: 1️⃣, #️⃣.
  return _keycap(runes);
}

bool _keycap(List<int> runes) {
  final base = runes.first;
  final keyable =
      (base >= 0x30 && base <= 0x39) || base == 0x23 || base == 0x2a;
  if (!keyable) return false;
  return switch (runes.sublist(1)) {
    [_keycapMark] || [_emojiSelector, _keycapMark] => true,
    _ => false,
  };
}

/// A mark that only belongs to an emoji, left out of a kept character.
bool _emojiMark(int rune) =>
    rune == _textSelector ||
    rune == _emojiSelector ||
    rune == _keycapMark ||
    _skinTone(rune) ||
    _tag(rune);
