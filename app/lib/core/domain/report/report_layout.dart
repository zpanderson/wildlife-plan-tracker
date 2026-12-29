/// The evidence sections, laid out as a flat list of blocks (S06-12 AC1;
/// D52, D53; reports design 6.7): the cover and index, the summary, "Work
/// by activity", the census (S07-13), the nest boxes (S17-8), the map (S13-3), the photos and the
/// supporting documents, in design 6.7's order, after the form's pages
/// (`layoutForm`).
///
/// Pure: [layoutReport] reads the year's report (S06-5), the form's pages
/// (for the form's page count and the page to sign) and the bundled fonts'
/// metrics (which characters print), and nothing else. The renderer in
/// `core/report/pdf/` draws each block as it is; it adds only what needs
/// the finished pages (a section's first page in the index, the footer's
/// "Page 12 of 38") and the photos' pictures.
///
/// **The layout rule (D53).** Text a person can make long (notes, answers about
/// a job, captions, descriptions, file names, lists of map features) is a [ReportParagraph]:
/// a block of its own, one per paragraph, which the renderer puts straight
/// into the page list, so it can cross a page. Every other block holds only
/// values of 200 characters or fewer in its [ReportBlock.cells] (a row, a
/// column or a cell), which a test walks on a worst-case report.
library;

import 'package:characters/characters.dart';

import '../about_texts.dart';
import '../activity.dart';
import '../attachments.dart';
import '../census/census_line.dart' show nothingCountedText, surveyCountLines;
import '../census/census_advice.dart' show smallAcreagesNote;
import '../census/census_amount.dart' show censusUnitWord;
import '../census/census_kinds.dart' show CensusKind;
import '../census/census_texts.dart'
    show censusKindLabel, censusPerformedByLabel;
import '../census/count_texts.dart' show countWeatherLine, routeChoiceText;
import '../census/herd_texts.dart';
import '../census/nest_box_texts.dart'
    show nestBoxRoundLine, nestBoxSeasonFigures;
import '../census/observation.dart' show observedFromLabel, observedFromLine;
import '../census/species.dart' show ClassLabel;
import '../advice.dart';
import '../entry_detail.dart';
import '../formatting.dart';
import '../map/geo_point.dart';
import '../map/feature_details.dart' show noActivityLabel;
import '../map/geometry.dart' show unreadableShapeLabel;
import '../map/logged_site.dart';
import '../map/map_feature.dart' show MapFeatureInfo;
import '../map/map_legend.dart';
import '../map/activity_colors.dart';
import '../map/symbol_credits.dart' show symbolCredits;
import '../photos/photo_labels.dart';
import '../photos/photo_location.dart';
import '../retired_practices.dart';
import 'attached_pdfs.dart';
import 'census_section.dart';
import 'entry_columns.dart';
import 'fill_rules.dart';
import 'font_metrics.dart';
import 'form_definition.dart';
import 'form_layout.dart';
import 'form_values.dart';
import 'map_key.dart';
import 'nest_box_section.dart';
import 'printable_text.dart';
import 'report_inputs.dart';
import 'report_map.dart';
import 'report_properties.dart';
import 'report_review.dart';
import 'year_report.dart';

// ---------------------------------------------------------------- the texts

/// The cover's title (S06-12 AC2): "2026 Wildlife Management Annual Report".
String reportCoverTitle(int year) => '$year Wildlife Management Annual Report';

/// The cover's facts, as labels (S06-12 AC2; S06-5 AC3).
const coverPropertyLabel = 'Property';
const coverMajorityCountyLabel = 'Majority county';
const coverAdditionalCountiesLabel = 'Additional counties';
const coverAccountsLabel = 'Appraisal accounts';
const coverTotalAcresLabel = 'Total acres';
const coverPlanVersionLabel = 'Plan version';
const coverPlanVersionsLabel = 'Plan versions';
const coverYearLabel = 'Year';
const coverOwnersLabel = 'Owners';
const coverBuiltLabel = 'Built';

/// The cover's "Plan version" with no plan in effect in the year (S06-13
/// AC4's words for a built report with none).
const noPlanInEffectText = 'No plan in effect';

/// The cover's statement about the form (S06-12 AC3; design 6.10):
/// "Pages 1 to 9 are TPWD's form PWD 888-W7000 (07/08), filled in and
/// printed by Wildlife Plan Tracker 0.6.0. They are not a TPWD
/// publication."
String formStatementText({
  required int formPages,
  required String formNumber,
  required String formRevision,
  required String appVersion,
}) =>
    'Pages 1 to $formPages are TPWD\'s form $formNumber ($formRevision), '
    'filled in and printed by $appDisplayName ${appVersionName(appVersion)}. '
    'They are not a TPWD publication.';

/// The index's heading (S06-12 AC2).
const contentsTitle = 'Contents';

/// The sections' titles and bookmarks (S06-12 AC1, AC2; RPT-2's names);
/// null for the sections no report has yet.
String? reportSectionTitle(ReportSection section) => switch (section) {
  ReportSection.form => 'TPWD form PWD-888',
  ReportSection.cover => 'Cover and contents',
  ReportSection.summary => 'Summary',
  ReportSection.work => 'Work by activity',
  ReportSection.photos => 'Photos',
  ReportSection.documents => 'Supporting documents',
  ReportSection.census => CensusReportTexts.title,
  ReportSection.nestBoxes => NestBoxReportTexts.title,
  ReportSection.map => 'Map',
  ReportSection.expenses => null,
};

/// "Work by activity"'s groups (S06-12 AC4).
String workStatusTitle(ExportPlanStatus status) => switch (status) {
  ExportPlanStatus.planned => 'Counted toward the plan',
  ExportPlanStatus.retired => 'Retired practices',
  ExportPlanStatus.outsidePlanYears => "Outside the plan's years",
  ExportPlanStatus.unplanned => 'Unplanned work',
};

/// An entry's marks (S06-12 AC4): the entry screen's chip (LOG-14) and the
/// CSV's column (LOG-8).
const loggedOnSiteText = loggedOnSiteChip;
const enteredLateText = 'Entered late';

/// A photo's source (S06-12 AC5; PHO-10).
String photoSourceText(PhotoOrigin origin) => switch (origin) {
  PhotoOrigin.camera => 'Taken in the app',
  PhotoOrigin.gallery => 'From the gallery',
};

/// A photo this phone doesn't hold (S06-12 AC5; design 6.7).
const photoNotOnPhoneText =
    "This photo wasn't on the phone that built the report.";

/// A photo this phone holds whose report copy couldn't be made, in its
/// frame (S06-12 AC5).
const photoNotAddedText = "This photo couldn't be added to the report.";

/// An image document this phone holds whose report copy couldn't be made,
/// in its frame (S06-12 AC6).
const imageNotAddedText = "This image couldn't be added to the report.";

/// A document not put into the PDF (S06-12 AC6; design 6.7).
const sentSeparatelyText = 'Sent separately';

/// A document this phone doesn't hold, at the end of its kind line in the
/// documents list, in place of [sentSeparatelyText] (S06-12 AC6).
const documentNotOnPhoneText = 'Not on the phone that built the report';

/// The map page's title (S13-3; map-work.md 1.2): "Oak Hollow · 2026 map".
String mapPageTitle(String propertyName, int year) =>
    '$propertyName$lineSeparator$year map';

/// Under a map with imagery: the layer's own credit (D39).
String imageryCreditText(String attribution) => 'Imagery: $attribution';

/// Under a map on a plain ground (D93).
const noImageryText =
    "Aerial imagery wasn't on this phone when this report was built.";

/// When the year has a boundary this version can't read (D16).
const mapBoundaryUnreadableText =
    "The property boundary can't be shown in this version.";

/// The map's legend.
String workLoggedText(int year) => 'Work logged in $year';
String noWorkLoggedText(int year, {bool follows = false}) =>
    '${follows ? 'no' : 'No'} work logged in $year';
const boundaryLegendText = 'Property boundary';
const sharedMarkerText = 'Places close together';

