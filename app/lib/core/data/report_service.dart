import 'package:drift/drift.dart';

import '../catalog/catalog.dart';
import '../catalog/county_directory.dart';
import '../catalog/references.dart';
import '../domain/census/count_lines.dart' show countTotals;
import '../domain/census/route_rules.dart' show VisibilityMeasurement;
import '../domain/census/species.dart' show SpeciesCatalog;
import '../domain/dashboard.dart';
import '../domain/details/work_details.dart';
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
import 'census_mappers.dart';
import 'converters.dart';
import 'database.dart';
import 'mappers.dart';
import 'repositories/appraisal_account_repository.dart';
import 'repositories/completion_repository.dart';
import 'repositories/entry_detail_repository.dart';
import 'repositories/feature_fact_repository.dart';
import 'repositories/feature_practice_repository.dart';
import 'repositories/log_entry_repository.dart';
import 'repositories/map_feature_repository.dart';
import 'repositories/map_symbol_choice_repository.dart';
import 'repositories/plan_repository.dart';
import 'repositories/nest_box_check_repository.dart';
import 'repositories/property_owner_repository.dart';
import 'repositories/property_repository.dart';
import 'repositories/report_answer_repository.dart';
import 'year_work.dart';

/// What "Start from last year" did (S06-4 AC5): the year it copied from
/// and how many answers it copied ("Copied 37 answers from 2025.", S06-9).
typedef CopiedAnswers = ({int fromYear, int copied});

