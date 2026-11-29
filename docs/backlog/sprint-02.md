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

## 1. Sprint goal

The import works the way the owner expects, a saved plan can be edited, and
mistakes can be fixed.

First come the owner's feedback stories (S02-1 to S02-11):

- county, appraisal district and ecoregion are picked from bundled data from the
  Texas Comptroller and TPWD;
- wildlife acres are checked against total acres and the county's minimum;
- "Prepared by" gets "I prepared this plan myself";
- every form checks its fields as the user types;
- a plan can have several attached files: documents of any common type and
  photos of its pages, mixed in one ordered list (Q41);
- catalog practices link to TPWD's guidance.

Then a saved plan can be edited, in place or as a new version (S02-12 and
S02-13, a must for this sprint). Entries can be edited and deleted, practices
can be limited to certain years, retired practices are shown, and an agenda and
Home's schedule sections show what is due. Everything still works offline on
one phone, with no Google services. Only opening a "Learn more" link needs a
connection, and the app says so when there is none.

**Proposed move to Sprint 3.** With the feedback stories the sprint has 23
stories, well over about 18. I propose moving S02-19 to S02-23 to Sprint 3
(section 3):

- S02-19, the annual report fields and Property details screen;
- S02-20 to S02-23, the four reminder stories (SCH-4 to SCH-8).

They form one block. Nothing in S02-1 to S02-18 depends on them, and the agenda
and Home's schedule sections (S02-17, S02-18) already show what is due without
notifications. Plan editing (S02-12, S02-13) stays, as the owner asked. The five
stories stay in full in this file until the main session decides (Q46).
Until then the developer builds S02-1 to S02-18 and doesn't start S02-19 to
S02-23. Their schema (the `reminders` table and the report columns) stays in
S02-5's migration either way, so the database moves to version 2 only once.

### Shared labels and formats

These add to Sprint 1's table, which still applies. They are exact: widget tests
and QA check them as written.

| Thing | Values and format |
| --- | --- |
| Time of day | `DateFormat('h:mm a', 'en_US')`: "7:00 AM", "6:30 PM". Don't use `DateFormat.jm`, because intl puts a narrow no-break space (U+202F) before AM/PM. |
| Date and time | `<date> at <time>`, e.g. "Mar 14, 2026 at 3:42 PM", in local time |
| Month and day | `DateFormat('MMM d', 'en_US')`: "Mar 31", "Feb 29" |
| Month and year | `DateFormat('MMMM y', 'en_US')`: "December 2026". Month name alone: "December". |
| Weekdays | ISO numbers 1 (Monday) to 7 (Sunday). Full names "Monday" … "Sunday"; chip labels "Mon" … "Sun". |
| Ordinal day | "1st", "2nd", "3rd", "4th" … "11th", "12th", "13th" … "21st", "22nd", "23rd" … "28th" |
| Lists | "A", "A and B", "A, B and C" (no Oxford comma). Capped lists show at most 3 names: "A, B, C and 2 more". |
| Practice years (PLN-6) | "Only in 2027", "Only in 2027 and 2029", "Only in 2025, 2026 and 2028" (years ascending) |
| Who (USR-6) | "You" when the id is this install's `currentUserId`, otherwise "Another user" (Q29) |
| County | `<name> County`, e.g. "Llano County", "DeWitt County" |
| Ecoregion | TPWD's name as written in `ecoregions.json` (S02-2). Not chosen: "Not set". |
| Minimum acreage | `<n> acres` with the number format, e.g. "14 acres". In a warning: "14-acre minimum", "12.5-acre minimum". |
| Preparer, when "I prepared this plan myself" is ticked (S02-9) | One owner: "Jane Doe (landowner)". Several: "Jane Doe and John Doe (landowners)", capped as in Lists ("A, B, C and 1 more (landowners)"). No owners: "The landowner". |
| Plan document | One file: its name, e.g. "Plan 2024.PDF". Page photos: "1 page photo", "3 page photos"; each page "Page 1", "Page 2" … Nothing: "No document attached". |
| File type names (S02-10) | "PDF", "Word", "OpenDocument text", "RTF", "text", "JPEG", "PNG", "HEIC", "TIFF" |
| Warning under a field (S02-7, S02-8) | `Icons.warning_amber` and the text, in the caution style of S01-10's `NoticeBanner`, never the error color. A warning never blocks saving. |
| Annual report due date | "Apr 30 each year". Not set: "Unknown, check with your appraisal district". |
| Report required | "Yes", "No", or "Unknown, check with your appraisal district" |
| Months left (LOG-7) | "3 months", "2 months", "1 month" |
| Agenda tags | "Opens this month", "Closes this month", "This month only" |
| Chips added this sprint | "Overdue", "Retired" |

## 2. Stories

The owner's feedback on the guided import (S02-1 to S02-11). The data stories
come first, then the schema change, then the screens that use them.

### S02-1 County directory from the Comptroller's appraisal district directory

Status: Todo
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
   the Comptroller's directory, then the district name, website, phone and
   address in the file match it, apart from the phone format normalization in
   the notes. [manual, Needs network]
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
- Use the Comptroller's district name, website, phone and **mailing address**
  (where the annual report would be sent; Q22). Normalize the phone to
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

---

### S02-2 Ecoregions, county ecoregions and minimum acreage

Status: Todo
Traces: CAD-3 (a county suggests its ecoregions and shows its minimum acreage; Next in the requirements, brought into this sprint by the owner on 2026-11-29, Q47), PLN-1 (ecoregion), the requirements' "Sources for the directory" (TPWD's ecoregion map and minimum-acreage chart), NFR-2

Data story, like S02-1. The developer builds
`app/assets/catalog/ecoregions.json`:

- TPWD's ecoregions and each county's ecoregions come from TPWD
  (tpwd.texas.gov can be reached from the cloud environment);
- minimum acreage for wildlife valuation comes from TPWD or the Texas A&M
  minimum-acreage chart (the owner named both).

The file records each source's URL and retrieval date. The analyst couldn't open
these sources from this session, so the notes say where to start, not what the
sources contain.

**Acceptance criteria**

1. Given `app/assets/catalog/ecoregions.json`, when it is read from disk and
   parsed with `parseEcoregionData(String json, knownFips:)`, then it returns
   `version` 1, `updated` set to the build date, and a `sources` list. Each
   source has:
   - an `id`;
   - a `name`;
   - an `https://` `url`;
   - a `retrievedOn` date no later than `updated`.
   Every ecoregion and county value names one of these sources. [unit]
2. Given the parsed data, then `ecoregions` is non-empty and in TPWD's order.
   Keys are unique and match `^[a-z][a-z0-9_]*$`, and names are unique. Each
   name is TPWD's own wording, and its source is a `https://tpwd.texas.gov/`
   page. [unit for the shape, manual for the wording]
3. Given the parsed data and S02-1's `counties.json`, then `counties` has
   exactly the same 254 FIPS codes in the same order. Each county has:
   - `ecoregions`: a list of known keys with no duplicates, taken from TPWD's
     source;
   - `minimumAcres`: null (not known) or a list of values. [unit]
4. Given a county's `minimumAcres`, then each value has:
   - `ecoregion`: one of the county's ecoregion keys, or null for the whole
     county;
   - `acres`: greater than 0 and at most 1,000, with at most 2 decimal places;
   - `source`: a source id;
   - `verified`: true or false;
   - `note`: required when `verified` is false, saying why (e.g. "TPWD gives
     14, the A&M chart 20").
   A county has either one whole-county value or at most one value per
   ecoregion, never both. [unit]
5. Given JSON with any of these problems, when it is parsed, then a
   `FormatException` names the county's FIPS code or the ecoregion's key (or the
   index when it is missing):
   - an unknown or duplicate ecoregion key;
   - a FIPS code not in S02-1's list, or listed twice;
   - an unknown source id, a URL that isn't `https://`, or a `retrievedOn` that
     isn't a real date ("2026-13-45");
   - acres of 0, -5, 1,000.01 or 12.345;
   - a minimum for an ecoregion the county doesn't list;
   - both a whole-county and a per-ecoregion minimum;
   - `verified` false without a `note`. [unit]
6. Given the bundled file, then the handoff lists:
   - each county with more than one ecoregion, and each with none;
   - each county with no minimum acreage;
   - each unverified value, with its note.
   Nothing is guessed. A county TPWD doesn't list has `"ecoregions": []`, and a
   minimum that no source gives is left out. If TPWD's source can't be read as
   a list of counties (for example, it is only a map image), stop and record it
   in the handoff for the analyst. Don't trace counties from a map. [unit for
   the file, plus handoff]
7. Given 5 counties (Llano, Travis, Bexar, Harris and El Paso), when QA opens the
   recorded sources, then each county's ecoregions and minimum acreage in the
   file match them. [manual, Needs network]