/// "Activities met in 2026" and "3 of 7": Home's 3-of-7 card's words.
String activitiesMetTitle(int year) => 'Activities met in $year';
String activitiesMetCount(int met) => '$met of ${Activity.values.length}';

/// The app's footer, from the cover on (S06-12 AC2; design 6.7): "Home
/// Ranch · 2026 · Page 12 of 38".
String appFooterText(String propertyName, int year, int page, int pages) =>
    '$propertyName · $year · Page $page of $pages';

/// The separator between the parts of a line: " · ".
const lineSeparator = ' · ';

// ---------------------------------------------------------------- the type

/// The type a block is set in: a bundled font file and a size in points.
enum ReportTextStyle {
  /// The cover's title.
  title(FormFontFile.sansBold, 20),

  /// The property's name under it.
  subtitle(FormFontFile.sansRegular, 14),

  /// A section's title.
  heading(FormFontFile.sansBold, 16),

  /// A heading inside a section.
  subheading(FormFontFile.sansBold, 13),

  /// A group's heading (a practice, an activity).
  groupHeading(FormFontFile.sansBold, 11),

  /// The text.
  body(FormFontFile.sansRegular, 10),

  /// A label, a name, an entry's line.
  strong(FormFontFile.sansBold, 10),

  /// A photo's details, a document's.
  detail(FormFontFile.sansItalic, 9),

  /// The app's footer.
  footer(FormFontFile.sansRegular, 8);

  const ReportTextStyle(this.file, this.size);

  /// The bundled file it prints in: one of the files the form prints in, so
  /// the package embeds each once (D53 as amended, O70).
  final FormFontFile file;
  final double size;
}

// --------------------------------------------------------------- the blocks

/// One block of a section, in the page list's order.
sealed class ReportBlock {
  const ReportBlock();

  /// The texts this block puts in a row, a column or a cell: each of them
  /// 200 characters or fewer (D53). A [ReportParagraph] puts none there.
  List<String> get cells;

  /// What `printableText` replaced with "?" in this block's texts, each
  /// with its place in the package (S06-21): one for each character
  /// replaced, in the order of its texts. Empty for a block that prints
  /// none of a person's text, and for the cover's repeats of the
  /// property's name when Part I prints it ([layoutReport]).
  List<UnprintablePlace> get unprintable => const [];
}

/// A paragraph: text that can cross a page, a direct child of the page list
/// (D53). Notes, captions, descriptions and the lines that hold them.
final class ReportParagraph extends ReportBlock {
  const ReportParagraph(
    this.text, {
    this.style = ReportTextStyle.body,
    this.indent = 0,
    this.closesBox = false,
    this.unprintable = const [],
  });

  final String text;
  final ReportTextStyle style;

  @override
  final List<UnprintablePlace> unprintable;

  /// Its left indent, in points.
  final double indent;

  /// Whether it is drawn as the end of the box above it (a missing photo's
  /// caption, inside its box): with sides and a bottom edge.
  final bool closesBox;

  @override
  List<String> get cells => const [];

  @override
  String toString() => 'ReportParagraph(${style.name}, $text)';
}

/// A heading of the app's own words.
final class ReportHeading extends ReportBlock {
  const ReportHeading(
    this.text, {
    this.style = ReportTextStyle.subheading,
    this.unprintable = const [],
  });

  final String text;
  final ReportTextStyle style;

  @override
  final List<UnprintablePlace> unprintable;

  @override
  List<String> get cells => [text];

  @override
  String toString() => 'ReportHeading(${style.name}, $text)';
}

/// A row of short values side by side: a label and a value, a state, a
/// status. Each cell takes its share of the width by [flex]; the first is
/// set in [firstStyle], the rest in [style].
final class ReportRow extends ReportBlock {
  ReportRow(
    List<String> cells, {
    List<int>? flex,
    this.style = ReportTextStyle.body,
    this.firstStyle = ReportTextStyle.body,
    this.indent = 0,
    this.unprintable = const [],
  }) : cells = List.unmodifiable(cells),
       flex = List.unmodifiable(flex ?? [for (final _ in cells) 1]) {
    if (this.flex.length != this.cells.length) {
      throw ArgumentError('One flex for each cell');
    }
  }

  @override
  final List<String> cells;
  final List<int> flex;
  final ReportTextStyle style;
  final ReportTextStyle firstStyle;
  final double indent;

  @override
  final List<UnprintablePlace> unprintable;

  @override
  String toString() => 'ReportRow($cells)';
}

/// The index's line for [section]: its title, and its first page, which the
/// renderer fills in once the pages are known.
final class ReportIndexLine extends ReportBlock {
  const ReportIndexLine(
    this.section,
    this.title, {
    this.unprintable = const [],
  });

  final ReportSection section;
  final String title;

  @override
  final List<UnprintablePlace> unprintable;

  @override
  List<String> get cells => [title];
}

/// A photo of the appendix, at the report copy's size: the picture with
/// its [details] (date, coordinates, source) under it. Its caption is the
/// paragraph after it. Without a report copy, its frame holds
/// [missingCopyText].
final class ReportPhotoBlock extends ReportBlock {
  const ReportPhotoBlock(
    this.photoId,
    this.details, {
    this.missingCopyText = photoNotAddedText,
    this.inKey = false,
    this.unprintable = const [],
  });

  final String photoId;
  final String details;

  /// Under its place in the map's key: smaller, and [keyIndent] in.
  final bool inKey;

  @override
  final List<UnprintablePlace> unprintable;

  /// What the frame says when the photo's copy couldn't be made.
  final String missingCopyText;

  @override
  List<String> get cells => [details, missingCopyText];
}

/// A photo this phone doesn't hold (D12): a box with [photoNotOnPhoneText]
/// and its [details]. When it has a caption, the caption is the paragraph
/// after it and closes the box ([closed] false).
final class ReportMissingPhoto extends ReportBlock {
  const ReportMissingPhoto(
    this.photoId,
    this.details, {
    this.message = photoNotOnPhoneText,
    required this.closed,
    this.unprintable = const [],
  });

  final String photoId;
  final String message;
  final String details;

  @override
  final List<UnprintablePlace> unprintable;

  /// Whether the box ends here (the photo has no caption).
  final bool closed;

  @override
  List<String> get cells => [message, details];
}

/// A row of an entry's thumbnails, at most [thumbnailsPerRow].
final class ReportThumbnails extends ReportBlock {
  ReportThumbnails(Iterable<String> photoIds, {this.indent = 0})
    : photoIds = List.unmodifiable(photoIds);

  final List<String> photoIds;
  final double indent;

  @override
  List<String> get cells => const [];
}

/// A document that is an image, as a page: the picture, as large as the
/// page allows. Its name is the paragraph before it. Without a report copy,
/// its frame holds [missingCopyText].
final class ReportDocumentImage extends ReportBlock {
  const ReportDocumentImage(
    this.documentId, {
    this.missingCopyText = imageNotAddedText,
    this.unprintable = const [],
  });

  final String documentId;

  @override
  final List<UnprintablePlace> unprintable;

  /// What the frame says when the image's copy couldn't be made.
  final String missingCopyText;

  @override
  List<String> get cells => [missingCopyText];
}

/// An attached PDF's pages (S06-15): the renderer leaves [pageCount]
/// empty pages here, each a page of its own, and the build puts the PDF's
/// own pages, unchanged, in their place. The index and the footers count
/// them. Its name is in the documents list above.
final class ReportAttachedPages extends ReportBlock {
  const ReportAttachedPages(this.documentId, this.pageCount)
    : assert(pageCount > 0);

  final String documentId;
  final int pageCount;

  @override
  List<String> get cells => const [];

  @override
  String toString() => 'ReportAttachedPages($documentId, $pageCount)';
}

/// The map (S13-3): [page] as `layoutMapPage` placed it, with its north
/// arrow and scale bar over it.
final class ReportMapFigure extends ReportBlock {
  const ReportMapFigure(this.page);

  final MapPage page;

  @override
  List<String> get cells => [
    northLabel,
    page.scaleBar.label,
    for (final marker in page.markers) marker.number,
  ];

