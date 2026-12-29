// S06-5: the year's report, the model (core/domain/report/year_report.dart;
// reports design 6.5, 6.7; D51, D52): buildYearReport on plain inputs.
// The rows read by ReportService.readInputs are tested in
// test/core/data/report_service_test.dart.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/catalog/form_file.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/dashboard.dart';
import 'package:wildlife_plan_tracker/core/domain/document_kind.dart';
import 'package:wildlife_plan_tracker/core/domain/entry_rules.dart';
import 'package:wildlife_plan_tracker/core/domain/map/boundary.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/logged_site.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';
import 'package:wildlife_plan_tracker/core/domain/map/symbol_library.dart'
    show SymbolChoices;
import 'package:wildlife_plan_tracker/core/domain/photos/photo_labels.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_rules.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_progress.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';
import 'package:wildlife_plan_tracker/core/domain/report/csv_text.dart';
import 'package:wildlife_plan_tracker/core/domain/report/entry_columns.dart';
import 'package:wildlife_plan_tracker/core/domain/report/report_inputs.dart';
import 'package:wildlife_plan_tracker/core/domain/report/year_report.dart';

import '../../../support/placement_helpers.dart';
import '../../../support/report_fixtures.dart'
    show mapFeature, reportOf, workEntry;

final form = parseFormDefinition(
  File('assets/forms/pwd_888.json').readAsStringSync(),
);

/// Today: Sep 15, 2026, a local calendar date.
final today = DateTime.utc(2026, 9, 15);

// Plan version 1 (2025 on, superseded on Jun 1, 2026) has brush, a pond and
// census; version 2 (from Jun 1, 2026) drops the pond (retired in 2026) and
// adds burning for 2027 only (outside the plan's years in 2026).
final v1 = PlanVersionInfo(
  id: 'v1',
  versionNumber: 1,
  status: PlanVersionStatus.superseded,
  effectiveFrom: DateTime.utc(2025),
  effectiveTo: DateTime.utc(2026, 5, 31),
  startYear: 2025,
);
final v2 = PlanVersionInfo(
  id: 'v2',
  versionNumber: 2,
  status: PlanVersionStatus.active,
  effectiveFrom: DateTime.utc(2026, 6),
  startYear: 2025,
);

PlannedPracticeInfo practice(
  String key,
  Activity activity, {
  double? target,
  List<int> years = const [],
  int order = 0,
}) => PlannedPracticeInfo(
  practiceKey: key,
  activity: activity,
  description: 'Practice $key',
  unit: PracticeUnit.acres,
  targetAmount: target,
  years: years,
  sortOrder: order,
);

final brush = practice('brush', Activity.habitatControl, target: 60);
final pond = practice('pond', Activity.erosionControl, order: 1);
final census = practice('census', Activity.census, order: 2);
final burn = practice(
  'burn',
  Activity.habitatControl,
  years: const [2027],
  order: 3,
);

PropertyPlans plansOf([bool withPlan = true]) => PropertyPlans(
  versions: withPlan ? [v1, v2] : const [],
  practicesByVersion: withPlan
      ? {
          'v1': [brush, pond, census],
          'v2': [brush, census, burn],
        }
      : const {},
);

ReportEntry entry(
  String id,
  DateTime start, {
  String? practiceKey,
  Activity activity = Activity.habitatControl,
  double? amount,
  String? description,
  DateTime? loggedOn,
  GeoPoint? at,
  double? accuracy,
  List<String> features = const [],
  DateTime? deletedAt,
  int minute = 0,
}) => ReportEntry(
  info: EntryInfo(
    id: id,
    practiceKey: practiceKey,
    activity: activity,
    startDate: start,
    amount: amount,
    unit: amount == null ? null : PracticeUnit.acres,
    description: description,
    deletedAt: deletedAt,
  ),
  loggedOn: loggedOn ?? start,
  createdAt: start.add(Duration(hours: 15, minutes: minute)),
  updatedAt: start.add(Duration(hours: 16, minutes: minute)),
  notes: 'Notes of $id',
  loggedLatitude: at?.latitude,
  loggedLongitude: at?.longitude,
  loggedAccuracyM: accuracy,
  featureIds: features,
);

/// A point inside [outline] 1 (the boundary until Jun 1, 2026) and outside
/// [outline] 5 (the boundary from then on, today's).
final inPasture = GeoPoint(30.015, -97.995);

final entries = [
  entry(
    'e1',
    day(2026, 3, 3),
    practiceKey: 'brush',
    amount: 20,
    at: inPasture,
    accuracy: 10,
    features: ['f1', 'f2'],
  ),
  entry(
    'e2',
    day(2026, 4, 10),
    practiceKey: 'brush',
    amount: 15,
    loggedOn: day(2027, 1, 5),
  ),
  entry(
    'e3',
    day(2026, 2, 1),
    practiceKey: 'pond',
    activity: Activity.erosionControl,
    features: ['f9'],
  ),
  entry('e4', day(2026, 7, 1), practiceKey: 'burn'),
  entry(
    'e5',
    day(2026, 8, 2),
    activity: Activity.supplementalWater,
    description: 'Fixed the trough',
    at: GeoPoint(31.5, -99),
    accuracy: 5,
  ),
  // Same day as e1, logged later.
  entry('e6', day(2026, 3, 3), practiceKey: 'brush', amount: 5, minute: 30),
  entry('last-year', day(2025, 6, 1), practiceKey: 'brush'),
  entry(
    'deleted',
    day(2026, 5, 1),
    practiceKey: 'brush',
    deletedAt: DateTime.utc(2026, 5, 2),
  ),
];

final features = [
  ReportFeature(
    MapFeatureInfo(
      id: 'f1',
      type: MapFeatureType.feeder,
      name: 'Feeder 4',
      geometry: spot(1),
      placements: [place('f1-p', null, spot(1))],
    ),
  ),
  ReportFeature(
    MapFeatureInfo(
      id: 'f2',
      type: MapFeatureType.feeder,
      name: 'Old feeder',
      geometry: spot(2),
      placements: [place('f2-p', null, spot(2))],
    ),
    deleted: true,
  ),
  // Taken down on Feb 1, 2025: on 2025's map, not on 2026's.
  ReportFeature(
    MapFeatureInfo(
      id: 'f3',
      type: MapFeatureType.waterSource,
      name: 'Windmill',
      geometry: spot(3),
      placements: [
        place('f3-p', null, spot(3)),
        gone('f3-g', day(2025, 2, 1), order: 1),
      ],
    ),
  ),
  // Put up on Mar 1, 2026: on 2026's map, not on 2025's.
  ReportFeature(
    MapFeatureInfo(
      id: 'f4',
      type: MapFeatureType.waterSource,
      name: 'New trough',
      geometry: spot(4),
      placements: [place('f4-p', day(2026, 3, 1), spot(4))],
    ),
  ),
];