/// The keys of the fields the app has a value for in the year copied into,
/// once the `item_for` answers [placing] are copied too (`appFilledKeys`;
/// S13-2). Last year's answers to these aren't copied.
typedef AppFilledKeys = Set<String> Function(Map<String, String> placing);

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
  late final _details = EntryDetailRepository(
    db,
    clock: answers.clock,
    currentUserId: answers.currentUserId,
  );
  late final _completions = CompletionRepository(
    db,
    clock: answers.clock,
    currentUserId: answers.currentUserId,
  );

  late final _featurePractices = FeaturePracticeRepository(
    db,
    clock: answers.clock,
    currentUserId: answers.currentUserId,
  );
  late final _boxChecks = NestBoxCheckRepository(
    db,
    clock: answers.clock,
    currentUserId: answers.currentUserId,
  );
  late final _facts = FeatureFactRepository(
    db,
    clock: answers.clock,
    currentUserId: answers.currentUserId,
  );
  late final _symbolChoices = MapSymbolChoiceRepository(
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
  /// what its live places are used for (S15-11), its own map icons (D26),
  /// its boundary and live boundary rows (D37), the year's live answers, and
  /// [form] and [catalog] as given. Whether this phone holds a photo or a
  /// document is its `file_states` row (D12), passed on as a flag. Instants the report reads as dates are converted to the
  /// phone's local dates here, so the model reads no time zone.
  ///
  /// The census (S07-13 AC1): the live surveys and harvest records of the
  /// year and the year before whose entries are live, each with its
  /// entry's start date, a survey with its entry's live links and the
  /// sums of its live lines; the live measurements of the property's
  /// routes (their shapes are the features'); the property's own species
  /// rows; and [species] (the species file) and [references] (the census
  /// advice's sources) as given.
  ///
  /// What the year's entries say about their jobs (S10-3), as stored, with
  /// [workDetails] (the questions file) as given.
  ///
  /// Null when there is no such property, or it is deleted.
  Future<ReportInputs?> readInputs(
    String propertyId,
    int year, {
    required FormDefinition form,
    Catalog? catalog,
    CountyDirectory? counties,
    SpeciesCatalog? species,
    References? references,
    WorkDetails? workDetails,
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
      // What it counts (S08-9), from [catalog]: "12 boxes" in the PDF.
      practices
          .putIfAbsent(practice.planVersionId, () => [])
          .add(
            practice.toInfo(
              countWord: catalog?.countWordOf(practice.catalogKey),
            ),
          );
    }

    final work = await _entries.getYearWork(propertyId, year);
    final entries = work.entries;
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

    final placeUses = await _featurePractices.getForProperty(propertyId);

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
    // The columns the report reads. `size_bytes` reads through its
    // converter, so a value that isn't a whole number of zero or more
    // reads as null rather than failing the read (S06-25, S07-17; D16,
    // D17).
    final d = db.documents;
    final documentRows =
        await (db.selectOnly(d)
              ..addColumns([
                d.id,
                d.logEntryId,
                d.kind,
                d.fileName,
                d.mimeType,
                d.createdAt,
                d.sizeBytes,
              ])
              ..where(d.propertyId.equals(propertyId) & d.deletedAt.isNull())
              ..orderBy([OrderingTerm.asc(d.id)]))
            .get();
    final documents = [
      for (final row in documentRows)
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
            sizeBytes: row.readWithConverter(d.sizeBytes),
          ),
    ];
    final census = await _readCensus(propertyId, year);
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

    final plans = PropertyPlans(
      versions: [for (final version in versions) version.toInfo()],
      practicesByVersion: practices,
    );

    return ReportInputs(
      boxChecks: await _boxChecks.getForProperty(propertyId),
      boxTargets: await _facts.getForProperty(
        propertyId,
        FeatureFactKeys.targetSpecies,
      ),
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
      plans: plans,
      pickedPlaces: pickedPlacesIn(
        work,
        plans: plans,
        catalog: catalog,
        chosen: (
          uses: placeUses,
          live: [
            for (final feature in features)
              if (feature.deletedAt == null) feature.info,
          ],
        ),
        today: answers.today(),
      ),
      placeUses: placeUses,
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
      symbolChoices: await _symbolChoices.getChoices(propertyId),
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
      surveys: census.surveys,
      harvests: census.harvests,
      measurements: census.measurements,
      species: species,
      propertySpecies: [
        for (final row
            in await (db.select(db.propertySpecies)
                  ..where(
                    (r) =>
                        r.propertyId.equals(propertyId) & r.deletedAt.isNull(),
                  )
                  ..orderBy([
                    (r) => OrderingTerm.asc(r.createdAt),
                    (r) => OrderingTerm.asc(r.id),
                  ]))
                .get())
          row.toInfo().toPropertySpeciesChoice(),
      ],
      references: {
        for (final reference in references?.references ?? const <Reference>[])
          reference.id: ReportReference(
            title: reference.title,
            url: reference.url,
          ),
      },
      entryDetails: await _details.forEntries(entryIds),
      workDetails: workDetails,
      hasPlanFiles: documentRows.any(
        (row) => row.readWithConverter(d.kind) == DocumentKind.planSource,
      ),
    );
  });

  /// Property [propertyId]'s census records of [year] and the year before
  /// (S07-13 AC1), and its routes' live measurements: live surveys and
  /// harvest records of live entries dated in those two years; each
  /// survey with its entry's live links in the order linked, the sums of
  /// its live lines (D58), and when its lines, deleted ones too, last
  /// changed (S07-15 AC4).
  Future<
    ({
      List<ReportSurvey> surveys,
      List<ReportHarvest> harvests,
      Map<String, List<VisibilityMeasurement>> measurements,
    })
  >
  _readCensus(String propertyId, int year) async {
    final e = db.logEntries;
    final from = DateOnlyConverter.format(DateTime.utc(year - 1));
    final to = DateOnlyConverter.format(DateTime.utc(year, 12, 31));
    Expression<bool> liveEntryIn(GeneratedColumn<String> entryId) =>
        e.id.equalsExp(entryId) &
        e.deletedAt.isNull() &
        e.startDate.isBetweenValues(from, to);

    final s = db.censusSurveys;
    final surveyRows = await (db.select(s).join([
      innerJoin(e, liveEntryIn(s.logEntryId)),
    ])..where(s.propertyId.equals(propertyId) & s.deletedAt.isNull())).get();
    final surveys = [
      for (final row in surveyRows)
        (survey: row.readTable(s).toInfo(), date: row.readTable(e).startDate),
    ];
    final entryIds = [for (final survey in surveys) survey.survey.logEntryId];
    // The lines of those surveys, deleted ones too (a line's change, an
    // undone tap among them, changes the survey's "Last changed at",
    // S07-15 AC4), in one query; the totals add the live ones.
    final c = db.censusCounts;
    final lines = <String, List<CensusCount>>{};
    for (final row
        in await (db.select(c).join(
              [
                innerJoin(
                  s,
                  s.id.equalsExp(c.surveyId) &
                      s.propertyId.equals(propertyId) &
                      s.deletedAt.isNull(),
                ),
                innerJoin(e, liveEntryIn(s.logEntryId)),
              ],
            )..orderBy([OrderingTerm.asc(c.createdAt), OrderingTerm.asc(c.id)]))
            .get()) {
      final line = row.readTable(c);
      lines.putIfAbsent(line.surveyId, () => []).add(line);
    }
    final links = <String, List<String>>{};
    if (entryIds.isNotEmpty) {
      for (final link
          in await (db.select(db.entryFeatures)
                ..where(
                  (l) => l.logEntryId.isIn(entryIds) & l.deletedAt.isNull(),
                )
                ..orderBy([
                  (l) => OrderingTerm.asc(l.createdAt),
                  (l) => OrderingTerm.asc(l.id),
                ]))
              .get()) {
        links.putIfAbsent(link.logEntryId, () => []).add(link.mapFeatureId);
      }
    }

    final h = db.harvestRecords;
    final harvestRows = await (db.select(h).join([
      innerJoin(e, liveEntryIn(h.logEntryId)),
    ])..where(h.propertyId.equals(propertyId) & h.deletedAt.isNull())).get();

    final v = db.routeVisibility;
    final measurements = <String, List<VisibilityMeasurement>>{};
    for (final row
        in await (db.select(v)
              ..where(
                (m) => m.propertyId.equals(propertyId) & m.deletedAt.isNull(),
              )
              ..orderBy([
                (m) => OrderingTerm.asc(m.createdAt),
                (m) => OrderingTerm.asc(m.id),
              ]))
            .get()) {
      measurements
          .putIfAbsent(row.mapFeatureId, () => [])
          .add(row.toInfo().toMeasurement());
    }

    return (
      surveys: [
        for (final (:survey, :date) in surveys)
          ReportSurvey(
            survey: survey,
            date: date,
            featureIds: links[survey.logEntryId] ?? const [],
            totals: countTotals([
              for (final line in lines[survey.id] ?? const <CensusCount>[])
                line.toLine().toCountLine(),
            ]),
            linesChangedAt: _latest([
              for (final line in lines[survey.id] ?? const <CensusCount>[])
                line.updatedAt,
            ]),
          ),
      ],
      harvests: [
        for (final row in harvestRows)
          ReportHarvest(
            harvest: row.readTable(h).toInfo(),
            date: row.readTable(e).startDate,
          ),
      ],
      measurements: measurements,
    );
  }

  /// The latest of [instants], or null with none.
  static DateTime? _latest(Iterable<DateTime> instants) {
    DateTime? latest;
    for (final at in instants) {
      if (latest == null || at.isAfter(latest)) latest = at;
    }
    return latest;
  }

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
  /// is none. What "Start from 2025's answers" names (S06-9 AC4). With
  /// [only], those fields' answers alone count.
  Future<int?> latestEarlierYear(
    FormDefinition form,
    String propertyId,
    int year, {
    Set<String>? only,
  }) async {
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
      if ((only == null || only.contains(row.fieldKey)) &&
          readsAsAnswer(form, row.fieldKey, row.value) &&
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
  /// - but never over a value the app has for [year] ([appFilled]; S13-2),
  ///   which would hide this year's work behind last year's answer;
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
    int year, {
    required AppFilledKeys appFilled,
  }) async {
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
      final rows = await _toCopy(
        form,
        propertyId,
        from: from,
        to: year,
        appFilled: appFilled,
      );
      for (final row in rows) {
        await answers.putAnswer(
          propertyId,
          year,
          row.fieldKey,
          row.value,
          s,
          copiedFromYear: from,
        );
      }
      return (fromYear: from, copied: rows.length);
    });
  }

  /// The year [startFromYear] would copy at least one answer from into
  /// property [propertyId]'s [year]; null when it would copy nothing. While
  /// it isn't null, "Start from 2025's answers" is offered (S06-9 AC4 as
  /// S10-6 changed it), whatever the year already has.
  Future<int?> yearToStartFrom(
    FormDefinition form,
    String propertyId,
    int year, {
    required AppFilledKeys appFilled,
  }) => db.transaction(() async {
    final from = await latestEarlierYear(form, propertyId, year);
    if (from == null) return null;
    final rows = await _toCopy(
      form,
      propertyId,
      from: from,
      to: year,
      appFilled: appFilled,
    );
    return rows.isEmpty ? null : from;
  });

  /// What "Use 2025's answers" fills an item's editor with (S11-1): the
  /// answers [startFromYear] would copy into property [propertyId]'s
  /// [year], to [fields] (the item's keys) alone, from the latest earlier
  /// year that has one of those. Null when [year] already has an answer to
  /// one of [fields], or no earlier year has. Writes nothing.
  Future<EarlierAnswers?> earlierAnswersTo(
    FormDefinition form,
    String propertyId,
    int year,
    Set<String> fields, {
    required AppFilledKeys appFilled,
  }) => db.transaction(() async {
    final now = await answers.getYear(propertyId, year);
    if (now.any(
      (row) =>
          fields.contains(row.fieldKey) &&
          readsAsAnswer(form, row.fieldKey, row.value),
    )) {
      return null;
    }
    final from = await latestEarlierYear(form, propertyId, year, only: fields);
    if (from == null) return null;
    final rows = await _toCopy(
      form,
      propertyId,
      from: from,
      to: year,
      appFilled: appFilled,
      only: fields,
    );
    final copied = {for (final row in rows) row.fieldKey: row.value!};
    return copied.isEmpty ? null : (fromYear: from, answers: copied);
  });

  /// The answers of year [from] that a copy into year [to] takes: those
  /// [form] carries whose field has no answer in [to] and that the app has
  /// nothing for ([appFilled]); of [only] alone, when given. By field key,
  /// then id (getYear's order): with two live rows for one key, which only a
  /// merge could leave, the first that reads as an answer.
  Future<List<ReportAnswer>> _toCopy(
    FormDefinition form,
    String propertyId, {
    required int from,
    required int to,
    required AppFilledKeys appFilled,
    Set<String>? only,
  }) async {
    final answered = {
      for (final row in await answers.getYear(propertyId, to))
        if (row.value != null) row.fieldKey,
    };
    final rows = <String, ReportAnswer>{};
    for (final row in await answers.getYear(propertyId, from)) {
      final key = row.fieldKey;
      if (answered.contains(key) ||
          (only != null && !only.contains(key)) ||
          !readsAsAnswer(form, key, row.value)) {
        continue;
      }
      if (answerSpec(form, key)!.carry) rows.putIfAbsent(key, () => row);
    }
    // The items chosen for practices decide what the app fills, so they
    // count as copied first.
    final filled = appFilled({
      for (final MapEntry(:key, value: row) in rows.entries)
        if (itemForPartsOf(form, key) != null) key: row.value!,
    });
    return [
      for (final row in rows.values)
        if (!filled.contains(row.fieldKey)) row,
    ];
  }
}
