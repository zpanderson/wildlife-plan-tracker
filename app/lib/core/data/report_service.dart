import 'package:drift/drift.dart';

import '../catalog/catalog.dart';
import '../catalog/county_directory.dart';
import '../domain/dashboard.dart';
import '../domain/document_kind.dart';
import '../domain/map/geo_point.dart';
import '../domain/map/placements.dart' show calendarDate;
import '../domain/photos/photo_labels.dart';
import '../domain/plan_rules.dart';
import '../domain/property_details_input.dart';
import '../domain/property_input.dart';
import '../domain/report/answer_rules.dart';
import '../domain/report/form_definition.dart';
import '../domain/report/report_inputs.dart';
import '../domain/write_refusal.dart';
import 'database.dart';
import 'mappers.dart';
import 'repositories/appraisal_account_repository.dart';
import 'repositories/completion_repository.dart';
import 'repositories/log_entry_repository.dart';
import 'repositories/map_feature_repository.dart';
import 'repositories/plan_repository.dart';
import 'repositories/property_owner_repository.dart';
import 'repositories/property_repository.dart';
import 'repositories/report_answer_repository.dart';

/// A `documents.size_bytes` value [stored], as SQLite holds it, in bytes:
/// null unless it is a whole number of zero or more (read tolerantly, D16,
/// D17; S06-25). The column has no CHECK, and its INTEGER affinity keeps
/// text that isn't a number, and a fraction, as they were written. Never
/// throws.
int? readStoredSizeBytes(Object? stored) => switch (stored) {
  final int bytes when bytes >= 0 => bytes,
  final double bytes
      when bytes.isFinite &&
          bytes >= 0 &&
          bytes == bytes.truncateToDouble() &&
          bytes <= _largestExactDouble =>
    bytes.toInt(),
  _ => null,
};

/// 2^53: the largest whole number a double holds exactly.
const _largestExactDouble = 9007199254740992.0;

/// What "Start from last year" did (S06-4 AC5): the year it copied from
/// and how many answers it copied ("Copied 37 answers from 2025.", S06-9).
typedef CopiedAnswers = ({int fromYear, int copied});

/// The annual report's reads and writes that span tables (reports design
/// 6.5, 6.6): "Start from last year" (S06-4) and the year's inputs
/// (S06-5).
class ReportService {
  ReportService({required this.db, required this.answers});

  final AppDatabase db;

  /// Writes answers through the write path (D5).
  final ReportAnswerRepository answers;

  // Sibling repositories for the reads, stamping as [answers] does.
  late final _properties = PropertyRepository(
    db,
    clock: answers.clock,
    currentUserId: answers.currentUserId,
  );
  late final _owners = PropertyOwnerRepository(
    db,
    clock: answers.clock,
    currentUserId: answers.currentUserId,
  );
  late final _accounts = AppraisalAccountRepository(
    db,
    clock: answers.clock,
    currentUserId: answers.currentUserId,
  );
  late final _plans = PlanRepository(
    db,
    clock: answers.clock,
    currentUserId: answers.currentUserId,
  );
  late final _entries = LogEntryRepository(
    db,
    clock: answers.clock,
    currentUserId: answers.currentUserId,
  );
  late final _completions = CompletionRepository(
    db,
    clock: answers.clock,
    currentUserId: answers.currentUserId,
  );

