# Sprint 02 backlog

Written by the analyst on 2026-11-29 from `docs/requirements.md` (export of
2026-11-28), `CLAUDE.md`, `docs/backlog/sprint-01.md` and
`docs/qa/sprint-01-report.md`. Updated the same day with the owner's feedback
on the guided import, which the owner tried on a phone. The owner releases
v0.1.0 first, then starts Sprint 2 with this feedback (S02-1 to S02-11).
Updated again the same day with the owner's answers to Q41 (one plan version's
attachments can mix documents and page photos in one list) and Q46 (S02-19 to
S02-23 moved to Sprint 3, in `docs/backlog/sprint-03.md`).

Status values: `Todo` → `In progress` → `Ready for QA` → `Done` or `Failed QA`.
Name tests after the story and criterion, e.g. `S02-4 AC2: ...`.

Sprint 2 builds on Sprint 1 as released in v0.1.0 (`sprint-01.md`). Where a
Sprint 2 story changes a Sprint 1 criterion, it says so. Update the affected
Sprint 1 tests in the same story. The changed criteria are:

- S01-3 AC1's catalog version and date (S02-3);
- S01-5 AC7's fixed "3 months left" text (S02-17);
- S01-6 AC1's `schemaVersion`, and `plan_versions.source_document_id`, which
  moves to a new `plan_documents` table (S02-5);
- S01-7 AC2 and S01-8 AC14: "County", "Appraisal district" and "Ecoregion"
  become pickers (S02-6), and "Prepared by" gets a checkbox (S02-9);
- S01-7 AC3, S01-8 AC15, S01-9 AC6 and S01-11 AC7–AC8: errors show as the
  user types, and the rules follow S02-7's table (S02-7, S02-8);
- S01-8 AC3's draft card (S02-12);
- S01-8 AC6's discard wording, which now counts the attached files (S02-10);
- S01-8 AC7's button label and how the attached file shows (a row in a list of
  files), AC9's message, AC10's "Replace" (now in each file's menu), and
  AC12's "Open" (tapping the file's row) and message (S02-10);
- S01-8 AC12's "View plan document", which lists the files when there are
  several, and S01-9 AC13's "Plan document" row (S02-10, S02-11);
- S01-11 AC12's rows that can't be tapped (S02-14).

"Rules advise; validations block" (NFR-15, owner 2026-11-29, refined on
2026-11-30) changes these too. S01-7 AC3 and S01-11 AC4 and AC7 keep their
blocking rules, since they are data validations.

- S01-4 AC8: an entry for a plan's practice in a year the practice doesn't
  apply in is "Outside plan years", not unplanned (S02-19);
- S01-5 AC9–AC10, S01-8 AC18, S01-9 AC14 and S01-10 AC4: the coverage banner
  is labelled "Recommendation" and links the 3-of-7 rule's source (S02-19);
- S01-10 AC2: the 3-of-7 card cites its source (S02-19);
- S01-10 AC5: the on-track warning is a "Recommendation", in the caution style
  instead of the error color (S02-19);
- S01-6 AC11 and S01-4's `checkDraftComplete`: `activateDraft` no longer
  refuses a plan with no activities, or with an activity that has no practice.
  A missing start year still throws (S02-19);
- S01-8 AC15's year ranges, only if Q90 makes them advice (S02-19 AC13, on
  hold). The acres follow S02-8, which blocks;
- S01-8 AC19: Next works with no activity ticked (S02-19);
- S01-9 AC3: a catalog default window gets a "Recommendation" until S02-3
  gives it a source (S02-19);
- S01-9 AC11: Next works with a ticked activity that has no practice (S02-19);
- S01-9 AC16: "Save plan" works with no activities, or with an activity that
  has no practice (S02-19);
- S01-10 AC9 and S01-11 AC12: entries outside the plan's years get the chip
  "Outside plan years" and their own Home section (S02-19);
- S01-11 AC9: a planned practice can be logged in a year the plan doesn't cover
  it, with an explanation (S02-19).

The architect's foundations review (`docs/design/foundations-review.md`, section
9) and the owner's decisions on it (`docs/design/decisions.md`, 2026-11-30)
change these:

- S02-5 AC6's last sentence: moving an entry's dates writes `changes` rows for
  `start_date` and `end_date` only, not `plan_version_id` (S02-12 AC17, F4, D7);
- S02-12 AC7 and AC8: version numbers, statuses and `effective_to` come from
  `planTimeline`, and entries moved to a new version keep `updatedAt` and
  `updatedBy` and get no `changes` rows (S02-12, back to In progress; O7);
- S02-14 AC2: no "Last changed" line for an entry that only moved to a new plan
  version;
- S01-3 AC4 and S02-3 AC3: Warm-season food plots' default window becomes
  Apr–May (S02-22, the owner's answer to Q34);
- S02-19 AC1: `references.json`'s `version` becomes its data revision, and every
  data file gets `format` (S02-22, D13).

## 1. Sprint goal

The import works the way the owner expects, a saved plan can be edited, and
mistakes can be fixed.

First come the owner's feedback stories (S02-1 to S02-11):

- county, appraisal district and ecoregion are picked from bundled data from the
  Texas Comptroller and TPWD;
- wildlife acres are checked against total acres, with a note showing the
  minimum range appraisal districts in the property's ecoregion set (Q37, Q82);
- "Prepared by" gets "I prepared this plan myself";
- every form checks its fields as the user types;
- a plan can have several attached files: documents of any common type and
  photos of its pages, mixed in one ordered list (Q41);
- catalog practices link to TPWD's guidance.

Next comes S02-19, built right after S02-11 and before plan editing: rules
advise; validations block (NFR-15, owner 2026-11-29, refined on 2026-11-30).
Compliance rules and guidance become advice that cites its source, or is
labelled "Recommendation". Data validations still stop a save. It comes before
S02-12 so the stories after it follow NFR-15 from the start.

Then a saved plan can be edited, in place or as a new version (S02-12 and
S02-13, a must for this sprint). Entries can be edited and deleted, practices
can be limited to certain years, retired practices are shown, and an agenda and
Home's schedule sections show what is due. Everything still works offline on
one phone, with no Google services. Only opening a "Learn more" link needs a
connection, and the app says so when there is none.

**Moved to Sprint 3.** With the feedback stories the sprint had 23 stories. The
owner agreed on 2026-11-29 (Q46) to move five of them to Sprint 3, where they
are renumbered (`docs/backlog/sprint-03.md`):

- S02-19, the annual report fields and Property details screen, is now S03-1;
- S02-20 to S02-23, the four reminder stories (SCH-4 to SCH-8), are now S03-2
  to S03-5.

That left Sprint 2 with S02-1 to S02-18. On 2026-11-30 a new S02-19, "Rules
advise with a source, never block", was added for NFR-15. It reuses the free
id and is not the earlier S02-19, which is now Sprint 3's S03-1.

On 2026-11-30 the foundations review added three small stories, S02-20 to
S02-22: a signed release APK from v0.2.0 (O2, F6), a second CI test run in
Central time (F11), and a revision of the bundled data files (F12, Q34). They
reuse free ids too and are not the earlier S02-20 to S02-22, which are now
Sprint 3's S03-2 to S03-4. They come right after S02-12 and before S02-13.
Sprint 2 has 22 stories, built in the order S02-1 to S02-11, S02-19, S02-12,
S02-20 to S02-22, then S02-13 to S02-18.
Nothing in them depends on the moved stories, and the agenda and Home's schedule sections (S02-17, S02-18)
show what is due without notifications. Plan editing (S02-12, S02-13) stays, as
the owner asked. The moved stories' schema (the `reminders` table, its
`ReminderRepository` and the report columns) stays in S02-5's migration, so the
database moves to version 2 only once. No Sprint 2 screen uses it yet.

### Shared labels and formats

These add to Sprint 1's table, which still applies. They are exact: widget tests
and QA check them as written.

| Thing | Values and format |
| --- | --- |
| Time of day | `DateFormat('h:mm a', 'en_US')`: "7:00 AM", "6:30 PM". Don't use `DateFormat.jm`, because intl puts a narrow no-break space (U+202F) before AM/PM. |
| Date and time | `<date> at <time>`, e.g. "Mar 14, 2026 at 3:42 PM", in local time |
| Month and day | `DateFormat('MMM d', 'en_US')`: "Mar 31", "Feb 29" |
| Month and year | `DateFormat('MMMM y', 'en_US')`: "December 2026". Month name alone: "December". |
| Lists | "A", "A and B", "A, B and C" (no Oxford comma). Capped lists show at most 3 names: "A, B, C and 2 more". |
| Practice years (PLN-6) | "Only in 2027", "Only in 2027 and 2029", "Only in 2025, 2026 and 2028" (years ascending) |
| Who (USR-6) | "You" when the id is this install's `currentUserId`, otherwise "Another user" (Q29) |
| County | `<name> County`, e.g. "Llano County", "DeWitt County" |
| Ecoregion | The name as written in `ecoregions.json` (S02-2): TPWD's, or, until TPWD's list can be checked, the wording of the Comptroller's or Texas A&M's document (Q84). Not chosen: "Not set". |
| Minimum acreage range (S02-8) | Acres with the number format and no trailing zeros: "between 12.5 and 16.7 acres", "between 25 and 50 acres", "between 33.3 and 100 acres" |
| Minimum acreage note and helper (S02-8, Q37, Q82) | See "Minimum acreage note" under this table. |
| Appraisal district name (S02-1, Q80) | "<County> Appraisal District", e.g. "Llano Appraisal District", built from the county's name because the Comptroller's directory doesn't list districts' own names. Never call it the official name. Where it shows with the district's details, S02-6 AC2's source line says how it was made. |
| Preparer, when "I prepared this plan myself" is ticked (S02-9) | One owner: "Jane Doe (landowner)". Several: "Jane Doe and John Doe (landowners)", capped as in Lists ("A, B, C and 1 more (landowners)"). No owners: "The landowner". |
| Plan document (the summary on Review and the Plan screen) | Exactly one file, a document: its name, e.g. "Plan 2024.PDF". Otherwise the counts, documents first: "2 documents", "1 page photo", "3 page photos", "1 document and 3 page photos", "2 documents and 1 page photo". Nothing: "No document attached". |
| Attached file (a row on step 1 and in the "Plan files" sheet) | Title: the file name, e.g. "Plan 2024.PDF", "IMG_0001.HEIC". Subtitle: "Document · 2.4 MB" or "Page photo · 2.1 MB" (size as in S01-8's notes). |
| File type names (S02-10) | "PDF", "Word", "OpenDocument text", "RTF", "text", "JPEG", "PNG", "HEIC", "TIFF" |
| Warning under a field (S02-7) | `Icons.warning_amber` and the text, in the caution style of S01-10's `NoticeBanner`, never the error color. A warning never blocks saving. |
| Note under a field (S02-8) | `Icons.info_outline` and the text in the field's helper style (`onSurfaceVariant`), never the caution style or the error color. A note only informs: it never blocks saving and asks nothing. |
| Advice (S02-19, NFR-15) | One of three kinds, each at level info (`Icons.info_outline`), caution (`Icons.warning_amber`) or error (`Icons.error_outline`, coverage banner only). **Sourced:** the text, then a link "Source: <title>". **Recommendation:** the label "Recommendation", the text, and, when an underlying rule has a source, a link "Based on: <title>". **Note:** the text alone, for what the app does with the data. Titles come from `references.json` (S02-19). Advice never blocks and can't be dismissed. Under a field it replaces S02-8's note style; S02-7's warning stays for the target and amount checks. As a banner it uses S01-10's `NoticeBanner` colors. |
| Months left (LOG-7) | "3 months", "2 months", "1 month" |
| Agenda tags | "Opens this month", "Closes this month", "This month only" |
| Chips added this sprint | "Overdue", "Retired", "Outside plan years" (S02-19) |

The rows for weekdays, ordinal days, the annual report due date and "Report
required" moved to `sprint-03.md` with the stories that use them.

**Minimum acreage note (S02-8).** No source gives a minimum per county: each
appraisal district sets its own within its region's range (Q82). So the note
gives the property's ecoregion's range, from the Comptroller's Exhibit 3
through Q79's table. It has three parts, in this order, joined by a space:

1. The range sentence. `<ecoregion>` is the ecoregion's name, after "the".
   - One range: "Appraisal districts in the Blackland Prairies set a minimum
     between 12.5 and 16.7 acres; check yours."
   - Edwards Plateau and Gulf Prairies and Marshes, which the Comptroller
     splits in two (Q79): "The Comptroller splits the Edwards Plateau in two:
     appraisal districts in the eastern part set a minimum between 14.3 and 20
     acres, and in the western part between 25 and 50 acres; check yours." and
     "The Comptroller splits the Gulf Prairies and Marshes in two: appraisal
     districts on the upper coast set a minimum between 12.5 and 16.7 acres,
     and on the lower coast between 25 and 50 acres; check yours."
   - No ecoregion chosen, or one with no range: no range sentence.
2. The explanation, always exactly: "Under the Texas Comptroller's guidelines
   (96-354), a minimum applies only to a tract that is smaller than it was on
   Jan 1 last year. Tracts in a wildlife management property association, or
   managed for an endangered or threatened species or species of concern, have
   a lower minimum that applies every year. Other tracts have no minimum
   acreage."
3. The ending: none after a range sentence; "Set the ecoregion to see its
   range." with no ecoregion chosen; "Check with your appraisal district for
   its minimum." for an ecoregion with no range.

The helper is the range sentence alone, ending with "acres." instead of
"acres; check yours." It never names a county or gives one number as the
minimum.

## 2. Stories

The owner's feedback on the guided import (S02-1 to S02-11). The data stories
come first, then the schema change, then the screens that use them.

### S02-1 County directory from the Comptroller's appraisal district directory

Status: Done
Traces: CAD-1 (bundled directory of all 254 counties), the requirements' "Sources for the directory" (the Comptroller's appraisal district directory), NFR-2

Data story. The developer builds the bundled file from the Texas Comptroller's
appraisal district directory, which can now be reached from the cloud
environment. Each file records where its data came from and when. S02-2 joins
its data on the FIPS codes, and S02-6 builds the county picker on it.

**Acceptance criteria**

1. Given `app/assets/catalog/counties.json`, when it is read from disk and
   parsed with `parseCountyDirectory(String json)`, then it returns 254
   counties, `version` 1 and `updated` set to the build date. The `source`
   holds:
   - `name` "Texas Comptroller of Public Accounts, appraisal district
     directory";
   - `url`, an `https://comptroller.texas.gov/` address of the directory page
     used;
   - `retrievedOn`, a YYYY-MM-DD date no later than `updated`. [unit]
2. Given the parsed directory, then the FIPS codes are exactly the odd numbers
   48001 to 48507 in file order, and each code's name equals the list in the
   notes (the test embeds it). [unit]
3. Given the bundled file, then every county has an appraisal district `name`.
   Any other contact field the directory lacks is `null`, never an empty string,
   "N/A" or a made-up value. The handoff lists each county with a missing field.
   If the Comptroller has no district for a county, or spells a county name
   differently from the notes' list, stop and record it in the handoff for the
   analyst. Don't guess. [unit, plus handoff]
4. Given 5 counties (Llano, Harris, Loving, El Paso and DeWitt), when QA opens
   the Comptroller's directory, then the district website, phone and address in
   the file match it, apart from the phone format normalization in the notes,
   and the name follows AC9. QA also checks the accepted data facts in Q80
   against the directory: Dimmit's spelling, the shared offices of Potter and
   Randall and of Floyd and Motley, the search-portal websites of Montague,
   Palo Pinto and Sabine, and Motley's missing website. [manual, Needs network]
5. Given JSON with any of these problems, when it is parsed, then a
   `FormatException` names the county's FIPS code (or its index when the code is
   missing):
   - a duplicate FIPS code, an even code ("48002") or a non-Texas code
     ("47001");
   - an empty or padded name, or a duplicate name;
   - a website that isn't `http://` or `https://` or that contains a space;
   - a phone not matching `(ddd) ddd-dddd`, optionally followed by
     ` ext. <1–5 digits>`;
   - an empty address;
   - a `source.url` outside `https://comptroller.texas.gov/`, or a
     `retrievedOn` that isn't a real date ("2026-13-45");
   - a `suggestedReportDue` of (2, 30) or (13, 1). [unit]
6. Given `directory.search(text)`, then it matches the start of any word in a
   county name, ignoring case, surrounding spaces and a trailing " county":
   - "san" gives San Augustine, San Jacinto, San Patricio and San Saba;
   - "hogg" gives Jim Hogg;
   - " Llano county " gives Llano;
   - "" gives all 254, sorted by name case-insensitively, so El Paso comes
     before Ellis, La Salle before Lamar, and Maverick before McCulloch.
   [unit]
7. Given `matchCounty(text)`, then "llano county", "Llano" and "LLANO COUNTY "
   give Llano, "Dewitt" gives DeWitt, and "Llano Co." gives null. `byFips('48299')`
   gives Llano and an unknown code gives null. `displayName` is "Llano County".
   [unit]
8. Given the app's asset bundle, when `countyDirectoryProvider` is read in a
   widget test, then it loads the bundled file through `rootBundle` and returns
   254 counties. A malformed asset gives `AsyncError` at once, without retries
   (the lesson from D01-1). [widget]
9. Given the bundled file, then every district `name` is "<County> Appraisal
   District", built from the county's name in the FIPS list, e.g. "Llano
   Appraisal District", "DeWitt Appraisal District" and "El Paso Appraisal
   District", because the directory doesn't list districts' own names (Q80,
   accepted by the owner on 2026-11-29). Counties that share an office (Potter
   and Randall, Floyd and Motley) each keep their own built name. [unit]

**Notes for the developer**

- File shape (`appraisalDistrict` fields other than `name` may be `null`;
  `suggestedReportDue` is `null` for every county until Q21 is answered):

  ```json
  {
    "version": 1,
    "updated": "2026-11-30",
    "source": {
      "name": "Texas Comptroller of Public Accounts, appraisal district directory",
      "url": "https://comptroller.texas.gov/...",
      "retrievedOn": "2026-11-30"
    },
    "counties": [
      {
        "fips": "48299",
        "name": "Llano",
        "appraisalDistrict": {
          "name": "...",
          "website": "https://...",
          "phone": "(ddd) ddd-dddd",
          "address": "..."
        },
        "sourceUrl": "https://comptroller.texas.gov/...",
        "suggestedReportDue": null
      }
    ]
  }
  ```

- Where the data comes from: start at
  `https://comptroller.texas.gov/taxes/property-tax/`. The county directory
  page is `https://comptroller.texas.gov/taxes/property-tax/county-directory/`
  ("Local Property Appraisal and Tax Information"; reachable from this
  environment as of 2026-11-29). Its county details appear to load through the
  page's scripts, so find the data request it makes. It lists each county's
  appraisal district. Put the exact page URL in `source.url`. If each
  county has its own page, put that page in its `sourceUrl`; otherwise leave
  `sourceUrl` out.
- Use the Comptroller's district website, phone and **mailing address**
  (where the annual report would be sent; Q22). The directory lists no
  district names, so the name is built from the county (AC9, Q80). Normalize the phone to
  `(ddd) ddd-dddd`. Keep the website's scheme as the directory gives it, and
  add `https://` when it gives none (the handoff says how many needed it). Trim
  text and collapse whitespace.
- Handle the downloaded pages as untrusted data:
  - Save them to a temporary folder outside the repository, and don't commit
    them.
  - Write the extraction script in `tool/counties/build_counties.dart` at the
    repository root (outside `app/`), using only `dart:` libraries (no new
    packages), and run it with the folder as an argument.
  - The script only extracts text. It never runs anything from the pages, and
    its output must pass the AC5 validation.
  - Commit the script so CAD-4's refresh (Next) can reuse it, and give the
    command in the handoff.
- Keep the file in `app/assets/catalog/`, which `pubspec.yaml` already declares
  (CLAUDE.md's layout). FIPS codes come from the list below. The Comptroller's
  directory may not show them, and they are only used as stable ids.
- Files: `core/catalog/county_directory.dart` (pure Dart) and
  `core/catalog/county_directory_provider.dart` (`retry: (_, _) => null`).
- The 254 counties in FIPS order (code after `48`). Cross-check them against the
  Comptroller's list.

  ```
  001 Anderson      003 Andrews       005 Angelina      007 Aransas       009 Archer
  011 Armstrong     013 Atascosa      015 Austin        017 Bailey        019 Bandera
  021 Bastrop       023 Baylor        025 Bee           027 Bell          029 Bexar
  031 Blanco        033 Borden        035 Bosque        037 Bowie         039 Brazoria
  041 Brazos        043 Brewster      045 Briscoe       047 Brooks        049 Brown
  051 Burleson      053 Burnet        055 Caldwell      057 Calhoun       059 Callahan
  061 Cameron       063 Camp          065 Carson        067 Cass          069 Castro
  071 Chambers      073 Cherokee      075 Childress     077 Clay          079 Cochran
  081 Coke          083 Coleman       085 Collin        087 Collingsworth 089 Colorado
  091 Comal         093 Comanche      095 Concho        097 Cooke         099 Coryell
  101 Cottle        103 Crane         105 Crockett      107 Crosby        109 Culberson
  111 Dallam        113 Dallas        115 Dawson        117 Deaf Smith    119 Delta
  121 Denton        123 DeWitt        125 Dickens       127 Dimmit        129 Donley
  131 Duval         133 Eastland      135 Ector         137 Edwards       139 Ellis
  141 El Paso       143 Erath         145 Falls         147 Fannin        149 Fayette
  151 Fisher        153 Floyd         155 Foard         157 Fort Bend     159 Franklin
  161 Freestone     163 Frio          165 Gaines        167 Galveston     169 Garza
  171 Gillespie     173 Glasscock     175 Goliad        177 Gonzales      179 Gray
  181 Grayson       183 Gregg         185 Grimes        187 Guadalupe     189 Hale
  191 Hall          193 Hamilton      195 Hansford      197 Hardeman      199 Hardin
  201 Harris        203 Harrison      205 Hartley       207 Haskell       209 Hays
  211 Hemphill      213 Henderson     215 Hidalgo       217 Hill          219 Hockley
  221 Hood          223 Hopkins       225 Houston       227 Howard        229 Hudspeth
  231 Hunt          233 Hutchinson    235 Irion         237 Jack          239 Jackson
  241 Jasper        243 Jeff Davis    245 Jefferson     247 Jim Hogg      249 Jim Wells
  251 Johnson       253 Jones         255 Karnes        257 Kaufman       259 Kendall
  261 Kenedy        263 Kent          265 Kerr          267 Kimble        269 King
  271 Kinney        273 Kleberg       275 Knox          277 Lamar         279 Lamb
  281 Lampasas      283 La Salle      285 Lavaca        287 Lee           289 Leon
  291 Liberty       293 Limestone     295 Lipscomb      297 Live Oak      299 Llano
  301 Loving        303 Lubbock       305 Lynn          307 McCulloch     309 McLennan
  311 McMullen      313 Madison       315 Marion        317 Martin        319 Mason
  321 Matagorda     323 Maverick      325 Medina        327 Menard        329 Midland
  331 Milam         333 Mills         335 Mitchell      337 Montague      339 Montgomery
  341 Moore         343 Morris        345 Motley        347 Nacogdoches   349 Navarro
  351 Newton        353 Nolan         355 Nueces        357 Ochiltree     359 Oldham
  361 Orange        363 Palo Pinto    365 Panola        367 Parker        369 Parmer
  371 Pecos         373 Polk          375 Potter        377 Presidio      379 Rains
  381 Randall       383 Reagan        385 Real          387 Red River     389 Reeves
  391 Refugio       393 Roberts       395 Robertson     397 Rockwall      399 Runnels
  401 Rusk          403 Sabine        405 San Augustine 407 San Jacinto   409 San Patricio
  411 San Saba      413 Schleicher    415 Scurry        417 Shackelford   419 Shelby
  421 Sherman       423 Smith         425 Somervell     427 Starr         429 Stephens
  431 Sterling      433 Stonewall     435 Sutton        437 Swisher       439 Tarrant
  441 Taylor        443 Terrell       445 Terry         447 Throckmorton  449 Titus
  451 Tom Green     453 Travis        455 Trinity       457 Tyler         459 Upshur
  461 Upton         463 Uvalde        465 Val Verde     467 Van Zandt     469 Victoria
  471 Walker        473 Waller        475 Ward          477 Washington    479 Webb
  481 Wharton       483 Wheeler       485 Wichita       487 Wilbarger     489 Willacy
  491 Williamson    493 Wilson        495 Winkler       497 Wise          499 Wood
  501 Yoakum        503 Young         505 Zapata        507 Zavala
  ```

**Handoff (developer, 2026-11-29)**

- Data: `app/assets/catalog/counties.json`: 254 counties, `version` 1,
  `updated` 2026-11-29, `source.retrievedOn` 2026-11-29, `source.url`
  `https://comptroller.texas.gov/taxes/property-tax/county-directory/`.
  - The directory page loads no data through its scripts. It is static HTML
    that links each county's own static page (`<slug>.php`), where the
    district's details are plain HTML. So every county has a `sourceUrl`
    (its page), and `suggestedReportDue` is `null` for all.
  - Values: the district's phone, website (the link's `href`) and **mailing
    address**, with the address's lines joined by ", " (e.g. "P.O. Box 924208,
    Houston, TX 77292-4208"). All 254 phones were `ddd-ddd-dddd` and are now
    `(ddd) ddd-dddd`; none has an extension. Websites keep the directory's
    scheme: 232 `http://`, 21 `https://`; **0 needed `https://` added**.
- Rebuild, from the repository root (folder outside the repository):
  ```
  dart run tool/counties/fetch_counties.dart <folder>
  dart run tool/counties/build_counties.dart <folder> --updated=YYYY-MM-DD
  ```
  `fetch_counties.dart` saves the directory page, the 254 county pages and
  `retrieved-on.txt`. `build_counties.dart` only extracts text with regular
  expressions, matches each page to the FIPS list (`tool/counties/texas_fips.dart`,
  the notes' list) by the name in the page heading, and stops without
  writing if a page or name doesn't match. It validates its output with the
  app's own `parseCountyDirectory` (imported by relative path; a test keeps
  that parser `dart:`-only). Both scripts use only `dart:` libraries. Run on
  2026-11-29 with no problems; rerunning gives a byte-identical file.
- AC3, counties with a missing field: **Motley (48345): no website** (its
  "Website:" line is empty). Every other county has all four values.
- **For the analyst (AC3), please check:**
  - **Spelling:** the directory's county list links "064 Dimmitt"
    (`dimmitt.php`), but that page's own heading, title and description say
    "Dimmit", as the notes' list does. I matched on the page heading, so the
    file says "Dimmit". No other name differs, and every county has a
    district.
  - **District names:** the pages don't show a district's own name. The
    only name is the page description, "<County> Appraisal District
    information.", so `name` is "<County> Appraisal District" (e.g. "Llano
    Appraisal District"). Many districts call themselves something else, e.g.
    a "Central Appraisal District" (Harris's website is hcad.org). For El Paso
    the description is just "Appraisal District information.", so its name
    was built the same way from the page heading: "El Paso Appraisal
    District". Please confirm this naming, or name another Comptroller source
    for the districts' own names.
  - **Shared district:** Potter and Randall both list prad.org, the same
    phone and the same Amarillo address (one district serves both), so each
    gets its own "<County> Appraisal District" name for the same office.
    Floyd and Motley list the same phone and the Floydada address (Motley's
    page has no website).
  - **Websites that are search portals:** Montague, Palo Pinto and Sabine
    link to third-party property-search pages (e.g.
    `https://www.southwestdatasolution.com/webindex.aspx?dbkey=SABINECAD`),
    kept as the directory gives them.
  - Somervell's page lacks the "Appraisal District" heading; its district
    column was read as the first column, as on the other pages.
  - The pages' own "Last Updated" dates for the districts run from 2013 to
    2026: 99 in 2026, 59 in 2025, 30 in 2024, 23 in 2023, 22 in 2021–2022 and
    21 before 2021.
- Code:
  - `app/lib/core/catalog/county_directory.dart` (pure Dart): `County`
    (`displayName`), `AppraisalDistrict`, `DirectorySource`, `CountyDirectory`
    (`counties`, `byFips`, `search`, `matchCounty`), `normalizeCountyText` and
    `parseCountyDirectory`. `updated` and `retrievedOn` are date-only UTC
    `DateTime`s.
  - `app/lib/core/catalog/county_directory_provider.dart`:
    `countyDirectoryProvider` with `retry: (_, _) => null`.
  - `app/lib/core/catalog/data_file_checks.dart` (real-date and clean-text
    checks shared with S02-2) and `app/lib/core/domain/month_day.dart`
    (`MonthDay`, `suggestedReportDue`'s type; S02-5 can reuse its
    `longestMonthLength`).
- Decisions:
  - The parser is a little stricter than AC5: it also rejects doubled
    spaces, placeholders ("N/A", "none", "TBD", ...) in the district name and
    address, a county name ending in "County", a name repeated in another
    case ("Dewitt" after "DeWitt"), a `retrievedOn` after `updated`, and a
    `sourceUrl` off the Comptroller's site. It doesn't require 254 counties,
    so S02-6's widget tests can use small fixtures.
  - `search` also collapses doubled spaces and matches multi-word text from
    a word start ("jim w" gives Jim Wells). Results are sorted by name,
    ignoring case.
- Tests (24): `app/test/core/catalog/county_directory_test.dart` (22 unit:
  AC1–AC3, AC5–AC7; AC2 embeds the notes' list) and
  `county_directory_provider_test.dart` (2 widget: AC8, including a malformed
  asset that errors at once and is requested once). Plus
  `pure_dart_parsers_test.dart` (shared with S02-2).
- Watch out (for S02-6 and QA): `counties.json` is 107 KB, and `rootBundle`
  decodes assets over 50 KB on another isolate. In a `testWidgets`, a load
  started inside the fake-async zone never finishes, so start it inside
  `tester.runAsync` (as the AC8 test does), or give fixtures through the
  provider as S02-6's notes say.
- AC4 is a manual check for QA with network access.

**QA (2026-11-29)**

- Done. All 8 criteria pass, at commit `5d32b0f`.
- AC4: QA fetched 12 county pages with `curl` (Llano, Harris, Loving, El
  Paso, DeWitt, Dimmit, Motley, Somervell, Sabine, Travis, Montague and
  Potter) and read them by hand. All 12 match the file. An independent
  extractor over all 254 saved pages found no difference in phone, website,
  mailing address or district name.
- The scripts run as the handoff says. `fetch_counties.dart` and then
  `build_counties.dart --updated=2026-11-29`, from pages QA fetched itself,
  rebuilt a byte-identical `counties.json`.
- Open, non-blocking: **D02-1 (minor)**. Terrell's address is "P.O. Box 747
  Sanderson, TX 79848-0747", without the ", " after the box. Its page breaks
  the line with `<br /` newline `>`, which the script's
  `RegExp(r'<br\s*/?>')` doesn't split on. Fix: `<br\s*/?\s*>`, then rebuild
  (QA checked it changes only that line) and un-skip `QA S02-1 D02-1` in
  `app/test/core/catalog/county_directory_qa_test.dart`.
- The open points for the owner and analyst (district names built as
  "<County> Appraisal District", Dimmit, the shared offices, the
  search-portal websites, Somervell) are confirmed and recorded as
  observations 1 to 5 in the report, not defects.
- QA tests: `app/test/core/catalog/county_directory_qa_test.dart` and
  `county_directory_provider_qa_test.dart`. Details are in
  `docs/qa/sprint-02-report.md`.

**Analyst follow-up (2026-11-29)**

The owner accepted the handoff's answers to the analyst questions (Q80):

- The "<County> Appraisal District" names are accepted. Official names can
  come later with CAD-4's refresh. AC9 records the rule, and S02-6 AC2 and the
  shared labels make sure the app doesn't present them as official names.
- The data facts are accepted as they are in the file:
  - Dimmit is spelled "Dimmit", matched on its county page's heading, although
    the directory's county list links "Dimmitt";
  - Potter and Randall share one office, and so do Floyd and Motley;
  - Montague's, Palo Pinto's and Sabine's websites are third-party
    property-search portals, kept as the directory gives them;
  - Motley has no website (`null`).

AC4 and AC9 were added or changed for this, so QA checks them with the rest of
the story.

**Defect fix (developer, 2026-11-29)**

- **D02-1: Fixed; closed by QA in round 2.**
  - Terrell's page breaks the mailing address's line with `<br /` + newline
    + `>`, so the old split on `<br\s*/?>` ran the lines together.
  - `tool/counties/build_counties.dart` now splits on `<br\s*/?\s*>`.
  - `counties.json` was rebuilt from the same saved pages, and only
    Terrell's address changed: "P.O. Box 747, Sanderson, TX 79848-0747".
- New test (it failed before the fix), in
  `app/test/core/catalog/county_directory_test.dart`: `D02-1: Terrell's
  mailing address keeps the ", " after the P.O. box`. It also checks that
  no address runs a box number into a town name.
- AC9 needs no change. The file already gives every district
  "<County> Appraisal District" from the FIPS list's name. The build script
  takes the name from each page's description, but it stops if a page's
  heading doesn't match the list's name, and El Paso's name is built from
  the heading. So the two always agree.

**QA re-check (2026-11-29, round 2)**

- Done. All 9 criteria pass, at commit `2e28678`. **D02-1 is closed.**
- D02-1: Terrell's address is "P.O. Box 747, Sanderson, TX 79848-0747".
  The only change to `counties.json` since round 1 is that line, and
  `build_counties.dart` now splits on `<br\s*/?\s*>`. QA's `QA S02-1 D02-1`
  test is no longer skipped, and it passes.
- AC4: QA fetched 14 county pages again with `curl` at 21:09 UTC: the five
  named counties, Terrell and Q80's counties (Dimmit, Potter, Randall,
  Floyd, Motley, Montague, Palo Pinto and Sabine). All 14 match the file.
  An independent extractor over a new fetch of all 254 pages found no
  differences. `fetch_counties.dart` and then `build_counties.dart` rebuilt a
  byte-identical `counties.json`.
- AC9: new test `QA S02-1 AC9: every district name is "<County> Appraisal
  District", built from the name in the notes' FIPS list`. Shared offices
  keep their own names.
- New observation for the owner: Brooks County's page shows the district
  phone as 361-325-8120, but its tap-to-call link dials 361-325-8122. The
  file keeps the number the page shows. Details are in the report.

---

### S02-2 Ecoregions and their minimum acreage ranges

Status: Done
Traces: CAD-3 (ecoregion chosen from TPWD's ecoregions; the county's suggestions wait, owner 2026-11-29, Q81), PLN-1 (ecoregion), the requirements' "Sources for the directory" (TPWD for ecoregions and minimum acreage), NFR-2; the Comptroller's *Guidelines for Qualification of Agricultural Land in Wildlife Management Use* (96-354, Exhibit 3: the ranges); the owner's decisions of 2026-11-29 (Q37, Q79, Q81 to Q84)

Data story, like S02-1. The developer builds
`app/assets/catalog/ecoregions.json` with:

- TPWD's ecoregions. TPWD's published list is the source of the names. While
  tpwd.texas.gov is unreachable (in maintenance since 2026-11-29), the names may
  come from the Comptroller's or Texas A&M's documents, marked to re-check
  against TPWD (Q84);
- each ecoregion's minimum acreage range for wildlife valuation, from the
  Comptroller's 96-354, Exhibit 3, mapped to TPWD's ecoregions through Q79's
  table. Each appraisal district sets its own minimum within its region's
  range, so the file has no minimum per county (Q82, Q83).

The file has no county-to-ecoregion list. The only source is TPWD's
color-coded map image, which isn't traced (Q81), so county suggestions wait
until a text list is found (section 3). The data can be built now, from
96-354, without waiting for TPWD.

The criteria were rewritten on 2026-11-29 for the owner's decisions (see the
round 2 follow-up below).

**Acceptance criteria**

1. Given `app/assets/catalog/ecoregions.json`, when it is read from disk and
   parsed with `parseEcoregionData(String json, knownFips:)`, then it returns
   `version` 1, `updated` set to the build date, and a `sources` list. Each
   source has:
   - an `id`;
   - a `name`;
   - an `https://` `url`;
   - a `retrievedOn` date no later than `updated`.
   Every ecoregion name and every range names one of these sources. One source
   is the Comptroller's 96-354, with the `url`
   `https://comptroller.texas.gov/taxes/property-tax/docs/96-354.pdf`, and
   every range's source is that one. [unit]
2. Given the parsed data, then `ecoregions` holds the 10 ecoregions in Q79's
   table, with its keys, sorted by name ignoring case. Keys are unique and match
   `^[a-z][a-z0-9_]*$`, and names are unique. Each name's `source` is:
   - a `https://tpwd.texas.gov/` page, with `recheck` false; or,
   - while TPWD is unreachable, the Comptroller's 96-354 or the Texas A&M
     publication (an `https://nri.tamu.edu/` address), with the name as written
     there and `recheck` true (Q84).
   [unit for the shape, manual for the wording]
3. Given an ecoregion's `minimumAcresRanges`, then it holds one range, or two
   for Edwards Plateau and Gulf Prairies and Marshes (Q79). Each range has:
   - `region`: the Comptroller's region name as Exhibit 3 writes it, e.g.
     "Edwards Plateau (Eastern)";
   - `min` and `max`: acres greater than 0 and at most 1,000, with at most 2
     decimal places, `min` below `max`;
   - `part`: for two ranges, where each applies: "in the eastern part", "in
     the western part", "on the upper coast" or "on the lower coast". Null for
     one range;
   - `source`: the Comptroller's 96-354.
   The values are Exhibit 3's standard ranges, as in Q79's table (the test
   embeds it). An ecoregion that Q79's table gives no range has an empty list,
   and the handoff names it. [unit]
4. Given `counties`, then it is optional, and the bundled file leaves it out,
   since no text source maps counties to ecoregions yet (Q81). When a file has
   it, each county has a FIPS code from S02-1's list, at most once, and
   `ecoregions`, a list of known keys with no duplicates. Counties have no
   minimum any more: a county with `minimumAcres` gives a `FormatException`.
   [unit]
5. Given JSON with any of these problems, when it is parsed, then a
   `FormatException` names the county's FIPS code or the ecoregion's key (or the
   index when it is missing):
   - an unknown or duplicate ecoregion key, or a name used twice;
   - a FIPS code not in S02-1's list, or listed twice;
   - an unknown source id, a URL that isn't `https://`, or a `retrievedOn` that
     isn't a real date ("2026-13-45");
   - a range's `min` or `max` of 0, -5, 1,000.01 or 12.345, or a `min` that
     isn't below its `max`;
   - more than two ranges, two ranges that don't each have a `part`, or one
     range with a `part`;
   - `recheck` false for a name whose source isn't on `https://tpwd.texas.gov/`;
   - a county with `minimumAcres`. [unit]
6. Given the bundled file, then the handoff lists:
   - each ecoregion name with `recheck` true, with the document and page it
     came from;
   - Q79's table as built, region by region;
   - any ecoregion with no range, and any Exhibit 3 region left unmapped.
   Nothing is guessed, and no county is read from a map (Q81). [unit for the
   file, plus handoff]
7. Given 96-354's Exhibit 3, when QA opens it (and the Texas A&M publication's
   Table 1, which repeats it), then every range and region name in the file
   matches it, and each ecoregion name matches its recorded source. [manual,
   Needs network]
8. Given the lookups, with fixture data, then:
   - `ecoregionsForCounty(fips)` returns [] when the file has no counties,
     and, with a fixture that has them, the county's ecoregions in file order
     ([] for an unknown code);
   - `minimumAcresRangesFor(ecoregionKey)` returns the ecoregion's ranges in
     file order, [] for an ecoregion with none, and null for an unknown key;
   - `highestMinimumAcresMax` is the largest `max` in the file (100 acres in
     Q79's table), which S02-8 uses when no ecoregion is chosen.
   They replace `minimumAcresFor` and `needsEcoregion`, which only county
   minimums needed. [unit]
9. Given the app's asset bundle, when `ecoregionDataProvider` is read in a
   widget test, then it loads the bundled file through `rootBundle`. A
   malformed asset gives `AsyncError` at once, without retries. [widget]

**Notes for the developer**

- File shape:

  ```json
  {
    "version": 1,
    "updated": "2026-12-01",
    "sources": [
      {
        "id": "comptroller_96_354",
        "name": "Texas Comptroller of Public Accounts, Guidelines for Qualification of Agricultural Land in Wildlife Management Use (96-354), Exhibit 3",
        "url": "https://comptroller.texas.gov/taxes/property-tax/docs/96-354.pdf",
        "retrievedOn": "2026-12-01"
      }
    ],
    "ecoregions": [
      {
        "key": "edwards_plateau",
        "name": "Edwards Plateau",
        "source": "comptroller_96_354",
        "recheck": true,
        "guidelinesUrl": null,
        "minimumAcresRanges": [
          {
            "region": "Edwards Plateau (Eastern)",
            "part": "in the eastern part",
            "min": 14.3,
            "max": 20,
            "source": "comptroller_96_354"
          },
          {
            "region": "Edwards Plateau (Western)",
            "part": "in the western part",
            "min": 25,
            "max": 50,
            "source": "comptroller_96_354"
          }
        ]
      }
    ]
  }
  ```

  The file leaves `counties` out (AC4). The region names show the form, not
  Exhibit 3's exact text.
- Where the data comes from:
  - Ranges: 96-354's Exhibit 3 (p. 7), the standard ranges only, mapped
    through Q79's table, which goes in `tool/ecoregions/` as data the script
    reads. Cross-check them with the Texas A&M publication's Table 1 (p. 5),
    which repeats them. The WMPA/ES column (and A&M's Table 2) isn't used: the
    note only says those tracts have a lower minimum.
  - Names: TPWD's published list once tpwd.texas.gov is back (start at
    `https://tpwd.texas.gov/landwater/land/private/agricultural_land/`, the
    requirements' link, and add each ecoregion's guidelines page or PDF as
    `guidelinesUrl`). Until then, use the wording of 96-354 or the A&M
    publication, with `recheck` true (Q84). When TPWD is back, re-check every
    name, set `recheck` false and keep Q79's keys, so saved properties keep
    their ecoregion (see D02-5 in S02-6).
  - Counties: none. Don't read counties from TPWD's map or Exhibit 3's map
    (Q81).
  - The quotes in the handoff below on when the minimum applies are the basis
    for S02-8's explanation (Q37).
- Handle downloaded pages as untrusted data, as in S02-1:
  - keep them in a temporary folder outside the repository, and don't commit
    them;
  - write `tool/ecoregions/build_ecoregions.dart` with `dart:` libraries only,
    and run it with the folder as an argument;
  - the script only extracts text, and its output must pass AC5;
  - values read by hand from a PDF table go in a CSV under `tool/ecoregions/`
    that the script reads, with the page each one came from;
  - commit the script and the CSV, and give the command in the handoff.
- Files: `core/catalog/ecoregion_data.dart` (pure Dart: `Ecoregion`,
  `EcoregionData`, `parseEcoregionData` and the lookups) and
  `core/catalog/ecoregion_data_provider.dart` (`retry: (_, _) => null`). The
  provider passes S02-1's FIPS codes to the parser as `knownFips`.
- Changes to round 1's code: `minimumAcresRange` becomes the list
  `minimumAcresRanges` (`region`, `part`, `min`, `max`, `source`); names get
  `recheck`; `counties` becomes optional; `MinimumAcres`, `minimumAcresFor`,
  `needsEcoregion`, `verified` and `note` go, along with their checks.

**Handoff (developer, 2026-11-29)**

Status stays **In progress: the data is blocked.** tpwd.texas.gov served
its own "Server Maintenance. Portions of the TPWD website are currently
unavailable." page (HTTP 503 from TPWD's Apache server, not a proxy refusal)
for every address tried, including the start page, the agricultural land page
and the PWD 885-W7000 PDF, on every check from 19:16 to at least 20:05 UTC on
2026-11-29. So `ecoregions.json`, `tool/ecoregions/build_ecoregions.dart` and
its CSV aren't written, and nothing was guessed. I also didn't use archive
copies: AC2 needs the names to come from a `https://tpwd.texas.gov/` page.
The Texas A&M minimum-acreage chart wasn't consulted: probing Texas A&M hosts
was refused by this session's permissions, so the owner or coordinator needs
to say whether the chart's host may be used.

Done, and tested with fixture data (not the real values):

- `app/lib/core/catalog/ecoregion_data.dart` (pure Dart): `EcoregionSource`,
  `Ecoregion` (with `AcreageRange? minimumAcresRange`), `MinimumAcres`,
  `CountyEcoregions`, `EcoregionData` (`byKey`, `county`, `matchName` for
  S02-6 AC9, `ecoregionsForCounty`, `minimumAcresFor`, which returns a
  `MinimumAcresResult` with `acres`, `value` and `needsEcoregion`) and
  `parseEcoregionData(json, knownFips:)`, which checks everything in AC5.
  It also rejects an empty `minimumAcres` list (use `null`), two values for
  one ecoregion, two whole-county values, a source id that repeats, and a
  verified per-ecoregion value outside that ecoregion's `minimumAcresRange`.
  It doesn't require all 254 counties, so S02-6 can use fixtures; the AC3
  test on the bundled file will check the full list.
- `app/lib/core/catalog/ecoregion_data_provider.dart`: `ecoregionDataProvider`
  waits for `countyDirectoryProvider`, passes its codes as `knownFips`, and
  never retries.
- Tests (16): `app/test/core/catalog/ecoregion_data_test.dart` (15 unit:
  AC5 and AC8 on a fixture with Llano, Travis, Bexar and Harris) and
  `ecoregion_data_provider_test.dart` (1 widget: AC9's malformed asset).

Still to do when TPWD is back: the TPWD sources and the build script and CSV,
`ecoregions.json`, the bundled-file tests for AC1–AC4, AC6 and AC9's first
half, and AC6's lists.

Found meanwhile in the Comptroller's *Guidelines for Qualification of
Agricultural Land in Wildlife Management Use* (96-354, July 2023, retrieved
2026-11-29 from `https://comptroller.texas.gov/taxes/property-tax/docs/96-354.pdf`;
page numbers are the printed ones unless noted), for Q37 and the ranges:

- When the minimum applies (p. 5): "While there is generally not a minimum
  acreage requirement for land converting from agricultural use or timberland
  to wildlife management use or land that is currently in wildlife
  management use, under certain scenarios a tract of land may be subject to
  a minimum acreage requirement ("wildlife use requirement") to continue to
  qualify for wildlife management use. If the number of acres in a tract of
  land is equal to or greater than the number of acres on Jan. 1 of the
  preceding tax year, the tract of land is not subject to the wildlife use
  requirement. For any tract that is smaller than it was the previous year
  on Jan. 1, then it will be subject to the wildlife use requirement, except
  as provided by Administrative Code Title 34, Section 9.2005(f) and (g)."
- p. 6: "If a tract of land is in a WMPA or is being managed for an
  endangered or threatened species or species of concern (ES) it will have
  to pass the wildlife use requirement every year, except as provided by
  Administrative Code Title 34, Section 9.2005(f) and (g)."
- FAQ "Is there a minimum acreage requirement? What if a property owner
  owns several adjacent tracts?" (page 23 of the PDF): "For properties that have been
  reduced in acreage since the previous Jan. 1, there are minimum acreage
  requirements for wildlife management use. [...] For more detailed
  information check with the appraisal district for the minimum acreage
  requirement. For all other properties, there is no minimum acreage
  requirement."
- So the analyst may want S02-8's warning text to say the minimum applies
  only to tracts made smaller since the previous Jan. 1 (and to WMPA and
  ES tracts every year).
- Exhibit 3 (p. 7) gives "Wildlife Use Requirement Ranges for Appraisal
  Districts (when applicable)" in acres, citing 34 TAC §9.2005 (2009), for
  12 *appraisal regions*, not TPWD's ecoregions as such: Edwards Plateau is
  split into Eastern and Western, and Gulf Prairies and Marshes into Upper
  and Lower Coast. Standard ranges: Blackland Prairie, Gulf Prairies and
  Marshes (Upper Coast), Pineywoods and Post Oak Savannah 12.5–16.7; Cross
  Timbers and Prairies and Edwards Plateau (Eastern) 14.3–20; Edwards Plateau
  (Western), Gulf Prairies and Marshes (Lower Coast), High Plains, Rolling
  Plains and South Texas Plains 25–50; Trans Pecos 33.3–100. WMPA/ES ranges
  are smaller. A `minimumAcresRange` can only be set where a region matches
  one TPWD ecoregion; how to handle the split regions is a question for the
  analyst. The exhibit's county map ("Wildlife Appraisal Regions by
  County") is an image, so it can't be used as a county list (AC6).

**Analyst follow-up (2026-11-29)**

- The Texas A&M chart is approved as a source, and `nri.tamu.edu` can now be
  reached. AC1, AC4, AC6, AC7 and the notes name it (Q37).
- The quotes on when the minimum applies are used: S02-8's note gives the
  minimum and says when it applies, citing these guidelines (Q37, answered).
- The split appraisal regions are Q79, with the assumption to use.
- The data itself still waits for TPWD's site to be back.

**Handoff, round 2 (developer, 2026-11-29)**

Status stays **In progress, and stopped for the analyst (AC6)**:
tpwd.texas.gov still answered 503 at 20:20 UTC. The Texas A&M chart doesn't
give county values as text, so `ecoregions.json` isn't written and nothing was
traced from a map.

- **What the chart is.** nri.tamu.edu's material on this is one publication,
  "Wildlife Management as Agricultural Use for Property Tax Valuation in
  Texas" (Larry Redmon; 13 pages, updated 2017-09-22; page
  `https://nri.tamu.edu/publications/extension-publications/2017/wildlife-management-as-agricultural-use-for-property-tax-valuation-in-texas/`,
  PDF
  `https://nri.tamu.edu/media/2109/wildlife-management-as-agricultural-use-for-property-tax-valuation-in-tx_updated-9222017_tpwd-map.pdf`,
  retrieved 2026-11-29). The site's search for "minimum acreage", "wildlife
  valuation", "acreage", "wildlife use requirement" and "chart" finds nothing
  else with county values.
  - Its Figure 1 (p. 4) is a raster image (932 × 719 pixels): TPWD's map
    "Wildlife Appraisal Regions by County", with TPWD's logo. It colors
    each county by one of the 12 appraisal regions and repeats the
    Comptroller's range table. It has **no acreage per county**, and a
    county's region shows **only as a color**.
  - Its Table 1 (p. 5) gives the standard ranges per region, the same as the
    Comptroller's Exhibit 3: Trans Pecos 33.3–100; High Plains, Lower Gulf
    Prairies and Marshes, Rolling Plains, South Texas Plains and Western
    Edwards Plateau 25–50; Eastern Edwards Plateau and Cross Timbers and
    Prairies 14.3–20; Blackland Prairie, Post Oak Savannah, Pineywoods and
    Upper Gulf Prairies and Marshes 12.5–16.7. Table 2 (p. 6) gives the
    WMPA/ES ranges. It doesn't match the Comptroller's WMPA/ES column for
    Lower Gulf Prairies and Marshes (25 for 95%, where 95% is 20 acres), and
    it gives 94% for both ends of Western Edwards Plateau.
  - It says how a county's region was chosen (p. 3): "If a county is in more
    than one ecological region, the region that comprises the majority of
    the county is selected." And how a county's minimum is set (p. 5): the
    chief appraiser selects it from the region's range, and "Usually, the
    higher ratio and its corresponding acreage serves as the minimum acreage
    requirement among counties."
- **What that means:**
  - No source I could reach publishes a per-county minimum. Each appraisal
    district picks its own within the region's range, so a county value would
    be a guess (for example, assuming the upper end).
  - The county-to-region assignment exists only as map colors, in TPWD's map
    (here, the A&M PDF) and the Comptroller's Exhibit 3. Exhibit 3 has the
    county names as text, but not their regions.
  - So AC3's `minimumAcres` would be `null` for every county, and AC3's
    `ecoregions` can only come from TPWD's county lists, once TPWD is back.
- **For the analyst and the owner:**
  1. Is a county-to-region list read by eye from TPWD's map acceptable, as an
     exception to "don't trace counties from a map"? It would be 254 values
     checked by a second person, marked unverified. If not, the regions wait
     for a TPWD text source.
  2. Should the "minimum" be the region's range ("12.5 to 16.7 acres,
     depending on your appraisal district") instead of one county value?
     That changes S02-8's note, which names one value per county.
  3. Or should the per-county minimum wait for the districts themselves
     (CAD-5, CAD-6)?
- **Nothing else changed:** the parser and lookups from round 1 work for
  any of these answers.
- **QA's notes on the round 1 code, fixed (each with a test that failed
  first):**
  - **Ranges:** a verified whole-county minimum must now be inside the
    `minimumAcresRange` of every one of the county's ecoregions that has a
    range. Before, only per-ecoregion values were checked.
  - **`minimumAcresFor` with no ecoregion** returns the per-ecoregion value
    only when every one of the county's ecoregions has a value and they are
    all equal. When any ecoregion has none, its minimum is unknown, so the
    result is null with `needsEcoregion` true. Choosing that ecoregion then
    gives null, unless there is a whole-county value. (Before, equal values
    for some ecoregions were enough.)

**Analyst follow-up, round 2 (2026-11-29)**

The owner answered the round 2 questions on 2026-11-29:

1. No reading counties from TPWD's map. The file has no county list, and
   county suggestions wait for a text county-to-ecoregion list (Q81, section
   3).
2. Yes: the app shows the ecoregion's range, not one county value (Q82).
   S02-8's note and the shared labels say how.
3. The per-county figure stays with each appraisal district. The app doesn't
   hold one; district lookups are CAD-5 and CAD-6, later (Q83).

The owner also allowed the ecoregion names to come from the Comptroller's or
Texas A&M's documents while TPWD is unreachable, marked to re-check (Q84).
AC1 to AC8 and the notes are rewritten for this; AC9 is unchanged. The data
no longer waits for TPWD: build it from 96-354's Exhibit 3 and Q79's table.
The round 1 ranges fix and the `minimumAcresFor` fix above no longer apply,
since counties have no minimum.

**Handoff, round 3 (developer, 2026-11-30)**

- tpwd.texas.gov still answered 503 at 23:46 UTC on 2026-11-29, so every
  name comes from 96-354 with `recheck` true (Q84).
- Data: `app/assets/catalog/ecoregions.json`:
  - `version` 1, `updated` 2026-11-29;
  - one source, `comptroller_96_354`, the 96-354 PDF, `retrievedOn`
    2026-11-29;
  - 10 ecoregions, sorted by name, with Q79's keys;
  - no `counties` (Q81).
- **Rebuild** (folder outside the repository), from the repository root:
  ```
  curl -o <folder>/96-354.pdf https://comptroller.texas.gov/taxes/property-tax/docs/96-354.pdf
  pdftotext -layout <folder>/96-354.pdf <folder>/96-354.txt
  dart run tool/ecoregions/build_ecoregions.dart <folder> --retrieved-on=YYYY-MM-DD --updated=YYYY-MM-DD
  ```
  - `build_ecoregions.dart` uses only `dart:` libraries and reads two CSVs
    in `tool/ecoregions/`:
    - `exhibit3_ranges.csv`: Exhibit 3's standard ranges, read by hand,
      with PDF and printed page;
    - `ecoregions.csv`: Q79's table, with keys, names, the page each name
      was read on, regions and `part`.
  - It stops without writing if a range row isn't in the PDF's text as
    "<region> <min> <max>", a name isn't in the text, or an Exhibit 3
    region is unmapped. A test with 16.7 changed to 16.8 stopped it.
  - It validates its output with the app's `parseEcoregionData`.
  - Rerunning on the same text gives the same file.
- **Names with `recheck` true** (AC6): all 10, from 96-354, Exhibit 3
  (PDF page 9, printed page 7). Each is Q79's name as written there:
  - Blackland Prairie;
  - Cross Timbers and Prairies;
  - Edwards Plateau (Exhibit 3 has it only as "Edwards Plateau (Eastern)" and
    "(Western)");
  - Gulf Prairies and Marshes (only with "(Upper Coast)" and "(Lower
    Coast)");
  - High Plains;
  - Pineywoods;
  - Post Oak Savannah;
  - Rolling Plains;
  - South Texas Plains;
  - Trans Pecos.
  - For the re-check against TPWD: 96-354's Exhibit 4 list (PDF page 14)
    words several differently: "East Texas Pineywoods", "Gulf Coast Prairies
    and Marshes", "Blackland Prairies", "Trans-Pecos".
- **Q79's table as built** (AC6): every Exhibit 3 region is mapped, and every
  ecoregion has a range.
  - Blackland Prairie 12.5–16.7.
  - Cross Timbers and Prairies 14.3–20.
  - Edwards Plateau (Eastern) 14.3–20 "in the eastern part" and (Western)
    25–50 "in the western part".
  - Gulf Prairies and Marshes (Upper Coast) 12.5–16.7 "on the upper coast"
    and (Lower Coast) 25–50 "on the lower coast".
  - 12.5–16.7: Pineywoods, Post Oak Savannah.
  - 25–50: High Plains, Rolling Plains, South Texas Plains.
  - Trans Pecos 33.3–100.
  - The highest `max` is 100. The values match the Texas A&M Table 1, as
    round 2 found.
- Code: `app/lib/core/catalog/ecoregion_data.dart` follows the new shape.
  - `Ecoregion` has `recheck` and `minimumAcresRanges` (`MinimumAcresRange`:
    `region`, `part`, `min`, `max`, `source`).
  - `counties` is optional, and `CountyEcoregions` has only `fips` and
    `ecoregions`. A county with `minimumAcres` is refused.
  - New lookups `minimumAcresRangesFor` and `highestMinimumAcresMax`.
  - `MinimumAcres`, `minimumAcresFor`, `needsEcoregion` and `AcreageRange`
    are gone. `ecoregionsForCounty` and `matchName` stay.
  - The parser checks everything in AC5. A name with `recheck` false must
    come from a `https://tpwd.texas.gov/` source.
- Tests (24):
  - `app/test/core/catalog/ecoregion_data_test.dart` (16 unit: AC4, AC5,
    AC8, on fixtures), rewritten for the new criteria;
  - `ecoregion_data_bundled_test.dart` (4 unit: AC1–AC4 and AC6 on the
    bundled file, with Q79's table embedded);
  - `ecoregion_data_provider_test.dart` (2 widget: AC9's bundled load
    through `rootBundle`, and the malformed asset);
  - `pure_dart_parsers_test.dart` still guards the parser's imports.
- `test/support/fixture_ecoregions.dart` has the new shape: Blackland
  Prairies, Edwards Plateau (two ranges), South Texas Plains and
  Trans-Pecos, plus a county list the app must ignore.
- AC7 is QA's manual check against 96-354 and the A&M publication.

**QA (2026-11-30, round 4)**

- **Done** at commit `ad888db`. AC1 to AC9 pass.
- AC7, with network access: QA downloaded 96-354 itself, rendered Exhibit 3
  (PDF page 9, printed page 7) and read both columns. Every range and
  region name in the file is Exhibit 3's standard range, never the WMPA/ES
  one. The Texas A&M publication's Table 1 (p. 5) gives the same twelve.
  Each name is written as in Exhibit 3, and its source is 96-354 with
  `recheck` true.
- `build_ecoregions.dart` on QA's own `pdftotext` output writes a file
  byte-identical to `ecoregions.json`. It refused 20 of 23 wrong inputs;
  a free-text `part`, a region mapped twice and a region name cut short at
  its start were written, and the bundled tests would catch each
  (observation 33, a suggestion).
- **tpwd.texas.gov answers again:** HTTP 200 for the home page, the
  agricultural land page and the PWD 885-W7000 PDF at 01:26 UTC on
  2026-11-30. The names can now be re-checked as the notes say
  (observation 34: that page writes "Trans-Pecos"; the other names match as
  written there).
- QA tests: `app/test/core/catalog/ecoregion_data_qa_test.dart`. Details
  are in `docs/qa/sprint-02-report.md`.

**Follow-up: TPWD names re-checked (Q84) and the build script hardened
(observation 33) (developer, 2026-11-30)**

- **Names.** Each name was checked against TPWD's planning guidelines (the
  cover page of each complete PDF, retrieved 2026-11-30 with
  `tool/catalog/fetch_tpwd.dart`).
  - Nine are confirmed as written, keys unchanged (Q79).
  - **"Trans Pecos" becomes "Trans-Pecos"**, TPWD's spelling. Exhibit 3's
    region keeps the Comptroller's "Trans Pecos".
  - "Blackland Prairie" stays: TPWD's cover writes it so, and its text uses
    it 26 times to "Blackland Prairies" 13 times.
  - "Cross Timbers and Prairies" stays: TPWD's text uses "and" 27 times to
    "&" 8 times (EP/XT PDF p. 4).
  - Each ecoregion now has `recheck` false, its TPWD guideline as
    `source`, and that ecoregion's guideline page as `guidelinesUrl`.
  - The file lists the seven TPWD guidelines as sources, beside 96-354 for
    the ranges. `updated` and the retrieval dates are 2026-11-30.
  - D02-8's fix means a saved `trans_pecos` with the old name shows and
    saves "Trans-Pecos".
- **Inputs.**
  - New `tool/ecoregions/tpwd_guidelines.csv` lists each guideline: id,
    name, PDF and page.
  - `ecoregions.csv` gives each name's TPWD source and PDF page.
  - Build:
    `dart run tool/ecoregions/build_ecoregions.dart <folder>
    --retrieved-on=2026-11-30 --tpwd=<tpwd-folder> --updated=2026-11-30`.
    It checks each TPWD name on its page of the guideline's text.
- **Counties by ecoregion.** No TPWD text lists them. The guidelines name
  counties only in passing. TPWD's `WLAppraisalRegions_MinAcreage.pdf` is
  the Exhibit 3 map, with county names as map labels, not a list (Q81). So
  there are still no county suggestions.
- **Observation 33.** The script now refuses each of these, listing every
  problem before it stops:
  - a `part` that isn't one of AC3's four, or that doesn't fit the number
    of ranges (one range has none; two each have their own);
  - a region given to two ecoregions, or to none;
  - a region name cut short at its start. The text before an Exhibit 3
    match must be empty, end with ")" or end with a known region name, so
    "Texas Plains" (after "South") isn't found;
  - an unreadable value, such as a `max` of "abc". This is a problem in the
    list, not a stack trace.

  Each case was tried on a copy of the CSVs, and each stopped the build
  with its message. The CSV reader also takes quoted fields.
- **Tests changed:**
  - `ecoregion_data_bundled_test.dart`: TPWD names, `recheck` false,
    `guidelinesUrl`, the new date.
  - QA's `ecoregion_data_qa_test.dart`:
    - the eight sources and the new dates;
    - Trans-Pecos's region differs from its name;
    - "Trans-Pecos" now matches, and "Trans Pecos" doesn't;
    - the CSVs' name sources;
    - the source-based malformed-file cases use the first source.
  - QA's round 4 `ecoregion_list_recheck_qa_test.dart` and both
    `minimum_acreage_note_qa_test.dart`: "Trans-Pecos" instead of "Trans
    Pecos". The "other wording" case is now 96-354's "Trans Pecos".
  - Each change is commented in the file.

**QA (2026-11-30, round 6b)**

- **Done** at commit `89c3a9d`. AC1 to AC9 pass.
- **Names (Q84).** QA read the agricultural land page's list and the
  cover of each of TPWD's seven complete guidelines, in its own downloads.
  - All ten names are written there as in the file. Cross Timbers is
    "Cross Timbers & Prairies" on the cover, but "Cross Timbers and
    Prairies Ecological Region" on page 4, where the CSV points, and it
    is mostly "and" in the text.
  - "Trans-Pecos" is TPWD's spelling. Exhibit 3's region keeps "Trans
    Pecos".
  - Each name has `recheck` false, its guideline as `source` and that
    guideline's page as `guidelinesUrl`.
- **Keys unchanged (Q79).** The ten keys are round 4's, in the same order.
  The diff of `ecoregions.json` changes only names, sources, `recheck`,
  `guidelinesUrl` and dates.
- **Rebuild.** `build_ecoregions.dart` on QA's own downloads writes a file
  byte-identical to `ecoregions.json`.
- **Observation 33 is fixed.** The four cases now stop the build with a
  message:
  - a free-text `part`;
  - a region given to two ecoregions;
  - a region cut short at its start;
  - a `max` of "abc".
- Nine other wrong inputs stop it too. Left over (observation 60, a
  suggestion): a `name_pdf_page` of 0 stops with a stack trace, and a name
  cut short ("Pecos") or a changed key is written. The bundled tests catch
  both.
- QA tests: `app/test/core/catalog/ecoregion_names_tpwd_qa_test.dart`.
  Details are in `docs/qa/sprint-02-report.md` ("Round 6b").

---

### S02-3 Check the starter catalog against TPWD's guidelines, with reference links

Status: Done
Traces: Domain background (the starter catalog's wording "must be checked against the current TPWD guidelines before release"), SCH-2, IMP-3, Risks ("Catalog kept as data with a source and date. Check against TPWD yearly."); answers Sprint 1's Q7 where TPWD gives an answer; reference links are the owner's request of 2026-11-29 (CatalogPractice's guidance in the data model; Q47)

Data story. tpwd.texas.gov can now be reached from the cloud environment. While
reading TPWD's material for the check, the developer also records each
practice's reference links, which S02-4 shows as "Learn more".

**Acceptance criteria**

1. Given `docs/catalog/practices-review.md`, then it lists each TPWD document
   consulted (title, URL and retrieved-on date), and has one row per catalog
   practice (49). Each row gives the key, name, current unit, window and
   frequency, the TPWD source (document, page or section, or "Not found") and a
   finding: "Matches", "Changed: <what>" or "No TPWD default". A "No TPWD
   default" finding gives a one-line reason. [manual]
2. Given the review, then these rules held:
   - keys never change and no practice is removed;
   - a name may change to TPWD's wording;
   - a unit, window or frequency of the 38 practices outside the requirements'
     seasonal calendar changes only when TPWD states it in a way that applies
     statewide. If it varies by ecoregion, the default stays and the variation
     is noted. [manual]
3. Given one of the 11 seasonal calendar practices (S01-3 AC4) where TPWD
   differs, then the catalog keeps the requirements' window, and the review
   lists the difference under "Differences from the requirements' seasonal
   calendar" for the owner (Q34). Practices TPWD describes that the catalog
   lacks are listed under "Candidates to add" and are not added this sprint.
   [manual]
4. Given `app/assets/catalog/practices.json`, then:
   - `version` is 2 and `updated` is the date of the check;
   - `source` names the TPWD documents with their URLs and retrieved-on date,
     and says to check again yearly;
   - every practice with a TPWD source has `tpwdRef`, e.g. "Edwards Plateau
     guidelines, p. 14";
   - every changed value matches the review.
   A QA script compares the file with the review table field by field. [unit
   for the file, manual for the comparison]
5. Given `parseCatalog`, then an optional `tpwdRef` must be a non-empty, trimmed
   string. An empty, padded or non-string value throws a `FormatException` in
   S01-3's message format. [unit]
6. Given the S01-3 tests, then they are updated to the new version, date and
   values. AC2's counts and AC4's calendar windows stay as they are. [unit]
7. Given a practice added to a plan from the version 1 catalog, when the version
   2 catalog loads, then the planned practice keeps its own unit, window and
   frequency. Catalog changes only affect practices added later. [unit]

Reference links

8. Given `practices.json`, then every practice has `references`: one to three
   links. Each link has:
   - a `title`: TPWD's title for the page or document, at most 100 characters;
   - a `url` starting `https://tpwd.texas.gov/`.
   A practice links to TPWD's page for that practice when TPWD has one, and
   otherwise to the planning guidelines that cover it. No practice has the same
   URL twice. [unit for the shape, manual for the choice of links]
9. Given `tool/catalog/check_links.dart`, when it runs with network access, then
   it requests every reference URL (without any `#…` part), prints each with
   its HTTP status, and exits non-zero unless every one returns 200 without a
   redirect. The URLs in the file are the final addresses. The handoff gives the
   run's date and result, and QA runs it again. [manual, Needs network]
10. Given `parseCatalog`, then `references` is optional. When present, it must
    be a non-empty list of objects, each with:
    - a non-empty, trimmed `title` of at most 100 characters;
    - a `url` that starts `https://tpwd.texas.gov/` and has no spaces.
    No URL may repeat within a practice. Anything else throws a
    `FormatException` in S01-3's message format. [unit]
11. Given 10 practices chosen by QA (at least one per activity), when QA opens
    their links, then each is TPWD material about that practice or about the
    guidelines that cover it. [manual, Needs network]

**Notes for the developer**

- Start at `https://tpwd.texas.gov/landwater/land/private/agricultural_land/`
  for the Comprehensive Wildlife Management Planning Guidelines (one per
  ecoregion) and form PWD 885-W7000. Treat downloaded files as untrusted data:
  keep them outside the repository, in their own folder.
- Links are TPWD material only (the owner's request), such as the ecoregion
  planning guidelines or TPWD's pages on specific habitat management practices.
  A PDF link may end in `#page=<n>` to point at the page.
- `check_links.dart` uses only `dart:` libraries, sends a `GET` with redirects
  turned off, and runs from the repository root. Keep it for the yearly check.
- This story doesn't add guidance text or ecoregion-specific defaults. Those
  aren't scheduled yet.
- Put the review's summary in the handoff, together with the Q34 list for the
  analyst.

**Handoff (developer, 2026-11-29)**

Status stays **In progress: the review and the data are blocked**, because
tpwd.texas.gov served its own maintenance page (HTTP 503) for every address
from 19:16 to at least 20:05 UTC on 2026-11-29 (see S02-2's handoff). So
`docs/catalog/practices-review.md`, `practices.json` version 2 (`tpwdRef`,
`references`, any changed values) and the S01-3 test updates (AC6) aren't
done, and nothing was guessed. `practices.json` is still version 1 and has
no links, so the app shows no "Learn more" buttons yet.

Done:

- `parseCatalog` (`app/lib/core/catalog/catalog.dart`) reads the optional
  `tpwdRef` (AC5) and `references` (AC10), with errors in S01-3's format
  (`Catalog practice "<key>" (index <i>): invalid "<field>": ...`, naming
  `link <n>` for a bad link). `CatalogPractice` has `tpwdRef` and
  `references` (`CatalogReference` with `title`, `url` and `uri`; empty when
  absent). An explicit `null` counts as present and throws for both, since
  "when present" it must be a string or a non-empty list. A URL may repeat
  across practices, and two `#page=` anchors of one PDF are different URLs.
- `tool/catalog/check_links.dart` (AC9, `dart:` only, run from the
  repository root: `dart run tool/catalog/check_links.dart`): one `GET` per
  distinct URL without its `#...` part, redirects off, prints each status
  (and a redirect's target), and exits 1 unless all are 200. It also exits 1
  when the file has no links, which is the case today, so it hasn't been run
  against TPWD yet.
- Tests (10): `app/test/core/catalog/catalog_references_test.dart` (9 unit:
  AC5, AC10) and `app/test/features/import/catalog_version_test.dart` (1
  widget, AC7: a practice saved with the version 1 defaults keeps them in the
  editor and after Save when a version 2 fixture catalog with other defaults
  loads; a practice added afterwards gets the version 2 defaults).

Still to do when TPWD is back: read the guidelines and PWD 885-W7000, write
the review, version 2 of `practices.json` with `tpwdRef` and one to three
`references` per practice, run `check_links.dart`, update the S01-3 tests to
the new version, date and values (AC6), and add the bundled-file test for
AC8 (every practice has one to three links).

Round 2 (2026-11-29): tpwd.texas.gov still served its maintenance page (503)
at 20:20 UTC, so nothing changed here and the story stays In progress.

**Handoff, round 3 (developer, 2026-11-30)**

tpwd.texas.gov answered 200 again, so the review and the data are done.

- **Fetching and reading TPWD** (untrusted, saved outside the repository):
  - `tool/catalog/fetch_tpwd.dart` downloads the list in
    `tool/catalog/tpwd_sources.txt`, from tpwd.texas.gov only:
    - redirects are reported, not followed;
    - at most 80 MB a file;
    - file names come from the URL;
    - it writes `index.tsv` and `retrieved-on.txt`.
  - `tool/catalog/extract_tpwd.dart` writes text: HTML without its tags,
    with each page's links; PDFs through `pdftotext -layout` as a separate
    process, with `=== page n ===` markers.
  - Both use only `dart:` libraries and run nothing they download.
  - The 2026-11-30 run fetched 32 files, all 200: the agricultural appraisal
    page, the seven guideline pages and their complete PDFs, EP/XT's seven
    Appendix A PDFs and Appendices L, N, O, P, Q and S, Pineywoods'
    Appendix A Habitat Control, PWD-885, TPWD's appraisal-regions map and
    "Wild Pigs".
- **The review** is `docs/catalog/practices-review.md` (AC1–AC3): the
  documents with their URLs and retrieval date, the method, and 49 rows
  (key, name, unit, window, frequency, TPWD source, finding).
  - 13 Matches, 4 Changed, 32 No TPWD default.
  - Appendix A mostly gives intensities (for example "10% of the area or 10
    acres annually"), not windows. Those are noted and no defaults change.
  - No names or keys changed, and nothing was removed.
- **Version 2 changes** (each stated the same way in all seven guidelines,
  or on PWD-885, which is statewide):
  - `cowbird_control` window Jan–Dec to **Mar–May**: traps "operated from
    March 1 to May 31 ONLY";
  - `browse_surveys` window Jan–Dec to **Dec–Feb**: "Annually (normally
    during the winter)", with winter taken as Dec–Feb;
  - `stand_counts` frequency Once to **5 times a year**: PWD-885, "5 one
    hour counts per stand required";
  - `daylight_herd_composition` frequency Once to **3 times a year**:
    transects "run at least 3 times".
- **Differences from the requirements' seasonal calendar, for the owner
  (Q34).** The catalog keeps the requirements' windows; the review quotes
  TPWD for each:
  - **Prescribed burning (Dec–Mar):** TPWD sets no window; each plan gives
    its burn dates. The guidelines also describe late-summer burns, which
    fall outside Dec–Mar. EP/XT says to avoid June and early July, and in
    prairie-chicken habitat (GPM) to finish by late February.
  - **Warm-season food plots (Mar–May):** Appendix N (central Texas) says
    "Most plantings should be made after April 15th", and some peas can go
    into mid-summer.
  - **Spotlight counts (Aug–Oct):** each guideline's yearly census period
    differs:
    - EP/XT: Aug 1–Oct 15;
    - GPM: Aug 15 to bow season;
    - HPRP, PW, POBL and STX: Aug 1–Sep 15;
    - TP: late Aug–Oct, plus January post-season counts.
    Appendix L says Aug–early Oct.
  - **Game-camera survey (Aug–Sep):** TPWD gives no window for cameras. The
    census periods above run into October in EP/XT, GPM and TP.
  - TPWD gives no window to compare for brush management, pre-fawning
    predator control, feral hogs (no season, which fits Jan–Dec), water
    source checks, nest boxes or harvest records.
  - Cool-season food plots match TPWD: "September and October".
- **`practices.json` version 2** (AC4, AC8):
  - `updated` 2026-11-30. `source` names the guidelines, Appendix A and
    PWD-885 with their URLs and retrieval date, and says to check again
    yearly.
  - Every practice has a `tpwdRef`, e.g. `Edwards Plateau and Cross
    Timbers & Prairies guidelines, Appendix A: Habitat Control, p. 2
    ("Prescribed Burning")`.
  - Every practice has two or three links:
    - first, the EP/XT Appendix A section that covers it (`#page=n`), or
      TPWD's own page or appendix where there is one (Wild Pigs, Appendices
      L, N, O, P, Q and S, PWD-885, Pineywoods' Timber Management);
    - then the agricultural appraisal page, which lists every ecoregion's
      guidelines.
  - TPWD has no statewide edition, so the first link is EP/XT's. Links
    chosen by the property's ecoregion would be an ecoregion-specific
    default, which this story leaves out.
- **`check_links.dart`** (AC9), run on 2026-11-30 from the repository root:
  18 distinct URLs, 18 OK (200, no redirect), exit 0.
- **"Learn more" and the catalog window advice:**
  - With links in the data, S02-4's info buttons and "Learn more" show for
    every practice.
  - S02-19 AC9's advice becomes sourced advice ("Source: <first link's
    title>").
  - Its text changes for the sourced case. "Default timing from the app's
    starter catalog. See TPWD's guidance on this practice, and use the
    window your plan gives, if it gives one." doesn't claim TPWD set the
    window, which it mostly doesn't.
  - AC9 gives no wording for this case; the analyst may want to confirm it.
  - Practices without a source keep AC9's Recommendation text.
- **Tests:**
  - `catalog_test.dart` (AC6): version 2, the date, and the four changed
    values. AC5's "Jan–Dec" check now leaves out TPWD's two statewide
    windows. AC2's counts and AC4's calendar windows are unchanged.
  - QA's `catalog_qa_test.dart`:
    - the practice fields now include `tpwdRef` and `references`;
    - `browse_surveys` is a fourth wrapping window.
  - QA's `learn_more_qa_test.dart`: the "today's data has no links" test
    becomes "every practice has links, and they show". Each change is
    commented in the file.
  - New `catalog_tpwd_test.dart` (7 unit):
    - AC4: version, source and `tpwdRef`, and the four changes;
    - AC1/AC4: the review's table agrees with the file field by field;
    - AC3: the calendar windows are kept;
    - AC8: one to three links, titles of at most 100 characters,
      tpwd.texas.gov URLs, no repeats, and a specific first link.
  - `advice_sources_test.dart`: AC9's no-link test uses the catalog without
    TPWD sources. A new test checks the bundled "Prescribed burning" cites
    its section with the sourced wording. `advice_test.dart` is updated for
    that wording.
- **Manual:** AC11 (QA opens 10 practices' links) and QA's own
  `check_links.dart` run.

**QA (2026-11-30, round 6b)**

- **Done** at commit `89c3a9d`. AC1 to AC11 pass. D02-30 (minor,
  non-blocking) is open for the developer: the review cites one page
  wrongly and overstates one quote.
- QA downloaded TPWD's material itself (32 files, all HTTP 200 with no
  redirect, kept outside the repository) and checked the review against
  it:
  - every practice's heading is on the page its first link opens (all 49);
  - the quotes for the four changes and the differences list are in
    TPWD's text on the pages given, except D02-30.
- **The four changed defaults match the TPWD pages they cite:**
  - cowbird trapping "from March 1 to May 31 ONLY", in all seven
    guidelines and Appendix Q, p. 3;
  - browse surveys "Annually (normally during the winter)", in all seven
    (Dec–Feb is the developer's reading of "winter"; observation 61, for
    the owner with Q34);
  - PWD-885, p. 9: "5 one hour counts per stand required";
  - transects "run at least 3 times", in all seven.
- **The requirements' windows are kept.** Against version 1, only those
  two windows and two frequencies changed. No key, name, activity or unit
  changed, and no practice was removed. The 11 calendar windows are
  unchanged. TPWD's differences are listed for the owner (Q34): prescribed
  burning, warm-season food plots, spotlight counts and the game-camera
  survey.
- **AC11:** QA opened the links of 13 practices, at least one per
  activity. Each is TPWD material on that practice.
- **AC9:** QA ran `check_links.dart` at 03:46 UTC: 18 URLs, 18 OK, exit 0.
  It also exited 1 on a scratch catalog with a 301 and a 404.
- QA tests: `app/test/core/catalog/catalog_tpwd_qa_test.dart` (one test
  skipped for D02-30) and `app/test/features/import/catalog_version_qa_test.dart`
  (AC7 with the real catalogs). Details are in `docs/qa/sprint-02-report.md`
  ("Round 6b").

**QA (2026-11-30, round 7): D02-30 Fixed**

- The review now cites fire ant control's "during spring-fall" as EP/XT
  p. 121 (Appendix J), and says the "at least 100 observations" option is
  in six guidelines (all but HPRP). QA's D02-30 test is no longer skipped
  and passes. S02-3 stays Done.

---

### S02-4 "Learn more" links in the catalog picker and practice editor

Status: Done
Traces: CatalogPractice guidance (data model), Domain background (TPWD's planning guidelines), NFR-2 (the app works offline and says when a link can't open); the owner's request of 2026-11-29 (Q47)

As a landowner, I want to read TPWD's guidance on a practice while I choose or
edit it, so that I enter it the way TPWD expects.

**Acceptance criteria**

1. Given "Add from catalog" (S01-9 AC2), then each practice with references has
   an icon button (`Icons.info_outline`) with the tooltip "Learn more about
   <name>", beside the "Added" label when that shows. Tapping it doesn't open
   the editor. [widget]
2. Given a practice with one reference, when the button is tapped, then
   `LinkOpener.open` is called with its URL. Given two or more, then a bottom
   sheet "Learn more about <name>" lists each link's title with the subtitle
   "tpwd.texas.gov", and tapping one opens it. [widget, with a fake opener]
3. Given the practice editor for a practice from the catalog (new, or saved with
   a `catalogKey`), then a section "Learn more" above "Delete practice" lists
   one link per reference, labelled with its title and an `Icons.open_in_new`
   icon. A custom practice, or a catalog key the loaded catalog doesn't have,
   shows no section. [widget]
4. Given the phone is offline (a fake `NetworkCheck` says so), when a link is
   tapped, then nothing is launched. A snackbar says "You're offline. Connect to
   the internet to open this link." with the action "Copy link", which copies
   the URL to the clipboard and shows "Link copied". [widget]
5. Given the phone is online, then the link opens in the browser (`launchUrl`
   with `LaunchMode.externalApplication`). If it can't be launched, a snackbar
   says "No app on this phone can open web links." [widget, with a fake
   launcher]
6. Given `NetworkCheck.isOnline(url)` (the `dart:io` implementation), then it is
   true when the URL's host gives any HTTP response within 5 seconds, and false
   on a connection error or a timeout. Test it against a local `HttpServer` and
   against a closed port. [unit]
7. Given the catalog picker and the editor with links, then both pass
   `androidTapTargetGuideline` and `textContrastGuideline` in both themes.
   [widget]
8. Given a phone in airplane mode, when "Learn more" is tapped, then the offline
   message shows. With a connection, the TPWD page opens in the browser.
   [manual, Needs device]

**Notes for the developer**

- Add `url_launcher` with `flutter pub add url_launcher` (in CLAUDE.md; Q23).
  Follow its Android setup (`<queries>` for `https` links) if the installed
  version needs it.
- `core/data/link_opener.dart`: the `LinkOpener` interface
  (`Future<LinkOpenResult> open(Uri url)`, with the results `opened`, `offline`
  and `noApp`) and the implementation, which asks `NetworkCheck` first.
- `core/data/network_check.dart`: the interface and the `dart:io`
  implementation, an HTTP `HEAD` to the URL's origin with a 5-second timeout.
  It needs no package (Q43).
- Providers for both, so tests can fake them. A shared
  `openLink(context, ref, url)` shows the AC4 and AC5 snackbars. Sprint 3's
  S03-1 reuses it for district websites.
- The editor looks up the practice by `catalogKey` in `catalogProvider`. While
  the catalog is loading or has failed, the section is hidden.
- The network check sends one request, only when a link is tapped, and only to
  the link's own host (NFR-7: no analytics).

**Handoff (developer, 2026-11-29)**

- Package: `url_launcher` 6.3.3 (`flutter pub add url_launcher`; approved,
  Q23). No other new package.
- Android (`app/android/app/src/main/AndroidManifest.xml`):
  - added `android.permission.INTERNET`. Flutter only puts it in the debug
    and profile manifests, so without it the network check would always fail,
    and say "offline", in a release build;
  - added a `<queries>` entry for `VIEW` `https`. The app never calls
    `canLaunchUrl`, so it isn't strictly needed, but it keeps browsers
    visible on Android 11+ if S03-1 checks before launching.
- Code:
  - `app/lib/core/data/network_check.dart`: `NetworkCheck` and
    `HttpNetworkCheck`, one `HEAD` to the URL's origin (`scheme://host:port/`)
    with redirects off and a 5-second limit on the whole check. Any HTTP
    status (404, 503, a redirect) counts as online; a connection, TLS or
    timeout error counts as offline.
  - `app/lib/core/data/link_opener.dart`: `LinkOpenResult` (`opened`,
    `offline`, `noApp`), `LinkOpener`, the `UrlLauncher` typedef and
    `BrowserLinkOpener`, which checks the network, then calls
    `launchUrl(url, mode: LaunchMode.externalApplication)`. A `false` result
    or a `PlatformException` gives `noApp`.
  - `app/lib/core/data/providers.dart`: `networkCheckProvider`,
    `urlLauncherProvider` (`launchUrl`) and `linkOpenerProvider`.
  - `app/lib/features/links/open_link.dart`: the shared
    `openLink(context, ref, url)` with the AC4 and AC5 snackbars (texts in
    `LinkMessages`), for S03-1 to reuse.
  - `app/lib/features/links/learn_more.dart`: `LearnMoreButton` and
    `showLearnMore` (one link opens at once; two or more open the sheet, which
    closes before the link opens, so a message shows on the screen, not
    behind the sheet), and `LearnMoreSection` for the editor.
  - `catalog_picker_screen.dart`: the button sits after "Added" in the row's
    trailing area; `practice_editor_screen.dart`: the section sits above
    "Delete practice" (at the end of the form for a new practice). The
    section uses the saved practice's `catalogKey`, or the catalog entry's
    key for a new one, and hides for a custom practice, an unknown key, or a
    catalog that is loading or has failed.
- Tests (24):
  - `app/test/core/data/network_check_test.dart` (7 unit, AC6): a local
    `HttpServer` answering 404, 503 or a redirect (one `HEAD /` each,
    redirect not followed), a slow answer within the limit, a closed port,
    a socket that never answers (300 ms limit), and a URL with no host.
  - `app/test/core/data/link_opener_test.dart` (4 unit, AC4, AC5).
  - `app/test/features/links/learn_more_test.dart` (13 widget, AC1–AC5,
    AC7 in both themes, including the links sheet). They use a fixture
    catalog (the bundled one with fixture links on prescribed burning and
    brush management), because the bundled catalog has no links until S02-3.
  - `app/test/support/test_app.dart`: `TestApp` now always fakes the
    network check and the URL launcher (`app.network`, `app.launcher`), so
    no widget test can reach the network, and takes optional `catalog` and
    `linkOpener` (`FakeLinkOpener`).
- How to verify: `flutter test test/core/data/network_check_test.dart
  test/core/data/link_opener_test.dart test/features/links/` from `app/`.
- Depends on S02-3 for real links: today's `practices.json` has none, so the
  app shows no "Learn more" button or section yet. AC8 (manual, device) can
  only be checked once S02-3's links are in.

**QA (2026-11-29)**

- Done. AC1–AC7 pass, at commit `5d32b0f`, with fixture links, since the
  bundled catalog has none until S02-3.
- AC8 is `Needs device`: airplane mode and a real browser can't be shown in
  a widget test, and the app shows no "Learn more" until S02-3's links are
  in. The steps are in the report's "Owner's device checklist for S02-4
  AC8".
- No defects. Observations for S03-1, which reuses `openLink`:
  - `HttpNetworkCheck` throws an `ArgumentError` instead of returning
    false for a non-HTTP scheme, which no link can have today;
  - the `<queries>` entry covers `https` only, and 232 district websites
    are `http://`.
- QA tests: `app/test/core/data/network_check_qa_test.dart` and
  `app/test/features/links/learn_more_qa_test.dart`. Details are in
  `docs/qa/sprint-02-report.md`.

**Follow-up (developer, 2026-11-29), from QA's notes**

- `HttpNetworkCheck.isOnline` returns false for any scheme other than http
  and https (`mailto:`, `tel:`, `ftp:`, `file:`). It used to throw an
  `ArgumentError`. New test: `S02-4 AC6: a URL that isn't http or https
  is offline, without throwing` (it failed before the fix).
- 232 district websites are `http://`. Nothing in the app calls
  `canLaunchUrl`, and a new test, `S02-4: no code calls canLaunchUrl, ...`,
  guards that. The manifest's `<queries>` now lists `VIEW` for `http` as
  well as `https`, in case a later story checks first.
- From QA's round 2 observation, for S03-1: `BrowserLinkOpener` now runs
  the network check only for http and https links, so a `tel:` or
  `mailto:` link opens without one instead of saying "You're offline". New
  test, which failed first: `S02-4 (QA observation): a tel: link opens
  without a network check, even offline`.

**QA (2026-11-29, round 2): follow-up confirmed**

- At `2e28678`: `isOnline` returns false for any scheme other than http
  and https (read, and `S02-4 AC6: a URL that isn't http or https is
  offline, without throwing` passes). `S02-4: no code calls canLaunchUrl, ...`
  scans `lib/` and the manifest. The parsed manifest has `VIEW` queries for
  `https` and `http`. Observations 10 and 11 in the report are resolved. The
  story stays Done.
- Note for S03-1: a `tel:` or `mailto:` link sent through `openLink` would
  now say "You're offline". The district's phone should open without the
  network check.

---

### S02-5 Schema v2: migration, entry change history, plan documents and new columns

Status: Done
Traces: LOG-9 (records who changed what, and when), USR-6, PLN-3 (attachments stored with each plan version), PLN-7 (data for edit drafts), PLN-1 and CAD-1 (property fields), CAD-3 (ecoregion key), PLN-2 (preparer), CAD-2 and SCH-7 (report fields), SCH-6 and SCH-8 (reminder table), NFR-4

**Changed after Done (foundations review, 2026-11-30):** AC6's last sentence is
replaced by S02-12 AC17: `changes` rows are written for `start_date` and
`end_date` only, not `plan_version_id`, which is derived (F4, D7). The story
stays Done; the rework and its tests are part of S02-12.

Plumbing story. All of the sprint's schema changes go in one migration, so the
database moves from version 1 to 2 once. The `reminders` table and the report
columns stay here, although the stories that use them moved to Sprint 3 (S03-1
to S03-5, Q46).

**Acceptance criteria**

1. Given a new in-memory database, when it opens, then `schemaVersion` is 2 and:
   - the new tables `changes`, `reminders` and `plan_documents` exist with the
     common columns;
   - `properties` has `county_fips`, `appraisal_district_website`,
     `appraisal_district_phone`, `appraisal_district_address`, `ecoregion_key`,
     `report_required`, `report_due_month` and `report_due_day`;
   - `plan_versions` has `based_on_version_id` and `prepared_by_owner`, and no
     longer has `source_document_id`.
   (This replaces S01-6 AC1's `schemaVersion` 1.) [unit]
2. Given a version 1 database file, built from the committed v1 schema dump,
   holding:
   - a property;
   - an active plan with 2 practices and a source document;
   - a deleted draft with its own document;
   - 3 entries and 1 completion;
   - the `currentUserId` setting;
   when version 2 code opens it, then:
   - every row and value is unchanged, except that each version's
     `source_document_id` is now a `plan_documents` row with `position` 1;
     that row copies the version's `created_*`, `updated_*` and `deleted_at`
     values;
   - the new columns are null, except `report_required` (`unknown`) and
     `prepared_by_owner` (false);
   - drift's schema verifier finds the migrated schema equal to a new version 2
     schema. [unit]
3. Given a property row, when it is written with `report_required` set to
   `maybe`, then it fails. When it is written with only one of
   `report_due_month` and `report_due_day` set, then it fails. Month and day
   (2, 29) and (12, 31) pass. (2, 30), (4, 31), (13, 1) and (1, 0) fail.
   `county_fips` `48299` passes, and `48A01`, `4829` and `47001` fail. A plan
   version with `prepared_by_owner` true and a `preparer` text fails, and a
   `plan_documents` row with `position` 0 fails. [unit]
4. Given a property, when it is updated with county "Llano County", fips
   "48299", a website, phone and address, ecoregion "<name>" with its key,
   `ReportRequirement.required` and a due date of 4/30, then every value reads
   back as saved, and `report_required` holds the text `required`. [unit]
5. Given an entry with amount 12.5 and no notes, when
   `LogEntryRepository.update(id, fields)` runs an hour later with amount 15
   and notes "Second pass", then:
   - the row has the new values;
   - `updatedAt` and `updatedBy` are stamped, and `createdAt` and `createdBy`
     are unchanged;
   - exactly two `changes` rows exist, each with `table_name` `log_entries` and
     the entry's `row_id`:
     - field `amount`, `old_value` `12.5`, `new_value` `15.0` (Dart's
       `jsonEncode` of a double);
     - field `notes`, `old_value` SQL NULL, `new_value` `"Second pass"` (JSON
       text, quotes included);
   - both `changes` rows have `created_at` equal to the clock's time and
     `created_by` equal to the current user;
   - all of this is written in one transaction. [unit]
6. Given versions v1 (to 2026-06-30) and v2 (from 2026-07-01) and an entry dated
   2026-06-15 under v1, when the update moves its start and end dates to
   2026-07-15, then `plan_version_id` becomes v2's id (PLN-9). `changes` rows are
   written for `start_date` (`"2026-06-15"` → `"2026-07-15"`), `end_date` and
   `plan_version_id`. [unit]
7. Given an update whose fields equal the stored ones, then nothing is written:
   `updatedAt` is unchanged and there are no `changes` rows. [unit]
8. Given an entry, when `softDelete(id)` runs, then `deletedAt` is set, and one
   `changes` row has field `deleted_at`, `old_value` NULL and `new_value` the
   UTC timestamp as a JSON string with milliseconds. A second `softDelete`
   writes nothing. `getEntry(id)` and `watchEntry(id)` return null for a
   deleted entry. [unit]
9. Given `ReminderRepository`, when a custom weekly reminder "Fill feeders" on
   Monday and Thursday at 07:00 is added, updated and soft-deleted, then:
   - `ownerId` defaults to the current user;
   - `watchForProperty(propertyId, ownerId)` returns only that owner's reminders
     that are not deleted, oldest `createdAt` first.
   These inputs each throw an `ArgumentError` before anything is written:
   - weekly with no weekdays, or with weekday 8;
   - monthly with day 32;
   - a time of 1440 minutes;
   - neither a practice key nor a title. [unit]
10. Given the repositories, then no code path updates or deletes a `changes`
    row (it is append-only). Check by reading the code and by a test that
    updates an entry twice and finds 2 rows per changed field. [unit]
11. Given `PlanDocumentRepository`, then:
    - `documentsFor(versionId)` and `watchDocumentsFor(versionId)` return the
      linked files ordered by `position`, leaving out deleted links and
      documents;
    - one version can link documents and page photos together: a PDF, a JPEG
      and a DOCX linked in that order come back in that order, and `move`
      puts the DOCX first;
    - `link` (one file or several, appended after the last), `unlink` and
      `move` keep positions 1 to n with no gaps, in one transaction;
    - two versions can link the same document;
    - `releaseIfUnlinked(documentId)` soft-deletes a document that no version or
      draft links any more and returns its local path, so the caller can delete
      the file after the commit. It does nothing while any link remains. [unit]
12. Given the Sprint 1 screens, then their behaviour is unchanged after the move
    to `plan_documents`. S01-8's attach, replace, discard and "View plan
    document" tests and S01-9's Review "Plan document" tests pass with their
    assertions unchanged. [unit, widget]

**Notes for the developer**

- Use drift's `make-migrations` workflow. **Before you change any table**, add
  `databases: {app_database: lib/core/data/database.dart}` to `app/build.yaml`
  and run `dart run drift_dev make-migrations` to dump the version 1 schema.
  Then change the tables, set `schemaVersion` to 2, and run the command again.
  It writes the version 2 dump, the step-by-step helpers and a migration test
  scaffold. Implement `onUpgrade` with `stepByStep(from1To2: ...)`. Commit the
  dumps and generated files. Check the command and option names against the
  installed `drift_dev`.
- Add the `properties` columns with `m.alterTable(TableMigration(...))`. It
  rebuilds the table, so the table-level CHECKs apply. SQLite's
  `ADD COLUMN` can't add a CHECK that spans two columns. Rebuild
  `plan_versions` the same way, after copying `source_document_id` into
  `plan_documents`.
- New columns:
  - `properties`:
    - `county_fips` TEXT, nullable, CHECK `GLOB '48[0-9][0-9][0-9]'`;
    - `appraisal_district_website`, `appraisal_district_phone` and
      `appraisal_district_address` TEXT, nullable;
    - `ecoregion_key` TEXT, nullable: the S02-2 key. The existing `ecoregion`
      column keeps the name, or Sprint 1's free text (S02-6);
    - `report_required` TEXT NOT NULL DEFAULT `'unknown'`, CHECK IN
      (`unknown`, `required`, `notRequired`);
    - `report_due_month` and `report_due_day` INTEGER, nullable. A table CHECK
      requires both or neither, with the day no later than the month's longest
      length: 29 for February, 30 for April, June, September and November, and
      31 otherwise.
  - `plan_versions`:
    - `based_on_version_id`: TEXT, nullable, a foreign key to
      `plan_versions(id)`. It is set only on drafts made by "Edit plan"
      (S02-12). If drift can't declare the self-reference, use plain text and
      say so in the handoff;
    - `prepared_by_owner`: BOOLEAN NOT NULL DEFAULT false, with a CHECK that
      `preparer` is null when it is true (S02-9);
    - `source_document_id` is dropped.
  - `plan_documents` (the attached files of a plan version, S02-10 and S02-11):
    - the common columns plus `plan_version_id` (FK to `plan_versions`),
      `document_id` (FK to `documents`), both TEXT NOT NULL, and
      `position` INTEGER NOT NULL CHECK ≥ 1: the file's place in the version's
      one ordered list. It is a position, not a page number, because a PDF in
      the list has many pages;
    - index on (`plan_version_id`, `position`);
    - no UNIQUE on `position`, because reordering rewrites the numbers in one
      transaction. The repository keeps them 1 to n.
    A version links any number of files, documents and page photos mixed in
    one order (Q41), within S02-10 AC5's limits. Several versions can link the
    same document (S02-12). A document's file is deleted only when no version
    or draft links it any more.
  - `changes`: the common columns plus `table_name`, `row_id` and `field`
    (snake_case column name), all TEXT NOT NULL, and `old_value` and
    `new_value` TEXT, nullable. `created_at` and `created_by` are the when and
    who. Index on (`table_name`, `row_id`). Values are JSON text:
    - numbers as JSON numbers;
    - strings and date-only values as JSON strings (`"2026-07-15"`);
    - timestamps as ISO-8601 UTC strings with milliseconds;
    - SQL NULL for null.
    The shape follows the requirements' Change entity (Q28). Creating a row
    writes no `changes` rows, because `createdAt` and `createdBy` already
    record it.
  - `reminders` (chore reminders, SCH-6):
    - `property_id` (FK) and `owner_id` TEXT NOT NULL (the user who gets it,
      SCH-8; Q33);
    - `practice_key` TEXT, nullable, and `title` TEXT, nullable (at least one
      set);
    - `rule_kind` CHECK IN (`weekly`, `monthly`);
    - `weekdays`: a JSON list of ISO weekdays, default `'[]'`. A CHECK requires
      it to be non-empty for weekly; the repository validates the values.
    - `day_of_month` 1–31, set only for monthly;
    - `time_of_day` INTEGER: minutes after midnight, 0–1439;
    - `enabled` BOOLEAN NOT NULL DEFAULT true.
- Sprint 1 code that read or wrote `source_document_id` (the import service,
  the attach step, the wizard's "View plan document", Review and
  `discardDraft`) moves to `PlanDocumentRepository` in this story, with one
  document at position 1 and the same behaviour (AC12).
- `ReportRequirement { unknown, required, notRequired }` goes in
  `core/domain/report_requirement.dart`. Persist it by name.
- `LogEntryRepository.update(id, EntryFields)` reuses `EntryFields`. It throws
  an `ArgumentError` if `propertyId` differs from the row's. It recomputes
  `plan_version_id` from the new start date in the same transaction, just as
  `add` does.
- Files: `core/data/tables/changes.dart`, `reminders.dart` and
  `plan_documents.dart`, plus `core/data/repositories/change_recorder.dart`
  (shared by repositories), `reminder_repository.dart` and
  `plan_document_repository.dart`. Tests in `test/core/data/`.

**Handoff (developer, 2026-11-29)**

- Migrations: `app/build.yaml` lists `databases: {app_database:
  lib/core/data/database.dart}`. I ran `dart run drift_dev make-migrations`
  before changing any table (v1 dump) and again after (v2 dump, helpers,
  scaffold). Committed outputs:
  - `app/drift_schemas/app_database/drift_schema_v1.json` and `_v2.json`;
  - `app/lib/core/data/database.steps.dart`;
  - `app/test/drift/app_database/generated/` and `migration_test.dart`.
    I filled in that scaffold's data-integrity template for AC2. Rerunning
    the command keeps it.
- `app/lib/core/data/database.dart`: `schemaVersion` 2, and `onUpgrade` is
  `stepByStep(from1To2: ...)`. In order, it:
  1. creates `plan_documents`, `changes` and `reminders` and their indexes;
  2. copies each version's `source_document_id` into a `plan_documents` row
     at position 1, with the version's raw `created_*`, `updated_*` and
     `deleted_at` text and a new UUID v4 id;
  3. rebuilds `properties` and `plan_versions` with `m.alterTable`, so the
     new table CHECKs apply and `source_document_id` is dropped.
  - Foreign keys are still off during the upgrade. `beforeOpen` now runs
    `PRAGMA foreign_key_check` after an upgrade and throws if anything
    broke, before it turns foreign keys on.
- Schema notes:
  - `plan_versions.based_on_version_id` is a real self-referencing foreign
    key (drift declared it fine).
  - `changes`: drift's `Table` already has `tableName`, so the Dart names
    are `changedTable` and `changedRowId`, mapped to `table_name` and
    `row_id`, and the data class is `ChangeRecord`.
  - `reminders` CHECKs: a practice key or a title; non-empty weekdays for
    weekly; `day_of_month` set exactly when monthly. `rule_kind`,
    `day_of_month` and `time_of_day` have column CHECKs.
- Domain: `core/domain/report_requirement.dart` (`ReportRequirement`, stored
  by name) and `core/domain/reminder_rule.dart` (`ReminderRuleKind`,
  `lastMinuteOfDay`). `MonthDay` (from S02-1) is the report due date.
- Repositories:
  - `change_recorder.dart`: `changeValue` (JSON text as in the notes),
    `changedFields`, and `ChangeRecorder`, which only inserts. It has one
    read, `changesFor`.
  - `LogEntryRepository`:
    - `update(id, EntryFields)` and `softDelete(id)` write their `changes`
      rows in the same transaction. `softDelete` of a deleted or missing
      entry writes nothing.
    - New `getEntry` and `watchEntry`, which return null once deleted.
    - `update` throws `ArgumentError` for another property and `StateError`
      for a missing or deleted entry.
  - `PlanDocumentRepository`:
    - reads: `documentsFor`, `watchDocumentsFor` and `linksFor`;
    - writes: `link` (several ids, appended), `unlink`, `unlinkAll`, `move`;
    - `releaseIfUnlinked`, where only links that aren't deleted, from
      versions that aren't deleted, keep a document.
    - `link` also refuses a missing document, another property's document,
      and one already linked to the version.
  - `ReminderRepository`: `add`, `update` and `softDelete`, plus
    `watchForProperty(propertyId, ownerId)`.
    - Besides AC9's cases, `ReminderFields.check()` also refuses: a repeated
      weekday, a day of the month on a weekly reminder, weekdays on a
      monthly one, and a blank title.
    - Weekdays are stored sorted.
    - `update` keeps the owner when `ownerId` is null.
  - `PropertyFields` has the new property fields (`reportDue` is a
    `MonthDay`) and a `copyWith`. The property form and the wizard's
    property step now start from the saved property, so saving never clears
    fields they don't show.
  - Providers: `planDocumentRepositoryProvider`,
    `reminderRepositoryProvider`, and `planDocumentsProvider(versionId)` in
    `watch_providers.dart`.
- AC12, the move to `plan_documents`:
  - `PlanImportService` takes a `planDocuments` repository.
  - `attachDocument` unlinks the draft's earlier files, links the new one at
    position 1, and deletes the copies of the files it released.
  - `discardDraft` soft-deletes the draft and its practices, unlinks its
    files and releases them, then deletes their copies.
  - The wizard shows the draft's first file.
  - The Sprint 1 tests that read `draft.sourceDocumentId` now read the same
    value through `planDocumentIdOf(...)` (new helpers in `TestApp` and
    `TestData`; `TestApp`'s still requires the draft to exist). Their
    assertions are otherwise unchanged:
    - `plan_import_service_test.dart` and `plan_import_service_qa_test.dart`;
    - `import_wizard_test.dart` and `import_wizard_qa_test.dart`.
- Sprint 1 tests changed for the new schema (S01-6 AC1 is replaced by this
  story's AC1):
  - `database_test.dart`'s AC1 test now expects version 2 and 10 tables.
  - `database_qa_test.dart`: the column lists and foreign keys are version
    2's, and the missing-parent probes use `based_on_version_id` instead of
    `source_document_id`.
- Tests (33):
  - `app/test/drift/app_database/migration_test.dart` (3, AC2): an empty
    v1 database migrates; AC2's data comes through intact (checked
    field by field against the v2 schema, with the schema verifier); and
    the migrated file opens with foreign keys on and passes
    `foreign_key_check`.
  - `app/test/core/data/schema_v2_test.dart` (11: AC1, AC3, AC4, defaults,
    `copyWith`).
  - `entry_history_test.dart` (7: AC5–AC8, AC10, the refusals). AC10's test
    also scans `lib/` for any update or delete of `changes`.
  - `reminder_repository_test.dart` (4, AC9).
  - `plan_document_repository_test.dart` (8, AC11).
- Verify (from `app/`):
  - `dart run build_runner build` leaves `database.g.dart` unchanged.
  - `dart run drift_dev make-migrations` writes nothing new.
  - Then `flutter test test/drift test/core/data`.

**QA (2026-11-29, round 2)**

- **Failed QA** at commit `2e28678`. 11 of 12 criteria pass. AC2 fails
  because of D02-2.
- Checked: build_runner and `make-migrations` leave the tree unchanged.
  The v1 and v2 dumps and the generated helpers are committed.
- A clean upgrade passes every check in AC2, on a more varied v1 file than
  AC2's, seeded with raw SQL:
  - every raw value is the same, with the same SQLite type, apart from
    `source_document_id`;
  - each source document becomes a link at position 1 with its version's
    stamps;
  - foreign keys are on, checked and enforced;
  - the schema SQLite reports equals a new version 2 database;
  - the file reopens without upgrading again, and the version 2
    repositories work on its rows.
- **D02-2 (major), for the developer:** the v1 to v2 step is not one
  transaction. If it stops partway, user_version stays 1 and the earlier
  steps stay. Every later start then fails with "index
  plan_documents_version_position already exists", so the app can't open
  its database. In the test, a leftover table makes the last rebuild fail,
  as a crash at that point would. The test is `QA S02-5 D02-2: an upgrade
  that stops partway ...` in `app/test/drift/app_database/migration_qa_test.dart`,
  skipped with the defect ID.
- **D02-3 (minor):** `beforeOpen`'s `foreign_key_check` stops only the
  first start. stepByStep has already saved user_version 2, so the next
  start skips the check and opens the database with the broken reference.
  The test is `QA S02-5 D02-3: ...`, skipped.
- Suggested fix for both, which QA tried in a throwaway copy of the
  database class: in `onUpgrade`, run `stepByStep(...)` and then the
  `foreign_key_check` inside one `transaction(...)`, and throw inside it.
  drift's `alterTable` nests as a savepoint, and stepByStep's
  `pragma user_version = 2` rolls back with the transaction. With that
  change, all six QA migration tests pass, including the two that are
  skipped today.
- AC3 to AC12 pass. QA added tests that make the `changes` insert fail
  (with a trigger), and the entry update or delete is undone with it.
  Other QA tests cover every editable field's JSON, zero and negative
  amounts, long text, year-end and version-boundary dates, 100 files,
  partial failures of link, unlink and move, and the import flow on
  `plan_documents`.
- QA tests: `app/test/drift/app_database/migration_qa_test.dart` and
  `app/test/core/data/{schema_v2,entry_history,reminder_repository,plan_document_repository}_qa_test.dart`.
  Details are in `docs/qa/sprint-02-report.md`.

**Defect fixes (developer, 2026-11-29)**

- **D02-2: Fixed, awaiting QA re-check.**
- **D02-3: Fixed, awaiting QA re-check.**
- The fix, in `app/lib/core/data/database.dart`: `onUpgrade` is now
  `_upgrade`. It turns foreign keys off, then runs `stepByStep(...)` and
  `PRAGMA foreign_key_check` inside one `transaction(...)`, throwing there
  if any reference is broken. `beforeOpen` only turns foreign keys on.
- Why this works, from drift 2.35's source:
  - drift calls `onUpgrade` from `beforeOpen` and writes the final
    `user_version` only after it returns.
  - `stepByStep`'s per-step `user_version` write runs on the transaction.
  - `alterTable` nests as a savepoint.
  - So a failure anywhere, including the foreign key check, rolls back the
    whole upgrade and leaves version 1. The next start runs it again.
- Foreign keys are turned off before the transaction, because SQLite
  ignores `PRAGMA foreign_keys` inside one. That would also apply to
  `alterTable`'s own attempt, if foreign keys were ever on at that point.
- New tests, which failed before the fix, in
  `app/test/drift/app_database/migration_test.dart`:
  - `D02-2: an upgrade that fails partway changes nothing, and the next
    start upgrades`;
  - `D02-3: a broken foreign key after the upgrade stops every start, not
    just the first`.
- QA's `QA S02-5 D02-2` and `QA S02-5 D02-3` are un-skipped and pass, as do
  all of QA's migration tests.
- From QA's observations: the unused `documentProvider` is removed from
  `watch_providers.dart`.

**QA (2026-11-30, round 3)**

- **Done** at commit `0f0df2a`. All 12 criteria pass. **D02-2 and D02-3
  are closed.**
- Codegen and `make-migrations` leave the tree unchanged.
- A probe on the executor that drift gives `beforeOpen` recorded the
  upgrade: foreign keys off, then one transaction holding every step (each
  table rebuild a savepoint), the `user_version` write and the foreign key
  check, then the commit, then foreign keys on.
- The upgrade was stopped at each of its 38 steps, by an error, on the same
  isolate and on a background isolate (as the app opens it). Every start
  stopped before the commit leaves the version 1 file exactly as it was
  (schema, rows and `user_version`), and the next start upgrades it, with
  foreign keys on and checked.
- A copy of the file and its journal taken before each statement, as a
  crash would leave it, opens as the unchanged version 1 and upgrades.
- Also checked:
  - seven kinds of broken reference stop the first, second and third starts
    and upgrade once repaired;
  - soft-deleted rows in every table come through unchanged and stay hidden;
  - a file with 5 years and 5,000 entries upgrades in well under a second
    and rolls back fully when stopped at its last step;
  - foreign keys are on after every kind of start, including a connection
    that turns them on as it opens (which shows why they are turned off
    before the transaction).
- On `database.dart` as it was before the fix, 14 of these 16 tests fail.
- QA tests: `app/test/drift/app_database/migration_recheck_qa_test.dart`.
  Details are in `docs/qa/sprint-02-report.md`.

---

### S02-6 County, appraisal district and ecoregion pickers

Status: Done
Traces: CAD-1, CAD-3 (ecoregion chosen from TPWD's ecoregions; a county's suggestions wait for a text county list, owner 2026-11-29, Q81), PLN-1 (county, appraisal district, ecoregion), Plan import step 2 ("county (fills in the appraisal district), acres, ecoregion"), NFR-2
Re-check: AC6, AC7, AC8 and AC12 changed on 2026-11-29 (the owner's decision on the ecoregion picker). The developer updates the code and tests, and QA re-checks only those four criteria. The others stay Done.

As a landowner, I want to pick my county and ecoregion from lists and have my
appraisal district filled in, so that I don't mistype them and the app can use
them.

The property form (S01-7) and the property step of the import and edit wizards
(S01-8 step 2, S02-13) share these fields. They replace the "County",
"Appraisal district" and "Ecoregion" text fields (S01-7 AC2, S01-8 AC14).

**Acceptance criteria**

County and appraisal district

1. Given the property form or the property step, then "County" is a field
   reading "Choose county", or the saved county (e.g. "Llano County"). Tapping
   it opens a screen "Choose county" with a search field "Search counties" and
   all 254 counties in `search('')` order (S02-1 AC6). Typing "lla" leaves
   "Llano County", and tapping it returns to the form. [widget]
2. Given a county is picked, then a read-only "Appraisal district" section
   under it shows the district's name, website, phone and address from the
   directory, and the line "From the Texas Comptroller's directory, retrieved
   Nov 30, 2026. The directory doesn't list the district's own name, so it is
   named after the county." (the date is the file's `retrievedOn`). The name
   (shared labels, Q80) is never labelled "official". A value the directory
   lacks, such as Motley County's website, shows "Not in the directory. Check
   with your appraisal district." There is no text field for the district: it
   changes only when another county is picked (Q38). Picking the same county
   again changes nothing. [widget]
3. Given a saved county, when the field's icon button "Clear county" is tapped,
   then the county, its FIPS code and the four district values are cleared, and
   the ecoregion is kept. [widget]
4. Given Save (form) or Next (step), then the property stores:
   - `county` "Llano County" and `county_fips` "48299";
   - the four district values, null where the directory has none;
   - `ecoregion` and `ecoregion_key`. [widget]
5. Given a Sprint 1 property with county text "llano", no FIPS code and
   district text "Llano CAD", then:
   - the County field shows "llano" with the helper "Choose your county from
     the list to fill in the appraisal district.";
   - the Appraisal district section shows "Llano CAD" with the same helper;
   - tapping County opens the picker with "llano" in the search field;
   - picking a county replaces the district text, and saving without picking
     keeps both texts. [widget]

Ecoregion

6. Given "Ecoregion", then it is a dropdown with "Not set" followed by every
   ecoregion in the data file, in the file's order (S02-2 AC2: sorted by name).
   This includes names marked `recheck` (Q84). Choosing one stores its name and
   key. The list never depends on the county. (Changed on 2026-11-29; QA
   re-checks it.) [widget]
7. Given a county is picked, changed or cleared, even with fixture data that
   lists counties' ecoregions, then Ecoregion keeps its value, and no
   suggestion shows: no "Suggested for <County>" helper, no "spans more than one
   ecoregion" text and no chips. County suggestions wait for a text
   county-to-ecoregion list (section 3, Q81). (Changed on 2026-11-29: this
   replaces the suggestion rule. QA re-checks it.) [widget]
8. Given any county and any ecoregion, then no helper compares them: "Not one
   of <County>'s ecoregions in TPWD's list." never shows. (Changed on
   2026-11-29 with AC7; QA re-checks it.) [widget]
9. Given a Sprint 1 property whose ecoregion text matches an ecoregion's name,
   ignoring case and surrounding spaces ("edwards plateau "), then that
   ecoregion is selected. Given text that matches none ("Hill Country"), then
   nothing is selected and the helper reads `Saved as "Hill Country". Choose an
   ecoregion from the list.` Save keeps the text, with no key, unless one is
   chosen. [widget]

Both

10. Given the county directory or the ecoregion data fails to load, then the
    field shows "The county list couldn't be loaded." or "The ecoregion list
    couldn't be loaded.", and the other fields can still be saved. [widget]
11. Given the form, the property step and the "Choose county" screen with
    sample data, then they pass `androidTapTargetGuideline` and
    `textContrastGuideline` in both themes. [widget]
12. Given a phone in airplane mode, when a county is picked, then the district
    details fill in, and Ecoregion keeps its value and lists every ecoregion.
    (Changed on 2026-11-29; QA re-checks it.) [manual, Needs device]

**Notes for the developer**

- Files: `features/properties/county_field.dart`, `ecoregion_field.dart` and
  `district_section.dart` (shared by the form and the step), and
  `county_picker_screen.dart`. Widget tests give fixture directory and
  ecoregion data through the providers.
- The county field stores `countyLabel(name)`, which leaves "Llano County" as
  it is.
- Sprint 1 free text: a county isn't matched automatically, since picking one
  also replaces the district. An ecoregion is matched only by its exact name
  (Q48).
- The minimum acreage helper and note under "Wildlife acres" are S02-8. The
  annual report fields and the Property details screen are Sprint 3's S03-1.
- Ecoregion changes of 2026-11-29 (AC6 to AC8 and AC12; Q81, Q84):
  - take the county suggestion out of `PropertyLocation.pickCounty`, with its
    texts ("Suggested for", `severalEcoregionsNote` and the chips) and the
    "not one of the county's" helper, and update the AC7 and AC8 tests. Keep
    `ecoregionsForCounty` in the data layer for when county suggestions are
    scheduled;
  - the dropdown shows whatever the data file holds, so it works with names
    still marked `recheck` (S02-2 AC2);
  - D02-5 (a saved key the data doesn't have) matters once the real file
    lands. Q79's keys stay fixed when TPWD's names are re-checked, so a
    rename doesn't change a key.

**Handoff (developer, 2026-11-29)**

- **Real ecoregion data is missing.** `ecoregions.json` doesn't exist yet
  (S02-2 is blocked), so in the app "Ecoregion" shows "The ecoregion list
  couldn't be loaded." (AC10). Saving keeps the property's ecoregion as it
  was. Everything else works with the real county directory. The
  ecoregion criteria (AC6–AC9) are tested with fixture data, as the story
  asks.
- Code:
  - `app/lib/core/catalog/property_location.dart` (pure Dart):
    - `PropertyLocation` holds the county, FIPS code, the four district
      values, and the ecoregion's name and key.
    - Its methods: `pickCounty` (fills the district and applies AC7's
      ecoregion rule; picking the same county again returns it unchanged),
      `clearCounty` (keeps the ecoregion), `chooseEcoregion`, and
      `matchEcoregionText` (AC9).
    - Texts: `ecoregionHelper`, `severalEcoregionsNote`,
      `districtSourceLine`, `notInDirectory` and `unpickedCountyHelper`.
  - `app/lib/features/properties/`:
    - `county_field.dart`: a tappable field labelled "County", reading
      "Choose county" or the county. Its suffix icon button is "Clear
      county", or a dropdown arrow when there is no county.
    - `county_picker_screen.dart`: "Choose county", with the search field
      "Search counties". `CountyPickerScreen.open` pushes it and returns the
      `County`.
    - `district_section.dart`: read-only "Appraisal district" with Name,
      Website, Phone and Address, then the source line. Sprint 1's district
      text shows with the helper instead.
    - `ecoregion_field.dart`: the dropdown, with the helper, the note and
      the chips.
  - `PropertyFormScreen` and the wizard's `PropertyStep` hold one
    `PropertyLocation`. They save it through `PropertyFields` and
    `PropertyStepValues`, which now carry the FIPS code, the district's
    website, phone and address, and the ecoregion key.
  - `app/lib/core/data/mappers.dart` gains `Property.location`.
- Decisions:
  - The district section shows only when a county is picked, or when there
    is Sprint 1 district text. With no county it is hidden.
  - "Suggested for <County>" shows while the chosen ecoregion is the
    county's only one. The several-ecoregions note and its chips show
    whenever the picked county has two or more.
  - The district's website and phone are plain text for now. Opening them
    is S03-1's, through `openLink`.
  - The picker is a pushed page (`Navigator.push`), not a go_router route.
- Sprint 1 tests changed for the pickers (S01-7 AC2 and S01-8 AC14 are
  replaced by this story):
  - `properties_test.dart`, AC2, AC4/AC5 and AC9: the fields are pickers;
    a picked county saves "Llano County" and its district.
  - `properties_qa_test.dart`'s AC9 test: Sprint 1's district shows in the
    section.
  - `import_wizard_test.dart`, AC5, AC14 and AC16: Next saves a picked
    county and ecoregion.
  - `import_wizard_qa_test.dart`'s long-county test: the long county is
    now saved Sprint 1 text.
  - `end_to_end_qa_test.dart`: picks the county.
- Test support:
  - `test/support/fixture_ecoregions.dart`: the bundled directory from disk,
    and fixture ecoregion data. In the fixture Llano is in Edwards Plateau
    with 14 acres; Travis is in Edwards Plateau and Blackland Prairies with
    14 and 12.5 acres; Loving has no ecoregions.
  - `test/support/location_helpers.dart`: `pickCounty`, `chooseEcoregion`,
    `countyFieldText` and `ecoregionValue`.
  - `TestApp` now overrides both providers (with `countyDirectory` and
    `ecoregionData` parameters).
- Tests (29):
  - `app/test/core/catalog/property_location_test.dart`: 8 unit tests.
  - `app/test/features/properties/location_pickers_test.dart`: 21 widget
    tests, covering AC1–AC11. AC11 runs in both themes over the edit form
    with Sprint 1 text, then Travis County, then "Choose county", then the
    property step.
- AC12 is a manual check on a device.

**QA (2026-11-29, round 2)**

- **Done** at commit `2e28678`. AC1 to AC11 pass, and AC12 is
  `Needs device`. The ecoregion criteria (AC6 to AC9) were checked with
  the fixture data, as the story says, on both the form and the property
  step.
- What the app shows today, with the real provider and no `ecoregions.json`
  (S02-2 is blocked): the Ecoregion field reads the saved text or "Not set"
  with "The ecoregion list couldn't be loaded.", and has no dropdown, chips
  or suggestion. Saving keeps the saved ecoregion text and key. The county,
  district and source line work with the real directory.
- Two minor defects, which don't fail a criterion:
  - **D02-4:** "The ecoregion list couldn't be loaded." fails
    `textContrastGuideline`, at 2.33:1 in the light theme and 3.04:1 in
    the dark theme. The field is a disabled `InputDecorator`, so its helper
    text takes the disabled color. Every user sees this message today.
  - **D02-5:** a saved `ecoregion_key` that the data doesn't have makes
    `DropdownButton` assert ("There should be exactly one item with
    [DropdownButton]'s value"), so a debug build shows an error box on the
    form. That can't happen today. It can once a data file renames or drops
    a key.
  - Both have skipped tests named with their IDs in
    `app/test/features/properties/location_pickers_qa_test.dart`.
- QA tests: `app/test/features/properties/location_pickers_qa_test.dart`.
  Details are in `docs/qa/sprint-02-report.md`.

**Defect fixes (developer, 2026-11-29)**

- **D02-4: Fixed, awaiting QA re-check.** While the list is loading or
  has failed, `EcoregionField` no longer marks its `InputDecorator`
  disabled, so "The ecoregion list couldn't be loaded." takes the normal
  helper color (`onSurfaceVariant`). Nothing in that state can be tapped.
- **D02-5: Fixed, awaiting QA re-check.** A saved key the data doesn't
  have is treated like unmatched Sprint 1 text:
  - the dropdown shows "Not set", with `Saved as "<name>". Choose an
    ecoregion from the list.`;
  - Save keeps the saved name and key unless one is chosen;
  - if the saved name is still in the list (a renamed key), that ecoregion
    is selected, as AC9 does for text.
  - Code: `PropertyLocation.isUnmatchedIn(data)`, `matchEcoregionText` and
    `ecoregionHelper(data:)` in `property_location.dart`, and the
    dropdown's value check in `ecoregion_field.dart`.
- New tests, which failed before the fixes, in
  `app/test/features/properties/location_pickers_test.dart`:
  - `D02-4: ... meets the contrast guideline` (light and dark);
  - `D02-5: a saved ecoregion key the data doesn't have ...`;
  - `D02-5: a renamed key whose name is still in the list ...`.
- QA's `QA S02-6 D02-4` (both themes) and `QA S02-6 D02-5` are un-skipped
  and pass.

**QA (2026-11-30, round 3: D02-4 and D02-5 only)**

- **D02-4 and D02-5 are closed** at commit `0f0df2a`. The status stays
  Done. AC6–AC8 and AC12 were not re-checked: they were rewritten on
  2026-11-29 and their code is being changed; a later round checks them.
- D02-4: on the form and the property step, in both themes, "The ecoregion
  list couldn't be loaded." is in `onSurfaceVariant` and passes the
  contrast and tap-target guidelines; the field can't be tapped. While
  loading it shows "Loading…".
- D02-5: an unknown saved key, with or without a saved name, shows "Not
  set" with no error box on the form and the step. Save and Next keep the
  saved name and key unless one is chosen; choosing one, or "Not set",
  works as usual. A renamed key whose name matches in another case is
  selected.
- **D02-8 (minor, non-blocking), new:** the reverse of D02-5. A saved key
  that the data has, with a saved name the data no longer has (a rename,
  which Q79 expects), shows the data's name in the dropdown, but Save and
  Next keep the old name, so Review shows it. The fix could go with the
  current S02-6 changes: take the data's name when the key matches.
- QA tests: `app/test/features/properties/ecoregion_defects_recheck_qa_test.dart`.
  Details are in `docs/qa/sprint-02-report.md`.

**Handoff, AC6–AC8 and AC12 changes (developer, 2026-11-30)**

- **The dropdown is the full list, with no suggestions from the county:**
  - `PropertyLocation.pickCounty(county)` no longer takes the county's
    ecoregions and never changes the ecoregion. Picking, changing and
    clearing a county keep it.
  - `ecoregionHelper(location, data:)` gives only AC9's `Saved as "…"`.
  - "Suggested for <County>", `severalEcoregionsNote`, the chips and "Not one
    of <County>'s ecoregions" are gone.
  - The county field no longer reads the ecoregion data.
  - `EcoregionField` lists "Not set" and every ecoregion in the file's order,
    whatever the county. `ecoregionsForCounty` stays in the data layer
    (S02-2).
- With S02-2's file in place, the app now shows the 10 ecoregions (names
  marked `recheck`). "The ecoregion list couldn't be loaded." shows only if
  the file can't be read.
- **Tests updated for the changed criteria:**
  - `property_location_test.dart`: AC3 chooses its ecoregion first. Two new
    tests: AC7 (pick, change and clear keep the ecoregion, even with the
    fixture's county lists) and AC7/AC8 (the only helper is for unmatched
    text).
  - `location_pickers_test.dart`:
    - AC6 expects the fixture's new order (Blackland Prairies, Edwards
      Plateau, South Texas Plains, Trans-Pecos), and the same list after a
      county is picked;
    - AC7 is rewritten (no suggestion, helper or chips for Llano, Travis or
      Loving; clearing keeps the value);
    - AC8 is rewritten (no comparing helper; any ecoregion saves);
    - AC4's wizard test chooses the ecoregion in the dropdown instead of
      with a chip.
  - `location_pickers_qa_test.dart` (QA's; each change is commented in the
    file):
    - the AC3 step test checks there are no chips;
    - the two AC7 tests now check the ecoregion is kept with no helper or
      chips;
    - the AC8 test checks there is no comparing helper;
    - the AC9 "picking replaces unmatched text" test now checks the text
      and its helper stay;
    - the AC11 step test checks guidelines without chips.
    - The tests that used "the real provider with no ecoregions.json" now
      make the ecoregion data fail on purpose (`_realEcoregions`), since
      the file exists. Their checks are unchanged; "today's" is dropped
      from their names.
- AC12 (airplane mode, on a device) needs QA again: the district fills in,
  and Ecoregion keeps its value and lists all 10 ecoregions.

**Defect fix (developer, 2026-11-30)**

- **D02-8: Fixed, awaiting QA re-check.** From QA round 3 (`3f4f226`).
- The fix: when the saved key is in the data, `matchEcoregionText` now
  takes the data's current name for it. Keys stay fixed when names are
  re-checked (Q79).
  - The form and the property step already call it once the data loads, so
    Save and Next store the name the dropdown shows. Review then shows that
    name too.
  - A key with no saved name gets the name the same way.
  - A row whose name already matches comes back unchanged.
  - A key the data doesn't have behaves as before (D02-5).
  - Code: `app/lib/core/catalog/property_location.dart`.
- New tests, which failed before the fix:
  - `S02-6 D02-8: a saved key the data has takes the data's current name;
    …` in `property_location_test.dart` (unit);
  - `S02-6 D02-8: a saved key whose name the data has changed shows and
    saves the data's name` (Edit property) in `location_pickers_test.dart`
    (widget);
  - `S02-6 D02-8: on the property step, Next saves the data's current name,
    and Review shows it`, in the same file (widget).
- QA's round 3 file `ecoregion_defects_recheck_qa_test.dart` also passes
  against this change.

**QA (2026-11-30, round 4: AC6–AC8, AC12 and D02-8)**

- **Done** at commit `ad888db`. AC6 to AC8 pass and AC12 is `Needs
  device`; the other criteria stay as round 2 found them, and their tests
  pass.
- With the real `ecoregions.json`, on the form and the property step: the
  dropdown lists "Not set" and the ten names in the file's order; picking,
  changing and clearing a county never changes the ecoregion or shows a
  suggestion, note, chip or comparison, even with a county list added to
  the data.
- **D02-8 is closed:** a saved key whose name the data has changed shows and
  saves the data's name, on Save, Next and Review.
- QA's earlier tests that the developer changed follow the new criteria and
  weaken nothing else.
- AC12's device checklist is rewritten for the full list.
- QA tests: `app/test/features/properties/ecoregion_list_recheck_qa_test.dart`.
  Details are in `docs/qa/sprint-02-report.md`.

---

### S02-7 Validation for every input field, checked as the user types

Status: Done
Traces: PLN-1, PLN-2, LOG-2 (the fields checked), IMP-2 (the wizard steps), NFR-9 (import-validation logic has unit tests), NFR-5 (errors readable outdoors); the owner's request of 2026-11-29 ("overall just more validation", Q45)

As a landowner, I want each field to tell me at once what is wrong with it, so
that I can fix my plan and entries while I type, not after I tap Save.

This story audits every input field built in Sprint 1: the property form, the
import wizard's steps, the practice editor and the entry form. The table below
is the rule set. Rules marked with a story come from that story and are listed
here so the table is complete. Text is trimmed before it is checked. Lengths
count characters as the user sees them.

The "Blocks / Advises" column follows NFR-15 (added 2026-11-30). "Blocks" means
the message is an error and Save or Next doesn't go ahead. "Advises" means the
message is advice in the shared labels' format, and Save and Next always work.
Q85 says why each blocking rule keeps the data usable. The owner refined NFR-15
on 2026-11-30: it is a guiding principle applied case by case, and data
validations block. Rows marked "Advises (S02-19)" change from blocking to
advice in S02-19. Rows marked "on hold" wait for Q90 and block as built
meanwhile.

| Screen | Field | Rule | Blocks / Advises | Message |
| --- | --- | --- | --- | --- |
| Property form | Name | Required | Blocks | "Enter a name" |
| Property form | Name | At most 100 characters | Blocks | "Use 100 characters or fewer" |
| Form and property step | County, Ecoregion | Picked from a list (S02-6); optional | Neither: can't hold an invalid value | — |
| Form and property step | Total acres | Required when Wildlife acres has a value. This row is S02-8's (PLN-14) | Blocks (S02-8; a data validation, NFR-15) | "Enter the total acres" |
| Form and property step | Total acres, Wildlife acres | A number greater than 0 | Blocks (Q85) | "Enter a number greater than 0" |
| Form and property step | Total acres, Wildlife acres | At most 2 decimal places | Blocks (Q85) | "Use at most 2 decimal places" |
| Form and property step | Total acres, Wildlife acres | At most 10,000,000 (D01-3) | Blocks (Q85) | "Use 10,000,000 or less" |
| Form and property step | Wildlife acres | Not more than Total acres (S02-8, PLN-14) | Blocks (S02-8; a data validation, NFR-15) | "Wildlife acres can't be more than total acres" |
| Form and property step | Wildlife acres | Below the top of the ecoregion's minimum range (S02-8, Q37, Q82) | Advises: info, sourced: 96-354 (S02-8; the link comes with S02-19) | The minimum acreage note (shared labels) |
| Property form | Each account number | Blank rows are dropped | Neither | — |
| Property form | Each account number | At most 30 characters | Blocks | "Use 30 characters or fewer" |
| Property form | Each account number | Only letters, digits, spaces, `-`, `.` and `/` (Q44) | Blocks, as built, until Q90 is answered (S02-19 AC14, on hold) | "Use only letters, numbers, spaces, hyphens, periods and slashes" |
| Property form | Each account number | Not the same as an earlier row, ignoring case and spaces | Blocks, as built, until Q90 is answered (S02-19 AC14, on hold) | "This account number is already listed" |
| Property form | Each owner | Blank rows are dropped; at most 100 characters | Blocks | "Use 100 characters or fewer" |
| Property form | Each owner | Not the same as an earlier row, ignoring case | Blocks, as built, until Q90 is answered (S02-19 AC14, on hold) | "This owner is already listed" |
| Property step | Plan start year | Required | Blocks (Q85) | "Enter the plan's start year" |
| Property step | Plan start year | Exactly 4 digits, from 1990 to next year (Q14) | Blocks: a number and its range (NFR-15). Splitting off the range as advice is on hold (S02-19 AC13, Q90) | "Enter a year between 1990 and 2027" (on 2026-11-29) |
| Property step | Plan end year (Ongoing off) | Required | Blocks (Q85) | "Enter the plan's end year" |
| Property step | Plan end year | Exactly 4 digits, from 1990 to 2100 | Blocks: a number and its range (NFR-15; S02-19 AC13 on hold, Q90) | "Enter a year between 1990 and 2100" |
| Property step | Plan end year | Not before the start year | Blocks | "End year can't be before the start year" |
| Property step | Target species | Each name at most 100 characters | Blocks | "Keep each species name to 100 characters or fewer" |
| Property step | Target species | At most 20 names | Blocks | "List 20 species or fewer" |
| Property step | Target species | Repeats, ignoring case, are dropped on save, keeping the first | Neither | — |
| Property step | Prepared by | At most 100 characters; not checked when "I prepared this plan myself" is ticked (S02-9) | Blocks | "Use 100 characters or fewer" |
| Activities step | Activities | None ticked | Advises: error-level coverage banner, Recommendation (S02-19, PLN-12) | S01-5 AC10's banner text. "Tick at least one activity to continue." is gone |
| Practices step | Practices | A ticked activity with no practice | Advises: caution, Recommendation (S02-19) | S02-19 AC11's text |
| Practice editor | Description | Required | Blocks (Q85) | "Enter a description" |
| Practice editor | Description | At most 200 characters | Blocks | "Use 200 characters or fewer" |
| Practice editor | Target amount | Optional; a number greater than 0 | Blocks (Q85) | "Enter an amount greater than 0" |
| Practice editor | Target amount | At most 2 decimal places; at most 10,000,000 | Blocks (Q85) | "Use at most 2 decimal places"; "Use 10,000,000 or less" |
| Practice editor | Target amount | Unit acres and more than the property's total acres | Advises: S02-7's warning, as built, with no label (S02-19 AC8) | "More than this property's 1,250 total acres" |
| Practice editor | Unit | Required | Blocks (Q85) | "Choose a unit" |
| Practice editor | Window starts, Window ends | Picked from the 12 months. The default is the catalog's window (S01-9 AC3), or Jan to Dec for a custom practice (S01-9 AC4). A window may wrap the year end (S01-9 AC7) | Neither: can't hold an invalid value (D02-7) | — |
| Practice editor | Window starts, Window ends | Still the catalog's default window | Advises: info, Recommendation until S02-3 gives the window a source (S02-19) | S02-19 AC9's text |
| Practice editor | Frequency | Picked from the 5 frequencies. The default is the catalog's frequency (S01-9 AC3), or "Once" for a custom practice (S01-9 AC4) | Neither: can't hold an invalid value (D02-7) | — |
| Practice editor | Area or location | At most 200 characters | Blocks | "Use 200 characters or fewer" |
| Practice editor | Times a year | Required with "Set number of times"; digits only, 2 to 99 | Blocks (Q85) | "Enter a number from 2 to 99" |
| Practice editor | Plan years | At least one year when "Every plan year" is off (S02-15) | Blocks (Q85) | "Choose at least one year" |
| Practice editor, Review | Plan years | A practice limited only to years outside the plan years (S02-15) | Advises: caution, Recommendation (S02-15) | S02-15 AC7's text |
| Entry form (unplanned) | Activity | Picked from the 7 activities, prefilled with the one chosen in the activity list, and can be changed (S01-11 AC11) | Neither: can't hold an invalid value (D02-7) | — |
| Entry form | Date, Start date | Not after today | Blocks (a data validation, NFR-15; Q86) | "Date can't be in the future" |
| Entry form | Date, Start date | A planned practice that isn't in the plan for that year | Advises: caution, Recommendation (S02-19) | S02-19 AC17's text |
| Entry form | End date | Not before the start date | Blocks | "End date can't be before the start date" |
| Entry form | End date | In the same year as the start date (Q4) | Blocks (a data validation, NFR-15) | "A date range must stay within one year. Log each year's part separately." |
| Entry form | End date | Not after today | Blocks (a data validation, NFR-15; Q86) | "Date can't be in the future" |
| Entry form | Amount | Optional; a number greater than 0 | Blocks (Q85) | "Enter an amount greater than 0" |
| Entry form | Amount | At most 2 decimal places; at most 10,000,000 | Blocks (Q85) | "Use at most 2 decimal places"; "Use 10,000,000 or less" |
| Entry form | Amount | Unit acres and more than the property's total acres | Advises: S02-7's warning, as built, with no label (S02-19 AC8) | "More than this property's 1,250 total acres" |
| Entry form | Unit (unplanned) | Required when Amount has a value | Blocks (Q85) | "Choose a unit" |
| Entry form | Hours worked | Optional; a number greater than 0 | Blocks (Q85) | "Enter hours greater than 0" |
| Entry form | Hours worked | At most 2 decimal places; at most 10,000 | Blocks (Q85) | "Use at most 2 decimal places"; "Use 10,000 or less" |
| Entry form | Cost | Optional; 0 or more | Blocks (Q85) | "Enter a cost of 0 or more" |
| Entry form | Cost | At most 2 decimal places; at most $10,000,000 | Blocks (Q85) | "Use at most 2 decimal places"; "Use 10,000,000 or less" |
| Entry form | Performed by | At most 100 characters | Blocks | "Use 100 characters or fewer" |
| Entry form | What was done (unplanned) | Required; at most 200 characters | Blocks (Q85) | "Describe the work"; "Use 200 characters or fewer" |
| Entry form | Notes | At most 2,000 characters | Blocks | "Use 2,000 characters or fewer" |
| New version dialog (S02-13) | Takes effect | Required; after the previous version's start (S02-12 AC9) | Blocks (Q85) | "Choose the date the new version takes effect"; "The new version must take effect after Jan 1, 2026." |
| New version dialog (S02-13) | Takes effect | No later than Dec 31 of next year (S02-12 AC9) | Blocks (a date range: a data validation, NFR-15) | "Choose a date no later than Dec 31, 2027." |
| New version dialog (S02-13) | What changed | Required (PLN-7); at most 500 characters | Blocks (Q85) | "Describe what changed"; "Use 500 characters or fewer" |

"Property step" means step 2 of the import wizard and the Property step of the
edit wizard (S02-13). "Entry form" means both "Log work" and "Edit entry"
(S02-14). Number fields accept digits, thousands commas and one decimal point;
anything else gets the field's "Enter …" message.

S02-7 itself was built with the rules as they were. The rows that say S02-19
change in S02-19, which updates S02-7's tests and is verified against this
table. AC1, AC3, AC4 and AC8 below note the parts that S02-19 AC13 and AC14
would move, which are on hold (Q90).

D02-7 (QA round 3, minor, for the analyst) is addressed in the table. The
practice editor's "Window starts", "Window ends" and "Frequency" dropdowns, and
unplanned "Log work"'s "Activity" dropdown, now have rows: each is picked from
a fixed list, can't hold an invalid value, and defaults as the stories say. The
"Total acres" row for wildlife acres entered without total acres belongs to
S02-8. It blocks: it is a data validation under NFR-15 as the owner refined it
on 2026-11-30 (PLN-14).

**Acceptance criteria**

1. Given the table, then each validator in `core/domain/` returns exactly the
   table's message for a failing value, and null for a valid one, at these
   boundaries:
   - names and owners of 100 and 101 characters;
   - descriptions and locations of 200 and 201, and notes of 2,000 and 2,001;
   - account numbers of 30 and 31;
   - acres, targets and amounts of 10,000,000 and 10,000,000.01;
   - hours of 10,000 and 10,000.01, and a cost of 0 and -0.01;
   - start years 1989, 1990, 2027 and 2028 (today 2026-11-29), and end years
     2100 and 2101;
   - 20 and 21 target species.
   The test embeds the table. (On hold, Q90: S02-19 AC13 would turn the
   start-year boundaries into a caution's and drop the end-year range.) [unit]
2. Given a name of 100 emoji, then it is valid (each emoji is one character on
   screen), and 101 emoji give "Use 100 characters or fewer". "Élan Ranch"
   counts 10 characters. (Sprint 1 QA observation 16.) [unit]
3. Given the year text "+2026", "02026", "0x7EA", "2026.0" or "２０２６"
   (full-width digits), then it gives the range message. " 2026 " reads as 2026.
   (Sprint 1 QA observation 17.) (On hold, Q90: S02-19 AC13 would change the
   message to "Enter the year as 4 digits, e.g. 2026". These values block
   either way.) [unit]
4. Given account numbers, then "R12345", "0012-0004-0010-00" and "12.345/A" are
   valid, and "R12345#" and "R-12_3" give the characters message. "r 12345"
   after "R12345" is a repeat. Account numbers are saved trimmed, with inner
   spaces collapsed to one. Target species "Deer, deer, Quail" are saved as
   ["Deer", "Quail"]. (On hold, Q90: S02-19 AC14 would turn the characters
   message into a caution and a repeat into a note, saving a repeat once.)
   [unit]
5. Given each of these screens, when "abc" is typed into a number field, then
   its message shows under the field before Save or Next is tapped, and clears
   once the text is valid:
   - the property form;
   - the property step, in the import and edit wizards;
   - the practice editor;
   - the entry form, logging and editing.
   A field the user hasn't changed shows no error until Save or Next. (This
   changes the timing in S01-7 AC3, S01-8 AC15, S01-9 AC6 and S01-11 AC7–AC8;
   their messages stay.) [widget, one test per screen]
6. Given a field that depends on another, then it is checked again when the
   other changes:
   - Wildlife acres and Total acres (S02-8);
   - Plan end year when Plan start year or "Ongoing plan" changes;
   - End date when Date changes;
   - Unit when Amount changes, for unplanned work. [widget]
7. Given Save or Next with errors, then every error shows under its field, the
   first one is scrolled into view and, for a text field, focused, and nothing
   is saved. The button stays enabled. For example, on a 400 × 700 screen, with
   the property form scrolled down to Owners and Name empty, Save brings Name
   into view with "Enter a name". [widget]
8. Given a second owner "jane doe" after "Jane Doe", then "This owner is already
   listed" shows under the second row. Removing either row clears it. (On hold,
   Q90: S02-19 AC14 would turn it into the note "This owner is already listed.
   It will be saved once." and save the owner once.) [widget]
9. Given a property with 1,250 total acres, then a practice target of 2,000
   acres, or an entry amount of 2,000 acres, shows the warning "More than this
   property's 1,250 total acres" under the field. Save still works and stores
   the value. With no total acres, or another unit, there is no warning.
   [widget]
10. Given each screen with an error and a warning showing, then it passes
    `textContrastGuideline` in both themes. [widget]
11. Given the table, then every Sprint 1 input field is in it. QA compares the
    table with the fields on each screen and records any missing field as a
    defect. [manual]

**Notes for the developer**

- Put each rule in its `core/domain/` validator (`property_input.dart`,
  `plan_input.dart`, `practice_input.dart` and `entry_validation.dart`), with
  each limit as a named constant, so a limit changes in one place (Q45).
- Set `AutovalidateMode.onUserInteraction` on every field from the start, not
  only after the first Save or Next. Dependent fields need an explicit check,
  e.g. a `GlobalKey<FormFieldState>` validated from the other field's
  `onChanged`.
- Don't cut typing off with `maxLength`, so the message can show (S01-7's
  decision).
- Counting characters: `package:characters` (`text.characters.length`). Since
  `core/domain/` is pure Dart, it would be a direct dependency. Check its
  publisher on pub.dev. If it is `flutter.dev`, `dart.dev` or `tools.dart.dev`,
  add it under CLAUDE.md's package policy and record it in the handoff.
  Otherwise count `runes` and say so.
- Years: match the trimmed text against `^[0-9]{4}$` before reading it.
- Sprint 1 tests that check a message after tapping Save still pass. Tests that
  expect no message before Save must not type into the field first.

**Handoff (developer, 2026-11-29)**

- Package: `characters` 1.4.1 is now a direct dependency (`flutter pub add
  characters`). Its verified publisher is `dart.dev`, so CLAUDE.md's policy
  allows it, and it was already pinned as a transitive dependency. **For the
  main session:** please record it in CLAUDE.md's package table; I didn't
  edit CLAUDE.md.
- Domain (`app/lib/core/domain/`); each limit is a named constant (Q45):
  - `text_input.dart`:
    - `characterCount` counts grapheme clusters, so "🦌", "👨‍👩‍👧" and
      "É" (written either way) each count as one.
    - Also `tooLongMessage` ("Use 2,000 characters or fewer"),
      `maxLengthError` and `collapseSpaces`.
  - `number_input.dart`: number fields accept only digits, commas and one
    decimal point. "+5" and "-0" are no longer read as numbers (Sprint 1
    read them), so they get the field's "Enter …" message.
  - `property_input.dart`:
    - the name is counted in characters;
    - `accountNumberError` checks 30 characters, the allowed characters, and
      repeats ignoring case and spaces; `cleanAccountNumber` trims and
      collapses spaces;
    - `ownerError` checks 100 characters and repeats ignoring case and extra
      spaces;
    - `acresOverTotalWarning` gives the AC9 warning.
  - `plan_input.dart`:
    - `readYear` needs exactly 4 ASCII digits;
    - `cleanSpecies` drops repeats, ignoring case, and keeps the first;
    - also `targetSpeciesError` and `preparerError`.
  - `practice_input.dart`: `locationError`. "Times a year" accepts only 1 or
    2 digits, so "+5" is refused.
  - `entry_validation.dart`: Notes (`notesError`, `EntryField.notes`), and
    character counts for "Performed by" and "What was done".
- Screens:
  - Every field checks itself as the user types: `autovalidateMode:
    onUserInteraction` on each field, not on the `Form`.
    - A form-level mode re-checks every field once any field changes, so
      untouched fields showed errors.
    - It also re-ran a removed owner row's old validator, which compared
      the row with itself.
    - The tests caught both.
  - Shared `app/lib/features/forms/form_validation.dart`:
    - `validateAndReveal` (`validateGranularly`) shows every error, scrolls
      the top-most invalid field into view and focuses it when it is a
      writable text field. The button stays enabled.
    - `FieldWarning` is the warning under a field, in the caution colors
      (tertiary container), never the error color.
  - Property form:
    - Wildlife acres is checked again when Total acres changes.
    - Account number and owner rows are checked against the rows above them,
      and editing a row re-checks the others.
    - Account numbers are saved trimmed with spaces collapsed, and owners
      with spaces collapsed.
  - Property step:
    - The end year is checked again when the start year changes, and when
      "Ongoing plan" is turned off again with a year already typed. An empty
      end year that appears is checked on Next or when typed into.
    - Wildlife acres is checked again when Total acres changes.
    - Species and "Prepared by" have their limits, and species are saved
      without repeats.
  - Practice editor:
    - "Area or location" has its limit and is saved with spaces collapsed.
    - The target shows the acreage warning when the unit is acres and the
      amount is over the property's total.
    - All its dropdowns now use `isExpanded`. **Frequency check:** on a
      320 dp screen with text at 2×, "Set number of times" overflowed by 379
      pixels without it; a test now covers this.
  - Entry form:
    - Notes has its limit, and Amount shows the acreage warning.
    - A picked date is checked at once; the end date is checked again when
      the start date changes.
    - An unplanned entry's Unit is checked again when Amount changes.
    - The form is now a `SingleChildScrollView` column instead of a lazy
      `ListView`, so every field is built and checked on Save.
- Not in this story yet:
  - The edit wizard's property step (S02-13), "Edit entry" (S02-14) and the
    editor's "Plan years" (S02-15). They will use the same validators and
    helper.
  - "Total acres required when wildlife acres has a value" and the minimum
    acreage note are S02-8, which is on hold.
- Sprint 1 tests changed for the new rules:
  - `number_input_test.dart`: `readDecimal` no longer reads a sign.
  - `entry_validation_qa_test.dart`: cost "-0" now gives "Enter a cost of 0
    or more".
  - `import_wizard_qa_test.dart`'s long-values test: it now uses the longest
    values still allowed (20 species of 100 characters, a 100-character
    preparer) and still checks they are saved in full without overflow.
  - No other Sprint 1 test needed changing.
- Tests (30):
  - `app/test/core/domain/validation_table_test.dart` (10 unit): AC1–AC4,
    with the table embedded as about 70 rows at each boundary, plus AC9's
    warning and the constants.
  - `app/test/features/forms/validation_test.dart` (20 widget):
    - AC5, one test per screen;
    - AC6, the four dependencies;
    - AC7 on all four screens, including the 400 × 700 example with focus;
    - AC8 owners, and account numbers saved as typed;
    - AC9 for target and amount, with no warning for another unit or no
      total;
    - AC10 on all four screens in both themes;
    - the 320 dp, 2× text Frequency check.
- AC11 is QA's manual comparison of the table with the screens.

**QA (2026-11-30, round 3)**

- **Failed QA** at commit `0f0df2a` (code from `b41022c`). 9 of 11
  criteria pass. AC5 fails because of D02-6, and AC11 because of D02-7.
  Both defects are minor.
- Checked on the four screens that exist (the property form, the import's
  property step, the practice editor and "Log work"):
  - every row of the table, typed into its field: the exact message shows
    under that field before Save or Next, and a valid value clears it;
  - untouched fields stay quiet, also for Sprint 1 data that breaks the new
    rules;
  - each dependent field is checked again;
  - Save and Next show every error, bring the first into view and focus it,
    save nothing and stay enabled;
  - emoji, ZWJ families, flags, skin tones and combining accents count as
    one character and are saved whole;
  - the Frequency dropdown on a 320 dp screen with text at 2x shows every
    choice in full, with no overflow.
- Not checked, because they don't exist yet: the edit wizard (S02-13), "Edit
  entry" (S02-14), "Plan years" (S02-15), and S02-8's two rows. Besides the
  minimum acreage note, "Total acres: required when Wildlife acres has a
  value" is S02-8's too, and isn't built.
- **D02-6 (minor), for the developer:** on the property step, with "Ongoing
  plan" off and the end year still empty, typing a start year shows "Enter
  the plan's end year" under the end year before the user reaches it. The
  start year's `onChanged` validates the end year even when it is empty;
  `_setOngoing` already avoids that. The test is `QA S02-7 AC5 D02-6: …` in
  `app/test/features/forms/validation_qa_test.dart`, skipped with the
  defect ID.
- **D02-7 (minor), for the analyst:** the table has no row for the practice
  editor's "Window starts", "Window ends" and "Frequency" dropdowns, or for
  "Log work"'s "Activity" dropdown (unplanned). None of them can hold an
  invalid value, so no code is missing; rows with "—" would complete the
  table.
- The three Sprint 1 tests changed for the new rules still test what their
  criteria need.
- QA tests: `app/test/features/forms/validation_qa_test.dart` and
  `app/test/core/domain/validation_table_qa_test.dart`. Details are in
  `docs/qa/sprint-02-report.md`.

**Defect fix (developer, 2026-11-30)**

- **D02-6: Fixed, awaiting QA re-check.** From QA round 3 (`3f4f226`).
- The fix: a new `revalidateDependent(field)` in
  `app/lib/features/forms/form_validation.dart` checks a dependent field
  again only once the user has reached it, meaning any of:
  - it holds text;
  - the user has changed it (`hasInteractedByUser`);
  - it already shows an error, e.g. after Next.
- On the property step (`app/lib/features/import/property_step.dart`), the
  start year's `onChanged` and the "Ongoing plan" switch use it for the end
  year:
  - an empty end year the user hasn't reached stays quiet until Next or
    until it is typed into;
  - Next still reveals every error;
  - a typed end year still follows the start year (AC6).
- The other dependencies are unchanged, since each has an S02-7 or S02-8
  rule of its own:
  - Total and Wildlife acres re-check each other as the user types (S02-8
    AC2);
  - the entry form's dates always hold a value;
  - an unplanned entry's Unit is checked when an amount is typed (S02-7
    AC6).
- New tests, which failed before the fix, in
  `app/test/features/forms/validation_test.dart`:
  - `S02-7 D02-6: typing a start year shows no error under an empty end
    year the user hasn't reached; Next still shows it`. It also checks that
    the error then stays, and follows the start year once an end year is
    typed.
  - `S02-7 D02-6: an end year typed and cleared is checked again when the
    start year changes`. This one passed before the fix too; it guards the
    "user has changed it" case.
- QA's skipped `QA S02-7 AC5 D02-6: …` (round 3,
  `validation_qa_test.dart`) passes against the fix with `--run-skipped`.
  It can be un-skipped when QA's branch is merged.

**QA (2026-11-30, round 4: D02-6 and D02-7)**

- **Done** at commit `ad888db`. AC5 and AC11 now pass, so all 11 criteria
  pass for what is built.
- **D02-6 is closed:** QA's round 3 test runs un-skipped and passes, and
  two new tests cover "Ongoing plan" toggled several times, the end year
  tapped but not typed, and a saved end year following the start year.
- **D02-7 is closed:** the new rows for the editor's window and frequency
  and unplanned "Activity" match the code's defaults, and every input field
  is now in the table.
- The rows that S02-19 and S02-8 turn into advice aren't built yet; the app
  still blocks there with the round 3 messages. Those stories are verified
  against the "Blocks / Advises" column.
- QA tests: `app/test/features/forms/validation_recheck_qa_test.dart`.
  Details are in `docs/qa/sprint-02-report.md`.

---

### S02-8 Wildlife acres: limit to total acres, and the ecoregion's minimum range

Status: Done
Changed back: on 2026-11-30 AC1 to AC4 briefly became cautions. The owner's refinement of NFR-15 the same day restored them as written first: data validations block. The handoff below shows they were built that way, so no code change is needed. QA checks all eight criteria as they stand.
Traces: PLN-1 (total acres, acres under wildlife valuation), PLN-14 (wildlife acres can't exceed total acres, and total acres are required with wildlife acres: data validations that block, checked as the user types), NFR-15, CAD-3 ("Wildlife acres below the county's minimum for wildlife valuation get a warning, never a block"; the owner chose an informational note with the ecoregion's range instead on 2026-11-29, Q37, Q82), the Comptroller's *Guidelines for Qualification of Agricultural Land in Wildlife Management Use* (96-354: Exhibit 3's ranges, and when the minimum applies); the owner chose both rules on 2026-11-29

As a landowner, I want to be told at once when my wildlife acres can't be right,
and to know the minimum acreage range in my ecoregion and when a minimum
applies, so that my plan and appraisal records agree.

Two rules, on the property form and the property step (import and edit):

- **Limit (blocks saving; PLN-14, a data validation under NFR-15):** wildlife
  acres can't exceed total acres, and total acres is required whenever wildlife
  acres is entered. The check runs as the user types. Until now it ran only on
  Next and was skipped when total acres was blank.
- **Minimum (an informational note, never a warning or a block):** no source
  gives a minimum per county, because each appraisal district sets its own
  within its region's range (Q82). So when wildlife acres could be below the
  district's minimum, a note under Wildlife acres gives the range for the
  property's ecoregion (S02-2), says to check with the appraisal district, and
  explains when a minimum applies, citing the Comptroller's guidelines (Q37).
  "Could be below" means below the top of the ecoregion's range. With no
  ecoregion chosen, the note has no number: only the explanation and "Set the
  ecoregion to see its range." The app doesn't ask whether the tract was made
  smaller. The county plays no part (Q81).

**Acceptance criteria**

1. Given `acreageErrors(totalAcres:, wildlifeAcres:)`, then it returns the
   errors per field:

   | Total acres | Wildlife acres | Total acres error | Wildlife acres error |
   | --- | --- | --- | --- |
   | "" | "" | none | none |
   | "800" | "" | none | none |
   | "800" | "800" | none | none |
   | "800" | "900" | none | "Wildlife acres can't be more than total acres" |
   | "1,250" | "1,250.01" | none | "Wildlife acres can't be more than total acres" |
   | "" | "50" | "Enter the total acres" | none |
   | "abc" | "50" | "Enter a number greater than 0" | none |
   | "800" | "0" | none | "Enter a number greater than 0" |

   [unit]
2. Given the property form, when Total acres is "800" and "900" is typed into
   Wildlife acres, then "Wildlife acres can't be more than total acres" shows
   under Wildlife acres without Save being tapped. Changing Total acres to
   "1,000" clears it. Clearing Total acres shows "Enter the total acres" under
   Total acres. [widget]
3. Given the property step of the import and edit wizards, then AC2 holds the
   same way, and Next doesn't advance while either error shows. [widget]
4. Given a Sprint 1 property with 50 wildlife acres and no total, then opening
   "Edit property" shows no error until either field is changed or Save is
   tapped. Save then shows "Enter the total acres" and saves nothing. (Sprint
   1 accepted wildlife acres with no total.) [widget]
5. Given `minimumAcreageNotice(wildlifeAcres:, ecoregionKey:, data:)` with
   fixture data where Blackland Prairies has one range, 12.5–16.7 acres; Edwards
   Plateau has two, 14.3–20 acres "in the eastern part" and 25–50 acres "in the
   western part"; Llano Uplift has none; and the highest `max` is 100 acres
   (S02-2 AC8), then it returns nothing, a helper or a note, with the texts of
   the shared labels' "Minimum acreage note" (the test embeds them):
   - Blackland Prairies with 10 or 16.69 acres: the note "Appraisal districts
     in the Blackland Prairies set a minimum between 12.5 and 16.7 acres; check
     yours." followed by the explanation;
   - Blackland Prairies with 16.7 or 200 acres: the helper "Appraisal districts
     in the Blackland Prairies set a minimum between 12.5 and 16.7 acres.";
   - Edwards Plateau with 30 acres: the note starting "The Comptroller splits
     the Edwards Plateau in two: appraisal districts in the eastern part set a
     minimum between 14.3 and 20 acres, and in the western part between 25 and
     50 acres; check yours.", then the explanation. With 50 acres: the helper
     made of that sentence ending "50 acres.";
   - no ecoregion with 10 acres: the explanation, then "Set the ecoregion to
     see its range." No ecoregion with 100 acres or more: nothing;
   - Llano Uplift with 10 acres: the explanation, then "Check with your
     appraisal district for its minimum.";
   - empty or invalid wildlife acres: nothing.
   It never returns a warning or an error, never names a county, and never
   gives one number as the minimum. Comparisons are strict: "below" means less
   than the top of the range. (This replaces the earlier per-county texts, Q82.)
   [unit]
6. Given the property form, and the property step of the import and edit
   wizards, with Blackland Prairies chosen, then typing "10" into Wildlife acres
   shows the note as the user types, with `Icons.info_outline` in the helper
   style (shared labels), not `Icons.warning_amber`, the caution style or the
   error color. Typing "20" shows the helper instead. The note has no button,
   checkbox or question: nothing asks whether the tract was made smaller. Save
   and Next are still allowed, and 10 is stored. [widget]
7. Given the note or helper showing, when the ecoregion is changed or set to
   "Not set", then it is worked out again without retyping. Picking, changing
   or clearing the county changes nothing (S02-6 AC7). [widget]
8. Given the form with the Edwards Plateau note showing (the longest), then it
   passes `textContrastGuideline` in both themes, and on a 360 × 640 screen the
   note's full text shows, wrapped, with no ellipsis. [widget]

**Notes for the developer**

- Files: `core/domain/property_input.dart` (`acreageErrors`,
  `minimumAcreageNotice`), the S02-7 field wiring, and the shared acreage
  fields in `features/properties/`.
- The limit's two checks are data validations, so they block (NFR-15 as the
  owner refined it on 2026-11-30). S02-19 only moves the minimum acreage note
  to the shared advice widget, with its "Source" link to 96-354.
- The range is compared with wildlife acres, as the owner asked. The note shows
  when wildlife acres are below the top of the range (the highest `max`, for a
  split ecoregion), since a district may set its minimum anywhere in it. With
  no ecoregion, or one without a range, the top is S02-2's
  `highestMinimumAcresMax`, so a property with 100 acres or more never gets the
  note.
- Why the range and not a county figure (Q82, Q83): S02-2's round 2 handoff
  found that each appraisal district picks its minimum within its region's
  range, and no reachable source publishes the districts' figures.
- Why a note and not a warning (Q37): the Comptroller's guidelines (96-354,
  pp. 5–6 and the FAQ, quoted in S02-2's handoff) say the minimum applies only
  to a tract made smaller since Jan 1 of the previous year, and every year to
  tracts in a wildlife management property association or managed for an
  endangered or threatened species or species of concern, which have lower
  minimums. For other tracts "there is no minimum acreage requirement". The
  app can't tell which case a property is in, and the owner chose not to ask.
- The note uses Exhibit 3's standard ranges only. The lower WMPA/ES ranges are
  mentioned in the explanation but not shown.
- Keep the note's fixed sentences in one constant beside
  `minimumAcreageNotice`, so the wording changes in one place. The range
  sentence uses each range's `part` from the data (S02-2 AC3).
- Widget tests use fixture ecoregion data. The real values come from S02-2.

**Handoff (developer, 2026-11-30)**

- Domain (`app/lib/core/domain/property_input.dart`):
  - `acreageErrors(totalAcres:, wildlifeAcres:)` returns `(total:,
    wildlife:)`. Total acres is required ("Enter the total acres") whenever
    Wildlife acres has any text. `wildlifeAcresError` (S02-7's table) still
    gives the wildlife side.
  - `minimumAcreageNotice(wildlifeAcres:, ecoregionKey:, data:)` returns
    `AcreageNotice(kind, text)`, with kind `helper` or `note`, or null:
    - with ranges: below the top of the ecoregion's range, the note (the
      range sentence, then the explanation); at or above, the helper;
    - with no ecoregion (or a key the data doesn't have, as in D02-5), or one
      with no range: below `highestMinimumAcresMax`, the note with no
      number and the matching ending; otherwise nothing.
  - The fixed sentences are constants beside it: `minimumAcreageExplanation`,
    `setEcoregionEnding`, `checkDistrictEnding` and
    `totalAcresRequiredMessage`. The range sentence uses each range's
    `part` from the data.
  - The domain file now imports `core/catalog/ecoregion_data.dart` (pure
    Dart) for AC5's signature.
- UI:
  - `app/lib/features/properties/acreage_notice.dart`: `AcreageNoticeView`
    shows the note with `Icons.info_outline`, or the helper alone. Both use
    `bodySmall` in `onSurfaceVariant`, wrapping in full, with nothing to
    tap.
  - `acreageNoticeFor` gives that widget, or nothing while the data is
    loading or failed.
  - Property form and property step:
    - Total and Wildlife acres validate through `acreageErrors`, and each
      re-checks the other as the user types.
    - The notice is Wildlife acres' `InputDecoration.helper`. It updates
      as the user types, and when the ecoregion changes, since both rebuild
      the field.
    - The county plays no part.
  - The edit wizard (S02-13) will reuse `PropertyStep`.
- In the app with the real data, the ranges come from 96-354 through Q79's
  table, so a note reads, e.g., "… in the Blackland Prairie set a minimum
  between 12.5 and 16.7 acres; check yours." (the name as the file has it,
  `recheck` true).
- Sprint 1 tests changed:
  - `properties_qa_test.dart`'s "wildlife acres alone, with no total,
    save" (S01-7 AC3) now expects S02-8's rule: "Enter the total acres", and
    nothing saved.
  - The same file's AC9 edit test now lets the focused Total acres field
    finish scrolling its caret into view before scrolling to "Remove owner".
    The note makes the form taller, and that scroll undid the test's
    `ensureVisible`, so the tap missed. It's test timing only; the app is
    unchanged.
- Tests (17):
  - `app/test/core/domain/acreage_test.dart` (7 unit: AC1's table, AC5 with
    its fixture, the shared labels' texts embedded, and the "never a county
    or one number" check);
  - `app/test/features/properties/acreage_test.dart` (10 widget: AC2, AC3,
    AC4 twice, AC6 on the form and on the step, AC7, AC8 contrast in both
    themes, and AC8 on 360 × 640, where the text wraps in full with no
    ellipsis and no overflow).

**QA (2026-11-30, round 4: AC5–AC8 only)**

- AC5 to AC8 pass at commit `ad888db`. AC1 to AC4 were not checked, as
  agreed: they were rewritten under NFR-15 and are reworked with S02-19.
  The status is In progress until then.
- With the real data: every ecoregion's note and helper read as the shared
  labels say, strictly below the top of the range; no ecoregion, a key the
  data lacks and Sprint 1 text give the explanation and "Set the ecoregion
  to see its range."; invalid acres give nothing; the note follows each
  keystroke and each ecoregion change, and the county changes nothing; the
  longest real note (Gulf Prairies and Marshes) wraps in full at 320 and
  360 dp and passes the contrast guideline in both themes.
- For the rework (observation 36): today Total acres blocks with "Enter the
  total acres" when wildlife acres are entered alone, and QA's
  `QA S01-7 AC3 (S02-8): wildlife acres alone, with no total, don't save`
  (changed by the developer) expects that. AC2 and AC4 now say Save works
  with a caution, so that test changes back with the rework.
- QA tests: `app/test/core/domain/minimum_acreage_note_qa_test.dart` and
  `app/test/features/properties/minimum_acreage_note_qa_test.dart`. Details
  are in `docs/qa/sprint-02-report.md`.

**QA (2026-11-30, round 5: AC1–AC4 as built)**

- AC1 to AC4 pass at commit `df3983a`, as blocking validations under the
  refined NFR-15 (PLN-14). With AC5–AC8 from round 4, every criterion
  passes, so **S02-8 is Done**.
- Observation 36 is resolved: the blocking behaviour is right, and
  `QA S01-7 AC3 (S02-8): wildlife acres alone, with no total, don't save`
  is right as the developer changed it.
- Checked as the user types on "Add property", "Edit property" and the
  import's property step: each error in the error color with no label,
  link or advice in its field; Save and Next store nothing while either
  shows; equal acres save; a Sprint 1 property with wildlife acres and no
  total opens quietly. While the wildlife-acres error shows, it replaces
  the minimum note; the note and its source link come back once the error
  clears.
- The edit wizard (S02-13) reuses `PropertyStep`; AC3's edit-wizard part
  is checked with S02-13.
- QA tests: `app/test/core/domain/acreage_limit_qa_test.dart` and
  `app/test/features/properties/acreage_limit_qa_test.dart`.

---

### S02-9 "I prepared this plan myself"

Status: Done
Traces: PLN-2 (preparer), PLN-1 (owners); the owner's request of 2026-11-29

As a landowner who wrote my own plan, I want to say so with one tick, so that I
don't type my own name as the preparer.

**Acceptance criteria**

1. Given the property step (import and edit), then a checkbox "I prepared this
   plan myself" shows under "Prepared by". It is unticked for a new draft.
   [widget]
2. Given it is ticked, then the "Prepared by" text field is replaced by
   read-only text built from the property's owners:
   - ["Jane Doe"] shows "Jane Doe (landowner)";
   - ["Jane Doe", "John Doe"] shows "Jane Doe and John Doe (landowners)";
   - [] shows "The landowner", with the helper "Add the owners' names in Edit
     property to show them here." [widget]
3. Given it is unticked again, then the text field returns with whatever was
   typed before it was ticked. Outside the box, the field keeps S02-7's rules.
   [widget]
4. Given Next, then the draft stores:
   - `prepared_by_owner` true and `preparer` null when ticked;
   - `prepared_by_owner` false and the trimmed text when unticked. [widget]
5. Given `preparerLabel(preparedByOwner:, preparer:, owners:)`, then it gives
   AC2's texts, "A, B, C and 1 more (landowners)" for four owners, the preparer
   text when not ticked, and null when not ticked with no text. [unit]
6. Given a saved plan with the box ticked, then Review (S01-9 AC13) and the Plan
   screen (S02-13) show the label under "Prepared by". After the owners change
   in Edit property, both show the new names. [widget]

**Notes for the developer**

- Only the flag is stored (`plan_versions.prepared_by_owner`, S02-5). The names
  are read from the property each time, so the label stays right when owners
  are added later (Q39). When sign-in and members arrive (USR-4), the flag could
  name the signed-in user instead.
- `preparerLabel` goes in `core/domain/formatting.dart` and uses the capped list
  from the shared labels.
- Edit drafts copy the flag (S02-12 AC1).

**Handoff (developer, 2026-11-29)**

- Domain (`app/lib/core/domain/formatting.dart`):
  - `cappedList` builds the shared labels' capped list ("A, B, C and 2
    more", no Oxford comma).
  - `preparerLabel(preparedByOwner:, preparer:, owners:)` builds AC2's and
    AC5's texts. Blank owner names are skipped; the preparer text is
    trimmed.
  - `noOwnersHelper` is the helper text for no owners.
- Property step (`app/lib/features/import/property_step.dart`):
  - The checkbox "I prepared this plan myself" (a leading
    `CheckboxListTile`) sits under "Prepared by" and starts from the draft's
    `prepared_by_owner`.
  - Ticked, the text field is replaced by a read-only "Prepared by" box
    (key `prepared-by-owners`) with the owners' label, plus the helper when
    there are none. The typed text stays in its controller, so unticking
    brings it back with S02-7's 100-character rule.
- Saving: `PropertyStepValues.preparedByOwner`. `savePropertyStep` stores
  the flag and a null `preparer` when ticked, otherwise the trimmed text.
  The S02-5 CHECK backs this up.
- Review (`review_step.dart`): "Prepared by" shows `preparerLabel`, or "Not
  set". It reads the property's owners each time, so new owner names show
  at once (Q39).
- Not in this story yet:
  - the Plan screen's "Prepared by" (S02-13);
  - edit drafts copying the flag (S02-12);
  - the edit wizard's property step (S02-13), which will reuse
    `PropertyStep`.
- Tests (11):
  - `app/test/core/domain/preparer_label_test.dart` (3 unit, AC5 and the
    capped list).
  - `app/test/features/import/prepared_by_test.dart` (8 widget: AC1, AC2
    for one, two and no owners, AC3, AC4 both ways, and AC6 on Review).
    For AC6 the owners are changed through `PropertyRepository.update`, as
    Edit property saves them, while Review is open.

**QA (2026-11-30, round 3)**

- **Done** at commit `0f0df2a` (code from `b41022c`). All 6 criteria pass
  for the import wizard and Review.
- Checked:
  - a saved flag opens the box ticked;
  - three, four and seven owners, blank and padded names, and four
    100-character names at 320 dp;
  - the read-only box can't be typed into, and the step meets both
    guidelines in both themes;
  - ticking and unticking twice brings back the typed text, and a
    101-character preparer isn't checked while ticked;
  - the raw `prepared_by_owner` and `preparer` values, and "Save plan"
    keeping the flag on the active version;
  - Review after the owners are changed in the real Edit property screen
    while the import is open, after they are removed, and unticked.
- Still to check with S02-12 and S02-13, which don't exist yet: AC1 on the
  edit wizard's property step, AC6 on the Plan screen, and edit drafts
  copying the flag (S02-12 AC1).
- QA tests: `app/test/features/import/prepared_by_qa_test.dart`. Details
  are in `docs/qa/sprint-02-report.md`.

---

### S02-10 Plan documents: more types, and several files in one list

Status: Done
Traces: IMP-1 (documents: PDF, DOC, DOCX, ODT, RTF and TXT, in one list; 50 MB per file, and 100 files or 300 MB per plan version; each opens in another app), PLN-3, PLN-4, NFR-2; the owner's decisions of 2026-11-29 (Q40 to Q42)

As a landowner whose plan isn't a single PDF, I want to attach its files as they
are, so that I don't have to convert or combine them first.

A plan version's attached files are one ordered list. This story attaches
documents to it, several at a time if needed. S02-11 adds page photos to the
same list and lets the list be reordered (Q41).

**Acceptance criteria**

1. Given `planDocumentType(fileName)`, then it reads the extension, ignoring
   case, and returns:

   | Extensions | Kind | MIME type | Type name |
   | --- | --- | --- | --- |
   | pdf | document | `application/pdf` | PDF |
   | doc | document | `application/msword` | Word |
   | docx | document | `application/vnd.openxmlformats-officedocument.wordprocessingml.document` | Word |
   | odt | document | `application/vnd.oasis.opendocument.text` | OpenDocument text |
   | rtf | document | `application/rtf` | RTF |
   | txt | document | `text/plain` | text |
   | jpg, jpeg | image | `image/jpeg` | JPEG |
   | png | image | `image/png` | PNG |
   | heic | image | `image/heic` | HEIC |
   | heif | image | `image/heif` | HEIC |
   | tif, tiff | image | `image/tiff` | TIFF |

   "Plan.pages", "Plan.xlsx", "Plan.zip", "Plan.gif", "Plan", "Plan." and
   ".pdf" give null. Images are attached as page photos (S02-11). [unit]
2. Given step 1 with nothing attached, then it says "Attach your plan so you can
   open it while you enter it: one or more PDF, Word, OpenDocument, RTF or text
   files. You can also enter your plan without it." It has the buttons "Choose
   documents" (it was "Choose PDF or DOCX", S01-8 AC7) and "Continue without a
   document". The picker is asked for the six document extensions and allows
   several files. [widget]
3. Given the picker returns `Plan.DOC`, `Plan.odt`, `Plan.rtf` and `Plan.TXT`
   in one pick, then:
   - each is attached as in S01-8 AC7: copied to `<documentId>.<extension in
     lowercase>`, with its own `planSource` document row and the MIME type from
     AC1;
   - they are added to the end of the list, in the picker's order;
   - the step shows one row per file, as in the shared labels: the file name,
     the subtitle "Document · <size>", and a menu button with the tooltip "File
     options";
   - tapping a row opens that one file (S01-8 AC12);
   - the button "Add documents" shows, and what it picks goes after the last
     file.
   (This replaces S01-8 AC7's "Open" and "Replace" buttons.) [widget]
4. Given a pick that includes a file AC1 doesn't know, or an image (page photos
   come in S02-11), then a snackbar names the first such file: "Plan.pages
   can't be attached. Choose PDF, Word (DOC or DOCX), OpenDocument (ODT), RTF or
   text (TXT) files." Nothing from that pick is stored. (This replaces S01-8
   AC9's message.) [widget]
5. Given a pick, then these limits are checked before anything is copied. They
   count every file already attached to the plan version, documents and page
   photos alike (Q42):
   - a file larger than 50 MB (50,000,001 bytes) gives "Plan.pdf is larger than
     50 MB, so it can't be attached." 50,000,000 bytes is accepted;
   - more than 100 files in all gives "A plan can have up to 100 attached
     files, counting documents and page photos together.";
   - more than 300 MB in all gives "These files would take the plan's
     attachments past 300 MB. Remove some files or attach smaller ones."
   When any check fails, nothing from that pick is attached. Exactly 100 files
   and exactly 300,000,000 bytes are accepted. If the picker doesn't give a
   size, each copy is checked, and the pick's copies are deleted when a limit
   is passed. [unit for `checkAttachmentLimits`, widget for the messages]
6. Given a row's "File options" menu, then it has "Replace" and "Remove" (S02-11
   adds the moves):
   - "Replace" opens the document picker for one file. The new file takes that
     row's place in the list, and the old one is removed as below. (This moves
     S01-8 AC10's "Replace" into the menu.)
   - "Remove" opens a dialog "Remove Plan.odt?" that says "It will be removed
     from the plan. Nothing else in the plan changes." with "Cancel" and
     "Remove". Remove unlinks the file, and `releaseIfUnlinked` (S02-5)
     soft-deletes its document row and deletes its copy after the commit. The
     other files keep their order.
   - Removing the last file shows step 1's empty state. [widget]
7. Given `DocumentOpener` reports that no app can open a file, then the snackbar
   says "No app on this phone can open <type name> files. Install one from the
   Play Store and try again.", e.g. "RTF files". Only the tapped file is opened,
   never the whole list. (This replaces S01-8 AC12's "No app on this phone can
   open this file.") [widget, with a fake opener]
8. Given the wizard's "Discard import" (S01-8 AC6), then the dialog "Discard this
   plan import?" says:
   - with one file attached: "The attached file and the plan entered in the
     wizard will be deleted. Property details, such as county and acres, stay
     on the property.";
   - with several, e.g. 4: "The 4 attached files and the plan entered in the
     wizard will be deleted. Property details, such as county and acres, stay
     on the property.";
   - with nothing attached: "The plan entered in the wizard will be deleted.
     Property details, such as county and acres, stay on the property."
   Discard deletes every attached file's link, document row and copy. What else
   Discard deletes is unchanged. (This replaces S01-8 AC6's text, as the Sprint
   1 handoff and QA observation 15 suggested.) [widget]
9. Given two or more files are attached, when the AppBar action "View plan
   document" is tapped on steps 2–5, then a bottom sheet "Plan files" lists
   them in their order, with the rows as on step 1, and tapping one opens that
   one file. With exactly one file, the action opens it directly, as before
   (S01-8 AC12). Review's "Plan document" (S01-9 AC13) shows the shared label:
   "Plan.DOC" when it is the only file, and "4 documents" for AC3's pick.
   [widget, with a fake opener]
10. Given a phone, when a real DOC, DOCX, ODT, RTF and TXT file are attached in
    one pick and each is opened from its row, then record for each whether it
    opened, in which app, or whether it showed the AC7 message. [manual, Needs
    device]

**Notes for the developer**

- `core/domain/plan_document.dart`:
  - replace `planDocumentExtensions` and `planDocumentMimeTypes` with the AC1
    table (`PlanFileType`: extensions, kind, MIME type and type name);
  - add `checkAttachmentLimits(attachedSizes:, pickedSizes:)`, which returns the
    AC5 message or null, with each limit as a named constant;
  - add `planDocumentLabel` for the shared "Plan document" label.
- `PlanFilePicker` takes the extensions to offer and whether several files may
  be picked. Use the installed `file_picker`'s multiple-selection option, and
  check its API.
- Attaching a pick, replacing and removing each run in one transaction (S02-11
  AC11 lists them all). Copies are deleted after the commit, as in Sprint 1.
- In the edit wizard (S02-13), Replace and Remove change only the draft's links
  (S02-12). The saved version's document is deleted only when no version links
  it any more (S02-5).

**Handoff (developer, 2026-11-30)**

Built together with S02-11, which shares the list, the service and the
tests. Where S02-11 replaces part of a criterion here (AC2's text, AC4's
image rule and the message's ending), the code and tests follow S02-11.

- Domain (`app/lib/core/domain/plan_document.dart`, pure Dart):
  - `PlanFileKind` (`document`, `image`), `PlanFileType` and `planFileTypes`
    (AC1's table). `planDocumentExtensions` and `planDocumentMimeTypes` are
    gone. `planDocumentType(fileName)` reads the extension, ignoring case;
    `planDocumentExtension` gives it in lowercase. `planFileExtensions(kind)`
    is what each picker offers. `storedFileType` and `storedFileKind` read a
    saved row's type from its name, or else its MIME type.
  - Limits as named constants: `maxPlanFileBytes` (50,000,000),
    `maxPlanFiles` (100) and `maxPlanFilesTotalBytes` (300,000,000).
    `checkAttachmentLimits(attachedSizes:, pickedSizes:)` returns the first
    message passed, per file, then count, then total. A size the picker
    didn't give (null or negative) passes the per-file check and counts as 0
    until the copy is measured.
  - Texts: `fileTooLargeMessage`, `tooManyFilesMessage`,
    `tooManyBytesMessage`, `unsupportedFileMessage`, `noAppToOpenMessage`,
    `planFileSubtitle` ("Document · 2.4 MB"), `planDocumentLabel` (the
    shared "Plan document" label) and `discardImportMessage` (AC8).
- Picked files are untrusted:
  - `planFileName` keeps only the name after the last `/` or `\`, removes
    control and bidirectional formatting characters (U+202E can make
    "Plan.exe" look like "Plan.pdf"), trims it, and shortens a name over
    255 characters in the middle, keeping its extension. An empty name
    becomes "Unnamed file". The cleaned name is the one stored, shown and
    checked.
  - The name is never part of a path: copies are
    `documents/<propertyId>/<documentId>.<extension>`, with the extension
    from AC1's list.
  - Every copy is read through a limit that stops it once it passes 50 MB,
    whatever size the picker gave, so a wrong or missing size can't fill
    the phone. The partial copy is deleted (`LocalDocumentStore` already
    did that for a failed read).
  - The limits are checked before copying, with the picker's sizes, and
    again inside the transaction with the copies' measured sizes.
  - Types come from the extension, as AC1 says. No story this sprint asks
    for a check of the first bytes, so none is made (S03-14's
    `sniffPhotoType` is Sprint 3's).
- Picker (`app/lib/core/data/plan_file_picker.dart`):
  - `PlanFilePicker.pickFiles(extensions:, allowMultiple:)` returns a list,
    or null when cancelled. It replaces `pickPlanDocument`.
  - On file_picker 13.4.1, `FilePicker.pickFiles` always allows several
    files and returns an empty list when cancelled. `FilePicker.pickFile`
    picks one, and Replace uses it. Both use `FileType.custom` with the
    extensions.
- Service (`app/lib/core/data/plan_import_service.dart`):
  - `attachFiles(draftId, files)` appends a pick, in the picker's order.
    `attachDocument` is now that for one file and appends: it no longer
    replaces the draft's files.
  - `replaceFile`, `removeFile`, `removeAllFiles` and `moveFile`.
  - Refusals are `PlanFileRefused` (sealed): `UnsupportedPlanDocument` and
    `AttachmentLimitExceeded`, each with the message to show.
  - Each call is one transaction. Copies of released files are deleted
    after the commit. A failed pick deletes its own copies.
  - `removeFile` does nothing for a file that isn't the draft's, so it can't
    release a file no version links (for example a later receipt).
  - Every call refuses a version that isn't a draft (`StateError`).
- UI:
  - `app/lib/features/import/attach_step.dart`: the empty state, and the
    list in a `SliverReorderableList` (S02-11's drag handles), through the
    new `WizardStepBody.slivers`.
  - Each row has "File options": "Move up" and "Move down" when they apply,
    then "Replace" and "Remove". Remove asks first. Replace offers the
    picker of the row's kind, for one file.
  - Copy failures show "The file couldn't be attached." ("The files …" for
    several), as in Sprint 1.
  - `app/lib/features/plan/plan_files.dart` (new, for the Plan screen in
    S02-13 too): `PlanFileTile` (the shared row), `openPlanDocument` (moved
    from `wizard_layout.dart`, with AC7's message) and `viewPlanDocuments`.
    That opens one file directly, or shows the "Plan files" sheet for
    several.
  - The sheet's rows have the title and subtitle of step 1's rows, but no
    menu or handle, since files are changed on step 1. Tapping a row closes
    the sheet and then opens that file, so a message about it isn't hidden
    behind the sheet.
  - `import_wizard_screen.dart` passes the draft's files to step 1 and
    Review, and counts them in the discard dialog. It waits for the files
    to load, so step 1 doesn't flash its empty state.
  - `review_step.dart`: "Plan document" uses `planDocumentLabel`.
  - `core/data/mappers.dart`: `DocumentFileType` gives a row's type, kind
    and summary.
- Sprint 1 tests changed for the criteria this story replaces. Behaviour
  assertions are unchanged; button labels, texts and the Replace path are
  the new ones:
  - `import_wizard_test.dart`:
    - AC6's cancel test has AC8's text for no files;
    - AC7, AC8, AC9 and AC12 use "Choose documents";
    - AC7 checks the row and "File options", not "Open" and "Replace";
    - AC9 refuses `Plan.pages`, `Photo.gif` and `Plan` with the new
      message (DOC and JPG are now attached);
    - AC10 replaces through the menu;
    - AC12 opens from the row, with AC7's message.
  - `plan_document_test.dart`: S01-8's PDF/DOCX type tests are replaced by
    AC1's.
  - `plan_import_service_test.dart`: the type test uses unknown types, and
    the AC10 replace test calls `replaceFile`.
  - QA's `import_wizard_qa_test.dart`, `plan_import_service_qa_test.dart`,
    `plan_document_repository_qa_test.dart` and `end_to_end_qa_test.dart`:
    the same label changes. Their "attach again to replace" steps call
    `replaceFile` (or the menu) now, with their assertions unchanged.
  - `test/support/test_app.dart`:
    - `FakePlanFilePicker` has `nextFiles` (with `next` kept for one file)
      and records each pick's `requests`;
    - `FakeDocumentStore` counts the bytes when the picker gives no size;
    - new `fileOption(tester, fileName, option)`.
- No new packages. No schema change, so no build_runner or migration change
  (build_runner leaves the tree unchanged).
- Tests (S02-10 and S02-11 together): 79 in three files, 78 of them new
  (the size format test is Sprint 1's):
  - `app/test/core/domain/plan_document_test.dart` (22 unit: AC1, the
    limits, the labels and messages, file names);
  - `app/test/core/data/plan_files_service_test.dart` (29 unit: attach,
    replace, move and remove; the limits with given, missing and wrong
    sizes, including a real store; S02-11 AC11's transactions);
  - `app/test/features/import/plan_files_test.dart` (28 widget). For this
    story: AC2, AC3, AC4, AC5 (the three messages), AC6 (twice), AC7, AC8
    (0, 1 and 4 files) and AC9 (twice).
- Assumption (AC4, AC5): only the snackbar shows. The picker isn't reopened.
- Manual, Needs device: AC10. Two things to watch:
  - Android's picker filters by the MIME types it maps the extensions to.
    On older Android versions that can't map `heic`, `heif` or `odt`, those
    files may be hidden in the picker.
  - We open RTF as `application/rtf` (AC1), while some apps register only
    `text/rtf`. If an RTF file shows AC7's message on the phone, that may be
    why.
- Verify (from `app/`): `flutter test test/core/domain/plan_document_test.dart
  test/core/data/plan_files_service_test.dart
  test/features/import/plan_files_test.dart
  test/features/import/import_wizard_test.dart`.

**QA (2026-11-30, round 4)**

- **Done** at commit `ad888db`. AC1 to AC9 pass and AC10 is `Needs
  device` (on the owner's checklist with S02-11 AC13).
- Checked beyond the developer's tests: sizes the picker gets wrong are
  caught on the measured copies (300 MB exactly accepted, one byte more
  refused, every copy of the pick deleted); Replace at 100 files and at
  300 MB; the "no app" message and MIME type for all 13 extensions and for
  Sprint 1 rows; the "Plan files" sheet on steps 2 to 5; Cancel in every
  dialog; nothing else starts while a pick is copied.
- Untrusted names: folders, controls and bidi overrides are dropped, the
  copy's path never holds the name, and names over 255 characters keep
  their extension and wrap at 320 dp. `planFileName` keeps U+061C, U+2028,
  U+2029, U+200B and U+FFFE; none can disguise a type (observation 37).
- Step 1's empty state, from S01-8, overflows at large text sizes
  (observation 38; a device checklist step).
- QA's earlier tests that the developer changed keep their assertions.
- QA tests: `app/test/core/data/plan_files_qa_test.dart` and
  `app/test/features/import/plan_files_qa_test.dart`. Details are in
  `docs/qa/sprint-02-report.md`.

**Follow-up: QA observations 38 and 39 (developer, 2026-11-30)**

- **38, step 1's bar at large text.** The empty state's "Continue without
  a document" now takes the bar's width (an `Expanded` with the button
  aligned right), so its label wraps instead of overflowing.
  - New test (failed before the change at all three sizes): `S02-10 AC2
    (QA observation 38): on a 320 dp screen at 1.0x, 1.5x and 2.0x text,
    step 1's empty state fits and "Continue without a document" wraps
    instead of overflowing`, in `plan_files_test.dart`.
  - Each size taps the button and reaches step 2.
- **39, `attachDocument`.** Removed from `PlanImportService`, which the app
  never called. Tests keep the one-file shorthand through the
  `AttachDocument` extension in `test/support/test_app.dart`, which calls
  `attachFiles`. The test files that use it import it by name.

**QA (2026-11-30, round 6b)**

- **Done** at commit `89c3a9d`. AC1 to AC9 still pass and AC10 is still
  `Needs device`.
- Observation 38 is resolved: with Roboto loaded (the font round 4
  measured with), step 1's empty state doesn't overflow at 320, 360 and
  411 dp and 1.0x to 2.0x text. "Continue without a document" stays on
  screen, at least 48 dp tall, wraps at 2.0x on 320 dp and still goes on
  to step 2. The device checklist step is updated: expect the label to
  wrap.
- Observation 39 is resolved: `app/lib/` no longer has `attachDocument`.
- QA tests: `app/test/features/import/attach_bar_qa_test.dart`. Details
  are in `docs/qa/sprint-02-report.md` ("Round 6b").

---

### S02-11 Photos or scans of a plan's pages, in one list with its documents

Status: Done
Traces: IMP-1 (photos or scans of the pages: JPG, PNG, HEIC and TIFF, mixed with documents in one list in page order that can be reordered), PLN-3, PLN-4, NFR-2; the owner's decisions of 2026-11-29 (Q40 to Q42)

As a landowner with a paper plan, or a plan with a handwritten amendment, I want
to attach photos of the pages alongside any documents, in order, so that I can
read the whole plan while I enter it and keep it with the plan.

A plan version's files are one ordered list that can mix documents (S02-10) and
page photos (Q41, answered by the owner on 2026-11-29). A typical case is the
plan's PDF followed by photos of a handwritten amendment. Reordering and
removing work across the whole list, whatever each file's kind, and each file
opens on its own in another app.

**Acceptance criteria**

1. Given step 1 with nothing attached, then it also has the button "Choose page
   photos", and its text reads "Attach your plan so you can open it while you
   enter it: documents (PDF, Word, OpenDocument, RTF or text), photos or scans
   of its pages (JPG, PNG, HEIC or TIFF), or both. You can also enter your plan
   without it." The photo picker allows several files and offers the image
   extensions from S02-10 AC1. [widget]
2. Given `Plan 2024.PDF` (2,400,000 bytes) is attached, when "Add page photos"
   picks `IMG_0001.HEIC` (2,100,000 bytes), `IMG_0002.jpg` and `Scan 3.TIFF`,
   then:
   - each photo is copied to `documents/<propertyId>/<documentId>.<extension>`
     and gets a `planSource` document row with its MIME type and size;
   - they are linked after the PDF, at positions 2 to 4, in the picker's order;
   - the step shows four rows in that order: "Plan 2024.PDF" with "Document ·
     2.4 MB", then "IMG_0001.HEIC" with "Page photo · 2.1 MB", then
     "IMG_0002.jpg" and "Scan 3.TIFF", each with "Page photo · <size>";
   - tapping a photo's row opens that one photo;
   - the buttons "Add documents", "Add page photos" and "Remove all" show.
     "Remove all" shows whenever two or more files are attached. [widget]
3. Given a row's "File options" menu (S02-10 AC6), then it also has "Move up"
   (not on the first row) and "Move down" (not on the last row), and rows can be
   dragged by a handle. Moves work across the whole list, whatever each file's
   kind: after "Move up" on `IMG_0001.HEIC` in AC2's list, it is first and the
   PDF second. Positions are saved at once, 1 to n with no gaps. With one file,
   the menu has no moves. A photo's "Replace" opens the photo picker for one
   file. [widget]
4. Given "Remove all", then a dialog "Remove all 4 files?" says "They will be
   removed from the plan. Nothing else in the plan changes." with "Cancel" and
   "Remove". Remove removes every file, documents and photos, as S02-10 AC6
   removes one, and step 1's empty state shows. Given "Remove" on one of AC2's
   four files (S02-10 AC6), then the other three keep their order, at positions
   1 to 3. [widget]
5. Given "Add documents" or "Add page photos", then the picked files go after the
   last file, whatever its kind: "Add documents" picking `Amendment.docx` after
   AC2's four puts it fifth. [widget]
6. Given a pick, then S02-10 AC5's limits count documents and page photos
   together:
   - with a PDF and 98 photos attached, a pick of 1 photo is accepted (100
     files), and a pick of 2 gives "A plan can have up to 100 attached files,
     counting documents and page photos together." and attaches neither;
   - with a 40,000,000-byte PDF and photos totalling 259,000,000 bytes
     attached, a 1,000,000-byte photo is accepted (exactly 300,000,000 bytes),
     and a 1,000,001-byte photo gives the 300 MB message;
   - a photo over 50 MB gives "<file name> is larger than 50 MB, so it can't be
     attached."
   [unit for `checkAttachmentLimits`, widget for one message]
7. Given either picker, then every file it returns that S02-10 AC1 knows is
   attached as its kind. A document picked through "Add page photos", or a
   photo through "Add documents", is accepted, since one list can mix them
   (Q41). A file AC1 doesn't know rejects the whole pick, and S02-10 AC4's
   message now ends "…RTF or text (TXT) files, or photos of the pages (JPG, PNG,
   HEIC or TIFF)." [widget]
8. Given "View plan document" on steps 2–5 with AC2's four files, then the "Plan
   files" sheet (S02-10 AC9) lists the document and the photos in their order,
   with the same rows as step 1. Tapping one opens that one file with its MIME
   type. With no app for it, S02-10 AC7's message names the type, e.g. "HEIC
   files". With exactly one file, a document or a photo, the action opens it
   directly. [widget, with a fake opener]
9. Given Review's "Plan document" (S01-9 AC13), then it shows the shared label:
   "1 document and 3 page photos" for AC2's files, "3 page photos" once the PDF
   is removed, "1 page photo" for one photo, and "2 documents and 1 page photo"
   for two documents and a photo. [widget]
10. Given "Discard import" with AC2's four files, then the dialog says S02-10
    AC8's "The 4 attached files and the plan entered in the wizard will be
    deleted. …", and Discard deletes every file's link, document row and copy,
    documents and photos alike. [widget]
11. Given `PlanImportService`, then attaching a pick, adding, moving, replacing,
    removing one file and removing all each run in one transaction, for
    documents and photos alike. If a copy fails, the copies made by that pick
    are deleted and nothing is linked. In an edit draft, a removed file is only
    unlinked while another version still links it (S02-12). [unit]
12. Given step 1 with a PDF and 3 page photos, then it passes
    `androidTapTargetGuideline` and `textContrastGuideline` in both themes.
    [widget]
13. Given a phone, when a real PDF is attached, 3 pages are photographed with
    the camera app and added with "Add page photos", one photo is moved above
    the PDF, each file is opened, and the app is force-stopped and reopened,
    then the four files are still there in the new order. [manual, Needs
    device]

**Notes for the developer**

- Page photos are `documents` rows linked through `plan_documents` with their
  positions, like documents (S02-5). Files are kept as picked, with no resizing
  or conversion. A multi-page TIFF is one page photo.
- A file's kind comes from its extension (S02-10 AC1), not from the button that
  picked it. The two buttons only choose which picker opens.
- Use the installed `file_picker`'s multiple-selection option, and check its
  API. The picker may hand over a JPEG for a HEIC photo; store whatever
  arrives.
- No thumbnails or in-app viewer this sprint: each file opens in another app.
- Keyword suggestions (IMP-5, Next) will need on-device text recognition
  (`google_mlkit_text_recognition`, approved for later sprints) to read page
  photos and scanned PDFs, and text extraction for the S02-10 document types.
  Nothing reads text this sprint.

**Handoff (developer, 2026-11-30)**

The domain, picker, service and file list are S02-10's; see its handoff.
This story's parts:

- Step 1:
  - The empty state has AC1's text, "Choose documents" and "Choose page
    photos". The list shows "Add documents", "Add page photos", and "Remove
    all" from two files up.
  - The photo picker asks for `jpg`, `jpeg`, `png`, `heic`, `heif`, `tif`
    and `tiff`, with several files allowed. A photo's Replace asks for the
    same, for one file.
  - Either picker attaches every file AC1 knows as its own kind (AC7).
- Order (AC3):
  - The menu has "Move up" (not on the first row) and "Move down" (not on
    the last), before "Replace" and "Remove". With one file there are no
    moves and no handle.
  - From two files up, each row has a 48 dp drag handle
    (`ReorderableDragStartListener`). The list is a `SliverReorderableList`
    in the step's own scroll view, so dragging scrolls the step.
  - Each move is saved at once through `moveFile`. A dragged row stays where
    it was dropped until the saved order arrives. If the save fails, the
    saved order shows again with "The file couldn't be moved.".
- "Remove all" (AC4) asks "Remove all <n> files?", then calls
  `removeAllFiles`, and the empty state shows.
- Each row's icon is `Icons.description_outlined` for a document and
  `Icons.image_outlined` for a page photo, with "Document · …" or "Page
  photo · …" under the name.
- Files are kept as picked: copied byte for byte, with no resizing or
  conversion. A JPEG handed over for a HEIC photo is stored under the name
  and extension it arrived with.
- AC6's first example, read the only way that fits S02-10 AC5 and its own
  "(100 files)": the pick of 1 makes a PDF and 99 photos. Taken literally, a
  PDF and 99 photos *before* the pick are already 100 files, so S02-10 AC5
  would refuse the 101st.
  - The tests check that reading: a PDF and 98 photos take 1 photo (100
    files) and refuse 2. They also check that a PDF and 99 photos refuse 1
    more.
  - The analyst may want to reword the example as "with a PDF and 98 photos
    attached".
  - AC6's byte example is consistent as written and is tested as written.
- Tests (in S02-10's three files):
  - widget, 16 for this story: AC1, AC2, AC3 (menu and moves, drag by the
    handle, one file and a photo's Replace), AC4 (Remove all, and one of
    four), AC5, AC6, AC7, AC8 (the sheet with a HEIC message, and one
    photo), AC9, AC10, and AC12 in light and dark;
  - unit: AC2, AC5, AC6 and AC7 at the service level, and AC11 (a link
    that fails, a copy that fails, a replace, move, remove and Remove all
    that fail partway, and an edit draft's file another version links).
  - The AC12 test runs `androidTapTargetGuideline` and
    `textContrastGuideline` on step 1 with the PDF and 3 photos.
- Manual, Needs device: AC13. Also worth checking on the phone: dragging a
  row, and whether the system picker shows HEIC photos from the camera.
- Verify: as in S02-10's handoff.

**QA (2026-11-30, round 4)**

- **Done** at commit `ad888db`. AC1 to AC12 pass and AC13 is `Needs
  device` (on the owner's checklist).
- AC6 is checked as corrected: with a PDF and 98 photos attached, one more
  photo is accepted (100 files, positions 1 to 100) and two are refused with
  the 100-files message, attaching and copying neither, in the service and
  on screen. Documents count the same way.
- Moves at the ends of the list (menu and drag), positions 0 and n+1
  refused with nothing changed, and Review's label at 100 files are
  checked too.
- QA tests: in S02-10's two QA files. Details are in
  `docs/qa/sprint-02-report.md`.

---

### S02-19 Rules advise with a source, never block

Status: Done
Traces: NFR-15 (rules advise and cite their source or are labelled "Recommendation"; validations block), PLN-12 (the coverage warning is a recommendation linking the 3-of-7 rule's source, and never blocks saving), LOG-7 (the 3-of-7 indicator and the on-track warning), PLN-11 (work outside the plan is flagged), PLN-6 (practice years), SCH-2 (catalog default windows), CAD-3 (the minimum acreage note); the main session's decisions of 2026-11-29 and the owner's refinement of 2026-11-30 (Q85 to Q90)

Added on 2026-11-30. This is not the earlier S02-19, which moved to Sprint 3
as S03-1. It is built right after S02-11 and before S02-12.

Refined by the owner on 2026-11-30. NFR-15 is a guiding principle applied case
by case, and data validations block. So the wildlife-acres limit (S02-8),
future entry dates and ranges crossing Dec 31 keep blocking. AC15 and AC16 are
removed, and AC8 now covers only the minimum acreage note. AC13 and AC14 are on
hold until Q90 is answered. The other numbers stay as they were.

As a landowner, I want the app to tell me what the rules say and where that
comes from, but still save my plan and my work as they really are, so that I'm
never stuck and I know why a check matters.

The story has three parts: a references file and one advice widget; sources on
the advice the app already gives; and the checks that used to block, which now
advise. S02-7's table, with its "Blocks / Advises" column, is the full list.

**Acceptance criteria**

References and the advice widget

1. Given `app/assets/catalog/references.json`, when it is parsed with
   `parseReferences(String json)`, then it returns `version` 1, `updated` and
   `references`. Each reference has:
   - an `id`, unique and matching `^[a-z][a-z0-9_]*$`;
   - a `title`, trimmed and non-empty, at most 150 characters;
   - a `url` starting `https://`, with no spaces;
   - a `publisher`, trimmed and non-empty;
   - a `retrievedOn` date that is real and no later than `updated`.
   Anything else gives a `FormatException` naming the id, or the index when it
   is missing. The bundled file has at least `comptroller_96_354` (96-354
   itself) and `three_of_seven_rule` (AC6). S02-1's and S02-2's data sources
   can be references too, so Sprint 3's About screen (S03-20) can list them
   all. [unit]
2. Given `referencesProvider` in a widget test, then it loads the bundled file
   through `rootBundle`, and a malformed asset gives `AsyncError` at once,
   without retries. Advice whose reference id isn't in the file, or shown while
   the file is loading or has failed, shows its text with no link and never
   throws. [widget]
3. Given `AdviceView` (the shared labels' "Advice"), then:
   - sourced advice shows its level's icon, the text and the link "Source:
     <title>";
   - a Recommendation shows the label "Recommendation" before the text, and the
     link "Based on: <title>" only when it names an underlying rule's
     reference;
   - a note shows the info icon and the text only.
   Tapping a link calls S02-4's `openLink` with the reference's `url`, so its
   offline message and "Copy link" apply. [widget, with a fake opener]
4. Given advice under a field and as a banner, then it never disables Save or
   Next and has no close button. Under a field it wraps in full. As a banner it
   uses S01-10's `NoticeBanner` colors for its level. Each link is at least 48
   dp tall. A screen with each kind of advice passes `androidTapTargetGuideline`
   and `textContrastGuideline` in both themes. [widget]

Sources on the advice the app already gives

5. Given Home's 3-of-7 card (S01-10 AC2), then under the status line it shows
   the link "Source: <title of three_of_seven_rule>". The counts and states are
   unchanged. [widget]
6. Given `three_of_seven_rule`, then its title names the rule as 96-354 states
   it, for example with its Tax Code §23.51(7) citation, and its `url` opens
   96-354 at that page (`…/96-354.pdf#page=<n>`). The handoff quotes the
   sentence and gives the page. If 96-354 doesn't state the rule, the developer
   stops and records it for the analyst (Q88). [unit for the file, manual for
   the citation, Needs network]
7. Given the coverage banner on step 3, Review, the Plan screen and Home, then it
   is a Recommendation with S01-5 AC9 and AC10's texts and the link "Based on:
   <title of three_of_seven_rule>": caution for 3 activities, error level for 0
   to 2. Given the on-track warning (S01-5 AC6, with S02-17's text), then it is
   a caution-level Recommendation with the same link, no longer in the error
   color (S01-10's handoff). [widget]
8. Given S02-8's minimum acreage note under Wildlife acres, then it shows
   through `AdviceView` as sourced advice with "Source: <title of
   comptroller_96_354>", and its text is unchanged. Nothing else under the
   acreage fields changes: the wildlife-acres checks are blocking errors (S02-8
   AC1 to AC4), and the warning for a target or amount over total acres stays
   S02-7's `FieldWarning` with no label (S02-7 AC9). (Changed on 2026-11-30 by
   the owner's refinement: the acreage cautions are no longer advice.)
   [widget]
9. Given the practice editor for a catalog practice whose window is still the
   catalog's default, then under the window preview an info Recommendation says
   "Default timing from the app's starter catalog. Use the window your plan
   gives, if it gives one." Once the window is changed, or for a custom
   practice, it doesn't show. When the catalog practice has a `tpwdRef` and
   `references` (S02-3), it shows instead as sourced advice, "Source: <its
   first reference's title>". Saving is unaffected. [widget]

Plans that used to be refused

10. Given step 3 with no activity ticked, then the error-level coverage banner
    shows (AC7), "Tick at least one activity to continue." no longer shows, and
    Next saves the step and opens step 4. (This changes S01-8 AC19 and S02-13
    AC5.) [widget]
11. Given step 4 with a ticked activity that has no practice, then a caution
    Recommendation shows above the sections, and on Review: "Supplemental water
    has no practice yet, so it can't count toward 3-of-7. Add one, or go back
    and untick it." With several: "Supplemental water and Census counts have no
    practices yet, so they can't count toward 3-of-7. Add practices, or go back
    and untick them." (activities joined as in S01-9 AC11). It links "Based on:
    <title of three_of_seven_rule>", and Next works. (This changes S01-9 AC11.)
    [widget]
12. Given a draft with no activities, or with an activity that has no practice,
    then:
    - `checkDraftComplete` no longer reports either, and `activateDraft` and
      `saveEdit` (S02-12) save the draft;
    - a draft with no start year still throws `PlanValidationException`, and
      nothing changes;
    - "Save plan" saves version 1 with the snackbar "Plan saved as version 1";
    - Home for a plan with no practices shows the error-level banner, the 3-of-7
      card with every activity "Not in plan", and "No practices in your plan for
      2026." where the practice list would be.
    (This changes S01-6 AC11, S01-9 AC16 and S02-12 AC10.) [unit for the domain
    and repository, widget for Save plan and Home]
13. **Removed on 2026-11-30 (Q90): the year range stays a blocking validation.**
    S02-7's start- and end-year rules stand as built (4 digits, the start year
    1990 to next year, the end year's range, and the end year not before the
    start year). Nothing to build; S01-8 AC15 is unchanged.
14. **Removed on 2026-11-30 (Q90): account-number characters and repeated
    account numbers or owners stay blocking validations.** S02-7's rules and
    messages stand as built. Nothing to build; S02-7 AC4 and AC8 are
    unchanged.

Entries that used to be refused

15. Removed by the owner on 2026-11-30. Entry dates in the future are a data
    validation and block, as S01-11 AC4 and AC7 say: the date picker ends
    today, and "Date can't be in the future" stays an error (Q86). Nothing to
    build or test here.
16. Removed by the owner on 2026-11-30. A date range crossing Dec 31 is a data
    validation and blocks, as S01-11 AC7 and Q4 say ("A date range must stay
    within one year. Log each year's part separately."). `log_entries`'
    same-year CHECK (S01-6) stays: S02-5's version 2 migration keeps it.
    Nothing to build or test here.
17. Given a 2024–2028 plan with Brush management, when an entry for it is dated
    2029-03-01 (or a practice limited to [2027] is dated in 2026), then a
    caution Recommendation says "Brush management isn't in your plan for 2029,
    so this entry won't count toward 2029's progress or 3-of-7. It's kept with
    the practice and marked "Outside plan years". If the work is part of your
    plan, update the plan." with "Based on: <title of comptroller_96_354>". Save
    works: the entry keeps its `practiceKey`, and its `plan_version_id` is the
    version in effect on its date, or null (Q87). (This changes S01-11 AC9 and
    S02-14 AC7.) [unit for the validator, widget for the form]
18. Given `classifyEntries` for a year, then an entry whose `practiceKey` belongs
    to a practice of any of the property's saved versions, but not to one that
    applies in that year, is in an `outsidePlanYears` group, not unplanned. It
    never counts toward a practice's progress or 3-of-7. (S02-16 later puts
    retired practices first.) In the Entries list it has the chip "Outside plan
    years" instead of "Unplanned". On Home, while a plan is in effect for the
    year, a section "Outside the plan's years" follows "Unplanned work". It says
    "Logged for practices your plan doesn't include in 2026. They don't count
    toward this year's targets or 3-of-7." and has one row per practice, with
    its description, activity label, entry count and the chip. With none, the
    section is absent. (This changes S01-4 AC8, S01-10 AC9 and S01-11 AC12.)
    [unit, widget]

The whole table

19. Given S02-7's table, then on each screen it names, every row marked
    "Advises" never stops Save or Next, and every row marked "Blocks" still
    does, with its message. The tests embed the table's new column. [unit,
    widget]
20. Given a phone in airplane mode, when a plan with 3 activities, one of them
    without practices, is saved, and an entry outside the plan's years is
    logged, then each saves and shows its advice. Tapping a "Source" or "Based
    on" link shows S02-4's offline message. An entry dated tomorrow, and a range
    across Dec 31, are still refused with their errors. (Changed on 2026-11-30.)
    [manual, Needs device]

**Notes for the developer**

- Files:
  - `app/assets/catalog/references.json`, `core/catalog/references.dart`
    (pure Dart) and `references_provider.dart` (`retry: (_, _) => null`);
  - `core/domain/advice.dart`: `Advice` (level, kind, text, reference id),
    pure Dart, so the rules in `core/domain/` return advice rather than
    strings;
  - `features/plan/advice_view.dart`: `AdviceView`, which replaces S02-8's
    `AcreageNoticeView` and uses `NoticeBanner` for banners. S02-7's
    `FieldWarning` stays for the target and amount warnings (AC8).
- Validators: each rule's result is an error (blocks) or advice (doesn't), per
  the table's new column, e.g. `FieldCheck(error:, advice:)`. S02-7's
  `validateAndReveal` only looks at errors.
- References: verify each title, URL and publisher on the source itself and
  record the retrieval date. Handle downloads as untrusted data, as in S02-1.
  96-354 is at `https://comptroller.texas.gov/taxes/property-tax/docs/96-354.pdf`
  (retrieved 2026-11-29, S02-2's handoff). A TPWD reference is added only once
  tpwd.texas.gov can be read. Until then the catalog window advice is a
  Recommendation without a link.
- Schema: no change. `log_entries`' same-year CHECK (S01-6) stays, and S02-5's
  version 2 migration must keep it. If anything already drops it, put it back
  and say so in the handoff (Q4).
- Outside plan years: the classifier needs the practice keys of every saved
  version (S01-10's `PropertyPlans`).
- Tests to update: those for the criteria marked S02-19 in this file's list of
  changed Sprint 1 criteria, and S02-7's `validation_table_test.dart`.
- The story is large. Agreed by the main session on 2026-11-30: it is built
  and checked in two batches, AC1–AC9 (references, the advice widget and
  sources on existing advice) first, then AC10–AC20 (the checks that used to
  block). The ID stays S02-19.

**Handoff, batch 1: AC1–AC9 (developer, 2026-11-30)**

Built to AC8 as the owner's refinement of 2026-11-30 left it: only the
minimum acreage note changes. The wildlife-acres errors, the target and
amount warnings (S02-7's `FieldWarning`) and the date checks are as they
were before this story.

- References (AC1, AC2, AC6):
  - `app/assets/catalog/references.json` (version 1, updated 2026-11-30)
    holds three references, all published by the Texas Comptroller of
    Public Accounts and each checked on the source today:
    - `comptroller_96_354`: "Guidelines for Qualification of Agricultural
      Land in Wildlife Management Use (96-354)", the PDF itself;
    - `three_of_seven_rule`: "Tax Code §23.51(7): at least three of the
      seven wildlife management practices (Comptroller's guidelines 96-354,
      p. 2)", linking `…/96-354.pdf#page=4`;
    - `comptroller_county_directory` (S02-1's source): "Local Property
      Appraisal and Tax Information", the page's own title.
  - `core/catalog/references.dart` (pure Dart): `parseReferences`,
    `Reference` and `References.byId`. It also refuses unknown fields and a
    url with no host.
  - `core/catalog/references_provider.dart`: `referencesProvider`, read
    through `rootBundle`, with no retries.
  - `TestApp` reads the file from disk (`diskReferences()`), and a new
    `references:` parameter replaces it.
- AC6, the citation, checked on the 96-354 PDF:
  - Retrieved 2026-11-30 from comptroller.texas.gov. It is the July 2023
    edition, 26 pages. The download was saved outside the repository and
    read as text only.
  - Printed page 2 (PDF page 4, hence `#page=4`): "Tax Code Section 23.51(7)
    defines wildlife management as: Actively using land that at the time
    the wildlife management use began was appraised as qualified open-space
    land under this subchapter or as qualified timberland under Subchapter E
    in at least three of the following ways to propagate a sustaining
    breeding, migrating or wintering population of indigenous wild animals
    for human use, including food, medicine or recreation:". The seven
    practices follow.
  - Printed page 4 (PDF page 6) says it again: "Under the law, a property
    owner must perform at least three of seven listed wildlife management
    practices on the land. A property owner may qualify by doing more than
    three but may not engage in fewer than three of the practices." That
    sentence's footnote cites 34 Tex. Admin. Code §9.2001(4).
  - So 96-354 states the rule and cites §23.51(7), as Q88 assumed. The
    title says "p. 2", the printed page, and the link opens that page.
- Advice (AC3, AC4):
  - `core/domain/advice.dart`: `Advice` (`sourced`, `recommendation`,
    `note`) with an `AdviceLevel` (`info`, `caution`, `error`), a reference
    id or an inline `AdviceLink`, and `ReferenceIds`.
  - `features/plan/advice_view.dart`:
    - `AdviceView` shows the level's icon, "Recommendation" before the text
      for a Recommendation, and the link "Source: <title>" or "Based on:
      <title>", which opens through `openLink`.
    - Under a field, info advice is in the helper style and caution advice
      in S02-7's caution box.
    - As a banner (`AdvicePlacement.banner`) it is a `NoticeBanner`.
    - It has no close button. Links are `TextButton`s at least 48 dp tall.
    - A missing reference, or the file still loading or failed, gives the
      text with no link.
    - `ReferenceLink` is the link on its own.
  - `NoticeBanner` gains an info tone, a `label` and a `footer`.
    `noticeColors` gives each tone's colors.
- Sources on existing advice:
  - AC5: the 3-of-7 card has `ReferenceLink(three_of_seven_rule)` under the
    status line.
  - AC7:
    - `CoverageWarning.advice` is a Recommendation based on the 3-of-7 rule,
      at error level for 0–2 activities and caution for 3, with the same
      texts. `CoverageBanner` shows it, so step 3, Review and Home have it,
      and S02-13's Plan screen will when it reuses the banner.
    - `ThreeOfSeven.onTrackAdvice` is a caution Recommendation with the
      same link. On Home it is a caution banner with `Icons.warning_amber`,
      no longer the error color or the clock icon.
    - The on-track text is still Sprint 1's "3 months left": S02-17 isn't
      built yet.
  - AC8:
    - `AcreageNotice.advice` makes the note sourced advice citing 96-354.
      `acreageNoticeFor` shows it through `AdviceView`, which replaces
      `AcreageNoticeView`.
    - The text is unchanged and keeps its key (`acreage-notice`).
    - The helper (at or above the range) stays plain helper text with no
      link.
  - AC9: `catalogWindowAdvice` (in `practice_input.dart`, pure). In the
    editor, `_CatalogWindowAdvice` sits under the window preview:
    - it shows the info Recommendation while the window equals the catalog
      practice's default, for a new or an existing catalog practice;
    - with a `tpwdRef` and references it is sourced advice citing the first
      reference;
    - its key is `catalog-window-advice`.
    - Assumption: the sourced form keeps the same text. The AC gives no
      other wording.
- Not changed: no schema change, so `log_entries`' same-year CHECK stays as
  S02-5 has it. No new packages.
- Earlier tests changed:
  - `dashboard_test.dart` (S01-10 AC4, both tests) and QA's
    `dashboard_qa_test.dart` (`QA S01-10 AC4: the coverage banner counts …`):
    they look for the caution and error icons inside `CoverageBanner`. In
    November the on-track warning, now also a caution, shows
    `Icons.warning_amber` too.
  - `acreage_test.dart` (S02-8 AC6): "nothing to answer" now checks every
    button type exactly. The only button allowed in the note is AC8's
    "Source: …" link. The old check matched only the exact
    `ButtonStyleButton` type, so it never saw a `TextButton`.
  - The other tests of the changed Sprint 1 criteria still pass unchanged.
    Their new parts are tested in the files below, under names that cite the
    criterion, e.g. `S02-19 AC7 (S01-8 AC18): …`.
- Tests (41 new):
  - `app/test/core/catalog/references_test.dart` (9 unit: AC1 and AC6's
    file side);
  - `app/test/core/domain/advice_test.dart` (7 unit: AC3, AC7, AC8, AC9);
  - `app/test/core/catalog/references_provider_test.dart` (2 widget: AC2);
  - `app/test/features/plan/advice_view_test.dart` (14 widget: AC2–AC4,
    including every kind and level against both guidelines in both
    themes);
  - `app/test/features/plan/advice_sources_test.dart` (9 widget: AC4 on
    step 3, Review and the editor, AC5, AC7, AC8 on the form and the step,
    AC9).
- For QA: S02-8 AC6's note now has one tappable thing, the source link. A
  round 4 test that expects no button in the note will need the same change
  as `acreage_test.dart`.
- Manual, Needs network: AC6's citation, quoted above. Tapping a link
  offline shows S02-4's message (tested with a fake opener; on a device it
  is part of AC20, batch 2).
- Verify (from `app/`): `flutter test test/core/catalog/references_test.dart
  test/core/catalog/references_provider_test.dart
  test/core/domain/advice_test.dart test/features/plan/`.

**QA (2026-11-30, round 5: batch 1, AC1–AC9)**

- AC1 to AC9 pass at commit `df3983a`. No defects. The status is "In
  progress (batch 1 Done)": batch 2 (AC10–AC12, AC17–AC20) is next.
- AC6, checked on the source (Needs network, done): 96-354 (July 2023, 26
  pages) printed page 2, PDF page 4, quotes Tax Code Section 23.51(7):
  "... in at least three of the following ways ...", with the seven
  practices; printed page 4 repeats the rule. The link `…/96-354.pdf#page=4`
  opens that page in a viewer that follows `#page`. QA also checked the
  other two references' titles, URLs and publisher on their sources.
- The Plan screen doesn't exist yet: AC7's Plan screen part is checked
  with S02-13, which reuses `CoverageBanner`.
- The developer's changes to `dashboard_test.dart`, QA's
  `dashboard_qa_test.dart` and `acreage_test.dart` are right (the first two
  scope the icon checks to the coverage banner; the third now really
  finds buttons). No round 4 QA test needed the "one link in the note"
  change.
- For the analyst and owner: observations 40 to 43 in the report (title
  length counted in code points; `#page=4` on a phone; a window changed
  back to the default shows the advice again; the note as a live region).
- QA tests: `app/test/core/catalog/references_qa_test.dart`,
  `app/test/features/plan/advice_sources_qa_test.dart` and
  `app/test/features/plan/advice_view_qa_test.dart`. Details are in
  `docs/qa/sprint-02-report.md`.

**Handoff, batch 2: AC10–AC12 and AC17–AC20 (developer, 2026-11-30)**

AC13 to AC16 were removed by the owner's refinement, so batch 2 doesn't
touch the year range, account numbers, future dates or ranges across Dec 31.
Those stay blocking as built.

- **AC10, step 3:** "Tick at least one activity to continue." is gone.
  Next saves the step and opens step 4 with none ticked. The error-level
  coverage banner (a Recommendation since batch 1) is what's left.
- **AC11, step 4 and Review:**
  - `missingPracticesAdvice` (`plan_input.dart`, replacing
    `missingPracticesMessage`) gives AC11's texts for one or several
    activities, joined as in S01-9 AC11. It is a caution Recommendation
    "Based on" the 3-of-7 rule.
  - It shows above step 4's sections and on Review (key
    `missing-practices`).
  - `completePracticesStep` no longer throws, so Next works.
- **AC12:**
  - `checkDraftComplete(startYear:, endYear:)` checks only the plan's
    years. `PlanValidationException` no longer has `noActivities` or
    `activitiesWithoutPractices`.
  - `activateDraft` saves a draft with no activities or an empty activity.
    A missing start year still throws and changes nothing.
  - "Save plan" gives "Plan saved as version 1". Review's other refusals
    are gone.
  - Home with no practices in the year shows "No practices in your plan
    for 2026." under "Planned practices" (key `no-practices`). The banner
    and the card (every activity "Not in plan") come from the existing
    code.
  - `saveEdit` is S02-12's, not built yet.
- **AC17:**
  - `validateEntry` no longer refuses a planned practice dated in a year
    the plan doesn't include it, and its `practiceAppliesIn` parameter is
    gone.
  - `entryPlanYearAdvice(description:, year:, practiceAppliesInYear:)`
    gives AC17's caution Recommendation "Based on" 96-354. The form shows
    it under Date or Start date (key `plan-year-advice`) as soon as the
    date is picked.
  - Save stores the entry with its `practiceKey`. The repository already
    gave it the version in effect on its date, or null.
- **AC18:**
  - `classifyEntries(…, savedPractice:)` puts entries whose key is another
    saved practice in `outsidePlanYears` (one `OutsidePlanYearsGroup` per
    practice, by activity, then first entry). They never count toward
    progress or 3-of-7.
  - Home passes `PropertyPlans.latestPractice`.
  - Home's "Outside the plan's years" section (key `outside-plan-years`)
    follows "Unplanned work". It has AC18's text and one row per practice:
    description, activity label, entry count and the "Outside plan years"
    chip. It is absent with none.
  - The Entries list shows "Outside plan years" instead of "Unplanned"
    (`EntryRow.isOutsidePlanYears`).
  - Retired practices (S02-16) aren't built, so a practice dropped from a
    later version also shows as outside the plan's years for now.
- **AC19:** `validation_table_test.dart` embeds the table's "Advises" rows
  that exist so far:
  - the acreage note, no activities, a missing practice, a target over
    total acres, the catalog window and the plan year;
  - each gives advice and no error;
  - every other row of the existing table blocks with its message.

  Rows for S02-13's dialog and S02-15's plan years come with those
  stories. On the screens, each Advises row has a widget test showing Save
  or Next still works: AC10, AC11, AC12, AC17, S02-7 AC9's warning, S02-8
  AC6's note and batch 1's AC9. The Blocks rows keep their S02-7 tests.
- **AC20** is the device check.
- **Earlier tests changed** for the criteria this changes:
  - `import_wizard_test.dart`: S01-8 AC19 becomes S02-19 AC10.
  - `practices_review_test.dart`: S01-9 AC11 becomes S02-19 AC11.
  - `plan_input_test.dart`: AC11's texts.
  - `plan_rules_test.dart`: `checkDraftComplete`.
  - `plan_repository_test.dart`:
    - S01-6 AC11 becomes three S02-19 AC12 tests;
    - a deleted practice is still not part of the plan, and the plan now
      saves.
  - `plan_import_service_test.dart`: step 4 saves with missing practices,
    or with none.
  - `entry_validation_test.dart`: S01-11 AC9 becomes AC17's validator and
    advice.
  - `log_work_test.dart`: S01-11 AC9 becomes AC17 on the form.
  - `entry_list_test.dart`: S01-11 AC12's dropped practice is "Outside plan
    years".
  - QA's tests, each change commented:
    - `import_wizard_qa_test.dart` (0 ticked goes on);
    - `practices_review_qa_test.dart` (AC11's three names; D01-4's
      resume-at-step-3 still checked, then Next goes on; AC16 keeps the
      end-year refusal);
    - `plan_import_service_qa_test.dart`, `plan_repository_qa_test.dart`
      and `plan_rules_qa_test.dart`;
    - `entry_validation_qa_test.dart`;
    - `validation_qa_test.dart` (the plan-year date is advice, not an
      error);
    - `dashboard_qa_test.dart` (a 2026 entry under a 2024–2025 plan shows
      "Outside plan years").
- **New tests:**
  - `test/core/domain/outside_plan_years_test.dart` (6 unit: AC18's
    classification, its order, the dashboard and the rows, and Home's
    texts);
  - `test/features/plan/rules_advise_test.dart` (5 widget: AC12 Save plan
    and Home, AC12 with a missing practice, AC17's 2029 example with the
    version kept, AC18's Home section and Entries chips, and no section
    without such work).

**QA (2026-11-30, round 6a)**

- Batch 2 passes at commit `89c3a9d`: AC10, AC11, AC12, AC17, AC18 and
  AC19 PASS. AC20 is Needs device (airplane mode on a phone; on the
  owner's checklist in the report). With batch 1 (AC1–AC9, round 5), the
  story is Done. No defects.
- What still blocks matches the owner's list: numbers and ranges, lengths,
  required fields, an end before its start, wildlife acres over total
  acres or without a total, future entry dates, ranges crossing Dec 31,
  the Q85 data-shape checks, and S02-12's effective date and change note.
  No activities, an activity with no practice, and an entry outside the
  plan's years only advise; nothing in `lib/` still refuses them.
- `saveEdit` (S02-12, now built) saves a draft with no activities or an
  empty activity: S02-12's AC10 test covers it.
- The merge edits are right: `advice_sources_qa_test.dart`'s AC9 tests
  (a catalog without TPWD sources for the Recommendation, plus a new
  sourced test on five real practices) and its AC7 test (S02-17's
  months-left count); `plan_edit_rules_test.dart` lost only the removed
  `noActivities` field. The batch 2 edits to QA's earlier tests keep
  every check that still applies.
- For the developer, analyst and owner: observations 6a-1 (`StepError`
  is dead code), 6a-2 (`checkDraftComplete` and `checkPlanYears` are the
  same rule), 6a-3 (thin AC19 unit tests), 6a-6 (a practice dropped by a
  mid-year version, for S02-16).
- QA tests: `app/test/core/domain/rules_advise_qa_test.dart` and
  `app/test/features/plan/rules_advise_qa_test.dart`. Details are in
  `docs/qa/sprint-02-report.md`, "Round 6a".

---

Plan editing (a must for this sprint, owner 2026-11-29).

### S02-12 Saving plan edits in place or as a new version (data and rules)

Status: Done
Traces: PLN-7, PLN-8, PLN-9, PLN-3 (each version keeps its own attachments), "Mid-year changes" rule (effective dates), NFR-4; F4, D7, O7 (derived values aren't a user's edit)

Plumbing story for S02-13. The rules are pure Dart; the repository work happens
in transactions.

**Rework after the foundations review (2026-11-30).** The story was built and
handed off for QA, but not verified. The review (F4) and the owner (O7) treat
an entry's plan version, and a version's number, status and `effective_to`, as
derived values (D7): worked out by one function each, and never shown or
recorded as a person's edit. Before QA, the developer reworks:

- **AC7, added:** a pure `planTimeline(versions)` in
  `core/domain/plan_edit_rules.dart`. `saveEdit` and `activateDraft` take the
  numbers, statuses and `effective_to` dates from it instead of setting them
  by hand. Writing them leaves a version's `updatedAt` and `updatedBy` as
  they were.
- **AC8, changed:** `LogEntryRepository.reassignVersions` becomes
  `reassignEntryVersions(propertyId)`. It no longer stamps `updatedAt` or
  `updatedBy` and writes no `changes` rows, and a second run changes nothing.
- **AC17, new (was S02-5 AC6's last sentence):** `LogEntryRepository.update`
  stops writing a `changes` row for `plan_version_id`.
- Tests: `plan_edit_test.dart` (AC7, AC8 and the `reassignVersions` tests),
  `plan_edit_rules_test.dart` (`planTimeline`), and S02-5's
  `entry_history_test.dart` and QA's `entry_history_qa_test.dart` where they
  expect a `plan_version_id` change row. Each changed test says which criterion
  changed it.

The developer's two judgment calls in the handoff were checked by the analyst
on 2026-11-30:

- *Entries move after every save, in place too.* This fits the requirements and
  stays. PLN-9 says every entry records the version in effect on its date, and
  D7 says a derived value is rerun after anything that affects it. An in-place
  save can only change which dates a version covers (AC6), so moving entries
  then is the same rule. With the rework the moved entries aren't stamped, so
  nothing shows as changed. An in-place save never takes an entry away from its
  version, because a version with entries is saved as a new one (AC4, AC7).
- *Done marks from any year count as work logged.* The owner answered Q92 on
  2026-11-30: a Done mark for year Y counts only under the version that sets
  Y's targets (`versionForYear(Y, today)`). AC4 is changed to match, so the
  rework includes it.

**Acceptance criteria**

Edit drafts

1. Given an active v1 with two practices and two attached files, a PDF and then
   a page photo, when `PlanRepository.startEdit(propertyId)` runs, then a draft
   exists with:
   - version number 2, `based_on_version_id` = v1 and import step 1;
   - v1's start and end year, target species, preparer, `prepared_by_owner` and
     activities;
   - new `plan_documents` links to the same two documents as v1, in the same
     order (the document rows and files aren't copied);
   - a copy of each practice with a new row id, the **same `practiceKey`** and
     the same sort order.
   v1, its practices and its links are unchanged. A second call returns the
   same draft. [unit]
2. Given a property with no active version, then `startEdit` throws a
   `StateError`. [unit]
3. Given an edit draft, then `getOrCreateDraft` and `watchDraft`, which serve
   the import wizard and Home's "Plan import in progress" card (S01-8 AC3),
   ignore it. They only see drafts with no `based_on_version_id`.
   `watchEditDraft(propertyId)` returns it. [unit]

Work logged (PLN-7, Q25)

4. Given v1, then `hasWorkLogged(v1)` is:
   - false with no entries;
   - true with one entry that isn't deleted and has `plan_version_id` = v1,
     planned or unplanned;
   - false again after that entry is soft-deleted;
   - true with an active completion mark for one of v1's practice keys, for a
     year whose targets v1 sets (`versionForYear(Y, today)` is v1);
   - false when the only active mark is for a year whose targets another
     version sets, e.g. a 2025 mark for a key that v2 carries over, when v1
     sets 2025's targets (Q92, answered 2026-11-30);
   - false when the only entries point to another version. [unit]

Saving in place

5. Given `hasWorkLogged(v1)` is false and a draft where practice P1's
   description changed, P2 was deleted, P3 was added, the end year changed
   from null to 2030, the PDF was replaced with a DOCX and a page photo was
   added after it, when
   `saveEdit(draftId)` runs, then in one transaction:
   - v1 has end year 2030;
   - P1 keeps its row id and key and has the new description;
   - P2's row is soft-deleted;
   - P3 is inserted into v1 with the draft's key for it;
   - sort orders follow the draft;
   - v1's links become the draft's, in the draft's order (the DOCX, then the
     photo). The PDF, which no version or draft links any more, is
     soft-deleted, and its copy is deleted after the commit;
   - v1 keeps version number 1 and status `active`;
   - the draft, its practice copies and its links are soft-deleted.
   The result reports `inPlace: true`. Any effective date or change note passed
   in is ignored. [unit]
6. Given an in-place save of version 1 whose start year changed from 2026 to
   2025, then v1's `effectiveFrom` becomes 2025-01-01. Given an in-place save of
   a version 2 or later, then its `effectiveFrom` is unchanged. [unit]

Saving as a new version

7. Given `hasWorkLogged(v1)` is true, when `saveEdit(draftId, effectiveFrom:
   2026-07-01, changeNote: "Dropped burning, added food plots")` runs, then in
   one transaction:
   - v1 becomes `superseded` with `effectiveTo` 2026-06-30;
   - the draft becomes v2: `active`, `effectiveFrom` 2026-07-01, no
     `effectiveTo`, the change note and no import step;
   - carried-over practices keep their keys;
   - v2 has the draft's document links, and v1 keeps its own.
   The result reports `inPlace: false` and version number 2. [unit]

   **Added on 2026-11-30 (foundations review, F4, D7):** the version numbers,
   statuses and `effective_to` dates come from one pure function,
   `planTimeline(versions)` in `core/domain/plan_edit_rules.dart`, which orders
   saved versions by `effective_from`, then `created_at`, then id: the last is
   `active`, the others `superseded`, each ending the day before the next
   begins, numbered from 1. Given versions in any order, or two marked
   `active`, then it returns the same result. Writing these values doesn't
   change v1's `updatedAt` or `updatedBy`. [unit]
8. Given entries for the property dated 2026-06-30, 2026-07-01 and 2026-08-15
   (all under v1) and a soft-deleted entry dated 2026-09-01, when v2 is saved as
   in AC7, then the 2026-06-30 entry stays on v1. The 2026-07-01 and 2026-08-15
   entries move to v2 (PLN-9) through
   `LogEntryRepository.reassignEntryVersions(propertyId)`. Their `updatedAt`
   and `updatedBy` are unchanged, and no `changes` rows are written, because
   nobody edited them. Running it again changes nothing. The deleted entry is
   untouched. (Changed on 2026-11-30 by the foundations review, F4, D7, O7: the
   moved entries used to be stamped and get a `changes` row.) [unit]
9. Given `validateNewVersion(effectiveFrom:, previousEffectiveFrom:,
   changeNote:, today:)` with a previous version effective from 2026-01-01 and
   today 2026-11-29, then:
   - no date gives "Choose the date the new version takes effect";
   - 2026-01-01 or earlier gives "The new version must take effect after Jan
     1, 2026.";
   - 2028-01-01 gives "Choose a date no later than Dec 31, 2027.";
   - 2026-01-02 and 2027-12-31 are valid;
   - a blank or spaces-only note gives "Describe what changed";
   - 501 characters gives "Use 500 characters or fewer".
   `saveEdit` runs the same checks, throws a `PlanEditException` holding the
   messages, and changes nothing. These are data validations, so they block
   (NFR-15 as refined on 2026-11-30). [unit]
10. Given a draft with a chosen activity that has no practice, or with no
    activities, then `saveEdit` saves it (S02-19 AC12, NFR-15). A draft with no
    start year still throws `PlanValidationException`, and nothing changes.
    (Changed on 2026-11-30.) [unit]
11. Given v1 has entries and v2 has none, when an edit draft based on v2 is
    saved, then it is saved in place on v2. Work under v1 doesn't count. [unit]

Effects

12. Given v1 and v2 as in AC7, then `LogEntryRepository.add` sets v1 for an
    entry dated 2026-03-01 and v2 for one dated 2026-09-01. `versionForYear`
    gives v1 for (2026, today 2026-05-01) and v2 for (2026, today 2026-11-29).
    [unit]
13. Given practice "Brush management" (target 60 acres in v2, key carried over
    from v1), a 20-acre entry dated 2026-03-10 under v1 and a 30-acre entry
    dated 2026-08-12 under v2, then its 2026 progress is "50 of 60 acres"
    (PLN-8). [unit]
14. Given an edit draft, when `discardEdit(draftId)` runs, then the draft, its
    practice copies and its links are soft-deleted. Documents attached during
    the edit, which no other version links, are soft-deleted and their copies
    deleted. The base version's documents and files are **not** touched. [unit]
15. Given a v2 with `effectiveFrom` 2027-01-01 saved on 2026-11-29, then v1 is
    in effect through 2026-12-31. `versionForYear(2026, today 2026-11-29)` is
    v1, and `startEdit` copies from v2 (the active, latest version). [unit]
16. Given an edit draft whose only change is a replaced document, and
    `hasWorkLogged(v1)` is true, then `saveEdit` needs an effective date and a
    note (AC9). It saves v2 linking the new document, while v1 still links the
    old one, which isn't deleted (PLN-3). Before `saveEdit`, attaching,
    replacing, reordering or removing files in a draft never changes the base
    version's links or their order. [unit]

Entry edits and the derived version (added on 2026-11-30)

17. Given versions v1 (to 2026-06-30) and v2 (from 2026-07-01) and an entry
    dated 2026-06-15 under v1, when `LogEntryRepository.update` moves its start
    and end dates to 2026-07-15, then `plan_version_id` becomes v2's id
    (PLN-9). `changes` rows are written for `start_date` (`"2026-06-15"` →
    `"2026-07-15"`) and `end_date` only, not for `plan_version_id`. `updatedAt`
    and `updatedBy` are stamped, because the user changed the dates. Given an
    update whose fields all equal the stored ones, then `updatedAt` is
    unchanged and no `changes` rows are written, even when `plan_version_id`
    is corrected by it (S02-5 AC7). (This replaces S02-5 AC6's last sentence,
    F4 and D7. Update `entry_history_test.dart` and QA's
    `entry_history_qa_test.dart`.) [unit]

**Notes for the developer**

- Rework of 2026-11-30: see the box under the Traces line. `planTimeline` takes
  only saved versions; a draft's number is still set when it is made (AC1) and
  is replaced by `planTimeline`'s when it is saved. The write path and table
  registry (Sprint 3's S03-21) will mark these columns as derived; nothing in
  this story waits for that.
- Files: `core/domain/plan_edit_rules.dart` (`validateNewVersion`,
  `PlanEditException`, `defaultEffectiveDate`) and `PlanRepository`
  (`startEdit`, `watchEditDraft`, `hasWorkLogged`, `saveEdit`, `discardEdit`).
- `defaultEffectiveDate(today, previousEffectiveFrom)` is today, or the day
  after `previousEffectiveFrom` if today isn't after it.
- Edit drafts keep using `import_step` (1–5) to remember the wizard step. An
  edit starts at step 1, "Plan document" (S02-13).
- `activateDraft` (S01-6) is unchanged. It still refuses a property that
  already has an active plan, because it is the import path. Edits go through
  `saveEdit`.
- A future effective date (Q26) needs no special case. Every rule reads
  effective dates, so the earlier version stays in effect until the day before.
- Documents are deleted only through `releaseIfUnlinked` (S02-5), after the
  commit.

**Handoff (developer, 2026-11-30)**

- Domain (pure Dart): `app/lib/core/domain/plan_edit_rules.dart`.
  - `validateNewVersion(effectiveFrom:, previousEffectiveFrom:,
    changeNote:, today:)` returns `NewVersionErrors`. It has one message
    per field (`effectiveFrom`, `changeNote`), `isValid` and `messages`, so
    S02-13's dialog can put each message under its field.
    - Dates are compared by calendar day.
    - The note is trimmed and counted in user-perceived characters with
      S02-7's `maxLengthError`. `maxChangeNoteLength` is 500.
  - `PlanEditException` holds the `NewVersionErrors` and their `messages`.
  - `defaultEffectiveDate(today, previousEffectiveFrom)` and
    `latestEffectiveDate(today)` (Dec 31 of next year).
  - `checkPlanYears(startYear:, endYear:)` throws S01-4's
    `PlanValidationException` only for a missing start year or an end year
    before it.
- `PlanRepository` (`app/lib/core/data/repositories/plan_repository.dart`):
  - `startEdit`: AC1, AC2 and AC15.
  - `watchEditDraft` and `getEditDraft`.
  - `hasWorkLogged`.
  - `saveEdit(draftId, {effectiveFrom, changeNote})` returns
    `PlanEditResult` (`version`, `inPlace`, `releasedPaths`).
  - `discardEdit(draftId)` returns the released copies' paths.
  - All of them run in one transaction.
  - The constructor's signature is unchanged. It now builds its own
    `PlanDocumentRepository` and `LogEntryRepository` on the same database,
    clock and user.
- Changes to existing code, kept small for the merge with S02-19:
  - `_draftOf` (used by `getOrCreateDraft`, `watchDraft` and `getDraft`)
    has one more condition, `based_on_version_id IS NULL` (AC3).
  - The new methods sit right after `getDraft`, away from `activateDraft`,
    which is unchanged.
  - `PlanDocumentRepository.replaceLinks(versionId, documentIds)` (new)
    makes a version's list exactly the given files. It keeps the link rows
    of files it keeps and returns the ids it removed.
  - `LogEntryRepository.reassignVersions(propertyId)` (new) points each
    live entry at the version in effect on its start date. Each moved
    entry is stamped and gets a `changes` row for `plan_version_id`.
    (Superseded on 2026-11-30: AC8 now asks for
    `reassignEntryVersions`, with no stamp and no `changes` rows.)
  - `PlanImportService.saveEdit` and `discardEdit` (new) call the
    repository, then delete the released copies after the commit, as
    `discardDraft` already did. S02-13 should call these.
- Decisions and assumptions:
  - AC10 and S02-19: `saveEdit` uses `checkPlanYears`, not
    `checkDraftComplete`. So it saves a plan with no activities, or with
    an activity that has no practice, already, whether or not S02-19
    batch 2 has changed `checkDraftComplete`. A missing start year and an
    end year before the start year still block (data validations). Once
    S02-19's `checkDraftComplete` reports only those two, either function
    serves.
  - Date limit: today for "no later than Dec 31 of next year" is the
    clock's time in local time, the same as Home's `localToday`.
  - In-place saves:
    - Practices are matched by `practiceKey`. A kept practice's row is
      written only if a field or its sort order changed.
    - The version's row is always restamped.
  - Entries move after every save, in place too, not only for a new
    version. So when an in-place save moves version 1's start year from
    2026 to 2025, a 2025 entry that had no version joins v1 (PLN-9). It is
    tested with AC6.
  - Q25's Done marks count for any year, as written. So a 2025 mark for a
    key that v2 carries over makes `hasWorkLogged(v2)` true. Limiting
    marks to the years a version is in effect would be a refinement for
    the analyst.
  - A saved v2 keeps `based_on_version_id` (v1), as a record of where it
    came from. Only drafts with it set are edit drafts, so this changes
    nothing else.
  - `saveEdit` refuses (`StateError`) when the base version is no longer
    the active one, or when the draft isn't an edit draft. `discardEdit`
    refuses an import draft and a saved version.
  - AC3, read literally: with an active plan and an edit draft,
    `getOrCreateDraft` makes a separate import draft rather than returning
    the edit draft. The app never calls it then, because `openDraft`
    checks `canImport` first.
  - AC5's files: the expected order "(the DOCX, then the photo)" fits a v1
    with only the PDF, so AC5's test starts from that. Another test starts
    from AC1's two files and reorders them.
- Tests: 38 new.
  - `app/test/core/domain/plan_edit_rules_test.dart` has 10 unit tests:
    AC9's messages and edges, user-perceived characters, both fields
    wrong at once, `defaultEffectiveDate` (including Feb 29) and
    `checkPlanYears`.
  - `app/test/core/data/plan_edit_test.dart` has 28 unit tests on an
    in-memory database with a fake store. They cover AC1 to AC16, plus
    `replaceLinks` and `reassignVersions`. Two tests, one in place (AC5)
    and one for a new version (AC7, AC8), make a late write fail with a
    trigger. Every table is then unchanged, and no copy is deleted.
- Mutation checks: 15 changes to the code were tried. 14 made the tests
  fail:
  - edit drafts showing as import drafts;
  - Done marks ignored;
  - dropped practices kept;
  - entries not moved;
  - always saving in place;
  - `effectiveTo` on the same day as the new date;
  - no validation;
  - `checkDraftComplete` instead of `checkPlanYears`;
  - discard or in-place saves releasing no files;
  - version 1 keeping its `effectiveFrom`;
  - this year's Dec 31 as the limit;
  - the note's length counted untrimmed;
  - copies getting new keys.

  The 15th, ordering active versions oldest first, is equivalent, since
  only one version is ever active.
- No new packages, no schema change, and build_runner leaves the
  generated code unchanged.
- Results: `flutter analyze` reports no issues, and `flutter test` passes
  (1,316 tests).
- Verify (from `app/`): `flutter test test/core/data/plan_edit_test.dart
  test/core/domain/plan_edit_rules_test.dart test/core/data`.

**Rework (foundations review) (developer, 2026-11-30)**

Built on `c5b29c8`, for F4, D7, O7 and Q92. Each change has a test that
failed first.

- AC7, `planTimeline` (`app/lib/core/domain/plan_edit_rules.dart`, pure
  Dart):
  - `planTimeline(Iterable<TimelineVersion>)` returns a `VersionPlace` per
    version (`versionNumber`, `status`, `effectiveTo`).
  - `TimelineVersion` holds only the id, `effectiveFrom` and `createdAt`, so
    a row's own status or number can't affect the result. Two versions
    marked `active`, or a number from another phone, give the same
    timeline.
  - Order: the calendar day of `effective_from`, then `created_at`, then
    id. Two versions starting on the same day leave the first ending the
    day before it began, so it is never in effect.
- `PlanRepository._applyTimeline(propertyId)` writes the timeline's values
  to the saved versions:
  - only values that differ are written, with no `updatedAt` or
    `updatedBy`;
  - `saveEdit` (in place and new version) and `activateDraft` call it in
    their transaction;
  - `_saveAsNewVersion` no longer writes the base version. The timeline
    supersedes it and sets its `effective_to`, so v1's `updatedAt` and
    `updatedBy` stay as they were;
  - the draft's own save is still stamped: it leaves draft status and gets
    its effective date, note and import step;
  - `activateDraft` no longer sets `effectiveTo` by hand. Its other writes
    are unchanged, and its refusal of a second active plan stays.
- AC8: `LogEntryRepository.reassignVersions` is renamed
  `reassignEntryVersions(propertyId)`. It writes only `plan_version_id`,
  only where it differs: no stamp and no `changes` rows (O7), so a second
  run changes nothing. `saveEdit` calls it after the timeline.
- AC17: `LogEntryRepository.update` no longer records `plan_version_id`.
  When the user's fields all equal the stored ones but the version is out
  of date, it corrects the version without stamping or recording
  anything.
- AC4 (Q92): `hasWorkLogged` counts a Done mark for year Y only when
  `versionForYear(Y, today)` is the version. Today is the clock's local
  date. Entries count as before.
- Tests changed because their criteria changed (assertions weakened only
  where the AC requires it):
  - `plan_edit_test.dart`:
    - AC8's test no longer expects the moved entries to be stamped or to
      get a `plan_version_id` change row. It now checks that their stamps
      are unchanged, that no changes are recorded, and that a second run
      changes nothing;
    - the `reassignVersions` test is renamed for `reassignEntryVersions`
      and also checks no stamp and no `changes` rows.
  - `entry_history_test.dart`: S02-5 AC6's test no longer expects a
    `plan_version_id` change row (AC17). It now checks that `updatedAt` and
    `updatedBy` are stamped for the date change.
  - QA's `entry_history_qa_test.dart`, both `QA S02-5 AC6` tests: the
    expected `plan_version_id` change rows become "none". They still check
    `plan_version_id` itself, now on the stored row as well.
  - Each changed test's name or comment cites S02-12 AC8 or AC17.
- New tests (10):
  - `plan_edit_rules_test.dart`, 5 for `planTimeline`:
    - order, numbers, statuses and `effective_to`;
    - one version, and none;
    - any input order, across Feb 29;
    - ties by `created_at`, then id;
    - only dates and ids being read.
  - `plan_edit_test.dart`, 4:
    - superseding v1 leaves its stamps, and the new version is stamped;
    - `saveEdit` renumbers a draft numbered 7 as version 2;
    - `activateDraft` gives version 1, active, no end, to a draft
      numbered 4 with an `effective_to`;
    - Q92: 2025 and 2026 marks under v1 and v2, with today before and
      after v2 takes effect.
  - `entry_history_test.dart`, 1 (AC17): an equal update corrects a stale
    `plan_version_id` without a stamp or a `changes` row.
- Mutation checks, all 8 caught:
  - timeline values not written;
  - `activateDraft` skipping the timeline;
  - the timeline stamping rows;
  - Q92 reverted;
  - `reassignEntryVersions` stamping;
  - `update` recording `plan_version_id`;
  - the timeline ignoring `created_at`;
  - the timeline keeping the input order.
- Files: `plan_edit_rules.dart`, `plan_repository.dart` and
  `log_entry_repository.dart` in `app/lib/core/`, the four test files
  above, and this section. S02-12's section was first copied from
  `ea3d5fa` (AC4 changed for Q92). No schema change and no new packages.
  build_runner was run.
- Results: `flutter analyze` reports no issues, and `flutter test` passes
  1,452 tests with 1 skipped (1,442 before, plus 10 new).
- Verify (from `app/`): `flutter test test/core/data/plan_edit_test.dart
  test/core/domain/plan_edit_rules_test.dart
  test/core/data/entry_history_test.dart
  test/core/data/entry_history_qa_test.dart`.

**QA (2026-11-30, round 7)**

- **Done** at commit `3833d1a` (the rework in `3e30296`). AC1 to AC17
  pass. This was S02-12's first QA; every criterion was checked, not only
  the changed ones.
- **AC7 (`planTimeline`, D7):** the same result for all 120 orderings of
  five versions; ties on `effective_from` go by `created_at`, then id, and
  the first of a tie is never in effect. Two versions marked `active` and a
  stale number (as after a merge) are put right by the next save, without
  stamping the earlier version.
- **AC8 (`reassignEntryVersions`, O7):** the entry on the effective date and
  later ones move; the day before, a deleted entry, another property's and
  one before any plan are byte-for-byte unchanged. Moved rows differ only
  in `plan_version_id`: no stamp and no `changes` row. A second run changes
  nothing.
- **In-place saves:** moving version 1's start year back takes in an earlier
  entry, unstamped. Moving it forward again needs a new version, because
  the entry now counts as work, so no entry leaves its version.
- **AC4 (Q92):** checked on Dec 30, Dec 31 and Jan 1 with v2 from Jan 1 and
  from Dec 31, for a year before any plan, and at 2027-01-01 00:30 UTC,
  where "today" is the local date (v1 in UTC, v2 in Central time).
- **The weakened assertions** in `plan_edit_test.dart`,
  `entry_history_test.dart` and `entry_history_qa_test.dart` each follow
  AC8 or AC17; nothing else was lost (details in the report).
- QA tests: `app/test/core/domain/plan_edit_rules_qa_test.dart` (4) and
  `app/test/core/data/plan_edit_qa_test.dart` (11). Observation 64. Details
  in `docs/qa/sprint-02-report.md` ("Round 7").

---

Three small stories from the foundations review (2026-11-30), built after
S02-12 and before S02-13. They reuse free ids, like S02-19: they are not the
earlier S02-20 to S02-22, which are now Sprint 3's S03-2 to S03-4.

### S02-20 Signed release APK for release tags

Status: Done (D02-40 fixed, re-checked in QA round 8b; D02-90 found by the owner's signing test tag and fixed, to re-check with the next tag; AC2 and AC6 need the v0.2.0 tag, AC7 and AC9's icons a device)
Traces: NFR-9 (GitHub Actions builds a signed APK; see Q93), F6, O1 (the application id stays `com.wildlifeplantracker.app`), O2 (a private release key from v0.2.0); CLAUDE.md's definition of done (no secrets or keys in the repository)

As the owner, I want the app I install to be signed with a key only I hold,
so that nobody else can build an update that replaces it and reads my data.

From v0.2.0, the CI release job (tags only) builds `flutter build apk
--release`, signed with the owner's release key from GitHub Actions secrets.
Branch builds and pull requests keep building the debug APK with the committed
debug key. Nothing secret goes in the repository.

**Acceptance criteria**

1. Given `app/android/app/build.gradle.kts`, then the release build type is
   signed from four environment variables, `WPT_RELEASE_KEYSTORE` (the path of
   the keystore file), `WPT_RELEASE_KEYSTORE_PASSWORD`, `WPT_RELEASE_KEY_ALIAS`
   and `WPT_RELEASE_KEY_PASSWORD`, only when all four are set:
   - with none set, a release build has no signing config, as today, and never
     uses the debug key;
   - with some but not all set, the build fails with a message naming the
     missing ones;
   - debug builds keep the committed debug key (`keystores/debug.keystore`);
   - the file holds no password, alias or path other than the debug key's, and
     no release keystore is committed (`git ls-files` shows only
     `debug.keystore` under `app/android/keystores/`);
   - the application id's comment no longer says "placeholder": it is final
     (O1) and never changes.
   [manual: the main session reads the file and checks the CI runs, since the
   Android SDK isn't in the cloud environment]
2. Given `.github/workflows/ci.yml` and a pushed `v*` tag, then a release-build
   job, which runs only for tags and only after the build job's analyze and
   tests pass:
   - sets up Java and Flutter as the build job does;
   - decodes the `RELEASE_KEYSTORE_BASE64` secret into a file under
     `$RUNNER_TEMP`, never in the workspace, and passes the four variables
     from the secrets;
   - runs `flutter build apk --release`;
   - checks with `apksigner verify --print-certs` that the APK is signed and
     that its certificate's SHA-256 digest differs from the debug key's;
   - deletes the keystore file in a step that always runs;
   - and the publish job attaches `wildlife-plan-tracker-<tag>.apk` (no
     "-debug") to the GitHub Release, with the notes from
     `docs/releases/<tag>.md`, as today.
   Only the job that needs the secrets can read them. [manual: the main session
   checks the v0.2.0 run]
3. Given a tag pushed while any of the four secrets is missing or empty, then
   the release-build job fails before building, with a message naming the
   missing secrets, and no GitHub Release is published: never an unsigned or
   debug-signed APK in its place. [manual: read the workflow; the main session
   checks the first tag run if the secrets aren't set yet]
4. Given a push to any branch, or a pull request, then the build job runs as
   today (analyze, tests, the debug APK artifact), and no step reads a release
   secret. [manual: a branch run's log]
5. Given `docs/release-signing.md`, then it gives the owner's one-time setup in
   numbered steps:
   - creating the key with `keytool -genkeypair -v -keystore
     wildlife-plan-tracker-release.jks -keyalg RSA -keysize 4096 -validity
     10000 -alias wildlife-plan-tracker` (keytool comes with any JDK, for
     example Android Studio's), choosing the passwords;
   - keeping the keystore file and both passwords safe and backed up, off the
     repository and off the phone. If they are lost, no later version can be
     installed over the app, which means a fresh install and re-entering the
     data;
   - turning the keystore into one line of base64 (`base64 -w 0` on Linux,
     `base64 -i … | tr -d '\n'` on macOS, `[Convert]::ToBase64String(...)` in
     Windows PowerShell);
   - adding the four repository secrets, under the GitHub repository's
     Settings → Secrets and variables → Actions → New repository secret:
     `RELEASE_KEYSTORE_BASE64`, `RELEASE_KEYSTORE_PASSWORD`,
     `RELEASE_KEY_ALIAS` and `RELEASE_KEY_PASSWORD`;
   - reading the key's SHA-1 and SHA-256 fingerprints later with `keytool
     -list -v -keystore wildlife-plan-tracker-release.jks -alias
     wildlife-plan-tracker`. The owner needs the SHA-1 for the Drive spike's
     OAuth client (Sprint 3's S03-27). The fingerprints are read from the
     owner's own keytool output when needed and are not written into the
     repository;
   - what changes for the owner: v0.2.0 can't be installed over v0.1.0 (AC7).
   [manual: the analyst or QA reads it; no secret, fingerprint or real alias
   appears in it beyond the example]
6. Given the owner follows `docs/release-signing.md`, then the four secrets
   exist and the v0.2.0 tag's run publishes a release-signed APK. [manual,
   owner's one-time setup]
7. Given the owner's phone with v0.1.0 (debug key), when the v0.2.0 APK is
   installed over it, then Android refuses, because the signing key differs.
   After v0.1.0 is uninstalled, which deletes its data, v0.2.0 installs. On it,
   in release mode:
   - the app opens, a property is created, a plan is imported with a PDF and a
     page photo, an entry is logged, and after a force stop all of it is still
     there;
   - a "Learn more" link and an `http` appraisal district website open in the
     browser when online, and show S02-4's offline message in airplane mode.
     QA records whether the `http` link's network check works in a release
     build (foundations review 5.7);
   - QA records the cold start time and the time to save an entry (NFR-3),
     once, as a first measurement on a release build.
   [manual, Needs device]
8. Given `docs/releases/v0.2.0.md` (written by the main session when the sprint
   ends), then it says first that v0.2.0 can't be installed over v0.1.0: v0.1.0
   must be uninstalled, which deletes its data, so properties, plans and
   entries are entered again; and that later versions install over v0.2.0 as
   usual. [manual, main session]
9. Given the debug build type (Q94, answered by the owner on 2026-11-30), then
   it has `applicationIdSuffix = ".debug"` (application id
   `com.wildlifeplantracker.app.debug`) and the launcher label "WPT debug",
   and the release build keeps `com.wildlifeplantracker.app` and "Wildlife Plan
   Tracker". A debug APK then installs beside the release app, each with its
   own data. [manual: read the Gradle file and the merged manifest from the CI
   build log or `aapt dump badging` on both APKs; device checklist: install
   both on one phone and see two icons]

**Notes for the developer**

- Files: `app/android/app/build.gradle.kts`, `.github/workflows/ci.yml` and the
  new `docs/release-signing.md`.
- The debug key stays for debug builds, so debug APKs still install over each
  other. They can't install over the release-signed app, because the keys
  differ; Q94 asks the owner whether debug builds should get their own
  application id so both can be on one phone. Until it is answered, change
  nothing about debug builds.
- In Gradle, read the variables with `System.getenv(...)` and build the release
  signing config only when all four are set. Keep the existing "never the
  debug key for release" rule.
- `apksigner` is in the Android build tools on GitHub's Ubuntu runners; find it
  under `$ANDROID_HOME/build-tools/<version>/`. Get the debug certificate's
  digest from the committed debug keystore with `keytool`, so nothing is
  hard-coded.
- Pass secrets to steps through `env:`, never on the command line, so they
  don't show in the log. GitHub masks them, but don't echo them.
- Flutter's release build shrinks code with R8. If a plugin breaks in release
  mode (AC7), record it in the handoff with the fix.
- v0.2.0's version number in `pubspec.yaml` is set by the main session before
  it tags.

**Handoff (developer, 2026-11-30)**

- Files: `app/android/app/build.gradle.kts`,
  `app/android/app/src/main/AndroidManifest.xml` (the label is now
  `${appLabel}`), `.github/workflows/ci.yml`, new `docs/release-signing.md`.
- Not run here: the Android SDK isn't in the cloud environment, so neither
  Gradle file was built. Both use only standard features: `System.getenv`,
  `signingConfigs.create`, `applicationIdSuffix` and `manifestPlaceholders`
  (AGP), and `needs`, `if`, step `env:`, `if: always()` (Actions). The
  workflow passes `actionlint` with `shellcheck` (run from the scratchpad;
  neither is added to the repository). The secrets check was run locally with
  some and all variables set, and the debug digest command was run on the
  committed `debug.keystore` (`0197c59b…5e450e`, lower case, no colons, the
  form `apksigner` prints).
- AC1, Gradle: the four `WPT_RELEASE_*` variables are read at configuration
  time; an empty value counts as missing. None set: the release build type
  has no signing config (unsigned, never the debug key). Some set: the build
  stops with "Release signing needs all four of … Missing or empty: …",
  naming them; this fails any Gradle build, debug too, since a half-set
  environment is a mistake either way. All four: a `release` signing config
  from them. The debug config is unchanged. `git ls-files
  app/android/keystores/` shows only `debug.keystore`. The application id's
  comment now says it is final (O1).
- AC9: the debug build type has `applicationIdSuffix = ".debug"` and
  `manifestPlaceholders["appLabel"] = "WPT debug"`; `defaultConfig` sets
  "Wildlife Plan Tracker", which release keeps. Flutter's `profile` build
  type is not changed (CI never builds it).
- AC2 and AC3, workflow, three jobs:
  - `build` (every push and PR): as before, plus "Test in Central time"
    (S02-21) and "Check the debug APK's application id and label", which
    prints `aapt2 dump badging`'s `package:` and `application-label:` lines
    and fails unless they are `com.wildlifeplantracker.app.debug` and
    `WPT debug`. No step reads a secret.
  - `release-build` (tags `v*` only, `needs: build`, `contents: read`): first
    "Check the release signing secrets", which fails naming each missing or
    empty secret before anything is checked out or built; then checkout
    (`persist-credentials: false`), Java 17 and Flutter 3.50.1 as in `build`
    but with `cache: false` (nothing from the Actions cache is restored into
    the job that holds the key), `flutter pub get`, the keystore decoded to
    `$RUNNER_TEMP/wpt-release.jks` (`umask 077`), `flutter build apk
    --release` with the four variables, "Verify the APK's signature"
    (`apksigner verify --print-certs` must pass; its SHA-256 must differ
    from the debug keystore's, read with `keytool`; `aapt2` must show
    `com.wildlifeplantracker.app` and "Wildlife Plan Tracker"), "Delete the
    release keystore" (`if: always()`), and the `app-release-apk` artifact.
    Each secret goes only to the steps that use it, through `env:`.
  - `release` (publish, `needs: [build, release-build]`, the only
    `contents: write`, reads no secret): renames the artifact to
    `wildlife-plan-tracker-<tag>.apk` and publishes it with
    `docs/releases/<tag>.md`, as before. It can't run if `release-build`
    failed, so a tag without secrets publishes nothing.
  - Every action in `release-build` and `release` is pinned to a commit
    (checkout v4, setup-java v4.9.1, flutter-action v2.23.0,
    upload-artifact v4.6.2, download-artifact v4.3.0, resolved with `git
    ls-remote`; action-gh-release as before). `build` keeps its tags.
- What the branch build should show: the `build` job passes with the steps
  "Test" and "Test in Central time" (the latter's log shows S02-21's two
  tests passing; the former's shows them skipped), and "Check the debug
  APK's application id and label" printing `package:
  name='com.wildlifeplantracker.app.debug' …` and
  `application-label:'WPT debug'`. `release-build` and `release` show as
  skipped. If only the badging step fails, for example because `aapt2`
  isn't found or prints another form, the APK itself was built; the step's
  log line says which, and the step needs fixing before the tag.
- AC5: `docs/release-signing.md`, six numbered steps (create, keep safe,
  base64 on Linux, macOS and PowerShell, the four secrets, delete the text
  copy, check the first tag run), reading the fingerprints later, and what
  changes for the owner (v0.2.0 over v0.1.0, later versions, the separate
  debug app). It has no secret or fingerprint; the alias is only the
  example's. It notes that recent JDKs make PKCS12 keystores whose key
  password is the keystore password, so `RELEASE_KEY_PASSWORD` is then that
  same password.
- Not verifiable here: AC2 (tag run), AC3 (a tag without secrets), AC6, AC7
  (device; R8 in release mode is untested), AC8 (main session), and AC9's
  two icons on one phone.

**QA (2026-11-30, round 7)**

- **Done** at commit `3833d1a`. AC1, AC3, AC4, AC5 and AC9's ids and labels
  pass. AC2 and AC6 need the v0.2.0 tag run, AC7 and AC9's two icons need
  the owner's phone, and AC8 is the main session's at release: all on the
  owner's checklist in the report.
- **CI run 46423368426** (`sprint-02`, head `3833d1a`): the build job
  passed; "Test" skipped S02-21's two tests (1472 passed, 2 skipped); "Test
  in Central time" passed them (1474 passed); the badging step printed
  `package: name='com.wildlifeplantracker.app.debug' …` and
  `application-label:'WPT debug'`; `release-build` and `release` were
  skipped. No step of the build job reads a secret.
- **Security:** no secret, keystore, password, alias or fingerprint in the
  repository; `contents: write` only in `release`; every action in the tag
  jobs pinned to a commit that matches its tag on GitHub (`git ls-remote`);
  `persist-credentials: false`; the keystore under `$RUNNER_TEMP`, deleted
  with `if: always()`; secrets only through `env:`, never echoed.
- **D02-40 (minor, non-blocking):** `docs/release-signing.md` doesn't say
  how to run `keytool` when it isn't on the PATH (Windows PowerShell, and
  macOS's `jbr/Contents/Home/bin`). The rest of the guide is correct and
  complete.
- QA test: `app/test/release_signing_qa_test.dart` (10, reading the
  workflow, Gradle file, manifest, keystores folder and guide).
  Observations 66 and 67.


**D02-90 (main session, 2026-11-30): found by the owner's signing test tag.**
The owner added the four secrets and pushed `v0.2.0-signing-test`. In CI run
46460360077 the secrets check passed, the release APK built signed with the
owner's key (63.8 MB), and `apksigner verify` accepted it. The "Verify the
APK's signature" step then failed with "Could not read a certificate digest
from the APK or the debug keystore": the release digest was empty because its
`sed` pattern only matched `Signer #1 certificate SHA-256 digest:`, while the
debug digest was read. Nothing was published. Severity: major for the release
(it blocks every tag), no effect on the app. Fix: the step runs `apksigner
verify --print-certs --verbose`, prints the schemes and signer lines (public
data), and reads the digest from the first line matching `Signer.*certificate
SHA-256 digest:`. To re-check: the next tag's run passes this step and prints
a release digest different from the debug one.

**D02-90, second attempt (main session, 2026-11-30).** The `v0.2.0` tag's run
(46478955593) failed the same way: `apksigner verify --print-certs --verbose`
printed the "Verified using" lines (v2 true) but no line matching
`Signer…certificate`, so the digest was still empty; nothing was published.
Instead of guessing the format again, the build job now runs the same check
on the debug APK on every push ("Check the debug APK's signature"): it prints
apksigner's whole output (stdout and stderr) and must read a digest equal to
the debug keystore's. The release step uses the same parser (any line with
"SHA-256 digest:", any case, with or without colons). The owner re-tags only
after a branch build shows the debug check passing.

The branch build of `7cac5c4` (run 46483771685) passed the new debug check and
showed the cause: build-tools 37's apksigner prints `V2 Signer: certificate
SHA-256 digest: …`, which neither earlier pattern matched. The parser now
matches `certificate SHA-256 digest:` only, so the "public key SHA-256 digest"
line below it can't be picked up.

### S02-21 Run the tests in Central time as well as UTC

Status: Done
Traces: F11, D2 (the year boundary is the phone's local date), LOG-8 (the "Late" flag at the year end), LOG-7, NFR-9 (CI runs the unit tests)

Plumbing story. In Texas, 6 pm on Dec 31 is already Jan 1 in UTC, and CI only
runs in UTC, where local time and UTC are the same. A rule that reads the UTC
date where it means the local one would pass CI and fail on the phone.

**Acceptance criteria**

1. Given `.github/workflows/ci.yml`, then the build job has a step "Test in
   Central time", right after "Test", that runs `flutter test` with
   `TZ=America/Chicago` in its `env:`. A failure in either test step fails the
   build job, so no APK is built or released. [manual: the main session checks
   a CI run]
2. Given `app/test/central_time_check_test.dart`, then when the environment's
   `TZ` is `America/Chicago` it checks that the host really is on Central time:
   `DateTime.utc(2027, 1, 1).toLocal()` is 2026-12-31 18:00, and
   `DateTime.utc(2027, 7, 1, 12).toLocal()` is 07:00. Otherwise it is skipped
   with the reason "Runs only with TZ=America/Chicago". The Central step's log
   shows it passed, and the UTC step's shows it skipped. [unit; manual for the
   logs]
3. Given an injected clock at 2027-01-01 00:30 UTC (Dec 31, 2026 at 6:30 PM in
   Central) and a host in Central time, then the selected year is 2026, a new
   entry's date defaults to Dec 31, 2026, and an entry dated 2026-12-31 created
   at that moment has no "Late" chip. Skipped unless `TZ` is
   `America/Chicago`. [unit, run with TZ=America/Chicago]
4. Given the whole suite, then it passes in both runs. A test that fails only
   in Central time is fixed in the code when a rule reads the wrong date
   (D2), or in the test when the test assumed UTC. The handoff lists each.
   [unit]

**Notes for the developer**

- Run locally with `TZ=America/Chicago flutter test` from `app/`. The review
  ran the whole suite this way at `87e9e6c` and got the same result as in UTC.
- S03-5 AC7 and S03-15 AC5 already plan tests that run only in Central time.
  This step is where CI runs them.
- Don't hard-code a zone in the app: it uses the phone's zone, and El Paso and
  Hudspeth counties are on Mountain time (F11).

**Handoff (developer, 2026-11-30)**

- Files: `.github/workflows/ci.yml` (the build job's "Test in Central time"
  step, right after "Test", with `TZ: America/Chicago` in its `env:`; a
  failure in either step fails the job, so nothing after it is built or
  released) and the new `app/test/central_time_check_test.dart`.
- AC2: `S02-21 AC2: the host really is on Central time` checks
  `DateTime.utc(2027, 1, 1).toLocal()` is 2026-12-31 18:00 and
  `DateTime.utc(2027, 7, 1, 12).toLocal()` is 07:00 (CDT). It is skipped
  with "Runs only with TZ=America/Chicago" unless the environment's `TZ` is
  exactly that.
- AC3: `S02-21 AC3: at 2027-01-01 00:30 UTC …`, a widget test on the whole
  app with the injected clock at 2027-01-01 00:30 UTC: the year button shows
  2026, a new entry from the Entries tab defaults to "Dec 31, 2026", it is
  saved with that date and `createdAt` 00:30 UTC, and its row has no "Late"
  chip. Same skip rule (`testWidgets` takes no skip reason, so it is
  `skip: true` without one). In UTC it would fail at the year (2027), so it
  only means something on a Central host.
- AC4: run locally both ways. UTC: 1462 passed, 2 skipped (the two above).
  `TZ=America/Chicago`: 1464 passed, 0 skipped. Both at the end of this
  batch, with S02-22. No test failed only in Central time, before or after
  S02-22, so nothing was fixed in the code or the tests for it.
- To check: `TZ=America/Chicago flutter test test/central_time_check_test.dart`
  from `app/` (2 pass) and without `TZ` (2 skipped). On CI, the "Test in
  Central time" log shows both passing, and "Test" shows them skipped.

**QA (2026-11-30, round 7)**

- **Done** at commit `3833d1a`. AC1 to AC4 pass.
- CI run 46423368426: "Test in Central time" follows "Test" with `TZ:
  America/Chicago`; "Test" shows AC2's and AC3's tests skipped (1472
  passed, 2 skipped) and "Test in Central time" shows them passing (1474
  passed). Neither step can be skipped on failure.
- QA's runs, with its 25 new tests: see the report. One new QA test
  (`QA S02-12 AC4: "today" is the local date …`) checks a different,
  zone-correct answer in each run.

### S02-22 Data file format and revision, and the warm-season food plot window

Status: Done
Traces: F12, D13 (data files carry `format` and `version`), CAD-4 (prepares the directory refresh; nothing is downloaded yet), SCH-2 (default windows), the owner's answer to Q34 (2026-11-30); Domain background (the catalog is checked against TPWD)

Data story. Build it after S02-3 is Done, because S02-3 last changed
`practices.json`. This changes S01-3 AC4's window for Warm-season food plots,
S02-3 AC3's rule for that one practice, and S02-19 AC1's `version` 1.

**Acceptance criteria**

1. Given `practices.json`, `counties.json`, `ecoregions.json` and
   `references.json` under `app/assets/catalog/`, then each has a top-level
   `"format": 1` as its first field. [unit, over the bundled files]
2. Given each parser (`parseCatalog`, the county directory's, the ecoregion
   data's and `parseReferences`), then a missing `format`, one that isn't an
   integer, or any number but 1 (0, 2) throws a `FormatException` whose message
   names the file, the field `format` and the value, and says the app reads
   format 1. Nothing else in the file is read after that. [unit]
3. Given `version`, then each parser requires a positive integer and accepts any
   one: it is the data's revision, which only goes up (D13).
   `parseReferences` no longer requires 1, so S02-19 AC1's "version 1" is the
   bundled file's first revision. Each parsed result exposes `format` and
   `version`. [unit]
4. Given `practices.json`, then:
   - `version` is 3 and `updated` is the date of the change;
   - `food_plots_warm_season`'s `defaultWindow` is Apr–May (`startMonth` 4,
     `endMonth` 5), following TPWD's Appendix N, "Most plantings should be made
     after April 15th" (the owner's answer to Q34);
   - `prescribed_burning` (Dec–Mar), `camera_survey` (Aug–Sep) and
     `spotlight_counts` (Aug–Oct) keep their windows;
   - `source` adds one sentence saying the warm-season window follows Appendix
     N, by the owner's decision of 2026-11-30.
   A test compares version 3 with version 2 field by field: only `format`,
   `version`, `updated`, `source` and that one window differ. [unit]
5. Given `counties.json`, `ecoregions.json` and `references.json`, then their
   `version` and data are unchanged: adding `format` isn't a data revision.
   [unit]
6. Given `docs/catalog/practices-review.md`, then Warm-season food plots' row
   reads "Changed: window Mar–May to Apr–May (owner's decision, Q34)", the
   summary counts are updated, and "Differences from the requirements'
   seasonal calendar" records the owner's decision for each practice it lists:
   warm-season food plots adopt TPWD's timing; prescribed burning, game-camera
   surveys and spotlight counts keep their windows, because TPWD gives none or
   it varies by ecoregion. [manual]
7. Given the tests of the calendar windows (S01-3 AC4 in `catalog_test.dart`,
   QA's `catalog_qa_test.dart`, and S02-3 AC3 in `catalog_tpwd_test.dart`), then
   they expect Apr–May for Warm-season food plots and are otherwise unchanged.
   Tests that build their own practices with a Mar–May window, such as S02-17's
   fixtures, are planned practices and don't change. [unit]
8. Given a plan whose Warm-season food plots was added from the version 2
   catalog with Mar–May, when the version 3 catalog loads, then the practice
   keeps Mar–May (S02-3 AC7), and since its window no longer equals the
   catalog's default, S02-19 AC9's catalog window advice no longer shows for
   it. A Warm-season food plots added afterwards gets Apr–May and shows the
   advice. [widget]

**Notes for the developer**

- Files: the four data files, their parsers under `core/catalog/`, the S01-3,
  S02-1, S02-2, S02-3 and S02-19 parser tests, and
  `docs/catalog/practices-review.md`.
- Put the `format` check in one small helper shared by the four parsers, so a
  downloaded file (CAD-4, later) gets the same check.
- Keys never change (D13, F12). Nothing is renamed or removed.
- `tool/` scripts that write these files (S02-1's and S02-2's builders) write
  `"format": 1` too, so a rebuilt file doesn't lose it.
- `docs/requirements.md`'s seasonal calendar still says Mar–May. It is updated
  at the next re-export (Q34).

**Handoff (developer, 2026-11-30)**

- AC1: `"format": 1` is the first field of `practices.json`,
  `counties.json`, `ecoregions.json` and `references.json`. No other line in
  the three other files changed.
- AC2: one helper, `checkDataFormat(decoded, file)` in
  `core/catalog/data_file_checks.dart` (with `supportedDataFormat = 1`),
  runs in each parser straight after the "must be a JSON object" check,
  before `version` or anything else. Anything but the integer 1 throws
  `FormatException('<file>: "format" is <value>; this app reads format
  1')`, where the value is `missing` or its JSON (`"1"`, `1.0`, `0`, `2`,
  `null`).
- AC3: `parseCatalog`, `parseCountyDirectory` and `parseEcoregionData`
  already required a positive integer version, and keep their messages.
  `parseReferences` now does too: `referencesVersion` is gone and any
  positive integer is read. `Catalog`, `CountyDirectory`, `EcoregionData` and
  `References` expose `format` (a constructor parameter defaulting to
  `supportedDataFormat`, so the test fixtures that build them directly don't
  change) and `version`.
- AC4: `practices.json` is version 3, `updated` 2026-11-30 (today, the same
  date as version 2), `food_plots_warm_season` Apr–May, and `source` ends
  with one added sentence: "Warm-season food plots' window, Apr–May, follows
  TPWD's Appendix N ("Most plantings should be made after April 15th"), by
  the owner's decision of 2026-11-30." The field-by-field test compares it
  with `app/test/core/catalog/fixtures/practices_v2.json`, a byte-for-byte
  copy of version 2 from `ea3d5fa`. Because `updated` didn't change, the
  test asserts it is 2026-11-30 rather than that it differs.
- AC5: version 1 and the data of the three other files are pinned by a
  64-bit FNV-1a hash of each file's JSON without `format`, taken from
  `ea3d5fa` before the change. (Copying the 107 KB `counties.json` as a
  fixture seemed too much.)
- AC6: `docs/catalog/practices-review.md`: the warm-season row reads
  "Changed: window Mar–May to Apr–May (owner's decision, Q34)"; the
  practices section says the values are version 3's and gives the counts,
  "12 Matches, 5 Changed, 32 No TPWD default" (counted from the rows);
  "How the check was made" says the owner decided; a new "Changes in
  version 3" table gives the one change; and "Differences from the
  requirements' seasonal calendar" has an "Owner's decision" column: adopt
  TPWD's timing for warm-season food plots, keep Dec–Mar, Aug–Oct and
  Aug–Sep for the other three (no TPWD window, or it varies by ecoregion).
- AC7: Apr–May for warm-season food plots in `catalog_test.dart` (S01-3 AC4
  and AC6's table), `catalog_qa_test.dart` (QA S01-3 AC4) and
  `catalog_tpwd_test.dart` (S02-3 AC3), with a comment citing S02-22. Tests
  that pinned the bundled file at version 2 or exactly four changes follow
  this story's AC4 and AC6, each with a comment:
  - `catalog_test.dart` S01-3 AC1, `catalog_tpwd_test.dart` S02-3 AC4 and
    `catalog_version_qa_test.dart` QA S02-3 AC7: version 3;
  - `catalog_qa_test.dart` QA S01-3 AC1: the top-level fields include
    `format`, version 3;
  - `catalog_tpwd_test.dart` S02-3 AC1 AC4: the review's Changed rows add
    warm-season food plots;
  - `catalog_tpwd_qa_test.dart` QA S02-3 AC2: the differences from version 1
    add S02-22's window (`version3Changes`); QA S02-3 AC3: every calendar
    practice keeps its version 1 window except warm-season food plots,
    Apr–May;
  - `county_directory_qa_test.dart` and `ecoregion_data_qa_test.dart`: the
    file's top-level fields include `format`.
  - `references_test.dart` S02-19 AC1 and `references_qa_test.dart` QA
    S02-19 AC1: version 2 is now read (AC3); 0, -1, "1", 1.5 and null are
    still refused.
  - Every JSON fixture that goes through a parser gains `'format': 1`
    (`catalog_test`, `catalog_qa_test`, `catalog_references_test`,
    `catalog_provider_qa_test`, `county_directory_test`,
    `county_directory_qa_test`, `county_directory_provider_test`,
    `ecoregion_data_test`, `ecoregion_data_provider_test`, `references_test`,
    `references_qa_test`, `references_provider_test`, `acreage_test`,
    `practices_review_qa_test` and `support/fixture_ecoregions.dart`), so
    they still reach the error they were written for.
  S02-17's fixtures, which build their own Mar–May practices, are unchanged.
- AC8: `test/features/import/warm_season_window_test.dart`: a draft whose
  Warm-season food plots was saved with Mar–May opens with Mar–May and no
  catalog window advice, and saves unchanged. "Add from catalog" then gives
  Apr–May with the advice.
- `tool/`: `build_counties.dart` and `build_ecoregions.dart` write
  `'format': supportedDataFormat` as the first field. `dart analyze ../tool`
  has no issues. Not re-run: they need the downloaded source pages. They
  still write `'version': 1`, so the next data revision of either file
  should raise it there (or add a flag).
- New tests: `test/core/catalog/data_file_format_test.dart` (AC1 to AC5, 18
  tests) and the AC8 widget test.

**QA (2026-11-30, round 7)**

- **Done** at commit `3833d1a`. AC1 to AC8 pass.
- All four files start with `"format": 1`; each parser refuses a missing
  format and "1", 1.0, 0, 2, -1, null and true, naming the file, the field
  and the value, before reading anything else.
- QA compared `practices.json` with `git show ea3d5fa:…` field by field:
  only `format` (added), `version` (2 → 3), one added `source` sentence and
  `food_plots_warm_season`'s window (Mar–May → Apr–May) differ; burning,
  camera survey and spotlight counts keep Dec–Mar, Aug–Sep and Aug–Oct.
  The test fixture `practices_v2.json` is byte-identical to `ea3d5fa`'s
  file. The three other files gain only the `format` line.
- The review's counts (12 Matches, 5 Changed, 32 No TPWD default) match its
  49 rows. Observation 65 (a long doc comment line).

---

### S02-13 Plan screen and editing a saved plan

Status: Done
Traces: PLN-7, PLN-12 (warning on the plan screen and while editing), PLN-3 (each version's attachments open in another app), PLN-1 and PLN-2 (every field can be edited), PLN-8

As a landowner, I want to see my plan as the app holds it and correct or amend
any part of it, including its attached files, so that my targets stay right
when the plan changes.

**Acceptance criteria**

1. Given a property with an active plan, when "View plan" is tapped in Home's
   overflow menu, then a screen "Plan" opens at `/properties/<id>/plan`. It
   shows:
   - "Version 1" and "In effect from Jan 1, 2026";
   - "Plan years", "Target species", "Prepared by" (S02-9's label) and "Plan
     document" with the shared label, e.g. "Plan 2024.PDF" or "1 document and
     3 page photos". With one file, a button "Open" opens it (using
     `DocumentOpener`). With two or more, "View files" opens the "Plan files"
     sheet (S02-10 AC9, S02-11 AC8), where each file opens on its own. With
     none, it reads "No document attached";
   - the coverage banner when the plan covers fewer than 4 activities (PLN-12);
   - then each activity with its practices, as on S01-9's review (description,
     target, window label, frequency label, location when set).
   [widget]
2. Given v2 in effect from Jul 1, 2026 with the note "Dropped burning", then the
   header reads "Version 2", "In effect from Jul 1, 2026" and "What changed:
   Dropped burning". Given v2 takes effect on Jan 1, 2027 and today is Nov 29,
   2026, then it reads "Version 2" and "Takes effect Jan 1, 2027". [widget]
3. Given the Plan screen, when "Edit plan" is tapped, then a wizard with the
   AppBar "Edit plan" opens on "Step 1 of 5: Plan document", showing the saved
   values. Its steps are "Plan document", "Property", "Activities", "Practices"
   and "Review": the import wizard's steps (S01-8, S01-9), with step 1 renamed.
   [widget]
4. Given no work is logged, when each change below is made and "Save changes" is
   tapped, then the Plan screen shows the new value. Property fields show in
   Edit property instead, since they belong to the property (notes). One test
   per row:
   - Plan document: replace the PDF with a DOCX; attach one when there was none;
     remove it; add 3 page photos after a PDF and move one above it; remove one
     photo of several (S02-10, S02-11);
   - Property: county, with its district (S02-6), total and wildlife acres
     (S02-8), ecoregion;
   - Plan years: a new start year; "Ongoing plan" off with an end year;
   - Target species, and "Prepared by" both as text and with "I prepared this
     plan myself" (S02-9);
   - Activities: tick one and add a practice under it; untick one that has
     practices, through S01-9 AC12's dialog;
   - Practices: add one from the catalog; add a custom one; change a target,
     window and frequency; limit one to certain years (S02-15); delete one.
   [widget]
5. Given the edit wizard's Activities step, then:
   - the coverage banner updates as boxes are ticked, as in the import (S01-8
     AC18), as a Recommendation with its link (S02-19 AC7). With none ticked,
     Next still works (S02-19 AC10; changed on 2026-11-30);
   - Review shows the banner when fewer than 4 activities are covered (S01-9
     AC14), and "Save changes" is still enabled;
   - after a plan covering 3 activities is saved, the Plan screen and Home show
     the caution banner (S01-5 AC9). [widget]
6. Given the edit wizard, when it is closed and the Plan screen is opened again,
   then a card "Unsaved plan changes" shows the buttons "Continue editing", which
   reopens the saved step, and "Discard changes". Home's "Plan import in
   progress" card does not show. [widget]
7. Given no work is logged under the active version, when "Save changes" on
   Review is tapped, then the changes are saved in place (S02-12 AC5), the Plan
   screen still shows "Version 1" with the edits, and the snackbar says "Plan
   updated". [widget]
8. Given work is logged under version 1, when "Save changes" is tapped, then a
   dialog "Save as version 2" says "Work is already logged under version 1, so
   your changes are saved as a new version." It has the fields "Takes effect"
   (a date picker, defaulting per S02-12) and "What changed" (multi-line), and
   the buttons "Cancel" and "Save version". [widget]
9. Given that dialog, then the S02-12 AC9 messages show under their fields, and
   nothing is saved while any error shows. With valid values, "Save version"
   saves v2 and returns to the Plan screen showing "Version 2", with the
   snackbar "Plan saved as version 2". [widget]
10. Given work is logged under version 1, when only the document is replaced and
    v2 is saved through AC8's dialog, then the Plan screen shows v2's new file,
    and v1's document still exists (S02-12 AC16). [widget]
11. Given v2 effective today adds "Food plots" under Supplemental food, then Home
    for the current year lists "Food plots" under Planned practices without a
    restart. [widget]
12. Given the edit wizard's overflow menu, when "Discard changes" is tapped, then
    a dialog "Discard your plan changes?" says "The saved plan stays as it is.
    Property details you changed, such as county and acres, are kept." When
    files were attached during the edit, it adds "The file you attached while
    editing will be deleted." for one, or "The 3 files you attached while
    editing will be deleted." for several. It has "Cancel" and "Discard".
    Discard returns to the Plan screen, which shows the saved plan with its
    files in their saved order, and each of them still opens. [widget]
13. Given the edit wizard, when a practice that has logged entries is deleted,
    then the S01-9 AC9 dialog also says "Work already logged for it is kept."
    [widget]
14. Given the Plan screen and each edit step with sample data, then they pass
    `androidTapTargetGuideline` and `textContrastGuideline` in both themes.
    [widget]

**Notes for the developer**

- Routes: `/properties/:id/plan` and `/properties/:id/plan/edit`.
- Reuse the import wizard's step widgets (S01-8 steps 1–3 and S01-9 steps 4–5,
  with S02-6 to S02-11's changes) in an `edit` mode. It changes the AppBar, step
  1's label and the Review button. The Property step still writes the property
  fields (county, acres and so on) to the property on Next, since they aren't
  versioned. That is why AC12's dialog says they are kept.
- Practices edited in the wizard keep their `practiceKey` (S01-9 AC9). That is
  what carries work across versions (PLN-8).
- In edit mode, step 1's "Replace", "Remove", "Remove all", "Add documents",
  "Add page photos" and moves change only the draft's links (S02-12 AC16).
- Re-importing a revised plan with a summary of what changed (IMP-7) is still
  Next. This story only lets the attached files be replaced, added, reordered
  or removed.
- Version history (PLN-10) is Next. The Plan screen shows only the latest
  version.
- **Foundations review (2026-11-30): the criteria don't change.** The architect
  confirmed the plan version model (review 5.1: carry-over by `practiceKey`,
  inclusive effective dates, drafts as rows told apart by status and
  `based_on_version_id`). What it changes is underneath this story, in
  S02-12's rework:
  - "Version <n>", "In effect from …" and "Takes effect …" (AC1, AC2) read the
    saved values, which now come from `planTimeline` (S02-12 AC7). AC8's
    "Save as version 2" shows the number the new version will get, the
    highest saved number plus one, and AC9's snackbar shows the number
    `saveEdit` returns;
  - entries that move to a new version aren't shown as changed (S02-12 AC8,
    O7), so saving a version through AC8's dialog adds no "Last changed" line
    to any entry (S02-14 AC2);
  - the routes already name the property (`/properties/:id/plan`), as F10
    asks of routes that can be opened from outside the app;
  - "today" for AC2 is the phone's local date, read as Home reads it. Sprint
    3's `todayProvider` (S03-24) replaces it later; nothing to do here.
  The review also says a property should tolerate finding two edit drafts
  once phones sync. Nothing to build now: `watchEditDraft` returns the newest
  if there are ever two. **Corrected in the triage of 2026-11-30 (observation
  83):** it returns the oldest, by `created_at` then id, which picks the same
  draft on every phone. Keep that. What happens to the other draft is for the
  sync design pass.

**Handoff (developer, 2026-11-30)**

Built on `3833d1a`, on S02-12's data layer as it is in QA. No schema change and
no new packages. build_runner leaves the generated code unchanged.

- What changed:
  - Routes (`app/lib/app.dart`, `app/lib/app_routes.dart`):
    - `/properties/:id/plan` (Plan screen), with the child `edit` (the
      wizard). The edit route has its own `catalog`, `practices/new` and
      `practices/:practiceId` children, built by `_wizardRoutes(mode)`,
      which the import route uses too.
    - The edit wizard is the Plan screen's child, so closing it, opened on
      its own, still lands on the Plan screen.
    - `AppRoutes.plan`, `editPlan` and `wizard(propertyId, mode)` are new.
      `importCatalog`, `newPractice` and `editPractice` take an optional
      `mode` (default: import).
  - The wizard is reused in an edit mode, `WizardMode` in
    `features/import/import_steps.dart`, not copied. `ImportWizardScreen(mode:
    editPlan)`, edit mode only:
    - opens through `PlanImportService.openEditDraft`, which is new: it is
      `startEdit`, or null with no saved plan;
    - watches `editDraftProvider`;
    - has the AppBar "Edit plan", the step 1 title "Plan document" and
      "Discard changes" in the overflow menu;
    - closes to the Plan screen.
    `PracticesStep`, `CatalogPickerScreen` and `PracticeEditorScreen` take the
    mode and read the draft through `wizardDraftProvider(mode, propertyId)`
    (`features/import/wizard_draft.dart`). Steps 1 to 3 need no change: they
    already write only to the draft and the property. So Replace, Remove,
    Remove all, Add and the moves change only the draft's links (S02-12 AC16),
    and the Property step writes the property on Next.
  - Review in edit mode (`review_step.dart`): "Save changes".
    - If `hasWorkLogged(base)` is false, `PlanImportService.saveEdit` saves in
      place. The wizard returns to the Plan screen with "Plan updated".
    - Otherwise the "Save as version <n>" dialog opens
      (`features/plan/new_version_dialog.dart`). <n> is the highest saved
      number plus one (`nextSavedVersionNumber`). Save then passes the date and
      note, and the snackbar shows "Plan saved as version <n>" with the number
      `saveEdit` returns.
    - The import's save is unchanged. `_Row` and `_PracticeSummary` moved to
      `features/plan/plan_summary.dart` (`SummaryRow`, `PracticeSummary`), so
      the Plan screen shows practices as Review does.
  - The dialog (AC8, AC9):
    - "Takes effect" is a read-only field that opens the date picker. It
      defaults to `defaultEffectiveDate`.
    - "What changed" has 3 to 6 lines.
    - Both fields are checked by S02-12's `validateNewVersion`, and each
      message shows under its own field as the user picks or types. "Save
      version" returns nothing while any message shows, and `saveEdit` checks
      again. A `PlanEditException` from it, e.g. after midnight, shows its
      messages in a snackbar.
  - Plan screen (`features/plan/plan_screen.dart`) shows the active version:
    - "Version <n>", then "In effect from …" or "Takes effect …"
      (`versionEffectLabel`, today being `localToday(clock)` as on Home), and
      "What changed: …";
    - `CoverageBanner` for fewer than 4 chosen activities;
    - the rows "Plan years", "Target species", "Prepared by"
      (`preparerLabel` with the property's owners) and "Plan document" (the
      shared label), with "Open" for one file or "View files" for several,
      both through `viewPlanDocuments`;
    - then one card per chosen activity with its practices.
    The AppBar has "Edit plan". With an edit draft, the "Unsaved plan changes"
    card shows the draft's step ("Step 3 of 5: Activities"), "Continue
    editing" and "Discard changes".
  - Discarding (`features/plan/discard_edit.dart`): `confirmAndDiscardEdit`
    serves both the wizard's menu and the card. It counts the draft's files
    that the base version doesn't link (`attachedDuringEdit`), asks with
    `discardEditMessage`, then calls `PlanImportService.discardEdit`.
  - Home's overflow menu has "View plan" while the property has an active
    plan (`home_screen.dart`).
  - The practice editor's "Delete this practice?" adds "Work already logged
    for it is kept." when the practice's key has live entries
    (`getRecentPracticeKeys`).
  - The texts are named constants and functions in the new pure-Dart
    `core/domain/plan_labels.dart`.
- Assumptions and judgment calls:
  - **The AC4 row "limit one to certain years (S02-15)" is not tested.** The
    editor has no years control until S02-15, which the sprint builds after
    this story. The edit wizard keeps a practice's `years` unchanged.
    S02-15's AC4 already covers the Plan screen's "Only in …" line, so this
    row is checked when S02-15 is built.
  - The date picker offers the previous version's first day through Dec 31
    of the year after the latest allowed date (today's year + 2). That way
    AC9's "must take effect after Jan 1, 2026." and "no later than Dec 31,
    2027." can be picked and shown under the field. A picker limited to
    valid dates would hide them.
  - "Choose the date the new version takes effect" can't show in the app,
    because the field always has a date (the default) and the picker can't
    clear it. The check still runs.
  - The Plan screen's coverage banner reads the version's chosen activities,
    as Review does. Home's reads the activities whose practices apply in the
    year (S01-10), unchanged.
  - The "Unsaved plan changes" card's text is the draft's step heading
    ("Step 2 of 5: Property"), as Home's "Plan import in progress" card shows
    its step. AC6 gives no text for it.
  - The edit wizard's empty step 1 keeps the import's text and "Continue
    without a document".
  - "Plan updated" and "Plan saved as version 2" show through the root
    `ScaffoldMessenger`, on the Plan screen's Scaffold. That screen has no
    "Log work" button, so Home's notice (D01-5) isn't needed.
- For QA and the analyst (S02-12's data layer, not changed here):
  - S02-13's foundations note says "`watchEditDraft` returns the newest if
    there are ever two". `_editDraftOf` orders by `created_at` **ascending**
    with limit 1, so it returns the oldest. Nothing in Sprint 2 can make two,
    and S02-13 works either way. This is for the analyst to settle before
    sync.
  - No other S02-12 issue found. `startEdit`, `watchEditDraft`,
    `hasWorkLogged`, `saveEdit` (in place and new version) and `discardEdit`
    behave as their criteria say through the UI tests below.
- Observation (not a criterion): if "Edit plan" is tapped again within 4
  seconds of "Plan updated", the snackbar covers the wizard's bottom bar
  until it times out. The AC4 test that saves twice waits for it.
- Tests (55 new). Each is named `S02-13 ACn: …`.
  - `app/test/core/domain/plan_labels_test.dart` (13 unit):
    - the effect label, including a version starting today and the time of
      day;
    - the version numbers, the dialog and snackbar texts, AC12's three
      discard texts and `attachedDuringEdit`;
    - the edit step titles.
  - `app/test/features/plan/plan_screen_test.dart` (11 widget):
    - AC1: "View plan" and the route, every row, "Open", "View files" and the
      sheet, no document, 4 activities, "Prepared by" with owners (S02-9 AC6)
      and no "View plan" without a plan;
    - AC2: both header cases;
    - AC6: closing, reopening, "Continue editing" on the saved step, no
      import card on Home, and "Discard changes" on the card.
  - `app/test/features/plan/edit_plan_test.dart` (29 widget):
    - AC3: every step with its saved values;
    - AC4: 5 document cases, the property (checked in Edit property and in
      the database), 2 plan-year cases, species and preparer (text, then
      ticked), tick and add, untick through the dialog, and catalog, custom,
      changed and deleted practices. The changed practice keeps its row id and
      key;
    - S02-8 AC3's edit-wizard part;
    - AC5: the banner follows the boxes, Next with none ticked, Review with
      "Save changes" enabled, then the Plan screen and Home;
    - AC7 to AC11, including AC8's default date when v1 starts next year;
    - AC12: 3, 1 and 0 files attached, the saved order, files opening, and
      which copies are deleted;
    - AC13.
  - `app/test/features/plan/plan_edit_accessibility_test.dart` (2 widget,
    AC14): the Plan screen, steps 1 to 5, the dialog with and without an
    error, and the unsaved-changes card, in light and dark.
  - Shared setup: `app/test/support/plan_edit_helpers.dart`.
- Files:
  - New in `app/lib/`: `core/domain/plan_labels.dart`,
    `features/import/wizard_draft.dart`, and in `features/plan/`:
    `plan_screen.dart`, `new_version_dialog.dart`, `discard_edit.dart` and
    `plan_summary.dart`.
  - Changed in `app/lib/`: `app.dart`, `app_routes.dart`,
    `core/data/plan_import_service.dart`, `core/data/watch_providers.dart`,
    `features/home/home_screen.dart`, and in `features/import/`:
    `import_steps.dart`, `import_wizard_screen.dart`, `practices_step.dart`,
    `catalog_picker_screen.dart`, `practice_editor_screen.dart` and
    `review_step.dart`.
  - The test files above, and this section.
- Results: `flutter analyze` reports no issues. `flutter test` passes:
  - in UTC, 1,527 tests with 2 skipped (1,472 before, plus 55);
  - with `TZ=America/Chicago`, 1,529 tests (the Central-time guards run).
- Verify (from `app/`): `flutter test test/features/plan
  test/core/domain/plan_labels_test.dart`.

**QA (2026-11-30, round 8a)**

- **Done** at `2db9c35` (S02-13's commit `6317f41`). AC1 to AC14 pass.
  AC4's row "limit one to certain years (S02-15)" **Waits for S02-15**;
  it doesn't hold this story.
- **D02-50 (minor, open, non-blocking):** "Plan updated" (and "Plan saved
  as version 2") goes through the root `ScaffoldMessenger`, so if "Edit
  plan" is tapped again within 4 seconds the snackbar lies over the
  wizard's Next button, as D01-5 did on Home. Skipped test `QA S02-13
  D02-50: …`.
- **The handoff's points:** none is a defect. The picker's wide range lets
  AC9's date messages show and still blocks (NFR-15); "Choose the date …"
  can't arise because the field always has a date; the card's step line
  is extra text AC6 doesn't forbid; `watchEditDraft` returning the oldest
  draft contradicts this story's note but nothing in Sprint 2 makes two.
  Each is a question for the analyst (observations 80 to 83).
- **Probes passed:** in place with no or only deleted entries; a new
  version after an entry or a Done mark for the version's year (Q92),
  including "Save as version 3" from a v2 that takes effect next year; the
  dialog on v1's first day, Jan 2, Dec 31 and Jan 1 around both year ends,
  after Dec 31 of next year, an empty, spaces-only, 500- and 501-character
  or emoji note; discarding with replaced, attached and removed files,
  from the wizard and the card; deleting a practice with entries (kept
  under v1); leaving mid-edit and coming back through the card and "Edit
  plan"; a mid-year v2 edited in place, then a v3; 320 dp at 2.0x in both
  themes with long names and a 500-character note.
- **For the analyst:** observations 84 (the card shows after opening and
  closing with no change), 85 (the Plan screen and Home count coverage
  differently when a ticked activity has no practice), 86 (AC13's line
  ignores Done marks and the untick dialog), 87 (the dialog closes on a
  tap outside it).
- QA tests: `app/test/features/plan/plan_edit_qa_test.dart` (23: 22 run, 1
  skipped for D02-50). Details in `docs/qa/sprint-02-report.md` ("Round
  8a: S02-13").

---

Then the rest of the sprint.

### S02-14 Edit and delete log entries, showing who and when

Status: Done (D02-60 Fixed by S02-23, QA round 10; AC14 needs a device)
Traces: LOG-9, USR-6 (display), PLN-9, LOG-8 (late flag after a date change)

As a landowner, I want to fix or remove an entry I got wrong, and see who logged
or changed it and when, so that my progress and report are right.

**Acceptance criteria**

1. Given the Entries tab, when an entry row is tapped, then a screen titled
   "Entry" opens at `/log/<id>`. (Home's "Recent entries" rows, added in S02-18,
   open the same screen.) It shows:
   - the date or range;
   - the practice description, or the "What was done" text for unplanned work;
   - the activity label;
   - the chips "Unplanned", "Outside plan years" (S02-19) and "Late" when they
     apply ("Retired" comes in S02-16);
   - "Amount" ("12.5 acres"), "Hours worked" ("3.5 hours"), "Cost"
     ("$1,250.00"), "Performed by" and "Notes";
   - "Plan version" ("Version 1", or "None" when no version was in effect);
   - "Logged by You on Mar 14, 2026 at 3:42 PM".
   Optional fields that are empty are not shown. (This changes S01-11 AC12,
   where rows could not be tapped.) [widget]
2. Given an entry whose `updatedAt` differs from its `createdAt`, then the
   Entry screen also shows "Last changed by You on Mar 15, 2026 at 9:05 AM".
   Given `createdBy` is not this install's user id, then the text reads
   "Logged by Another user on …". Given an entry whose plan version changed
   because a new plan version was saved (S02-12 AC8), then no "Last changed"
   line shows. (Added on 2026-11-30 by the foundations review, F4, O7.)
   [widget]
3. Given the Entry screen, when the AppBar action with tooltip "Edit entry" is
   tapped, then a form titled "Edit entry" opens, filled with the saved values:
   - the date (or range, with "Date range" on);
   - Amount "12.5", Hours "3.5" and Cost "1,250.50" (from 125050 cents);
   - Performed by and Notes.
   For a planned entry, the practice and activity are shown as text and can't be
   changed. For unplanned work, "Activity", "What was done" and "Unit" can be
   changed (Q27). [widget]
4. Given the edit form, when Amount is changed from 12.5 to 15 and Save is
   tapped, then the entry is updated, the Entry screen shows "15 acres" and a
   "Last changed by You …" line, and the snackbar says "Entry updated". Home's
   row for the practice shows "15 of 60 acres" without any navigation. [widget]
5. Given the edit form, when Save is tapped without any change, then the form
   closes, there is no snackbar, and `updatedAt` is unchanged. [widget]
6. Given the edit form, then S02-7's rules for the entry form apply, checked as
   the user types: the rows marked "Blocks" stop Save, and the rows marked
   "Advises" show their advice and don't (S02-19). [widget]
7. Given a planned entry whose start date is changed, then the validator checks
   the version in effect on the new start date. If that version has no practice
   with the entry's `practiceKey`, or the practice doesn't apply in the new
   year, it shows S02-19 AC17's caution Recommendation, and Save still works.
   The entry becomes "Outside plan years" for that year (S02-19 AC18). When the
   start date is unchanged, the advice isn't shown, so an old entry for a
   dropped practice can have its notes fixed without it. (Changed on
   2026-11-30: it was an error.) [unit for the validator, widget for the
   advice]
8. Given an entry dated 2026-06-15 under v1, and v2 in effect from 2026-07-01,
   when its date is changed to 2026-07-15, then the Entry screen shows "Version
   2". [widget]
9. Given an injected clock of 2026-03-02 and an entry created on 2026-03-01 and
   dated 2026-02-20, when its date is changed to 2025-12-30, then it leaves the
   2026 list and 2026 progress, appears in the 2025 list with the chip "Late",
   and counts toward 2025 progress. [widget]
10. Given the Entry screen, when the action with tooltip "Delete entry" is
    tapped, then a dialog "Delete this entry?" says "It will no longer count
    toward 2026 progress." (the entry's year), with "Cancel" and "Delete".
    Delete soft-deletes the entry, returns to the previous screen and shows the
    snackbar "Entry deleted", and the entry is gone from Entries and Home.
    Cancel changes nothing. [widget]
11. Given a practice with a target of 60 acres and entries of 48 and 12 (Done),
    where it is the only Done practice in its activity, when the 12-acre entry
    is deleted, then the row shows "48 of 60 acres" and "In progress", and the
    3-of-7 card's met count drops by one. [widget]
12. Given `/log/<id>` for a deleted or unknown entry, then the screen shows
    "This entry was deleted." and a button "Back". [widget]
13. Given the Entry screen and the edit form with sample data, then both pass
    `androidTapTargetGuideline` and `textContrastGuideline` in the light and
    dark themes. [widget]
14. Given a phone in airplane mode, when an entry is edited and another is
    deleted, and the app is force-stopped and reopened, then both changes are
    still there. [manual, Needs device]

**Notes for the developer**

- Routes are outside the shell: `/log/:id` and `/log/:id/edit`, opened with
  go_router (`context.push`), not `Navigator.push` (see the Sprint 1 QA report,
  observation 1).
- Reuse the S01-11 entry form in an edit mode. Write with
  `LogEntryRepository.update` and `softDelete` (S02-5), which record the
  changes.
- Put `userLabel(id, currentUserId)` ("You" or "Another user") and
  `formatDateTime` in `core/domain/formatting.dart`. Show `createdAt` and
  `updatedAt` in local time.
- Extend `core/domain/entry_validation.dart` with `startDateChanged` and a
  lookup of the version in effect on the new start date.
- LOG-9 limits editing to Owners and Editors. There is one local user until
  members arrive (Next), so no role check is made yet.
- Showing the `changes` history is out of scope. It is recorded, not shown.

**Handoff (developer, 2026-11-30)**

Built on `0febd7c`. No schema change, no new packages; build_runner leaves
the generated code unchanged.

- Domain (pure Dart, `app/lib/core/domain/`):
  - `formatting.dart`: `userLabel(id, currentUserId)` ("You" or "Another
    user"), `formatDateTime` ("Mar 14, 2026 at 3:42 PM", a pattern with a
    plain space before AM/PM; the caller passes a local time, D2),
    `formatCost` ("$1,250.00"), `formatCents` ("1,250.50", for the form,
    from whole cents with no floating point) and `formatHours` ("3.5
    hours", "1 hour").
  - `entry_detail.dart` (new): `EntryRecord` and `entryDetail(...)` give the
    Entry screen's texts. The date, title, activity, amount and chips come
    from `entryRows`, so they match the Entries row. "Plan version" is
    "Version <n>" for the entry's `plan_version_id`, else "None". The
    "Last changed" line shows only when `updatedAt` isn't `createdAt`; a
    version move by `reassignEntryVersions` isn't stamped, so it never
    shows one (AC2, O7). Local time comes in as a function, so the domain
    never reads the zone.
  - `entry_validation.dart` (AC7): `startDateChanged(saved, edited)` (by
    calendar day), `practiceInEffectOn(plans, key, date)` (the version in
    effect on the date, `versionInEffectOn`, and the practice applying in
    that year) and `editedEntryPlanYearAdvice(...)`, which returns S02-19
    AC17's Recommendation only when the start date changed. `validateEntry`
    is unchanged, so the advice never blocks.
- Data (`log_entry_repository.dart`):
  - `softDelete` now returns an `EntryDeletion` (the entry id and the
    delete's timestamp), or null when nothing was deleted. Callers that
    ignore it are unaffected.
  - `restore(EntryDeletion)` (new), for "Undo": it clears `deleted_at` only
    on the entry that still has that delete's timestamp (D3), and stamps
    `updatedAt` and `updatedBy` with now and the current user, like an
    edit. It appends a `changes` row (`deleted_at`, the timestamp to SQL
    NULL) beside the delete's; `changes` stays append-only. A second Undo,
    or one after a later delete, writes nothing and returns false.
- Screens (`app/lib/features/log/`):
  - `entry_screen.dart` (new): `EntryScreen` at `/log/<id>` (AC1, AC2,
    AC10, AC12), with "Edit entry" and "Delete entry" actions, its own
    `ScaffoldMessenger` for "Entry updated", the delete dialog, and
    `EntryGone` ("This entry was deleted." and "Back"). `openEntry(context,
    ref, id)` pushes the screen and, when the entry was deleted there,
    shows "Entry deleted" with "Undo" on the screen it was opened from.
    **S02-18:** Home's "Recent entries" rows should call `openEntry`.
  - `entry_form_screen.dart`: the S01-11 form gains an edit mode.
    `EditEntryScreen` at `/log/<id>/edit` fills it from the saved entry
    (AC3). A planned entry keeps its practice, activity, unit and text (the
    header shows the practice's newest description); unplanned work can
    change its activity, "What was done" and unit (Q27). Save calls
    `LogEntryRepository.update` and closes with `true` only when
    `updatedAt` moved, so a save with no change shows no snackbar (AC5).
    The date picker reaches back to the entry's own year if that is older
    than the plans' first year. All of S02-7's checks are the same code as
    "Log work" (AC6).
  - `entry_providers.dart` (new): `entryProvider(id)`, `currentUserProvider`
    and `entryViewProvider(id)`.
  - `entry_texts.dart` (new): the story's texts as named constants.
  - `entries_screen.dart`: rows are tappable (`InkWell`, same key) and open
    the Entry screen through `openEntry` (changes S01-11 AC12's "not
    tappable").
- Shared files, kept small: `app/lib/app.dart` (two routes, `/log/:entryId`
  and `/log/:entryId/edit`, after the fixed `/log/…` routes) and
  `app/lib/app_routes.dart` (`AppRoutes.entry` and `AppRoutes.editEntry`).
  Home, the providers files and the test support files are untouched.
- Decisions and assumptions:
  - **Undo is an addition beyond the criteria**, asked for by the main
    session: "Entry deleted" has an "Undo" action (`persist: false`, so it
    goes after the usual time like "Entry saved"). Restoring later (LOG-10)
    stays Next. Undo brings back exactly the entry that delete hid, and
    **the restore is stamped like an edit** (main session, 2026-11-30): a
    restore is the user's own action, and sync will compare `updatedAt` to
    merge (D2, D5). Moving `updatedAt` back to before the delete would let
    the delete win on another phone, so the entry would stay deleted there.
    `updatedAt` never moves back, and after Undo the Entry screen shows
    "Last changed by You on …", which is accurate. (The first build put
    the old stamps back; changed before QA.)
  - AC4, "without any navigation": Riverpod 3 pauses widgets that aren't
    visible, so Home (under the Entry screen) takes the new value when it
    shows again, in the first frame and without reloading. The test goes
    back, taps Home and checks after one `pump()`.
  - AC7 checks the version **in effect on the new start date**, as the AC
    says. "Log work" (S02-19 AC17) still checks the version that sets the
    year's targets (`forYear`); they differ only in a year with a mid-year
    version.
  - D11: the form validates; `LogEntryRepository.update` doesn't re-run the
    form's validations, as `add` doesn't either. Left for the write path
    (D5, S03-21).
  - LOG-9's role check: none yet (one local user), as the notes say.
- Tests (43 new), each named `S02-14 ACn: …`:
  - `app/test/core/domain/entry_detail_test.dart` (18 unit: AC1, AC2 and
    the formatting helpers, AC7's validator including "in effect on the
    date, not the year's version", unchanged dates, and the advice never
    making the entry invalid).
  - `app/test/core/data/entry_restore_test.dart` (4 unit: what
    `softDelete` returns; Undo bringing back every value and recording the
    restore; Undo stamped with now and the current user, after the delete's
    timestamp (written first, failed against the first build); and an Undo
    that no longer applies).
  - `app/test/features/log/entry_screen_test.dart` (21 widget: AC1 ×3, AC2
    ×2, AC3 ×2, AC4, AC5, AC6 ×2 (every "Blocks" row of the entry form as
    the user types, and the acreage "Advises" row), AC7 ×2, AC8, AC9, AC10
    ×2 (with Undo), AC11, AC12 and AC13 in both themes). The widget tests
    make the app's user the setup repositories' user, as in the app.
- AC14 is the device check (airplane mode, force-stop).
- Results: `flutter analyze` reports no issues. `flutter test` passes 1,515
  tests with 2 skipped in UTC, and 1,517 with none skipped with
  `TZ=America/Chicago`.
- Verify (from `app/`): `flutter test test/features/log
  test/core/domain/entry_detail_test.dart
  test/core/data/entry_restore_test.dart`.

**QA (2026-11-30, round 8b)**

- **Done** at commit `2db9c35`. AC1 to AC13 pass; AC14 (airplane mode,
  force-stop) needs a device and is on the round 8b checklist.
- **Undo** (beyond the criteria): it brings back exactly the row the delete
  hid, with only `updatedAt` (after the delete's) and `updatedBy` new;
  `changes` keeps every earlier row unchanged and gains one; a second
  Undo, or one after a later delete, returns false and writes nothing.
- **D02-60 (minor, open):** `restore` doesn't work out `plan_version_id`
  again, so an entry restored after a new version moved the dates keeps
  the old one (D7). Not reachable in the 4 seconds "Undo" shows; it will
  be with LOG-10 and sync. QA's failing test is skipped.
- **Probes:** no "Last changed" after a version move, also after a Save
  with no change, and one after a real edit and after Undo; dates moved
  back and forth across a version's effective date (advice only for a
  changed day whose version lacks the practice, never blocking); every
  "Blocks" row of S02-7's entry form, including a range across Dec 31;
  planned entries keep practice, activity and unit; an entry deleted while
  its screen or edit form is open; 2x text at 320 dp in both themes.
- QA tests: `app/test/features/log/entry_screen_qa_test.dart` (15, one
  skipped for D02-60). Observations 90 and 93. Details in
  `docs/qa/sprint-02-report.md` ("Round 8b").

---

### S02-15 Limit a practice to certain plan years

Status: Done
Traces: PLN-6 (UI; the rule exists from S01-4)

As a landowner with a multi-year plan, I want to say a practice happens only in
certain years, so that it isn't expected or counted in the others.

**Acceptance criteria**

1. Given the practice editor (import or edit wizard) on a 2024–2028 plan, then a
   section "Plan years" has a switch "Every plan year" (on by default). Turning
   it off shows one `FilterChip` per plan year, 2024 to 2028. [widget]
2. Given an ongoing plan starting in 2026 and today in 2026, then the chips run
   from 2026 to 2031 (the current year + 5), plus any later year already saved
   on the practice. [widget]
3. Given "Every plan year" is off and no chip is selected, when Save is tapped,
   then the editor shows "Choose at least one year" and doesn't save. [widget]
4. Given chips 2025 and 2027 are selected and saved, then the practice's `years`
   are [2025, 2027]. Its list row, the Review step and the Plan screen show the
   line "Only in 2025 and 2027". With "Every plan year" on, `years` is empty and
   no line shows. [widget]
5. Given `formatPracticeYears([2028, 2025, 2026])`, then it returns "Only in
   2025, 2026 and 2028". [2027] gives "Only in 2027", and [] gives null. [unit]
6. Given a practice limited to [2027], the only one under Erosion control, then
   for 2026 Home doesn't list it, the 3-of-7 card shows Erosion control as "Not
   in plan", and the log picker doesn't offer it. For 2027 all three include it.
   [widget]
7. Given a practice limited to [2030] when the plan years are changed to
   2024–2028, then Review shows the caution Recommendation "Brush management is
   limited to 2030, outside the plan years, so it won't apply in any year. Edit
   the practice or change the plan years." "Save plan" and "Save changes" still
   save, and the practice applies in no year (S01-4 AC2). (Changed on
   2026-11-30, NFR-15: it was an error that stopped the save.) [widget]

**Notes for the developer**

- Files: the S01-9 practice editor, plus `formatPracticeYears` in
  `core/domain/formatting.dart`. The checks reuse
  `PlannedPracticeInfo.appliesInYear`.
- On a plan with logged work, changing a practice's years goes through a new
  version (S02-12 and S02-13), like any other edit.

**Handoff (developer, 2026-11-30)**

Built on `a0b9bf2`. No schema change (`planned_practices.years` exists since
Sprint 1), no new packages; build_runner leaves the generated code unchanged.

- Domain (pure Dart):
  - `core/domain/formatting.dart`: `formatPracticeYears(years)` (AC5) and
    `joinYears(years)`, which sorts, drops repeats and joins with no cap.
  - `core/domain/practice_input.dart`:
    - the texts `practiceYearsSectionLabel`, `everyPlanYearLabel`,
      `chooseAtLeastOneYearMessage` and `thisPracticeLabel`;
    - `practiceYearChoices(startYear:, endYear:, currentYear:, saved:)`
      (AC1, AC2);
    - `practiceYearsError(everyYear:, selected:)` (AC3), a blocking
      validation (Q85);
    - `practiceYearsAdvice(practice, plan)` (AC7), a caution
      Recommendation with no link. It is null unless the practice is
      limited and `PlannedPracticeInfo.appliesInYear` is false for every
      one of its years.
- Practice editor (`features/import/practice_editor_screen.dart`, import
  and edit wizards):
  - a "Plan years" section after Frequency, with a `SwitchListTile`
    "Every plan year" and, when it is off, one `FilterChip` per offered
    year (48 dp targets);
  - the chips sit in a `FormField`, so Save shows "Choose at least one
    year" through `validateAndReveal` and saves nothing. Once a chip has
    been tapped, the error follows the chips;
  - Save stores `years` ascending, or `[]` with the switch on;
  - the editor now gets the draft's `PlanVersionInfo` for its plan years.
    "Today" is `localToday(clock)`, as on Home.
- "Only in …" (AC4): added to the practice's row on step 4
  (`practices_step.dart`) and to `PracticeSummary` (`plan_summary.dart`),
  so Review and the Plan screen show it.
- Review (`review_step.dart`): one caution banner (AC7's text) per
  practice limited only to years outside the plan's, after the
  missing-practices advice. "Save plan" and "Save changes" are unchanged,
  so both save.
- S02-7's table row "Practice editor, Review | … outside the plan years"
  names the editor too. The same advice therefore also shows under the
  editor's chips (key `practice-years-advice`), and never blocks.
- Assumptions:
  - AC2's "plus any later year already saved" covers any saved year
    outside the range, earlier ones too, so it can be unselected. That is
    how AC7's 2030 shows under a 2024–2028 plan.
  - An ongoing plan that starts after the current year + 5 offers its
    start year only. With no start year (a draft before step 2), the
    range starts at the current year. Neither can happen through the
    wizard today.
  - With several years outside the plan, AC7's text joins them ("limited
    to 2029 and 2030, …"). With an empty description in the editor, it
    names "This practice".
  - AC6 needed no code: Home, the 3-of-7 card and the picker already use
    `appliesInYear` (S01-4). It is tested with today in 2027, because the
    year button offers only years up to the current one.
- S02-13's deferred AC4 row is now tested: `S02-13 AC4: a practice limited
  to certain years (S02-15) shows "Only in 2025 and 2027" on the Plan
  screen, and keeps its row and key`, in `edit_plan_test.dart`.
- S02-19 AC19: `validation_table_test.dart` now has the "Plan years" rows:
  "Choose at least one year" blocks, and AC7's advice advises, with no
  error.
- Tests (25 new):
  - `app/test/core/domain/practice_years_test.dart` (12 unit): AC5, the
    chips for AC1 and AC2, AC3 and AC7;
  - `app/test/features/import/practice_years_test.dart` (12 widget):
    - AC1 in the import and the edit wizard;
    - AC2, with and without saved later years;
    - AC3;
    - AC4: the row, Review and the Plan screen, and the switch clearing
      the years;
    - AC6 for 2026 and 2027;
    - AC7 through "Save plan" and "Save changes";
    - the editor and Review against the tap-target and contrast
      guidelines, in light and dark;
  - `edit_plan_test.dart` (1 widget, S02-13 AC4).
- Mutation checks, both caught: Review without the advice, and years saved
  in tap order instead of ascending.
- Shared files touched, for the merge with S02-14 and S02-18:
  - `practices_step.dart`, `plan_summary.dart` and `review_step.dart`: a
    few lines each;
  - `validation_table_test.dart`.
- Results: `flutter analyze` reports no issues. `flutter test` passes, with
  S02-16 in the same tree: 1,601 tests with 2 skipped in UTC, and 1,603 with
  `TZ=America/Chicago`.
- Verify (from `app/`): `flutter test
  test/core/domain/practice_years_test.dart
  test/features/import/practice_years_test.dart
  test/features/plan/edit_plan_test.dart
  test/core/domain/validation_table_test.dart`.

**QA (2026-11-30, round 9)**

- **Done** at commit `c442d9a`. AC1 to AC7 pass. This was S02-15's first
  QA.
- **S02-13 AC4's deferred row** (a practice limited to certain years on
  the Plan screen) is tested by `S02-13 AC4: a practice limited to certain
  years (S02-15) shows "Only in 2025 and 2027" …`: same row, id and key.
- **Probed:** saved years outside the plan, before and after it, offered
  and chosen; the switch off with no year blocks; plan years changed on
  step 2 after the limit (2024–2030 to 2026–2030: no advice; to 2026–2028:
  the advice names both years, and "Save plan" saves); a new version
  carries `years` under the same key; a limit saved as a new version from
  Nov 28, 2026 retires the practice in 2026 on Home, the 3-of-7 card and
  the Entries list (S02-16 AC3 through the screens); 320 dp with Roboto
  and 2x text, light and dark.
- QA tests: `app/test/features/import/practice_years_qa_test.dart` (5).
  No defect. Details in `docs/qa/sprint-02-report.md` ("Round 9").

---

### S02-16 Retired practices after a mid-year change

Status: Done
Traces: "Mid-year changes" (practices dropped earlier in the year appear as "retired" with their logged work), PLN-8, PLN-11

As a landowner whose plan changed mid-year, I want to see work I logged on a
practice the new version dropped, so that it isn't lost or mistaken for
unplanned work.

**Acceptance criteria**

Rules (pure Dart)

1. Given v1 (2026-01-01 to 2026-06-30) with Prescribed burning (key K1) and
   Brush management (K2), and v2 (from 2026-07-01) with K2 and Food plots (K3),
   then `retiredPractices(year: 2026, today: 2026-11-29, versions:,
   practicesByVersion:)` returns K1, with the description and activity from v1
   and `droppedOn` 2026-07-01. For 2027 (today 2027-02-01) and for 2025 it
   returns nothing. [unit]
2. Given v1 ending 2025-12-31 and v2 from 2026-01-01 without K1, then neither
   2025 nor 2026 has retired practices. A change at the year boundary retires
   nothing. [unit]
3. Given K1 is in v2 but limited to [2027], having applied every year in v1,
   then K1 is retired in 2026 with `droppedOn` 2026-07-01. [unit]
4. Given v2 takes effect on 2027-03-01 and today is 2026-11-29, then 2026 has no
   retired practices. A version counts only from its effective date up to today
   (or Dec 31 for a past year). [unit]
5. Given 2026 entries for K1 (planned under v1), K3, a key in no version, and no
   key, when they are classified with the retired practices, then K1's entries
   go to a `retired` group for K1, K3's entries go to K3, and the other two are
   unplanned. Retired practices are never part of the 3-of-7 input (Q24). [unit]
6. Given K1 (target 200 acres) with 40 acres logged in 2026, then its retired
   progress label is "40 of 200 acres". A no-target retired practice shows "1
   entry", "<n> entries" or "No entries". [unit]

Screens

7. Given Home for 2026 with K1 retired, then a section "Retired practices"
   follows "Planned practices". It shows the text "Dropped from your plan this
   year. Work logged for these is kept but doesn't count toward this year's
   targets." and a row with "Prescribed burning", the subtitle "Habitat control ·
   Dropped Jul 1, 2026", the progress text ("40 of 200 acres") and a chip
   "Retired". With no retired practices the section is absent. [widget]
8. Given a K1 entry in the Entries list and on the Entry screen, then it shows
   the chip "Retired", not "Unplanned". The "Unplanned work" section and the
   3-of-7 card don't change. [widget]

**Notes for the developer**

- Retired in year Y: a key that applied in Y under some version W other than the
  year's version V (`versionForYear`), where W was in effect on some day from
  Jan 1 of Y to the earlier of Dec 31 of Y and today, and that is not among V's
  practices that apply in Y. `droppedOn` is the day after the `effectiveTo` of
  the latest such W.
- Files: `core/domain/retired_practices.dart`, an extension of
  `classifyEntries` (S01-4) with an optional `retired` input, and the Home
  section.
- Retired practices aren't in the log picker, since only the year's version's
  practices are.
- A retired key's entries go to the retired group, not to S02-19's "Outside
  plan years" group: retired is checked first (S02-19 AC18).

**Handoff (developer, 2026-11-30)**

Built on `a0b9bf2`, in the same tree as S02-15. No schema change, no new
packages; build_runner leaves the generated code unchanged.

- Domain (pure Dart):
  - `core/domain/retired_practices.dart` (new):
    - `retiredPractices(year:, today:, versions:, practicesByVersion:)`
      follows the notes' definition. V is `versionForYear`; W is any other
      saved version with an `effective_to` that was in effect on some day
      from Jan 1 to the earlier of Dec 31 and today. A key retires when it
      applies in the year under W (`appliesInYear`) and not among V's
      practices that apply in the year. The latest W gives the
      description, activity and target, and `droppedOn` is the day after
      its `effective_to`;
    - the result is ordered by activity, then `droppedOn`, then plan order;
    - `RetiredPractice` (`practice`, `droppedOn`, `subtitle`: "Habitat
      control · Dropped Jul 1, 2026");
    - `retiredProgressLabel` (AC6) reuses `evaluatePractice` without done
      marks;
    - the texts `retiredLabel`, `retiredPracticesTitle` and
      `retiredPracticesText`.
  - `classifyEntries` (`entry_rules.dart`) takes an optional `retired`.
    Its entries go to `EntryClassification.retired`: one `RetiredGroup`
    per retired practice, also with no entries. This is checked before
    "Outside plan years". A key that is also one of the year's practices
    stays planned.
  - `buildYearDashboard` takes `retired` and exposes
    `YearDashboard.retired`. `PropertyPlans.retiredIn(year, today)` wraps
    `retiredPractices`. `entryRows` takes `retired` and sets
    `EntryRow.isRetired`. The row's title is the retired practice's
    description.
  - Without the new inputs, every function behaves as before.
- Screens:
  - Home: `features/home/retired_section.dart` (new),
    `RetiredPracticesSection` (key `retired-practices`, rows
    `retired-<practiceKey>`). In `plan_dashboard.dart` it sits right after
    the planned practices' groups, before "Unplanned work". It shows only
    while the year has a plan in effect, like the other sections.
  - Entries list (`entries_screen.dart`): the chip "Retired" (neutral
    tone) instead of "Unplanned" or "Outside plan years".
  - `year_providers.dart`: `yearDashboardProvider` and `entryRowsProvider`
    pass `retiredIn(year, localToday(clock))`.
- AC8's Entry screen part was done after the merge with S02-14: see
  "Follow-up after the merge" below. AC8 is complete.
- Observation 6a-6, as the criteria allow:
  - Settled: Home's grouping and the Entries chip. Work logged for a
    dropped practice while the earlier version was in effect now shows
    as "Retired", under "Retired practices", no longer under "Outside the
    plan's years". This matches the repository's link to v1.
  - **Not covered, for the analyst:** the entry form's plan-year advice
    (S02-19 AC17). A new entry can't be logged for a retired practice,
    since the picker offers only the year's practices. But S02-14's
    "Edit entry" shows the advice when an entry's start date changes
    (S02-14 AC7). For a retired practice's entry moved within its year,
    the advice would say "isn't in your plan for 2026 … marked "Outside
    plan years"" while the entry is shown as "Retired". No criterion says
    what the form should say for a retired practice, so nothing was
    changed.
  - All of a retired key's entries in the year are retired, including any
    dated after `droppedOn`. AC5 doesn't split them by date, and no rule
    was added.
- Assumptions:
  - A version with no `effective_to` other than V is skipped; that only
    happens with two active versions, which `planTimeline` puts right.
  - The chip's tone is neutral, since "Retired" isn't a warning. The
    shared labels give no tone.
  - Home's text says "this year" for a past year too, as AC7 gives it.
- Tests (24 new):
  - `app/test/core/domain/retired_practices_test.dart` (19 unit):
    - AC1 to AC4, including:
      - a past year running to Dec 31;
      - a version that starts and ends after today;
      - three versions, where the latest W's description and day win;
      - a practice that didn't apply under W;
      - drafts and the activity order;
    - AC5: the groups, the order against "Outside plan years", the 3-of-7
      states and progress unchanged with 200 acres of retired work, and a
      retired key that is also planned;
    - AC6's labels;
    - AC7's subtitle;
    - AC8's `EntryRow.isRetired`.
  - `app/test/features/home/retired_practices_test.dart` (5 widget):
    - AC7: the section, its text and row, and its place after "Planned
      practices";
    - AC7: no section without retired practices, also for 2025;
    - AC8: the Entries chip, plus Habitat control "Not in plan" on the
      3-of-7 card with 200 acres of retired work, and "Unplanned work"
      holding only the unplanned entry;
    - the section against the tap-target and contrast guidelines, in light
      and dark.
- Mutation check: ignoring "up to today" was first missed. The test for a
  version that starts and ends after today was added for it, and now fails
  on that change.
- Shared files touched, for the merge with S02-14 and S02-18:
  - `plan_dashboard.dart`: 9 lines after the planned practices' loop, and
    one import;
  - `entries_screen.dart`: the chip;
  - `year_providers.dart`: 3 lines;
  - `entry_rules.dart`, `entry_list.dart` and `dashboard.dart`: optional
    parameters only.
- Results: `flutter analyze` reports no issues. `flutter test` passes, with
  S02-15 in the same tree: 1,601 tests with 2 skipped in UTC, and 1,603 with
  `TZ=America/Chicago`.
- Verify (from `app/`): `flutter test
  test/core/domain/retired_practices_test.dart
  test/features/home/retired_practices_test.dart`.

**Follow-up after the merge (developer, 2026-11-30)**

Built on `f755350`, where S02-13, S02-14, S02-15, S02-16 and S02-18 are
merged. AC8 is now complete.

- AC8, the Entry screen:
  - `entryDetail` (`core/domain/entry_detail.dart`) passes the year's
    retired practices (`PropertyPlans.retiredIn(entry.year, today)`) to
    `entryRows`, and `EntryDetail.isRetired` is new.
  - `features/log/entry_screen.dart` shows `StatusPill(retiredLabel)`
    among the chips, as the Entries list does.
- S02-14's tests changed by AC8, in `entry_screen_test.dart`:
  - Both `S02-14 AC7` tests drop brush with a v2 from Jul 1, 2026, so
    brush is retired in 2026. Their entry now shows "Retired", not
    "Outside plan years". Retired is checked first (S02-19 AC18's note,
    S02-16's notes). Each changed line has a comment citing S02-16 AC8.
  - So that S02-14 AC7's "The entry becomes "Outside plan years"" is
    still tested, a new `S02-14 AC7` test makes the change at the year
    boundary instead: v2 from 2027-01-01 drops brush, which retires
    nothing (S02-16 AC2). An entry is moved from Dec 15, 2026 to Jan 15,
    2027; the advice shows, Save works and the entry is "Outside plan
    years".
  - The analyst point above still stands: within its year, the moved
    retired entry's advice says "marked "Outside plan years"", while the
    Entry screen shows "Retired".
- S02-18 AC12: a new test, `S02-18 AC12: Home shows every section in order,
  with Retired practices (S02-16) between Planned practices and Unplanned
  work`, in `schedule_sections_test.dart`. It checks all ten sections in
  order, on S02-18's data, plus a v2 from Jul 1 that drops "Brush
  management".
  - `_everySection` gained an optional `extra` list of practices.
  - The comment in the existing AC12 test now points to the new test.
- New tests (3): the AC8 Entry screen test in
  `app/test/features/home/retired_practices_test.dart`, the S02-18 AC12
  test and the year-boundary S02-14 AC7 test.
- Results: `flutter analyze` reports no issues. `flutter test` passes
  1,693 tests with 2 skipped in UTC (1,690 at `f755350`, plus 3), and 1,695
  with `TZ=America/Chicago`.
- Verify (from `app/`): `flutter test
  test/features/home/retired_practices_test.dart
  test/features/home/schedule_sections_test.dart
  test/features/log/entry_screen_test.dart`.

**QA (2026-11-30, round 9)**

- **Done** at commit `c442d9a`. AC1 to AC8 pass, including AC8's Entry
  screen part from the follow-up. This was S02-16's first QA.
- **S02-14 AC7's changed tests are right:** brush, dropped by v2 from
  Jul 1, is retired in 2026, and retired is checked first (S02-19 AC18's
  note, Q87). AC7 stays fully tested: the validator's unit tests, the
  advice's text on the form, and the new year-boundary test for "Outside
  plan years".
- **Probed:** versions from Jan 1 (nothing retires), Jul 1 and Dec 31 on
  each side of the day; two mid-year versions; a practice dropped,
  brought back and dropped again; entries before, on and after the drop;
  the 3-of-7 count with 200 acres of retired work; Home's section order;
  the Entries list, Recent entries and the Entry screen chips; the day v2
  takes effect at 03:00 UTC, which is still Jun 30 in Central time; a
  200-character name at 320 dp with 2x text.
- **The known gap is observation 100, for the analyst:** a retired
  practice's entry moved past the drop in "Edit entry" shows S02-19
  AC17's advice saying it will be marked "Outside plan years", and the
  Entry screen then shows "Retired". No criterion covers the form for a
  retired practice, so it is not a defect. Observations 101 (a version
  never in effect after a sync merge), 102 (a mid-year version whose plan
  years start next year) and 103 are for the analyst and architect.
- QA tests: `app/test/core/domain/retired_practices_qa_test.dart` (10) and
  `app/test/features/home/retired_practices_qa_test.dart` (4). No defect.
  Details in `docs/qa/sprint-02-report.md` ("Round 9").

---

### S02-17 Schedule rules: months left, agenda month and overdue practices (domain)

Status: Done
Traces: LOG-7 (follow-up to S01-5), SCH-1, SCH-3, Home ("this month's scheduled work", "overdue practices")

Pure Dart in `core/domain/`. S02-18 uses these, and so does Sprint 3's monthly
plan notification (S03-3).

**Acceptance criteria**

On-track warning (follow-up from S01-5)

1. Given the S01-5 on-track warning showing for 2026 with 2 activities on track,
   then the months left count the current month as one: on 2026-10-01 and
   2026-10-31 the text is "On track: 2 of 7 activities, with 3 months left in
   2026. At least 3 are needed."; on 2026-11-01 and 2026-11-30 it says "with 2
   months left"; on 2026-12-01 and 2026-12-31 it says "with 1 month left". This
   replaces S01-5 AC7's fixed text. S01-5 AC6 (when the warning shows) is
   unchanged. [unit]
2. Given `monthsLeftInYear(today)`, then it returns 13 − the month: 3 in
   October, 1 in December, 12 in January. [unit]

Agenda month (SCH-3)

3. Given `agendaForMonth(year: 2026, month: 12, version:, practices:,
   progress:)` with the practices below, then it returns, in activity enum order
   and then plan order, every practice that applies in 2026 and whose window
   contains December. Each item has its status, progress label (when there is a
   target) and tag:
   - Prescribed burning (Dec–Mar): "Opens this month";
   - Brush management (Aug–Feb): no tag;
   - Feeders and mineral supplements (Jan–Dec): no tag;
   - Harvest records (Nov–Jan): no tag.
   Nest box setup (Jan–Feb) and Cool-season food plots (Sep–Oct) are left out.
   [unit]
4. Given the same practices for January 2027 with 2027 progress, then Harvest
   records has "Closes this month", Nest box setup has "Opens this month", and
   Brush management, Prescribed burning and Feeders have no tag. Given a May–May
   window in May, its tag is "This month only". A window covering all 12 months
   (Jan–Dec or Feb–Jan) never gets a tag. [unit]
5. Given a practice limited to [2027], then it isn't in any 2026 month. Given no
   version (null) or a version whose practices don't apply in the year, then the
   result is empty. [unit]

Overdue practices

6. Given Water source checks (May–Sep, Not started), then
   `overduePractices(today:, ...)` doesn't include it on 2026-09-30, and on
   2026-10-01 includes it with `windowEndedOn` 2026-09-30. In progress is still
   overdue; Done is not. [unit]
7. Given windows that wrap the year end (Dec–Feb, Nov–Jan, Aug–Feb), then they
   are never overdue during the year, e.g. Dec–Feb, Not started, on 2026-03-15
   and on 2026-11-30. Part of the window is always left in December. Jan–Dec and
   Feb–Jan are never overdue either (Q17). [unit]
8. Given Warm-season food plots (Mar–May) and Spotlight counts (Aug–Oct), both
   Not started, on 2026-11-29, then the result is [food plots (ended May 31),
   spotlight (ended Oct 31)]: oldest `windowEndedOn` first, then plan order.
   [unit]
9. Given a Jan–Feb window, then on 2028-02-29 it isn't overdue, and on
   2028-03-01 it is overdue with `windowEndedOn` 2028-02-29. In 2027 it ends
   2027-02-28. [unit]
10. Given a practice limited to other years, then it is never overdue in a year
    it doesn't apply in. [unit]

This month

11. Given `scheduledThisMonth(today:, ...)`, then it returns
    `agendaForMonth(today.year, today.month, ...)` without Done items, in the
    same order. [unit]

**Notes for the developer**

- Files: `core/domain/three_of_seven.dart` (months left) and
  `core/domain/schedule.dart` (`AgendaItem`, `agendaForMonth`,
  `overduePractices`, `scheduledThisMonth`).
- `windowEndedOn` is the end of the last range of `window.periodsInYear(year)`
  (S01-2). A practice is overdue when that day is before today and the practice
  isn't Done for today's year. Any wrapping window has a December range, so it
  can't be overdue before the year ends.
- Inputs are the S01-4 models (`PlanVersionInfo`, `PlannedPracticeInfo`,
  `PracticeProgress` by key), so nothing here reads the database.

**Handoff (developer, 2026-11-30)**

- Files (pure Dart, no Flutter imports; `no_flutter_imports_test` covers
  the new file):
  - `app/lib/core/domain/three_of_seven.dart`: `monthsLeftInYear(today)`
    (13 − the month) and `monthsLeftLabel(n)` ("3 months", "2 months", "1
    month"). `onTrackWarning` now says "with <months left> left in <year>".
    When the warning shows (S01-5 AC6) is unchanged.
  - `app/lib/core/domain/schedule.dart` (new):
    - `AgendaTag` ("Opens this month", "Closes this month", "This month
      only") and `agendaTag(window, month)`. A window covering all 12
      months, or a month outside the window, gets no tag.
    - `windowEndInYear(window, year)`: the end of the last range of
      `periodsInYear`, so Dec 31 for any wrapping or year-round window.
    - `AgendaItem` (`practice`, `progress`, `status`, `progressLabel`,
      `tag`, `year`, `month`) and `agendaForMonth(year:, month:, version:,
      practices:, progress:)`.
    - `OverduePractice` (`practice`, `progress`, `status`, `progressLabel`,
      `windowEndedOn`) and `overduePractices(today:, version:, practices:,
      progress:)`.
    - `scheduledThisMonth(today:, version:, practices:, progress:)`, and
      `progressByKey(progress)` to build the `progress` map from a list.
- On-track warning (AC1): Home reads `ThreeOfSeven.onTrackAdvice`, which
  wraps `onTrackWarning`. So the counted text reaches Home with no widget
  change, still as S02-19 batch 1's caution Recommendation "Based on" the
  3-of-7 rule. `AdviceView`, `plan_dashboard.dart` and the advice and
  reference code are untouched.
- Decisions and assumptions:
  - Plan order is the order of `practices` as given
    (`PropertyPlans.practicesOf` already returns plan order). The agenda
    sorts by activity enum, then that order. Overdue sorts by
    `windowEndedOn`, then that order (not by activity).
  - A practice missing from `progress` has nothing logged: Not started,
    with "0 of 60 acres" for a 60-acre target.
  - Progress for another year (for example 2026 progress passed for
    January 2027) throws an `ArgumentError`. This guards S02-18 AC1, where
    December and January use different years' progress.
  - Items carry the version's own `PlannedPracticeInfo`, not the one the
    progress was computed from.
  - Overdue uses today's year and ignores the time of day. `windowEndedOn`
    is a date-only UTC value. A practice is overdue from the day after its
    window ends.
  - The agenda keeps Done items, with their status. `scheduledThisMonth`
    drops them. A practice is never both scheduled this month and overdue
    (tested on every day of 2026).
  - These functions don't check the version's effective dates. The caller
    picks the version with `versionForYear`, as S02-18 AC1 says.
  - Retired practices: the inputs are the year's version's practices, so
    a practice the version dropped is neither scheduled nor overdue, even
    with work logged. Tested with S02-16 AC1's v1/v2 example. S02-16's
    `retiredPractices` isn't built yet.
  - Not built: the "Window ended Sep 30" text. S02-18 builds it from
    `windowEndedOn` with the shared "Month and day" format.
- Earlier tests changed (their criteria changed):
  - `three_of_seven_test.dart`: S01-5 AC7's test is renamed "(changed by
    S02-17 AC1)". Its Oct 1 text is still "3 months left".
  - `three_of_seven_qa_test.dart` (QA's `QA S01-5 AC7`): 2027-11-15 now
    expects "2 months left" and 2026-12-31 "1 month left". The comment about
    the fixed text being accepted is replaced.
  - `end_to_end_qa_test.dart` (QA, clock Nov 28): "2 months left".
  - `advice_sources_test.dart` (S02-19 AC7's Home test, clock Nov 28): only
    the expected string, now "2 months left". S02-19 AC7 already says the
    warning uses S02-17's text. This is a one-line overlap with the S02-19
    work in progress.
  - `dashboard_test.dart` (S01-10 AC5): two new widget tests on Home, "2
    months left" on 2026-11-30 and "1 month left" on 2026-12-01. The Oct 1
    and Sep 30 tests are unchanged. QA's Oct 1 tests in both
    `dashboard_qa_test.dart` files still pass unchanged.
- Tests: 38 new.
  - 29 unit tests in `app/test/core/domain/schedule_test.dart` (AC3–AC11).
    They cover Dec–Feb, Nov–Jan and Aug–Feb on every day of 2026 and 2028,
    Jan–Dec and Feb–Jan, Feb 29, Done and In progress, a retired practice,
    no version, ended plan years and a plan with no practices.
    `agendaTag` is checked against all 144 windows in every month.
  - 7 unit tests in `three_of_seven_test.dart` (AC1, AC2). They include an
    empty plan in December and the advice keeping its kind, level and
    reference.
  - 2 widget tests in `dashboard_test.dart` (AC1 on Home).
- Mutation checks, each failing the tests:
  - dropping the whole-year check in `agendaTag`;
  - making a practice overdue on its window's last day;
  - letting a Done practice be overdue;
  - reversing the plan-order tie-break;
  - restoring the fixed "3 months";
  - ignoring `appliesInYear` in the agenda;
  - dropping the enum order.
- No new packages, no schema change and no generated code.
- Results: `flutter analyze` reports no issues, and `flutter test` passes
  (1,278 tests).
- Verify (from `app/`): `flutter test test/core/domain/schedule_test.dart
  test/core/domain/three_of_seven_test.dart
  test/core/domain/three_of_seven_qa_test.dart
  test/features/home/dashboard_test.dart`.

**QA (2026-11-30, round 6a)**

- All 11 criteria pass at commit `89c3a9d`. No defects.
- Probed with an independent oracle: all 144 windows on every day of 2026,
  2027 and 2028 for overdue (at 00:00 and 23:59:59), and in every month
  for the agenda and its tags. Jan 1 has nothing overdue; on Dec 31 exactly
  the 66 windows without December are overdue. Windows that wrap the year
  end (Dec–Feb, Nov–Jan, Aug–Feb) and year-round ones never are. An
  Aug–Feb practice Done in December 2026 is Not started in January 2027's
  agenda, and the wrong year's progress is refused.
- Time zone: the rules read the local date's own fields and Home passes
  `localToday`. The S02-17 tests pass with `TZ=America/Chicago`. QA's Home
  test at four instants just after midnight UTC (Oct 1, Nov 1, Dec 1,
  Jan 1) shows the text for the local date (in Chicago: none on Sep 30,
  then "3 months", "2 months", and "1 month left in 2026" on Dec 31).
- For the analyst (S02-18): observation 6a-5. A practice added by a
  mid-year version, whose window ended before that version took effect,
  is overdue at once. That's as specified, but it may need its own wording.
- QA tests: `app/test/core/domain/schedule_qa_test.dart` and the S02-17
  group in `app/test/features/plan/rules_advise_qa_test.dart`. Details are
  in `docs/qa/sprint-02-report.md`, "Round 6a".

---

### S02-18 Agenda screen and Home's schedule and recent-entries sections

Status: Done
Traces: SCH-3, SCH-5 (the agenda a notification opens), Home (requirements' "Activity logging and progress": this month's scheduled work, overdue practices, recent entries), LOG-1, NFR-5

As a landowner, I want to see what is in season this month and next and what I
have missed, so that I do the work while its window is open.

**Acceptance criteria**

Agenda

1. Given an injected clock of 2026-12-10, when "See all in agenda" on Home is
   tapped (or `/schedule` is opened), then a screen "Agenda" shows the sections
   "December 2026" and "January 2027" for the current property. December uses
   2026 statuses and versions; January uses 2027's (`versionForYear`). [widget]
2. Given an agenda row, then it shows:
   - the description;
   - a subtitle "<activity label> · <window label>", followed by " · <tag>"
     when there is one, e.g. "Habitat control · Dec–Mar · Opens this month";
   - the status chip;
   - the progress text when the practice has a target.
   [widget]
3. Given a row in the current month, when it is tapped, then the S01-11 log form
   opens for that practice with Date set to today, even when Home's selected
   year is a past year. Rows in the second month can't be tapped. [widget]
4. Given the first month is the current month and there are overdue practices,
   then a section "Overdue" comes first. Its rows show "Window ended <MMM d>"
   and the chip "Overdue", and tapping one opens the log form as in AC3.
   [widget]
5. Given a month with no items, then its section says "Nothing scheduled in
   January 2027." Given no plan is in effect for a month, it says "No plan in
   effect for January 2027." [widget]
6. Given `/schedule?propertyId=<B>&month=2027-01` (the monthly notification's
   route, Sprint 3's S03-3), then property B becomes the current property and the agenda
   shows January 2027 and February 2027. An invalid `month` falls back to the
   current month. An unknown or deleted property opens Home. [widget]
7. Given an entry is logged from the agenda, when the user returns to it, then
   the row's status and progress are updated. [widget]

Home

8. Given the selected year is the current year and an injected clock of
   2026-12-10, then a section "Scheduled in December" lists up to 5 items from
   `scheduledThisMonth` as agenda rows, followed by a button "See all in
   agenda". Tapping a row opens the log form as in AC3. With no items it says
   "Nothing left to do this month." [widget]
9. Given overdue practices in the current year, then a section "Overdue
   practices" lists each with the description, "Window ended Sep 30" and the
   chip "Overdue". Tapping one opens the log form. With none, the section is
   absent. [widget]
10. Given a past year is selected, then neither "Scheduled in …" nor "Overdue
    practices" is shown. [widget]
11. Given the selected year has entries, then a section "Recent entries" shows
    the year's first 5 entries in the Entries order, as Entries rows, and a
    button "See all entries" that switches to the Entries tab. Tapping a row
    opens the Entry screen (S02-14). With no entries the section is absent.
    [widget]
12. Given an active plan with data for every section, then Home shows them in
    this order:
    - the coverage banner;
    - the 3-of-7 card and on-track warning;
    - "Scheduled in <Month>";
    - "Overdue practices";
    - "Planned practices";
    - "Retired practices";
    - "Unplanned work";
    - "Outside the plan's years" (S02-19);
    - "Recent entries". [widget]
13. Given the Agenda and Home with sample data, then both pass
    `androidTapTargetGuideline` and `textContrastGuideline` in both themes.
    [widget]

**Notes for the developer**

- Files: `features/schedule/agenda_screen.dart` and the new Home sections in
  `features/home/`. The route `/schedule` is outside the shell and takes
  optional `propertyId` and `month` (`YYYY-MM`) query parameters.
- Opening the log form from the agenda or Home passes "date = today" (for
  example `/log/new?practiceKey=…&date=today`), overriding S01-11 AC4's
  selected-year default (Q13).
- Recent entries reuse the `watchForYear` stream that Home already listens to.
  Take the first 5 rather than running a second query (NFR-3).
- Home's "See all in agenda" is the only way in from the UI. Add no fourth tab,
  so S01-1 AC4's three tabs stay.

**Handoff (developer, 2026-11-30)**

- New files:
  - `app/lib/core/domain/agenda.dart` (pure Dart): `CalendarMonth`,
    `monthOf`, `monthAfter`, `parseAgendaMonth` ("2027-01"; anything not
    `YYYY-MM` with month 01–12 is null) and `agendaMonthParam`;
    `AgendaMonth` and `agendaMonthOf(dashboard, month)`;
    `scheduledThisMonthOf` and `overduePracticesOf` (S02-17's rules fed
    from a `YearDashboard`, refusing another year's dashboard); the texts
    `agendaSubtitle`, `windowEndedLabel`, `scheduledInTitle`,
    `nothingScheduledMessage`, `noPlanInEffectForMonthMessage`; and
    `maxScheduledOnHome` and `maxRecentEntries` (5).
  - `app/lib/features/schedule/agenda_screen.dart`: the Agenda.
  - `app/lib/features/schedule/schedule_providers.dart`:
    `agendaMonthProvider` and `overduePracticesProvider`, both on
    `yearDashboardProvider`, so each month uses its own year's version
    and statuses.
  - `app/lib/features/schedule/schedule_widgets.dart`: `AgendaRow`,
    `OverdueRow`, the section title and card, `logPracticeToday`, and the
    fixed texts as named constants.
  - `app/lib/features/home/schedule_sections.dart`: Home's "Scheduled in
    <Month>", "Overdue practices" and "Recent entries".
- Shared files changed (small; for the merge with S02-13 and S02-14):
  - `app/lib/app.dart`: the `/schedule` route (outside the shell) with a
    redirect to Home for an unknown or deleted `propertyId`, through a new
    optional `propertyExists` guard on `buildRouter` (set in
    `routerProvider`, like `canImport`); `/log/new` reads `date=today`.
  - `app/lib/app_routes.dart`: `schedule`, `agenda(propertyId, month)`
    (S03-3's route), `entry(id)` (`/log/<id>`, S02-14's route; S02-14 may
    add the same helper) and `logPractice(key, dateToday:)`.
  - `app/lib/features/log/entry_form_screen.dart`: `dateToday`. With it
    the form uses today's year instead of Home's shown year, so the
    practice is looked up in today's plan and the date is today (AC3).
  - `app/lib/features/log/entries_screen.dart`: `_EntryTile` is now the
    public `EntryTile` with an optional `onTap` (an `InkWell`). Entries
    rows still pass none; S02-14 makes them tappable.
  - `app/lib/features/home/plan_dashboard.dart`: the three sections, in
    AC12's order, with a comment where S02-16's "Retired practices" goes.
  - `app/lib/core/domain/formatting.dart`: `formatMonthDay` ("Sep 30"),
    `formatMonthYear` ("December 2026") and `formatMonthName`
    ("December"), with the shared formats.
- How it works:
  - "Today" is `localToday(clockProvider)`, as Home already reads it (D2).
    It isn't refreshed at midnight while a screen stays open; S03-24's
    `todayProvider` covers that.
  - Recent entries take the first 5 of `entryRowsProvider`, which watches
    the same `entriesForYearProvider` stream as the dashboard (NFR-3).
  - The Agenda's rows open the log form only when their month is the
    current month. The "Overdue" section shows only then (AC4).
  - Opening `/schedule?propertyId=<B>` makes B current, by writing
    `lastPropertyId` as the property switcher does. A property deleted
    while its Agenda is open also leads to Home.
  - Saving from the Agenda or Home shows "Entry saved", as "Log work"
    does.
- Assumptions and deferrals:
  - AC11: tapping a recent entry pushes `/log/<id>`. S02-14 isn't built
    in this tree, so the route shows "Page not found" until it merges. The
    test checks the route, not the Entry screen.
  - AC12: "Retired practices" (S02-16) isn't built yet, so the order test
    skips it and says where it goes.
  - "See all in agenda" shows even when nothing is left this month, since
    it is the only way into the Agenda (and the next month).
  - Overdue rows show the description, "Window ended …" and the chip, as
    AC9 lists, with no progress text.
  - Home imports `features/schedule/` for the shared rows. S03-24 (F10)
    moves shared widgets to `core/`.
- For the analyst (QA observation 6a-5): the criteria don't cover a
  practice added by a mid-year version whose window ended before that
  version took effect. I added no rule. Such a practice shows under
  "Overdue" and "Overdue practices" from the day the version takes effect,
  as S02-17 specifies (`overduePractices` doesn't read effective dates).
  QA suggested two options: its own wording (say "Window ended before
  this plan version"), or leaving it out.
- Earlier test changed: `advice_sources_qa_test.dart` (QA S02-19 AC2 AC5
  AC7, two cases) expected no `TextButton` on Home, meaning no advice link.
  Home now has "See all in agenda", so the test expects exactly one text
  button and that it is "See all in agenda". It is as strict about advice
  links as before.
- Tests: 46 new, named `S02-18 ACn: …`.
  - 12 unit tests in `app/test/core/domain/agenda_test.dart`.
  - 21 widget tests in `app/test/features/schedule/agenda_screen_test.dart`
    (AC1–AC7, AC13 in both themes).
  - 13 widget tests in `app/test/features/home/schedule_sections_test.dart`
    (AC8–AC13, AC13 in both themes).
  - Shared setup: `app/test/support/schedule_helpers.dart`.
  - Mutation check: without `date=today`, the AC3 test fails.
- No new packages, no schema change and no generated code.
- Results: `flutter analyze` reports no issues. `flutter test` passes in
  UTC (1,543 passed, 2 skipped) and with `TZ=America/Chicago` (1,545
  passed).
- Verify (from `app/`): `flutter test test/core/domain/agenda_test.dart
  test/features/schedule test/features/home/schedule_sections_test.dart`.

**QA (2026-11-30, round 8b)**

- **Done** at commit `2db9c35`. AC1 to AC13 pass. No defects.
- **AC11 with S02-14's screen:** a recent entry on Home opens the real
  Entry screen; deleting it returns to Home with "Entry deleted" and
  "Undo", the row and its progress go, and Undo brings both back. A past
  year's recent entry opens too.
- **`advice_sources_qa_test.dart`:** the two changed cases still fail on
  any advice link (exactly one `TextButton`, "See all in agenda"). Accepted.
- **Observation 6a-5:** a practice added by a mid-year version, with a
  window that ended before it, is overdue from the version's first day, on
  Home and in the Agenda. That is S02-17's rule; still the analyst's call
  (observation 91).
- **Probes:** the month parameter (invalid, past, "0001-01", "9999-12",
  December 2027 to January 2028); the property deleted under the Agenda,
  with and without `propertyId`; the current year against another year on
  Home; Dec–Feb, Nov–Jan and Aug–Feb windows in January; Central time at
  03:00 UTC on Jan 1 and Oct 1; 2x text at 320 dp in Roboto, both themes
  (the test font's overflows are artifacts, observation 92).
- QA tests: `app/test/features/schedule/agenda_qa_test.dart` (18).
  Observations 91, 92 and 94. Details in `docs/qa/sprint-02-report.md`
  ("Round 8b").

---

### S02-23 Fixes before v0.2.0

Status: Done (QA round 10; D02-50 and D02-60 Fixed)
Traces: D02-50 (S02-13 AC7, AC9; as D01-5), D02-60 (S02-14; PLN-9, D7),
observation 87 (S02-13 AC8), observation 85 (PLN-12, S02-19 AC11),
observations 6a-6 and 90 and S02-16's open point (S02-14 AC7, S02-19 AC17,
S02-16 AC8; "Mid-year changes", PLN-11, NFR-15), observations 6a-5 and 91 and
S02-18's open point (S02-17 AC6, S02-18 AC4 and AC9; SCH-3), observation 95
(S02-20 AC5)

Added by the analyst's triage of 2026-11-30 (see "Triage before v0.2.0" after
section 3). It gathers the small fixes that ship in v0.2.0. Each criterion
names the defect or observation it closes.

This changes, for the cases named: S02-13 AC1 (the Plan screen also shows the
missing-practices advice), S02-13 AC8 (the dialog doesn't close on a tap
outside it), S02-14 AC7 and S02-19 AC17 (the advice for a retired practice's
entry), and S02-18 AC4 and AC9 (the overdue row's text for a practice added
after its window). Update the affected tests in this story.

**Build order.** Two batches, one commit each:

- Batch 1, AC1 to AC6 and AC11, can start now. It doesn't touch S02-15's or
  S02-16's code.
- Batch 2, AC7 to AC10 and AC12, starts once QA round 9 (S02-15, S02-16)
  is merged, because AC7 and AC8 use S02-16's `retiredIn`, and AC12
  changes S02-16's `retiredPractices`.

Sizes: AC1–AC2 S (about 1 hour), AC3–AC4 XS (30 minutes), AC5 XS (15
minutes), AC6 S (1 hour), AC7–AC8 S (1 to 1.5 hours), AC9–AC10 S (1 to 1.5
hours), AC11 XS (10 minutes), AC12 XS (20 minutes).

**Acceptance criteria**

"Plan updated" and "Plan saved as version 2" (D02-50)

1. Given a plan with no work logged, when "Edit plan", a change and "Save
   changes" show "Plan updated" on the Plan screen, and "Edit plan" is tapped
   again within 4 seconds, then the wizard's "Next" can be tapped at once at
   360 x 640 dp and at 320 x 568 dp: the snackbar isn't over the wizard's
   bottom bar. QA's skipped `QA S02-13 D02-50: …` test in
   `app/test/features/plan/plan_edit_qa_test.dart` is un-skipped and passes.
   [widget]
2. Given a plan with work logged, when "Save version" shows "Plan saved as
   version 2", then AC1 holds for it too. Given the edit wizard opened on its
   own at `/properties/<id>/plan/edit`, when "Save changes" is tapped, then
   the Plan screen it lands on shows "Plan updated". S02-13 AC7's and AC9's
   tests pass with their assertions unchanged. [widget]

Undo after a new plan version (D02-60)

3. Given a 2026 plan (v1) with Brush management entries dated Mar 1 and Aug
   15, when the Aug 15 entry is deleted, the plan is saved as version 2 from
   Jul 1, and the delete is undone (`LogEntryRepository.restore`), then the
   restored entry's `plan_version_id` is v2, the version in effect on its
   date (PLN-9, D7). Its `updatedAt` and `updatedBy` are the Undo's stamp, as
   before, and `changes` gains only the `deleted_at` row, with no row for
   `plan_version_id` (S02-12 AC17). The Entry screen shows "Version 2". QA's
   skipped `QA S02-14 D02-60 Undo (D7): …` test in
   `app/test/features/log/entry_screen_qa_test.dart` is un-skipped and
   passes. [unit, widget]
4. Given a restore where the version in effect on the entry's date is the one
   it already has, or where no version is in effect (a date before any plan),
   then the row is written exactly as before this story: the same version, or
   null. S02-14's and QA's Undo tests pass unchanged. [unit]

The new-version dialog (observation 87)

5. Given the "Save as version 2" dialog with a date picked and a note typed,
   when the area outside the dialog is tapped, then the dialog stays open with
   the date and note as they were. "Cancel" still closes it and saves nothing.
   Given work logged, when "Save changes" is tapped twice quickly, then one
   dialog opens and stays open. [widget]

The Plan screen's coverage (observation 85)

6. Given a saved plan with 4 ticked activities, where Supplemental water has
   no practice, then the Plan screen shows no coverage banner (it counts the
   ticked activities, as Review does, S01-9 AC14) and, above the activity
   cards, a caution Recommendation: "Supplemental water has no practice yet,
   so it can't count toward 3-of-7. Edit the plan to add one, or untick it."
   with "Based on: <title of three_of_seven_rule>". With two or more:
   "Supplemental water and Census counts have no practices yet, so they can't
   count toward 3-of-7. Edit the plan to add practices, or untick them."
   (activities joined as in S02-19 AC11). With every ticked activity having a
   practice, it is absent. The screen with the advice passes
   `androidTapTargetGuideline` and `textContrastGuideline` in both themes.
   [unit for the texts, widget for the screen]

A retired practice's entry moved within its year (observations 6a-6 and 90, S02-16's open point)

7. Given v1 (2026-01-01 to 2026-06-30) with Brush management, v2 from
   2026-07-01 without it, today 2026-11-30, and a Brush management entry dated
   2026-03-01 (shown "Retired", S02-16 AC8), when "Edit entry" moves its date
   to 2026-08-01, then the advice under the date is a caution Recommendation:
   "Brush management was dropped from your plan on Jul 1, 2026, so this entry
   won't count toward 2026's targets or 3-of-7. It's kept with the practice
   and marked "Retired". If the work is part of your plan, update the plan."
   with "Based on: <title of comptroller_96_354>", in place of S02-19 AC17's
   text. Save works, and the Entry screen shows "Retired" and "Version 2".
   Moving the entry to 2026-04-01 instead shows no advice, since v1 has the
   practice (S02-14 AC7). [widget]
8. Given `editedEntryPlanYearAdvice` with a changed start date whose version in
   effect doesn't have the practice for that year (S02-14 AC7), then:
   - when the practice is retired in the new date's year
     (`retiredIn(year, today)`, S02-16), it returns AC7's text, with the
     retired practice's `droppedOn` in the shared date format;
   - otherwise it returns S02-19 AC17's text, as before. Example: v2 from
     2027-01-01 drops Brush management, which retires nothing (S02-16 AC2),
     and an entry moved from 2026-12-15 to 2027-01-15 gets "Brush management
     isn't in your plan for 2027, …";
   - with the start date unchanged it returns null, as before.
   Each result never blocks Save. [unit]

A practice added after its window ended (observations 6a-5 and 91, S02-18's open point)

9. Given v1 from 2026-01-01 without Warm-season food plots, and v2 from
   2026-07-01 that adds it with an Apr–May window, Not started, then on
   2026-07-02 Home's "Overdue practices" and the Agenda's "Overdue" both list
   it with "Window ended May 31, before it was added to your plan" and the
   chip "Overdue". Tapping it still opens the log form with today's date. A
   practice that v1 already had with an Apr–May window, Not started, reads
   "Window ended May 31", as before. [widget]
10. Given an overdue practice (S02-17 AC6), then it is "added after its
    window" when no saved version in effect on its `windowEndedOn` has a
    practice with its key that applies in that year. Only the label changes:
    it is still overdue, keeps its place in the order (S02-17 AC8), and S03-3's
    "Overdue:" line, which lists names only, is unchanged. With v2 from
    2026-07-01, the cases are:
    - a practice carried over from v1 with a Mar–May window: not added after
      its window;
    - one v2 adds with an Apr–Jun window, overdue from Jul 1: added after it
      (its window ended Jun 30, v1's last day);
    - one v2 adds with a Jun–Aug window, overdue from Sep 1: not added after
      it. [unit]

The release signing guide (observation 95)

11. Given `docs/release-signing.md`, then where it says what to do when typing
    `keytool` fails, it also gives macOS's answer from Apple's
    `/usr/bin/keytool` stub, "Unable to locate a Java Runtime", and points to
    the full path, as for "not recognized" and "command not found". QA's `QA
    D02-40: …` test still passes. [manual: read the guide]

A version that was never in effect (observation 101; added 2026-11-30 after
QA round 9, batch 2, built with AC7–AC10)

12. Given saved versions where one ends before it begins (two versions with
    the same effective date, as a sync merge could leave them: `planTimeline`
    ends the first the day before it starts, S02-12 AC7), then
    `retiredPractices` treats that version as never in effect. QA's case: v1
    from 2026-01-01 to 2026-06-30 with K1; v2 from 2026-07-01 with
    `effective_to` 2026-06-30, with K1 and K5; v3 from 2026-07-01 with K1;
    today 2026-11-30. Then 2026 has no retired practice: K5 is not retired.
    The same result for any order of the versions given. The app can't make
    such a tie (S02-12 AC9), so the test builds the versions by hand. Any
    other reader of "was this version in effect in the year" that S02-23
    touches uses the same check. [unit]

**Notes for the developer**

- AC1, AC2: do what D01-5 did for Home. Give the Plan screen its own
  `ScaffoldMessenger`, and have Review's `_saveEdit` post the message to a
  notice provider the Plan screen shows once, after the frame, instead of the
  root messenger (`homeNoticeProvider` in `features/home/home_notice.dart` is
  the model; generalising it or adding a `planNoticeProvider` are both fine).
  Review's own error snackbars stay where they are. Files: `review_step.dart`,
  `plan_screen.dart`, the notice provider.
- AC3, AC4: in `LogEntryRepository.restore`, inside its transaction, work out
  the version with `_versionIdOn(row.propertyId, row.startDate)` and write it
  in the same update as `deleted_at`. `plan_version_id` is derived (D7), so
  it gets no `changes` row. `reassignEntryVersions` stays as it is (it skips
  deleted entries, S02-12 AC8).
- AC5: `barrierDismissible: false` in `showNewVersionDialog`
  (`features/plan/new_version_dialog.dart`). The system Back button still
  closes it, as "Cancel" does.
- AC6: reuse the activities-without-practices check behind
  `missingPracticesAdvice` (`core/domain/plan_input.dart`) with the Plan
  screen's two texts, as named constants or a function beside it. The
  wizard's texts don't change. Files: `plan_screen.dart`,
  `plan_input.dart` or `plan_labels.dart`.
- AC7, AC8: `editedEntryPlanYearAdvice` (`core/domain/entry_validation.dart`)
  needs `today` and the year's retired practices (`PropertyPlans.retiredIn`).
  "Log work" (`entryPlanYearAdvice`) doesn't change: it can't pick a retired
  practice, since the picker offers only the year's practices. The date in
  the text is S01's shared date format ("Jul 1, 2026"), the same day as
  S02-16 AC7's "Dropped Jul 1, 2026".
- AC9, AC10: S02-17's `overduePractices` can stay as it is. Work out the flag
  where the property's saved versions are at hand (`overduePracticesOf` in
  `core/domain/agenda.dart`, with `versionInEffectOn`), and choose the label
  in `windowEndedLabel`. `OverdueRow` shows it. The text is a named constant.
- AC11: a sentence in `docs/release-signing.md`; no code.
- Nothing here changes the schema, adds a package or touches the network.
- D02-50 and D02-60 close when QA re-checks this story.

**Handoff, batch 1 (developer, 2026-11-30)**

Built AC1 to AC6 and AC11. AC7 to AC10 wait for S02-16 (batch 2).

- AC1, AC2 (D02-50): the notice provider is generalised.
  `app/lib/features/home/home_notice.dart` is replaced by
  `app/lib/features/notices/screen_notice.dart`, which holds
  `ScreenNotice` (was `HomeNotice`, same `post` and `take`), both
  `homeNoticeProvider` and the new `planNoticeProvider`, and the
  `ScreenNoticeHost` mixin. The mixin holds the listen-and-show-after-frame
  code Home had, so Home and the Plan screen share it. `home_screen.dart`
  uses the mixin and behaves as before. `plan_screen.dart`: `PlanScreen`
  is now a `ConsumerStatefulWidget` with its own `ScaffoldMessenger`.
  `review_step.dart`: `_saveEdit` leaves to the Plan screen and posts
  "Plan updated" or "Plan saved as version n" to `planNoticeProvider`. The
  snackbar then stays in the Plan screen's Scaffold, under the wizard.
  Review's error snackbars still use the nearest messenger. The plan
  files sheet's snackbars on the Plan screen now show in its own
  messenger too.
- AC3, AC4 (D02-60): `LogEntryRepository.restore`
  (`app/lib/core/data/repositories/log_entry_repository.dart`) works out
  `_versionIdOn(row.propertyId, row.startDate)` inside its transaction
  and writes it in the same update as `deleted_at` and the stamp. It gets
  no `changes` row and no stamp of its own. When the version is the same,
  or null (dated before any plan), the row is written as before.
- AC5 (observation 87): `barrierDismissible: false` in
  `showNewVersionDialog` (`app/lib/features/plan/new_version_dialog.dart`).
  "Cancel" and the system Back button still close it. A second quick tap
  on "Save changes" was already ignored while the first is in progress
  (`_saving`). Once the dialog is up, a tap there lands on the barrier,
  which now does nothing.
- AC6 (observation 85): `planScreenMissingPracticesAdvice` sits beside
  `missingPracticesAdvice` in `app/lib/core/domain/plan_input.dart`. Both
  share one private builder, and the wizard's texts are unchanged. The
  Plan screen shows the advice (key `missing-practices`, banner placement)
  after the version lines, where the coverage banner goes, and above the
  summary and activity cards. The coverage count is unchanged. The advice
  waits until the practices have loaded, so it doesn't flash.
- AC11 (observation 95): `docs/release-signing.md` now also names macOS's
  "Unable to locate a Java Runtime" from Apple's `/usr/bin/keytool` stub,
  in the same sentence as "not recognized" and "command not found", and
  points to the full paths below it. Manual check: read "What you need".
  QA's `QA D02-40: …` test passes.
- Tests (each fails before its fix; checked by reverting the fix):
  - Un-skipped `QA S02-13 D02-50: …` in
    `app/test/features/plan/plan_edit_qa_test.dart` and `QA S02-14 D02-60
    Undo (D7): …` in `app/test/features/log/entry_screen_qa_test.dart`.
    Neither test was changed otherwise.
  - New `app/test/features/plan/plan_fixes_test.dart`: AC1 and AC2 at
    360 x 640 and 320 x 568 dp (with Roboto, as QA's 320 dp tests use).
    "Next" is hit-testable and takes the tap, and the snackbar is inside
    `PlanScreen`. Also AC2's wizard opened on its own route, and AC5's
    tap outside, Back, Cancel and double tap.
  - New `app/test/features/plan/plan_screen_advice_test.dart`: AC6 with one
    and two missing (no coverage banner, the text, "Recommendation", the
    caution icon, "Based on: <3-of-7 rule title>", placed above the
    activity cards), none missing, and the tap-target and contrast
    guidelines in light and dark. It is a separate file because Roboto
    loaded in one isolate makes `textContrastGuideline` misread the 12 sp
    "Based on" link: the thin strokes blend into the background. That is a
    checker artefact. With the test font the colours read exactly and
    pass.
  - `app/test/core/data/entry_restore_test.dart`: AC3 (v2, the Undo's
    stamp, only the two `deleted_at` rows) and AC4 (same version, and no
    version for a 2025 date).
  - New `app/test/features/log/entry_restore_version_test.dart`: AC3's
    Entry screen shows "Version 2".
  - `app/test/core/domain/plan_input_test.dart`: AC6's texts for 0, 1, 2
    and 3 activities, and that the wizard's text is unchanged.
- S02-13 AC7's and AC9's tests, D01-5's Home tests, and S02-14's and QA's
  Undo tests pass unchanged.
- `flutter analyze`: no issues. `flutter test`: 1,767 passed and 2
  skipped in UTC (the two Central-time checks), and 1,769 passed with
  `TZ=America/Chicago`.
- No schema change, no new package, no network.


**Handoff, batch 2 (developer, 2026-11-30)**

Built AC7 to AC10 and AC12 on `2916c21`. All of S02-23 is now ready for
QA.

- AC7, AC8 (observations 6a-6, 90 and 100):
  - `app/lib/core/domain/entry_validation.dart`: new `retiredEntryAdvice`,
    which gives AC7's text with `formatDate(droppedOn)`, as a caution
    Recommendation based on `comptroller_96_354`.
    `editedEntryPlanYearAdvice` now needs `today`. When the start date
    changed and the version in effect then doesn't have the practice for
    that year, it looks the key up in `plans.retiredIn(year, today)`. A
    retired key gets AC7's text with that entry's `droppedOn`; otherwise
    it gets S02-19 AC17's text, as before. The description is the one the
    form passes, as for AC17. With the start date unchanged it is still
    null. It never blocks Save.
  - `app/lib/features/log/entry_form_screen.dart` passes `_today()`.
  - "Log work" (`entryPlanYearAdvice`) is unchanged.
- AC9, AC10 (observations 6a-5 and 91):
  - `app/lib/core/domain/schedule.dart`: `OverduePractice` gains
    `addedAfterWindow` (default false) and `addedAfterItsWindow()`.
    `overduePractices` is unchanged.
  - `app/lib/core/domain/agenda.dart`: `overduePracticesOf` takes a
    required `plans: PropertyPlans` and marks each item with the new
    `isAddedAfterWindow`. That is true when no saved version in effect on
    `windowEndedOn` (`isInEffectOn`) has a practice with the key that
    applies in that year. The order, statuses and dates are
    `overduePractices`'s. `windowEndedLabel` appends ", " and the new
    constant `addedAfterWindowText` ("before it was added to your plan").
  - Callers: Home's `plan_dashboard.dart` now also watches
    `propertyPlansProvider`, the provider the dashboard is built from, and
    loads and errors with it. `overduePracticesProvider`
    (`schedule_providers.dart`) does the same. `OverdueRow` is unchanged,
    since it already shows `windowEndedLabel`.
  - S03-3's "Overdue:" line isn't built yet. It lists names only, so the
    label doesn't reach it.
- AC12 (observation 101):
  - `app/lib/core/domain/plan_rules.dart`: new
    `PlanVersionInfo.isEverInEffect`, which is false for a draft, a
    version with no effective date, or one whose `effective_to` is before
    its `effective_from`. `isInEffectOn` uses it (its results don't
    change).
  - `app/lib/core/domain/retired_practices.dart`: `retiredPractices`
    keeps only versions with `isEverInEffect`, so a never-in-effect
    version retires nothing and its practices are never retired.
  - AC10's check reads `isInEffectOn`, so it uses the same rule.
- Tests (each new one failed before its fix; checked by reverting `lib/`):
  - `app/test/core/domain/retired_practices_test.dart`: AC12, QA's case
    in all six orders of the versions, and `isEverInEffect`.
  - `app/test/core/domain/entry_detail_test.dart`: AC8. The helper passes
    `today`.
  - `app/test/core/domain/agenda_test.dart`: AC9's labels, AC10's three
    cases on Sep 2 with the order, statuses and dates the same as
    `overduePractices`, the Apr–Jun case on Jul 1, a version whose
    practice doesn't apply that year, and AC12's tie. The two S02-18
    calls pass `plans:`, and their expected values are unchanged.
  - New `app/test/features/log/retired_entry_advice_test.dart`: AC7 to
    Aug 1, checking the text, "Recommendation", the caution icon, "Based
    on: <96-354 title>", then Save, "Retired" and "Version 2". It also
    covers the move to Apr 1, with no advice and Version 1.
  - New `app/test/features/schedule/added_after_window_test.dart`: AC9 on
    Home and on the Agenda, including the tap that opens "Log work" with
    Jul 2, 2026.
- Existing tests changed, as the story says, each with a comment citing
  S02-23:
  - QA's `QA S02-16 AC8, S02-14 AC7: …`
    (`app/test/features/home/retired_practices_qa_test.dart`) now expects
    AC7's exact text and no "Outside plan years" in the advice. Its name
    says "S02-23 AC7's advice ("Retired")".
  - QA's `QA S02-18 AC4 AC9 (observation 6a-5): …`
    (`app/test/features/schedule/agenda_qa_test.dart`) now expects "Window
    ended May 31, before it was added to your plan".
  - S02-14's `moving a planned entry to a date whose version doesn't have
    the practice …` (`app/test/features/log/entry_screen_test.dart`) now
    expects AC7's text.
  - The S02-14 AC7 unit test in `entry_detail_test.dart` now expects AC7's
    text. Brush is retired in 2026 there, with today Nov 28.
  - The year-boundary widget test in `entry_screen_test.dart` now also
    checks that AC17's "isn't in your plan for 2027" text stays (AC8's
    example).
- `flutter analyze`: no issues. `flutter test`: 1,800 passed and 2
  skipped in UTC (the Central-time checks), and 1,802 passed with
  `TZ=America/Chicago`.
- No schema change, no new package, no network.

**QA (2026-11-30, round 10)**

- **Done** at commit `d040398`. AC1 to AC12 pass. **D02-50 and D02-60 are
  Fixed.** No new defect.
- **D02-50:** both notices, then "Edit plan" again at once, at 360 x 640
  and 320 x 568 dp with Roboto; two saves inside 4 seconds; Back to Home.
  Home's notices (D01-5) still show in Home's own Scaffold, and the Plan
  screen's don't reach it.
- **D02-60:** Undo after a new version moved the date (v2), after one
  taking effect later (v1 kept), after one dropping the practice (v2),
  after an in-place edit left the date with no version (null), and before
  any plan (null); no `changes` row for the version.
- **Probed:** the new-version dialog's barrier at every corner and side;
  the Plan screen's advice over 60 loading frames (never shown before the
  practices load), with 3 ticked activities (banner and advice) and with
  none covered; a retired practice's entry moved onto the drop date, back,
  into 2025 and 2027 (unit and widget), with a drop on Dec 31, and a
  practice brought back later in the year; versions on each side of a
  window's end, a window moved by v2, a practice limited to other years,
  windows wrapping the year end on Home and the Agenda, and 320 dp with
  Roboto and 2x text; ties with either version never in effect, in every
  order. All also pass with `TZ=America/Chicago`.
- **Contrast (AC6):** the "Based on" link is `onTertiaryContainer` on
  `tertiaryContainer`: `#1F4D52` on `#BCEBF0` in light and the reverse in
  dark, 7.26:1 by the WCAG formula. The guideline's failure with Roboto
  reads anti-aliased edge pixels as the text colour: a measuring
  artefact, not a defect.
- **Changed tests:** each one the batch 2 handoff lists checks the new
  text exactly, or more strictly; none is weakened.
- Observations 110 to 113 (a practice brought back in the same year gets
  AC17's text though its entry counts; a window moved into the past reads
  "Window ended" alone; the contrast guideline with Roboto; a wording note
  in the signing guide) are for the analyst and the owner and don't block
  v0.2.0.
- QA tests (47): `app/test/core/domain/fixes_before_release_qa_test.dart`
  (17), `app/test/core/data/entry_restore_qa_test.dart` (4),
  `app/test/features/plan/plan_fixes_qa_test.dart` (8),
  `app/test/features/plan/advice_contrast_qa_test.dart` (9),
  `app/test/features/log/retired_entry_advice_qa_test.dart` (4),
  `app/test/features/schedule/added_after_window_qa_test.dart` (5).
  Details in `docs/qa/sprint-02-report.md` ("Round 10: S02-23").
---

## 3. Out of scope for Sprint 2

| Item | Requirement IDs | When |
| --- | --- | --- |
| Annual report fields and the Property details screen; window, report and chore reminders, the reminder settings and the monthly plan notification (moved to Sprint 3 as S03-1 to S03-5; their schema stays in S02-5) | CAD-2, SCH-4 to SCH-8 | Sprint 3 (owner, 2026-11-29, Q46) |
| Google sign-in, Drive sync, sync status, backup export and restore | USR-3 (sign-in part), SYN-2 to SYN-6, SYN-10, SYN-11 | Later sprint; the app stays local-only. **Changed on 2026-11-30:** export and restore of a backup come in Sprint 3 (S03-26, O3), and the Drive sharing spike runs during Sprint 3 (S03-27, O6) |
| The write path, table registry, device id, one file store, moving shared state to `core/` and done marks with derived ids (foundations review) | F1 to F3, F7, F10, F13 | Sprint 3's foundation batch, S03-21 to S03-25, before its schema story S03-7 |
| Members, roles, invitations, sharing; Owner and Editor checks on edits; assigning a practice's reminders to a member | USR-4, USR-5, USR-7, LOG-9 (role part), SCH-9 | Next |
| The satellite map, map features and the property boundary; GPS on entries | MAP-*, LOG-1 (GPS), LOG-2 (location), PLN-1 (boundary) | Map and boundary: Sprint 3 (S03-6 to S03-13). GPS on entries: later |
| Photos, receipts and other documents on a property or entry; taking photos of plan pages inside the app (pick them from the gallery or files meanwhile) | PHO-*, LOG-2 (photos) | Later |
| Census survey forms, species list, harvest records | CEN-* | Later |
| Reports, PDF and CSV export | RPT-* | Later |
| Keyword suggestions (they will need on-device text recognition for page photos and scans, and text extraction for the new document types), fillable-PDF reading, AI import | IMP-5, IMP-6, IMP-8, IMP-9 | Next / Later |
| Viewing plan documents or page photos inside the app, and page thumbnails; they open in another app | PLN-3 (in-app part), IMP-1 ("beside the wizard") | Later |
| Version history with what changed between versions | PLN-10 | Next |
| Re-importing a revised plan with a summary of what changed (S02-13 lets a saved plan's files be replaced, added, reordered or removed) | IMP-7 | Next |
| Viewing the recorded change history of an entry (it is recorded in S02-5) | LOG-9 (display of "what") | Not scheduled (Q28) |
| Restoring deleted entries; search and filters | LOG-10, LOG-11 | Next |
| Refreshing the county and ecoregion data from GitHub; AI district lookup; answers pooled per county | CAD-4, CAD-5, CAD-6 | Next / Later |
| Suggesting a county's ecoregions when the county is picked. The dropdown lists every ecoregion meanwhile | CAD-3 (suggestion part) | When a text county-to-ecoregion list is found, e.g. once TPWD's site is back (Q81) |
| A minimum acreage per county (each appraisal district's own figure). The app shows the ecoregion's range instead | CAD-3 (minimum part), CAD-5, CAD-6 | Not scheduled (Q83) |
| Correcting an appraisal district's details by hand | CAD-1 | Only if the owner asks (Q38) |
| Checking logged work against TPWD's intensity standards for the ecoregion | LOG-13 | Later |
| Adding practices to the catalog, guidance text, ecoregion-specific defaults | Domain background | Later (S02-3 lists candidates) |
| Deleting a property; replacing a plan with a new import | Owner role | Later |
| Screen-reader labels and 200% text checks | NFR-10 | Next |

The reminder extensions (one-tap logging from a chore reminder, background
rescheduling, Google Calendar and iOS notification setup) moved with the
reminder stories to Sprint 3's out-of-scope list.

## Triage before v0.2.0 (2026-11-30)

By the analyst, from `docs/qa/sprint-02-report.md` (rounds 1 to 8b) and the
handoff notes in this file, while QA round 9 (S02-15, S02-16) ran. Round 9's
observations 100 to 103 were added the same day, after round 9 was merged
(S02-15 and S02-16 Done, no defects). Each open defect, observation and
handoff question gets one decision:

- **(a)** fix in Sprint 2, before v0.2.0: small and user-visible, or dearer to
  fix later, or against a decision in `docs/design/decisions.md`. All of them
  are in **S02-23** (end of section 2), so Sprint 2 now has 23 stories.
- **(b)** backlog: the Sprint 3 story that changes, or a later release.
- **(c)** no change, with the reason.

Where the report lists one point twice (an observation and a handoff
question), it is one row. Totals: 8 (a), 9 (b), 16 (c). New owner questions:
Q105 to Q107 (section 4).

| Item | Decision | Reason | Where it goes |
| --- | --- | --- | --- |
| D02-50 (S02-13): "Plan updated" covers the edit wizard's Next for 4 seconds | (a) | User-visible and small, and the fix is known: D01-5 moved "Plan saved as version 1" into Home's own `ScaffoldMessenger` through `homeNoticeProvider`. The Plan screen needs the same. | S02-23 AC1, AC2 |
| D02-60 (S02-14): `restore` keeps an entry's old `plan_version_id` after a new version moved the dates | (a) | Against D7 (a derived value is worked out again after anything that affects it) and PLN-9. Not reachable in Undo's 4 seconds today, but a wrong value written now stays in the data for LOG-10 and sync, and S02-12 AC4's "work logged" and S02-16 read it. A few lines in `restore`. | S02-23 AC3, AC4 |
| 6a-1 (S02-19): `StepError` has no caller and a stale comment | (b) | Not user-visible. | S03-24 notes: delete it, in its own commit after the moves |
| 6a-2 (S02-19, S02-12): `checkDraftComplete` and `checkPlanYears` do the same check | (b) | They agree today (QA's test). D11 wants one validation function that every writer calls, which is S03-21 AC4's work. | S03-21 notes |
| 6a-3 (S02-19): thin AC19 unit tests | (c) | The criterion is met by S02-7 AC1's boundary test and the screen tests, as QA found. S03-21 AC4 tests each "Blocks" row again, below the forms. | — |
| 6a-4: widget tests assume a zone within 12 hours of UTC | (c) | The fixtures, not the app. UTC and Central time (CI's two runs, the owner's zone) pass, and QA's new tests pass in Auckland too. | — |
| 6a-5, 91 and S02-18's open point: a practice added by a mid-year version is overdue at once if its window ended before the version took effect | (a): word it | Decided: keep it listed with its own wording. It is one of the year's targets (the version in effect at year end sets them) and isn't done, and work logged now still counts, so hiding it would hide an unmet target. "Window ended May 31" alone reads as if the user missed it. v0.2.0 is the first release that can make mid-year versions, so the owner meets this case at once. One rule and one label. | S02-23 AC9, AC10 |
| 6a-6, 90, S02-16's open point and round 9's 100: "Edit entry"'s advice for a retired practice's entry moved within its year | (a) | S02-16 settled Home's grouping, the Entries chip and the Entry screen ("Retired"). The form's advice still says the entry will be marked "Outside plan years" while the screens show "Retired": wrong text, small to fix. Decided: when the practice is retired in the new date's year, the advice says it was dropped on its date and is marked "Retired" (text in S02-23 AC7). It keeps S02-19 AC17's kind, level and source, since the work is dated after the plan dropped the practice. Round 9 (observation 100) confirmed the gap with a burning entry moved from Apr 10 to Aug 10, 2026, and no advice for a move within v1's months, which is what AC7 asks. AC7's text differs from QA's suggestion on purpose: "targets", not "progress", because a retired practice still shows its progress (S02-16 AC6, AC7: "doesn't count toward this year's targets"), and it keeps AC17's last sentence. QA's `QA S02-16 AC8, S02-14 AC7: …` test (in `app/test/features/home/retired_practices_qa_test.dart`), which records AC17's text as built, changes to AC7's text in S02-23. | S02-23 AC7, AC8 |
| 60 (S02-2): the `tool/ecoregions` build script's remaining gaps | (b) | Tooling only; CI's bundled tests refuse the bad outputs. | Later: the next change to `tool/ecoregions`, or CAD-4 (Next), whichever comes first |
| 61 (S02-3): TPWD's "normally during the winter" read as Dec–Feb for browse surveys | (c) until answered | An interpretation of TPWD's wording, so the owner's call. The plan's own window always overrides the default. | Q105 |
| 62 (S02-3): `fetch_tpwd.dart` dates a run that partly failed | (b) | Harmless today: a name whose PDF is missing is still refused. | Later, with 60 |
| 63 (S02-3): `check_links.dart` downloads whole PDFs | (c) | A yearly check of a few megabytes. Not worth a change. | — |
| 64 (S02-12): an in-place save restamps a version that didn't change; `_applyTimeline` reads `effectiveFrom!` | (b) | The first goes away with S03-21's write path, which writes nothing when no column differs. The second needs a saved row with no `effective_from`, which only a restore or another phone could bring. | S03-21 AC5 (one sentence added) and notes |
| 65 (S02-22): one long doc comment line | (c) | The lints allow it; no effect on readers of the app. | — |
| 66 (S02-20): CI's Node 20 and setup-java v4 deprecation notices | (b) | Nothing fails today, and QA has just checked the tag jobs' pinned SHAs for v0.2.0's first signed release; changing them now puts that run at risk. Do it right after v0.2.0 ships, before GitHub drops Node 20. | Main session, early in Sprint 3 (a CI chore, no story): move to the actions' current majors, pinned by SHA in the tag jobs, and comment the checkout pin `v4.4.0` |
| 67 (S02-20): Flutter's `profile` build type is unchanged | (c) | CI never builds it. | — |
| 80 and S02-13's handoff point: the "Takes effect" picker offers dates that are refused | (c) | Confirmed as built. NFR-15 makes the date limits validations that block, and AC9 asks for their messages under the field; a picker limited to valid dates would hide them. | — |
| 81 and S02-13's handoff point: "Choose the date the new version takes effect" can't show | (c) | Kept as a guard. `validateNewVersion` and `saveEdit` run it for every writer (D11); AC9 holds for every message that can arise. | — |
| 82 and S02-13's handoff point: the "Unsaved plan changes" card shows the draft's step | (c) | Confirmed: "Step 3 of 5: Activities" says where "Continue editing" goes, as Home's import card does. S02-13 AC6 is read as including it. | — |
| 83 and S02-13's handoff point: `watchEditDraft` returns the oldest draft, though the note said the newest | (b) | Keep the oldest: ordered by `created_at` then id, it is the same on every phone. What happens to a second draft, and whether drafts sync at all, is the sync design's. | S02-13's note, corrected; Sprint 3 section 3, the sync design row |
| 84 (S02-13): opening "Edit plan" and closing it with no change leaves "Unsaved plan changes" | (b) | As AC6 says, and nothing is lost: "Discard changes" removes it. Hiding it needs a comparison of a draft with its base, which PLN-10 (version history with what changed, Next) builds anyway. | Next, with PLN-10; Q106 |
| 85 (S02-13): the Plan screen shows no coverage banner while Home says "covers 3" | (a) | Both counts are as specified: the Plan screen counts ticked activities (S01-9 AC14, as Review does), Home the activities with practices that apply in the year (S01-10). But the Plan screen shows an empty activity card with no reason, so the two screens seem to disagree. Small: show S02-19 AC11's missing-practices advice on the Plan screen, as Review does; the counts stay. | S02-23 AC6 |
| 86 (S02-13): AC13's "Work already logged for it is kept." ignores Done marks and the untick dialog | (c) | Nothing is lost in either case, and S02-16 shows a dropped practice's work under "Retired practices". | — |
| 87 (S02-13): the new-version dialog closes on a tap outside it and loses a typed note | (a) | Up to 500 typed characters lost to a stray tap, or to a double tap on "Save changes". One argument. | S02-23 AC5 |
| 88 (S02-13): a moment of "No document attached" while the Plan screen loads | (c) | Milliseconds, cosmetic. | — |
| 89 (S02-13): test-font artefacts at 2.0x | (c) | Not in the app: with Roboto everything fits. Round 8a's device checklist checks it on a phone; NFR-10 (200% text) is Next. | — |
| 92 (S02-18): large text in the test font | (c) | As 89; round 8b's checklist, item 3. | — |
| 93 (S02-14): `startDateChanged`'s name in the edit form; Undo ignores `restore`'s `false` | (c) | Naming only, and a `false` can't reach a user within Undo's 4 seconds. Restoring from a list (LOG-10, Next) will need its own message. | — |
| 94 (S02-18): the month parameter accepts years 0001 to 9999 | (c) | Nothing breaks, and S03-3 builds the route itself. | — |
| 95 (D02-40): the guide's macOS wording when `keytool` is Apple's stub | (a) | The owner follows `docs/release-signing.md` before tagging v0.2.0. One sentence. | S02-23 AC11 |
| 101 (S02-16): `retiredPractices` reads a version that ends before it begins (a tie on the effective date, which only a merge can make) as in effect, so a practice never in the plan shows as retired | (a) | Not reachable in v0.2.0, but D7 asks that derived values read right after any merge, and the guard is one condition plus one unit test in code the developer is changing in batch 2 anyway (AC7, AC8 use `retiredIn`). Left for later, it would have to be found again during sync work. `planTimeline` itself is right (it never puts such a version in effect, round 7); only this reader needs the check. How a tie should be ordered after a merge stays the sync design's. | S02-23 AC12 (batch 2) |
| 102 (S02-16): a mid-year v2 whose plan years start next year leaves 2026 with "No plan in effect" while every v1 practice is "Retired" | (b) | As specified: the version in effect at year end sets the year's targets, and v2 has none for 2026, so v1's practices are dropped. The result is consistent, but it comes from an unusual choice in the new-version dialog (an effective date in a year before the version's plan years), and whether that choice should get advice or be refused is the owner's (NFR-15). Not changed for v0.2.0. | Q107; once answered, a criterion on S02-13's new-version dialog in a later sprint |
| 103 (S02-16): every entry of a retired key in the year is "Retired", also after `droppedOn` | (c) | S02-16 AC5 allows it, and it matches the mid-year rule ("retired with the work logged against them"). With S02-23 AC7, moving such an entry gives the retired advice, so the screens agree. | — |

## 4. Open questions

Each has the assumption the developer uses until it is answered.

Q2, Q13, Q16 to Q21 and Q30 to Q33 also apply to the stories moved to Sprint 3,
so they are copied to `sprint-03.md`. Record an answer to any of them in both
files.

### Carried from Sprint 1

| # | Question | Assumption for Sprint 2 |
| --- | --- | --- |
| Q1 | Should unplanned work count toward 3-of-7? (Open in the requirements.) | Unchanged: only flagged. Retired work doesn't count either (Q24). |
| Q2 | What is "on track", and when do "3 months left" start? | On track = Met or In progress. The warning shows from Oct 1 to Dec 31. **Changed:** the text counts the months left, including the current one: 3 in October, 2 in November, "1 month" in December (S02-17). |
| Q3 | Do late entries count toward their year? | Unchanged: yes, with a "Late" chip. |
| Q4 | Can an entry's date range cross Dec 31? | No. This also applies when editing: "A date range must stay within one year. Log each year's part separately." **Restored by the owner on 2026-11-30:** a range crossing Dec 31 is a data validation, so it blocks (NFR-15). `log_entries`' same-year CHECK stays (S02-19 AC16 removed). |
| Q5 | Manual Done marks | Unchanged. Marks count as "work logged" for PLN-7 (Q25). |
| Q7 | Are the catalog's units, frequencies and non-calendar windows right? | **Being checked against TPWD in S02-3**, which also adds TPWD reference links. Until it is Done, use the S01-3 table. |
| Q8 | Who is `createdBy` without sign-in? | Unchanged: `local:<uuid>` per install. It is shown as "You" (Q29). **Recorded on 2026-11-30 (D4):** this is the first *actor id*. It never changes and rows are never re-stamped: signing in later links it to an account, and a member can have several actor ids. The device id is separate (Sprint 3's S03-22). |
| Q9 | Are generated files committed? | Unchanged: yes, now including the drift schema dumps and migration helpers (S02-5). |
| Q11 | Unplanned work needs a name and unit | Unchanged. |
| Q12 | Should ecoregion be a fixed list? | **Changed (owner, 2026-11-29):** yes. A dropdown of TPWD's ecoregions (S02-2, S02-6), bringing CAD-3 forward from Next. Sprint 1 free text is kept until the user picks (Q48). **Changed again the same day:** the dropdown lists every ecoregion, with no suggestion from the county, until a text county-to-ecoregion list is found (Q81). |
| Q13 | What does a new entry's date default to? | Dec 31 of the selected past year, or today. **Added:** logging from the Agenda, Home's schedule sections or a notification always defaults to today. |
| Q14 | Valid plan start years | 1990 to next year, exactly 4 digits (S02-7), and it blocks. Turning the range into a caution (S02-19 AC13) is on hold until Q90 is answered. |
| Q15 | App name | Unchanged: "Wildlife Plan Tracker". |

Q6 (packages for opening documents) and Q10 (no edits in Sprint 1) are
resolved.

### New in Sprint 2

| # | Question | Assumption for Sprint 2 |
| --- | --- | --- |
| Q16 | For a window that wraps the year end (Dec–Feb), which year's status decides the midpoint and closing reminders? | A season runs without a break from Dec 1 to the end of February. Each reminder uses the practice's status in the year of the reminder's date, since that is the year the work would count toward. A Dec–Feb burn done in December 2026 can still get a January 2027 "not started" reminder for 2027. |
| Q17 | When is a practice "overdue"? | When no part of its window is left in the current year and it isn't Done. Wrapping windows and year-round practices are never overdue before the year ends; the on-track warning covers them. |
| Q18 | Do year-round practices get window reminders, and should a practice that is already Done get an "opens" reminder? | Year-round windows (any window covering all 12 months) are treated as Jan 1 – Dec 31 and get all three reminders, grouped per day so Jan 1 brings one notification. No window reminders are sent for a practice already Done that year. |
| Q19 | Which days can the monthly notification use? | The 1st to the 28th, so it comes every month. |
| Q20 | Is the report due date a fixed day each year, and for which year's report? | A month and day that repeats every year. Feb 29 falls back to Feb 28 in other years. Reminders don't name a report year. |
| Q21 | SCH-7 says the due date is "suggested from the county lookup", but the Comptroller's directory has no due dates. Where do suggestions come from? | The file has an optional `suggestedReportDue`, `null` for every county. The UI shows a suggestion only when one exists (Sprint 3's S03-1). Sourcing them is CAD-5/CAD-6 (Later). |
| Q22 | Which Comptroller page is the source, how often is it rechecked, and which address is wanted? | S02-1 builds the file from the Comptroller's appraisal district directory, records the page URL and retrieval date, and keeps the build script. It stores the mailing address. Refreshing is CAD-4 (Next). Until then, rerun the script before each release. |
| Q23 | Opening a district's website or phone number needs `url_launcher`, which isn't in CLAUDE.md. Is it approved? | **Answered by the owner on 2026-11-29: approved.** `LinkOpener` (S02-4) opens web links in the browser, with an offline message, behind an interface so tests can fake it. |
| Q24 | Does work on a practice retired mid-year count toward the 3-of-7 rule? (Related to the requirements' open question on the mid-year rule.) | No. It is shown under "Retired practices" with its progress, apart from the year's targets. |
| Q25 | What counts as "work logged" for PLN-7? | Any entry that isn't deleted (planned or unplanned) with `plan_version_id` equal to the version, or an active Done mark for one of its practice keys. Which years' marks count is Q92. |
| Q26 | What effective dates can a new version have, and what happens to entries after a backdated date? | After the previous version's start, up to Dec 31 of next year. Entries on or after the date move to the new version (PLN-9). Their practices count if carried over, and otherwise show as retired or unplanned. |
| Q27 | When editing an entry, can its practice be changed? | No for planned entries: delete the entry and log it again. Unplanned entries can change their activity, description and unit. |
| Q28 | LOG-9 says "who changed what" is recorded. Where, and is a history view wanted? | A `changes` table shaped like the requirements' Change entity, written on every entry update and delete. The sync engine may reuse or replace it once the spike decides. No history view this sprint. |
| Q29 | How is the person who logged or changed an entry shown before members exist? | "You" for this install's id and "Another user" otherwise. Names come with members (USR-4). |
| Q30 | How far ahead are reminders scheduled, and how exact are they? | 90 days, at most 400 pending, rebuilt on start, resume and every change. Alarms are inexact, so a reminder may be a few minutes late, and no exact-alarm permission is needed. If the app isn't opened for 90 days, reminders stop until it is. |
| Q31 | Is there one monthly notification per property, and what goes in it? | One per property. "In season" leaves out Done practices. "Chores" lists Weekly and Monthly practices in season plus custom chores. Reminder settings are per phone and apply to every property. |
| Q32 | When is the notification permission requested? | Once, the first time Home shows an active plan. The Reminders screen shows "Try again" when notifications are off. |
| Q33 | The data model says a Reminder belongs to a Member, and SCH-8 says each member sets their own. How before members exist? | Chores carry `owner_id` (the current user). Reminder settings live in `local_settings` on each phone. **Answered by the owner on 2026-11-30 (O5):** repeating chores are shared per person. A chore is a shared row whose `owner_id` is the person's actor id (D4), so once sync exists it follows that person to their other phones, and nobody else gets it. Which notifications a phone shows stays a per-phone setting in `local_settings` (Sprint 3's S03-3 to S03-5). A chore's own on/off switch is Q95, in `sprint-03.md`. |
| Q34 | If TPWD's guidelines give different timing for one of the 11 practices in the requirements' seasonal calendar, which wins? | **Answered by the owner on 2026-11-30 (`docs/design/decisions.md`):** adopt TPWD where it is clear. Warm-season food plots become Apr–May (TPWD's Appendix N: most plantings after April 15). Prescribed burning, game-camera surveys and spotlight counts keep their windows, since TPWD gives none or it varies by ecoregion. This is `practices.json`'s version 3 (S02-22). The plan's own window always overrides the default, and practices already in a plan keep theirs (S02-3 AC7). `docs/requirements.md`'s seasonal calendar still says Mar–May for warm-season food plots; update it at the next re-export. |

### New from the owner's feedback on the guided import (2026-11-29)

| # | Question | Assumption for Sprint 2 |
| --- | --- | --- |
| Q35 | Can a property have more than one ecoregion? PLN-1 lists one, but a county can span several. | One: the ecoregion whose TPWD guidelines the plan follows. The user picks it from the full list (S02-6). County suggestions wait (Q81). |
| Q36 | Which TPWD source maps counties to ecoregions? | **Answered by the owner on 2026-11-29:** none can be used yet. The only county-to-region source found is TPWD's color-coded map image, which isn't traced (Q81). When a text list is found, for example once TPWD's site is back, county suggestions can be scheduled (section 3, CAD-3). The rule then: TPWD's own county lists, with every ecoregion TPWD lists for a county. |
| Q37 | Which source wins for minimum acreage, and does the minimum apply to every property? | **Answered by the owner on 2026-11-29.** Sources: **changed the same day (Q82):** no source gives a minimum per county, so the app shows the ecoregion's range from the Comptroller's 96-354 Exhibit 3, through Q79's table. The Texas A&M publication (`nri.tamu.edu`, approved) gives no county values; its Table 1 repeats Exhibit 3 and serves as a cross-check (S02-2). When it applies: the Comptroller's guidelines (96-354) say the minimum applies only to a tract made smaller since Jan 1 of the previous year, and every year to tracts in a wildlife management property association or managed for an endangered or threatened species or species of concern; otherwise "there is no minimum acreage requirement". The owner chose "always show a soft note": when wildlife acres could be below the district's minimum (below the top of the ecoregion's range), an informational note (not a warning, never a block) gives the range and explains when a minimum applies, citing the guidelines. The app doesn't ask whether the tract was made smaller (S02-8, shared labels). CAD-3 in `docs/requirements.md` still says "a warning"; update it at the next re-export. |
| Q38 | Should the appraisal district's name or contact details be editable? | No (the owner's choice): they change only by picking a county. An override would be needed if the directory is wrong or out of date before CAD-4's refresh, for example a changed phone number. Until then, a wrong value is fixed in the data by rerunning S02-1's script before a release. If the owner wants an override, a "Correct district details" story can be added. |
| Q39 | What does "I prepared this plan myself" store and show, with no sign-in? | A flag on the plan version. The label uses the property's current owners: "Jane Doe (landowner)", "Jane Doe and John Doe (landowners)", or "The landowner" with none. It can't tell which owner "myself" is; once members exist (USR-4) it could name the signed-in user (S02-9). |
| Q40 | Which file types can a plan document be? | PDF, DOC, DOCX, ODT, RTF and TXT as documents, and JPG/JPEG, PNG, HEIC/HEIF and TIF/TIFF as page photos (S02-10 AC1), mixed in one list (Q41). Not Pages, WPS, spreadsheets, archives, GIF, WebP or BMP. |
| Q41 | Can one plan version have several non-image files (e.g. a plan PDF and an amendment DOCX), or a document plus photos? | **Answered by the owner on 2026-11-29: allow mixing.** One plan version holds one or more documents (PDF, DOC, DOCX, ODT, RTF, TXT) and page photos (JPG/JPEG, PNG, HEIC/HEIF, TIF/TIFF) together, in one ordered list, e.g. a PDF plus photos of a handwritten amendment. Opening a file opens that one file in another app. Reordering and removing work across the whole list (S02-5, S02-10 to S02-13). Other documents about the property, such as maps, letters and receipts, still wait for PHO-5. |
| Q42 | What size limits apply? | **Confirmed by the owner on 2026-11-29:** 50 MB per file, and 100 files and 300 MB per plan version. The 100 counts every attached file, documents and page photos together (MB = 1,000,000 bytes, as `formatFileSize`). Originals are kept as picked (S02-10 AC5, S02-11 AC6). |
| Q43 | How does the app know it is offline before opening a link, without a new package? | A short HTTP request to the link's host with `dart:io` (5-second timeout). `connectivity_plus` isn't published by the Flutter or Dart teams, so it would need the owner's approval, and it isn't needed (S02-4). |
| Q44 | Is there a format for appraisal account numbers? | No statewide format is known: districts use their own. Letters, digits, spaces, hyphens, periods and slashes, up to 30 characters, with no repeats in a property (S02-7), all blocking. Turning the characters and repeats into advice (S02-19 AC14) is on hold until Q90 is answered. |
| Q45 | The requirements give no limits for several fields. Which apply? | S02-7's table: location 200 characters, notes 2,000, owners and preparer 100, species 100 each and 20 in all, account numbers 30. The D01-3 maximums stay. Each is a named constant, so the owner can change it in one place. |
| Q46 | Should S02-19 to S02-23 (annual report fields and Property details, and the four reminder stories) move to Sprint 3, so Sprint 2 has 18 stories? | **Answered by the owner on 2026-11-29: yes.** They are S03-1 to S03-5 in `sprint-03.md`, and Sprint 2 has S02-1 to S02-18. Their schema stays in S02-5. |
| Q47 | Several owner decisions of 2026-11-29 aren't in `docs/requirements.md` yet: more plan file types and page photos (IMP-1 and PLN-3 say PDF or DOCX), CAD-3 brought forward from Next, the minimum-acreage warning, TPWD reference links in the catalog (which need a connection, outside NFR-2's list), the "prepared by" flag and S02-7's validation rules. Should the requirements doc be updated? | Yes, at the next re-export. Until then this file records them as the owner's decisions and traces them to the nearest requirement. **Update, 2026-11-29:** the current `docs/requirements.md` already has most of them: IMP-1 and PLN-3 (the file types, page photos, mixing and size limits), PLN-13 ("I prepared this plan myself"), PLN-14 (the acreage limit), CAD-3 (now MVP; it says the minimum gets "a warning", but the owner has since chosen an informational note, Q37), IMP-10 ("Learn more" links) and NFR-14 (validation as the user types). The traces that still cite Q47 can point to these IDs. |
| Q48 | Should Sprint 1's free-text county and ecoregion be matched to the lists automatically? | The county isn't, because picking one also replaces the district: the field shows the old text and opens the picker with it as the search. An ecoregion is selected only when its name matches exactly, ignoring case and surrounding spaces (S02-6). |

### New from the developer's data findings (2026-11-29)

Q49 to Q78 are Sprint 3's, in `sprint-03.md`, so these continue at Q79.

| # | Question | Assumption for Sprint 2 |
| --- | --- | --- |
| Q79 | The Comptroller's guidelines (96-354, Exhibit 3) give minimum-acreage ranges for 12 appraisal regions, not TPWD's ecoregions: Edwards Plateau is split into Eastern and Western, and Gulf Prairies and Marshes into Upper Coast and Lower Coast. How do the regions map to TPWD's ecoregions? | **Answered by the owner on 2026-11-29:** through Q79's table below, by meaning, kept as data in `tool/ecoregions/` (S02-2). The 8 regions that aren't split each give one ecoregion its range. Edwards Plateau and Gulf Prairies and Marshes each get both halves' ranges, and the app shows both and says the Comptroller splits them (S02-8, shared labels). No county is assigned to a half, since the exhibit's county map is an image (Q81). The ranges are now what the app shows. The keys stay fixed when TPWD's names are re-checked (Q84). |
| Q80 | The Comptroller's directory doesn't show districts' own names (S02-1's handoff). What name does a district get? | **Answered by the owner on 2026-11-29:** "<County> Appraisal District", built from the county's name, is accepted (S02-1 AC9). It isn't presented as the district's official name (S02-6 AC2, shared labels). Official names can come later with CAD-4's refresh. The owner also accepted these data facts from the handoff: Dimmit is spelled "Dimmit", matched on its county page's heading, although the directory's list links "Dimmitt"; Potter and Randall share one office, and so do Floyd and Motley, with each county keeping its own built name; Montague's, Palo Pinto's and Sabine's websites are third-party property-search portals, kept as the directory gives them; Motley has no website. |
| Q81 | S02-2's round 2 question 1: can a county-to-region list be read by eye from TPWD's color-coded map, as an exception to "don't trace counties from a map"? | **Answered by the owner on 2026-11-29: no.** The data file has no county list, and the ecoregion dropdown lists every ecoregion with no suggestion from the county (S02-2 AC4, S02-6 AC6 to AC8). County suggestions wait until a text county-to-ecoregion list is found, for example once TPWD's site is back (section 3, CAD-3). |
| Q82 | S02-2's round 2 question 2: should the "minimum" be the region's range instead of one county value? | **Answered by the owner on 2026-11-29: yes.** The note under Wildlife acres gives the range for the property's ecoregion, set by appraisal districts, and says to check with theirs. It keeps the explanation of when a minimum applies. For the two split ecoregions it gives both halves' ranges and says the Comptroller splits them. With no ecoregion, it gives no number and says to set the ecoregion (S02-8, shared labels). |
| Q83 | S02-2's round 2 question 3: should a per-county minimum wait for the districts themselves (CAD-5, CAD-6)? | **Answered by the owner on 2026-11-29:** the app holds no per-county minimum, and the range replaces it (Q82). A district's own figure isn't scheduled. If it is wanted, it would come from CAD-5's district lookup or CAD-6's pooled answers (Later). |
| Q84 | Where do the ecoregion names come from while tpwd.texas.gov is in maintenance? | **Answered by the owner on 2026-11-29:** from TPWD's published list. Until TPWD can be reached, the developer may use the names as written in the Comptroller's 96-354 or the Texas A&M publication, marked `recheck` (S02-2 AC2), and re-check them against TPWD once it is back, keeping Q79's keys. |

### New with NFR-15, rules advise; validations block (2026-11-30)

| # | Question | Assumption for Sprint 2 |
| --- | --- | --- |
| Q85 | NFR-15 lets only checks that keep the data usable block: a number must be a number, length limits, a property's name, and an end that can't come before its own start. Which of S02-7's other rules still block? | **Answered by the owner on 2026-11-29: yes, keep them blocking.** Data-shape checks (numbers greater than 0, decimal places, maximums, 2–99 times a year, 4-digit years, the required descriptions, units and start year, fields a choice needs, order rules and the PLN-7 change note) block; everything that comes from regulations or guidance advises with its source (NFR-15). **Refined by the owner on 2026-11-30:** NFR-15 is a guiding principle applied case by case, and data validations block: numbers and their ranges, length limits, required fields, an end before its start, wildlife acres more than total acres, entry dates in the future, and date ranges crossing Dec 31. That also puts S02-8's acreage checks, future dates and cross-year ranges back to blocking. Whether the year ranges and the account-number rules count is Q90. |
| Q86 | How far ahead can an entry be dated, and how does a future-dated entry count? | **Answered by the owner on 2026-11-30:** it can't be. A future entry date is a data validation that blocks: "Date can't be in the future", and the date picker ends today (S01-11 AC4 and AC7, unchanged). S02-19 AC15 is removed. |
| Q87 | How does a planned practice logged in a year the plan doesn't cover count? | The entry keeps its `practiceKey` and gets the chip "Outside plan years". It is listed in its own Home section and never counts toward progress or 3-of-7 (PLN-11: work outside the plan may not count). A retired practice (S02-16) is checked first. Updating the plan's years, or the practice's years, makes it count, with no change to the entry (S02-19 AC17, AC18). |
| Q88 | What is the 3-of-7 rule's exact citation? | The developer checks 96-354 on comptroller.texas.gov (reachable). The assumption is that it states the rule and cites Tax Code §23.51(7). The reference's title gives the citation as 96-354 does, and its link opens the page. If 96-354 doesn't state it, the developer stops and records it, and the analyst picks another source, for example 34 TAC §9.2001–9.2005, once its host is confirmed reachable (S02-19 AC6). |
| Q89 | NFR-15 says a "Recommendation" has a one-line reason. When does it link a source? | When an underlying rule has a published source: the coverage banner, the on-track warning and the activity-without-practices advice link the 3-of-7 rule, and work outside the plan links 96-354. Plain plausibility checks with no rule behind them, such as acreage over total acres, unusual years, account-number characters and future dates, have no link. A note that only says what the app does with the data (a repeat saved once, a range counting toward its start year) has neither label nor link. **Refined by the owner on 2026-11-30:** the acreage, future-date and cross-year checks block again, so they aren't advice. That leaves, with no link: the catalog window Recommendation until TPWD can be read, and the year and account-number advice if Q90 keeps it. The target and amount warnings stay S02-7's, unlabelled (S02-19 AC8). |
| Q90 | The refined NFR-15 says "numbers and their ranges" and required fields block, but doesn't name formats or repeats. Are these data validations that block, or advice: the plan start year's 1990-to-next-year range and the end year's 1990–2100 range (S02-19 AC13), an account number's allowed characters, and a repeated account number or owner (S02-19 AC14)? | **Answered by the main session on 2026-11-30, under the owner's rule that data validations absolutely block:** the start- and end-year ranges, account-number characters, and repeated account numbers or owners all keep blocking as S02-7 built them. S02-19 AC13 and AC14 are removed. |

### New from the foundations review (2026-11-30)

The questions in both sprint files share one sequence. Q95 onward are in
`sprint-03.md`.

| # | Question | Assumption for Sprint 2 |
| --- | --- | --- |
| Q91 | S02-19 AC9 gives the catalog window advice's text for a practice without a TPWD source, but none for one with a source, which every practice has since S02-3. S02-3's developer used "Default timing from the app's starter catalog. See TPWD's guidance on this practice, and use the window your plan gives, if it gives one." with "Source: <first reference's title>". Is that right? | **Answered by the analyst on 2026-11-30: confirmed as built.** For a catalog practice whose window is still the catalog's default and that has `tpwdRef` and `references`, the advice is sourced, at info level, with exactly that text and the link "Source: <its first reference's title>" (key `catalog-window-advice`). Without a source it keeps AC9's Recommendation text. The extra sentence is needed because TPWD gives a window for only a few practices (S02-3 found 32 of 49 with no TPWD default), so the text mustn't suggest TPWD chose the window; the link leads to TPWD's material on the practice. It still holds for Warm-season food plots after S02-22, whose window now follows TPWD. QA checks the text as written here; S02-19's criteria aren't edited while it is being verified. |
| Q92 | S02-12's `hasWorkLogged(v)` counts an active Done mark for any of v's practice keys from any year, as Q25 says. So a 2025 mark for a practice that v2 carries over makes v2 count as having work, and the next edit of v2 has to be a new version, although nothing was logged under v2. Should a mark count only for the version whose targets it completes? | **For the owner.** Recommendation: yes. A mark for year Y counts as work under the version that sets Y's targets, `versionForYear(Y, today)` (the "Mid-year changes" rule), just as an entry counts only under its own version. Fewer edits would be forced into new versions, and nothing is lost either way. Until answered: as built (any year). It errs toward a new version, which keeps every record, and changing it later is one function and its tests (S02-12 AC4). **Answered by the owner on 2026-11-30:** yes. A mark for year Y counts as work only under the version that sets Y's targets. S02-12 AC4 is changed to match. |
| Q93 | NFR-9 says "GitHub Actions builds a signed APK on every push to main". The owner's decision O2 has CI build the release-signed APK for release tags only, and branch builds keep the debug APK. Does a push to `main` also need a release-signed APK? | Recommendation: no, tags only, as S02-20 builds it. Every APK the owner installs then comes from a tag with release notes, only one job can read the key, and every push still builds and tests a debug-signed APK. Update NFR-9's wording at the next re-export, e.g. "builds an APK on every push, and one signed with the release key for each release tag". **Answered by the owner on 2026-11-30:** release tags only, as S02-20 builds it. NFR-9's wording is updated at the next re-export. |
| Q94 | From v0.2.0, release builds and debug builds share the application id but not the key. A debug APK (a branch build, or the one QA needs for `adb shell run-as` in S03-15 AC12) can then be installed on a phone that has the release app only by uninstalling it first, which deletes the owner's data. Should debug builds get their own id, `com.wildlifeplantracker.app.debug` (Gradle's `applicationIdSuffix`), and the label "WPT debug", so both can be on one phone, each with its own data? | **For the owner.** Recommendation: yes. It changes debug builds only; the release id stays as decided (O1). A debug build would then need its own OAuth client if sign-in is tested on it later. Until answered: nothing changes, debug APKs are installed only on a phone or emulator that doesn't hold the owner's real data, and device checks on the owner's phone use the release APK. **Answered by the owner on 2026-11-30:** yes. Debug builds get `applicationIdSuffix = ".debug"` (`com.wildlifeplantracker.app.debug`) and the label "WPT debug", so they install beside the release app with their own data. S02-20 includes this. |

**Q79's table** (S02-2). The ranges are 96-354 Exhibit 3's standard ranges in
acres, as S02-2's handoff read them; the A&M publication's Table 1 gives the
same. The names are the Comptroller's wording as the handoff quoted it. The
file uses the document's exact wording, with `recheck` true (Q84).

Keys confirmed by the main session on 2026-11-29: they are permanent. A new
ecoregion (for example one TPWD lists that this table lacks) gets a new key;
existing keys are never renamed.

| Key | Name (to re-check with TPWD) | Exhibit 3 region | Range | `part` |
| --- | --- | --- | --- | --- |
| `blackland_prairies` | Blackland Prairie | Blackland Prairie | 12.5–16.7 | none |
| `cross_timbers_and_prairies` | Cross Timbers and Prairies | Cross Timbers and Prairies | 14.3–20 | none |
| `edwards_plateau` | Edwards Plateau | Edwards Plateau (Eastern) | 14.3–20 | "in the eastern part" |
| `edwards_plateau` | | Edwards Plateau (Western) | 25–50 | "in the western part" |
| `gulf_prairies_and_marshes` | Gulf Prairies and Marshes | Gulf Prairies and Marshes (Upper Coast) | 12.5–16.7 | "on the upper coast" |
| `gulf_prairies_and_marshes` | | Gulf Prairies and Marshes (Lower Coast) | 25–50 | "on the lower coast" |
| `high_plains` | High Plains | High Plains | 25–50 | none |
| `pineywoods` | Pineywoods | Pineywoods | 12.5–16.7 | none |
| `post_oak_savannah` | Post Oak Savannah | Post Oak Savannah | 12.5–16.7 | none |
| `rolling_plains` | Rolling Plains | Rolling Plains | 25–50 | none |
| `south_texas_plains` | South Texas Plains | South Texas Plains | 25–50 | none |
| `trans_pecos` | Trans Pecos | Trans Pecos | 33.3–100 | none |

If TPWD's list, once checked, has an ecoregion this table lacks, it gets an
empty range list and the handoff names it (S02-2 AC3, AC6).

### New from the triage before v0.2.0 (2026-11-30)

The sequence is shared with `sprint-03.md`, where Q95 to Q104 are.

| # | Question | Assumption |
| --- | --- | --- |
| Q105 | S02-3 reads TPWD's timing for browse surveys, "Annually (normally during the winter)" (all seven guidelines, Appendix A), as Dec–Feb (`browse_surveys`, `docs/catalog/practices-review.md`). TPWD names no months, so Jan–Feb or Dec–Mar would fit too, and Dec–Feb wraps the year end (observation 61). Is Dec–Feb the default the owner wants? | **For the owner.** Recommendation and assumption: keep Dec–Feb, the usual meaning of winter; the app handles windows that wrap the year end throughout. It is only a default: the plan's own window always overrides it, and practices already in a plan keep theirs (S02-3 AC7). A different window would be a `practices.json` data revision (version 4, D13) with a row in the review, and no code change. **Answered by the owner on 2026-11-30:** keep Dec–Feb for browse surveys. |
| Q106 | Opening "Edit plan" makes the edit draft at once, so opening it and closing it without a change leaves the card "Unsaved plan changes" on the Plan screen (S02-13 AC6, observation 84). Should a draft with no change be discarded when the wizard closes? | **For the owner.** Recommendation: yes, but with PLN-10 (version history with what changed, Next), which needs the same comparison of a version with its base: a draft equal to its base is then discarded on close, with no dialog. Until then, as built: the card shows, and "Discard changes" removes it with nothing lost. **Answered by the owner on 2026-11-30:** yes, discard an edit draft that has no changes, but ask the user first rather than discarding silently. Built in Sprint 3 (a new story). |
| Q107 | The new-version dialog (S02-13 AC8) accepts an effective date in a year before the new version's plan years, e.g. v2 from Jul 1, 2026 with plan years from 2027. The version in effect at year end then sets 2026's targets and has none, so Home says "No plan in effect for 2026." from then on and every v1 practice shows as retired (QA observation 102). Should the dialog advise against this, refuse it, or leave it? | **For the owner.** Recommendation: advise, never block (NFR-15: it is a plan choice, not malformed data). When the effective date's year is before the draft's start year, the dialog shows a caution Recommendation under "Takes effect": "Version 2's plan years start in 2027, so 2026 will have no plan from Jul 1. To keep version 1 for the rest of 2026, choose Jan 1, 2027." Until answered: as built, with no advice. **Answered by the owner on 2026-11-30:** yes. The new-version dialog warns (a caution Recommendation suggesting Jan 1 of the new start year) when the effective date falls in a year before the new version's plan years start, and never blocks. Built in Sprint 3 (a new story). |