8. Given the lookups, with fixture data, then:
   - `ecoregionsForCounty(fips)` returns the county's ecoregions in file order,
     and [] for an unknown code;
   - `minimumAcresFor(fips, ecoregionKey)` returns the value for that
     ecoregion, else the whole-county value, else null;
   - with no ecoregion chosen, it returns the whole-county value, or the
     per-ecoregion value when they are all equal. Otherwise it returns null
     with `needsEcoregion` true. [unit]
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
        "id": "tpwd_ecoregions",
        "name": "...",
        "url": "https://tpwd.texas.gov/...",
        "retrievedOn": "2026-12-01"
      },
      {
        "id": "minimum_acreage",
        "name": "...",
        "url": "https://...",
        "retrievedOn": "2026-12-01"
      }
    ],
    "ecoregions": [
      {
        "key": "edwards_plateau",
        "name": "...",
        "source": "tpwd_ecoregions",
        "guidelinesUrl": "https://tpwd.texas.gov/...",
        "minimumAcresRange": null
      }
    ],
    "counties": [
      {
        "fips": "48299",
        "ecoregions": ["edwards_plateau"],
        "ecoregionSource": "tpwd_ecoregions",
        "minimumAcres": [
          {
            "ecoregion": null,
            "acres": 14,
            "source": "minimum_acreage",
            "verified": true,
            "note": null
          }
        ]
      }
    ]
  }
  ```

  The values shown are placeholders, not data.
- Where the data may come from:
  - Start at `https://tpwd.texas.gov/landwater/land/private/agricultural_land/`
    (the requirements' link). TPWD publishes its Comprehensive Wildlife
    Management Planning Guidelines per ecoregion, and one document may cover
    two. Make one entry per ecoregion, not per document, using TPWD's names.
    Put the ecoregion's guidelines page or PDF in `guidelinesUrl`.
  - For each county's ecoregions, use TPWD's own county lists, for example in
    the guidelines, or a county table if TPWD has one. A county TPWD lists
    under several ecoregions gets all of them (Q36).
  - Minimum acreage: prefer a TPWD value. When only the A&M chart gives one,
    use it with its own source. When they disagree, use TPWD's, set
    `verified` false and record both in `note` (Q37).
  - The rules (34 TAC §§9.2001–9.2005) and the Comptroller's guidelines (both
    in the requirements' sources) may give allowed ranges per ecoregion and say
    when the minimum applies:
    - if they give ranges, add `minimumAcresRange` (`{"min": …, "max": …}`) to
      the ecoregion, and set `verified` false on any county value outside it;
    - quote what they say about when the minimum applies in the handoff, for
      Q37.
  - `verified` is true only when the value was read in the cited source itself,
    and no other source consulted disagrees.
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

---

### S02-3 Check the starter catalog against TPWD's guidelines, with reference links

Status: Todo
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

---

### S02-4 "Learn more" links in the catalog picker and practice editor

Status: Todo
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
  `openLink(context, ref, url)` shows the AC4 and AC5 snackbars. S02-19 reuses
  it for district websites.
- The editor looks up the practice by `catalogKey` in `catalogProvider`. While
  the catalog is loading or has failed, the section is hidden.
- The network check sends one request, only when a link is tapped, and only to
  the link's own host (NFR-7: no analytics).

---

### S02-5 Schema v2: migration, entry change history, plan documents and new columns

Status: Todo
Traces: LOG-9 (records who changed what, and when), USR-6, PLN-3 (documents stored with each plan version), PLN-7 (data for edit drafts), PLN-1 and CAD-1 (property fields), CAD-3 (ecoregion key), PLN-2 (preparer), CAD-2 and SCH-7 (report fields), SCH-6 and SCH-8 (reminder table), NFR-4

Plumbing story. All of the sprint's schema changes go in one migration, so the
database moves from version 1 to 2 once. The `reminders` table and the report
columns stay here even if S02-19 to S02-23 move to Sprint 3 (Q46).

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
     `source_document_id` is now a `plan_documents` row with `page_number` 1;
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
   `plan_documents` row with `page_number` 0 fails. [unit]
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
      linked documents ordered by `page_number`, leaving out deleted links and
      documents;
    - `link`, `unlink` and `move` keep page numbers 1 to n with no gaps, in one
      transaction;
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
  - `plan_documents` (the files of a plan version, S02-10 and S02-11):
    - the common columns plus `plan_version_id` (FK to `plan_versions`),
      `document_id` (FK to `documents`), both TEXT NOT NULL, and
      `page_number` INTEGER NOT NULL CHECK ≥ 1;
    - index on (`plan_version_id`, `page_number`);
    - no UNIQUE on `page_number`, because reordering rewrites the numbers in one
      transaction. The repository keeps them 1 to n.
    A version links one document, or one or more page photos, and several
    versions can link the same document (S02-12). A document's file is deleted
    only when no version or draft links it any more.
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
  document on page 1 and the same behaviour (AC12).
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

---

### S02-6 County, appraisal district and ecoregion pickers

Status: Todo
Traces: CAD-1, CAD-3 (a county suggests its ecoregions; brought forward from Next by the owner), PLN-1 (county, appraisal district, ecoregion), Plan import step 2 ("county (fills in the appraisal district), acres, ecoregion"), NFR-2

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
   Nov 30, 2026." (the file's `retrievedOn`). A value the directory lacks shows
   "Not in the directory. Check with your appraisal district." There is no text
   field for the district: it changes only when another county is picked (Q38).
   Picking the same county again changes nothing. [widget]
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

6. Given "Ecoregion", then it is a dropdown with "Not set" followed by TPWD's
   ecoregions in the data file's order (S02-2). Choosing one stores its name and
   key. [widget]
7. Given fixture data (not the real values) where Llano County has one
   ecoregion, Edwards Plateau, and Travis County has two, Edwards Plateau and
   Blackland Prairies, then:
   - picking Llano County sets Ecoregion to Edwards Plateau, with the helper
     "Suggested for Llano County";
   - picking Travis County keeps the ecoregion when it is one of the two, and
     otherwise sets it to "Not set". Under the field, the text "Travis County
     spans more than one ecoregion. Choose the one your plan follows." shows
     with one chip per suggestion ("Edwards Plateau", "Blackland Prairies").
     Tapping a chip chooses that ecoregion;
   - picking a county with no ecoregions in the data leaves Ecoregion as it
     is. [widget]
8. Given an ecoregion that isn't one of the county's, then it can still be
   chosen and saved, with the helper "Not one of Travis County's ecoregions in
   TPWD's list." [widget]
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
    details and the suggested ecoregion fill in. [manual, Needs device]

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
- The minimum acreage helper and warning under "Wildlife acres" are S02-8. The
  annual report fields and the Property details screen are S02-19.

---

### S02-7 Validation for every input field, checked as the user types

Status: Todo
Traces: PLN-1, PLN-2, LOG-2 (the fields checked), IMP-2 (the wizard steps), NFR-9 (import-validation logic has unit tests), NFR-5 (errors readable outdoors); the owner's request of 2026-11-29 ("overall just more validation", Q45)

As a landowner, I want each field to tell me at once what is wrong with it, so
that I can fix my plan and entries while I type, not after I tap Save.

This story audits every input field built in Sprint 1: the property form, the
import wizard's steps, the practice editor and the entry form. The table below
is the rule set. Rules marked with a story come from that story and are listed
here so the table is complete. Text is trimmed before it is checked. Lengths
count characters as the user sees them.

| Screen | Field | Rule | Message |
| --- | --- | --- | --- |
| Property form | Name | Required | "Enter a name" |
| Property form | Name | At most 100 characters | "Use 100 characters or fewer" |
| Form and property step | County, Ecoregion | Picked from a list (S02-6); optional | — |
| Form and property step | Total acres | Required when Wildlife acres has a value (S02-8) | "Enter the total acres" |
| Form and property step | Total acres, Wildlife acres | A number greater than 0 | "Enter a number greater than 0" |
| Form and property step | Total acres, Wildlife acres | At most 2 decimal places | "Use at most 2 decimal places" |
| Form and property step | Total acres, Wildlife acres | At most 10,000,000 (D01-3) | "Use 10,000,000 or less" |
| Form and property step | Wildlife acres | Not more than Total acres (S02-8) | "Wildlife acres can't be more than total acres" |
| Form and property step | Wildlife acres | Below the county's minimum: a warning (S02-8) | S02-8 AC5 |
| Property form | Each account number | Blank rows are dropped | — |
| Property form | Each account number | At most 30 characters | "Use 30 characters or fewer" |
| Property form | Each account number | Only letters, digits, spaces, `-`, `.` and `/` (Q44) | "Use only letters, numbers, spaces, hyphens, periods and slashes" |
| Property form | Each account number | Not the same as an earlier row, ignoring case and spaces | "This account number is already listed" |
| Property form | Each owner | Blank rows are dropped; at most 100 characters | "Use 100 characters or fewer" |
| Property form | Each owner | Not the same as an earlier row, ignoring case | "This owner is already listed" |
| Property step | Plan start year | Required | "Enter the plan's start year" |
| Property step | Plan start year | Exactly 4 digits, from 1990 to next year (Q14) | "Enter a year between 1990 and 2027" (on 2026-11-29) |
| Property step | Plan end year (Ongoing off) | Required | "Enter the plan's end year" |
| Property step | Plan end year | Exactly 4 digits, from 1990 to 2100 | "Enter a year between 1990 and 2100" |
| Property step | Plan end year | Not before the start year | "End year can't be before the start year" |
| Property step | Target species | Each name at most 100 characters | "Keep each species name to 100 characters or fewer" |
| Property step | Target species | At most 20 names | "List 20 species or fewer" |
| Property step | Target species | Repeats, ignoring case, are dropped on save, keeping the first | — |
| Property step | Prepared by | At most 100 characters; not checked when "I prepared this plan myself" is ticked (S02-9) | "Use 100 characters or fewer" |
| Activities step | Activities | At least one ticked | "Tick at least one activity to continue." |
| Practices step | Practices | Each ticked activity has a practice | S01-9 AC11's message |
| Practice editor | Description | Required | "Enter a description" |
| Practice editor | Description | At most 200 characters | "Use 200 characters or fewer" |
| Practice editor | Target amount | Optional; a number greater than 0 | "Enter an amount greater than 0" |
| Practice editor | Target amount | At most 2 decimal places; at most 10,000,000 | "Use at most 2 decimal places"; "Use 10,000,000 or less" |
| Practice editor | Target amount | Unit acres and more than the property's total acres: a warning | "More than this property's 1,250 total acres" |
| Practice editor | Unit | Required | "Choose a unit" |
| Practice editor | Area or location | At most 200 characters | "Use 200 characters or fewer" |
| Practice editor | Times a year | Required with "Set number of times"; digits only, 2 to 99 | "Enter a number from 2 to 99" |
| Practice editor | Plan years | At least one year when "Every plan year" is off (S02-15) | "Choose at least one year" |
| Entry form | Date, Start date | Not after today | "Date can't be in the future" |
| Entry form | Date, Start date | A planned practice is in the plan for that year | "This practice isn't in your plan for <year>. Log it as unplanned work." |
| Entry form | End date | Not before the start date | "End date can't be before the start date" |
| Entry form | End date | In the same year as the start date (Q4); not after today | "A date range must stay within one year. Log each year's part separately."; "Date can't be in the future" |
| Entry form | Amount | Optional; a number greater than 0 | "Enter an amount greater than 0" |
| Entry form | Amount | At most 2 decimal places; at most 10,000,000 | "Use at most 2 decimal places"; "Use 10,000,000 or less" |
| Entry form | Amount | Unit acres and more than the property's total acres: a warning | "More than this property's 1,250 total acres" |
| Entry form | Unit (unplanned) | Required when Amount has a value | "Choose a unit" |
| Entry form | Hours worked | Optional; a number greater than 0 | "Enter hours greater than 0" |
| Entry form | Hours worked | At most 2 decimal places; at most 10,000 | "Use at most 2 decimal places"; "Use 10,000 or less" |
| Entry form | Cost | Optional; 0 or more | "Enter a cost of 0 or more" |
| Entry form | Cost | At most 2 decimal places; at most $10,000,000 | "Use at most 2 decimal places"; "Use 10,000,000 or less" |
| Entry form | Performed by | At most 100 characters | "Use 100 characters or fewer" |
| Entry form | What was done (unplanned) | Required; at most 200 characters | "Describe the work"; "Use 200 characters or fewer" |
| Entry form | Notes | At most 2,000 characters | "Use 2,000 characters or fewer" |

"Property step" means step 2 of the import wizard and the Property step of the
edit wizard (S02-13). "Entry form" means both "Log work" and "Edit entry"
(S02-14). Number fields accept digits, thousands commas and one decimal point;
anything else gets the field's "Enter …" message.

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
   The test embeds the table. [unit]
2. Given a name of 100 emoji, then it is valid (each emoji is one character on
   screen), and 101 emoji give "Use 100 characters or fewer". "Élan Ranch"
   counts 10 characters. (Sprint 1 QA observation 16.) [unit]
3. Given the year text "+2026", "02026", "0x7EA", "2026.0" or "２０２６"
   (full-width digits), then it gives the range message. " 2026 " reads as 2026.
   (Sprint 1 QA observation 17.) [unit]
4. Given account numbers, then "R12345", "0012-0004-0010-00" and "12.345/A" are
   valid, and "R12345#" and "R-12_3" give the characters message. "r 12345"
   after "R12345" is a repeat. Account numbers are saved trimmed, with inner
   spaces collapsed to one. Target species "Deer, deer, Quail" are saved as
   ["Deer", "Quail"]. [unit]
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
   listed" shows under the second row. Removing either row clears it. [widget]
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

---

### S02-8 Wildlife acres: limit to total acres and the county's minimum

Status: Todo
Traces: PLN-1 (total acres, acres under wildlife valuation), CAD-3 ("shows the minimum acreage for wildlife valuation there"; brought forward from Next by the owner); the owner chose both rules on 2026-11-29

As a landowner, I want to be told at once when my wildlife acres can't be right,
or may be too few to qualify, so that my plan and appraisal records agree.

Two rules, on the property form and the property step (import and edit):

- **Limit (blocks saving):** wildlife acres can't exceed total acres, and total
  acres is required whenever wildlife acres is entered. The check runs as the
  user types. Until now it ran only on Next and was skipped when total acres was
  blank.
- **Minimum (a warning, never a block):** wildlife acres below the minimum
  acreage for wildlife valuation in the property's county (S02-2).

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
5. Given `minimumAcreageNotice(...)` with fixture data where Llano County's
   minimum is 14 acres, then:
   - 10 wildlife acres give the warning "Below Llano County's 14-acre minimum
     for wildlife valuation. Check with your appraisal district whether it
     applies to this property.";
   - 14 and 14.5 give no warning, and the helper "Minimum for wildlife
     valuation in Llano County: 14 acres";
   - an unverified value of 14 gives "Below Llano County's 14-acre minimum for
     wildlife valuation (not confirmed). Check with your appraisal district.";
   - no county, or no minimum in the data, gives neither;
   - a county whose ecoregions have different minimums, with no ecoregion
     chosen, gives the helper "Choose an ecoregion to check the minimum acreage
     for Travis County." (S02-2 AC8). [unit]
6. Given the property form with Llano County picked, then the helper from AC5
   shows under Wildlife acres. Typing "10" shows the warning, with
   `Icons.warning_amber`, as the user types. Save is still allowed and stores
   10. [widget]
7. Given a warning showing, when the county or ecoregion changes, then the
   helper or warning is worked out again without retyping. [widget]
8. Given the form with the warning showing, then it passes
   `textContrastGuideline` in both themes. [widget]

**Notes for the developer**

- Files: `core/domain/property_input.dart` (`acreageErrors`,
  `minimumAcreageNotice`), the S02-7 field wiring, and the shared acreage
  fields in `features/properties/`.
- The minimum is compared with wildlife acres, as the owner asked, and
  "below" means strictly less. Whether the minimum applies to a given property
  is for the appraisal district, which is why it is only a warning (Q37).
- Widget tests use fixture ecoregion data. The real values come from S02-2.

---

### S02-9 "I prepared this plan myself"

Status: Todo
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

---

### S02-10 More document types for the plan: Word, OpenDocument, RTF and text

Status: Todo
Traces: IMP-1 and PLN-3 (attach and open the plan; the requirements say PDF or DOCX, and the owner extended the list on 2026-11-29, Q40 and Q47), PLN-4, NFR-2

As a landowner whose plan isn't a PDF, I want to attach it as it is, so that I
don't have to convert it first.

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
   open it while you enter it: a PDF, Word, OpenDocument, RTF or text file. You
   can also enter your plan without it." It has the buttons "Choose a document"
   (it was "Choose PDF or DOCX", S01-8 AC7) and "Continue without a document".
   The picker is asked for the six document extensions. [widget]
3. Given the picker returns `Plan.DOC`, `Plan.odt`, `Plan.rtf` or `Plan.TXT`,
   then:
   - it is attached as in S01-8 AC7, copied to `<documentId>.<extension in
     lowercase>`, with the MIME type from AC1;
   - the step shows the file name, its size, and the buttons "Open", "Replace"
     and "Remove". [widget]
4. Given the picker returns a file AC1 doesn't know, then a snackbar says "This
   file type can't be attached. Choose a PDF, Word (DOC or DOCX), OpenDocument
   (ODT), RTF or text (TXT) file.", and nothing is stored. (This replaces S01-8
   AC9's message.) [widget]
5. Given a file larger than 50 MB (50,000,001 bytes), then a snackbar says
   "Plan.pdf is larger than 50 MB, so it can't be attached." and nothing is
   stored. 50,000,000 bytes is accepted. If the picker doesn't give the size,
   the copy is checked and deleted when it is too large. [widget]
6. Given a document is attached, when "Remove" is tapped, then a dialog "Remove
   the attached document?" says "It will be deleted from this phone. Nothing
   else in the plan changes." with "Cancel" and "Remove". Remove:
   - soft-deletes the link and the document row, and deletes the copy;
   - leaves the draft with no document;
   - shows step 1's empty state. [widget]
7. Given `DocumentOpener` reports that no app can open the file, then the
   snackbar says "No app on this phone can open <type name> files. Install one
   from the Play Store and try again.", e.g. "RTF files". (This replaces S01-8
   AC12's "No app on this phone can open this file.") [widget, with a fake
   opener]