  @override
  String toString() => 'ReportMapFigure(${page.markers.length} places)';
}

/// The north arrow's letter.
const northLabel = 'N';

/// One line of the map's legend: a disc of [color] (ARGB), in a ring when
/// [ringed]; or with no color, the boundary's dashes.
///
/// With [shared], the marker of places that look different.
typedef ReportLegendItem = ({
  String label,
  int? color,
  bool ringed,
  bool shared,
});

/// The map's legend, its items side by side, as many to a line as fit.
final class ReportMapLegend extends ReportBlock {
  ReportMapLegend(Iterable<ReportLegendItem> items)
    : items = List.unmodifiable(items);

  final List<ReportLegendItem> items;

  @override
  List<String> get cells => [for (final item in items) item.label];

  @override
  String toString() => 'ReportMapLegend($cells)';
}

/// The next block starts a new page: always, or only when this page has
/// less than [unlessFree] points left, so a line isn't parted from what it
/// is about.
final class ReportPageBreak extends ReportBlock {
  const ReportPageBreak({this.unlessFree});

  final double? unlessFree;

  @override
  List<String> get cells => const [];
}

/// Space between blocks, in points.
final class ReportGap extends ReportBlock {
  const ReportGap(this.height);

  final double height;

  @override
  List<String> get cells => const [];
}

/// How many thumbnails a row holds.
const thumbnailsPerRow = 5;

/// How far an entry's notes and thumbnails are indented, in points.
const entryIndent = 12.0;

/// How far a place's work, notes and photos are indented under its row of
/// the map's key: under its name.
const keyIndent = 28.0;

// ------------------------------------------------------------- the sections

/// One section's blocks. Each section starts a page and is a bookmark.
final class ReportSectionLayout {
  ReportSectionLayout(this.section, Iterable<ReportBlock> blocks)
    : blocks = List.unmodifiable(blocks);

  final ReportSection section;
  final List<ReportBlock> blocks;

  /// Its title and bookmark.
  String get title => reportSectionTitle(section)!;
}

/// The evidence sections of a report, laid out (D52).
final class ReportLayout {
  ReportLayout({
    required this.year,
    required this.propertyName,
    required this.formPageCount,
    required this.signPage,
    required Iterable<ReportSection> index,
    required Iterable<ReportSectionLayout> sections,
  }) : index = List.unmodifiable(index),
       sections = List.unmodifiable(sections);

  final int year;

  /// The property's name as the pages print it (for the footer).
  final String propertyName;

  /// The form's pages: the package's first pages (O68).
  final int formPageCount;

  /// The page to sign ("Sign and date: page 9"), or null when the form has
  /// no certification date.
  final int? signPage;

  /// The package's sections, in order, each with its index line and
  /// bookmark: the form, then [sections]'.
  final List<ReportSection> index;

  /// The sections after the form, in design 6.7's order: the cover, then
  /// the summary, the work, the photos and the documents that the report
  /// has.
  final List<ReportSectionLayout> sections;

  /// Every block, section by section.
  Iterable<ReportBlock> get blocks => sections.expand((s) => s.blocks);

  /// The characters the sections print as "?", each with its place, in
  /// the package's order (S06-21): what the blocks keep.
  List<UnprintablePlace> get unprintable => [
    for (final block in blocks) ...block.unprintable,
  ];

  /// The attached PDFs' pages (S06-15), in the package's order.
  Iterable<ReportAttachedPages> get attachedPages =>
      blocks.whereType<ReportAttachedPages>();

  /// The footer of [page] of [pages] (S06-12 AC2).
  String footer(int page, int pages) =>
      appFooterText(propertyName, year, page, pages);
}

/// Lays out [report]'s evidence sections (S06-12 AC1), after the form's
/// [form] pages, printed by the app at [appVersion] with [fonts]: every
/// text goes through `printableText` for the face it is set in, so a
/// character the fonts lack prints as "?" (D53).
///
/// [attachedPdfs] holds the page counts read before the build (S06-15;
/// design 6.8, step 2), by document id: each PDF of the documents list
/// with a count above zero goes in as its pages, after the list and the
/// image documents' pages, in the list's order, and loses its "Sent
/// separately". A count for any other document is ignored.
///
/// [mapImagery] is the map page's imagery layer with the tiles this phone
/// has (S13-3); without it the map is on a plain ground.
///
/// Each block keeps what `printableText` replaced in it, with its place
/// ([ReportBlock.unprintable], [ReportLayout.unprintable]; S06-21).
ReportLayout layoutReport(
  YearReport report, {
  required FormPages form,
  required FormFonts fonts,
  required String appVersion,
  Map<String, int> attachedPdfs = const {},
  MapImagery? mapImagery,
}) => _ReportLayouter(
  report,
  fonts,
  formPageCount: form.pageCount,
  signPage: signPage(form, report.form),
  appVersion: appVersion,
  attachedPdfs: attachedPdfs,
  mapImagery: mapImagery,
).run();

/// The characters [report]'s evidence sections print as "?" in [fonts],
/// each with its place, in the package's order (S06-21; design 6.7,
/// "Characters"): what [layoutReport]'s blocks keep, worked out by the same
/// code over the same texts in the same faces, without the form's pages.
///
/// A place is the section's title, and for an entry's texts in "Work by
/// activity" its start date ("Work by activity, Feb 3, 2026"; a group's
/// heading takes its first entry's), for a photo the date of its details
/// line ("Photos, Feb 4, 2026"), and for a document the date added
/// ("Supporting documents, Mar 5, 2026"). The property's name counts once,
/// where the form prints it (Part I): the cover's and the footers' repeats
/// of it add no place while Part I prints the same name.
///
/// What it leaves out of [layoutReport]'s work is the app's own words that
/// depend on the form's pages and the PDFs' page counts (the form's page
/// count, the page to sign, "Sent separately"), which print no person's
/// text. It lays out no page.
List<UnprintablePlace> reportUnprintablePlaces(
  YearReport report, {
  required FormFonts fonts,
}) => _ReportLayouter(
  report,
  fonts,
  formPageCount: 0,
  signPage: null,
  appVersion: '',
  attachedPdfs: const {},
).run().unprintable;

final class _ReportLayouter {
  _ReportLayouter(
    this.report,
    this.fonts, {
    required this.formPageCount,
    required this.signPage,
    required this.appVersion,
    required Map<String, int> attachedPdfs,
    this.mapImagery,
  }) : _attached = {
         for (final document in attachablePdfs(report))
           if (attachedPdfs[document.id] case final pages? when pages > 0)
             document.id: pages,
       };

  final YearReport report;
  final FormFonts fonts;

  /// The form's pages: the package's first pages (O68).
  final int formPageCount;

  /// The page to sign, or null when the form has none.
  final int? signPage;
  final String appVersion;

  /// The map page's imagery (S13-3).
  final MapImagery? mapImagery;

  /// The attached PDFs whose pages go in, by document id.
  final Map<String, int> _attached;

  /// The place of the texts being laid out (S06-21): "Cover and contents",
  /// "Work by activity, Feb 3, 2026".
  var _where = '';

  /// What [_p] replaced since the last block took it ([_take]).
  final _pending = <UnprintablePlace>[];

  /// [text] as [style]'s face prints it. What it replaces is kept, at
  /// [_where], for the next block to take; unless [repeat] (the cover's
  /// repeats of the property's name while Part I prints it, S06-21 AC2).
  String _p(String text, ReportTextStyle style, {bool repeat = false}) {
    final printable = printableText(text, fonts[style.file]);
    if (!repeat) {
      for (final replaced in printable.replaced) {
        _pending.add((character: replaced.character, where: _where));
      }
    }
    return printable.text;
  }

  /// What [_p] replaced for the block being made, which keeps it.
  List<UnprintablePlace> _take() {
    if (_pending.isEmpty) return const [];
    final taken = List<UnprintablePlace>.unmodifiable(_pending);
    _pending.clear();
    return taken;
  }