  /// What property [propertyId]'s report for [year] is worked out from
  /// (S06-5 AC2; design 6.5), read in one transaction: the property, its
  /// live owners and accounts, its counties' names (from [counties]; a code
  /// it doesn't have is "County 48999"), the saved plan versions and
  /// practices, the year's live entries with their live feature links,
  /// photos and documents, the year's done marks, the property's features
  /// (deleted ones too, for an entry's names) with their live placements,
  /// its boundary and live boundary rows (D37), the year's live answers,
  /// and [form] and [catalog] as given. Whether this phone holds a photo or
  /// a document is its `file_states` row (D12), passed on as a flag.
  /// Instants the report reads as dates are converted to the phone's local
  /// dates here, so the model reads no time zone.
  ///
  /// Null when there is no such property, or it is deleted.
  Future<ReportInputs?> readInputs(
    String propertyId,
    int year, {
    required FormDefinition form,
    Catalog? catalog,
    CountyDirectory? counties,
  }) => db.transaction(() async {
    final property =
        await (db.select(db.properties)
              ..where((p) => p.id.equals(propertyId) & p.deletedAt.isNull()))
            .getSingleOrNull();
    if (property == null) return null;
    String countyName(String fips) =>
        accountCountyName(fips, counties?.byFips(fips)?.displayName);

    final versions = await _plans.getVersions(propertyId);
    final practices = <String, List<PlannedPracticeInfo>>{};
    for (final practice in await _plans.getSavedPractices(propertyId)) {
      practices
          .putIfAbsent(practice.planVersionId, () => [])
          .add(practice.toInfo());
    }

    final entries = await _entries.getForYear(propertyId, year);
    final entryIds = [for (final entry in entries) entry.id];
    final links = entryIds.isEmpty
        ? const <EntryFeature>[]
        : await (db.select(db.entryFeatures)
                ..where(
                  (l) => l.logEntryId.isIn(entryIds) & l.deletedAt.isNull(),
                )
                ..orderBy([
                  (l) => OrderingTerm.asc(l.createdAt),
                  (l) => OrderingTerm.asc(l.id),
                ]))
              .get();
    final featureIds = <String, List<String>>{};
    for (final link in links) {
      featureIds.putIfAbsent(link.logEntryId, () => []).add(link.mapFeatureId);
    }

    final features = storedFeatures(
      db,
      await (db.select(db.mapFeatures).join([livePlacementsJoin(db)])
            ..where(db.mapFeatures.propertyId.equals(propertyId))
            ..orderBy([
              OrderingTerm.asc(db.mapFeatures.createdAt),
              OrderingTerm.asc(db.mapFeatures.id),
              ...livePlacementsOrder(db),
            ]))
          .get(),
    );

    final yearEntryIds = entryIds.toSet();
    final photos = [
      for (final photo
          in await (db.select(db.photos)
                ..where(
                  (p) => p.propertyId.equals(propertyId) & p.deletedAt.isNull(),
                )
                ..orderBy([(p) => OrderingTerm.asc(p.id)]))
              .get())
        if (photo.logEntryId == null
            ? photo.mapFeatureId != null
            : yearEntryIds.contains(photo.logEntryId))
          photo,
    ];
    // The columns the report reads, `size_bytes` as stored, so a value
    // that isn't a whole number reads as null rather than failing the read
    // (S06-25; D16, D17).
    final d = db.documents;
    final storedSize = d.sizeBytes.dartCast<DriftAny>();
    final documents = [
      for (final row
          in await (db.selectOnly(d)
                ..addColumns([
                  d.id,
                  d.logEntryId,
                  d.kind,
                  d.fileName,
                  d.mimeType,
                  d.createdAt,
                  storedSize,
                ])
                ..where(d.propertyId.equals(propertyId) & d.deletedAt.isNull())
                ..orderBy([OrderingTerm.asc(d.id)]))
              .get())
        if (row.read(d.logEntryId) case final entryId
            when entryId == null
                ? row.readWithConverter(d.kind) != DocumentKind.planSource
                : yearEntryIds.contains(entryId))
          (
            id: row.read(d.id)!,
            entryId: entryId,
            kind: row.readWithConverter(d.kind)!,
            fileName: row.read(d.fileName)!,
            mimeType: row.read(d.mimeType),
            createdAt: row.read(d.createdAt)!,
            sizeBytes: readStoredSizeBytes(row.read(storedSize)?.rawSqlValue),
          ),
    ];
    final fileIds = [
      for (final photo in photos) photo.id,
      for (final document in documents) document.id,
    ];
    final states = {
      for (final state
          in fileIds.isEmpty
              ? const <FileState>[]
              : await (db.select(
                  db.fileStates,
                )..where((f) => f.fileId.isIn(fileIds))).get())
        state.fileId: state,
    };

    return ReportInputs(
      year: year,
      property: ReportProperty(
        id: property.id,
        name: property.name,
        county: property.county,
        additionalCounties: [
          for (final fips in shownAdditionalCounties(
            readAdditionalCounties(property.additionalCounties),
            property.countyFips,
          ))
            countyName(fips),
        ],
        totalAcres: property.totalAcres,
      ),
      owners: [
        for (final owner in await _owners.getForProperty(propertyId))
          ReportOwner(
            name: owner.name,
            street: owner.mailingStreet,
            city: owner.mailingCity,
            state: owner.mailingState,
            zip: owner.mailingZip,
            phone: owner.phone,
          ),
      ],
      accounts: [
        for (final account in await _accounts.getForProperty(propertyId))
          ReportAccount(
            number: account.accountNumber,
            countyName: switch (account.countyFips) {
              final fips? => countyName(fips),
              null => null,
            },
          ),
      ],
      plans: PropertyPlans(
        versions: [for (final version in versions) version.toInfo()],
        practicesByVersion: practices,
      ),
      entries: [
        for (final entry in entries)
          ReportEntry(
            info: entry.toInfo(),
            loggedOn: calendarDate(entry.createdAt.toLocal()),
            createdAt: entry.createdAt,
            updatedAt: entry.updatedAt,
            hours: entry.hours,
            costCents: entry.costCents,
            performedBy: entry.performedBy,
            notes: entry.notes,
            loggedLatitude: entry.loggedLatitude,
            loggedLongitude: entry.loggedLongitude,
            loggedAccuracyM: entry.loggedAccuracyM,
            featureIds: featureIds[entry.id] ?? const [],
          ),
      ],
      completions: [
        for (final mark in await _completions.getCompletions(propertyId, year))
          mark.toInfo(),
      ],
      features: [
        for (final feature in features)
          ReportFeature(feature.info, deleted: feature.deletedAt != null),
      ],
      boundary: await _properties.getBoundary(propertyId),
      boundaryRows: await _properties.getBoundaryRows(propertyId),
      photos: [
        for (final photo in photos)
          ReportPhoto(
            id: photo.id,
            entryId: photo.logEntryId,
            featureId: photo.mapFeatureId,
            position: photo.position,
            origin: PhotoOrigin.fromName(photo.origin),
            mimeType: photo.mimeType,
            caption: photo.caption,
            includeInReport: photo.includeInReport,
            takenAt: photo.takenAt,
            takenOn: switch (photo.takenAt) {
              final at? => calendarDate(at.toLocal()),
              null => null,
            },
            addedOn: calendarDate(photo.createdAt.toLocal()),
            location: _pointOf(photo.latitude, photo.longitude),
            isOnPhone: switch (states[photo.id]) {
              final state? => state.hasOriginal || state.hasDisplay,
              null => false,
            },
          ),
      ],
      documents: [
        for (final document in documents)
          ReportDocument(
            id: document.id,
            entryId: document.entryId,
            kind: document.kind,
            fileName: document.fileName,
            mimeType: document.mimeType,
            addedOn: calendarDate(document.createdAt.toLocal()),
            isOnPhone: states[document.id]?.hasOriginal ?? false,
            sizeBytes: document.sizeBytes,
          ),
      ],
      answers: [
        for (final answer in await answers.getYear(propertyId, year))
          ReportAnswerInfo(
            fieldKey: answer.fieldKey,
            value: answer.value,
            copiedFromYear: answer.copiedFromYear,
          ),
      ],
      form: form,
      catalogNames: {
        for (final practice in catalog?.practices ?? const <CatalogPractice>[])
          practice.key: practice.name,
      },
    );
  });