8. Given the wizard's "Discard import" (S01-8 AC6), then the dialog "Discard this
   plan import?" says:
   - with a document attached: "The attached document and the plan entered in
     the wizard will be deleted. Property details, such as county and acres,
     stay on the property.";
   - with nothing attached: "The plan entered in the wizard will be deleted.
     Property details, such as county and acres, stay on the property."
   What Discard deletes is unchanged. (This replaces S01-8 AC6's text, as the
   Sprint 1 handoff and QA observation 15 suggested.) [widget]
9. Given a phone, when a real DOC, DOCX, ODT, RTF and TXT file are each attached
   and opened, then record for each whether it opened, in which app, or whether
   it showed the AC7 message. [manual, Needs device]

**Notes for the developer**

- `core/domain/plan_document.dart`: replace `planDocumentExtensions` and
  `planDocumentMimeTypes` with the AC1 table (`PlanFileType`: extensions, kind,
  MIME type and type name). `PlanFilePicker` takes the extensions to offer.
- In the edit wizard (S02-13), Replace and Remove change only the draft's links
  (S02-12). The saved version's document is deleted only when no version links
  it any more (S02-5).
- The discard text for page photos is S02-11's.

---

### S02-11 Photos or scans of a paper plan's pages

Status: Todo
Traces: IMP-1 and PLN-3 (attach and open the plan; extended by the owner on 2026-11-29, Q40 to Q42 and Q47), PLN-4, NFR-2

As a landowner with a paper plan, I want to attach a photo of each page in
order, so that I can read it while I enter it and keep it with the plan.

A plan version has either one document (S02-10) or one or more page photos, not
a mix (Q41).

**Acceptance criteria**

1. Given step 1 with nothing attached, then it also has the button "Choose page
   photos", and its text reads "Attach your plan so you can open it while you
   enter it: a PDF, Word, OpenDocument, RTF or text file, or photos or scans of
   its pages (JPG, PNG, HEIC or TIFF). You can also enter your plan without
   it." The photo picker allows several files and offers the image extensions
   from S02-10 AC1. [widget]
2. Given the picker returns `IMG_0001.HEIC` (2,100,000 bytes), `IMG_0002.jpg`
   and `Scan 3.TIFF`, then:
   - each is copied to `documents/<propertyId>/<documentId>.<extension>` and
     gets a `planSource` document row with its MIME type and size;
   - they are linked to the draft as pages 1 to 3, in the picker's order;
   - the step shows "3 page photos" and rows "Page 1" … "Page 3", each with a
     subtitle such as "IMG_0001.HEIC · 2.1 MB";
   - tapping a row opens that page;
   - the buttons "Add pages" and "Remove all" show. [widget]
3. Given a page row, then its menu (tooltip "Page options") has "Move up" (not
   on page 1), "Move down" (not on the last page) and "Remove page". Rows can
   also be dragged by a handle. After "Move down" on page 1, the former page 2
   is "Page 1". Page numbers are saved at once, 1 to n with no gaps. [widget]
4. Given "Remove page" on page 2 of 3, then a dialog "Remove page 2?" has
   "Cancel" and "Remove". Remove deletes that page's link, row and copy, and
   renumbers the rest. "Remove all" asks "Remove all 3 page photos?" and, on
   Remove, deletes them all. Removing the last page shows step 1's empty state.
   [widget]