ReportPhoto photo(
  String id, {
  String? entryId,
  String? featureId,
  int position = 1,
  bool include = true,
  bool onPhone = true,
  DateTime? takenOn,
  DateTime? addedOn,
}) => ReportPhoto(
  id: id,
  entryId: entryId,
  featureId: featureId,
  position: position,
  origin: featureId == null ? PhotoOrigin.camera : PhotoOrigin.gallery,
  caption: 'Caption $id',
  includeInReport: include,
  takenOn: takenOn,
  addedOn: addedOn ?? day(2026, 9),
  isOnPhone: onPhone,
);

final photos = [
  photo('p2', entryId: 'e1', position: 2),
  photo('p1', entryId: 'e1'),
  photo('p-off', entryId: 'e1', position: 3, include: false),
  photo('p3', entryId: 'e2', onPhone: false),
  photo('p4', featureId: 'f1', takenOn: day(2026, 5, 5)),
  // Taken in 2025, added in 2026: by the year it was taken.
  photo(
    'p5',
    featureId: 'f1',
    position: 2,
    takenOn: day(2025, 12, 31),
    addedOn: day(2026, 1, 2),
  ),
  // No date taken: the day it was added.
  photo('p6', featureId: 'f1', position: 3, addedOn: day(2026, 2, 2)),
  photo('p7', entryId: 'last-year'),
  photo('p8', featureId: 'f3', takenOn: day(2026, 12, 31), include: false),
];

ReportDocument document(
  String id,
  String fileName, {
  String? entryId,
  DocumentKind kind = DocumentKind.receipt,
  bool onPhone = true,
  DateTime? addedOn,
}) => ReportDocument(
  id: id,
  entryId: entryId,
  kind: kind,
  fileName: fileName,
  addedOn: addedOn ?? day(2026, 3, 4),
  isOnPhone: onPhone,
);

final documents = [
  document('d1', 'receipt.jpg', entryId: 'e1'),
  document('d2', 'invoice.pdf', entryId: 'e1', addedOn: day(2026, 3, 5)),
  document('d3', 'notes.docx', entryId: 'e2', onPhone: false),
  document('d4', 'pond.pdf', entryId: 'e3'),
  document('d5', 'letter.pdf', kind: DocumentKind.letter),
  document('d6', 'deed.png', kind: DocumentKind.other),
  document('d7', 'plan.pdf', kind: DocumentKind.planSource),
  document('d8', 'log.txt', entryId: 'e5'),
  document('d9', 'last-year.pdf', entryId: 'last-year'),
];

final answers = [
  const ReportAnswerInfo(fieldKey: 'package.document.d4', value: 'no'),
  const ReportAnswerInfo(fieldKey: 'package.document.d6', value: 'yes'),
  const ReportAnswerInfo(fieldKey: 'package.document.d7', value: 'yes'),
  const ReportAnswerInfo(fieldKey: 'package.document.d1', value: 'perhaps'),
  const ReportAnswerInfo(fieldKey: 'pwd888.part3.member', value: 'yes'),
];

ReportInputs inputs({
  int year = 2026,
  bool withPlan = true,
  List<ReportEntry>? entryList,
  List<ReportPhoto>? photoList,
  List<ReportDocument>? documentList,
  List<ReportAnswerInfo>? answerList,
}) => ReportInputs(
  symbolChoices: SymbolChoices.none,
  year: year,
  property: const ReportProperty(
    id: 'property-1',
    name: 'Home Ranch',
    county: 'Llano County',
    additionalCounties: ['Burnet County', 'County 48999'],
    totalAcres: 640.5,
  ),
  owners: const [
    ReportOwner(name: 'Pat Smith', street: '1 Main St'),
    ReportOwner(name: 'Lee Smith'),
  ],
  accounts: const [
    ReportAccount(number: 'R-0001', countyName: 'Llano County'),
    ReportAccount(number: 'R-0002'),
  ],
  plans: plansOf(withPlan),
  entries: entryList ?? entries,
  completions: const [CompletionInfo(practiceKey: 'census', year: 2026)],
  features: features,
  boundary: BoundaryReading.readable(outline(5)),
  boundaryRows: [
    boundaryRow('b1', null, outline(1)),
    boundaryRow('b2', day(2026, 6), outline(5), order: 1),
  ],
  photos: photoList ?? photos,
  documents: documentList ?? documents,
  answers: answerList ?? answers,
  form: form,
);

YearReport build({ReportInputs? from, int year = 2026, DateTime? on}) =>
    buildYearReport(
      from ?? inputs(year: year),
      year: year,
      today: on ?? today,
    );

/// The report as plain values, for "an equal report" (AC1).
Object? dump(YearReport r) => {
  'year': r.year,
  'builtOn': r.builtOn,
  'answers': {
    for (final MapEntry(:key, :value) in r.answers.entries)
      key: [value.value, value.copiedFromYear],
  },
  'cover': [
    r.cover.propertyName,
    r.cover.majorityCounty,
    r.cover.additionalCounties,
    [
      for (final a in r.cover.accounts) [a.number, a.countyName],
    ],
    r.cover.totalAcres,
    r.cover.owners,
    r.cover.year,
    r.cover.planVersion?.id,
    [for (final v in r.cover.versionsInEffect) v.id],
    r.cover.builtOn,
  ],
  'summary': r.summary == null ? null : summaryOf(r.summary!),
  'work': [
    for (final g in r.work)
      [
        g.status,
        g.activity,
        g.practice?.practiceKey,
        [
          for (final e in g.entries)
            [
              e.entry.id,
              e.featureNames,
              e.loggedSite,
              e.isLate,
              [for (final p in e.photos) p.id],
            ],
        ],
      ],
  ],
  'csv': csvText(entryColumns, r.exportedEntries),
  'photos': [
    for (final p in r.photos) [p.id, p.isMissing],
  ],
  'documents': [
    for (final d in r.documents) [d.document.id, d.mark],
  ],
  'map': [for (final f in r.mapFeatures) f.id],
  'boundary': [r.boundary.area, r.boundary.reason],
  'sections': r.sections,
};

