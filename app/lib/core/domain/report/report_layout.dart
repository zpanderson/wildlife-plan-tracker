/// The evidence sections, laid out as a flat list of blocks (S06-12 AC1;
/// D52, D53; reports design 6.7): the cover and index, the summary, "Work
/// by activity", the photos and the supporting documents, in design 6.7's
/// order, after the form's pages (`layoutForm`).
///
/// Pure: [layoutReport] reads the year's report (S06-5), the form's pages
/// (for the form's page count and the page to sign) and the bundled fonts'
/// metrics (which characters print), and nothing else. The renderer in
/// `core/report/pdf/` draws each block as it is; it adds only what needs
/// the finished pages (a section's first page in the index, the footer's
/// "Page 12 of 38") and the photos' pictures.
///
/// **The layout rule (D53).** Text a person can make long (notes, captions,
/// descriptions, file names, lists of map features) is a [ReportParagraph]:
/// a block of its own, one per paragraph, which the renderer puts straight
/// into the page list, so it can cross a page. Every other block holds only
/// values of 200 characters or fewer in its [ReportBlock.cells] (a row, a
/// column or a cell), which a test walks on a worst-case report.
library;

import 'package:characters/characters.dart';

import '../about_texts.dart';
import '../activity.dart';
import '../attachments.dart';
import '../entry_detail.dart';
import '../formatting.dart';
import '../map/geo_point.dart';
import '../map/logged_site.dart';
import '../photos/photo_labels.dart';
import '../photos/photo_location.dart';
import '../retired_practices.dart';
import 'attached_pdfs.dart';
import 'entry_columns.dart';
import 'fill_rules.dart';
import 'font_metrics.dart';
import 'form_layout.dart';
import 'printable_text.dart';
import 'report_inputs.dart';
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
  ReportSection.census || ReportSection.map || ReportSection.expenses => null,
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
}

/// A paragraph: text that can cross a page, a direct child of the page list
/// (D53). Notes, captions, descriptions and the lines that hold them.
final class ReportParagraph extends ReportBlock {
  const ReportParagraph(
    this.text, {
    this.style = ReportTextStyle.body,
    this.indent = 0,
    this.closesBox = false,
  });

  final String text;
  final ReportTextStyle style;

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
  const ReportHeading(this.text, {this.style = ReportTextStyle.subheading});

  final String text;
  final ReportTextStyle style;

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
  String toString() => 'ReportRow($cells)';
}

/// The index's line for [section]: its title, and its first page, which the
/// renderer fills in once the pages are known.
final class ReportIndexLine extends ReportBlock {
  const ReportIndexLine(this.section, this.title);

  final ReportSection section;
  final String title;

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
  });

  final String photoId;
  final String details;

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
  });

  final String photoId;
  final String message;
  final String details;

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
  });

  final String documentId;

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

/// The next block starts a new page.
final class ReportPageBreak extends ReportBlock {
  const ReportPageBreak();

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
ReportLayout layoutReport(
  YearReport report, {
  required FormPages form,
  required FormFonts fonts,
  required String appVersion,
  Map<String, int> attachedPdfs = const {},
}) => _ReportLayouter(report, form, fonts, appVersion, attachedPdfs).run();

final class _ReportLayouter {
  _ReportLayouter(
    this.report,
    this.form,
    this.fonts,
    this.appVersion,
    Map<String, int> attachedPdfs,
  ) : _attached = {
        for (final document in attachablePdfs(report))
          if (attachedPdfs[document.id] case final pages? when pages > 0)
            document.id: pages,
      };

  final YearReport report;
  final FormPages form;
  final FormFonts fonts;
  final String appVersion;

  /// The attached PDFs whose pages go in, by document id.
  final Map<String, int> _attached;

  /// [text] as [style]'s face prints it.
  String _p(String text, ReportTextStyle style) =>
      printableText(text, fonts[style.file]).text;

  late final Map<String, ReportWorkEntry> _entries = {
    for (final entry in report.workEntries) entry.entry.id: entry,
  };

  ReportLayout run() {
    final sections = <ReportSectionLayout>[
      for (final section in report.sections)
        if (_section(section) case final blocks?)
          ReportSectionLayout(section, blocks),
    ];
    return ReportLayout(
      year: report.year,
      propertyName: _p(report.cover.propertyName, ReportTextStyle.footer),
      formPageCount: form.pageCount,
      signPage: signPage(form, report.form),
      index: [
        for (final section in report.sections)
          if (reportSectionTitle(section) != null) section,
      ],
      sections: sections,
    );
  }

  List<ReportBlock>? _section(ReportSection section) => switch (section) {
    ReportSection.cover => _cover(),
    ReportSection.summary => _summary(),
    ReportSection.work => _work(),
    ReportSection.photos => _photos(),
    ReportSection.documents => _documents(),
    ReportSection.form ||
    ReportSection.census ||
    ReportSection.map ||
    ReportSection.expenses => null,
  };

  ReportHeading _heading(
    String text, [
    ReportTextStyle style = ReportTextStyle.subheading,
  ]) => ReportHeading(_p(text, style), style: style);

  ReportParagraph _paragraph(
    String text, {
    ReportTextStyle style = ReportTextStyle.body,
    double indent = 0,
    bool closesBox = false,
  }) => ReportParagraph(
    _p(text, style),
    style: style,
    indent: indent,
    closesBox: closesBox,
  );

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