5. Given "Add pages", then the picked images are added after the last page.
   [widget]
6. Given a pick, then these limits are checked before anything is copied:
   - a photo over 50 MB gives "<file name> is larger than 50 MB, so it can't be
     attached.";
   - more than 100 pages in all gives "A plan can have up to 100 page photos.";
   - more than 300 MB in all gives "These photos would take the plan's files
     past 300 MB. Remove some pages or attach smaller photos."
   When any check fails, nothing from that pick is attached. Exactly 100 pages
   and exactly 300,000,000 bytes are accepted (Q42). [widget]
7. Given the photo picker returns a file that isn't an image, or the document
   picker returns more than one file, then a snackbar says "Attach one document,
   or photos of the pages. A document can't be combined with other files." and
   nothing is stored. S02-10 AC4's message now ends "…RTF or text (TXT) file, or
   photos of the pages (JPG, PNG, HEIC or TIFF)." [widget]
8. Given pages are attached, when "View plan document" is tapped on steps 2–5,
   then a bottom sheet "Plan pages" lists "Page 1" … in order, and tapping one
   opens it with its MIME type. With no app for it, S02-10 AC7's message names
   the type, e.g. "HEIC files". With one document, the action opens it directly,
   as before. [widget, with a fake opener]
9. Given pages are attached, then Review's "Plan document" (S01-9 AC13) shows
   "3 page photos", or "1 page photo" for one. [widget]
10. Given "Discard import" with pages attached, then the dialog says "The
    attached page photos and the plan entered in the wizard will be deleted.
    Property details, such as county and acres, stay on the property." Discard
    deletes every page's link, row and copy. [widget]
11. Given `PlanImportService`, then attaching, adding, moving, removing one page
    and removing all pages each run in one transaction. If a copy fails, the
    copies made by that pick are deleted and nothing is linked. In an edit draft,
    a removed page is only unlinked while another version still links it
    (S02-12). [unit]
12. Given step 1 with 3 pages, then it passes `androidTapTargetGuideline` and
    `textContrastGuideline` in both themes. [widget]
13. Given a phone, when 3 pages are photographed with the camera app, attached
    with "Choose page photos", reordered and each opened, and the app is
    force-stopped and reopened, then the pages are still there in the new order.
    [manual, Needs device]

**Notes for the developer**

- Pages are `documents` rows linked through `plan_documents` with their page
  numbers (S02-5). Files are kept as picked, with no resizing or conversion.
  A multi-page TIFF is one page photo.
- Use the installed `file_picker`'s multiple-selection option, and check its
  API. The picker may hand over a JPEG for a HEIC photo; store whatever
  arrives.
- No thumbnails or in-app viewer this sprint: each page opens in another app.
- Keyword suggestions (IMP-5, Next) will need on-device text recognition
  (`google_mlkit_text_recognition`, approved for later sprints) to read page
  photos and scanned PDFs, and text extraction for the S02-10 document types.
  Nothing reads text this sprint.

---

Plan editing (a must for this sprint, owner 2026-11-29).

### S02-12 Saving plan edits in place or as a new version (data and rules)

Status: Todo
Traces: PLN-7, PLN-8, PLN-9, PLN-3 (each version keeps its own document), "Mid-year changes" rule (effective dates), NFR-4

Plumbing story for S02-13. The rules are pure Dart; the repository work happens
in transactions.

**Acceptance criteria**

Edit drafts