  /// [section]'s title, then [date] when there is one: "Photos, Feb 4,
  /// 2026".
  String _placeOf(ReportSection section, [DateTime? date]) => [
    reportSectionTitle(section)!,
    if (date != null) formatDate(date),
  ].join(', ');

  /// Whether Part I prints the property's name as the cover has it: then
  /// the cover's and the footers' repeats of it add no place (S06-21 AC2).
  late final bool _partOnePrintsName = report.filledForm.fields.any(
    (field) =>
        field.field.fill?.known == FillRuleName.propertyName &&
        field.value == report.cover.propertyName,
  );

  late final Map<String, ReportWorkEntry> _entries = {
    for (final entry in report.workEntries) entry.entry.id: entry,
  };

  ReportLayout run() {
    final sections = <ReportSectionLayout>[
      for (final section in report.sections)
        if (_section(section) case final blocks?)
          ReportSectionLayout(section, blocks),
    ];
    // The footers repeat the cover's name in the cover's face, so they add
    // no place of their own.
    final propertyName = _p(
      report.cover.propertyName,
      ReportTextStyle.footer,
      repeat: true,
    );
    // After the footers' name too, so a place recorded there and never
    // taken is caught (S07-13 AC10; v0.6.0 observation 29).
    assert(_pending.isEmpty, 'Every replaced character is in a block');
    return ReportLayout(
      year: report.year,
      propertyName: propertyName,
      formPageCount: formPageCount,
      signPage: signPage,
      index: [
        for (final section in report.sections)
          if (reportSectionTitle(section) != null) section,
      ],
      sections: sections,
    );
  }

  List<ReportBlock>? _section(ReportSection section) {
    _where = reportSectionTitle(section) ?? '';
    return _blocksOf(section);
  }

  List<ReportBlock>? _blocksOf(ReportSection section) => switch (section) {
    ReportSection.cover => _cover(),
    ReportSection.summary => _summary(),
    ReportSection.work => _work(),
    ReportSection.photos => _photos(),
    ReportSection.documents => _documents(),
    ReportSection.census => _census(),
    ReportSection.nestBoxes => _nestBoxes(),
    ReportSection.map => _map(),
    ReportSection.form || ReportSection.expenses => null,
  };

  ReportHeading _heading(
    String text, [
    ReportTextStyle style = ReportTextStyle.subheading,
    bool repeat = false,
  ]) {
    final printed = _p(text, style, repeat: repeat);
    return ReportHeading(printed, style: style, unprintable: _take());
  }

  ReportParagraph _paragraph(
    String text, {
    ReportTextStyle style = ReportTextStyle.body,
    double indent = 0,
    bool closesBox = false,
  }) {
    final printed = _p(text, style);
    return ReportParagraph(
      printed,
      style: style,
      indent: indent,
      closesBox: closesBox,
      unprintable: _take(),
    );
  }

  /// [text]'s paragraphs: one for each line that isn't blank (a typed line
  /// break starts a paragraph).
  Iterable<ReportParagraph> _paragraphs(
    String? text, {
    ReportTextStyle style = ReportTextStyle.body,
    double indent = 0,
  }) sync* {
    if (text == null) return;
    for (final line in text.split(RegExp('\r\n|\r|\n'))) {
      if (line.trim().isEmpty) continue;
      yield _paragraph(line.trim(), style: style, indent: indent);
    }
  }

  /// A row of [cells], each printed in its face: the first in
  /// [firstStyle], the rest in [style].
  ReportRow _row(
    List<String> cells, {
    List<int>? flex,
    ReportTextStyle style = ReportTextStyle.body,
    ReportTextStyle firstStyle = ReportTextStyle.body,
    double indent = 0,
    bool repeat = false,
  }) {
    final printed = [
      for (final (i, cell) in cells.indexed)
        _p(cell, i == 0 ? firstStyle : style, repeat: repeat),
    ];
    return ReportRow(
      printed,
      flex: flex,
      style: style,
      firstStyle: firstStyle,
      indent: indent,
      unprintable: _take(),
    );
  }

  /// A fact of the cover: [label] beside the first of [values], each value
  /// on a row of its own. [repeat]: the values repeat the property's name.
  Iterable<ReportRow> _fact(
    String label,
    Iterable<String> values, {
    bool repeat = false,
  }) sync* {
    var first = true;
    for (final value in values) {
      yield _row(
        [first ? label : '', value],
        flex: const [1, 2],
        firstStyle: ReportTextStyle.strong,
        repeat: repeat,
      );
      first = false;
    }
  }

  // ------------------------------------------------------------ the cover

  List<ReportBlock> _cover() {
    final cover = report.cover;
    final definition = report.form;
    final versions = cover.versionsInEffect;
    final source = formSourceRow(definition);
    return [
      _heading(reportCoverTitle(cover.year), ReportTextStyle.title),
      _heading(
        cover.propertyName,
        ReportTextStyle.subtitle,
        _partOnePrintsName,
      ),
      const ReportGap(12),
      ..._fact(coverPropertyLabel, [
        cover.propertyName,
      ], repeat: _partOnePrintsName),
      ..._fact(coverMajorityCountyLabel, [?cover.majorityCounty]),
      ..._fact(coverAdditionalCountiesLabel, cover.additionalCounties),
      ..._fact(coverAccountsLabel, [
        for (final account in cover.accounts)
          accountsText([account], withCounties: true),
      ]),
      if (cover.totalAcres case final acres?)
        ..._fact(coverTotalAcresLabel, [formatNumber(acres)]),
      ..._fact(
        versions.length > 1 ? coverPlanVersionsLabel : coverPlanVersionLabel,
        versions.isEmpty
            ? const [noPlanInEffectText]
            : [for (final v in versions) versionLabel(v.versionNumber)],
      ),
      ..._fact(coverYearLabel, ['${cover.year}']),
      ..._fact(coverOwnersLabel, cover.owners),
      ..._fact(coverBuiltLabel, [formatDate(cover.builtOn)]),
      const ReportGap(12),
      for (final sentence in disclaimerParagraphs()) _paragraph(sentence),
      _paragraph(
        formStatementText(
          formPages: formPageCount,
          formNumber: definition.number,
          formRevision: definition.revision,
          appVersion: appVersion,
        ),
      ),
      for (final credit in source.credits)
        _paragraph(credit, style: ReportTextStyle.detail),
      const ReportGap(12),
      _heading(contentsTitle),
      for (final section in report.sections)
        if (reportSectionTitle(section) case final title?)
          _indexLine(section, title),
      if (signPage case final page?) ...[
        const ReportGap(6),
        _heading(signPageText(page), ReportTextStyle.strong),
      ],
    ];
  }

  ReportIndexLine _indexLine(ReportSection section, String title) {
    final printed = _p(title, ReportTextStyle.body);
    return ReportIndexLine(section, printed, unprintable: _take());
  }

  // ---------------------------------------------------------- the summary

  List<ReportBlock> _summary() {
    final summary = report.summary!;
    final result = summary.threeOfSeven;
    return [
      _heading(
        reportSectionTitle(ReportSection.summary)!,
        ReportTextStyle.heading,
      ),
      if (result != null) ...[
        _heading(activitiesMetTitle(result.year)),
        _heading(
          activitiesMetCount(result.metCount),
          ReportTextStyle.groupHeading,
        ),
        _paragraph(result.statusLine),
        for (final activity in Activity.values)
          _row([activity.label, result.states[activity]!.label]),
      ],
      for (final group in summary.practiceGroups) ...[
        const ReportGap(6),
        _heading(group.activity.label),
        for (final progress in group.items) ...[
          _paragraph(
            progress.practice.description,
            style: ReportTextStyle.strong,
          ),
          _row([
            progress.status.label,
            progress.progressLabel ?? progress.entryCountLabel,
          ], indent: entryIndent),
        ],
      ],
      if (summary.retired.isNotEmpty) ...[
        const ReportGap(6),
        _heading(retiredPracticesTitle),
        _paragraph(retiredPracticesText),
        for (final group in summary.retired) ...[
          _paragraph(group.practice.description, style: ReportTextStyle.strong),
          _row([
            group.retired.subtitle,
            retiredProgressLabel(group.retired, report.year, group.entries),
          ], indent: entryIndent),
        ],
      ],
    ];
  }