  /// A fact of the cover: [label] beside the first of [values], each value
  /// on a row of its own.
  Iterable<ReportRow> _fact(String label, Iterable<String> values) sync* {
    var first = true;
    for (final value in values) {
      yield ReportRow(
        [
          first ? _p(label, ReportTextStyle.strong) : '',
          _p(value, ReportTextStyle.body),
        ],
        flex: const [1, 2],
        firstStyle: ReportTextStyle.strong,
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
      _heading(cover.propertyName, ReportTextStyle.subtitle),
      const ReportGap(12),
      ..._fact(coverPropertyLabel, [cover.propertyName]),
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
          formPages: form.pageCount,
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
          ReportIndexLine(section, _p(title, ReportTextStyle.body)),
      if (signPage(form, definition) case final page?) ...[
        const ReportGap(6),
        _heading(signPageText(page), ReportTextStyle.strong),
      ],
    ];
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
          ReportRow([
            _p(activity.label, ReportTextStyle.body),
            _p(result.states[activity]!.label, ReportTextStyle.body),
          ]),
      ],
      for (final group in summary.practiceGroups) ...[
        const ReportGap(6),
        _heading(group.activity.label),
        for (final progress in group.items) ...[
          _paragraph(
            progress.practice.description,
            style: ReportTextStyle.strong,
          ),
          ReportRow([
            _p(progress.status.label, ReportTextStyle.body),
            _p(
              progress.progressLabel ?? progress.entryCountLabel,
              ReportTextStyle.body,
            ),
          ], indent: entryIndent),
        ],
      ],
      if (summary.retired.isNotEmpty) ...[
        const ReportGap(6),
        _heading(retiredPracticesTitle),
        _paragraph(retiredPracticesText),
        for (final group in summary.retired) ...[
          _paragraph(group.practice.description, style: ReportTextStyle.strong),
          ReportRow([
            _p(group.retired.subtitle, ReportTextStyle.body),
            _p(
              retiredProgressLabel(group.retired, report.year, group.entries),
              ReportTextStyle.body,
            ),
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
          ..add(ReportRow([_p(group.activity.label, ReportTextStyle.detail)]));
      } else {
        blocks.add(
          _heading(group.activity.label, ReportTextStyle.groupHeading),
        );
      }
      for (final entry in group.entries) {
        blocks
          ..add(const ReportGap(3))
          ..add(_paragraph(entryLineText(entry), style: ReportTextStyle.strong))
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

  // ----------------------------------------------------------- the photos

  List<ReportBlock> _photos() {
    final blocks = <ReportBlock>[
      _heading(
        reportSectionTitle(ReportSection.photos)!,
        ReportTextStyle.heading,
      ),
    ];
    for (final photo in report.photos) {
      final details = _p(_photoDetails(photo), ReportTextStyle.detail);
      final caption = photo.caption?.trim() ?? '';
      blocks.add(const ReportGap(8));
      if (photo.isMissing) {
        blocks.add(
          ReportMissingPhoto(
            photo.id,
            details,
            message: _p(photoNotOnPhoneText, ReportTextStyle.body),
            closed: caption.isEmpty,
          ),
        );
        if (caption.isNotEmpty) {
          blocks.add(_paragraph(caption, closesBox: true));
        }
      } else {
        blocks.add(
          ReportPhotoBlock(
            photo.id,
            details,
            missingCopyText: _p(photoNotAddedText, ReportTextStyle.body),
          ),
        );
        blocks.addAll(_paragraphs(caption));
      }
    }
    return blocks;
  }

  /// "Mar 14, 2026 · 30.75102, -98.67541 · Taken in the app": what of these
  /// the photo has.
  String _photoDetails(ReportPhoto photo) {
    final date = photoDate(
      takenOn: photo.takenOn,
      entryDate: _entries[photo.entryId]?.entry.info.startDate,
      addedOn: photo.addedOn,
    );
    return [
      if (date != null) formatDate(date),
      if (photo.location case final location?) formatCoordinates(location),
      if (photo.origin case final origin?) photoSourceText(origin),
    ].join(lineSeparator);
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
      blocks
        ..add(const ReportPageBreak())
        ..add(_paragraph(item.document.fileName, style: ReportTextStyle.strong))
        ..add(
          ReportDocumentImage(
            item.document.id,
            missingCopyText: _p(imageNotAddedText, ReportTextStyle.body),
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
/// amount, map features, then "Logged on site" when the model calls it on
/// site, and "Entered late". Never "No" for either.
String entryLineText(ReportWorkEntry entry) {
  final exported = entry.exported;
  return [
    formatDateRange(exported.startDate, exported.endDate),
    if (exported.practice case final practice? when practice.trim().isNotEmpty)
      practice.trim(),
    if (exported.amount case final amount?) formatAmount(amount, exported.unit),
    if (entry.featureNames.isNotEmpty) entry.featureNames.join(', '),
    if (entry.isLoggedOnSite) loggedOnSiteText,
    if (entry.isLate) enteredLateText,
  ].join(lineSeparator);
}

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

/// The cells of [blocks] longer than [maxCellLength] characters.
List<String> overlongCells(Iterable<ReportBlock> blocks) => [
  for (final block in blocks)
    for (final cell in block.cells)
      if (cell.characters.length > maxCellLength) cell,
];