1. Given an active v1 with two practices and a source document, when
   `PlanRepository.startEdit(propertyId)` runs, then a draft exists with:
   - version number 2, `based_on_version_id` = v1 and import step 1;
   - v1's start and end year, target species, preparer, `prepared_by_owner` and
     activities;
   - new `plan_documents` links to the same documents as v1, in the same page
     order (the documents and files aren't copied);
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
   - true with an active completion mark for one of v1's practice keys;
   - false when the only entries point to another version. [unit]

Saving in place

5. Given `hasWorkLogged(v1)` is false and a draft where practice P1's
   description changed, P2 was deleted, P3 was added, the end year changed
   from null to 2030 and the PDF was replaced with a DOCX, when
   `saveEdit(draftId)` runs, then in one transaction:
   - v1 has end year 2030;
   - P1 keeps its row id and key and has the new description;
   - P2's row is soft-deleted;
   - P3 is inserted into v1 with the draft's key for it;
   - sort orders follow the draft;
   - v1's document links become the draft's (the DOCX). The PDF, which no
     version or draft links any more, is soft-deleted, and its copy is deleted
     after the commit;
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
8. Given entries for the property dated 2026-06-30, 2026-07-01 and 2026-08-15
   (all under v1) and a soft-deleted entry dated 2026-09-01, when v2 is saved as
   in AC7, then the 2026-06-30 entry stays on v1. The 2026-07-01 and 2026-08-15
   entries move to v2 (PLN-9), with `updatedAt` and `updatedBy` stamped and a
   `changes` row for `plan_version_id`. The deleted entry is untouched. [unit]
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
   messages, and changes nothing. [unit]
10. Given a draft with a chosen activity that has no practice, then `saveEdit`
    throws `PlanValidationException` (S01-4's `checkDraftComplete`), and
    nothing changes. [unit]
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
    replacing or removing files in a draft never changes the base version's
    links. [unit]

**Notes for the developer**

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

---

### S02-13 Plan screen and editing a saved plan

Status: Todo
Traces: PLN-7, PLN-12 (warning on the plan screen and while editing), PLN-3 (each version's document opens in the app), PLN-1 and PLN-2 (every field can be edited), PLN-8

As a landowner, I want to see my plan as the app holds it and correct or amend
any part of it, including its document, so that my targets stay right when the
plan changes.

**Acceptance criteria**

1. Given a property with an active plan, when "View plan" is tapped in Home's
   overflow menu, then a screen "Plan" opens at `/properties/<id>/plan`. It
   shows:
   - "Version 1" and "In effect from Jan 1, 2026";
   - "Plan years", "Target species", "Prepared by" (S02-9's label) and "Plan
     document": the file name with "Open" (using `DocumentOpener`), or "3 page
     photos" with "View pages" (S02-11 AC8's sheet), or "No document attached";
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
     remove it; attach 3 page photos (S02-10, S02-11);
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
     AC18), and "Tick at least one activity to continue." applies (S01-8 AC19);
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
    files were attached during the edit, it adds "Files you attached while
    editing will be deleted." It has "Cancel" and "Discard". Discard returns to
    the Plan screen, which shows the saved plan, and "Open" still opens the
    saved plan's document. [widget]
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
- In edit mode, step 1's Replace, Remove, "Add pages" and page moves change
  only the draft's links (S02-12 AC16).
- Re-importing a revised plan with a summary of what changed (IMP-7) is still
  Next. This story only lets the document be replaced or added.
- Version history (PLN-10) is Next. The Plan screen shows only the latest
  version.

---

Then the rest of the sprint.

### S02-14 Edit and delete log entries, showing who and when

Status: Todo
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
   - the chips "Unplanned" and "Late" when they apply ("Retired" comes in
     S02-16);
   - "Amount" ("12.5 acres"), "Hours worked" ("3.5 hours"), "Cost"
     ("$1,250.00"), "Performed by" and "Notes";
   - "Plan version" ("Version 1", or "None" when no version was in effect);
   - "Logged by You on Mar 14, 2026 at 3:42 PM".
   Optional fields that are empty are not shown. (This changes S01-11 AC12,
   where rows could not be tapped.) [widget]
2. Given an entry whose `updatedAt` differs from its `createdAt`, then the
   Entry screen also shows "Last changed by You on Mar 15, 2026 at 9:05 AM".
   Given `createdBy` is not this install's user id, then the text reads
   "Logged by Another user on …". [widget]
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
6. Given the edit form, then the S01-11 AC7 and AC8 checks and messages apply,
   with S02-7's rules for the entry form, checked as the user types. [widget]
7. Given a planned entry whose start date is changed, then the validator checks
   the version in effect on the new start date. If that version has no practice
   with the entry's `practiceKey`, or the practice doesn't apply in the new
   year, it gives "This practice isn't in your plan for <year>. Log it as
   unplanned work." When the start date is unchanged, this check is skipped, so
   an old entry for a dropped practice can still have its notes fixed. [unit for
   the validator, widget for the message]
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

---

### S02-15 Limit a practice to certain plan years

Status: Todo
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
   2024–2028, then Review shows the error "Brush management is limited to 2030,
   outside the plan years. Edit the practice or change the plan years." and
   "Save plan" or "Save changes" doesn't save. [widget]

**Notes for the developer**

- Files: the S01-9 practice editor, plus `formatPracticeYears` in
  `core/domain/formatting.dart`. The checks reuse
  `PlannedPracticeInfo.appliesInYear`.
- On a plan with logged work, changing a practice's years goes through a new
  version (S02-12 and S02-13), like any other edit.

---

### S02-16 Retired practices after a mid-year change

Status: Todo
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

---

### S02-17 Schedule rules: months left, agenda month and overdue practices (domain)

Status: Todo
Traces: LOG-7 (follow-up to S01-5), SCH-1, SCH-3, Home ("this month's scheduled work", "overdue practices")

Pure Dart in `core/domain/`. S02-18 and S02-21 use these.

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

---

### S02-18 Agenda screen and Home's schedule and recent-entries sections

Status: Todo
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
   route, S02-21), then property B becomes the current property and the agenda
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

---

## 3. Stories proposed for Sprint 3

These five are written in full and keep their Sprint 2 ids until the main
session decides (Q46). If they move, the next sprint file renumbers them. Don't
start them in Sprint 2 unless the main session says so.

### S02-19 Annual report fields and Property details screen

Status: Todo (proposed for Sprint 3)
Traces: CAD-2, SCH-7 (the due date field, and its suggestion when the directory has one), PLN-1 and CAD-1 (showing the district)

As a landowner, I want to record whether a report is required and when it is
due, and see my appraisal district's details in one place, so that I know where
and when to file.

**Acceptance criteria**

1. Given the property form, then a section "Annual report" has:
   - "Report required", a `SegmentedButton` with "Unknown", "Yes" and "No"
     (default "Unknown");
   - "Due date", with a month dropdown (Jan–Dec), a day dropdown (1 to the
     month's length, up to 29 for February) and a "Clear" button. It is hidden
     when "No" is chosen.
   [widget]
2. Given "Due date", then a month without a day gives "Choose a day", and a day
   without a month gives "Choose a month". Changing Mar 31 to April clears the
   day and shows "Choose a day". Feb 29 is accepted. [widget]
3. Given the directory entry has `suggestedReportDue` (a test fixture, since the
   bundled file has none, Q21), then under "Due date" a line reads "Suggested by
   the county list: Apr 30", with a button "Use" that fills it in. Without a
   suggestion the line is absent. [widget]
4. Given "Property details" in Home's overflow menu, then a screen opens at
   `/properties/<id>` titled with the property's name. It shows:
   - the property fields;
   - a section "Appraisal district" with name, website, phone and address,
     each "Not set" when empty, and S02-6 AC2's provenance line when the
     county was picked from the directory;
   - a section "Annual report" with "Report required" ("Yes", "No" or "Unknown,
     check with your appraisal district") and "Due date" ("Apr 30 each year" or
     "Unknown, check with your appraisal district"; hidden when No).
   [widget]
5. Given "Report required" or "Due date" is Unknown and a website is set, then
   the Annual report section shows a link "Visit <website>", which opens through
   S02-4's `openLink`, so its offline message applies. Without a website there
   is no link (CAD-2). [widget, with a fake opener]
6. Given the Property details screen, when "Edit" is tapped, then the property
   form opens. After Save, the details show the new values. [widget]

**Notes for the developer**

- Files: `features/properties/property_details_screen.dart` and the report
  section of the property form. Links use S02-4's `LinkOpener` and `openLink`.
- The report fields write `report_required`, `report_due_month` and
  `report_due_day` (S02-5).

---

### S02-20 Window and report reminder rules (domain)

Status: Todo (proposed for Sprint 3)
Traces: SCH-4, SCH-7, SCH-1 (windows that wrap the year), PLN-6, PLN-9 (the version in effect on the reminder's date)

Pure Dart in `core/domain/reminders/`. This works out which notifications to
schedule, when and with what text. Scheduling them on the phone is S02-23.

Fixture for the examples: property "Hilltop Ranch" (id `P1`), default settings
(everything on, reminder time 8:00 AM, monthly notification on the 1st at 8:00
AM), and v1 active from 2026-01-01, ongoing. "Now" is a local wall-clock time.

**Acceptance criteria**

Seasons and key dates

1. Given `seasonOf(window, startYear)`, then:
   - Mar–May from 2027 runs 2027-03-01 to 2027-05-31;
   - Dec–Feb from 2026 runs 2026-12-01 to 2027-02-28;
   - Dec–Feb from 2027 runs 2027-12-01 to 2028-02-29;
   - Jan–Dec and Feb–Jan from 2027 both run 2027-01-01 to 2027-12-31. A window
     covering all 12 months is treated as the calendar year (Q18). [unit]
2. Given `keyDates(season)`, then "opens" is the first day, "midpoint" is the
   first day + ⌊days ÷ 2⌋ (days counted inclusively), and "closing" is the last
   day − 14 days:

   | Window, season start | Opens | Midpoint | Closing |
   | --- | --- | --- | --- |
   | Mar–May, 2027 | 2027-03-01 | 2027-04-16 | 2027-05-17 |
   | Dec–Feb, 2026 | 2026-12-01 | 2027-01-15 | 2027-02-14 |
   | Dec–Feb, 2027 | 2027-12-01 | 2028-01-15 | 2028-02-15 |
   | Dec–Mar, 2026 | 2026-12-01 | 2027-01-30 | 2027-03-17 |
   | Nov–Jan, 2026 | 2026-11-01 | 2026-12-17 | 2027-01-17 |
   | May–May, 2027 | 2027-05-01 | 2027-05-16 | 2027-05-17 |
   | Jan–Dec, 2027 | 2027-01-01 | 2027-07-02 | 2027-12-17 |
   | Jan–Dec, 2028 | 2028-01-01 | 2028-07-02 | 2028-12-17 |
   | Feb–Feb, 2027 | 2027-02-01 | none | 2027-02-14 |
   | Feb–Feb, 2028 | 2028-02-01 | none | 2028-02-15 |

   A midpoint on or after the closing date is dropped (the Feb–Feb rows). [unit]

Window reminders (SCH-4)

3. Given now 2026-11-29 10:00 and Prescribed burning (Dec–Mar, target 200 acres,
   Not started in 2026 and 2027), then `planWindowReminders` returns:
   - 2026-12-01 08:00, kind `windowOpens`, title "Now in season: Prescribed
     burning", body "Hilltop Ranch · Dec–Mar, until Mar 31";
   - 2027-01-30 08:00, kind `windowMidpoint`, title "Not started yet:
     Prescribed burning", body "Hilltop Ranch · Halfway through Dec–Mar, until
     Mar 31".
   The closing reminder (2027-03-17) is past the 90-day horizon (through
   2027-02-27), so it is left out. [unit]
4. Given now 2026-11-29 10:00 and Harvest records (Nov–Jan, no target), then the
   midpoint 2026-12-17 checks the 2026 status and the closing date 2027-01-17
   checks the 2027 status (Q16):
   - 2026 In progress and 2027 Not started gives no midpoint, and a closing
     reminder with title "2 weeks left: Harvest records" and body "Hilltop Ranch
     · Not started · Window ends Jan 31";
   - 2026 Not started gives the midpoint reminder. [unit]
5. Given now 2027-02-01 09:00 and Brush management (Aug–Feb, target 60 acres,
   2027 In progress with 40 acres), then the closing reminder on 2027-02-14
   08:00 has the body "Hilltop Ranch · In progress, 40 of 60 acres · Window ends
   Feb 28". [unit]
6. Given a practice that is Done for the year of the reminder's date, then it
   gets no "opens", "midpoint" or "closing" reminder (Q18). Given In progress,
   it gets "opens" and "closing" but no "midpoint". [unit]
7. Given two practices whose windows open on 2026-12-01, Prescribed burning and
   a custom "Winter brush piles" (Dec–Jan), then they become one notification:
   title "Now in season: 2 practices", body "Hilltop Ranch · Prescribed burning
   and Winter brush piles". With five, the body is "Hilltop Ranch · A, B, C and
   2 more" (activity enum order, then plan order). The plural forms are:
   - midpoint: title "Not started yet: <n> practices", body "<property> ·
     Halfway through their windows: <list>";
   - closing: title "2 weeks left: <n> practices", body "<property> · Windows
     end soon: <list>". [unit]
8. Given a Dec–Feb practice limited to [2027], then there is no "opens" reminder
   on 2026-12-01 (it doesn't apply in 2026), and the 2027-01-15 midpoint is
   scheduled when it is Not started in 2027. [unit]
9. Given v2 takes effect on 2027-01-01 without Prescribed burning, then the
   2026-12-01 "opens" reminder is still scheduled, but the 2027-01-30 midpoint
   is not. The version in effect on each reminder's date decides. [unit]
10. Given now 2026-12-01 10:00, then the 2026-12-01 08:00 reminder is left out
    (only times after now are kept). With now 2026-12-01 07:59 it is kept. Only
    dates up to today + 90 days are included. [unit]
11. Given `windowOpens`, `windowMidpoint` or `windowClosing` is off, then that
    kind is left out. Given `onlyMonthly` is on, then no window reminders are
    returned. [unit]
12. Given a version whose practice list is empty, a property with no saved
    version, or a version that doesn't apply in the year, then no window
    reminders are returned and nothing throws. [unit]

Report reminders (SCH-7)

13. Given `nextReportDue(today, month, day)`, then:
    - (2026-11-29, 4, 30) gives 2027-04-30;
    - (2027-04-30, 4, 30) gives 2027-04-30;
    - (2027-05-01, 4, 30) gives 2028-04-30;
    - (2026-11-29, 2, 29) gives 2027-02-28 (Feb 29 falls back to Feb 28 when
      the year has none);
    - (2027-03-01, 2, 29) gives 2028-02-29. [unit]
14. Given now 2026-11-29 10:00 and a due date of Jan 15, then
    `planReportReminders` returns:
    - 2026-12-16 08:00, title "Annual report due in 30 days", body "Hilltop
      Ranch · Due Jan 15, 2027 to your appraisal district";
    - 2027-01-08 08:00, title "Annual report due in 7 days", same body.
    With the district name "Llano Central Appraisal District" stored, the body
    ends "to Llano Central Appraisal District". A due date of Feb 29 gives
    2027-01-29 and 2027-02-21 (due Feb 28, 2027). A due date of Dec 20 gives
    only 2026-12-13, since the 30-day date (Nov 20) has passed. A due date of Mar
    15 gives only 2027-02-13, since the 7-day date (Mar 8) is past the horizon.
    [unit]
15. Given "Report required" is No, or no due date is set, then there are no
    report reminders. Given Unknown with a due date, they are scheduled. Given
    `reportDue` is off or `onlyMonthly` is on, there are none. [unit]

Output

16. Given any result, then each notification has a key, kind, property id,
    wall-clock `fireAt`, title, body and route, and the list is sorted by
    `fireAt` and then key. The keys are:
    - window reminders: `<propertyId>|<kind>|<yyyy-mm-dd>`;
    - report reminders: `<propertyId>|reportDue30|<due date>` and
      `<propertyId>|reportDue7|<due date>`.
    The routes are:
    - window reminders: `/schedule?propertyId=<id>&month=<yyyy-mm>`, the month
      of `fireAt`;
    - report reminders: `/properties/<id>`.
    The same inputs always give the same output. [unit]

**Notes for the developer**

- Inputs, all plain Dart:
  - `ReminderSettings` (defaults as in S02-22);
  - one `PropertyScheduleInput` per property: id, name, versions
    (`PlanVersionInfo`), practices by version id, `PracticeProgress` by key for
    each year in the horizon, report requirement, due month and day, and
    district name;
  - `now`;
  - `horizonDays` (default 90).
- `fireAt` and `now` are wall-clock values: the local date and time held in a
  `DateTime.utc(y, m, d, h, min)`'s fields. They are never converted, so tests
  don't depend on the host's time zone. S02-23 turns them into instants. Build
  dates from calendar fields (`DateTime.utc(y, m, d + n)`), never by adding a
  `Duration` to an instant, so DST can't shift them.
- Algorithm: for each day D from today to today + 90:
  1. Take the version in effect on D, and its practices that apply in D's year.
  2. For each practice, check whether D is the opens, midpoint or closing day of
     its season that starts in D's year − 1 or D's year.
  3. Apply that practice's status in D's year.
  4. Group by (property, kind, D).
- Files: `core/domain/reminders/seasons.dart`, `window_reminders.dart`,
  `report_reminders.dart` and `planned_notification.dart`.

---

### S02-21 Monthly plan notification and chore reminder rules (domain)

Status: Todo (proposed for Sprint 3)
Traces: SCH-5, SCH-6, LOG-7 (3-of-7 status in the notification), SCH-7 (report deadline line)

Pure Dart, alongside S02-20. Same fixture. In addition, v1's practices are, in
plan order:
- Prescribed burning (Dec–Mar, Habitat control);
- Brush management (Aug–Feb, Habitat control);
- Water source checks (May–Sep, Monthly, Supplemental water);
- Feeders and mineral supplements (Jan–Dec, Weekly, Supplemental food);
- Harvest records (Nov–Jan, Census counts);
- Spotlight counts (Aug–Oct, Census counts).

**Acceptance criteria**

Chore reminders (SCH-6)

1. Given `choreRuleLabel`, then: weekly [1] at 07:00 gives "Every Monday at 7:00
   AM"; [4, 1] gives "Every Monday and Thursday at 7:00 AM" (Monday first); all
   seven days give "Every day at 7:00 AM"; monthly day 15 at 18:30 gives
   "Monthly on day 15 at 6:30 PM". [unit]
2. Given now 2026-11-29 10:00 (a Sunday) and the custom chore "Fill feeders"
   (weekly, Monday and Thursday, 07:00), then `planChoreReminders` returns 26
   notifications. The first is 2026-11-30 07:00 and the last is 2027-02-25
   07:00. Each has the title "Fill feeders", the body "Hilltop Ranch · Every
   Monday and Thursday at 7:00 AM", the route `/home?propertyId=P1` and the key
   `<choreId>|<yyyy-mm-dd>`. [unit]
3. Given a monthly chore on day 31 at 18:00, then from now 2027-01-15 09:00 it
   fires on 2027-01-31, 2027-02-28 and 2027-03-31. From now 2028-01-15 09:00 it
   fires on 2028-01-31, 2028-02-29 and 2028-03-31. Day 30 from 2027-01-15 gives
   2027-01-30, 2027-02-28 and 2027-03-30. [unit]
4. Given a chore linked to Water source checks (weekly, Monday, 06:00) and now
   2027-04-20 08:00, then there is none in April. The first is 2027-05-03 06:00,
   and every one falls between May 1 and Sep 30. The title is the practice's
   description, and the route is
   `/log/new?propertyId=P1&practiceKey=<key>&date=today`. If v2 drops the
   practice from 2027-06-01, then none fall on or after that date. A practice
   limited to other years gives none. [unit]
5. Given a weekly chore for Mondays at 08:00, then from now 2027-03-01 06:00 the
   reminders on 2027-03-01, 03-08, 03-15 and 03-22 are all at wall-clock 08:00
   (DST starts 2027-03-14). From now 2027-10-25 06:00, the ones on 10-25, 11-01
   and 11-08 are at 08:00 (DST ends 2027-11-07). [unit]
6. Given a disabled chore, `chores` turned off or `onlyMonthly` turned on, then
   no chore reminders are returned. [unit]

Monthly plan notification (SCH-5)

7. Given now 2026-11-29 10:00 and day 1 at 08:00, then
   `planMonthlyNotifications` fires on 2026-12-01, 2027-01-01 and 2027-02-01 at
   08:00. Day 15 gives 2026-12-15, 2027-01-15 and 2027-02-15. From now
   2026-12-01 09:00 with day 1, it gives 2027-01-01, 2027-02-01 and 2027-03-01
   (December's has passed). [unit]
8. Given these statuses for 2026:
   - Prescribed burning: Not started;
   - Brush management: In progress;
   - Water source checks: Not started;
   - Feeders: In progress;
   - Harvest records and Spotlight counts: Done.
   Also given an enabled custom chore "Check game cameras" and a report due Jan
   15. Then the 2026-12-01 notification has the title "December plan: Hilltop
   Ranch" and exactly this body (lines joined with `\n`):

   ```
   In season: Prescribed burning, Brush management and Feeders and mineral supplements
   Overdue: Water source checks
   Chores: Feeders and mineral supplements and Check game cameras
   3-of-7: 1 of 7 met. Not met yet, 2 more needed.
   Annual report due Jan 15, 2027
   ```

   [unit]
9. Given the same fixture with no 2027 entries or marks, then the 2027-01-01
   notification has the title "January plan: Hilltop Ranch" and the body below.
   Its statuses come from 2027, so Harvest records is back in season and not
   Done. The `Overdue` line is absent because no window has ended yet in 2027.

   ```
   In season: Prescribed burning, Brush management, Feeders and mineral supplements and 1 more
   Chores: Feeders and mineral supplements and Check game cameras
   3-of-7: 0 of 7 met. Not met yet, 3 more needed.
   Annual report due Jan 15, 2027
   ```

   The 2027-02-01 notification has no report line, because the next due date
   (2028-01-15) is not in February or March. [unit]
10. Given Feeders is Not started in AC8 (2 activities on track), then the
    December body has this line after the 3-of-7 line: "On track: 2 of 7
    activities, with 1 month left in 2026. At least 3 are needed." [unit]
11. Given any monthly notification, then its kind is `monthlyPlan`, its key is
    `<propertyId>|monthlyPlan|<yyyy-mm>` and its route is
    `/schedule?propertyId=<id>&month=<yyyy-mm>`. [unit]
12. Given two properties, then each month has one notification per property.
    Given `monthly` is off, there are none. Given `onlyMonthly` is on, monthly
    notifications are still returned. [unit]
13. Given a property with no version in effect, or no practice that applies in
    the month's year (including a version with no practices), then no monthly
    notification is returned, unless a report line applies. In that case the body
    is only that line, e.g. "Annual report due Jan 15, 2027". [unit]

Combined

14. Given `planReminders(now:, settings:, properties:, horizonDays:)`, then it
    returns the S02-20 and S02-21 results merged and sorted by `fireAt` and then
    key. With `onlyMonthly` on, only `monthlyPlan` notifications remain.
    [unit]

**Notes for the developer**

- Line rules for the monthly body, in this order. A line is left out when it is
  empty.
  - `In season:` practices that apply in the month's year, whose window contains
    the month and which aren't Done that year.
  - `Overdue:` `overduePractices` (S02-17) on the fire date.
  - `Chores:` practices with Weekly or Monthly frequency whose window contains
    the month (any status), then the property's enabled custom chores (no
    practice key).
  - `3-of-7:` `<met> of 7 met. <statusLine>.`, using S01-5 with today = the
    fire date, followed by the on-track warning when it shows.
  - `Annual report due <date>`: when "Report required" isn't No, a due date is
    set, and `nextReportDue` from the fire date falls in the fire month or the
    next month. This line ignores the `reportDue` setting, so a user who keeps
    only the monthly notification still sees the deadline.
  - Names use capped lists (at most 3, then "and <n> more"). The title uses the
    full month name.
- The notification lists the month's practices with the statuses known when it
  is scheduled. S02-23 reschedules after every change, so the content stays
  current while the app is used (Q30).
- `ChoreInfo` holds the S02-5 `reminders` row's fields. The data layer passes
  only the current user's reminders (SCH-8).
- Files: `core/domain/reminders/chore_reminders.dart`, `monthly_plan.dart` and
  `plan_reminders.dart`.

---

### S02-22 Reminder settings and repeating chores screens

Status: Todo (proposed for Sprint 3)
Traces: SCH-4 (user chooses which reminders), SCH-5 (adjustable day and time; keep only this one), SCH-6, SCH-7 (report reminder switch), SCH-8 (set per phone)

As a landowner, I want to choose which reminders I get, and when, and to set up
reminders for chores such as filling feeders, so that the app nudges me without
nagging.

**Acceptance criteria**

1. Given "Reminders" in Home's overflow menu, then a screen "Reminders" opens at
   `/settings/reminders`. It shows these defaults:
   - "Only the monthly plan notification", off;
   - "Monthly plan notification", on, with "Day of the month" "1st" and "Time"
     "8:00 AM";
   - under "Practice windows": "When a window opens", "Halfway through, if not
     started" and "2 weeks before it closes, if not done", all on;
   - "Reminder time", "8:00 AM";
   - "Annual report: 30 and 7 days before it's due", on;
   - "Chore reminders", on, and a row "Repeating chores".
   A footer reads "Reminders are set on this phone and work without signal.
   Everyone who uses the app sets their own." [widget]
2. Given "Only the monthly plan notification" is turned on, then "Monthly plan
   notification" turns on, and the window, annual report and chore switches are
   disabled while keeping their saved values. Turning it off enables them again
   with those values. [widget]
3. Given "Day of the month", then it offers "1st" to "28th" (Q19). Given a time
   row, then it opens a time picker, and the row shows the result, e.g. "6:30
   PM". [widget]
4. Given any change, then it is saved at once to `local_settings`. Pumping the
   app again on the same database shows the saved values. [widget]
5. Given `ReminderSettings.load(settingsRepository)`, then missing keys give the
   defaults, and invalid stored values fall back to their defaults (e.g.
   monthly day "31" gives 1, time "25:00" gives 08:00, "maybe" gives the
   switch's default). `save` writes the keys listed in the notes. [unit]
6. Given "Repeating chores", then a screen "Repeating chores" opens for the
   current property at `/properties/<id>/chores`. With none, it says "No chores
   yet. Add one to get a reminder on set days." It has a FAB "Add chore".
   [widget]
7. Given "Add chore", then an editor has:
   - "For", a dropdown of the active version's practices in plan order, plus
     "Something else", which shows a "Name" field;
   - "Repeats", "Weekly" or "Monthly";
   - for Weekly, the day chips "Mon" … "Sun";
   - for Monthly, "Day of the month" (1–31), with the helper "In shorter months
     it comes on the last day.";
   - "Time" (default 8:00 AM).
   Picking a Weekly practice preselects Weekly and Monday. Picking a Monthly
   practice preselects Monthly and day 1. [widget]
8. Given the editor, when Save is tapped, then:
   - Weekly with no day gives "Choose at least one day";
   - "Something else" with an empty name gives "Enter a name";
   - a name over 100 characters gives "Use 100 characters or fewer".
   These follow S02-7's behaviour: errors show under their field as the user
   types. [widget]
9. Given a saved chore, then its row shows the title, the S02-21 rule label
   (e.g. "Every Monday and Thursday at 7:00 AM") and a switch. The switch turns
   the chore on or off. Tapping the row reopens the editor. "Delete chore" asks
   "Delete this chore?" with "Cancel" and "Delete", and Delete soft-deletes it.
   [widget]
10. Given a chore linked to a practice that isn't in the current version, then
    its row also shows "Not in the current plan". It gets no reminders
    (S02-21 AC4). [widget]
11. Given both screens with sample data, then they pass
    `androidTapTargetGuideline` and `textContrastGuideline` in both themes.
    [widget]

**Notes for the developer**

- `local_settings` keys:
  - `reminders.onlyMonthly`;
  - `reminders.monthly`, `reminders.monthlyDay` and `reminders.monthlyTime`
    (`HH:mm`);
  - `reminders.windowOpens`, `reminders.windowMidpoint` and
    `reminders.windowClosing`;
  - `reminders.time`;
  - `reminders.reportDue`;
  - `reminders.chores`.
  They are device-local and never synced, so each person's phone has its own
  (SCH-8, Q33).
- Settings apply to every property on the phone. Chores belong to one property
  and to the current user (`owner_id`).
- Files: `features/settings/reminders_screen.dart`,
  `features/schedule/chores_screen.dart` and `chore_editor.dart`, and
  `core/domain/reminders/reminder_settings.dart` (the model and defaults; the
  load and save live in `core/data/`).

---

### S02-23 Scheduling reminders on the phone

Status: Todo (proposed for Sprint 3)
Traces: SCH-8, SCH-4, SCH-5 (tapping opens that month's agenda), SCH-6, SCH-7, NFR-2, NFR-4 (reminders come back after a restart)

Plumbing story that connects S02-20 to S02-22 to Android notifications through
`flutter_local_notifications` and `timezone` (both in CLAUDE.md).

**Acceptance criteria**

1. Given `app/pubspec.yaml` and the Android project, then:
   - `flutter_local_notifications` and `timezone` are dependencies, pinned in
     `pubspec.lock`;
   - the manifest declares `POST_NOTIFICATIONS` and `RECEIVE_BOOT_COMPLETED`,
     plus the plugin's receivers as its Android setup says;
   - `build.gradle.kts` enables core library desugaring if the plugin version
     needs it;
   - no exact-alarm permission is declared (Q30).
   CI builds the debug APK. [manual; the CI run is checked by the main session]
2. Given `notificationId(key)`, then it is the 32-bit FNV-1a hash of the key's
   UTF-8 bytes, masked to 31 bits (0 to 2,147,483,647). A test pins the id of
   one fixed key so it can't change between releases, and the fixture's keys
   don't collide. [unit]
3. Given `diffNotifications(pending:, planned:)`, then:
   - a pending id that isn't planned is cancelled;
   - a planned one that isn't pending is scheduled;
   - one whose title, body or payload changed is cancelled and scheduled again;
   - an identical one is left alone.
   The payload is JSON `{"route": "...", "fireAt": "2026-12-01T08:00"}`, so a
   time-of-day change is caught. [unit]
4. Given more than 400 planned notifications, then only the earliest 400 (by
   `fireAt`, then key) are scheduled. [unit]
5. Given `ReminderSync.run()` with a fake `NotificationScheduler` on a fixture
   database, the S02-20 AC4 Harvest records fixture (Not started in 2026) and
   now 2026-11-29 10:00, then the 2026-12-17 midpoint is scheduled. After a
   harvest record entry dated 2026-11-29 is added and `run()` is called again,
   that notification's id is cancelled and nothing else changes. A third
   `run()` with no changes makes no scheduler calls. [unit]
6. Given the app is running, then `ReminderSync` runs at start-up, when the app
   resumes, and once, within 2 seconds, after any burst of writes to
   `log_entries`, `practice_completions`, `plan_versions`, `planned_practices`,
   `properties`, `reminders` or `local_settings` (debounced). [unit, with fake
   async]
7. Given the wall-clock to instant converter, which builds the local
   `DateTime(y, m, d, h, min)` and passes `.toUtc()` to `zonedSchedule` as a
   `TZDateTime` in UTC, then with the host time zone set to America/Chicago:
   - 2027-03-08 08:00 gives 14:00Z;
   - 2027-03-15 08:00 gives 13:00Z;
   - 2027-11-01 08:00 gives 13:00Z;
   - 2027-11-08 08:00 gives 14:00Z.
   The test is skipped unless the host zone is Central. QA runs it with
   `TZ=America/Chicago flutter test --plain-name "S02-23 AC7"`. [unit, run with
   TZ=America/Chicago]
8. Given a notification response (tap) or launch details carrying the route
   `/schedule?propertyId=B&month=2026-12`, then the app opens the Agenda for
   property B and December 2026 (S02-18 AC6). A practice chore's route opens the
   log form for that practice with today's date. A custom chore's route
   `/home?propertyId=B` makes B the current property and shows Home. [widget,
   with a fake scheduler]
9. Given Home first shows an active plan and `reminders.permissionAsked` isn't
   set, then the notification permission is requested once and the key is set.
   Given notifications are off for the app, then the Reminders screen shows
   "Notifications are off for Wildlife Plan Tracker. Turn them on in Android
   Settings, under Apps." with a button "Try again" that asks again. [widget,
   with a fake scheduler]
10. Given a phone in airplane mode (Needs device; set times a few minutes ahead,
    or move the phone's date):
    - a window that opens today, with the reminder time two minutes ahead, gives
      a notification with the S02-20 text;
    - the monthly notification set for today, two minutes ahead, arrives, and
      tapping it opens that month's agenda, from which an entry can be logged;
    - after the phone restarts, pending reminders still arrive;
    - with "Only the monthly plan notification" on, only the monthly one
      arrives;
    - a chore reminder arrives, and tapping it opens the log form;
    - on Android 13 or later, the permission prompt appears once;
    - with the phone's date at 2027-03-13, a Monday 08:00 chore arrives at 08:00
      local on 2027-03-15. [manual, Needs device]
11. Given `app/lib/`, when it is searched, then the reminder code uses no
    network API and no Google service. [manual]

**Notes for the developer**

- Files: `core/notifications/notification_scheduler.dart` (the interface, the
  `flutter_local_notifications` implementation and a fake for tests),
  `reminder_sync.dart` (builds the S02-20 inputs from the database for every
  property, using only the current user's chores, then diffs and applies), and
  `notification_ids.dart`.
- Use `AndroidScheduleMode.inexactAllowWhileIdle`, so no exact-alarm permission
  is needed. A reminder may arrive a few minutes late (Q30). Use two channels:
  "Reminders" (window, report and chore reminders) and "Monthly plan".
- Don't call `cancelAll`, because it also clears notifications already shown.
  Cancel only the ids that `diffNotifications` returns, after reading
  `pendingNotificationRequests()`.
- Scheduling wall-clock times converted to UTC instants avoids looking up the
  phone's IANA time zone (which would need a package outside CLAUDE.md). Each
  occurrence is scheduled on its own, never as a repeating notification, so DST
  is handled by the local conversion of each date. If the phone's time zone
  changes, the next start or resume reschedules.
- Reminders cover the next 90 days and are rebuilt whenever the app is used.
  Rescheduling in the background without opening the app (workmanager) is out
  of scope.

---

## 4. Out of scope for Sprint 2

| Item | Requirement IDs | When |
| --- | --- | --- |
| Annual report fields, Property details screen, reminders and the monthly notification, if the move is accepted (section 3) | CAD-2, SCH-4 to SCH-8 | Sprint 3 (proposed, Q46) |
| Google sign-in, Drive sync, sync status, backup export and restore | USR-3 (sign-in part), SYN-2 to SYN-6, SYN-10, SYN-11 | Later sprint; the app stays local-only |
| Members, roles, invitations, sharing; Owner and Editor checks on edits; assigning a practice's reminders to a member | USR-4, USR-5, USR-7, LOG-9 (role part), SCH-9 | Next |
| Maps, GPS on entries, property boundary | MAP-*, LOG-1 (GPS), LOG-2 (location), PLN-1 (boundary) | Later |
| Photos, receipts and other documents on a property or entry; taking photos of plan pages inside the app (pick them from the gallery or files meanwhile) | PHO-*, LOG-2 (photos) | Later |
| Census survey forms, species list, harvest records | CEN-* | Later |
| Reports, PDF and CSV export | RPT-* | Later |
| Keyword suggestions (they will need on-device text recognition for page photos and scans, and text extraction for the new document types), fillable-PDF reading, AI import | IMP-5, IMP-6, IMP-8, IMP-9 | Next / Later |
| Viewing plan documents or page photos inside the app, and page thumbnails; they open in another app | PLN-3 (in-app part), IMP-1 ("beside the wizard") | Later |
| Version history with what changed between versions | PLN-10 | Next |
| Re-importing a revised plan with a summary of what changed (S02-13 lets a saved plan's document be replaced) | IMP-7 | Next |
| Viewing the recorded change history of an entry (it is recorded in S02-5) | LOG-9 (display of "what") | Not scheduled (Q28) |
| Restoring deleted entries; search and filters | LOG-10, LOG-11 | Next |
| One-tap logging from a chore reminder that copies the last entry (a tap opens the log form) | LOG-4 | Next |
| Practice windows and report deadline in Google Calendar | SCH-10 | Later |
| Refreshing the county and ecoregion data from GitHub; AI district lookup; answers pooled per county | CAD-4, CAD-5, CAD-6 | Next / Later |
| Correcting an appraisal district's details by hand | CAD-1 | Only if the owner asks (Q38) |
| Checking logged work against TPWD's intensity standards for the ecoregion | LOG-13 | Later |
| Adding practices to the catalog, guidance text, ecoregion-specific defaults | Domain background | Later (S02-3 lists candidates) |
| Rescheduling reminders in the background without opening the app; exact-time alarms | SCH-8 (extension) | With workmanager (sync) |
| Deleting a property; replacing a plan with a new import | Owner role | Later |
| Screen-reader labels and 200% text checks; iOS notification setup | NFR-10, NFR-12 | Next / Later |

## 5. Open questions

Each has the assumption the developer uses until it is answered.

### Carried from Sprint 1

| # | Question | Assumption for Sprint 2 |
| --- | --- | --- |
| Q1 | Should unplanned work count toward 3-of-7? (Open in the requirements.) | Unchanged: only flagged. Retired work doesn't count either (Q24). |
| Q2 | What is "on track", and when do "3 months left" start? | On track = Met or In progress. The warning shows from Oct 1 to Dec 31. **Changed:** the text counts the months left, including the current one: 3 in October, 2 in November, "1 month" in December (S02-17). |
| Q3 | Do late entries count toward their year? | Unchanged: yes, with a "Late" chip. |
| Q4 | Can an entry's date range cross Dec 31? | Unchanged: no. This also applies when editing. |
| Q5 | Manual Done marks | Unchanged. Marks count as "work logged" for PLN-7 (Q25). |
| Q7 | Are the catalog's units, frequencies and non-calendar windows right? | **Being checked against TPWD in S02-3**, which also adds TPWD reference links. Until it is Done, use the S01-3 table. |
| Q8 | Who is `createdBy` without sign-in? | Unchanged: `local:<uuid>` per install. It is shown as "You" (Q29). |
| Q9 | Are generated files committed? | Unchanged: yes, now including the drift schema dumps and migration helpers (S02-5). |
| Q11 | Unplanned work needs a name and unit | Unchanged. |
| Q12 | Should ecoregion be a fixed list? | **Changed (owner, 2026-11-29):** yes. A dropdown of TPWD's ecoregions, with the county's ecoregions suggested (S02-2, S02-6), bringing CAD-3 forward from Next. Sprint 1 free text is kept until the user picks (Q48). |
| Q13 | What does a new entry's date default to? | Dec 31 of the selected past year, or today. **Added:** logging from the Agenda, Home's schedule sections or a notification always defaults to today. |
| Q14 | Valid plan start years | Unchanged: 1990 to next year. **Added:** exactly 4 digits (S02-7). |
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
| Q21 | SCH-7 says the due date is "suggested from the county lookup", but the Comptroller's directory has no due dates. Where do suggestions come from? | The file has an optional `suggestedReportDue`, `null` for every county. The UI shows a suggestion only when one exists (S02-19). Sourcing them is CAD-5/CAD-6 (Later). |
| Q22 | Which Comptroller page is the source, how often is it rechecked, and which address is wanted? | S02-1 builds the file from the Comptroller's appraisal district directory, records the page URL and retrieval date, and keeps the build script. It stores the mailing address. Refreshing is CAD-4 (Next). Until then, rerun the script before each release. |
| Q23 | Opening a district's website or phone number needs `url_launcher`, which isn't in CLAUDE.md. Is it approved? | **Answered by the owner on 2026-11-29: approved.** `LinkOpener` (S02-4) opens web links in the browser, with an offline message, behind an interface so tests can fake it. |
| Q24 | Does work on a practice retired mid-year count toward the 3-of-7 rule? (Related to the requirements' open question on the mid-year rule.) | No. It is shown under "Retired practices" with its progress, apart from the year's targets. |
| Q25 | What counts as "work logged" for PLN-7? | Any entry that isn't deleted (planned or unplanned) with `plan_version_id` equal to the version, or an active Done mark for one of its practice keys. |
| Q26 | What effective dates can a new version have, and what happens to entries after a backdated date? | After the previous version's start, up to Dec 31 of next year. Entries on or after the date move to the new version (PLN-9). Their practices count if carried over, and otherwise show as retired or unplanned. |
| Q27 | When editing an entry, can its practice be changed? | No for planned entries: delete the entry and log it again. Unplanned entries can change their activity, description and unit. |
| Q28 | LOG-9 says "who changed what" is recorded. Where, and is a history view wanted? | A `changes` table shaped like the requirements' Change entity, written on every entry update and delete. The sync engine may reuse or replace it once the spike decides. No history view this sprint. |
| Q29 | How is the person who logged or changed an entry shown before members exist? | "You" for this install's id and "Another user" otherwise. Names come with members (USR-4). |
| Q30 | How far ahead are reminders scheduled, and how exact are they? | 90 days, at most 400 pending, rebuilt on start, resume and every change. Alarms are inexact, so a reminder may be a few minutes late, and no exact-alarm permission is needed. If the app isn't opened for 90 days, reminders stop until it is. |
| Q31 | Is there one monthly notification per property, and what goes in it? | One per property. "In season" leaves out Done practices. "Chores" lists Weekly and Monthly practices in season plus custom chores. Reminder settings are per phone and apply to every property. |
| Q32 | When is the notification permission requested? | Once, the first time Home shows an active plan. The Reminders screen shows "Try again" when notifications are off. |
| Q33 | The data model says a Reminder belongs to a Member, and SCH-8 says each member sets their own. How before members exist? | Chores carry `owner_id` (the current user). Reminder settings live in `local_settings` on each phone. |
| Q34 | If TPWD's guidelines give different timing for one of the 11 practices in the requirements' seasonal calendar, which wins? | The requirements' calendar, until the owner decides. S02-3 lists each difference for the owner. |

### New from the owner's feedback on the guided import (2026-11-29)

| # | Question | Assumption for Sprint 2 |
| --- | --- | --- |
| Q35 | Can a property have more than one ecoregion? PLN-1 lists one, but a county can span several. | One: the ecoregion whose TPWD guidelines the plan follows. The county suggests its ecoregions and the user picks one (S02-6). |
| Q36 | Which TPWD source maps counties to ecoregions? | TPWD's own county lists (in the ecoregion guidelines, or a county table if TPWD has one). A county TPWD lists under several ecoregions gets all of them. A county it doesn't list gets none and is named in the handoff. Counties aren't traced from map images (S02-2). |
| Q37 | Which source wins for minimum acreage, and does the minimum apply to every property? | TPWD's value where it gives one, otherwise the Texas A&M chart. Disagreements are recorded and marked unverified. The app warns whenever wildlife acres are below the county's minimum and says to check with the appraisal district whether it applies. The developer quotes what the sources say about when it applies, and the analyst then reviews the warning text (S02-2, S02-8). |
| Q38 | Should the appraisal district's name or contact details be editable? | No (the owner's choice): they change only by picking a county. An override would be needed if the directory is wrong or out of date before CAD-4's refresh, for example a changed phone number. Until then, a wrong value is fixed in the data by rerunning S02-1's script before a release. If the owner wants an override, a "Correct district details" story can be added. |
| Q39 | What does "I prepared this plan myself" store and show, with no sign-in? | A flag on the plan version. The label uses the property's current owners: "Jane Doe (landowner)", "Jane Doe and John Doe (landowners)", or "The landowner" with none. It can't tell which owner "myself" is; once members exist (USR-4) it could name the signed-in user (S02-9). |
| Q40 | Which file types can a plan document be? | PDF, DOC, DOCX, ODT, RTF and TXT as one document, and JPG/JPEG, PNG, HEIC/HEIF and TIF/TIFF as page photos (S02-10 AC1). Not Pages, WPS, spreadsheets, archives, GIF, WebP or BMP. |
| Q41 | Can one plan version have several non-image files (e.g. a plan PDF and an amendment DOCX), or a document plus photos? | No: one document, or one or more page photos, never a mix. Separate maps, letters and amendments wait for documents on a property (PHO-5). If owners often get a plan as several files, this could change, since the `plan_documents` table already allows several links. |
| Q42 | What size limits apply? | 50 MB per file, and 100 pages and 300 MB per plan version (MB = 1,000,000 bytes, as `formatFileSize`). Originals are kept as picked. |
| Q43 | How does the app know it is offline before opening a link, without a new package? | A short HTTP request to the link's host with `dart:io` (5-second timeout). `connectivity_plus` isn't published by the Flutter or Dart teams, so it would need the owner's approval, and it isn't needed (S02-4). |
| Q44 | Is there a format for appraisal account numbers? | No statewide format is known: districts use their own. Letters, digits, spaces, hyphens, periods and slashes, up to 30 characters, with no repeats in a property (S02-7). |
| Q45 | The requirements give no limits for several fields. Which apply? | S02-7's table: location 200 characters, notes 2,000, owners and preparer 100, species 100 each and 20 in all, account numbers 30. The D01-3 maximums stay. Each is a named constant, so the owner can change it in one place. |
| Q46 | Should S02-19 to S02-23 (annual report fields and Property details, and the four reminder stories) move to Sprint 3, so Sprint 2 has 18 stories? | Proposed by the analyst; the main session decides with the owner. Until then the developer builds S02-1 to S02-18 and doesn't start S02-19 to S02-23. Their schema stays in S02-5. |
| Q47 | Several owner decisions of 2026-11-29 aren't in `docs/requirements.md` yet: more plan file types and page photos (IMP-1 and PLN-3 say PDF or DOCX), CAD-3 brought forward from Next, the minimum-acreage warning, TPWD reference links in the catalog (which need a connection, outside NFR-2's list), the "prepared by" flag and S02-7's validation rules. Should the requirements doc be updated? | Yes, at the next re-export. Until then this file records them as the owner's decisions and traces them to the nearest requirement. |
| Q48 | Should Sprint 1's free-text county and ecoregion be matched to the lists automatically? | The county isn't, because picking one also replaces the district: the field shows the old text and opens the picker with it as the search. An ecoregion is selected only when its name matches exactly, ignoring case and surrounding spaces (S02-6). |