  // ------------------------------------------------------------- the work

  List<ReportBlock> _work() {
    final blocks = <ReportBlock>[
      _heading(
        reportSectionTitle(ReportSection.work)!,
        ReportTextStyle.heading,
      ),
    ];
    ExportPlanStatus? status;
    for (final group in report.work) {
      // A group's headings are at its first entry's date.
      _where = _placeOf(
        ReportSection.work,
        group.entries.firstOrNull?.exported.startDate,
      );
      if (group.status != status) {
        status = group.status;
        blocks
          ..add(const ReportGap(6))
          ..add(_heading(workStatusTitle(status)));
      }
      blocks.add(const ReportGap(4));
      if (group.practice case final practice?) {
        blocks
          ..add(
            _paragraph(
              practice.description,
              style: ReportTextStyle.groupHeading,
            ),
          )
          // In the face the row prints it in (body), as every text is.
          ..add(_row([group.activity.label]));
      } else {
        blocks.add(
          _heading(group.activity.label, ReportTextStyle.groupHeading),
        );
      }
      for (final entry in group.entries) {
        _where = _placeOf(ReportSection.work, entry.exported.startDate);
        blocks
          ..add(const ReportGap(3))
          ..add(_paragraph(entryLineText(entry), style: ReportTextStyle.strong))
          // What was said about the job (S11-3), then the notes.
          ..addAll(_paragraphs(entry.exported.details, indent: entryIndent))
          ..addAll(_paragraphs(entry.entry.notes, indent: entryIndent));
        final photos = entry.photos;
        for (var i = 0; i < photos.length; i += thumbnailsPerRow) {
          blocks.add(
            ReportThumbnails([
              for (final photo in photos.skip(i).take(thumbnailsPerRow))
                photo.id,
            ], indent: entryIndent),
          );
        }
      }
    }
    return blocks;
  }

  // -------------------------------------------------------------- the map

  /// The whole property on one page (S13-3; D93), then the key to its
  /// places, then the close-ups, each on a page of its own (S13-4).
  List<ReportBlock> _map() {
    final map = report.map!;
    final icons = symbolCredits({
      for (final place in map.drawn) map.pictureOf(place),
    });
    return [
      _heading(
        mapPageTitle(report.cover.propertyName, map.year),
        ReportTextStyle.heading,
        _partOnePrintsName,
      ),
      ..._figure(map, map.view),
      // The pictures' licenses ask for their authors' names wherever they
      // are printed (S04-6 AC9). Here, they never have a page to themselves.
      for (final credit in icons)
        _paragraph(credit.text, style: ReportTextStyle.detail),
      if (report.boundary.isUnreadable)
        _paragraph(mapBoundaryUnreadableText, style: ReportTextStyle.detail),
      ReportMapLegend(_legendOf(map)),
      const ReportGap(8),
      ..._key(map),
      for (final closeUp in map.closeUps) ...[
        const ReportPageBreak(),
        _heading(closeUpTitle(closeUp)),
        ..._figure(map, closeUp.view),
        ..._inThrees(closeUpPlaceNames(closeUp)),
      ],
    ];
  }

  /// [texts] in rows of three.
  List<ReportBlock> _inThrees(List<String> texts) => [
    for (var i = 0; i < texts.length; i += 3)
      _row(
        [for (var j = i; j < i + 3; j++) texts.elementAtOrNull(j) ?? ''],
        flex: const [1, 1, 1],
      ),
  ];

  /// One of the maps, with its credit or the line for a plain ground.
  List<ReportBlock> _figure(ReportMap map, MapView view) {
    final page = layoutMapPage(map, view: view, imagery: mapImagery);
    return [
      ReportMapFigure(page),
      const ReportGap(4),
      _paragraph(switch (page.credit) {
        final credit? => imageryCreditText(credit),
        null => noImageryText,
      }, style: ReportTextStyle.detail),
    ];
  }

  /// The key (S13-4): each place by number with its size, what it is used
  /// for (S15-11), its work in the year, its notes and its photos. Places that share a marker on the map
  /// follow a line that says so.
  List<ReportBlock> _key(ReportMap map) {
    final blocks = <ReportBlock>[];
    var isCut = false;
    void add(ReportMapPlace place) {
      final id = place.feature.id;
      final entries = report.workByPlace[id] ?? const <ReportWorkEntry>[];
      final work = keyWork(
        entries,
        details: report.workDetails,
        answers: report.entryDetails,
      );
      isCut = isCut || (work?.isCut ?? false);
      final uses = keyUsesText(
        report.placeUses[id] ?? const [],
        worked: {for (final entry in entries) ?entry.practice?.practiceKey},
      );
      final words = [
        ?uses,
        work?.text ?? noWorkLoggedText(map.year, follows: uses != null),
      ].join(lineSeparator);
      final long = words.characters.length > keyCellMaxLength;
      blocks.add(
        _row(
          [
            place.number == null ? '' : '${place.number}',
            place.feature.name,
            if (place.number == null)
              '${place.feature.type.label}$lineSeparator$unreadableShapeLabel'
            else
              place.feature.type.label,
            [?keySizeText(place.feature), if (!long) words].join(lineSeparator),
          ],
          flex: const [10, 38, 42, 90],
          firstStyle: ReportTextStyle.strong,
        ),
      );
      if (long) blocks.add(_paragraph(words, indent: keyIndent));
      blocks.addAll(_paragraphs(place.feature.notes, indent: keyIndent));
      for (final photo in report.placePhotos[id] ?? const <ReportPhoto>[]) {
        blocks
          ..add(const ReportGap(4))
          ..addAll(_photo(photo, ReportSection.map, inKey: true));
      }
    }

    for (final marker in map.view.markers) {
      if (marker.isShared) {
        blocks
          ..add(const ReportPageBreak(unlessFree: 60))
          ..add(const ReportGap(4))
          ..add(
            _paragraph(
              keySharedText(marker, map.closeUpOf(marker)),
              style: ReportTextStyle.detail,
            ),
          );
      }
      marker.places.forEach(add);
      if (marker.isShared) blocks.add(const ReportGap(4));
    }
    map.places.where((place) => place.number == null).forEach(add);
    if (isCut) {
      blocks
        ..add(const ReportGap(4))
        ..add(_paragraph(keyMoreWorkText, style: ReportTextStyle.detail));
    }
    return blocks;
  }

  /// What the map's marks mean: a ring for work logged, gray for none, the
  /// colors of the worked places' activities, and the boundary.
  List<ReportLegendItem> _legendOf(ReportMap map) {
    final worked = <MapFeatureInfo>[
      for (final place in map.drawn)
        if (place.worked) place.feature,
    ];
    final legend = MapLegend.of(worked, hasBoundary: map.boundary != null);
    return [
      if (worked.isNotEmpty)
        _legendItem(workLoggedText(map.year), boundaryColor),
      if (map.drawn.length > worked.length)
        _legendItem(noWorkLoggedText(map.year), noActivityColor, ringed: false),
      for (final activity in legend.activities)
        _legendItem(activity.label, activityColor(activity)),
      if (legend.noActivity) _legendItem(noActivityLabel, noActivityColor),
      if (legend.boundary) _legendItem(boundaryLegendText, null, ringed: false),
      if (map.view.markers.any((marker) => !map.looksAlike(marker)))
        _legendItem(
          sharedMarkerText,
          boundaryColor,
          ringed: false,
          shared: true,
        ),
    ];
  }

  ReportLegendItem _legendItem(
    String label,
    int? color, {
    bool ringed = true,
    bool shared = false,
  }) => (label: label, color: color, ringed: ringed, shared: shared);

  // ----------------------------------------------------------- the photos