/// A dashboard as plain values (AC4).
Object summaryOf(YearDashboard d) => [
  d.year,
  d.plan?.version.id,
  [
    for (final p in d.plan?.practices ?? const <PlannedPracticeInfo>[])
      p.practiceKey,
  ],
  [
    for (final p in d.practices)
      [
        p.practice.practiceKey,
        p.status,
        p.entryCount,
        p.loggedTotal,
        p.markedDone,
      ],
  ],
  [
    d.threeOfSeven?.year,
    d.threeOfSeven?.states,
    d.threeOfSeven?.isCurrentYear,
    d.threeOfSeven?.isPastYear,
    d.threeOfSeven?.showOnTrackWarning,
  ],
  [
    for (final g in d.unplanned)
      [
        g.activity,
        [for (final e in g.entries) e.id],
      ],
  ],
  [
    for (final g in d.outsidePlanYears)
      [
        g.practice.practiceKey,
        [for (final e in g.entries) e.id],
      ],
  ],
  [
    for (final g in d.retired)
      [
        g.practice.practiceKey,
        [for (final e in g.entries) e.id],
      ],
  ],
];

void main() {
  group('S06-5 AC1: pure', () {
    test('S06-5 AC1: the same inputs give an equal report', () {
      final a = build();
      final b = build(from: inputs());
      expect(dump(b), dump(a));
      expect(dump(build()), dump(a), reason: 'built twice from one input');
    });

    test('S06-5 AC1: the year and today are passed in: the date built is '
        'today as given', () {
      final report = build(on: DateTime.utc(2026, 12, 31));
      expect(report.builtOn, DateTime.utc(2026, 12, 31));
      expect(report.cover.builtOn, DateTime.utc(2026, 12, 31));
      expect(report.year, 2026);
    });
  });

  group('S06-5 AC3: the cover', () {
    test("S06-5 AC3: the cover's facts are the property's name, counties, "
        'accounts with their counties, total acres, owners, the year, the '
        'version that counts and every version in effect, and the date '
        'built', () {
      final cover = build().cover;
      expect(cover.propertyName, 'Home Ranch');
      expect(cover.majorityCounty, 'Llano County');
      expect(cover.additionalCounties, ['Burnet County', 'County 48999']);
      expect(
        [for (final a in cover.accounts) (a.number, a.countyName)],
        [('R-0001', 'Llano County'), ('R-0002', null)],
      );
      expect(cover.totalAcres, 640.5);
      expect(cover.owners, ['Pat Smith', 'Lee Smith']);
      expect(cover.year, 2026);
      // versionForYear: on today, Sep 15, version 2.
      expect(cover.planVersion, v2);
      expect(cover.versionsInEffect, [v1, v2]);
      expect(cover.builtOn, today);
    });

    test('S06-5 AC3: in the current year, a version that takes effect after '
        'today is not yet in effect; in a past year, every version of the '
        'year is', () {
      final v3 = PlanVersionInfo(
        id: 'v3',
        versionNumber: 3,
        status: PlanVersionStatus.active,
        effectiveFrom: DateTime.utc(2026, 11),
        startYear: 2025,
      );
      final v2Ended = PlanVersionInfo(
        id: 'v2',
        versionNumber: 2,
        status: PlanVersionStatus.superseded,
        effectiveFrom: DateTime.utc(2026, 6),
        effectiveTo: DateTime.utc(2026, 10, 31),
        startYear: 2025,
      );
      final plans = PropertyPlans(
        versions: [v1, v2Ended, v3],
        practicesByVersion: {
          'v1': [brush],
          'v2': [brush],
          'v3': [brush],
        },
      );
      ReportInputs withPlans() => ReportInputs(
        symbolChoices: SymbolChoices.none,
        year: 2026,
        property: const ReportProperty(id: 'property-1', name: 'Home Ranch'),
        plans: plans,
        form: form,
      );
      final now = buildYearReport(withPlans(), year: 2026, today: today);
      expect(now.cover.versionsInEffect, [v1, v2Ended]);
      expect(now.cover.planVersion, v2Ended);
      final later = buildYearReport(
        withPlans(),
        year: 2026,
        today: DateTime.utc(2027, 2, 1),
      );
      expect(later.cover.versionsInEffect, [v1, v2Ended, v3]);
      expect(later.cover.planVersion, v3);
    });
  });

  group('S06-5 AC4: the summary', () {
    test('S06-5 AC4: the summary equals buildYearDashboard for the same '
        'inputs: 3 of 7, each practice planned against done, retired '
        'practices as Home shows them', () {
      final i = inputs();
      final report = build(from: i);
      final dashboard = buildYearDashboard(
        year: 2026,
        today: today,
        plan: i.plans.forYear(2026, today),
        entries: [for (final e in i.entries) e.info],
        completions: i.completions,
        savedPractice: i.plans.latestPractice,
        retired: i.plans.retiredIn(2026, today),
      );
      expect(summaryOf(report.summary!), summaryOf(dashboard));
      // What it says, to be sure the comparison compares something.
      final summary = report.summary!;
      expect(
        [for (final p in summary.practices) p.practice.practiceKey],
        ['brush', 'census'],
      );
      expect(summary.progressOf('brush')!.loggedTotal, 40);
      expect(summary.progressOf('census')!.markedDone, isTrue);
      expect(
        [for (final g in summary.retired) g.practice.practiceKey],
        ['pond'],
      );
      expect(summary.threeOfSeven, isNotNull);
      expect(report.plan!.version, v2);
    });
  });

  group('S06-5 AC5: Work by activity', () {
    test('S06-5 AC5: each live entry of the year is in once, under counted, '
        'retired, outside the plan\'s years or unplanned, in that order', () {
      final report = build();
      expect(
        [
          for (final g in report.work)
            [
              g.status,
              g.activity,
              g.practice?.practiceKey,
              [for (final e in g.entries) e.entry.id],
            ],
        ],
        [
          [
            ExportPlanStatus.planned,
            Activity.habitatControl,
            'brush',
            ['e1', 'e6', 'e2'],
          ],
          [
            ExportPlanStatus.retired,
            Activity.erosionControl,
            'pond',
            ['e3'],
          ],
          [
            ExportPlanStatus.outsidePlanYears,
            Activity.habitatControl,
            'burn',
            ['e4'],
          ],
          [
            ExportPlanStatus.unplanned,
            Activity.supplementalWater,
            null,
            ['e5'],
          ],
        ],
      );
      final ids = [for (final e in report.workEntries) e.entry.id];
      expect(ids.toSet(), hasLength(ids.length));
      expect(ids, isNot(contains('last-year')));
      expect(ids, isNot(contains('deleted')));
    });

    test('S06-5 AC5: each entry has its features (a deleted one by its '
        'name), "Logged on site" read from the boundary on its date, '
        '"Entered late" and its photos', () {
      final work = {for (final e in build().workEntries) e.entry.id: e};
      expect(work['e1']!.featureNames, ['Feeder 4', 'Old feeder']);
      // A feature this build can't find is left out.
      expect(work['e3']!.featureNames, isEmpty);
      // On Mar 3 the boundary was outline 1; today's (outline 5) would read
      // it outside.
      expect(work['e1']!.loggedSite, LoggedSiteStatus.onSite);
      expect(work['e1']!.isLoggedOnSite, isTrue);
      expect(work['e5']!.loggedSite, LoggedSiteStatus.outside);
      expect(work['e2']!.loggedSite, LoggedSiteStatus.notRecorded);
      expect(work['e2']!.isLate, isTrue);
      expect(work['e1']!.isLate, isFalse);
      // Photos with "Include in report" on, by position.
      expect([for (final p in work['e1']!.photos) p.id], ['p1', 'p2']);
      expect([for (final p in work['e2']!.photos) p.id], ['p3']);
    });

    test("S06-5 AC5: the CSV's values are built from the same entries, so "
        'the PDF and the CSV agree', () {
      final report = build();
      expect(
        [for (final e in report.exportedEntries) e.id],
        ['e3', 'e1', 'e6', 'e2', 'e4', 'e5'],
      );
      for (final work in report.workEntries) {
        final e = work.exported;
        expect(e.id, work.entry.id);
        expect(e.planStatus, work.status);
        expect(e.featureNames, work.featureNames);
        expect(e.isLate, work.isLate);
        expect(e.practice, work.practice?.description ?? 'Fixed the trough');
        expect(
          report.exportedEntries.where((x) => identical(x, e)),
          hasLength(1),
        );
      }
      final byId = {for (final e in report.exportedEntries) e.id: e};
      expect(byId['e1']!.loggedOnSite, isTrue);
      expect(byId['e5']!.loggedOnSite, isFalse);
      expect(byId['e2']!.loggedOnSite, isNull);
      expect(byId['e1']!.photoCount, 3, reason: 'every live photo counts');
      expect(byId['e1']!.documentCount, 2);
      expect(byId['e3']!.documentCount, 1, reason: 'answered no, still its');
      expect(byId['e1']!.planVersionNumber, 1);
      expect(byId['e4']!.planVersionNumber, 2);
      expect(byId['e5']!.practice, 'Fixed the trough');
      expect(byId['e1']!.notes, 'Notes of e1');
      expect(byId['e1']!.amount, 20);
      expect(byId['e1']!.unit, PracticeUnit.acres);
      final text = csvText(entryColumns, report.exportedEntries);
      expect(text.split('\r\n'), hasLength(1 + 6 + 1));
      expect(text, contains('Feeder 4; Old feeder'));
    });
  });

  group('S06-5 AC6: the photo appendix', () {
    test(
      'S06-5 AC6: exactly the year\'s photos with "Include in report" '
      'on: an entry\'s by its year, a feature\'s by the year it was taken',
      () {
        final report = build();
        expect(
          [for (final p in report.photos) p.id],
          [
            'p6', // Feb 2, 2026: added, never dated taken
            'p1', // Mar 3: e1, by position
            'p2',
            'p3', // Apr 10: e2
            'p4', // May 5: taken
          ],
        );
      },
    );

    test('S06-5 AC6: a photo this phone doesn\'t hold is marked missing', () {
      final report = build();
      expect(
        {for (final p in report.photos) p.id: p.isMissing},
        {'p6': false, 'p1': false, 'p2': false, 'p3': true, 'p4': false},
      );
    });

    test('S06-5 AC6: a feature\'s photo taken on Dec 31 is in that year\'s '
        'appendix, and the next year\'s isn\'t', () {
      final dec31 = [
        photo('late', featureId: 'f1', takenOn: day(2025, 12, 31)),
        photo('new', featureId: 'f1', takenOn: day(2026, 1, 1)),
      ];
      final y2025 = buildYearReport(
        inputs(year: 2025, photoList: dec31),
        year: 2025,
        today: today,
      );
      expect([for (final p in y2025.photos) p.id], ['late']);
      final y2026 = build(from: inputs(photoList: dec31));
      expect([for (final p in y2026.photos) p.id], ['new']);
    });
  });

  group('S12-4: what the report leaves out', () {
    test("S12-4: a map place's photos of the year with \"Include in report\" "
        'off, by place; not one switched on, of another year, of an entry or '
        'of a deleted place', () {
      final report = build(
        from: inputs(
          photoList: [
            photo('on', featureId: 'f3', addedOn: day(2026, 4)),
            photo('b', featureId: 'f3', position: 3, include: false),
            photo('a', featureId: 'f3', position: 2, include: false),
            // Taken last year, added this year: last year's.
            photo(
              'old',
              featureId: 'f3',
              include: false,
              takenOn: day(2025, 12, 31),
            ),
            photo('n', featureId: 'f4', include: false),
            photo('entry', entryId: 'e1', include: false),
            photo('gone', featureId: 'deleted-place', include: false),
          ],
        ),
      );
      expect(
        [
          for (final place in report.leftOutPlacePhotos)
            (
              place.placeId,
              place.placeName,
              [for (final p in place.photos) p.id].join(' '),
            ),
        ],
        [('f4', 'New trough', 'n'), ('f3', 'Windmill', 'a b')],
      );
      expect([for (final p in report.photos) p.id], ['on']);
    });

    test("S12-4: the property's own documents, in or out; never an entry's "
        'and never a plan file', () {
      final report = build();
      expect([for (final d in report.propertyDocuments) d.id], ['d5', 'd6']);
      expect([for (final d in report.leftOutDocuments) d.id], ['d5']);
      expect(report.hasPlanFiles, isFalse);
    });
  });

  group('S06-5 AC7: supporting documents', () {
    test("S06-5 AC7: an entry's documents are in unless answered no; the "
        "property's own are out unless answered yes; plan files never", () {
      final report = build();
      expect(
        [for (final d in report.documents) d.document.id],
        [
          'd1', // e1, Mar 3; an answer that isn't yes or no is no answer
          'd2',
          'd3', // e2, Apr 10
          'd8', // e5, Aug 2
          'd6', // the property's own, answered yes
        ],
      );
    });

    test('S06-5 AC7: each is marked as a page (an image), "Sent separately" '
        '(a PDF, a Word or text file) or missing (not on this phone)', () {
      expect(
        {for (final d in build().documents) d.document.id: d.mark},
        {
          'd1': ReportDocumentMark.page,
          'd2': ReportDocumentMark.sentSeparately,
          'd3': ReportDocumentMark.missing,
          'd8': ReportDocumentMark.sentSeparately,
          'd6': ReportDocumentMark.page,
        },
      );
      final odd = build(
        from: inputs(
          documentList: [
            document('w', 'report.odt', entryId: 'e1'),
            document('r', 'report.rtf', entryId: 'e1'),
            document('h', 'scan.HEIC', entryId: 'e1'),
            document('gone', 'scan.jpg', entryId: 'e1', onPhone: false),
          ],
        ),
      );
      expect(
        {for (final d in odd.documents) d.document.id: d.mark},
        {
          'w': ReportDocumentMark.sentSeparately,
          'r': ReportDocumentMark.sentSeparately,
          'h': ReportDocumentMark.page,
          'gone': ReportDocumentMark.missing,
        },
      );
    });
  });

  group('S06-5 AC8: the sections', () {
    test("S06-5 AC8: the sections are in design 6.7's order, census and "
        'expenses absent', () {
      expect(build().sections, [
        ReportSection.form,
        ReportSection.cover,
        ReportSection.summary,
        ReportSection.work,
        // S13-3 (2026-12-23): the year's map, with its boundary and places.
        ReportSection.map,
        ReportSection.photos,
        ReportSection.documents,
      ]);
    });

    test('S06-5 AC8: a section with nothing behind it is absent, and the '
        'form and the cover are always there', () {
      final bare = build(
        from: inputs(entryList: [], photoList: [], documentList: []),
      );
      expect(bare.sections, [
        ReportSection.form,
        ReportSection.cover,
        ReportSection.summary,
        ReportSection.map,
      ]);
      final noPhotos = build(from: inputs(photoList: []));
      expect(noPhotos.sections, isNot(contains(ReportSection.photos)));
      expect(noPhotos.sections, contains(ReportSection.documents));
      final noDocuments = build(from: inputs(documentList: []));
      expect(noDocuments.sections, isNot(contains(ReportSection.documents)));
      expect(noDocuments.sections, contains(ReportSection.photos));
      // Every photo turned off: no appendix.
      final allOff = build(
        from: inputs(photoList: [photo('x', entryId: 'e1', include: false)]),
      );
      expect(allOff.photos, isEmpty);
      expect(allOff.sections, isNot(contains(ReportSection.photos)));
    });

    test('S06-5 AC8: with no plan in effect the report still builds, with no '
        'summary; its work is outside the plan or unplanned', () {
      final report = build(from: inputs(withPlan: false));
      expect(report.plan, isNull);
      expect(report.summary, isNull);
      expect(report.cover.planVersion, isNull);
      expect(report.cover.versionsInEffect, isEmpty);
      expect(report.sections, [
        ReportSection.form,
        ReportSection.cover,
        ReportSection.work,
        ReportSection.map,
        ReportSection.photos,
        ReportSection.documents,
      ]);
      expect(
        {for (final g in report.work) g.status},
        {ExportPlanStatus.unplanned},
      );
      expect(report.workEntries, hasLength(6));
      final empty = buildYearReport(
        ReportInputs(
          symbolChoices: SymbolChoices.none,
          year: 2026,
          property: const ReportProperty(id: 'p', name: 'Home Ranch'),
          plans: plansOf(false),
          form: form,
        ),
        year: 2026,
        today: today,
      );
      expect(empty.sections, [ReportSection.form, ReportSection.cover]);
      expect(empty.exportedEntries, isEmpty);
    });

    test("S06-5 AC8: the sections' names are the stored keys of "
        '`reports.sections`', () {
      expect(
        [for (final s in ReportSection.values) s.name],
        [
          'form',
          'cover',
          'summary',
          'work',
          'census',
          // S17-8 (2026-12-29).
          'nestBoxes',
          'map',
          'photos',
          'documents',
          'expenses',
        ],
      );
    });
  });

  test("S13-4: a place's photos are in the map's key and an entry's in the "
      "appendix, each once; with no map, a place's is in the appendix", () {
    final report = build();
    expect(
      {
        for (final MapEntry(:key, :value) in report.placePhotos.entries)
          key: [for (final photo in value) photo.id],
      },
      {
        'f1': ['p6', 'p4'],
      },
    );
    final appendix = [for (final photo in report.appendixPhotos) photo.id];
    expect(appendix, isNot(anyOf(contains('p4'), contains('p6'))));
    expect(
      [...appendix, 'p4', 'p6']..sort(),
      [for (final photo in report.photos) photo.id]..sort(),
    );

    final noMap = reportOf(
      features: const [
        ReportFeature(
          MapFeatureInfo(
            id: 'f1',
            type: MapFeatureType.feeder,
            name: 'Old feeder',
            geometry: null,
            unreadableReason: 'Circle',
          ),
        ),
      ],
      photos: [photo('p4', featureId: 'f1', takenOn: day(2026, 5, 5))],
    );
    expect(noMap.map, isNull);
    expect(noMap.placePhotos, isEmpty);
    expect(noMap.appendixPhotos, hasLength(1));
    expect(noMap.sections, contains(ReportSection.photos));
  });

  group("S13-3: the year's map", () {
    test('S13-3: the section is absent when the year has no boundary and no '
        'place, and there with either', () {
      expect(reportOf().map, isNull);
      expect(reportOf().sections, isNot(contains(ReportSection.map)));
      for (final report in [
        reportOf(boundary: BoundaryReading.readable(outline(1))),
        reportOf(features: [mapFeature('f1', MapFeatureType.feeder, 1)]),
      ]) {
        expect(report.map, isNotNull);
        expect(report.sections, contains(ReportSection.map));
      }
    });

    test("S13-3: it is the report's year's: its boundary, the places that "
        'were there, and as worked those its own entries are linked to', () {
      final map = build().map!;
      expect(map.boundary, outline(5));
      expect({for (final p in map.places) p.feature.id}, {'f1', 'f4'});
      final past = build(year: 2025).map!;
      expect(past.boundary, outline(1));
      expect({for (final p in past.places) p.feature.id}, {'f1', 'f3'});

      // The same feeder, worked in 2026 only.
      YearReport linked(int year) => reportOf(
        year: year,
        features: [
          mapFeature('f1', MapFeatureType.feeder, 1),
          mapFeature('f2', MapFeatureType.feeder, 2),
        ],
        entries: [
          if (year == 2026)
            workEntry(
              'e1',
              day(2026, 2, 3),
              activity: Activity.supplementalFood,
              featureIds: ['f1'],
            ),
        ],
      );
      Map<String, bool> worked(int year) => {
        for (final p in linked(year).map!.places) p.feature.id: p.worked,
      };
      expect(worked(2026), {'f1': true, 'f2': false});
      expect(worked(2025), {'f1': false, 'f2': false});
    });
  });

  group('S06-5 AC9: a past year', () {
    test("S06-5 AC9: a past year reads that year's plan versions, features "
        "and boundary, and today's owner and tract details", () {
      final past = build(year: 2025);
      expect(past.plan!.version, v1);
      expect(past.cover.planVersion, v1);
      expect(past.cover.versionsInEffect, [v1]);
      expect(
        [for (final p in past.plan!.practices) p.practiceKey],
        ['brush', 'pond', 'census'],
      );
      // The windmill came down on Feb 1, 2025, the trough went up on Mar 1,
      // 2026: each year's map has its own.
      expect([for (final f in past.mapFeatures) f.id], ['f1', 'f3']);
      expect([for (final f in build().mapFeatures) f.id], ['f1', 'f4']);
      // The boundary of 2025 is outline 1; 2026's ends as outline 5.
      expect(past.boundary.area, outline(1));
      expect(build().boundary.area, outline(5));
      // Today's owners, accounts and tract details.
      expect(past.cover.owners, ['Pat Smith', 'Lee Smith']);
      expect(past.cover.accounts.map((a) => a.number), ['R-0001', 'R-0002']);
      expect(past.cover.propertyName, 'Home Ranch');
      expect(past.cover.totalAcres, 640.5);
      // The year's entries only.
      expect([for (final e in past.workEntries) e.entry.id], ['last-year']);
      expect(past.summary!.year, 2025);
    });
  });

  group('QA S06-5 (round 2)', () {
    PlanVersionInfo version(
      String id,
      int number,
      DateTime? from, {
      DateTime? to,
      PlanVersionStatus status = PlanVersionStatus.superseded,
      int startYear = 2020,
      int? endYear,
    }) => PlanVersionInfo(
      id: id,
      versionNumber: number,
      status: status,
      effectiveFrom: from,
      effectiveTo: to,
      startYear: startYear,
      endYear: endYear,
    );

    ReportInputs withPlans(
      List<PlanVersionInfo> versions, {
      Map<String, List<PlannedPracticeInfo>>? practices,
      List<ReportEntry> entryList = const [],
      BoundaryReading boundary = const BoundaryReading.none(),
    }) => ReportInputs(
      symbolChoices: SymbolChoices.none,
      year: 2026,
      property: const ReportProperty(id: 'property-1', name: 'Home Ranch'),
      plans: PropertyPlans(
        versions: versions,
        practicesByVersion:
            practices ?? {for (final v in versions) v.id: const []},
      ),
      entries: entryList,
      boundary: boundary,
      form: form,
    );

    test('QA S06-5 AC3 (round 2): the versions in effect during the year, '
        'at its first and last days and, in the current year, up to today '
        '(a version that ended on Dec 31 of the year before is out; one in '
        'effect only on Jan 1 is in; a draft never is)', () {
      final versions = [
        version('ended', 1, day(2020), to: day(2024, 12, 31)),
        version('one-day', 2, day(2025), to: day(2025)),
        version('middle', 3, day(2025, 1, 2), to: day(2025, 12, 30)),
        version('last-day', 4, day(2025, 12, 31), to: day(2025, 12, 31)),
        version('to-yesterday', 5, day(2026), to: day(2026, 9, 14)),
        version('today', 6, day(2026, 9, 15), to: day(2026, 9, 15)),
        version(
          'tomorrow',
          7,
          day(2026, 9, 16),
          status: PlanVersionStatus.active,
        ),
        version('draft', 8, null, status: PlanVersionStatus.draft),
      ];
      final past = buildYearReport(
        withPlans(versions),
        year: 2025,
        today: today,
      );
      expect(
        [for (final v in past.cover.versionsInEffect) v.id],
        ['one-day', 'middle', 'last-day'],
      );
      expect(past.cover.planVersion!.id, 'last-day');
      final current = buildYearReport(
        withPlans(versions),
        year: 2026,
        today: today,
      );
      expect(
        [for (final v in current.cover.versionsInEffect) v.id],
        ['to-yesterday', 'today'],
      );
      expect(current.cover.planVersion!.id, 'today');
    });

    test('QA S06-5 AC5 (round 2): "Work by activity" and the CSV hold the '
        "same entries: each of the year's live entries once, as the same "
        'ExportedEntry, whatever its practice; Jan 1 and Dec 31 are in the '
        "year, the days either side of it aren't", () {
      final list = [
        ...entries,
        entry('ghost', day(2026, 6, 6), practiceKey: 'no-such-practice'),
        entry('dec-31', day(2026, 12, 31), practiceKey: 'census'),
        entry('jan-1-next', day(2027), practiceKey: 'census'),
        entry('dec-31-before', day(2025, 12, 31), practiceKey: 'census'),
        entry('jan-1', day(2026), practiceKey: 'brush'),
      ];
      final report = buildYearReport(
        inputs(entryList: list),
        year: 2026,
        today: DateTime.utc(2027, 1, 5),
      );
      final live = [
        for (final e in list)
          if (e.info.deletedAt == null && e.info.startDate.year == 2026) e.id,
      ]..sort();
      final work = [for (final e in report.workEntries) e.entry.id];
      expect([...work]..sort(), live);
      expect(work.toSet(), hasLength(work.length));
      expect([for (final e in report.exportedEntries) e.id]..sort(), live);
      for (final e in report.workEntries) {
        expect(
          report.exportedEntries.where((x) => identical(x, e.exported)),
          hasLength(1),
          reason: e.entry.id,
        );
        expect(e.exported.id, e.entry.id);
        expect(e.exported.planStatus, e.status);
        expect(e.exported.isLate, e.isLate);
        expect(e.exported.featureNames, e.featureNames);
      }
      expect(
        [for (final e in report.exportedEntries) e.id],
        [for (final e in sortExportedEntries(report.exportedEntries)) e.id],
      );
      // One CSV row per entry, after the header.
      final rows = csvText(
        entryColumns,
        report.exportedEntries,
      ).split('\r\n').where((line) => line.isNotEmpty);
      expect(rows, hasLength(live.length + 1));
    });

    test('QA S06-5 AC8 (round 2): each section is there only with something '
        "behind it: a feature's photo gives the map's key, the "
        "property's own document answered yes gives the documents, and an "
        "entry's documents all answered no give none", () {
      final photosOnly = build(
        from: inputs(
          entryList: const [],
          photoList: [photo('p4', featureId: 'f1', takenOn: day(2026, 5, 5))],
          documentList: [document('d6', 'deed.png', kind: DocumentKind.other)],
          answerList: const [
            ReportAnswerInfo(fieldKey: 'package.document.d6', value: 'yes'),
          ],
        ),
      );
      expect(photosOnly.sections, [
        ReportSection.form,
        ReportSection.cover,
        ReportSection.summary,
        // S13-4 (2026-12-23): a place's photo prints in the map's key, so
        // there is no appendix with only that.
        ReportSection.map,
        ReportSection.documents,
      ]);
      expect(
        [for (final d in photosOnly.documents) d.mark],
        [ReportDocumentMark.page],
      );
      final answeredNo = build(
        from: inputs(
          entryList: [entries.first],
          photoList: const [],
          documentList: [document('d1', 'receipt.jpg', entryId: 'e1')],
          answerList: const [
            ReportAnswerInfo(fieldKey: 'package.document.d1', value: 'no'),
          ],
        ),
      );
      expect(answeredNo.documents, isEmpty);
      expect(answeredNo.sections, [
        ReportSection.form,
        ReportSection.cover,
        ReportSection.summary,
        ReportSection.work,
        ReportSection.map,
      ]);
      // The entry's document still counts in the CSV (reading 6).
      expect(answeredNo.exportedEntries.single.documentCount, 1);
    });
  });
  group('S06-5 AC10: the versions in effect, by their dates alone', () {
    // Version 1 (plan years 2021 to 2025) is in effect until version 2
    // takes effect on Mar 1, 2026 (the criterion's example).
    final old = PlanVersionInfo(
      id: 'old',
      versionNumber: 1,
      status: PlanVersionStatus.superseded,
      effectiveFrom: DateTime.utc(2021),
      effectiveTo: DateTime.utc(2026, 2, 28),
      startYear: 2021,
      endYear: 2025,
    );
    final next = PlanVersionInfo(
      id: 'next',
      versionNumber: 2,
      status: PlanVersionStatus.active,
      effectiveFrom: DateTime.utc(2026, 3),
      startYear: 2026,
    );
    const draft = PlanVersionInfo(
      id: 'draft',
      versionNumber: 3,
      status: PlanVersionStatus.draft,
    );
    ReportInputs plansOnly(List<ReportEntry> entryList) => ReportInputs(
      symbolChoices: SymbolChoices.none,
      year: 2026,
      property: const ReportProperty(id: 'p', name: 'Home Ranch'),
      plans: PropertyPlans(
        versions: [old, next, draft],
        practicesByVersion: {
          'old': [brush],
          'next': [census],
          'draft': const [],
        },
      ),
      entries: entryList,
      form: form,
    );

    test('S06-5 AC10: a version in effect in January whose plan years ended '
        'the year before is on the cover, beside the one that counts; the '
        "CSV names it for January's work; a draft never is", () {
      final report = buildYearReport(
        plansOnly([entry('jan', day(2026, 1, 20), practiceKey: 'brush')]),
        year: 2026,
        today: today,
      );
      expect(report.cover.versionsInEffect, [old, next]);
      expect(report.cover.planVersion, next, reason: 'versionForYear');
      expect(report.exportedEntries.single.planVersionNumber, 1);
    });

    test('S06-5 AC10: every "Plan version" the CSV names for the year\'s '
        'entries is on the cover; in the current year only up to today', () {
      final report = buildYearReport(
        plansOnly([
          entry('jan', day(2026, 1, 20), practiceKey: 'brush'),
          entry('apr', day(2026, 4, 2), practiceKey: 'census'),
        ]),
        year: 2026,
        today: today,
      );
      final onCover = {
        for (final v in report.cover.versionsInEffect) v.versionNumber,
      };
      expect(report.exportedEntries, hasLength(2));
      for (final e in report.exportedEntries) {
        expect(onCover, contains(e.planVersionNumber), reason: e.id);
      }
      // Before version 2 took effect, only version 1 is in effect so far.
      final early = buildYearReport(
        plansOnly(const []),
        year: 2026,
        today: DateTime.utc(2026, 2, 10),
      );
      expect(early.cover.versionsInEffect, [old]);
      // 2025: version 1 alone; 2020, before any: none.
      expect(
        buildYearReport(
          plansOnly(const []),
          year: 2025,
          today: today,
        ).cover.versionsInEffect,
        [old],
      );
      expect(
        buildYearReport(
          plansOnly(const []),
          year: 2020,
          today: today,
        ).cover.versionsInEffect,
        isEmpty,
      );
    });

    test('S06-5 AC10: a version whose every day a higher version also covers '
        'is never given by versionInEffectOn, so it is not on the cover', () {
      final hidden = PlanVersionInfo(
        id: 'hidden',
        versionNumber: 1,
        status: PlanVersionStatus.superseded,
        effectiveFrom: DateTime.utc(2026, 4),
        effectiveTo: DateTime.utc(2026, 4, 30),
        startYear: 2026,
      );
      final wide = PlanVersionInfo(
        id: 'wide',
        versionNumber: 2,
        status: PlanVersionStatus.active,
        effectiveFrom: DateTime.utc(2026),
        startYear: 2026,
      );
      final report = buildYearReport(
        ReportInputs(
          symbolChoices: SymbolChoices.none,
          year: 2026,
          property: const ReportProperty(id: 'p', name: 'Home Ranch'),
          plans: PropertyPlans(
            versions: [hidden, wide],
            practicesByVersion: {'hidden': const [], 'wide': const []},
          ),
          form: form,
        ),
        year: 2026,
        today: today,
      );
      expect(report.cover.versionsInEffect, [wide]);
    });
  });

  group('S06-7 AC9: "Logged on site" in the CSV', () {
    test('S06-7 AC9: on site is "Yes"; too rough and outside are "No"; no '
        'position, no boundary on the date and a boundary this build '
        "can't read are blank", () {
      final list = [
        entry('on', day(2026, 3, 3), at: inPasture, accuracy: 10),
        entry('rough', day(2026, 3, 4), at: inPasture, accuracy: 500),
        entry('out', day(2026, 3, 5), at: GeoPoint(31.5, -99), accuracy: 5),
        entry('none', day(2026, 3, 6)),
      ];
      YearReport withBoundary(
        BoundaryReading boundary,
        List<ReportEntry> entryList, {
        bool rows = true,
      }) => buildYearReport(
        ReportInputs(
          symbolChoices: SymbolChoices.none,
          year: 2026,
          property: const ReportProperty(id: 'property-1', name: 'Home Ranch'),
          plans: plansOf(),
          entries: entryList,
          boundary: boundary,
          boundaryRows: rows
              ? [
                  boundaryRow('b1', null, outline(1)),
                  boundaryRow('b2', day(2026, 6), outline(5), order: 1),
                ]
              : const [],
          form: form,
        ),
        year: 2026,
        today: today,
      );
      final seen = <LoggedSiteStatus, bool?>{};
      void read(YearReport report) {
        for (final e in report.workEntries) {
          seen[e.loggedSite] = e.exported.loggedOnSite;
          expect(e.isLoggedOnSite, e.loggedSite == LoggedSiteStatus.onSite);
        }
      }

      read(withBoundary(BoundaryReading.readable(outline(5)), list));
      final positioned = [list.first];
      read(withBoundary(const BoundaryReading.none(), positioned, rows: false));
      read(
        withBoundary(
          const BoundaryReading.unreadable('A newer geometry'),
          positioned,
          rows: false,
        ),
      );
      expect(seen, {
        LoggedSiteStatus.onSite: true,
        LoggedSiteStatus.tooRough: false,
        LoggedSiteStatus.outside: false,
        LoggedSiteStatus.notRecorded: null,
        LoggedSiteStatus.noBoundary: null,
        LoggedSiteStatus.unreadableBoundary: null,
      });
      expect(seen.keys, unorderedEquals(LoggedSiteStatus.values));
      // The CSV's cells: "Yes", "No" and blank.
      final column = entryColumns.singleWhere(
        (c) => c.header == 'Logged on site',
      );
      expect(
        [
          for (final v in [true, false, null]) csvCell(column, v),
        ],
        ['Yes', 'No', ''],
      );
    });
  });

  group('QA S06-5 AC10 (round 3): the versions in effect, by dates alone', () {
    PlanVersionInfo version(
      String id,
      int number,
      DateTime from, {
      DateTime? to,
      PlanVersionStatus status = PlanVersionStatus.superseded,
      int startYear = 2020,
      int? endYear,
    }) => PlanVersionInfo(
      id: id,
      versionNumber: number,
      status: status,
      effectiveFrom: from,
      effectiveTo: to,
      startYear: startYear,
      endYear: endYear,
    );
    YearReport reportFor(
      List<PlanVersionInfo> versions,
      int year,
      DateTime today, [
      List<ReportEntry> entries = const [],
    ]) => buildYearReport(
      ReportInputs(
        symbolChoices: SymbolChoices.none,
        year: year,
        property: const ReportProperty(id: 'p', name: 'Home Ranch'),
        plans: PropertyPlans(
          versions: versions,
          practicesByVersion: {for (final v in versions) v.id: const []},
        ),
        entries: entries,
        form: form,
      ),
      year: year,
      today: today,
    );
    List<String> ids(YearReport report) => [
      for (final v in report.cover.versionsInEffect) v.id,
    ];

    test('QA S06-5 AC10 (round 3): a past year: a version on Jan 1 only '
        '(plan years ended before) and one from Dec 31 only are on the '
        'cover; one ended Dec 31 before and one from Jan 1 after are not; '
        'an entry on every day of the year names a version on the cover', () {
      final versions = [
        version(
          'ended before',
          1,
          day(2020),
          to: day(2025, 12, 31),
          endYear: 2024,
        ),
        version('jan 1', 2, day(2026), to: day(2026), endYear: 2025),
        version('middle', 3, day(2026, 1, 2), to: day(2026, 12, 30)),
        version('dec 31', 4, day(2026, 12, 31), to: day(2026, 12, 31)),
        version(
          'next year',
          5,
          day(2027),
          status: PlanVersionStatus.active,
          startYear: 2027,
        ),
        const PlanVersionInfo(
          id: 'draft',
          versionNumber: 6,
          status: PlanVersionStatus.draft,
          startYear: 2026,
        ),
      ];
      final entries = [
        for (
          var d = day(2026);
          d.year == 2026;
          d = d.add(const Duration(days: 1))
        )
          entry('e${d.month}-${d.day}', d),
      ];
      expect(entries, hasLength(365));
      final report = reportFor(versions, 2026, day(2027, 3), entries);
      expect(ids(report), ['jan 1', 'middle', 'dec 31']);
      final onCover = {
        for (final v in report.cover.versionsInEffect) v.versionNumber,
      };
      expect(report.exportedEntries, hasLength(365));
      final named = {
        for (final e in report.exportedEntries) e.planVersionNumber,
      };
      expect(named, onCover);
      // The version that counts is still Dec 31's (versionForYear).
      expect(report.cover.planVersion?.id, 'dec 31');
    });

    test('QA S06-5 AC10 (round 3): the current year runs to today: on Dec 30 '
        "a version from Dec 31 isn't on the cover yet, on Dec 31 it is", () {
      final versions = [
        version('old', 1, day(2020), to: day(2026, 12, 30), endYear: 2025),
        version(
          'new',
          2,
          day(2026, 12, 31),
          status: PlanVersionStatus.active,
          startYear: 2027,
        ),
      ];
      expect(ids(reportFor(versions, 2026, day(2026, 12, 30))), ['old']);
      expect(ids(reportFor(versions, 2026, day(2026, 12, 31))), ['old', 'new']);
      // A year after it: the new version alone; a year before any: none.
      expect(ids(reportFor(versions, 2027, day(2027, 2))), ['new']);
      expect(ids(reportFor(versions, 2019, day(2027, 2))), isEmpty);
    });

    test('QA S06-5 AC10 (round 3): a leap year: a version in effect on Feb 29 '
        'only is on the cover; a version never in effect (it ends the day '
        'before it begins) never is', () {
      final versions = [
        version('base', 1, day(2020)),
        version('leap day', 2, day(2024, 2, 29), to: day(2024, 2, 29)),
        version('never', 3, day(2024, 5, 2), to: day(2024, 5, 1)),
      ];
      expect(ids(reportFor(versions, 2024, day(2026, 9, 15))), [
        'base',
        'leap day',
      ]);
    });
  });
}
