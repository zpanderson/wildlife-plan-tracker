# Sprint 02 QA report

Round 1, on 2026-11-29, in its own git worktree, with Flutter 3.50.1
(`/opt/flutter`) and no Android SDK:

- Round 1, S02-1 and S02-4, and the CI release-notes change: commit
  `5d32b0f` ("S02-1 and S02-4: county directory and Learn more links;
  S02-2, S02-3 code") on `sprint-02`. It contains the developer's WIP
  checkpoints `4c3094c`, `e4fa549`, `14162db` and `8a1e428`, and the main
  session's `fed8c53` ("Publish release notes from docs/releases with each
  GitHub Release").
- S02-2 and S02-3 stay `In progress`: tpwd.texas.gov serves its
  maintenance page (HTTP 503). QA checked it again at 20:20 UTC and it still
  returned 503. They were not verified; QA's notes on their parser code are
  under "S02-2 and S02-3: code review only".

| Story | Criteria | PASS | FAIL | Needs device / GitHub | Status |
| --- | --- | --- | --- | --- | --- |
| S02-1 County directory from the Comptroller's appraisal district directory | 8 | 8 | 0 | 0 | Done (D02-1 open, minor, non-blocking) |
| S02-4 "Learn more" links in the catalog picker and practice editor | 8 | 7 | 0 | 1 Needs device (AC8) | Done |
| CI change `fed8c53` (not a story) | 4 checks | 3 | 0 | 1 Needs GitHub (first tag run with notes) | Reviewed |

S02-1 AC4 is tagged `[manual, Needs network]`. This session could reach
comptroller.texas.gov, so QA ran it, and it is PASS rather than pending.

## Results of analyze and test

### Round 1 (S02-1, S02-4, CI)

Run from `app/` after `git reset --hard 5d32b0f`, `flutter pub get` and
`dart run build_runner build --delete-conflicting-outputs`:

| Check | Before QA (at `5d32b0f`) | After QA (with QA tests) |
| --- | --- | --- |
| `git status --porcelain` after codegen (CI's check) | empty: `database.g.dart` is unchanged and no file is untracked | only QA's 4 new test files, this report and the sprint file |
| `flutter analyze` | No issues found! | No issues found! |
| `flutter test` | 747 passed, 0 skipped | 788 passed, 1 skipped, 0 failed |

The skipped test is the failing test for D02-1. Run it with
`flutter test --run-skipped --plain-name D02-1 test/core/catalog/county_directory_qa_test.dart`.
Today it fails with `Expected: empty`,
`Actual: ['Terrell (48443): P.O. Box 747 Sanderson, TX 79848-0747']`.

QA added 42 tests (41 run, 1 skipped) in four new files. No production code
or data file was changed. I also ran throwaway probes, all outside the
repository except one test file that was deleted: `Uri.parse` on unusual
reference URLs, `HttpClient` with non-HTTP schemes and with this
environment's proxy variables, the build script with a one-line regex
fix (D02-1), and one temporary widget test showing where the practice
editor overflows in the test font (observation 14). Results are under
Defects and Observations.

- `app/test/core/catalog/county_directory_qa_test.dart`: 22 unit tests and 1 skipped test for D02-1 (S02-1 AC1–AC7)
- `app/test/core/catalog/county_directory_provider_qa_test.dart`: 3 widget tests (S02-1 AC8)
- `app/test/core/data/network_check_qa_test.dart`: 7 unit tests (S02-4 AC5, AC6)
- `app/test/features/links/learn_more_qa_test.dart`: 9 widget tests (S02-4 AC1–AC5, AC7, in both themes where it matters)

The widget tests follow the developer's warning: `counties.json` is 107 KB,
and `rootBundle` decodes assets over 50 KB on another isolate, so every
`countyDirectoryProvider` load in a `testWidgets` starts inside
`tester.runAsync`. Under a `ProviderScope`, QA pumps the scope with an empty
child first, starts the load in real async, then pumps the probe widget into
the same scope (the container is checked to be the same), so nothing
watches the provider from inside the fake-async zone. The S02-4 widget tests
use fixture links through `TestApp`'s `catalog` override; every link opens
through the real `BrowserLinkOpener` on `TestApp`'s fake network check and
fake launcher, so no test reaches the network.

## S02-1 County directory from the Comptroller's appraisal district directory

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | `S02-1 AC1: the bundled file parses to 254 counties, version 1, with its source` (254 counties, version 1, `updated` 2026-11-29, the source name and URL, `retrievedOn` no later than `updated`). QA: `QA S02-1 AC1: updated and retrievedOn are the real build date, and source.url is the directory page` (both dates are 2026-11-29 as written in the file, date-only UTC; `source.url` is exactly `https://comptroller.texas.gov/taxes/property-tax/county-directory/`, the page the scripts download; the file and `source` have no other keys) and `QA S02-1 AC1: retrievedOn equal to updated is accepted, one day later is not; leap days are checked` (2028-02-29 accepted; 2026-02-29, 2026-11-31, 2026-00-10 and "26-11-29" refused). The build date matches the handoff and the day the pages were fetched (`retrieved-on.txt` of QA's own fetch also says 2026-11-29). | PASS |
| 2 | `S02-1 AC2: FIPS codes are the odd numbers 48001 to 48507 in file order, with the notes' names`. QA checked that the test's embedded list really is the notes' list: a script parsed the code block in S02-1's notes, `tool/counties/texas_fips.dart`, the test's `notesCounties` and `counties.json`. All four have 254 entries and are identical, code and name, in order. QA could not cross-check the notes' codes against the Census list (the proxy refused www2.census.gov); the notes are the specification. | PASS |
| 3 | `S02-1 AC3: every county has a district name; missing contact fields are null` (the only null is Motley's website, as the handoff says) and `S02-1 AC3: the parsed values are trimmed, single-spaced text`. QA: `QA S02-1 AC3: every county object has exactly the five fields of the notes`, `… no value holds HTML, entities, odd spaces or control characters`, `… every address is a Texas mailing address ending in a ZIP code`, `… every address keeps the mailing address, not the street address, where they differ`, `… every website has a real host, and every phone a valid area code` (232 http and 21 https, as in the handoff), `… only Potter and Randall, and Floyd and Motley, share an office` and `… each sourceUrl is the directory page's <slug>.php, Dimmit's being dimmitt.php`. Handoff: Motley's page has an empty "Website:" line (QA read it, below), and the Dimmit spelling and the district names are recorded for the analyst. Every county has a district on the Comptroller's site. One county's address has a formatting fault: D02-1 (minor). It doesn't break this criterion: the value is the Comptroller's mailing address, not empty, "N/A" or made up, only joined with a space instead of ", ". | PASS |
| 4 | Manual check with network access, 2026-11-29 about 20:15 UTC. QA downloaded the 5 named counties' pages and 7 more with `curl` into a scratch folder outside the repository, printed each page's district column as plain text with QA's own script (not the developer's), and compared it by eye with the file. All 12 match (table below). QA also wrote a second, independent extractor and ran it over all 254 pages that `fetch_counties.dart` saved: 0 differences in phone, website, mailing address and district name. It uses the same `<br>` split pattern as the build script, so it misses D02-1's case, which QA's AC3 tests found. The 12 checked counties' values are pinned in `QA S02-1 AC4: the counties checked against the Comptroller's pages on 2026-11-29 keep those values`. | PASS |
| 5 | The developer's 12 tests in the `S02-1 AC5` group, covering every listed problem with the code or index in the message. QA: `QA S02-1 AC5: an error in the last county of the bundled file names 48507 and index 253` (phone, website, address, district name, a duplicate name, a bad due date and a duplicate of the first code), `… websites with whitespace anywhere, no host, or another type are refused` (tab, newline, a leading or trailing space, a no-break space, "https://", "http:///path", `javascript:`, a number, a bool, a list), `… phones with padding, a newline, a loose extension or another type are refused`, `… addresses, names and district names that are padded, placeholders or another type are refused`, `… FIPS codes with spaces or outside 48001-48507 are refused, naming the value or index` (48001 and 48507 accepted), `… a suggestedReportDue that is not {month, day} integers naming a real day is refused` ((1, 31), (12, 31), (4, 30), (2, 29) accepted; a missing field is null) and `… a source.url that only looks like the Comptroller's, or a source name that is padded, is refused` (no trailing slash, `@evil.example`, upper-case scheme, `www.`). | PASS |
| 6 | The developer's 5 `S02-1 AC6` tests. QA: `QA S02-1 AC6: every prefix of every word of every county matches the independent oracle` (every distinct prefix, 1,284 queries, compared with a separate word-splitting implementation; each also upper case with padding, with " County" and with a trailing space), `… names that share a start, Mc, El, La and two-word counties` ("mc", "el", "la", "de", "san a", "jim   hogg", a tab, "Jim Hogg County", "smith county", "oak", "green", "river", "zz", "llano co") and `… "" and blank text give all 254 sorted ignoring case, each once` (also a tab and a newline; Delta, DeWitt, Dickens and Van Zandt, Victoria in order). | PASS |
| 7 | `S02-1 AC7: matchCounty, byFips and displayName`. QA: `QA S02-1 AC7: every county is found by its name and its display name, in any case and with padding` (all 254, six forms each; `byFips` of each code; every `displayName` is "<name> County") and `… near misses give null` ("De Witt", "Llano Countys", "Llano County County", "county", "Dimmitt", padded and short codes). | PASS |
| 8 | `S02-1 AC8: countyDirectoryProvider loads the bundled file through rootBundle` and `S02-1 AC8: a malformed asset gives AsyncError at once, without retries`. QA: `QA S02-1 AC8: under a ProviderScope the bundled directory loads and a screen sees 254 counties` (a widget shows "254 counties; Llano County; 4 San"; the data equals the file on disk), `… a full-size asset with one bad county far down the file errors at once, naming it, with one request` (a 107 KB asset with Zavala's phone broken: `FormatException` naming "48507", index 253 and "phone" in under 2 seconds, `isLoading` false, the asset requested once after 800 ms real time and a minute of fake time) and `… a truncated asset (not JSON) gives AsyncError with a FormatException`. `county_directory_provider.dart` has `retry: (_, _) => null` (read). | PASS |

### Spot check against the Comptroller's county pages

Each page is `https://comptroller.texas.gov/taxes/property-tax/county-directory/<slug>.php`.
QA fetched them with `curl` on 2026-11-29 (HTTP 200 for each) and read the
"Appraisal District" column. The page's phone is `ddd-ddd-dddd`; the file's
is the notes' `(ddd) ddd-dddd`. The district name is the page's
description, "<County> Appraisal District information." (observation 1).

| County (slug) | Page: phone, website link, mailing address | File | Match |
| --- | --- | --- | --- |
| Llano (`llano`) | 325-247-3065; `http://www.llanocad.net`; 103 E. Sandstone St. / Llano, TX 78643-2039 | Llano Appraisal District; same website; (325) 247-3065; "103 E. Sandstone St., Llano, TX 78643-2039" | Yes |
| Harris (`harris`) | 713-957-7800; `http://www.hcad.org/`; P.O. Box 924208 / Houston, TX 77292-4208 (street: 13013 Northwest Frwy.) | Harris Appraisal District; same; (713) 957-7800; the P.O. Box | Yes |
| Loving (`loving`) | 432-377-2201; `http://www.lovingcad.org`; P.O. Box 352 / Mentone, TX 79754-0352 | Loving Appraisal District; same; (432) 377-2201; the P.O. Box | Yes |
| El Paso (`elpaso`) | 915-780-2131; `http://www.epcad.org/`; 5801 Trowbridge Dr. / El Paso, TX 79925-3345. Description: "Appraisal District information." | El Paso Appraisal District (built from the heading); same; (915) 780-2131; same address | Yes |
| DeWitt (`dewitt`) | 361-275-5753; `http://www.dewittcad.org/`; 103 E. Bailey St. / Cuero, TX 77954-2400 | DeWitt Appraisal District; same; (361) 275-5753; same | Yes |
| Dimmit (`dimmitt`) | Heading, title and description "Dimmit"; 830-876-3420; `http://www.dimmit-cad.org/`; 203 W Houston St. / Carrizo Springs, TX 78834 | Dimmit Appraisal District; same; (830) 876-3420; same; `sourceUrl` …/dimmitt.php | Yes |
| Motley (`motley`) | 806-983-5256; "Website:" empty; P.O. Box 249 / Floydada, TX 79235-0249 (Floyd's office) | Motley Appraisal District; `null`; (806) 983-5256; same | Yes |
| Somervell (`somervell`) | No "Appraisal District" heading; first column: 254-897-4094; `http://www.somervellcad.net`; 112 Allen Dr. / Glen Rose, TX 76043-4526 | Somervell Appraisal District; same; (254) 897-4094; same | Yes |
| Sabine (`sabine`) | 409-787-2777; link text "Sabine County Appraisal District", `href` `https://www.southwestdatasolution.com/webindex.aspx?dbkey=SABINECAD`; P.O. Box 137 / Hemphill, TX 75948-0137 | Sabine Appraisal District; the `href`; (409) 787-2777; the P.O. Box | Yes |
| Travis (`travis`) | 512-834-9317; `http://www.traviscad.org/`; P.O. Box 149012 / Austin, TX 78714-9012 | Travis Appraisal District; same; (512) 834-9317; the P.O. Box | Yes |
| Montague (`montague`) | 940-894-6011; `href` `https://iswdataclient.azurewebsites.net/webindex.aspx?dbkey=montaguecad&time=202105131421006`; P.O. Box 121 / Montague, TX 76251-0121 | Montague Appraisal District; the `href` (entity decoded); (940) 894-6011; the P.O. Box | Yes |
| Potter (`potter`) | 806-358-1601; `http://www.prad.org/`; P.O. Box 7190 / Amarillo, TX 79114-7190 (Randall's file entry is the same office) | Potter Appraisal District; same; (806) 358-1601; the P.O. Box | Yes |

Also checked on the directory page: it links exactly 254 county pages,
numbered 001 to 254. Each slug is a county's `sourceUrl`, and each link's
name equals the file's name apart from "064 Dimmitt".

### Rebuild scripts (`tool/counties`)

- Read `fetch_counties.dart`, `build_counties.dart` and `texas_fips.dart`.
  Both scripts import only `dart:` libraries (plus the app's parser by
  relative path, and `texas_fips.dart`). They don't run anything from the
  pages:
  - `fetch_counties.dart` saves only pages whose slug matches `[a-z]+`, so a
    page can't choose a file name outside the folder. It downloads only
    under the directory's own address, doesn't follow redirects and treats
    non-200 as an error.
  - `build_counties.dart` reads the pages as text and extracts with regular
    expressions. It stops without writing when the page count isn't 254, a
    page has no heading or district column, a name doesn't match the FIPS
    list, a phone isn't 10 digits or a website has a space. Its output must
    pass `parseCountyDirectory`.
  - `pure_dart_parsers_test.dart` keeps the parser `dart:`-only, so
    `dart run` works outside Flutter.
- Ran from the worktree root, with the folder in QA's scratch area outside
  the repository:
  - `dart run tool/counties/fetch_counties.dart <folder>`: "Directory page
    lists 254 counties." and "Saved 254 county pages … (2026-11-29)".
  - `dart run tool/counties/build_counties.dart <folder> --updated=2026-11-29 --out=<scratch>/counties.json`:
    exit 0. Its summary matches the handoff: 253 websites (232 http, 21
    https, 0 needed `https://` added), Motley's missing website, the
    Potter–Randall and Floyd–Motley shared values, the "Last Updated" years
    and the 5 notes (Dimmitt, El Paso, Palo Pinto, Sabine, Somervell).
  - `cmp` of the output with `app/assets/catalog/counties.json`: identical
    (SHA-256 `a5c91e8a…f816` for both), from pages QA fetched itself.
- With the one-line fix proposed for D02-1 (`<br\s*/?\s*>`), the same pages
  give a file that differs in exactly one line, Terrell's address.

### Open points for the owner and analyst (observations, not defects)

The developer's points, which QA confirmed on the pages. None fails a
criterion.

1. **District names.** The county pages show no district name of their
   own. The only one is the page's `<meta name="description">`, "<County>
   Appraisal District information.", so every `name` is "<County>
   Appraisal District". Many districts call themselves something else
   (Harris's website is hcad.org, "Harris Central Appraisal District").
   For El Paso the description is just "Appraisal District
   information.", and the name was built from the heading the same way.
   Does the owner accept this naming, or is there a Comptroller source with
   the districts' own names?
2. **Dimmit.** The directory's list links "064 Dimmitt" (`dimmitt.php`),
   but that page's heading, title and description say "Dimmit", as the
   notes do. The file says "Dimmit" with `sourceUrl` …/dimmitt.php.
3. **Shared offices.** Potter and Randall list the same website, phone and
   Amarillo address (one district, prad.org). Floyd and Motley list the same
   phone and Floydada address. Motley's page has no website, though Floyd's
   has `http://www.floydcad.org`. Each county keeps its own "<County>
   Appraisal District" name for the same office. S02-6 and S03-1 may want to
   say that one district serves both counties.
4. **Search-portal websites.** Montague, Palo Pinto and Sabine link to
   third-party property-search pages, kept as the directory gives them:
   - Montague: `iswdataclient.azurewebsites.net/webindex.aspx?dbkey=montaguecad&time=202105131421006`,
     with a 2021 timestamp in the query;
   - Palo Pinto: an Azure Front Door host, `azurefrontdoor-gwbqhvc2fyhaghgf.z01.azurefd.net`;
   - Sabine: `www.southwestdatasolution.com/webindex.aspx?dbkey=SABINECAD`.

   These look more likely to change than a district's own domain. CAD-4's
   refresh would pick up a change.
5. **Somervell** has no "Appraisal District" heading. QA read its page: the
   first column has the district's chief appraiser, phone, website and
   addresses, as on the other pages.

## S02-4 "Learn more" links in the catalog picker and practice editor

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | `S02-4 AC1: practices with links have an info button "Learn more about <name>", beside "Added"` and `S02-4 AC1, AC2: one link opens at once, and the editor doesn't open`. QA: `QA S02-4 AC1: the info button of an "Added" practice opens neither the editor nor a second copy` (the link opens, the picker stays, and the draft still has its one practice) and the two `QA S02-4 AC1 AC7: a long practice name and 100-character link titles fit …` tests (at 320 dp the button is at least 48 x 48, inside its row and on screen, right of "Added", and the long name ends before "Added"). Also `QA S02-4 (today's data): the bundled catalog has no links, so there is no info button and no "Learn more" section`, which matches the handoff for today's `practices.json`. | PASS |
| 2 | `S02-4 AC2: two links show a sheet "Learn more about <name>"; tapping one opens it` (title, each link's title with "tpwd.texas.gov", file order, the tapped link opened, the sheet closed). QA: `QA S02-4 AC2: three links are listed in file order; Back and a tap outside close the sheet and open nothing` (no check, no launch, no snackbar) and `QA S02-4 AC5: online, a link from the sheet launches once in an external app, after the sheet closes`. Read `learn_more.dart`: the subtitle is the URL's host, which `parseCatalog` limits to `tpwd.texas.gov` (every URL must start with `https://tpwd.texas.gov/`). | PASS |
| 3 | `S02-4 AC3: a new practice from the catalog lists its links under "Learn more"`, `… a saved catalog practice shows "Learn more" above "Delete practice"`, `… a custom practice, or a key the catalog doesn't have, shows no section` and `… while the catalog is loading or has failed, the section is hidden`. QA: `QA S02-4 AC3: tapping a link in the editor keeps the unsaved form, stays on the editor and saves nothing` (typed description and location kept, nothing stored until Save, then saved with `catalogKey` "prescribed_burning"). Read `practice_editor_screen.dart`: the section takes the saved practice's `catalogKey`, or the catalog entry's key for a new one, and sits just before the `Delete practice` button. | PASS |
| 4 | `S02-4 AC4: offline, nothing is launched; "Copy link" copies the URL`, `S02-4 AC4: offline from the editor and the sheet shows the same message` and the unit test `S02-4 AC4: offline, nothing is launched`. QA: `QA S02-4 AC4: offline in the editor, "Copy link" copies the full URL with its #page part` (the clipboard gets `…/guide.pdf#page=14`; "Link copied" replaces the offline message) and `QA S02-4 AC4 AC5: the check runs on every tap: offline twice shows one message, and back online the link opens`. The texts in `LinkMessages` are the criterion's, word for word (read). | PASS |
| 5 | `S02-4 AC5: online, the link opens in the browser (externalApplication)`, `S02-4 AC5: a link no app can launch says "No app on this phone can open web links."` (a `false` result and a `PlatformException`) and the three unit tests in `link_opener_test.dart`. QA: `QA S02-4 AC5 AC6: the app opens links with HttpNetworkCheck (5 s) and launchUrl in an external app` (the real providers: `HttpNetworkCheck` with 5 s, `BrowserLinkOpener` with that check and `urlLauncherProvider`; an overridden launcher gets `LaunchMode.externalApplication`) and `QA S02-4 AC5: online, a link from the sheet launches …` (also "No app" from the sheet, shown on the picker with the sheet gone). | PASS |
| 6 | The developer's 7 tests in `network_check_test.dart`: a local `HttpServer` answering 404, 503 or a redirect (one `HEAD /`, not followed), a slow answer within the limit, a closed port, a silent socket with a 300 ms limit and a URL with no host. QA: `QA S02-4 AC6: with the default limit, a host that never answers is offline after about 5 seconds` (between 5.0 and 6.5 s, default constructor), `… with the default limit, an answer after 4 seconds still means online`, `… a host that drops the connection without answering is offline` (well before the limit), `… a TLS failure (https to a plain HTTP server) is offline, not an exception`, `QA S02-4 AC6 (NFR-7): only the origin is sent: no path, query, fragment or user info` (`HEAD /`, the host and port, no `Authorization`, no cookie, no body) and `… each check sends exactly one request, and checks do not share state`. | PASS |
| 7 | `S02-4 AC7: the picker, the links sheet and the editor with links meet the tap-target and contrast guidelines (light)` and `(dark)`. QA: `QA S02-4 AC1 AC7: a long practice name and 100-character link titles fit the picker and the sheet at 320 dp and the editor at 400 dp (light)` and `(dark)`. Both guidelines pass on all three screens, and nothing overflows. Each link row is at least 48 dp high, and the 100-character title wraps. The editor is checked at 400 dp because of a test-font artifact in S01-9's Frequency dropdown (observation 14). | PASS |
| 8 | Needs a phone: airplane mode and a real browser can't be shown in a widget test. AC4 and AC5 cover the same paths with fakes, and AC6 covers the real check against local sockets. It can only be done once S02-3 puts real links in `practices.json`: today the app shows no "Learn more" button (checked by `QA S02-4 (today's data) …`). Steps are in "Owner's device checklist" below. | Needs device |

## CI change `fed8c53` (`.github/workflows/ci.yml`)

Reviewed by reading the file and `git show fed8c53 -- .github/workflows/ci.yml`.
The `build` job is unchanged. The `release` job gets two steps before the
release action, and the action gets `name` and `body_path`.

| Check | Evidence | Result |
| --- | --- | --- |
| The checkout runs nothing and keeps no token | The new `actions/checkout@v4` step has `path: src`, `sparse-checkout: docs/releases` and `persist-credentials: false`, so the job's write token isn't written to `src/.git/config`, and no later step can push with it. The job still runs no repository code, pub package or build script. Its steps are, in order: `download-artifact`, `mv`, `checkout`, a shell step that tests whether a file exists and writes one output line, then the release action. The notes file is only read as text, as the release body. In the default cone mode, git also checks out the repository root's own files (`CLAUDE.md`, `.gitignore`) beside `docs/releases/`. Nothing runs them, so this is harmless; "only docs/releases" is true of the folders. | PASS |
| The tag can't inject code | The tag reaches the shell only as `"src/docs/releases/${GITHUB_REF_NAME}.md"`, an environment variable in double quotes, and `echo "path=$file" >> "$GITHUB_OUTPUT"`. Git ref names can't contain a space, a newline or another control character, so a tag can't add a second output line. `${{ github.ref_name }}` and `${{ steps.notes.outputs.path }}` appear only in `with:` inputs (`tag_name`, `name`, `body_path`, `files`), which are not shell. | PASS |
| The notes are used when present, and the release still works without them | When `docs/releases/<tag>.md` exists at the tagged commit, `path` is `src/docs/releases/<tag>.md`, relative to the workspace, where the action runs. When it doesn't, the step logs "No …; the release is published without notes." and sets no output, so `body_path` is empty. QA read the pinned action's source at `3bb12739…` (`src/util.ts`, `releaseBody`): an empty `body_path` falls back to `body`, which isn't set, and on an update an empty body keeps the existing one (`workflowBody \|\| existingReleaseBody` in `src/github.ts`). `docs/releases/v0.1.0.md` exists in `5d32b0f`. `download-artifact` writes `apk/` and checkout writes `src/`, so they don't overlap. | PASS |
| The first release with notes | Whether a tag run publishes the notes can only be seen on GitHub. The main session checks it at the next release (`v0.2.0`): both jobs green, a Release named for the tag, the APK attached and the description equal to `docs/releases/v0.2.0.md`. | Needs GitHub |

Notes (not defects):

- `v0.1.0` won't get its notes from this job. `git ls-remote --tags origin`
  shows `refs/tags/v0.1.0` at `5aad643`, which is older than `bfa01f8`
  (the notes) and `fed8c53` (this change). A tag run uses the workflow and
  files of the tagged commit, so re-running the `v0.1.0` run won't add
  them either. To show them on the existing `v0.1.0` Release, paste
  `docs/releases/v0.1.0.md` into it by hand. (The local `v0.1.0` is an
  annotated tag object, `cee1f86`; the remote one points straight at the
  commit. Both name `5aad643`.)
- The notes are read from the tagged commit, so they must be committed
  before the tag is pushed. CLAUDE.md's new release steps (notes, then
  merge, then the owner pushes the tag) do this.
- As noted in Sprint 1, `checkout@v4` and `download-artifact@v4` in the
  write job are on major tags, while the release action is pinned by SHA.
  `checkout` now runs in the write job too, with the write token available
  to it for the fetch. Pinning both by SHA would be consistent.

## S02-2 and S02-3: code review only

Not verified (both `In progress`). From reading the code, for the
developer:

- `ecoregion_data.dart`: the check that a verified value is inside its
  ecoregion's `minimumAcresRange` only runs for per-ecoregion values. A
  whole-county value (`ecoregion: null`) in a county with a single
  ecoregion that has a range isn't checked. The notes say "set `verified`
  false on any county value outside it".
- `minimumAcresFor(fips)` with no ecoregion returns the per-ecoregion
  value when all of them are equal. It also does this when the county has
  more ecoregions than values. For example, with A at 14 acres and B unknown,
  it returns 14 for the whole county. AC8's wording allows it, but the
  analyst may want `needsEcoregion` in that case.
- `tool/catalog/check_links.dart`: QA ran it. It prints "No reference URLs
  in app/assets/catalog/practices.json." and exits 1, as the handoff says.
  It checks `Uri.parse(url).removeFragment()`, and `Uri.parse`
  percent-encodes some characters (e.g. `[` as `%5B`, a lone `%` as `%25`).
  So the checked address can differ from the file's text, though it is the
  same `Uri` the app opens. A 200 that also has a `Location` header is
  counted as a failure, which is the safe side.
- `parseCatalog`'s `references`: QA found no URL that passes the parser
  (`https://tpwd.texas.gov/` prefix, no whitespace) and makes
  `CatalogReference.uri` throw. `Uri.parse` accepted `%zz`, `[x]`, `|`,
  `"`, `<>`, `{}`, a backtick, `é` and a second `#`. So the sheet's
  `reference.uri.host` can't crash a build.
- `ecoregion_data_provider.dart` waits for `countyDirectoryProvider`, so it
  inherits the 50 KB `rootBundle` isolate behaviour. AC9's widget test on
  the bundled file will need `tester.runAsync` too.

## Defects

### D02-1 Terrell's mailing address lines are joined by a space instead of ", "

- **Open.** Story: S02-1. Severity: **minor**. It is non-blocking because no
  S02-1 criterion fails: the value is the Comptroller's mailing address,
  only formatted differently from the other 253, and Terrell is not one of
  AC4's five counties.
- Steps: read Terrell (48443) in `app/assets/catalog/counties.json`, or run
  the failing test
  `flutter test --run-skipped --plain-name D02-1 test/core/catalog/county_directory_qa_test.dart`.
- Failing test: `QA S02-1 D02-1: every address has its lines joined by ", "
  (a street or box line, the city, then TX and the ZIP)` in
  `app/test/core/catalog/county_directory_qa_test.dart`, skipped with the
  defect ID. With `--run-skipped` it fails with `Expected: empty`,
  `Actual: ['Terrell (48443): P.O. Box 747 Sanderson, TX 79848-0747']`.
- Expected: "P.O. Box 747, Sanderson, TX 79848-0747", like every other
  county (the handoff: "the address's lines joined by ', '"). It is the
  address S03-1 will show for mailing the annual report.
- Actual: "P.O. Box 747 Sanderson, TX 79848-0747".
- Cause: Terrell's page breaks the line with a tag split over two lines,
  `<br /` newline `>`. `build_counties.dart` splits the mailing address on
  `RegExp(r'<br\s*/?>')`, which needs the `>` right after the optional `/`,
  so it doesn't split there. `cleanText` then removes the tag as a space. A
  scan of all 254 saved pages found no other `<br>` variant in any
  district's mailing address.
- Suggested fix, for the developer: split on `RegExp(r'<br\s*/?\s*>')` (or
  `<br\b[^>]*>`), rebuild, and un-skip the test. QA ran the build script
  with that one change on the same pages, and the output differed from
  today's file only in Terrell's address. The script could also stop, or
  add a note, when a mailing address has only one line.

## Observations (not defects)

Observations 1 to 5 are S02-1's open points for the owner, above.

6. **S02-1, toll-free numbers.** Five districts also list a toll-free
   number: Brazoria 888-723-2223, Chambers 888-267-3795, Ellis
   866-348-3552, Lamb 800-748-8782 and Milam 800-772-4457. The file keeps
   only the "Phone" line, as the notes ask.
7. **S02-1, stale pages.** The pages' own "Last Updated" dates for the
   district column run from 2013 to 2026, and 21 are before 2021 (the
   handoff lists them by year). The data is only as fresh as the
   Comptroller's pages. CAD-4 (Next) is the refresh.
8. **S02-1, `search("")`** returns the directory's cached, unmodifiable
   sorted list. Any other query returns a new, modifiable list. A caller
   that sorts or edits the result in place would throw only for "".
   Harmless today; S02-6 should treat the result as read-only.
9. **S02-1, `matchCounty("county")`** and `search("county")` give nothing,
   because only a trailing " county" (with its space) is removed. That
   seems right, since no county name contains the word.
10. **S02-1 and S03-1, http websites.** 232 of the 253 websites are
    `http://`. `launchUrl` with `externalApplication` opens them. The
    manifest's new `<queries>` entry covers only `https`. If S03-1 ever
    calls `canLaunchUrl` for a district website, it needs an `http` entry
    too.
11. **S02-4 and S03-1, other schemes.** `HttpNetworkCheck.isOnline` throws
    an `ArgumentError` ("Unsupported scheme 'ftp'") instead of returning
    false for a URL with a host and a non-HTTP scheme. `on Exception`
    doesn't catch an `Error`; QA probed it with the same `HttpClient` call.
    No such URL can reach it today: references must start with
    `https://tpwd.texas.gov/`, and the directory's websites are http or
    https. S03-1 should keep it that way.
12. **S02-4, proxies.** `HttpClient` takes its proxy only from environment
    variables (QA confirmed it uses this session's `HTTPS_PROXY`). On
    Android there are none, so a phone on a network that only allows a
    configured Wi-Fi proxy would be told it is offline. Rare for this app's
    users.
13. **S02-4, double taps.** Two quick taps on a one-link button, or a link
    row, run two checks and could launch the browser twice. Nothing
    guards against it. Taps that are each allowed to finish show one
    message, as `QA S02-4 AC4 AC5: the check runs on every tap …` shows.
14. **S01-9, editor width in widget tests.** In the test font, where every
    glyph is 1 em wide, the practice editor's Frequency dropdown overflows
    below about 400 dp. QA's throwaway probe showed 35 px at 360 dp and
    75 px at 320 dp, the same with or without links and for a custom
    practice. With the longest item, "Set number of times", the dropdown's
    row needs about 307 px there, against 272 px inside the field at
    360 dp. With Roboto at normal size the text is roughly half as wide,
    so this is most likely a test-font artifact, not a phone bug. Flutter's `DropdownButtonFormField`
    sizes to its widest item unless `isExpanded` is set, though, so it
    could overflow on a narrow phone at the largest font size. The device
    checklist below has a step for it. S02-7 rewrites the editor's fields
    and could set `isExpanded: true`.
15. **S02-4, the `INTERNET` permission** is now in the main manifest
    (release builds). Its only use in `app/lib/` is `HttpNetworkCheck`,
    which only runs when a link is tapped (read: `linkOpenerProvider` is
    used only by `openLink`, which only "Learn more" calls).

## Edge cases probed

| Area | Covered by |
| --- | --- |
| Every county, every field | the AC3 QA tests over all 254, the independent 254-page diff (AC4) and the `<br>` scan (D02-1) |
| First and last county (48001, 48507), errors deep in the file | `QA S02-1 AC5: FIPS codes …` (48001, 48507 accepted) and `QA S02-1 AC5: an error in the last county of the bundled file …` |
| Missing fields, nulls, placeholders, padding, whitespace and wrong types | the five `QA S02-1 AC5` field tests |
| Year boundaries and leap days in dates | `QA S02-1 AC1: retrievedOn equal to updated …` (2028-02-29, 2026-02-29, Nov 31, month 00) and the `suggestedReportDue` test (Feb 29, Dec 31, Jun 31, month 0 and 13) |
| Shared offices and the spelling difference | `QA S02-1 AC3: only Potter and Randall, and Floyd and Motley, share an office`, `… each sourceUrl is …, Dimmit's being dimmitt.php`, `QA S02-1 AC7: near misses give null` ("Dimmitt") |
| Search: prefixes, multi-word names, Mc and El/La ordering, blank text | the three `QA S02-1 AC6` tests (1,284 queries against an oracle) |
| Large asset in a widget test, and no retries | the three `QA S02-1 AC8` tests |
| Very long names | `QA S02-4 AC1 AC7: …` (an 84-character practice name, a 100-character title made of one word and a 95-character title; the picker and the sheet at 320 dp and the editor at 400 dp, in both themes) |
| One, two and three links | `S02-4 AC1, AC2`, `S02-4 AC2` and `QA S02-4 AC2: three links …` |
| No links (today's data) | `QA S02-4 (today's data) …` |
| Offline, back online, and repeated taps | `QA S02-4 AC4 AC5: the check runs on every tap …` |
| A link with a `#page=` fragment | `QA S02-4 AC4: offline in the editor, "Copy link" copies the full URL with its #page part` and `QA S02-4 AC3: tapping a link in the editor …` |
| Back and barrier taps on the sheet | `QA S02-4 AC2: … Back and a tap outside close the sheet and open nothing` |
| Unsaved editor changes around a link | `QA S02-4 AC3: tapping a link in the editor keeps the unsaved form …` |
| Network check: slow, silent, dropped, TLS failure, user info, the 5-second limit | the six `QA S02-4 AC6` unit tests |

## Review of the diff

`git diff fed8c53 5d32b0f -- app tool .github`: 33 files under `app/` and
`tool/`. `.github/` is unchanged after `fed8c53`, which was reviewed above.

- Packages: `pubspec.yaml` adds only `url_launcher: ^6.3.3`, which
  CLAUDE.md approves. `pubspec.lock` adds `url_launcher` and its platform
  packages and nothing else.
- Android: `INTERNET` and a `<queries>` entry for `VIEW` `https` (read; see
  observations 10 and 15).
- Network use in `app/lib/`: only `HttpNetworkCheck` (`dart:io`
  `HttpClient`, one `HEAD` to the origin) and `launchUrl`, both behind
  providers, and both reached only from a "Learn more" tap. The offline
  core (database, catalog and directory loading, the import wizard) needs
  no network. The county directory and ecoregion providers read bundled
  assets.
- Secrets: `git grep` for Google API keys, OAuth client ids,
  `client_secret`, PEM headers and GitHub, AWS and OpenAI-style tokens finds
  nothing outside the Sprint 1 report's own description of that search. No
  new keystore, `.env` or key file. The scripts' user agents are generic.
- No `TODO`, `FIXME` or `print` in `app/lib/`. The scripts in `tool/` print
  by design.
- Dead code: `countyDirectoryProvider`, `ecoregionDataProvider` and
  `MonthDay` aren't used by a screen yet. S02-6, S02-8 and S02-5 will use
  them (handoffs). `normalizeCountyText` is public for the build script.
- Generated code: after build_runner the tree is clean.

## Owner's device checklist for S02-4 AC8

This can only be done once S02-3 adds TPWD links to `practices.json`.
Until then the app shows no "Learn more" button. Record pass or fail for
each step, the phone model, the Android version and the commit the APK was
built from.

| Record | Value |
| --- | --- |
| Phone model | |
| Android version | |
| Commit the APK was built from | |
| Date | |

1. Install the debug APK. Open a property with an import draft at step 4
   ("Practices") and tap "Add from catalog". Pick an activity with a
   practice that has links. Expect an info (i) button on that practice's
   row, after "Added" if it is already in the plan.
2. Turn on airplane mode. Tap the (i) button (or a link in the sheet when
   there are several). Expect no browser, and the message "You're offline.
   Connect to the internet to open this link." with "Copy link".
3. Tap "Copy link". Expect "Link copied". Paste somewhere to see the TPWD
   address.
4. Turn airplane mode off and wait for a connection. Tap the same link.
   Expect the TPWD page to open in the browser. Press Back to return to the
   app, which should still be on the picker.
5. Open the practice (tap its row). Expect a "Learn more" section with the
   same links, above "Delete practice" for a saved one. With airplane mode
   on and then off, repeat steps 2 and 4 from there. Any text typed in the
   form should still be there afterwards.
6. Observation 14: in Android's display settings, set the largest font
   size. Open the practice editor and check that the "Frequency" field
   shows "Set number of times" without being cut off.

## Sprint 2 status after round 1

| Story | Status | Criteria | Open items |
| --- | --- | --- | --- |
| S02-1 County directory | Done | 8 PASS | D02-1 (minor, open) |
| S02-2 Ecoregions, county ecoregions and minimum acreage | In progress | not verified | waiting on tpwd.texas.gov |
| S02-3 Starter catalog check and reference links | In progress | not verified | waiting on tpwd.texas.gov |
| S02-4 "Learn more" links | Done | 7 PASS, 1 Needs device | AC8 on the owner's checklist, after S02-3 |

| Defect | Story | Severity | Status |
| --- | --- | --- | --- |
| D02-1 Terrell's mailing address lines are joined by a space | S02-1 | minor | Open |
