# Texas Wildlife Management Plan Tracker — Requirements

Exported from the requirements doc (source of truth: https://claude.ai/artifact/GbqkLzZEy7mDnzU7b36Ae6). Re-export when the doc changes.

## Overview and goals

The app lets a Texas landowner import their wildlife management plan, log the work done against it, and produce a year-end PDF that proves it. It runs on Android first from a cross-platform codebase, works without signal, and keeps its data in a Google Drive folder that can be shared with a spouse or co-owner.

**Goals**

1. Turn any plan (TPWD form or consultant-written; a document, photos of its pages, or both) into a structured, editable plan with a guided import. AI extraction comes in a later release.
2. Log an activity in the field in under a minute: date, practice, quantity, location, photos.
3. Show progress at a glance: planned practices done, quantities against targets, and whether at least 3 of the 7 qualifying activities are met this year.
4. Remind the user when seasonal work is due.
5. Store everything in Google Drive, shareable with other Google accounts, with files that are usable without the app.
6. Produce a year-end PDF report with photos as evidence.

**Not in scope for v1:** filing with the appraisal district electronically, tax or legal advice, bulk game-camera ingestion, and an iOS release (the codebase keeps iOS possible).

**Success criteria**

- A full year of work on one property can be logged and reported without leaving the app.
- A typical plan can be entered with the guided import in under 30 minutes.
- Every core action works offline, and changes sync within a minute of reconnecting.
- Someone with only the Drive folder and no app can see what was done: a spreadsheet of entries, the photos and the reports.

## Domain background

To keep wildlife-use valuation, a landowner must complete at least one practice in at least 3 of the 7 wildlife management activities every year. Each practice must meet the intensity TPWD sets for the property's ecoregion. The app's progress model is built on that rule.

- **The plan** is filed on TPWD form [PWD 885-W7000](https://tpwd.texas.gov/publications/pwdforms/media/pwd_885_w7000_open_space_agric_valuation_wildlife_mgmt_plan.pdf) with the county chief appraiser, not with TPWD.
- **Annual report:** the chief appraiser *may* require one on TPWD's form ([PWD 888-W7000](https://tpwd.texas.gov/publications/pwdforms/media/pwd_888_w7000_wildlife_management_appraisal_report.pdf)) describing how the plan was carried out. Whether it is required, and when it is due, varies by appraisal district.
- **Intensity standards** come from TPWD's Comprehensive Wildlife Management Planning Guidelines, one set per ecoregion ([TPWD](https://tpwd.texas.gov/landwater/land/private/agricultural_land/)).
- **Governing rules:** 34 TAC §§9.2001–9.2005, explained in the Comptroller's [Guidelines for Qualification of Agricultural Land in Wildlife Management Use](https://comptroller.texas.gov/taxes/property-tax/docs/96-354.pdf) (updated July 2023).

The app ships with a starter catalog of practices under each activity. The draft below follows TPWD's categories. Its wording must be checked against the current TPWD guidelines before release.

| Activity | Example practices in the starter catalog |
| --- | --- |
| Habitat control | Grazing management, prescribed burning, range reseeding, brush management, forest management, riparian and wetland management, protecting habitat for species of concern, controlling exotic or invasive species, wildlife restoration |
| Erosion control | Pond construction, gully shaping, revegetating stream, pond or wetland banks, planting critical areas, dike or levee management, water diversion |
| Predator control | Coyote and other predator management, feral hog control, fire ant control, cowbird control, grackle, starling and house sparrow control |
| Supplemental water | Wildlife troughs and drinkers, well or windmill overflow, marsh or wetland development, spring development, pond and tank improvements |
| Supplemental food | Food plots, feeders and mineral supplements, managing tame pasture, old fields and cropland, grazing, burning or reseeding for forage |
| Supplemental shelter | Nest boxes, brush piles and slash, fence-line management, managing hay meadows and pasture for cover, half-cutting trees or shrubs, planting woody cover, keeping snags |
| Census counts | Spotlight counts, incidental observations, stand counts, aerial counts, track counts and scent stations, daylight herd composition counts, harvest records, browse surveys, nongame and protected species surveys, game-camera surveys |

The catalog is stored as data, not code, so it can be corrected without an app release. The links above came from web search and could not be opened from this session, so check them before relying on them.

## Users, roles and sharing

Each property is its own shared workspace. Whoever creates it is the Owner and can invite any Google account as an Editor or Viewer.

| Role | Can do |
| --- | --- |
| Owner | Everything, plus invite or remove members, replace the plan, delete the property |
| Editor | Log work, census counts and photos; edit map pins; generate reports |
| Viewer | See everything and export reports |

Drive permissions enforce read versus write access. Owner-only actions are enforced by the app.

| ID | Requirement | Release |
| --- | --- | --- |
| USR-1 | A user can create any number of properties, each with its own plan, logs, map and Drive folder. | MVP |
| USR-2 | The home screen has a property switcher and opens the last-used property. | MVP |
| USR-3 | The app works fully without signing in (local-only mode). Signing in with Google turns on sync. | MVP |
| USR-4 | The Owner invites people by Google account email and picks a role. The invite shares the property's Drive folder. | Next |
| USR-5 | A user can belong to properties owned by other people, such as a consultant managing several clients' tracts. | Next |
| USR-6 | Every record stores who created it and who last changed it, and shows this on the entry. | MVP |
| USR-7 | Removing a member revokes their Drive access. Their past entries stay. | Next |

## Properties, plans and plan versions

A property has one active plan at a time. Once work has been logged, changing the plan creates a new version, and each log entry stays tied to the version in effect on its date.

| ID | Requirement | Release |
| --- | --- | --- |
| PLN-1 | A property stores its name, county, appraisal district, total acres, acres under wildlife valuation, ecoregion, appraisal account numbers (one or more), owners and an optional boundary. | MVP |
| PLN-2 | A plan stores its start year, end year (or ongoing), target species, preparer and chosen activities. Each practice under an activity has a description, planned amount and unit, area or location, timing window and frequency. | MVP |
| PLN-3 | The plan's attachments (documents and page photos, see IMP-1) are stored with each plan version and open in another app. | MVP |
| PLN-4 | A plan can be created with the guided import (source document attached) or from a blank template. | MVP |
| PLN-5 | A plan can be copied from another property as a starting point. | Next |
| PLN-6 | Plans repeat every year by default. A practice can be limited to specific years for multi-year plans. | MVP |
| PLN-7 | Every part of a saved plan can be edited: property details, plan years, target species, preparer, activities, practices and attachments. Before any work is logged, edits change the plan in place. After that, saving an edit creates a new version with an effective date and a change note. Leaving "Edit plan" with no changes offers to discard the draft, asking first. The new-version dialog warns, and never blocks, when the effective date falls in a year before the new version's plan years start: a Recommendation suggests Jan 1 of the start year (NFR-15). | MVP |
| PLN-8 | Each practice keeps a stable ID across versions, so work logged under an older version still counts when the practice carries over. | MVP |
| PLN-9 | Every log entry records the plan version in effect on its date. Older entries stay attached to their version. | MVP |
| PLN-10 | Version history shows each version's dates and note, plus what was added, removed or changed. | Next |
| PLN-11 | Work outside the plan can be logged as "unplanned" under any of the 7 activities. It is shown separately and flagged, since it may not count until the plan is amended. | MVP |
| PLN-12 | A plan that covers fewer than 4 of the 7 activities gets a warning on the plan and home screens, during import and while editing. With exactly 3, missing any one in a year drops the property below the minimum. With fewer than 3, the plan doesn't meet the minimum. Activities are counted, not practices, so two habitat practices count once. The warning is labeled a recommendation, links the 3-of-7 rule's source, and never blocks saving (NFR-15). | MVP |
| PLN-13 | "I prepared this plan myself" can be ticked instead of typing a preparer; the plan then shows the property's owners as the preparer. | MVP |
| PLN-14 | Wildlife acres can't exceed total acres, and total acres are required whenever wildlife acres are entered. These are data validations, so they block (NFR-15). Both are checked as the user types. | MVP |

**Mid-year changes:** a year's targets come from the version in effect at year end (or today, for the current year). Practices dropped earlier in that year appear as "retired" with the work logged against them.

## Plan import

Plans are entered through a guided import that needs no AI and works offline. AI extraction moves to a later release, when it can run through a server that holds the API key.

1. **Attach** the plan from the phone or Google Drive: documents, photos of its pages, or both. They are stored with the plan version and can be opened from any step.
2. **Property:** county from a searchable list (fills in the appraisal district), total and wildlife acres, ecoregion from TPWD's list, plan years, target species and preparer.
3. **Activities:** tick which of the 7 the plan covers. The app warns when fewer than 4 are ticked (PLN-12).
4. **Practices:** under each activity, pick practices from the catalog or type the plan's own wording, then set the amount, unit, timing window and frequency. Catalog defaults are filled in.
5. **Review** the summary and save it as version 1.

| ID | Requirement | Release |
| --- | --- | --- |
| IMP-1 | Attach the plan from the phone or Google Drive: documents (PDF, DOC, DOCX, ODT, RTF, TXT) and photos or scans of its pages (JPG, PNG, HEIC, TIFF), mixed in one list in page order that can be reordered. Up to 50 MB per file, and 100 files or 300 MB per plan version. Each attachment opens in another app. | MVP |
| IMP-2 | A step-by-step wizard: property, activities, practices, review. Progress is saved, so it can be finished later. | MVP |
| IMP-3 | Catalog defaults fill in the unit, timing window and frequency for each chosen practice. | MVP |
| IMP-4 | Practices missing from the catalog can be added in the plan's own words under the right activity. | MVP |
| IMP-5 | Keyword suggestions: the app extracts the document's text (on-device text recognition for scans) and suggests catalog practices whose keywords appear, with the page number. The user accepts or ignores each one. | Next |
| IMP-6 | If the plan is on TPWD's form (PWD 885-W7000), the app reads it from its Word file or its PDF, and from a scan or photo as unticked suggestions, and offers a draft to check. It says what reading is useful for and how well each kind of file works. | Next |
| IMP-7 | Importing a revised plan shows what changed and saves it as a new version. | Next |
| IMP-8 | AI extraction: Claude reads the document and fills the wizard with a draft, marking the source page and a confidence level on each field. The user still reviews every step. | Later |
| IMP-9 | AI extraction runs through a small server that holds the API key and limits use per Google account. No key ships in the app. | Later |
| IMP-10 | Each catalog practice links to TPWD reference material ("Learn more"), which opens in the browser when online. | MVP |

**Alternatives to Claude for the later AI step.** Other hosted models (OpenAI, Google Gemini) work the same way, with an API key and per-use billing, so they would need the server too. Google's Firebase AI Logic can call Gemini straight from the app, with Firebase App Check guarding against abuse, which would remove the need for our own server. On-device models such as Gemini Nano are free and offline, but only run on recent high-end phones and take inputs far shorter than a full plan. The choice can wait until AI import is scheduled.

## Activity logging and progress

A log entry records one piece of work. The progress view rolls entries up against the plan for the selected year in three ways: a checklist, amounts against targets, and the 3-of-7 indicator.

The home screen shows the 3-of-7 status, this month's scheduled work, overdue practices and recent entries.

| ID | Requirement | Release |
| --- | --- | --- |
| LOG-1 | Quick add from the home screen: pick a practice (recent ones first). The date defaults to today and the location to the phone's GPS. A basic entry takes 4 taps or fewer. | MVP |
| LOG-2 | Entry fields: date or date range, activity, practice, amount, location (pin or drawn area), hours worked, cost, receipt photo, who did it (a member or free text), notes and photos. | MVP |
| LOG-3 | Each practice has one unit from the plan (acres, miles, each, gallons, hours, head), and entries use that unit. | MVP |
| LOG-4 | Repeating work such as "fill feeders weekly" can be logged in one tap from its reminder, copying the last entry's values. | Next |
| LOG-5 | Each planned practice has a status for the year: Not started, In progress or Done. A practice with a target amount is Done when the target is met. Others are marked Done by hand. | MVP |
| LOG-6 | Each practice shows a progress bar of amount logged against amount planned, e.g. 40 of 60 acres of brush management. | MVP |
| LOG-7 | The 3-of-7 indicator shows which activities have a completed practice this year. It warns when fewer than 3 are on track with 3 months left. | MVP |
| LOG-8 | A year selector shows any past year. Past years can be back-filled, and entries added after the year ended are marked late. | MVP |
| LOG-9 | Entries can be edited or deleted by Owners and Editors. Who changed what, and when, is recorded. | MVP |
| LOG-10 | Deleted entries can be restored for 30 days. | Next |
| LOG-11 | Entries can be searched and filtered by year, activity, practice, member and whether they have photos. | Next |
| LOG-12 | Weather at the entry's time and place is filled in automatically when online. | Later |
| LOG-13 | Logged work is checked against TPWD's minimum intensity for the property's ecoregion. | Later |
| LOG-14 | Each entry records where and when it was logged: the phone's GPS position (if location is allowed) and the time saved. Entries logged inside the property boundary show "Logged on site" as evidence, in the app and the report. | MVP |

## Seasonal schedule and reminders

Each practice has a timing window and a frequency, so the app can show what is due this month and remind people before a window closes. Windows come from the plan when it states them, otherwise from editable catalog defaults like the ones below.

Starter seasonal calendar (default windows; editable per plan; verify against TPWD ecoregion guidelines):

| Practice | Activity | Default window |
| --- | --- | --- |
| Prescribed burning | Habitat control | Dec–Mar |
| Brush management | Habitat control | Aug–Feb |
| Predator control, pre-fawning | Predator control | Feb–May |
| Feral hog control | Predator control | Jan–Dec |
| Water source checks | Supplemental water | May–Sep |
| Warm-season food plots | Supplemental food | Apr–May |
| Cool-season food plots | Supplemental food | Sep–Oct |
| Nest box setup and cleaning | Supplemental shelter | Jan–Feb |
| Spotlight counts | Census | Aug–Oct |
| Camera survey | Census | Aug–Sep |
| Harvest records | Census | Nov–Jan |

These are starter defaults. A timing window stated in the imported plan replaces them, and the user can edit either.

| ID | Requirement | Release |
| --- | --- | --- |
| SCH-1 | Each practice has a timing window (start and end month, which may wrap the year, e.g. Dec–Feb) and a frequency (once, a set number of times, weekly, monthly or ongoing). | MVP |
| SCH-2 | Windows come from the plan when stated, otherwise from catalog defaults. The user can edit any window. | MVP |
| SCH-3 | An agenda view shows this month and next, with each practice's window and status. | MVP |
| SCH-4 | Reminders fire when a window opens, at its midpoint if the practice hasn't started, and 2 weeks before it closes if not done. The user chooses which of these to get. | MVP |
| SCH-5 | A monthly plan notification arrives on the 1st (day and time adjustable). It lists practices whose windows are open that month, overdue items, repeating chores, the 3-of-7 status and any report deadline. Tapping it opens that month's agenda, where items can be logged. Users can turn the other reminders off and keep just this one. | MVP |
| SCH-6 | Repeating chores (e.g. weekly feeder fill) get reminders on a chosen day and time. | MVP |
| SCH-7 | The user can enter an annual report due date (suggested from the county lookup), with reminders 30 and 7 days before. | MVP |
| SCH-8 | Reminders are scheduled on the phone and work offline. Each member sets their own. Repeating chores are shared across a member's phones; which notifications a phone shows is set on each phone. | MVP |
| SCH-9 | A practice can be assigned to a member, and only they get its reminders. | Next |
| SCH-10 | Practice windows and the report deadline can be added to Google Calendar. | Later |

## Census and wildlife observations

Census counts are one of the 7 activities and the best evidence that the plan is working. Each survey method gets its own entry form, and the app computes standard herd figures from the counts.

| ID | Requirement | Release |
| --- | --- | --- |
| CEN-1 | Survey forms for spotlight counts, incidental observations, harvest records and a custom survey. | MVP |
| CEN-2 | Further forms for camera surveys, aerial counts, nest box checks, bird point counts, browse surveys and track or scent stations. | Next |
| CEN-3 | A spotlight route is saved as a line on the map with its length and visible acres. Each run records date, start and end time, observers, weather, and counts by species and sex/age class. | MVP |
| CEN-4 | From spotlight counts, the app computes acres per deer, buck:doe ratio and fawns per doe, for each run and averaged over the season. | MVP |
| CEN-5 | A camera survey tallies unique bucks, does and fawns by station and estimates the population from them. | Next |
| CEN-6 | A harvest record stores species, sex, estimated age, weight, antler measurements, hunter, location and photo. | MVP |
| CEN-7 | A preloaded, editable species list covers common Texas wildlife: white-tailed deer, mule deer, Rio Grande turkey, bobwhite quail, mourning dove, feral hog and more. | MVP |
| CEN-8 | Saving a survey also creates the census log entry automatically, so nothing is entered twice. | MVP |
| CEN-9 | Charts show each species' counts and herd figures year over year. | Next |

The spotlight figure the app reports, averaged over the season's runs:

```latex
\text{acres per deer} = \frac{\text{visible acres on the route}}{\text{average deer counted per run}}
```

## Satellite map and pins

The map shows aerial imagery from the USGS National Map through the open-source flutter\_map package. The imagery is public domain and needs no account, API key or billing. The imagery source is one setting, so another provider can be swapped in later.

| ID | Requirement | Release |
| --- | --- | --- |
| MAP-1 | A satellite map (with labels) shows the property boundary, points, lines and areas. | MVP |
| MAP-2 | Point types with their own icons: feeder, water source, nest box or bird house, blind or stand, game camera, photo point, gate, other. Lines: spotlight routes, fences, roads, other. Areas: food plots, brush treatments, burn units, pastures, other. | MVP |
| MAP-3 | Add a point at the phone's GPS position or by long-pressing the map. Draw lines and areas by tapping points, or areas as quick rectangles and circles. Vertices can be moved and features deleted. | MVP |
| MAP-4 | Each map feature has a name, notes, photos, the activity it belongs to (or "No activity", shown in gray) and optionally a practice from the plan, and lists its log entries. | MVP |
| MAP-5 | A log entry can point to one or more map features, e.g. "Filled feeder 3". | MVP |
| MAP-6 | The user can draw the property boundary, and the app shows its computed acreage. | MVP |
| MAP-7 | A boundary or features can be imported from KML, KMZ or GeoJSON. | Next |
| MAP-9 | Features can be shown or hidden by activity, by feature type and by year (features with work logged that year). Filters are remembered per property. | MVP |
| MAP-10 | Without signal, points can still be added by GPS, and recently viewed map tiles stay cached. | MVP |
| MAP-11 | Satellite imagery for a property can be downloaded for use with no signal. | MVP |
| MAP-12 | A boundary can be imported from a shapefile. | Later |
| MAP-13 | Areas and lines are colored by their activity, and points show their type's icon in the activity color, with a legend. | MVP |

Because the USGS imagery is public domain, MAP-11 can download the tiles covering a property for use without signal, if USGS's guidance on bulk requests allows it.

## Photos and documents

Photos are evidence. They are kept at full resolution with their date and location, and they can be attached to entries, map features, surveys and harvest records. At a few dozen photos a year (about 100–300 MB), storage fits easily in a free Google account's 15 GB.

| ID | Requirement | Release |
| --- | --- | --- |
| PHO-1 | Take photos in the app or pick them from the gallery, and attach them to log entries, map features, census surveys or harvest records. | MVP |
| PHO-2 | Photos keep their date, time and GPS. A gallery photo without GPS takes the entry's location. | MVP |
| PHO-3 | Originals are stored unmodified in Drive. The phone keeps a smaller copy (2048 px on the long edge) for fast display and offline viewing. | MVP |
| PHO-4 | Each photo can have a caption and an "include in report" setting. | MVP |
| PHO-5 | Other documents (receipts, contracts, appraisal district letters, TPWD correspondence) can be attached to the property or to an entry. | MVP |
| PHO-6 | Photos taken offline queue up and upload later, with an option to upload only on Wi-Fi. | MVP |
| PHO-7 | Report copies of photos can carry a printed date and coordinates stamp. The original stays unchanged. | Next |
| PHO-8 | Photo points: fixed spots on the map with a compass bearing. When retaking, the app shows last year's photo faintly over the camera view, then shows the years side by side. | Next |
| PHO-9 | Bulk import of game-camera photos from an SD card, with species tagging. | Later |
| PHO-10 | Each photo records whether it was taken with the app's camera or imported from the gallery, and shows it in the app and the report. | MVP |

## Storage, sync and sharing

Each phone keeps a full local database and works offline. A Google Drive folder per property is the shared hub that every member's phone syncs through. There are two modes:

- **Drive sync**, the default once signed in. Backup-only use is the same mode with no other members, so it isn't a separate mode.
- **Local only**, as the fallback.

The folder holds two kinds of files. App data lives in `_app/` for the app to read. Everything else is readable on its own, without the app:

```
Wildlife Plan Tracker/
  <Property name>/
    _app/                  app data, not for hand editing
      changes/<device>/    append-only change files, one stream per device
      snapshot/            periodic full copy for new devices
    Plan/                  each version's source PDF/DOCX + plan summary PDF
    Photos/2026/           2026-03-14 Brush management 01.jpg
    Documents/             receipts, letters, contracts
    Reports/               2026 Annual Report.pdf
    Activity Log           Google Sheet, one tab per year + Census + Harvest
```

| ID | Requirement | Release |
| --- | --- | --- |
| SYN-1 | All reads and writes go to the local database first, so the app works fully offline. | MVP |
| SYN-2 | Signing in with Google creates a folder per property in the user's Drive and syncs to it automatically. | MVP |
| SYN-3 | Each device writes its changes as its own append-only files, so two phones never overwrite the same file. | MVP |
| SYN-4 | Changes merge field by field. When two edits collide, the later one wins and the earlier value is kept in the record's history. | MVP |
| SYN-5 | Sync runs when the app opens, shortly after each change, and every 15 minutes in the background when online. | MVP |
| SYN-6 | A sync status shows the last sync time, items waiting to upload and any errors. | MVP |
| SYN-7 | The app keeps photos, plan documents and reports in readable, well-named folders in Drive. | MVP |
| SYN-8 | The app keeps an Activity Log Google Sheet up to date. They are rebuilt from app data, so edits made directly to them are not read back. | Next |
| SYN-9 | Sharing a property shares its Drive folder with the invited account, and their app syncs from it. | Next |
| SYN-10 | In local-only mode no Google account is needed. The user can export a full backup (zip) and restore it on another phone. | MVP |
| SYN-11 | A local-only property can be moved to Drive sync later without losing data. | MVP |
| SYN-12 | A new device starts from the latest snapshot rather than replaying all history. | Next |

**The main technical risk is Drive access across accounts.** Google's narrow `drive.file` permission only covers files the app created or the user opened with it. Whether a spouse's app can read a shared folder under that permission, including files added later, still needs to be tested. The broad `drive` permission works but is restricted: it is fine for a personal APK, but Play Store release then needs Google verification, including a security assessment. The sync layer therefore sits behind one interface, so it could move to Firebase without touching the rest of the app (see Risks).

## Reports and export

The main output is a submission package for the appraisal district: TPWD's annual report form (PWD-888) filled in from the logged work, followed by the evidence behind it, in one PDF built on the phone (offline too). The user picks a year, and this year's report can start from last year's. Its order:

1. **TPWD form PWD-888:** filled in from the plan and the year's logged work, reviewed by the user before the PDF is built.
2. **Cover and index:** property, county, appraisal account numbers, acres, plan version(s), year, owners, date generated, then a page index.
3. **Summary:** 3-of-7 status and a table of each activity's practices, planned against done.
4. **Work by activity:** each entry's date, practice, amount, location (marked "Logged on site" where it applies) and notes, with photo thumbnails.
5. **Census:** surveys, counts and computed herd figures, compared with last year.
6. **Map:** an aerial image of the property marking this year's work.
7. **Photo appendix:** selected photos with caption, date, coordinates and whether each was taken in the app.
8. **Supporting documents:** receipts, invoices and other documents attached to entries or the property.
9. **Expenses** (optional): cost by activity.
10. **Signature and certification:** the form's certification page, for the owner to sign.

| ID | Requirement | Release |
| --- | --- | --- |
| RPT-1 | Generate the annual report PDF for a chosen year, on the phone and offline. | MVP |
| RPT-2 | The PDF is one submission package in the order above: the filled-in PWD-888 first, then the cover and index, the evidence sections, supporting documents and the signature page. | MVP |
| RPT-3 | Reports are saved to the property's Reports folder in Drive and can be sent through Android's share sheet (email, print). | MVP |
| RPT-4 | Export entries, census counts and harvest records for a year as CSV. | MVP |
| RPT-5 | Each report records the date, the plan version and the app version it was built from. | MVP |
| RPT-6 | The map page (section 6) shows an aerial snapshot with this year's work marked. | Next |
| RPT-7 | The optional expenses section (section 9) lists cost by activity. | Next |
| RPT-8 | A plan summary PDF shows the structured plan as the app holds it, for checking against the original. | Next |
| RPT-9 | The app fills in TPWD's form PWD-888 from the plan and the year's logged work. Fields it can't fill are left for the user, and the form is shown for review before the PDF is built. | MVP |
| RPT-10 | This year's report can start from last year's: its written answers copy forward, so only what changed needs editing. | MVP |
| RPT-11 | Every report, and the app's About screen, say the app isn't affiliated with or endorsed by TPWD, doesn't guarantee appraisal district approval, and that the owner is responsible for what is submitted. | MVP |

Whether TPWD's current PWD-888 PDF has fillable fields is still to be checked: tpwd.texas.gov returned an error (503) for the form on 2026-11-29.

## County and appraisal district lookup

The app can look up a county's appraisal district contact details and ecoregion, but not reliably whether that district requires an annual report. Each chief appraiser decides that, and no central list of districts' requirements turned up. So the app fills in what is knowable and lets the user (or, later, AI) confirm the rest.

| ID | Requirement | Release |
| --- | --- | --- |
| CAD-1 | County is chosen from a searchable list of all 254 Texas counties, which fills in the appraisal district's name, website, phone and address from a bundled directory. The district changes only by picking a county. | MVP |
| CAD-2 | The annual report requirement and its due date are fields on the property. Until filled in, they show "Unknown, check with your appraisal district" and a link to its website. | MVP |
| CAD-3 | Ecoregion is chosen from the full list of TPWD's ecoregions; county suggestions come later, once a text list of counties by ecoregion is available. An informational note under wildlife acres, never a block, shows the minimum range appraisal districts in that ecoregion set (from the Comptroller's guidelines, 96-354), says to check with the district, and explains when the minimum applies (only to tracts made smaller since Jan 1 of the previous year and to wildlife management association or endangered-species tracts). No source gives a per-county minimum. | MVP |
| CAD-4 | The directory is versioned data that the app refreshes from the GitHub repo when online, so a correction needs no app release. | Next |
| CAD-5 | AI-assisted lookup: Claude searches the district's website for the report requirement, due date and form, and cites the page. The user confirms before anything is saved. | Later |
| CAD-6 | Answers users confirm are pooled per county for everyone. This needs a backend. | Later |

Sources: the Comptroller's county directory (https://comptroller.texas.gov/taxes/property-tax/county-directory/) for district contacts, and TPWD for ecoregions and minimum acreage. Each data file records its source URL and retrieval date.

## Non-functional requirements

The app must be usable in the field: offline, outdoors, one-handed. It must never lose an entry.

| ID | Requirement | Release |
| --- | --- | --- |
| NFR-1 | Runs on Android 7.0 (API 24) and later. | MVP |
| NFR-2 | Everything works offline except AI import, uncached map imagery, the directory refresh and sync itself. | MVP |
| NFR-3 | On a mid-range phone: cold start under 2 s, saving an entry under 300 ms, home screen under 1 s with 5 years of data (about 5,000 entries). | MVP |
| NFR-4 | Nothing is lost if the app is killed or the phone restarts mid-sync. Local writes are transactional and uploads resume where they stopped. | MVP |
| NFR-5 | Readable outdoors: high-contrast light and dark themes, touch targets of at least 48 dp, quick add reachable with one thumb. | MVP |
| NFR-14 | Every input field validates as the user types and shows its error under the field: required fields, length limits, number and year ranges, and formats. The rules for each field are listed in one table in the backlog. | MVP |
| NFR-15 | Rules advise; validations block. A guiding principle, applied case by case: compliance rules and guidance (3-of-7, plan coverage, minimum acreage, timing windows, a plan with no activities, work logged in a year the plan doesn't cover) show as advice with their source, a title and link, or labeled "Recommendation" with a one-line reason when no published source says it, and never stop a save. Data validations block: numbers and their ranges, length limits, required fields, an end before its start, wildlife acres more than total acres, entry dates in the future, date ranges crossing Dec 31, and an area whose edges cross, when drawn. A shape read from an import or another phone is never blocked; it is shown with a note. | MVP |
| NFR-6 | Google sign-in uses OAuth. Sign-in tokens are kept in the Android Keystore, and all traffic uses HTTPS. No app lock, as requested. | MVP |
| NFR-7 | No analytics. Data stays on the user's phones and in their Drive. There are two exceptions: plan documents, sent to Anthropic for import, and map imagery requests, which tell USGS roughly which area is viewed (the About screen says so). Viewed imagery is cached on the phone, up to 500 MB. | MVP |
| NFR-8 | GPS runs only while adding an entry or recording a route. Background sync uses Android WorkManager. | MVP |
| NFR-9 | Unit tests cover progress, merge and import-validation logic. GitHub Actions builds an APK on every push, and one signed with the owner's release key for each release tag. | MVP |
| NFR-10 | Screen-reader labels throughout, and layouts that hold up at 200% text size. | Next |
| NFR-11 | Opt-in crash reporting. | Next |
| NFR-12 | The same codebase builds for iOS (not released). | Later |
| NFR-13 | Spanish language option. | Later |

## Technical architecture and stack

Recommendation: Flutter (Dart) with a local SQLite database, and a sync engine that treats Google Drive as one replaceable backend. Flutter gives one codebase for Android now and iOS or web later. It also has mature camera, maps and PDF packages.

Architecture (diagram in the doc): on the phone, Screens (Flutter) -> Domain services (progress and 3-of-7, schedule and reminders, import validation, report builder) -> Local database (Drift/SQLite, photo cache) <-> Sync engine (change files, merge, upload queue). Outside: USGS aerial imagery (map tiles via flutter_map, used by screens), Claude API (AI plan import, later release), Google Drive folder (the shared hub: _app/ change files plus readable Sheet, photos, PDFs), and phones of shared members syncing through the same Drive folder. Only the sync engine talks to Drive.

Every screen reads and writes the local database. Only the sync engine talks to Drive, so swapping Drive for Firebase changes one component.

| Concern | Choice | Why |
| --- | --- | --- |
| App framework | Flutter (Dart), Riverpod for state | One codebase across platforms; Riverpod keeps logic testable |
| Local database | Drift (SQLite) | Typed queries, schema migrations, live-updating screens |
| Maps | flutter\_map + latlong2 | Public-domain USGS aerial imagery with no API key or billing; points, lines and areas; testable without a phone |
| Sign-in, Drive, Sheets | google\_sign\_in + googleapis (Drive v3, Sheets v4) | Google's own APIs, called through one sync-backend interface |
| Background sync | workmanager (Android WorkManager) | Survives app kills; respects battery limits |
| Reminders | flutter\_local\_notifications | Scheduled on the device, work offline |
| Camera, photos, GPS | camera / image\_picker, geolocator | Standard packages; EXIF read for date and location |
| PDF reports | pdf + printing | Built on the device, no server |
| Plan document text | pdfrx (PDFium) for PDFs, ML Kit on-device text recognition for scans, archive + xml for DOCX | Offline and free; feeds the guided import's keyword suggestions |
| AI import | Later release: Claude API, claude-opus-5-5, structured JSON output | Reads typed and scanned PDFs; output must match the plan schema |
| AI proxy (with AI import) | TypeScript on the official Anthropic SDK, on Cloudflare Workers or Cloud Run | Keeps the API key off phones; limits usage per user |
| CI and releases | GitHub Actions; APKs attached to GitHub Releases | Sideloading now, Play Store later |

There is no official Anthropic SDK for Dart. When AI import arrives, the app will reach Claude through the proxy, which uses the official TypeScript SDK.

Suggested repository layout:

```
wildlife-plan-tracker/
  app/                      Flutter app
    lib/core/               db, sync, drive, ai, catalog
    lib/features/           properties, plan, import, log, census,
                            map, photos, schedule, reports, settings
  data/                     practices.json, species.json, counties.json
  proxy/                    AI proxy (added with AI import)
  docs/                     requirements, decisions
```

## Data model

Everything hangs off a Property. Log entries point to a practice through its stable `practice_key`, not its row, so work keeps counting across plan versions.

Every row also has a UUID, created and updated by and at, a `deleted_at` marker (deletes are flags, so they can sync), and a per-field timestamp the sync engine uses to merge.

| Entity | Key fields | Belongs to |
| --- | --- | --- |
| Property | name, county, appraisal district, account numbers, total acres, wildlife acres, ecoregion, boundary, report required, report due date | — |
| Member | Google account, role (owner, editor, viewer) | Property |
| PlanVersion | version number, effective from and to, start and end year, target species, preparer, change note, status (draft, active, superseded), source document | Property |
| PlannedPractice | `practice_key`, activity (1 of 7), catalog practice, description, target amount, unit, years, window start and end month, frequency, assignee, map features | PlanVersion |
| CatalogPractice | activity, name, default unit, default window, guidance text | bundled data |
| LogEntry | `practice_key` (empty if unplanned), activity, plan version, start and end date, amount, location, map features, hours, cost, performed by, notes | Property |
| CensusSurvey | method, route, date, start and end time, observers, weather, visible acres, linked log entry | Property |
| CensusCount | species, class (buck, doe, fawn, adult, young, unknown), count | CensusSurvey |
| HarvestRecord | date, species, sex, estimated age, weight, antler measurements, hunter, location, linked log entry | Property |
| MapFeature | type, geometry (point, line or area, as GeoJSON), name, notes | Property |
| Photo | Drive file, local copy, taken at, latitude and longitude, caption, include in report, content hash | an entry, feature, survey or harvest |
| Document | kind (plan source, receipt, letter, other), Drive file, file name | Property or an entry |
| Reminder | practice or custom task, schedule rule | Member |
| Report | year, generated at, plan version, app version, Drive file | Property |
| Change | timestamp, device, table, row, field, new value, author | sync log |

## Release phases

There is no deadline, so phases end at gates, not dates. Short spikes come first, because their results decide the sync design and the import flow.

Roadmap (diagram in the doc):

- Phase 0, Spikes (throwaway prototypes): Drive sharing between two accounts under drive.file; guided import timed on 2–3 real plans; satellite map with pins and areas on a phone. Gate: sync approach chosen, and guided import works on real plans.
- Phase 1, MVP (personal APK, your phones): properties, plans and versions, guided import; logging, progress, 3-of-7, schedule and reminders; census basics, harvest records, map and pins, photos; Drive sync across your phones, local-only fallback; annual report PDF and CSV export. Gate: a full year logged and reported from the app.
- Phase 2, Shared (APK for you and your spouse): sharing and roles, restore deleted entries; Activity Log Sheet, KML import and export; more census forms, trend charts, photo points; ecoregion and minimum-acreage data by county. Gate: two accounts sync without lost or duplicated entries.
- Phase 3, Play Store: onboarding and store listing; Google verification, or move sync to Firebase; privacy policy, accessibility, crash reporting. Gate: Google verification passed and store listing approved.
- Later: AI plan import with a server holding the key; intensity checks, TPWD form filling; AI district lookup, game-camera import, iOS, Spanish.

Each phase starts only once the gate above it is met. Phase 1 is the first build you would install.

The Release column in each requirements table maps to these phases: MVP is phase 1, Next is phase 2, and Later is the Play Store phase and after.

## Risks, open questions and assumptions

The biggest risk is Drive sharing across accounts, and the spike in phase 0 settles it before any sync code is written.

| Risk | Impact | Mitigation |
| --- | --- | --- |
| A spouse's app can't read a shared folder under the narrow `drive.file` permission | Sharing needs the restricted `drive` permission, so Play Store release needs Google verification and a security assessment | Spike first. Keep sync behind one interface. Fallback: Firebase for sync, with Drive used only for the readable files. |
| AI misreads an unusual plan (once AI import ships) | Wrong targets lead to wrong progress | Mandatory review, page references and confidence flags. Test on real plans. Manual entry as a fallback. |
| Catalog, forms or standards go out of date | Misleading guidance | Catalog kept as data with a source and date. Check against TPWD yearly. "Not tax or legal advice" notice. |
| An unverified Google sign-in app shows a warning screen and has a user cap. In "Testing" status, sign-ins also expire weekly. | Friction for you and your spouse | Set the app's Google sign-in setup to "In production" for personal use. Verify before the Play Store release. |
| The USGS imagery service changes, slows down or lacks detail in places | Blank or blurry imagery on the map | The tile source is one setting, so another provider can be swapped in. Recently viewed tiles stay cached. |
| File-based sync corrupts or loses data | Lost work | Append-only change files per device, field-level merge, merge tests, and Drive's own file version history. |
| An Anthropic API key inside an APK can be extracted | Someone else spends on your key | AI import waits for the proxy, which holds the key, so no key ever ships in the app. |

**Open questions for you**

- [ ] Can you share 2–3 real plans (redacted is fine) to test import against?
- [ ] Is the mid-year rule right, where the version in effect at year end sets that year's targets?
- [ ] Should unplanned work count toward 3-of-7, or only be flagged?
- [ ] Should edits made directly in the Activity Log Sheet flow back into the app, or is one-way enough?
- [ ] Will you track expenses for your own records? If so, the expenses section moves up to MVP.
- [ ] Which Google account owns the Google Cloud project (sign-in and Drive)?
- [ ] What should the app be called?

**Assumptions**

- Texas only, US units, English.
- The reporting year is the calendar year.
- Plan documents aren't sensitive and may be sent to Anthropic for import.
- A few dozen photos per property per year.
- Every member has a Google account.
- Scope is set by value, not by a date.

## Sources

Only the pub.dev page was opened. The rest come from web search results that couldn't be opened from this session, so check them before relying on them.

- [TPWD: Wildlife management for agricultural tax valuation](https://tpwd.texas.gov/landwater/land/private/agricultural_land/)
- [TPWD form PWD 885-W7000, wildlife management plan](https://tpwd.texas.gov/publications/pwdforms/media/pwd_885_w7000_open_space_agric_valuation_wildlife_mgmt_plan.pdf)
- [TPWD form PWD 888-W7000, wildlife management annual report](https://tpwd.texas.gov/publications/pwdforms/media/pwd_888_w7000_wildlife_management_appraisal_report.pdf)
- [Comptroller: Guidelines for Qualification of Agricultural Land in Wildlife Management Use](https://comptroller.texas.gov/taxes/property-tax/docs/96-354.pdf)
- [34 TAC §9.2001 (Wildlife Management Use regulations)](https://regulations.justia.com/states/texas/title-34/part-1/chapter-9/subchapter-g/section-9-2001)
- [Google: Choose Google Drive API scopes](https://developers.google.com/workspace/drive/api/guides/api-specific-auth)
- [Google: Picker for desktop and mobile apps](https://developers.google.com/workspace/drive/picker/guides/desktop-mobile-picker)