  static GeoPoint? _pointOf(double? latitude, double? longitude) {
    if (latitude == null || longitude == null) return null;
    try {
      return GeoPoint(latitude, longitude);
    } on ArgumentError {
      return null;
    }
  }

  /// The latest year before [year] with an answer of property
  /// [propertyId] that "Start from last year" copies: a live row whose
  /// value isn't null, reads as an answer on [form] (`readsAsAnswer`) and
  /// whose key [form] marks `carry`, so a key this build doesn't know, or
  /// a year with only answers that don't copy (Part I's phone, say),
  /// counts for nothing (S06-4 AC5; QA's observation 15). Null when there
  /// is none. What "Start from 2025's answers" names (S06-9 AC4).
  Future<int?> latestEarlierYear(
    FormDefinition form,
    String propertyId,
    int year,
  ) async {
    final rows =
        await (db.select(db.reportAnswers)
              ..where(
                (a) =>
                    a.propertyId.equals(propertyId) &
                    a.year.isSmallerThanValue(year) &
                    a.value.isNotNull() &
                    a.deletedAt.isNull(),
              )
              ..orderBy([(a) => OrderingTerm.desc(a.year)]))
            .get();
    for (final row in rows) {
      if (readsAsAnswer(form, row.fieldKey, row.value) &&
          answerSpec(form, row.fieldKey)!.carry) {
        return row.year;
      }
    }
    return null;
  }