  List<ReportBlock> _photos() {
    final blocks = <ReportBlock>[
      _heading(
        reportSectionTitle(ReportSection.photos)!,
        ReportTextStyle.heading,
      ),
    ];
    for (final photo in report.appendixPhotos) {
      blocks
        ..add(const ReportGap(8))
        ..addAll(_photo(photo, ReportSection.photos));
    }
    return blocks;
  }

  /// [photo] with its details and caption, or its box when this phone
  /// doesn't hold it; smaller and indented [inKey], under its place.
  List<ReportBlock> _photo(
    ReportPhoto photo,
    ReportSection section, {
    bool inKey = false,
  }) {
    final date = _photoDate(photo);
    final before = _where;
    _where = _placeOf(section, date);
    final details = _p(_photoDetails(photo, date), ReportTextStyle.detail);
    final caption = photo.caption?.trim() ?? '';
    final blocks = <ReportBlock>[];
    if (photo.isMissing) {
      final message = _p(photoNotOnPhoneText, ReportTextStyle.body);
      blocks.add(
        ReportMissingPhoto(
          photo.id,
          details,
          message: message,
          closed: caption.isEmpty,
          unprintable: _take(),
        ),
      );
      if (caption.isNotEmpty) {
        blocks.add(_paragraph(caption, closesBox: true));
      }
    } else {
      final missingCopy = _p(photoNotAddedText, ReportTextStyle.body);
      blocks
        ..add(
          ReportPhotoBlock(
            photo.id,
            details,
            missingCopyText: missingCopy,
            inKey: inKey,
            unprintable: _take(),
          ),
        )
        ..addAll(_paragraphs(caption, indent: inKey ? keyIndent : 0));
    }
    _where = before;
    return blocks;
  }

  /// The date of [photo]'s details line, or null when it has none.
  DateTime? _photoDate(ReportPhoto photo) => photoDate(
    takenOn: photo.takenOn,
    entryDate: _entries[photo.entryId]?.entry.info.startDate,
    addedOn: photo.addedOn,
  );

  /// "Mar 14, 2026 · 30.75102, -98.67541 · Taken in the app": what of these
  /// the photo has, [date] its date.
  String _photoDetails(ReportPhoto photo, DateTime? date) {
    return [
      if (date != null) formatDate(date),
      if (photo.location case final location?) formatCoordinates(location),
      if (photo.origin case final origin?) photoSourceText(origin),
    ].join(lineSeparator);
  }

  // ----------------------------------------------------------- the census

  /// The census section (S07-13 AC3; design 6.7): its five parts in order,
  /// a part with nothing behind it left out. Typed text (names, observers,
  /// weather notes, notes) is in paragraphs; a table cell holds a date, a
  /// number or a value of [maxTableValueLength] characters or fewer (D53).
  List<ReportBlock> _census() {
    final census = report.census!;
    _censusAt();
    return [
      _heading(CensusReportTexts.title, ReportTextStyle.heading),
      if (census.runs.isNotEmpty) ..._spotlight(census),
      if (census.observations.isNotEmpty) ..._observations(census),
      if (census.otherSurveys.isNotEmpty) ..._otherSurveys(census),
      if (census.harvests.isNotEmpty) ..._harvests(census),
      if (census.advice.isNotEmpty) ..._censusAdvice(census),
    ];
  }

  /// The place of the census' texts: "Census", or "Census, Aug 12, 2026"
  /// for a record's.
  void _censusAt([DateTime? date]) =>
      _where = _placeOf(ReportSection.census, date);

  /// A part's heading.
  List<ReportBlock> _part(String title) {
    _censusAt();
    return [const ReportGap(6), _heading(title)];
  }

  /// A table (D53): [headers] in bold, then each row of [rows] at its
  /// date's place; a cell over [maxTableValueLength] characters (only a
  /// stored word this build doesn't know can be) is left empty and printed
  /// after its row as a paragraph with its header. In [section].
  List<ReportBlock> _table(
    List<String> headers,
    List<({DateTime? date, List<String> cells})> rows,
    List<int> flex, {
    ReportSection section = ReportSection.census,
  }) {
    _where = _placeOf(section);
    final blocks = <ReportBlock>[
      _row(
        headers,
        flex: flex,
        style: ReportTextStyle.strong,
        firstStyle: ReportTextStyle.strong,
      ),
    ];
    for (final row in rows) {
      _where = _placeOf(section, row.date);
      final long = [
        for (final (i, cell) in row.cells.indexed)
          if (cell.characters.length > maxTableValueLength) i,
      ];
      blocks.add(
        _row([
          for (final (i, cell) in row.cells.indexed)
            long.contains(i) ? '' : cell,
        ], flex: flex),
      );
      for (final i in long) {
        blocks.add(
          _paragraph('${headers[i]}: ${row.cells[i]}', indent: entryIndent),
        );
      }
    }
    return blocks;
  }

  /// [advice] as the section prints it: its text, then its source.
  List<ReportBlock> _adviceBlocks(Advice advice, CensusSection census) => [
    _paragraph(adviceText(advice), indent: entryIndent),
    if (adviceSourceText(advice, census.references) case final source?)
      _paragraph(source, style: ReportTextStyle.detail, indent: entryIndent),
  ];

  /// A detail line under a record: "Observers: Ana".
  ReportParagraph _detail(String label, String value) =>
      _paragraph('$label: $value', indent: entryIndent);

  /// The spotlight counts (design 6.7, part 1): each route's line and
  /// where its acres come from; for each deer species a table of runs with
  /// the season's row and last year's, then the season's figures and
  /// TPWD's note beside them; then each run's line and details.
  List<ReportBlock> _spotlight(CensusSection census) {
    final blocks = _part(CensusReportTexts.spotlight);
    for (final route in census.routes) {
      _censusAt();
      blocks.add(
        _paragraph(
          routeChoiceText(route.name, route.acres),
          style: ReportTextStyle.strong,
        ),
      );
      if (acresSourceLine(route.acres) case final source?) {
        blocks.add(
          _paragraph(
            source,
            style: ReportTextStyle.detail,
            indent: entryIndent,
          ),
        );
      }
    }
    final year = census.year;
    for (final figures in census.deer) {
      final species = figures.species;
      final key = species.key;
      final columns = censusClassColumns(species);
      List<String> sums(Iterable<CensusRun> runs, int total) => [
        for (final column in columns)
          '${runs.fold(0, (n, run) => n + run.record.survey.totals.count(key, column.key))}',
        '$total',
      ];
      final season = figures.season.spotlight;
      final lastYear = figures.lastYear;
      _censusAt();
      blocks
        ..add(const ReportGap(4))
        ..add(_heading(species.name, ReportTextStyle.groupHeading))
        ..addAll(
          _table(
            [
              CensusReportTexts.date,
              CensusReportTexts.time,
              for (final column in columns) capitalizedFirst(column.plural),
              CensusReportTexts.total,
              CensusReportTexts.acresPerDeer,
            ],
            [
              for (final (i, run) in census.runs.indexed)
                (
                  date: run.record.date,
                  cells: [
                    formatDate(run.record.date),
                    runTimeText(
                      run.record.row.startMinute,
                      run.record.row.endMinute,
                    ),
                    ...sums([run], figures.runs[i].deer),
                    acresPerDeerValue(figures.runs[i]),
                  ],
                ),
              (
                date: null,
                cells: [
                  CensusReportTexts.season,
                  '',
                  ...sums(census.runs, season.deer),
                  acresPerDeerValue(season),
                ],
              ),
              if (lastYear != null)
                (
                  date: null,
                  cells: [
                    CensusReportTexts.seasonOf(year - 1),
                    '',
                    ...sums(census.lastYearRuns, lastYear.deer),
                    acresPerDeerValue(lastYear),
                  ],
                ),
            ],
            [3, 4, for (final _ in columns) 2, 2, 4],
          ),
        );
      _censusAt();
      blocks
        ..add(const ReportGap(3))
        ..add(
          _paragraph(
            seasonHeading(census.season),
            style: ReportTextStyle.strong,
          ),
        )
        ..add(_paragraph(acresPerDeerLine(season), indent: entryIndent))
        ..add(
          _paragraph(
            bucksToDoesLine(season.ratios, species),
            indent: entryIndent,
          ),
        )
        ..add(_paragraph(fawnsPerDoeLine(season.ratios), indent: entryIndent));
      if (lastYear != null) {
        blocks.add(
          _paragraph(
            lastYearLine(year - 1, census.season.lastYearRuns, lastYear),
            indent: entryIndent,
          ),
        );
      }
      // TPWD's note beside every acres per deer figure (design 6.6).
      final anyFigure = [
        ...figures.runs,
        season,
        ?lastYear,
      ].any((f) => f.acresPerDeer.isPresent);
      if (anyFigure) blocks.addAll(_adviceBlocks(smallAcreagesNote, census));
    }
    final shown = {for (final figures in census.deer) figures.speciesKey};
    for (final run in census.runs) {
      final record = run.record;
      final row = record.row;
      _censusAt(record.date);
      blocks
        ..add(const ReportGap(3))
        ..add(_paragraph(runLineText(run), style: ReportTextStyle.strong));
      if (record.observers case final observers?
          when observers.trim().isNotEmpty) {
        blocks.add(_detail(CensusReportTexts.observers, observers.trim()));
      }
      if (countWeatherLine(
            temperatureF: row.temperatureF,
            windMph: row.windMph,
            windDirection: row.windDirection,
            cloudCoverPct: row.cloudCoverPct,
          )
          case final weather?) {
        blocks.add(_detail(CensusReportTexts.weather, weather));
      }
      blocks.addAll(_weatherNotes(row.weatherNotes));
      if (otherSpeciesText(record.survey.totals, shown, census.speciesOf)
          case final others?) {
        blocks.add(_paragraph(others, indent: entryIndent));
      }
      blocks.addAll(_paragraphs(record.notes, indent: entryIndent));
    }
    return blocks;
  }

