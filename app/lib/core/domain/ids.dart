import 'dart:convert';

import 'package:uuid/uuid.dart';

/// Ids derived from other ids (D1, foundations review F13).
///
/// A row that is fully named by other ids (a done mark is "this property,
/// this practice, this year"; a link row is "these two rows", D19) gets a
/// UUID v5 made from them, so two phones that make the same row make the
/// same id. Migration steps that create such rows use the same helpers (D9).
///
/// Everything here is part of D1's wire format: the namespace, the name
/// format and the parts each table uses must never change, or a phone would
/// stop recognizing rows made by another one (or by its own earlier
/// version).

/// The app's namespace for UUID v5 ids. Written once (S03-25) and never
/// changed.
const derivedIdNamespace = '315ef2f6-080b-4f13-b4c1-d0149114919b';

const _uuid = Uuid();

/// The UUID v5, in [derivedIdNamespace], of the name made from [parts].
///
/// By rule, the first part is the wire name of the table the id is for
/// (e.g. `practice_completions`), so rows of different tables named by the
/// same ids get different ids.
///
/// The name is the parts' netstrings, joined: each part is encoded as UTF-8
/// and written as `<byte length in decimal>:<bytes>,`. So `['ab', 'c']`
/// names `2:ab,1:c,`. Every list of parts gives a different name, whatever
/// characters the parts hold.
///
/// Throws an [ArgumentError] when [parts] is empty.
String derivedId(List<String> parts) {
  if (parts.isEmpty) {
    throw ArgumentError.value(parts, 'parts', 'must not be empty');
  }
  return _uuid.v5(derivedIdNamespace, derivedIdName(parts));
}

/// The name [derivedId] hashes for [parts]; see there.
String derivedIdName(List<String> parts) =>
    [for (final part in parts) '${utf8.encode(part).length}:$part,'].join();

/// The id of the done mark for [practiceKey] on [propertyId] in [year]
/// (S03-25): [derivedId] of `practice_completions`, the property id, the
/// practice key and the year in decimal (e.g. `2026`).
String practiceCompletionId(String propertyId, String practiceKey, int year) =>
    derivedId(['practice_completions', propertyId, practiceKey, '$year']);

/// The id of property [propertyId]'s icon choice for the map symbol
/// [symbol] (S04-2, D27): [derivedId] of `map_symbol_choices`, the property
/// id and the symbol's name (e.g. `feeder`). Two phones that change the
/// same symbol make the same row (D1).
String mapSymbolChoiceId(String propertyId, String symbol) =>
    derivedId(['map_symbol_choices', propertyId, symbol]);

/// The id of map feature [featureId]'s first placement (S05-1, D35):
/// [derivedId] of `map_feature_placements` and the feature id. The
/// placement made with a feature, and the one the schema 5 upgrade made
/// for each feature, has it (D1, D9).
String firstPlacementId(String featureId) =>
    derivedId(['map_feature_placements', featureId]);

/// The id of property [propertyId]'s first boundary row (S05-1, D36):
/// [derivedId] of `property_boundaries` and the property id. Drawing a
/// boundary when no live row exists writes that row, or restores it, so
/// two phones that each draw the first boundary make one row (D1, D9).
String firstBoundaryId(String propertyId) =>
    derivedId(['property_boundaries', propertyId]);

/// The id of property [propertyId]'s answer to the report field [fieldKey]
/// for [year] (S06-1, D50; reports design 6.2): [derivedId] of
/// `report_answers`, the property id, the year in decimal (e.g. `2026`)
/// and the field's key. Two phones that answer the same field make the
/// same row (D1).
String reportAnswerId(String propertyId, int year, String fieldKey) =>
    derivedId(['report_answers', propertyId, '$year', fieldKey]);

/// The id of the census survey of log entry [logEntryId] (S07-1, D57):
/// [derivedId] of `census_surveys` and the entry id. An entry has one
/// survey at most, so two phones that add "the" survey to one entry make
/// one row (D1).
String censusSurveyId(String logEntryId) =>
    derivedId(['census_surveys', logEntryId]);

/// The id of the harvest record of log entry [logEntryId] (S07-1, D57):
/// [derivedId] of `harvest_records` and the entry id (D1).
String harvestRecordId(String logEntryId) =>
    derivedId(['harvest_records', logEntryId]);

/// The id of route [featureId]'s first visible-acres row (S07-1, D61):
/// [derivedId] of `route_visibility` and the feature id, as
/// [firstPlacementId] is for a placement, so two phones that first measure
/// one route make one row (D1). Every later row is a UUID v4.
String firstRouteVisibilityId(String featureId) =>
    derivedId(['route_visibility', featureId]);

/// The id of property [propertyId]'s row for the species [speciesKey]
/// (S07-1, D59; D27's shape): [derivedId] of `property_species`, the
/// property id and the species key (a catalog key, or `custom.` and a
/// UUID). Two phones that list or unlist one species make one row (D1).
String propertySpeciesId(String propertyId, String speciesKey) =>
    derivedId(['property_species', propertyId, speciesKey]);

/// The id of log entry [logEntryId]'s answer to the question [detailKey]
/// (S10-1, D84; log details design 6.1): [derivedId] of `entry_details`,
/// the entry id and the question's key (such as `food_plot.crops`). Two
/// phones that answer one question of one entry make one row (D1).
String entryDetailId(String logEntryId, String detailKey) =>
    derivedId(['entry_details', logEntryId, detailKey]);

/// The id of the row that says place [featureId] is used for the practice
/// [practiceKey] (`feature_practices`, S15-4; D19, D102).
String featurePracticeId(String featureId, String practiceKey) =>
    derivedId(['feature_practices', featureId, practiceKey]);

/// The id of the nest box check on the link [entryFeatureId] between an
/// entry and a box (S17-1, D78): [derivedId] of `nest_box_checks` and the
/// link's id. A round has one check per box at most, on every phone (D1).
String nestBoxCheckId(String entryFeatureId) =>
    derivedId(['nest_box_checks', entryFeatureId]);

/// The id of map feature [featureId]'s fact [factKey] (S17-1, D109), such
/// as `nest_box.target_species`: [derivedId] of `feature_facts`, the
/// feature id and the key (D1).
String featureFactId(String featureId, String factKey) =>
    derivedId(['feature_facts', featureId, factKey]);