  /// "Start from last year" for property [propertyId]'s [year] on [form]
  /// (S06-4 AC5; design 6.6), in one transaction through the write path:
  ///
  /// - it takes [latestEarlierYear];
  /// - it copies each of that year's answers that reads as an answer and
  ///   whose key [form] marks `carry` (`AnswerSpec.carry`: Part III, the
  ///   detail boxes and blanks of Part IV, "Additional Information", the
  ///   package's choices of documents and the item chosen for a practice),
  ///   so nothing of Part I, Part II, an item's own box, amounts or dates;
  /// - into fields of [year] with no live row or a null value: an answer
  ///   already there, the empty one ("Blank on purpose") included, and a
  ///   row with a key this build doesn't know are left as they are;
  /// - marking each copy with the year it came from.
  ///
  /// The ids are derived (D1), so running it twice, or on two phones from
  /// the same rows, gives the same rows. Null when there is no earlier
  /// year to copy from, writing nothing.
  ///
  /// Refused as `invalid` for a year after today's, and as `gone` when the
  /// property is missing or deleted, writing nothing.
  Future<CopiedAnswers?> startFromYear(
    FormDefinition form,
    String propertyId,
    int year,
  ) async {
    if (year > answers.today().year) {
      throw WriteRefused(WriteRefusalReason.invalid, '$year is in the future');
    }
    final s = await answers.stamp();
    return db.transaction(() async {
      final property =
          await (db.select(db.properties)
                ..where((p) => p.id.equals(propertyId) & p.deletedAt.isNull()))
              .getSingleOrNull();
      if (property == null) {
        throw WriteRefused(WriteRefusalReason.gone, 'No property $propertyId');
      }
      final from = await latestEarlierYear(form, propertyId, year);
      if (from == null) return null;
      final source = await answers.getYear(propertyId, from);
      final target = {
        for (final row in await answers.getYear(propertyId, year))
          row.fieldKey: row,
      };
      var copied = 0;
      // By field key, then id (getYear's order): with two live rows for one
      // key, which only a merge could leave, the first that reads as an
      // answer is copied.
      final done = <String>{};
      for (final row in source) {
        final key = row.fieldKey;
        if (done.contains(key)) continue;
        if (!readsAsAnswer(form, key, row.value)) continue;
        if (!answerSpec(form, key)!.carry) continue;
        done.add(key);
        if (target[key]?.value != null) continue;
        await answers.putAnswer(
          propertyId,
          year,
          key,
          row.value,
          s,
          copiedFromYear: from,
        );
        copied++;
      }
      return (fromYear: from, copied: copied);
    });
  }
}