  /// "Weather notes: …", each typed line a paragraph of its own.
  List<ReportBlock> _weatherNotes(String? notes) {
    final lines = [
      for (final line in (notes ?? '').split(RegExp('\r\n|\r|\n')))
        if (line.trim().isNotEmpty) line.trim(),
    ];
    return [
      for (final (i, line) in lines.indexed)
        i == 0
            ? _detail(CensusReportTexts.weatherNotes, line)
            : _paragraph(line, indent: entryIndent),
    ];
  }

  /// The incidental observations (design 6.7, part 2): a table for each
  /// set of class labels the observed species use (Date, Observed from,
  /// Species, the class labels, Total), then each observation's details,
  /// then the ratios with daylight observations.
  List<ReportBlock> _observations(CensusSection census) {
    final blocks = _part(CensusReportTexts.observations);
    final tables = <String, List<({DateTime? date, List<String> cells})>>{};
    final columnsOf = <String, List<ClassLabel>>{};
    for (final record in census.observations) {
      final totals = record.survey.totals;
      final keys =
          [
            for (final key in totals.speciesKeys)
              if (totals.speciesTotal(key) > 0) key,
          ]..sort(
            (a, b) => totals.speciesTotal(b).compareTo(totals.speciesTotal(a)),
          );
      for (final key in keys) {
        final species = census.speciesOf(key);
        final columns = censusClassColumns(species);
        final set = columns.isEmpty ? '' : species.labels!.key;
        columnsOf.putIfAbsent(set, () => columns);
        tables.putIfAbsent(set, () => []).add((
          date: record.date,
          cells: [
            formatDate(record.date),
            switch (record.row.observedFrom) {
              final word? when word.trim().isNotEmpty => observedFromLabel(
                word,
              ),
              _ => '',
            },
            species.name,
            for (final column in columns) '${totals.count(key, column.key)}',
            '${totals.speciesTotal(key)}',
          ],
        ));
      }
    }
    for (final MapEntry(key: set, value: rows) in tables.entries) {
      final columns = columnsOf[set]!;
      blocks
        ..add(const ReportGap(4))
        ..addAll(
          _table(
            [
              CensusReportTexts.date,
              CensusReportTexts.observedFrom,
              CensusReportTexts.species,
              for (final column in columns) column.label,
              CensusReportTexts.total,
            ],
            rows,
            [3, 3, 3, for (final _ in columns) 2, 2],
          ),
        );
    }
    for (final record in census.observations) {
      final observers = record.observers?.trim() ?? '';
      final notes = record.notes?.trim() ?? '';
      final nothing = record.survey.totals.total == 0;
      if (observers.isEmpty && notes.isEmpty && !nothing) continue;
      _censusAt(record.date);
      blocks
        ..add(const ReportGap(3))
        ..add(
          _paragraph(
            [
              formatDate(record.date),
              ?observedFromLine(record.row.observedFrom),
            ].join(lineSeparator),
            style: ReportTextStyle.strong,
          ),
        );
      if (nothing) {
        blocks.add(_paragraph(nothingCountedText, indent: entryIndent));
      }
      if (observers.isNotEmpty) {
        blocks.add(_detail(CensusReportTexts.observers, observers));
      }
      blocks.addAll(_paragraphs(record.notes, indent: entryIndent));
    }
    for (final species in census.daylightSpecies) {
      final ratios = census.seasonOf(species.key).withDaylight;
      if (ratios == null) continue;
      _censusAt();
      blocks
        ..add(const ReportGap(3))
        ..add(_heading(species.name, ReportTextStyle.groupHeading))
        ..add(_paragraph(daylightLine(ratios, species)));
    }
    return blocks;
  }

  /// The other surveys (design 6.7, part 3): each its date and name, then
  /// its counts as on the Entry screen, its observers, weather and notes.
  List<ReportBlock> _otherSurveys(CensusSection census) {
    final blocks = _part(CensusReportTexts.otherSurveys);
    for (final record in census.otherSurveys) {
      final row = record.row;
      _censusAt(record.date);
      final name = row.methodName?.trim() ?? '';
      blocks
        ..add(const ReportGap(3))
        ..add(
          _paragraph(
            [
              formatDate(record.date),
              name.isEmpty ? censusKindLabel(CensusKind.otherSurvey) : name,
            ].join(lineSeparator),
            style: ReportTextStyle.strong,
          ),
        );
      final lines = surveyCountLines(
        record.survey.totals,
        census.catalog,
        custom: census.custom,
      );
      for (final line in lines.isEmpty ? [nothingCountedText] : lines) {
        blocks.add(_paragraph(line, indent: entryIndent));
      }
      if (record.observers case final observers?
          when observers.trim().isNotEmpty) {
        blocks.add(_detail(CensusReportTexts.observers, observers.trim()));
      }
      if (countWeatherLine(
            temperatureF: row.temperatureF,
            windMph: row.windMph,
            windDirection: row.windDirection,
            cloudCoverPct: row.cloudCoverPct,
          )
          case final weather?) {
        blocks.add(_detail(CensusReportTexts.weather, weather));
      }
      blocks
        ..addAll(_weatherNotes(row.weatherNotes))
        ..addAll(_paragraphs(record.notes, indent: entryIndent));
    }
    return blocks;
  }

  /// The harvest records (design 6.7, part 4): a table, the totals by
  /// species and sex, then for each record what its row doesn't hold
  /// (S07-28) and its notes, under its date and species.
  List<ReportBlock> _harvests(CensusSection census) {
    final blocks = _part(CensusReportTexts.harvests)
      ..addAll(
        _table(
          CensusReportTexts.harvestHeaders,
          [
            for (final record in census.harvests)
              (date: record.date, cells: harvestRowCells(record)),
          ],
          const [3, 3, 2, 2, 2, 3, 3, 2, 3],
        ),
      );
    _censusAt();
    blocks
      ..add(const ReportGap(3))
      ..add(_paragraph(harvestTotalsText(census.harvestTotals)));
    for (final record in census.harvests) {
      final notes = record.entry.notes?.trim() ?? '';
      // What the row doesn't hold, then the notes (S07-28).
      final others = harvestOtherMeasuresText(record);
      if (notes.isEmpty && others == null) continue;
      _censusAt(record.date);
      blocks
        ..add(const ReportGap(3))
        ..add(
          _paragraph(
            [formatDate(record.date), record.species.name].join(lineSeparator),
            style: ReportTextStyle.strong,
          ),
        );
      if (others != null) {
        blocks.add(_paragraph(others, indent: entryIndent));
      }
      blocks.addAll(_paragraphs(record.entry.notes, indent: entryIndent));
    }
    return blocks;
  }

  /// The advice that applies to the year (design 6.7, part 5), each with
  /// its source.
  List<ReportBlock> _censusAdvice(CensusSection census) {
    final blocks = _part(CensusReportTexts.advice);
    for (final advice in census.advice) {
      _censusAt();
      blocks
        ..add(const ReportGap(2))
        ..addAll(_adviceBlocks(advice, census));
    }
    return blocks;
  }

  // ------------------------------------------------------- the nest boxes

  /// The nest box section (S17-8; nest box design 5.7): the season's figures
  /// and what each species did, a row for each box, then the rounds by date.
  List<ReportBlock> _nestBoxes() {
    final section = report.nestBoxes!;
    final season = section.season;
    final species = section.speciesList;
    const at = ReportSection.nestBoxes;
    final blocks = <ReportBlock>[
      _heading(NestBoxReportTexts.title, ReportTextStyle.heading),
      for (final figure in nestBoxSeasonFigures(season))
        _row([figure.label, figure.value], flex: const [2, 1]),
      if (season.bySpecies.isNotEmpty) ...[
        const ReportGap(6),
        ..._table(
          NestBoxReportTexts.speciesHeaders,
          [
            for (final row in season.bySpecies)
              (date: null, cells: nestBoxSpeciesCells(row, species)),
          ],
          const [5, 2, 2, 2, 2, 3, 2],
          section: at,
        ),
      ],
      if (season.boxes.isNotEmpty) ...[
        const ReportGap(6),
        _heading(NestBoxReportTexts.boxes),
        ..._table(
          NestBoxReportTexts.boxHeaders,
          [
            for (final box in season.boxes)
              (date: null, cells: nestBoxCells(box, species)),
          ],
          const [4, 4, 3, 4, 2, 2, 2, 3, 2],
          section: at,
        ),
        const ReportGap(3),
        _paragraph(NestBoxReportTexts.estimate, style: ReportTextStyle.detail),
      ],
      const ReportGap(6),
      _heading(NestBoxReportTexts.rounds),
    ];
    for (final round in section.rounds) {
      _where = _placeOf(at, round.date);
      final observers = round.entry.performedBy?.trim() ?? '';
      blocks
        ..add(const ReportGap(3))
        ..add(
          _paragraph(
            [
              formatDate(round.date),
              nestBoxRoundLine([
                for (final check in round.checks) check.check,
              ], species),
            ].join(lineSeparator),
            style: ReportTextStyle.strong,
          ),
        );
      if (observers.isNotEmpty) {
        blocks.add(_detail(NestBoxReportTexts.observers, observers));
      }
      for (final line in nestBoxRoundLines(round, species)) {
        blocks
          ..add(_paragraph(line.text, indent: entryIndent))
          ..addAll(_paragraphs(line.notes, indent: 2 * entryIndent));
      }
      blocks.addAll(_paragraphs(round.entry.notes, indent: entryIndent));
    }
    return blocks;
  }

  // -------------------------------------------------------- the documents

  List<ReportBlock> _documents() {
    final blocks = <ReportBlock>[
      _heading(
        reportSectionTitle(ReportSection.documents)!,
        ReportTextStyle.heading,
      ),
    ];
    for (final item in report.documents) {
      final document = item.document;
      _where = _placeOf(ReportSection.documents, document.addedOn);
      blocks
        ..add(const ReportGap(4))
        ..add(_paragraph(document.fileName, style: ReportTextStyle.strong))
        ..add(
          _paragraph(
            [
              documentKindLabel(document.kind),
              formatDate(document.addedOn),
              if (item.mark == ReportDocumentMark.sentSeparately &&
                  !_attached.containsKey(document.id))
                sentSeparatelyText,
              if (item.mark == ReportDocumentMark.missing)
                documentNotOnPhoneText,
            ].join(lineSeparator),
            style: ReportTextStyle.detail,
            indent: entryIndent,
          ),
        );
      if (_entries[document.entryId] case final entry?) {
        blocks.add(
          _paragraph(
            entryReferenceText(entry),
            style: ReportTextStyle.detail,
            indent: entryIndent,
          ),
        );
      }
    }
    for (final item in report.documents) {
      if (item.mark != ReportDocumentMark.page) continue;
      _where = _placeOf(ReportSection.documents, item.document.addedOn);
      final name = _paragraph(
        item.document.fileName,
        style: ReportTextStyle.strong,
      );
      final missingCopy = _p(imageNotAddedText, ReportTextStyle.body);
      blocks
        ..add(const ReportPageBreak())
        ..add(name)
        ..add(
          ReportDocumentImage(
            item.document.id,
            missingCopyText: missingCopy,
            unprintable: _take(),
          ),
        );
    }
    for (final item in report.documents) {
      if (_attached[item.document.id] case final pages?) {
        blocks.add(ReportAttachedPages(item.document.id, pages));
      }
    }
    return blocks;
  }
}

/// An entry's line in "Work by activity" (S06-12 AC4): its dates, practice,
/// amount, who did it and the hours (S12-4), map features, then "Logged on
/// site" when the model calls it on site, and "Entered late". Never "No" for
/// either. Its cost isn't printed. A paragraph (D53): it can be long.
String entryLineText(ReportWorkEntry entry) {
  final exported = entry.exported;
  return [
    formatDateRange(exported.startDate, exported.endDate),
    if (exported.practice case final practice? when practice.trim().isNotEmpty)
      practice.trim(),
    // What is counted, never "1 each" (S08-9): the census record's word
    // ("1 count"), else the practice's ("12 boxes"), else "done".
    if (exported.amount case final amount?)
      formatAmount(
        amount,
        exported.unit,
        unitWord: entry.censusKind == null
            ? null
            : censusUnitWord(exported.unit, entry.censusKind, amount),
        countWord: entry.practice?.countWord,
      ),
    if (exported.performedBy case final who? when who.trim().isNotEmpty)
      doneByText(who.trim(), entry.censusKind),
    if (exported.hours case final hours?) formatHours(hours),
    if (entry.featureNames.isNotEmpty) entry.featureNames.join(', '),
    if (entry.isLoggedOnSite) loggedOnSiteText,
    if (entry.isLate) enteredLateText,
    if (entry.seeCensus) CensusReportTexts.seeCensus,
    if (entry.seeNestBoxes) NestBoxReportTexts.seeNestBoxes,
  ].join(lineSeparator);
}

/// Who did the work, on its line: "Done by Pat Smith"; a census record's in
/// its form's word, "Observers: Pat Smith" or "Hunter: Pat Smith".
String doneByText(String who, CensusKind? kind) =>
    kind == null ? 'Done by $who' : '${censusPerformedByLabel(kind)}: $who';

/// The entry a document belongs to, as the documents' list names it: its
/// dates and practice.
String entryReferenceText(ReportWorkEntry entry) {
  final exported = entry.exported;
  return [
    formatDateRange(exported.startDate, exported.endDate),
    if (exported.practice case final practice? when practice.trim().isNotEmpty)
      practice.trim(),
  ].join(lineSeparator);
}

/// The longest a cell may be, in characters as the user sees them (D53).
const maxCellLength = 200;

/// The longest value a census table's cell holds (D53 as design 6.7 has
/// it): every value the app validates there is a date, a number or 100
/// characters or fewer; a longer stored value is printed after its row.
const maxTableValueLength = 100;

/// The cells of [blocks] longer than [maxCellLength] characters.
List<String> overlongCells(Iterable<ReportBlock> blocks) => [
  for (final block in blocks)
    for (final cell in block.cells)
      if (cell.characters.length > maxCellLength) cell,
];
