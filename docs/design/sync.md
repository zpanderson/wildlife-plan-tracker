# Sync and sharing through Google Drive: design

Status: proposed by the architect on 2026-12-19, after the Drive sharing
spike's run of 2026-12-18 ([drive-spike.md](drive-spike.md)). Decisions D66
to D77 are **proposed**, and Q264 to Q273 are for the owner. Nothing here is
built. **The order changed on 2026-12-31 (D110):** saving to Drive one way comes first
(`docs/backlog/sprint-18.md`), then this design (`docs/backlog/sprint-19.md`, which
lists what has changed since). It covers SYN-1 to SYN-12, USR-3 to USR-7, PHO-3 and PHO-6, RPT-3 and
the parts of NFR-4, NFR-6 and NFR-8 that are sync's.

It was written against `sprint-07` at `fdd0139` (schema v7). It names no
account, no Cloud project and no Drive id; the accounts are "A" (the owner)
and "B" (a second person).

Contents: 1 for the owner; 2 what the spike settled; 3 the options for
sharing; 4 findings in today's code; 5 the design; 6 the data model; 7
risks; 8 follow-up checks; 9 decisions; 10 questions; 11 stories; 12 not
recommended; 13 sources.

## 1. For the owner

### 1.1 Verdict

The foundations are ready for sync between **your own phones**, and that can
be built now on the narrow Drive permission the spike used (`drive.file`),
with nothing reviewed by Google and nothing paid. Rows already have
permanent ids, soft deletes, one write path and a registry that says what
merges with what (D1 to D14), so sync attaches in one place and no screen
changes how it saves. **Sharing a property with another Google account
can't work as the requirements describe it** (SYN-9: share the folder, the
other app syncs from it) on that narrow permission: the spike showed the
other account's app can't even see the folder. Sharing needs something more:
a wider Drive permission, a small relay server, Google's file picker with
a fixed set of files, or files handed over by a person. None of them
changes what is built for your own phones, provided sync is built the way section 5 describes: as statements
that can be applied in any order, any number of times, from any place. That
is the one thing that must be right the first time, and it costs nothing
extra now. Twelve things in today's code need a small change before or with
the first sync story (section 4); the most expensive to leave is where a
photo's Drive id is kept.

### 1.2 Would requiring "Sign in with Google" help?

No. Both phones were already signed in, and it wasn't the problem.

Two different things happen when the app talks to Google, and the spike's
code does them as two separate steps (`spikes/drive_sharing/lib/main.dart`
lines 136 and 115):

| | Signing in | The Drive permission (the "scope") |
| --- | --- | --- |
| The question it answers | **Who** is this? | **What** may this app touch in that person's Drive? |
| What the app gets | The account's name, address and a permanent account number | A pass, good for about an hour and renewed quietly, for the Drive calls that permission allows |
| What the spike had | A and B each signed in | Each pass listed `drive.file` and nothing wider (the log's "token scopes" line) |

`drive.file` means: the app, acting for one account, may see only the files
**that account** created with the app or opened with it through Google's
own file picker. Sharing the folder made it visible to B the person, which
is why B got the email and can open the folder in Drive. It did not make it
visible to the app acting for B, so Google answered "404, not found". That
is `drive.file` working as designed, not a fault and not a delay. Google's
Android guide says the same split in its own words: the Drive pass "does not
reveal the identity of the account", and to know who the user is, the app
signs them in first.

Signing in is still needed, for two things: sync needs an account to get a
Drive pass at all (USR-3), and the account's permanent number lets the app
match a person to their member record on every phone. It changes nothing
about which files an app can see.

**"Wouldn't a wider Drive permission still be limited to the files the app
needs?"** No, and that is the worry. Drive has no permission for "this
folder and what is in it". The next step up from `drive.file` is `drive`:
see, change and delete **every** file in the person's Drive (or
`drive.readonly`: see and download every file). The app would only ever
open its own folders, but nothing at Google holds it to that; only our code
does. For you and your spouse that is a small matter: you trust your own app,
and each of you taps through one "Google hasn't verified this app" screen.
For strangers on the Play Store it is a large one: Google must review the
app as one of a few permitted kinds, re-verify it every year, may ask for a
paid security assessment, and every user is asked to hand the whole of
their Drive to an app they don't know.

### 1.3 What I recommend

1. **Run two short checks now** (section 1.5), while the spike app is still
   on both phones. The first confirms the one thing sync between your own
   phones rests on. I am confident it passes; it takes two minutes and
   everything in the MVP depends on it.
2. **Build sync for your own phones now, on `drive.file`** (SYN-1 to SYN-7,
   SYN-11, and SYN-12's snapshot, which SYN-11 needs anyway). One Google
   account, any number of phones, one folder per property in that account's
   Drive, laid out as the requirements show.
3. **For you and your spouse (the private APK, "Next"): use the wider Drive
   permission, asked for only on a phone that shares or joins a property.**
   Google's rules allow this without review for an app used by "a few
   users, all of whom are known personally to you". It is the only route
   that gives SYN-9 as written, photos included, with almost no new code:
   their app reads and writes the same folder. A phone that never shares
   keeps the narrow permission. Section 8 lists the checks that prove it
   with the spike app (a one-line change to it).
4. **For the Play Store ("Later"): don't decide yet, and don't build on the
   wider permission there.** The choice then is between Google's review of
   the wider permission, a small relay server, and Google's picker with a
   fixed set of files (section 3). Each is one adapter behind the sync
   engine, so nothing built before then is thrown away. My lean today is
   the relay; section 3.4 says why.
5. **Add a no-Google fallback that comes almost free:** "Send changes" and
   "Get changes" as a file through Android's share sheet. It uses the same
   merge, works between two phones with no signal, and is a second way out
   if Google changes its rules.

A simpler way to share is available the day your own phones sync, with no
further work: both of you sign in to the app with **one Google account**
(yours, or one made for the ranch). The app tells people apart by a name
each phone gives, not by the Google account (Q270). It doesn't give each
person their own Drive folder or let Drive stop a "Viewer" from writing,
so it is a stopgap, not the answer to SYN-9.

### 1.4 What you decide

Each is set out in full in section 10.

| # | Decision | My recommendation |
| --- | --- | --- |
| Q264 | Run the two checks in 1.5 now? | Yes, before the spike app is removed |
| Q265 | Build sync for your own phones on `drive.file` now, before sharing is settled? | Yes, once check 0.1 passes |
| Q266 | How do you and your spouse share, in the private APK? | The wider Drive permission, asked only when sharing, under Google's personal-use rule; one shared Google account until that is built |
| Q267 | How will strangers share, in a Play Store release? | Decide at that phase; build nothing for it now; lean toward a small relay server |
| Q268 | Add "Send changes" and "Get changes" by file (share sheet)? | Yes, as a small "Next" story |
| Q269 | Replace O20's "offer the Drive folder's ownership" with "Move this property to my Drive"? | Yes: the spike showed the other app can't accept an offer |
| Q270 | Ask "Who is using this phone?" once, so a person isn't the same thing as a Google account? | Yes |
| Q271 | Publish the Google consent screen as "In production" when sync ships? | Yes: in "Testing", Google ends each grant after 7 days |
| Q272 | Move SYN-12 (snapshots) from "Next" to MVP? | Yes: turning sync on writes one, and a second phone starts from it |
| Q273 | On sign-in, sync every property on the phone after one confirming screen, or ask per property? | One screen that lists them |

### 1.5 The two checks (Q264)

**Check 0.1, one account on two phones (two minutes).** Needed, because the
spike ran each account on its own phone only.

1. On A's phone, in the spike app: if "Known ids" still shows a folder, tap
   "Copy my ids". If it shows "none" (the app was closed since), tap
   "1 (A) create" first, then "Copy my ids". Send the copied text to the
   second phone by a private message.
2. On the second phone, in the spike app: "Sign out", choose "A (owner)",
   "Sign in as A" and pick A's account (add it to the phone if Android
   asks). Paste the ids into "Ids pasted from the other phone".
3. Tap "6b (A) list and read all".
4. Still on the second phone, tap "5 (A) add a2". Back on A's phone, tap
   "6b (A) list and read all".
5. On each phone, "Copy log" and send both.

Passes when step 3's log shows the folder with `ownedByMe=true`, "1 file(s)
listed" and "a1.json read: …", and step 4's shows both `a1.json` and
`a2.json`. If either shows 404 or lists nothing, stop: section 5 would need
another design, and I would want to see the logs first.

**Check 0.2, where `b3.json` went (one minute, no app).** On a computer,
open drive.google.com as A and open the folder "WPT spike 2026-12-18 18:04".
Is `b3.json` in it? Then as B: is `b3.json` in "My Drive"? The answer tells
us whether another account's app can put a file into a shared folder it
can't see, which decides whether a member's photos can land in the owner's
folder (sections 3 and 8).

## 2. What the spike settled, and what it didn't

| | Settled by the run | Source |
| --- | --- | --- |
| 1 | One account's app, with `drive.file`, creates a folder and files, shares the folder through the API, lists it and reads it back on the same phone | Checks 1, 2 and 10's listing |
| 2 | The other account's app, with `drive.file`, can't see that folder: nothing under "shared with me" at 37 s, 404 on its id at 42 s and again at 2 min 30 s | Checks 3 and 10 |
| 3 | The other account's app can't accept an ownership offer for it (404) | Check 10 |
| 4 | Google's share email reaches the person at once; the share itself works | Check 2 |

| | Not settled | Why it matters | Where |
| --- | --- | --- | --- |
| 5 | One account, two phones | All of MVP sync | Check 0.1 |
| 6 | Where B's `b3.json` went. B's create call succeeded with A's folder as parent; A's app didn't list it. Either it isn't in the folder, or it is and A's app can't see another account's file. The log doesn't print parents (`main.dart` line 195) | Whether a member's files can sit in the owner's folder | Check 0.2 |
| 7 | Anything with a wider scope or with Google's picker | Sharing | Section 8, batches 2 and 3 |
| 8 | How long a new file takes to show in a listing (the skipped check 8) | SYN-5's "within a minute" | Check 1.7 |
| 9 | The consent screens' wording | What a user is asked to accept | Check 1.10 |

What Google's own pages say, read on 2026-12-19 (section 13), and what
developers report:

- `drive.file` is "Create new Drive files, or modify existing files, that
  you open with an app or that the user shares with an app while using the
  Google Picker API or the app's file picker." It is non-sensitive: no
  review beyond the app's name and logo.
- `drive` and `drive.readonly` are "restricted". "Only specific application
  types are permitted to use restricted scopes for Google Drive": backup
  and sync of the user's Drive files, productivity and education apps whose
  main screen works with Drive files, and reporting and security. Google
  recommends "migrating to a non-sensitive Drive API scope" wherever an app
  can.
- A security assessment by a Google-approved assessor, "at least every 12
  months", is required of an app that "has the ability to access data from
  or through a third-party server". This app has no server. Whether Google
  would then waive the assessment is debated among developers; the
  coordinator's search found reports of $500 to $4,500 a year and two to
  three weeks where it applies.
- No review is needed for "personal use": "you are the only user of your
  app or if your app is used by only a few users, all of whom are known
  personally to you", with an "unverified app" screen and a cap on the
  number of accounts.
- In "Testing", a grant for any scope beyond name and address expires after
  7 days. This applies to `drive.file` too.
- Google now documents a picker for Android apps: an authorization request
  with a "picker" trigger, the `drive.file` scope only, and optional lists
  of file ids to show, with multiple selection and folder selection. The
  page doesn't say what picking a folder grants.
- Developers report (three sources, one a test of 2026-11-09 on 32 files)
  that picking a folder under `drive.file` grants the folder alone: not
  the files in it, and not files added later. I believed the same before
  reading them. I treat it as true and keep one check for it (3.6).
- Other Drive-based sync tools (RxDB's Drive replication, Obsidian's Drive
  plugins, the `drive_sync_flutter` package) sync one person's own data
  between that person's devices with `drive.file`. Apps that share between
  accounts use a server or the full `drive` scope.

## 3. Sharing between accounts: the options

### 3.1 Why "share the folder" isn't enough

Under `drive.file`, a grant is for one file, one account and this app. A's
app may open what A's app created. B's app may open what B's app created,
and whatever B has picked in Google's picker. So with one shared folder:
B's app can't read A's change files (the spike), and, by the same rule, A's
app can't read B's. Every read across accounts needs either a wider scope
on the reading phone, or a pick by the reading person for each file, or
some carrier other than Drive's API.

That shapes every option below. It also means that under the wider scope
**every** phone on a shared property needs it, the owner's included, since
the owner's app must read the member's files.

### 3.2 The options

"Core" below is everything except sync: with every option, screens read and
write the local database, and nothing in the core needs a network (SYN-1,
NFR-2). The options differ only in what sync itself needs.

**A. The wider Drive scope.** Every phone on a shared property is granted
`drive` (or, if check 2.6 passes, `drive.readonly` to read with
`drive.file` to write, so the app could never change or delete a file it
didn't make). The member's app uses the owner's folder exactly as the
owner's second phone does.

- *Build:* the least. Invite (share the folder, a link or code to join),
  join (ask for the scope, open the folder by id), remove. The store
  adapter is the MVP's.
- *Private APK:* allowed under "personal use". One warning screen per
  account, a cap on accounts (I recall 100; not confirmed, the page that
  states it wasn't reachable). In "Testing" instead: up to 100 listed test
  users, and every grant ends after 7 days, so each phone re-consents
  weekly. "In production, unverified" has no weekly expiry.
- *Play Store:* restricted-scope verification: a home page and privacy
  policy on a domain you own, a demo video, a written case that a narrower
  scope can't do it, a permitted application type (this app doesn't
  obviously fit one), re-verification every 12 months, and the paid
  assessment unless Google accepts that an app with no server needs none.
  Weeks of your time, possibly $500 to $4,500 a year, and it can be
  refused. Every sharing user grants their whole Drive. A later server for
  AI import (IMP-9) would weaken the "no server" case.
- *Offline first:* unchanged. Sync needs Drive, nothing else.
- *v1.0 compatibility:* no new format. The scope a phone holds isn't data.
- *To prove:* checks 2.1 to 2.8.

**B. A picked folder.** B picks A's folder once in Google's picker, and B's
app then reads what is in it and what is added later. This is what the
requirements hoped for. **Not expected to work** (section 2). If it did, it
would be the best option: no review, no server, SYN-9 as written. One check
(3.6) is cheap once the picker is being tried at all; no plan rests on it.

**C. A fixed set of picked files** (the coordinator's idea; I had reached
the same shape). At sharing time each account's app creates a small, fixed
set of files for the property and from then on only rewrites their
content. The other person picks those files once, by id, in Google's
picker; a grant on a file should survive its content being replaced.

- *What works:* rows. Two files per account and property are enough: a
  full copy (5.8's snapshot) and "what changed since it", both rewritten
  whole, by any of that account's phones. Because sync is statements that
  can be applied in any order (5.1), a phone overwriting the file with a
  slightly older view only delays; nothing is lost. A second phone on an
  account needs no new pick, if a grant is the account's (check 3.3).
- *What doesn't:* photos, documents and built reports. Each is a new file,
  so each needs a pick. Two workarounds, neither good: (i) the rows carry
  the new files' ids, and the app asks "Pat added 6 photos. Allow?" with a
  picker showing just those, one tap per batch, for ever; (ii) pack
  display copies into a fixed pool of "bundle" files made in advance and
  rewritten whole, which is a storage engine of our own inside Drive files,
  with a re-upload of megabytes for each photo.
- *Also:* SYN-3's "append-only files" becomes "whole files rewritten" for
  these, with upload size growing between compactions. Picks multiply:
  each member picks each other member's files, per property. The picker is
  a consent screen each time. It rests on behavior Google doesn't document
  (how many ids the picker takes, whether "select all" exists, grants
  surviving rewrites).
- *Build:* large: the picker through our own Android code (Flutter's
  sign-in package doesn't expose it), the export files, the pick flows and
  one of the photo workarounds.
- *Owner's effort:* none with Google; no money.
- *Offline first:* unchanged. *v1.0:* two more file kinds to keep stable.
- *To prove:* checks 3.1 to 3.5.

**D. A small relay server, only for shared properties.** Each account's own
phones go on syncing through that account's Drive. For a shared property,
phones also send and fetch the same sync files (5.4) and photos' display
copies through a small service that stores them and hands them to the
property's members. It checks who is calling by their Google sign-in (here
signing in *is* what matters) and knows only a list of members per
property. The files can be encrypted on the phone with a key that travels
in the invitation, so the server holds nothing it can read.

- *Build:* medium, and of a new kind for this team: a service (a few
  endpoints over object storage), its security, its deployment, an adapter
  in the app, invitations with a key.
- *Owner's effort:* an account with a host, a privacy policy, a way to
  delete a user's data on request, watching it. Money: likely within free
  tiers at this size; not zero risk. No Google review: the app stays on
  `drive.file`. NFR-7 ("data stays on the user's phones and in their
  Drive") gains a third exception.
- *Offline first:* unchanged for the core. Sync between accounts needs the
  relay as well as a network. If the relay is down or gone, each phone
  still has everything, each account's Drive still has everything its own
  phones sent, and options E and F still work.
- *v1.0:* the relay's interface becomes one more thing to keep compatible.
- *Firebase* is one way to build it (the requirements' fallback). It would
  need several packages from a publisher the package policy doesn't cover,
  and photos there need a paid plan as far as I know. A plain object store
  behind a small function is simpler for files that are already opaque.
- *To prove:* a spike of its own, at that phase.

**E. Handing files over.** "Send changes" writes one file (5.8's snapshot,
with new photos' display copies, zipped like a backup) and opens Android's
share sheet: a message, an email, Quick Share to the phone beside you, or
"Save to Drive". "Get changes" opens the file picker the app already uses
for plan documents, and merges. Not automatic, so it doesn't meet SYN-9's
"their app syncs from it". But it needs no Google account at all, it works
with no signal, a file can't be applied wrongly or twice (5.1), and it is
a small story once the merge exists. It suits the consultant who visits
twice a year as well as the couple.

- *Offline first:* the strongest of all: sync itself needs no network.
- *v1.0:* the bundle is the snapshot format in the backup's zip, both
  already kept stable.

**F. One Google account for the household.** Every phone signs in to the
app with the same account. It is the MVP, used by two people. Zero build,
provided a person isn't assumed to be an account (Q270). Drive can't keep
a "Viewer" from writing; the app can. A consultant with ten clients would
need ten accounts on the phone. Adding an account to a phone also brings
that account's mail and calendar to it unless they are switched off, so a
ranch account is tidier than a personal one.

**Weighed and set aside.** Files shared "to anyone with the link" and
encrypted by the app: it would work around the grant, but it publishes tax
records behind our own cryptography and leans on download addresses Google
doesn't promise. A Google Sheet as the shared log: one picked file that
several accounts' apps could append to, which is neat, but it carries rows
only, has per-project quotas, and still leaves photos. Android's own
document picker with a lasting grant on one Drive file: reads go through
the Drive app's cache, with no promise of freshness. Drive's app-data
folder: private to one account.

### 3.3 Side by side

| | A wider scope | C picked files | D relay | E hand over | F one account |
| --- | --- | --- | --- | --- | --- |
| Rows sync by themselves | Yes | Yes | Yes | No | Yes |
| Photos reach the other person's app | Yes | With a tap per batch | Yes (display copies) | Yes | Yes |
| Everything lands in the owner's Drive folder | Yes | No: each account's own | Rows yes (the owner's phone writes them); a member's originals only if check 0.2 says so | When the owner gets a bundle | Yes |
| Each person uses their own Google account | Yes | Yes | Yes | Not needed | No |
| Drive enforces Viewer | Yes | Yes (read-only share) | No (the relay does) | No | No |
| Google review for the Play Store | Yearly, may be refused | None | None | None | None |
| Money | $0 private; maybe $500 to $4,500 a year public | $0 | Small, not zero | $0 | $0 |
| A server to run | No | No | Yes | No | No |
| New code beyond own-phone sync | Small | Large | Medium, plus a service | Small | None |
| Works with no signal | No | No | No | Yes | No |

### 3.4 Judgment

- **For the private APK, A.** It is the requirements' own plan for this
  outcome ("fine for a personal APK"), Google's rules allow it, and it is
  the least code and the fewest surprises. Ask for the wider scope only
  when a phone shares or joins, so a phone that doesn't share never holds
  it (D76).
- **C doesn't beat A or D as the way to share.** It probably works for
  rows, and it has real merits: no review, no server, nothing leaves the
  two Drives. But it turns photos into either a tap for every batch or a
  home-made storage engine, it multiplies consent screens, and it rests on
  undocumented picker behavior. Against A for two people it is far more
  work for a smaller permission that neither of you needs to be protected
  from. Against D for the public it saves a server at the price of a worse
  product. It stays the fallback if, at the Play Store phase, you want no
  server and no review and accept the taps. Its checks (batch 3) can wait
  until then; they are worth running sooner only if you want that route
  kept warm.
- **For the Play Store, D over A, as things stand.** A's cost never ends
  (yearly re-verification), may be refused for an app of this kind, and
  asks strangers for their whole Drive. D is work once and keeps the
  permission narrow. This is a lean, not a decision: it should be made
  with the facts of that day (how many users share at all; what Google's
  rules then say). E and F ship with the first public release either way,
  so a public release need not wait for it.
- **Build E.** It is the only option that needs nobody's permission.

Nothing in this judgment changes what is built for the MVP, because of D66
to D69: the engine reads and writes through a store, and a store may be a
Drive folder in the same account, a Drive folder in another account, a
relay or a file.

## 4. Findings in today's code, ranked by the cost of fixing them later

Paths are under `app/lib/`. "Now" means before or with the first sync
story; "later" means after sync has shipped and files written by it sit in
people's Drives.

### S1. A file's Drive id is planned as part of the shared row

**What.** `photos.drive_file_id` (`core/data/tables/photos.dart:98`),
`documents.drive_file_id` (`tables/documents.dart:41`) and
`reports.drive_file_id` (`tables/reports.dart:53`) are registered as
`ColumnRole.shared` (`core/data/write/table_registry.dart:327`, `:607`,
`:820`). The foundations review's reason was that the id "is the same for
every account that can see the file". Nothing writes any of the three yet.

**Why it matters.** The spike removed that reason: an id is usable only by
an account whose app was granted that file. As a shared field it would
merge "later wins" between phones, so: with any option where files sit in
more than one place (C, D, E), phones would overwrite each other's ids for
ever; when a folder is lost and set up again (O20: "losing the folder never
loses data"), every photo row would change and be sent to every phone; and
a phone that reads an id it can't open shows a broken photo.

**Change.** D69: where a file is in Drive is found, not stored in shared
rows. A file in Drive carries its row id as a tag (5.3); a phone looks it
up and keeps the answer in a local table. The three columns become
`ColumnRole.local` in the registry and are never written. They keep their
names (D6) and need no migration.

**Cost.** Now: three registry lines, and one sentence in three table
comments. Later: a migration of every photo, document and report row on
every phone, through sync.

### S2. There is no stamp per field, and the change log covers part of the data

**What.** SYN-4 merges "field by field" with "the later one wins". Today a
row has one `updated_at` (`tables/common.dart`). The `changes` table holds
field changes only for the tables with history on: `ChangeRecorder` returns
at once for the others and for every insert
(`repositories/change_recorder.dart:56`, `:57`). Order between phones would
be the phones' wall clocks.

**Why it matters.** Without a stamp per field a merge can only take whole
rows, which loses one of two edits to different fields. With wall clocks, a
phone ten minutes slow loses its edits to values its user had already seen
replaced. A throwaway simulation of this design's rules (three phones, one
ten minutes slow, one a day fast; 300 runs) lost 23,719 such edits with
wall clocks and none with the stamps of 5.5, and converged in every run.

**Change.** D66 and D67: a local table of stamps, one row per shared row,
written by a second change sink in the same transaction as the write
(`write/change_sink.dart:63` already says "the sync pass adds its own
sink"). The `changes` table stays what it is, the history a person reads
(LOG-9), and travels as rows. The foundations review's "not recommended: a
column of timestamps per field" stands: this is one table, not a column
per field.

**Cost.** Now: one table and one sink, with no change to any repository.
Later: the same, but the first merge of two phones would be by whole rows.

### S3. The write path reports only the columns that changed

**What.** `RowChange.before` and `after` "hold only the shared columns
that changed" (`write/change_sink.dart:20`; `write/row_writer.dart:131`).
A merge takes a registry group whole (`table_registry.dart:144`), so that a
CHECK over several columns holds (D8).

**Why it matters.** A user changes an entry's end date only. The record
would carry `end_date` alone, and a phone that merges it beside another
phone's change to `start_date` could store an end before its start, which
the CHECK refuses.

**Change.** `RowChange` also gives the row as stored after the write, and
the sync sink writes every column of a group when any of them changed.

**Cost.** Now: one field and its tests. Later: the same, plus held records
on real data.

### S4. Some reads assume a row is the only one of its kind

**What.** `PlanRepository` reads "the property's draft" with
`getSingleOrNull` and `watchSingleOrNull`
(`repositories/plan_repository.dart:168`, `:193`, `:197`), which throw when
there are two. Two phones that each start "Edit plan" offline make two
drafts. `core/data/` has 62 `getSingle` or `getSingleOrNull` calls; most
are by id and safe.

**Why it matters.** A merge can't be refused (D11), so the plan screens
would throw on a state the app itself made.

**Change.** A scan story lists each single-row read of a shared table that
isn't by id. Each gets one of: an id derived from what names the row (D1),
so two phones make one row; or a read that takes the first by a stated
order, with a repair rule in the registry (5.5, rule 9).

**Cost.** Now: one scan and a handful of reads. Later: crashes found on
phones.

### S5. A person is an install

**What.** `created_by`, `updated_by` and `reminders.owner_id` hold the
install's `local:<uuid>`
(`repositories/local_settings_repository.dart:10`, `:101`). "You" is "this
install's id" (`features/log/entry_providers.dart:20`), and a phone shows
only reminders whose owner is its own id
(`repositories/reminder_repository.dart:189`). D4 decided that "a member
has one or more actor ids"; no table says which.

**Why it matters.** This is MVP, not sharing: on the owner's second phone
every entry made on the first reads "Another user", and the chores SCH-8
and O5 promise "across a member's phones" don't appear.

**Change.** D75: two small shared tables, people and the installs that are
theirs, made when sync is turned on (5.10). No row is re-stamped.

**Cost.** Now: two tables in the sync schema change. Later: the same, after
users have seen "Another user" on their own work.

### S6. Rows arrive out of order, and every table has foreign keys

**What.** 36 foreign keys (`tables/*.dart`), checked on every statement
(`core/data/database.dart`, `PRAGMA foreign_keys = ON`).

**Why it matters.** Phone C reads B's stream before A's and meets a photo
whose entry it doesn't have yet. An insert that fails must not stop the
rest (F5 of the foundations review: "one refused row can stop a whole
sync").

**Change.** D71: a merge runs in one transaction with the foreign key
check deferred to its end; what still has no parent then, what a CHECK
refuses and what names a table or column this build doesn't know is
**held** in a local table, counted in the sync status, and tried again
after every merge and every app update.

**Cost.** Now: part of the merge story. Later: none extra, but it must be
in the first version, since it decides the transaction's shape.

### S7. Derived values and repairs have no single "run again"

**What.** Each derived value is rerun by the method that changes its
input: `_applyTimeline` (private, `repositories/plan_repository.dart:468`),
`reassignEntryVersions` (`log_entry_repository.dart:381`),
`deriveBoundary` (`property_repository.dart:699`), `deriveOwners`
(`property_owner_repository.dart:218`), `deriveAccountNumbers`
(`appraisal_account_repository.dart:201`), `deriveGeometry`
(`map_feature_repository.dart:341`). The registry's `RowRule`s
(`table_registry.dart:151`) state rules "so the sync design pass can give
it a repair rule"; nothing runs them.

Two derived columns also hold something no function works out today.
`plan_versions.status` is registered as derived (`table_registry.dart:342`)
but "draft" is a fact the writers set (`plan_repository.dart:183`, `:261`,
`:581`, `:931`), and `_applyTimeline` reads only saved versions. And a
property's `appraisal_district` columns are "a copy of the county
directory's district, taken when the county was picked"
(`table_registry.dart:240`).

**Why it matters.** A merge writes rows without going through those
methods, so plan versions, entries' versions, boundaries and feature
shapes would be stale until some later local edit. And derived columns
don't travel (D7): a phone that receives a plan version can't tell a draft
from a saved one, and a property arrives with no district, unless each can
be worked out from the columns that do travel.

**Change.** D72: one after-merge step, called with the properties and
tables a merge touched, that reruns every derivation and repair for them
in the merge's transaction. Each derivation is registered beside its
table, and a test fails for a derived column or a repair rule with none.
Every derived column must be worked out from shared and set-once columns
alone: a version is a draft exactly when it has no `effective_from` (true
of every writer today: the two drafts are made without one, and both ways
of saving set it), and the district copy is read from the bundled
directory by `county_fips`. One test sends each table's row through the
merge with its shared and set-once columns only and expects the derived
columns the first phone had.

**Cost.** Now: one function that calls six, two small derivations, and a
registry of them. Later: the same, plus stale data to explain, and plan
versions that arrive on a second phone in no state at all.

### S8. The one merge helper that exists has the wrong shape

**What.** `PlaceWrites.storeFromAnotherPhone` (`core/data/place_writes.dart:343`)
takes "the rows as a merge leaves them", soft-deletes live rows that
aren't among them, and stamps with this phone's stamp. Nothing calls it.

**Why it matters.** A merge by statements never has "all the rows", so
this would delete placements another phone hasn't sent yet. Its tests pin
the behavior.

**Change.** The merge story removes it and its tests. What it needs from
it is the last step, `derive`, which D72 calls.

**Cost.** Now: a deletion. Later: a trap for whoever builds the merge.

### S9. A background task can't share the database with the screens

**What.** The database opens through `driftDatabase(name: databaseName)`
with default options (`core/data/providers.dart:57`). SYN-5 and NFR-8 run
sync every 15 minutes through WorkManager, which runs Dart in its own
isolate. Android's backup rules name the database and its rollback
journal only (`android/app/src/main/res/xml/backup_rules.xml:23`).

**Why it matters.** Two unshared connections mean "database is locked"
errors and screens that don't refresh after a background merge.

**Change.** One story, before background sync: open with drift's sharing
across isolates, prove on a phone that a background write refreshes an
open screen, and keep the journal mode (or change the backup rules and
their test with it).

**Cost.** Now: one option and a device check. Later: the same; listed so
it isn't found in the field.

### S10. Three accepted rules aren't built for the older screens

D41 (a Save changes only what the user changed), D45 (`WriteRefused`
everywhere) and D48 (a late answer never closes a screen the user has
since been given) were accepted "before sync" and built for new code only
(review-v0.4.0.md items L1 and L2; map-overlays-small-screens.md 9.3).
**I confirm D41 as the sync design's rule**: with it, a form left open
while a merge lands can't undo the merge, and the merge never has to
change what an open form shows. The three stories go first in the sync
sprint, as planned.

### S11. Older tables' numbers and text aren't type-checked (D63, Q262)

D63 left the pre-v7 tables' INTEGER and REAL columns, and Q262 a blob in a
TEXT column, to this pass. **No table rebuild is needed.** A value from
another phone reaches a row only through the merge, which reads JSON and
checks each value's type against the column's before it binds it (D71); a
value of the wrong type is held. A hand-edited backup is the restore's
concern, as today.

### S12. A restore on a syncing phone

`DeviceIdentity.renew` (`core/data/device_identity.dart`) already gives a
restored database a new device id. With sync, the restored database also
carries the other phone's reading positions and unsent records. Rule
(5.9): after a renewal the phone keeps its stamps and unsent records,
starts a new stream, and reads every stream from the start. And a restore
on a syncing phone says first that sync will bring the property up to
date again, so it isn't a way to undo.

## 5. The design

### 5.1 Principles

1. **Local first.** Every screen reads and writes the local database and
   never waits for sync (SYN-1). Sync is a separate worker that can stop at
   any point and start again.
2. **Statements, not instructions (D66).** What travels is a statement:
   "this field of this row has this value, stamped S". Merging is keeping,
   for each field, the statement with the highest stamp. So any file can be
   applied any number of times, in any order, from any place, and every
   phone ends with the same rows. This is what lets a change file, a full
   copy, a relay and a file handed over by a person all go through one
   merge, and what makes a retry, a restore or a second route harmless.
3. **A phone writes only its own files, and never changes one (SYN-3,
   D68).**
4. **One store interface (D69).** The engine never sees a Drive id, a
   folder or a scope. The Drive adapter is the only code that does.
5. **Everything outside the phone is a wire format and untrusted input
   (D70, D71).**
6. **Found by id, never by name or path.**

### 5.2 The parts, and where they live (D10)

| Part | Where | What it is |
| --- | --- | --- |
| Stamps, records, the merge decision, file encoding and decoding, the snapshot's cover | `core/domain/sync/` | Pure Dart, no Drift, no clock: given a row, its stamps and a record, what to write. NFR-9's "merge logic" tests are here |
| The sync sink, the stamps, the outbox, the merge applier, held records, the after-merge step, the runner | `core/data/sync/` | The only code that writes shared rows outside the repositories, through one new `RowWriter` entry |
| `SyncStore` (the interface) and `DriveSyncStore` | `core/platform/` | List, read and write streams, snapshots and files of one property's store. A fake store in tests, so the whole engine is tested with no network |
| `GoogleAccount` (the interface) | `core/platform/` | Sign in, sign out, a Drive pass when asked, "needs the user" as an answer rather than a dialog |
| The background trigger | `core/platform/` | WorkManager behind an interface |
| Sync status and settings | `features/settings/`, a status line in `core/widgets/` | SYN-6 |

`SyncStore` in outline (the developer settles signatures): the property
stores this account can see; create a store for a property; a store's
streams, and the numbers of a stream's files after a given number; read a
file; write file number *n* of this phone's stream (writing the same
number again with the same bytes is not an error); list, read and write
snapshots; find, put and get a stored file by its row id, its part
(original or display copy) and its hash.

Drive is called with `http`, already in the stack, as the spike did
(`spikes/drive_sharing/lib/drive.dart`): about fifteen calls, with a
resumable upload for large files. `googleapis` isn't needed, so the
package it brings from another publisher needs no approval (Q256).

### 5.3 The layout in Drive

As the requirements draw it, with two additions under `_app/`:

```
Wildlife Plan Tracker/                       the app's folder
  Home Ranch/                                one per property
    _app/                                    app data, not for hand editing
      store.json                             what this folder is
      changes/<device id>/000000001.jsonl    one stream per phone (SYN-3)
      changes/<device id>/000000002.jsonl
      snapshot/<stamp>.jsonl.gz              full copies (SYN-12)
      display/<photo id>.jpg                 photos' display copies
    Plan/         Plan 2 - Management plan.pdf
    Photos/2026/  2026-03-14 Brush management 01.jpg
    Documents/    2026-04-02 Receipt - Seed.pdf
    Reports/      2026 Annual Report.pdf
    Activity Log                             the Sheet (SYN-8, Next)
```

The readable names shown are examples; the analyst sets the patterns.
Rules, fixed from v1.0:

1. **Tags.** Every folder and file the app makes carries private file
   properties (Drive's `appProperties`, "restricted to your app"):
   `wptKind` (`root`, `property`, `changes`, `snapshot`, `display`,
   `original`, `document`, `report`), `wptProperty` (the property's id)
   and, for a stored file, `wptFile` (its row's id) and `wptHash` (its
   SHA-256). The keys and values are permanent. Each fits Drive's limit of
   124 bytes a property.
2. **Finding.** A phone finds the app's folders and a row's file by tag
   and keeps the Drive ids it found in a local table. A cached id that
   answers 404 is looked up again. Nothing is ever found by its name or
   its place.
3. **`_app/` names are a wire format.** A stream's folder is the device
   id. A change file's name is its number, nine digits, from 1, with no
   gaps. They are never renamed.
4. **Readable names are worked out (D12)** from the entry's date and
   practice, the plan version, or the report's year, and the app renames
   its own files when those change. Two files may share a name; Drive
   allows it. A person renaming or moving a readable file breaks nothing.
   A person deleting one leaves its row; the app says the file isn't in
   Drive, and a phone that still holds it uploads it again.
5. **Change files are never changed or deleted by the app in v1.x.** They
   are small (a year of one phone is a few megabytes). Snapshots: the
   newest three are kept.
6. **Two folders for one property** (two phones turned sync on in the
   same minute): the one Drive created first is the store. A phone that
   made the other writes a snapshot of what it holds into the store and
   renames its folder "… (duplicate, safe to delete)".
7. **A folder in the trash or gone** is "folder not found" in the status,
   never recreated silently. "Set up sync again" makes a new store from
   this phone's copy (5.9).

### 5.4 The files

All are UTF-8 JSON Lines: a header line, then one record a line. Keys this
build doesn't know are ignored (D13).

**A change file.**

```
{"wpt":"changes","format":1,"schema":8,"app":"0.8.0","property":"<id>","device":"<id>","n":17,"count":2}
{"t":"log_entries","id":"<row id>","s":"<stamp>","by":"<actor id>","at":"2026-12-19T00:04:18.326Z","v":{"start_date":"2026-12-18","end_date":"2026-12-19"}}
{"t":"photos","id":"<row id>","c":"<stamp>","s":"<stamp>","by":"<actor id>","at":"…","v":{ every shared and set-once column }}
```

- `t`, and the keys of `v`, are SQL names (D6). Values are as the
  `changes` table writes them (`changeValue`,
  `repositories/change_recorder.dart:22`): JSON numbers, strings, `true`
  and `false`, `null`; dates as `YYYY-MM-DD`; instants as UTC text to the
  millisecond.
- `s` is the stamp of every field in `v`. `by` and `at` are the row's new
  `updated_by` and `updated_at`.
- `c` is there when the record makes the row; `v` then holds every shared
  and set-once column.
- A record that changes one column of a registry group carries the whole
  group (S3). A delete is `deleted_at` in `v`, nothing more (D3).
- Derived and local columns never appear (D7).
- A `changes` row (history) travels as a record of the table `changes`
  with `c`: it is made once and never merged.
- Records made by one local transaction are never split between files.

**A snapshot.** The same records, one for every shared row of the
property, deleted rows included, gzip-compressed:

```
{"wpt":"snapshot","format":1,"schema":8,"app":"0.8.0","property":"<id>","device":"<id>","made":"<stamp>","covers":{"<device id>":17,"<device id>":230},"rows":5231}
{"t":"log_entries","id":"…","c":"<stamp>","s":{"amount":"<stamp>","notes":"<stamp>"},"s0":"<stamp>","by":"…","at":"…","v":{ … }}
```

- Here `s` gives a stamp for each column that has its own, and `s0` the
  stamp of every other column.
- `covers` says, for each stream the writer had read, the last file whose
  records are all in the snapshot.

So a change record is a snapshot record with some of the fields, and one
function applies both.

**`store.json`:** `{"wpt":"store","format":1,"property":"<id>","store":"<a new id>","created":"…"}`.

**What a reader does with a file it can't fully use** is in 5.11.

Size limits, so a planted file can't exhaust a phone: a line of at most
4 MB, a change file of at most 16 MB. The developer checks the largest
real record (a boundary with many points) against the first.

### 5.5 Stamps and the conflict rules (SYN-4)

**A stamp** is a hybrid clock value, written so that text order is time
order (D67):

```
2026-12-19T00:04:18.326Z-0000-<device id>
```

the phone's UTC clock to the millisecond, a counter, and the device id. A
phone's next stamp is later than every stamp it has made **or merged**:
if its clock is behind what it has seen, it keeps the time it has seen and
raises the counter. `updated_at` stays the phone's real clock, for people
to read. A phone's last stamp is one local setting.

**The rules.**

1. **The unit is a column, or a registry group taken whole** (F5, D8).
2. **For each unit, the highest stamp wins.** The losing value isn't
   applied. Two different statements never have the same stamp, since the
   device id is in it.
3. **"Later" means later for the person.** Because a phone's stamps pass
   everything it has merged, an edit made after seeing another phone's
   value always wins over that value, whatever either clock says. Two
   edits made without seeing each other are ordered by the clocks, then
   the counter, then the device id: arbitrary when clocks disagree, but
   the same on every phone.
4. **The earlier value is kept** (SYN-4): for the tables whose history is
   on, both edits are `changes` rows, and both travel, so each phone's
   history shows both in order. For every table, the losing statement
   stays in its phone's change file in Drive. Turning history on for
   another table is one registry flag (LOG-9 decides which).
5. **A delete is a field.** A delete and an edit of another field both
   stand: the row is deleted with the edit in it, and "restore" (LOG-10)
   brings it back edited. A delete against a restore: the later wins.
6. **Set-once columns** (`id`, `created_at`, `created_by`, `property_id`
   and the others the registry marks) come from the making with the
   lowest stamp. This only matters for a row two phones each made with
   the same derived id (D1, D19, D27, D50).
7. **Derived columns are worked out again after the merge** (D7, D72) and
   are never sent.
8. **`updated_at` and `updated_by`** are those of the row's highest-stamped
   statement, so "Last changed by" is the same on every phone.
9. **Repairs** run after the merge, in its transaction, give the same
   result on every phone, are not stamped and are not sent (D72):
   - a live row whose parent is deleted takes the parent's `deleted_at`
     (D3; the registry's rules for placements, measurements, surveys,
     lines and harvest records);
   - of two live drafts of one property, the one made later stays and
     the other is soft-deleted with its practices and files (S4);
   - a plan version is a draft exactly when it has no `effective_from`
     (S7): `status` is derived and doesn't travel, so the step sets it,
     and the registry's rule at line 362 then holds by construction.
   Other registry rules ("a row with no date and no shape says nothing
   and is ignored") are already reading rules and need nothing.
10. **A merge never validates and never refuses** (D11). A record that
    can't be stored is held (S6), counted, and tried again.
11. **A merge never changes an open form.** The form saves only what its
    user changed (D41), a placement change is refused when the dates it
    showed have changed (D40), and when the current property is deleted
    by another phone the app selects the fallback through D25's one
    function, so open tools are asked first (D43).

**The cases people will meet.**

| Two phones, without seeing each other | Result |
| --- | --- |
| Change different fields of one entry | Both changes stand |
| Change the same field | The later stands; the earlier is in the entry's history |
| One edits an entry, the other deletes it | Deleted, with the edit kept inside it |
| Both tally the same spotlight count | The lines add (D58) |
| Both pick an icon for the same symbol, or answer the same report field | One row (derived id); the later value stands (D27, D50) |
| Both link the same feature to an entry | One link (D19) |
| Both move the same feature | Two placements; the map history's order decides which counts (D35) |
| Both start "Edit plan" | The later draft stays; the other can be restored |
| Both activate a plan version | Both exist; the timeline is worked out again (D7) |
| One deletes a survey while the other adds counts to it | The counts take the survey's deletion (census design 6.2) |

### 5.6 A sync run

One run at a time on a phone, for one property after another:

1. **Send.** Unsent records are cut into the next numbered file, and that
   file's number and bytes are fixed in the database **before** the first
   upload attempt. A retry uploads the same bytes; if the number is
   already in Drive, the upload is skipped.
2. **Fetch.** List the streams; for each other phone's stream, read the
   files after the last one merged, in order. A missing number is waited
   for, never skipped (Drive's listings can lag).
3. **Merge**, in one database transaction, with foreign keys checked at
   its end: apply the records, retry what was held, hold what still can't
   be stored, run the after-merge step, and move the reading positions.
   Screens refresh once.
4. **Files.** Upload queued originals and display copies; download
   display copies for photos this phone lacks (5.7).
5. **Snapshot**, when one is due (5.8).
6. **Status** (SYN-6): the last good sync, records and files waiting,
   records held, and one of: off, up to date, syncing, waiting for a
   network, sign in again, folder not found, update the app, error.

**When** (SYN-5): when the app opens or returns to the front; 30 seconds
after the last local change; when a network returns; every 15 minutes in
the background (WorkManager's shortest period); and "Sync now".

**Stopping anywhere loses nothing** (NFR-4): a record is written in the
same transaction as the row; a file's bytes are fixed before it is sent;
a merge and its positions are one transaction; a large upload resumes.

**Errors.** An expired pass is renewed quietly. If Google needs the user
(consent withdrawn, account removed), the status says "Sign in again" and
nothing is shown from the background. Rate limits and server errors back
off. No error stops local work.

**The clock.** If Drive's time and the phone's differ by more than five
minutes, the status says so as advice (NFR-15). Nothing is refused.

### 5.7 Photos, documents and built reports

- A file's identity is its row id and its hash (D12). In Drive it is
  found by its tag (5.3).
- **Up.** A photo's original goes to `Photos/<year>/` under its readable
  name, unmodified (PHO-3), and its display copy to `_app/display/`. A
  document goes to `Documents/` or `Plan/`, a built report to `Reports/`
  (RPT-3). The queue is `file_states.upload_state`
  (`tables/file_states.dart:33`). "Only on Wi-Fi" (PHO-6) is a per-phone
  setting that holds back originals, documents and reports; display
  copies and change files always go.
- **Down.** A phone that receives a photo's row fetches its display copy
  (a few hundred kilobytes) by itself. Originals, documents and reports
  are fetched when opened. A downloaded original, document or report is
  checked against the row's hash.
- **Why display copies travel:** the report is built from them
  (`core/data/report_photo_copies.dart`), and a second phone shouldn't
  download a year's originals (100 to 300 MB) over a rural connection to
  show thumbnails.
- "Not uploaded yet from the phone that has it" is a state the screens
  show, not an error. The report's size estimate counts such photos by
  name (v0.6.0 observation 36).
- **Deleted rows' files** leave Drive by the same later sweep as the
  phone's (D3): to Drive's trash, 30 days after the delete, so "restore"
  still finds them. The analyst sets the number with LOG-10.
- A Viewer builds a report as a file to share and records nothing
  (reports.md 6.11).

### 5.8 Snapshots (SYN-12)

A snapshot is the property's whole merge state (5.4). It has three uses,
which is why it is MVP (Q272):

- turning sync on writes the first one (SYN-11);
- a new phone starts from the newest readable one, sets its reading
  positions from `covers`, and reads on (SYN-12);
- "Send changes" hands one over (option E).

A phone writes one when the newest in the store is over 30 days old and
at least 500 records have arrived since, when it finds none, and after
"Set up sync again". Two phones writing at once is harmless. Since the
first rows of a property exist only in a snapshot (the streams start
after it), a store must always hold one: a phone that finds none writes
one before anything else.

A snapshot of five years (about 5,000 entries and their rows) is a few
megabytes before compression and is written and read as a stream, a line
at a time.

### 5.9 Turning sync on (SYN-11), a second phone, and a restore

Signing in lists what will happen and asks once (Q273). Then, for each
property:

| The account's Drive | This phone | What happens |
| --- | --- | --- |
| No store for this property id | Has the property | **SYN-11.** Make the store; give every row its starting stamps; write the first snapshot; queue every file. Nothing local changes |
| A store | Doesn't have the property | Offer "Add Home Ranch to this phone"; read the newest snapshot and the files after it |
| A store | Has rows with the same property id (a backup restored here earlier) | Merge both ways: read the store, then write a snapshot of the result. Rows are never deleted by this; where both sides changed a row before sync, the later `updated_at` wins for that row |
| A store named "Home Ranch" | Has a different property also named "Home Ranch" | Two properties. The screen says so and why (they were made separately). The app doesn't combine them |

**Starting stamps.** A row that has no stamps yet (made before the sync
schema, or before sync was on) has, for every field, the stamp made from
its `updated_at` and this phone's device id. From the sync schema on,
stamps are kept for every write whether or not the phone syncs, so a
property that syncs later merges by field from that day.

**Stopping.** "Stop syncing on this phone" keeps every row and file on
the phone; the property is local-only here and the other phones carry on.
Signing out does the same for every property (USR-3).

**Another account.** A phone that signs in to a different Google account
doesn't move a property there by itself, which would make a second
store. The property shows "Synced with another account", with "Move this
property to this account's Drive" (5.10).

**A restore** (SYN-10) replaces the database, so the phone gets a new
device id as today (D4). It then keeps the restored stamps and unsent
records, starts a new stream and reads every stream from the start (S12).
The property ends as the store has it, with anything the backup had that
the store lacked added. The Restore screen says so first when the phone
syncs.

### 5.10 People, roles and sharing

**In the MVP** (S5, D75):

- `members`: one row per person and property: `property_id`, a display
  name, `role` (text with no list CHECK, D17: `owner`, `editor`,
  `viewer`), `status` (`active`, `invited`, `removed`), and the Google
  account's address and permanent number when the person has their own
  account. A UUID v4 id: a person is not derived from an account (Q270).
- `member_actors`: one row per install and property, with a UUID v5 id
  from the two (D1, D19): `actor_id` and `member_id`, the one field that
  changes.
- Turning sync on asks "Your name" and makes both rows. A phone that
  joins shows the property's people and asks "Who is using this phone?",
  with the person whose Google account matches chosen already, and
  "Someone new".
- "You" is "an install of my person". A phone schedules the reminders
  whose owner is an install of its person (SCH-8, O5).
  `reminders.owner_id`, `created_by` and `updated_by` keep holding actor
  ids and are never rewritten (D4).

**Sharing, by route A** (the private APK; the screens are the analyst's):

- *Invite:* an Owner enters an address and a role. The phone asks for the
  wider scope if it lacks it, shares the property folder in Drive (writer
  for an Editor or Owner, reader for a Viewer; Google sends its email),
  adds a `members` row as `invited`, and offers a link or code holding the
  folder's id to send to the person.
- *Join:* the invited person signs in, opens the link, grants the wider
  scope (one warning screen), and the phone takes the second row of 5.9's
  table.
- *Remove* (USR-7): the Owner's phone removes the Drive permission and
  sets the member `removed`. Their entries stay. Their change files stay
  in the folder but are theirs to delete; every phone and every snapshot
  already holds what was in them.
- *Roles:* the app refuses a write a role doesn't allow at the one write
  path, as `WriteRefused` "not allowed" (D5, D45). Drive stops a Viewer's
  phone from writing files. A merge doesn't judge roles: members are
  people the Owner chose. Every record names its actor, so a later
  version could.
- *The rest of the members design* (who may remove a co-owner, "at least
  one Owner" when two change roles at once, what a removed member's phone
  shows) is a short design of its own when sharing is scheduled. Nothing
  in the MVP depends on it beyond the two tables.

**"Move this property to my Drive"** (Q269, replacing O20's transfer).
Drive moves ownership of one file at a time between personal accounts and
only when the receiver accepts; the spike showed an app can't accept under
`drive.file`; and files that members' apps made keep their owners
whatever happens to the folder. So ownership isn't transferred. A co-owner
taps "Move this property to my Drive": their phone fetches the files it
lacks, makes a new store in their account from its own full copy (5.9,
first row), and members are invited again. The old folder is left as it
is. This is also "Set up sync again" after a lost folder, and the route to
a relay or back.

### 5.11 Phones on different versions, and what v1.0 fixes

Before v1.0 (O15): a phone doesn't apply a file whose `schema` is higher
than its own; the status says "Update the app on this phone". It keeps
sending. If a format must change before v1.0, the new version writes a
fresh snapshot in the new format and ignores older files.

From v1.0:

1. **Shared schema changes only add:** a new table, or a new column that
   is nullable or has a default. A shared table, column or value is never
   renamed or given a new meaning (D6), and never changes its role
   (shared, derived, local, set-once), its type or its merge group. A
   group never gains or loses a column. Lists that grow have no CHECK
   (D17).
2. **A higher `format`** means the file isn't read: "made by a newer
   version" (as D56 for backups).
3. **A higher `schema`** is read. The phone applies the fields it knows
   and **holds** the rest of the record (unknown table, unknown column, a
   value a CHECK refuses). It never writes the fields it doesn't know, so
   it can't undo them elsewhere. After the app updates, held records are
   applied.
4. **An older file** is always readable: rule 1 means an old record is a
   valid new one.
5. A change that can't be made by adding needs an architect's design with
   a way to read old records.
6. Permanent from v1.0: the stamp's text form; the record keys (`t`,
   `id`, `c`, `s`, `s0`, `by`, `at`, `v`); the header keys; the names
   under `_app/`; the tag keys and values; the derived-id namespace and
   name format (`core/domain/ids.dart`), already permanent.
7. The sync schema change raises the schema version, so an older app
   calls a newer backup "made by a newer version" (D56).

### 5.12 Sign-in, credentials, background work and packages

- **Packages.** `google_sign_in` and `workmanager` are approved
  ("Later sprints"); each is checked for maintenance when added. `http`
  and `crypto` are in the stack. Compression is `dart:io`'s. No
  `googleapis`. "Only on Wi-Fi" needs to know whether the network is
  metered: a few lines of the app's own Android code behind an interface,
  as for keeping the screen on (O76), rather than a package from another
  publisher.
- **Credentials.** An Android OAuth client for
  `com.wildlifeplantracker.app` with the release key's fingerprint, one
  with the debug key's, and the web client id passed at build time from a
  secret, as the spike does. None is in the repository. A build without
  the web client id shows sync as unavailable. Play App Signing, later,
  adds a third fingerprint. The Drive API must be on in the project (the
  spike's first run failed for that).
- **Scope (D76).** The app asks for `drive.file`. A build may be allowed
  one wider scope for sharing (Q266), asked for only on a phone that
  shares or joins. The Play Store build has that switched off until Q267
  is settled.
- **Tokens (NFR-6).** With `google_sign_in` 7 the app holds no long-lived
  token: Google Play services keeps the grant and hands out hour-long
  passes, which the app keeps in memory. NFR-6's "kept in the Android
  Keystore" should read "the app stores no sign-in token" at the next
  requirements export.
- **Testing status (Q271).** In "Testing", Google ends grants after 7
  days. Published "In production" with only `drive.file`, there is no
  review beyond the app's name. With the wider scope added for the
  private APK, "In production" shows the unverified-app screen and is
  capped, which the personal-use rule allows.
- **Background (S9).** The 15-minute task opens the same database through
  drift's shared isolate, asks for a pass without showing anything
  (check 1.6), and runs 5.6. If Android won't give a pass in the
  background, background runs do nothing and the foreground triggers
  carry SYN-5; the status says when the last sync was.
- **Screens after a wait (D48).** A sync never navigates. Its results
  reach screens as database changes and a status.

## 6. The data model: what changes, and what must not

### 6.1 What changes

One schema change (v8, D9), in the sprint that starts sync. Nothing
existing is renamed, dropped or rebuilt.

| Change | Scope | What it holds |
| --- | --- | --- |
| New `sync_stamps` | Local | One row per shared row: its table, id and property; the stamp of its making; the stamp of its fields in general; and, as one JSON object, the stamp of each field or group that has changed since. Written in the transaction of every write to a shared row, synced or not |
| New `sync_outbox` | Local | Records not yet sent, in order, per property; and the number and bytes of a file once cut, until its upload is confirmed |
| New `sync_stores` and `sync_streams` | Local | Which store a property syncs with on this phone, its state and last good sync; and, per stream, the last file merged |
| New `sync_held` | Local | Records that couldn't be stored, with the reason (no parent yet, a CHECK, a wrong type, an unknown table or column) |
| Where a file is in a store | Local | The Drive id found for a file's original and display copy, beside `file_states` (the developer chooses a column or a table). Never in a shared row (S1) |
| New `members` | Shared | 5.10. `property_id` and the id set once; name, role, status, account address and number each a field of its own |
| New `member_actors` | Shared | 5.10. A derived id; `member_id` is the one field that changes |
| `photos`, `documents`, `reports`: `drive_file_id` | Registry only | From shared to local; never written; the names stay (D6) |
| `RowChange` | Code | Also gives the row as stored after the write (S3) |
| `RowWriter` | Code | One new entry for the merge: it writes shared and set-once columns as given, stamps nothing from this phone's clock, and reports only to history. The write-path scans allow it in `core/data/sync/` alone |
| `changes` | None | Rows are also inserted as received from other phones, unchanged. Its shape stays |
| `local_settings` | Keys | The phone's last stamp; the signed-in account; "only on Wi-Fi". After a device id renewal the reading positions are cleared (S12) |
| The registry | Data | A derivation named for every derived column and a repair for every rule that needs one (S7); `members` and `member_actors`; the new local tables |

New shared tables follow D63 (type and range in one CHECK) and D17 (no
CHECK on a list that grows).

### 6.2 What must not change

- Row ids, and that a row made twice from the same parts has one id (D1).
  The derived-id namespace and name format (`core/domain/ids.dart`).
- The names of shared tables, columns and enum values (D6); a column's
  role; a merge group's members (5.11).
- The common columns, and soft deletes (D3). Sync adds no column to any
  existing table.
- Actor ids in `created_by`, `updated_by` and `reminders.owner_id` (D4).
  Signing in rewrites nothing.
- The one write path (D5). Sync is a second sink and one merge entry, not
  a second way to write.
- The `changes` table as the history people read. It doesn't become the
  sync log.
- "Derived values don't travel" (D7) and "a merge doesn't validate" (D11).
- Files named on the phone by checked ids, never by a path from a row
  (D12).
- The backup (SYN-10): still the whole database and the files. It now
  carries the sync tables, which is what lets a restored phone send what
  the old one hadn't.

## 7. Risks

| # | Risk | Likelihood | What limits it |
| --- | --- | --- | --- |
| 1 | Check 0.1 fails: one account's app can't see its own files from a second phone | Very low | Run it before any story is written. If it failed, the store would have to be something other than `drive.file` even for the MVP |
| 2 | A merge bug spreads wrong data to every phone | Medium, and the worst | The merge decision is pure and small; a property test applies random records in random orders, twice, through snapshots, and expects one result (the simulation behind S2, as a unit test). Change files are never deleted, so a fixed version can read everything again from a snapshot. The "turn sync on" screen offers "Export a backup first" |
| 3 | Google changes what `drive.file` or the picker allows, or its rules for the wider scope | Medium, over years | One store interface; options E and F need neither |
| 4 | The wider scope in the private APK: a bug or a tampered build could reach every Drive file of both accounts | Low | Asked only on phones that share; release builds come only from CI with the owner's key; check 2.6 may narrow it to "read all, change only its own" |
| 5 | A phone's clock is badly wrong | Medium | Stamps follow what the phone has merged, so an edit after a merge still wins; `updated_at` shows the wrong time and the status advises |
| 6 | A stream file is missing or damaged in Drive (a person tidied `_app/`) | Low | Readers wait at a gap, never skip. Any phone that had read past it writes a snapshot, and readers move to its cover |
| 7 | Phones on different versions hold many records | Certain after v1.0, small | Held records apply after the update; the status says "Update the app" on the older phone; schema changes only add |
| 8 | Android delays or blocks background work, or gives no pass in the background | Likely on some phones | Foreground triggers do SYN-5's first three cases; the status shows the last sync. Check 1.6 |
| 9 | Listings lag behind uploads | Known | Numbered files with no gaps; nothing depends on a listing being complete. Check 1.7 measures it |
| 10 | Two stores for one property (two phones at once; a sign-in with another account) | Low | 5.3 rule 6; 5.9's "another account" rule |
| 11 | Drive is full, or the account loses access | Low | Uploads fail into the status; nothing local stops |
| 12 | "Testing" status ends grants weekly | Certain until Q271 | Publish "In production" |
| 13 | The stamps table slows saves (NFR-3) | Low | One small write per changed row, in the same transaction. Measured on the device checklist |
| 14 | A restore is used to undo and sync redoes it | Medium | The Restore screen says so first |
| 15 | A member's addresses and names sit in rows every member's phone holds | By design | Said on the invite screen; nothing leaves the members' phones and Drives |

## 8. Follow-up checks

Each turns something I believe, or Google's pages imply, into something
seen on a phone. Batches 0 and 1 use the spike app as it is or with small
additions; batch 2 changes one line (the scope) and needs the wider scope
added to the consent screen; batch 3 adds Android code to the spike.

**Batch 0: now (Q264). No change to the spike app.**

| # | Check | Passes when | If it fails |
| --- | --- | --- | --- |
| 0.1 | One account on two phones (1.5) | The second phone lists and reads the first's files, and the first the second's | Stop; the MVP's store is redesigned |
| 0.2 | Where `b3.json` went (1.5) | Either answer | In A's folder: a member's app can put files into the owner's folder unseen, so a member's originals can land there under options C and D. Elsewhere: they can't |

**Batch 1: one account, `drive.file`. Before the Drive stories (section
11, group D) are written.**

| # | Check | Why |
| --- | --- | --- |
| 1.3 | On the second phone, find the folder with no pasted id, by a file property set when it was made (`appProperties`) | 5.3 rule 2 |
| 1.4 | "Disconnect", sign in again: the earlier folder and files are still listed | Whether withdrawing consent orphans a store |
| 1.5 | Use it for eight days in "Testing": does it ask again? Then the same "In production" | Q271 |
| 1.6 | A WorkManager task, with the app closed, gets a Drive pass and lists the folder without showing anything | SYN-5's background case |
| 1.7 | Ten times: seconds from a file's creation on one phone to its appearing in the other's listing of the folder | SYN-5's "within a minute"; the skipped check 8 |
| 1.8 | Rename and move a file in Drive's own app, then trash one: found by its property; reported as trashed | 5.3 rules 4 and 7 |
| 1.9 | A 30 MB upload interrupted by airplane mode resumes | NFR-4, PHO-6 |
| 1.10 | What each consent screen says, word for word | Still unreported |

(1.1 and 1.2 are check 0.1's two halves.)

**Batch 2: two accounts, the wider scope. Before sharing stories are
written (Q266).**

| # | Check | Why |
| --- | --- | --- |
| 2.1 | With `drive` on both phones: the spike's checks 3 to 9 | Option A works at all; timings; the error after removal (USR-7) |
| 2.2 | With `drive` on B only and `drive.file` on A: does A's app see B's files in A's folder? | Whether the owner's phone needs the wider scope too. I expect it does |
| 2.3 | What the consent and warning screens say, in "Testing" and "In production" | What your spouse will be asked |
| 2.4 | A phone that holds `drive.file` asks for the wider scope later, without signing in again | D76: asked only when sharing |
| 2.5 | B's app reads the file properties A's app set | Whether a member's app can find files by tag or needs the ids |
| 2.6 | With `drive.readonly` and `drive.file` instead of `drive`: the same checks | A narrower grant: read all, change only its own |
| 2.7 | B's app creates a file in A's folder; who owns it, whose storage it counts against, and what A sees after B is removed | 5.10's "remove" |
| 2.8 | The account cap shown in the Cloud console for an unverified app | I recall 100; not confirmed |

**Batch 3: Google's picker. Only before the Play Store decision (Q267),
or sooner if you want option C kept warm.**

| # | Check | Why |
| --- | --- | --- |
| 3.1 | From Flutter, through the spike's own Android code: an authorization request with the picker trigger and a list of file ids; B selects A's file; B's app reads it | Option C exists on Android. Google documents it; Flutter's sign-in package doesn't expose it |
| 3.2 | A's app replaces the file's content five times; B's app reads each | A grant survives rewrites |
| 3.3 | B's second phone reads the file with no pick | A grant is the account's |
| 3.4 | How many ids the picker takes, and whether B can select them all in one action | How many fixed files are practical |
| 3.5 | After the pick, does the app's ordinary Drive pass (from sign-in's authorization) reach the file, or only the pass the pick returned? | How the adapter would be built |
| 3.6 | B picks A's folder: can B's app list it, read a file made before the pick and one made after? Can it create a file there, and can A's app see that file? | Option B. Expected: no, no, perhaps, no |

## 9. Decisions proposed

All **proposed** on 2026-12-19, to follow D65 in
[decisions.md](decisions.md) when the owner accepts them. D41 is confirmed
as the rule for sync (S10).

| # | Decision | Consequences |
| --- | --- | --- |
| D66 *(proposed)* | Sync carries statements, not instructions. A record says "this field (or merge group) of this row has this value, with this stamp"; a merge keeps, for each, the statement with the highest stamp. Applying any file any number of times, in any order and from any place, gives the same rows. A change file, a snapshot and a file handed over are the same records, read by one function. (SYN-3, SYN-4; 5.1) | A retry, a restore, a relay or a second route can't duplicate or lose anything. Every way of sharing in section 3 uses the same merge. |
| D67 *(proposed)* | A stamp is the phone's UTC time to the millisecond, a counter and the device id, as text that sorts. A phone's next stamp is later than every stamp it has made or merged. `updated_at` stays the wall clock. Stamps live in one local table, a row per shared row, kept for every write from the sync schema on; a row with none takes its `updated_at`. (SYN-4; S2; 5.5) | An edit made after seeing another phone's value always wins over it, whatever the clocks say. No table gains a column. |
| D68 *(proposed)* | A phone writes only its own stream: files numbered from 1 with no gaps, each one's number and bytes fixed before its first upload, never changed afterward. The app deletes no change file in v1.x. A reader waits at a gap and never skips. (SYN-3, NFR-4; 5.4, 5.6) | Two phones never write one file; an interrupted upload repeats exactly; a listing that lags can't lose a change. |
| D69 *(proposed)* | The sync engine reads and writes through one store interface and never sees a Drive id, folder or scope. In Drive, what the app makes is found by private file properties and ids, never by name or place; readable names are worked out and may change (D12). Where a file is in a store is local knowledge, never a shared column: `drive_file_id` becomes local and unwritten. (S1; 5.2, 5.3) | A store can be a folder in the same account, a folder in another account, a relay or a file. A lost folder is set up again without changing a row. A person can rename or move the readable files. |
| D70 *(proposed)* | Sync files are wire formats: a `format` (which reader), the writer's `schema` and app version, SQL names for tables and columns, values as `changes` writes them. From v1.0 a shared schema change only adds; a column never changes role, type or merge group; a group's members are fixed. The names under `_app/`, the record and header keys, the stamp's form and the file property keys are permanent. Before v1.0 a phone waits for an update rather than read a newer schema. (O15, D6, D13; 5.11) | Any v1.x phone reads any v1.x file; an older phone keeps working beside a newer one and catches up when updated. |
| D71 *(proposed)* | A sync file is untrusted input. A merge doesn't validate (D11) but it checks names against the registry, each value's type against its column, ids, sizes, and that a record's row belongs to the property the file is for. It runs in one transaction with foreign keys checked at the end. A record that can't be stored (no parent yet, a CHECK, a wrong type, an unknown table or column) is held, counted in the status, never blocks the rest, and is tried again after each merge and each update. No older table is rebuilt for type checks. (S6, S11; D8, D63, Q262) | One bad or early record can't stop a sync or throw on a typed read, and nothing is silently dropped. |
| D72 *(proposed)* | After every merge, in its transaction, one step reruns every derivation (D7) and every repair for what the merge touched. Each derived column has a registered function that works from shared and set-once columns alone; each registry rule that needs a repair has one. Repairs give the same result on every phone, aren't stamped and aren't sent: a live row under a deleted parent takes its `deleted_at` (D3); a version with no `effective_from` is a draft; of two live drafts the later stays. (S4, S7, S8) | Plan versions, entries, boundaries and shapes are right as soon as a merge lands, and a rule a merge can break has a stated outcome. |
| D73 *(proposed)* | A snapshot is every shared row of a property with its stamps and the last file of each stream it covers. Turning sync on writes one; a new phone starts from the newest; a store always holds at least one; "Send changes" hands one over. (SYN-11, SYN-12; 5.8) | One format serves a first upload, a new phone, a repair of a damaged stream and sharing by file. SYN-12 is part of the MVP. |
| D74 *(proposed)* | Turning sync on, joining and restoring never delete or replace rows; they merge. A property is the same property only when its id is the same; the app never combines two by name. A phone doesn't move a property to another account by signing in. After a device id renewal a phone keeps its stamps and unsent records, starts a new stream and reads every stream from the start. (SYN-10, SYN-11, D4; 5.9; S12) | No path to sync loses data, and a restore or a second account can't fork or empty a store. |
| D75 *(proposed)* | A person is a `members` row with an id of its own, not a Google account and not an install; `member_actors` says which installs are whose. "You", and whose reminders a phone shows, follow the person. The Google account is a field of the member, used to match a person when a phone joins and to share. Roles are a text field, enforced at the write path and by the store, not by the merge. (USR-4 to USR-6, SCH-8, O5, D4, D5; S5; 5.10) | The owner's two phones show one "You" from the MVP; one account can serve a household; sharing later adds rows, not a rewrite. |
| D76 *(proposed)* | The app asks for `drive.file`. A build may be allowed one wider Drive scope for sharing between accounts; it is then asked for only on a phone that shares or joins a property, and every phone on a shared property needs it. A build for the public doesn't have it until the owner decides Q267. (NFR-6; 3.2, 5.12) | A phone that doesn't share never holds more than its own files. The wider scope is a switch, not a design. |
| D77 *(proposed)* | A Drive folder's ownership isn't transferred. A property's home is moved by making a new store from a phone's full copy in another account ("Move this property to my Drive"), which is also how a lost folder is set up again. It replaces the transfer in O20; the rest of O20 stands. (5.10; the spike's check 10) | Nothing depends on Drive's ownership rules or on what another account's app can accept. |

## 10. Questions for the owner

Each stands alone. Q263 was the last number used.

**Q264. Will you run the two checks in section 1.5 now?** One account on
two phones (two minutes with the spike app) and a look in Drive for
`b3.json` (one minute). *Recommendation: yes, before the spike app is
removed. I am confident the first passes, but all of sync between your own
phones rests on it and it wasn't in the spike's run.*

**Q265. Should sync for your own phones be built now on the narrow Drive
permission, before sharing is settled?** It covers SYN-1 to SYN-7, SYN-11
and SYN-12. Sharing would follow as its own stories. *Recommendation: yes,
once check 0.1 passes. Nothing in it depends on how sharing is done.*

**Q266. How should you and your spouse share a property in the private
APK?** (a) The wider Drive permission (`drive`, or the read-all,
change-own pair if check 2.6 passes), asked for on each phone only when it
shares or joins. Google allows it without review for a few users you know;
each of you passes one "unverified app" screen. (b) One Google account
used by both phones: nothing more to build, but no separate accounts. (c)
Wait for a relay server or the picker route. *Recommendation: (a), with
(b) usable from the day your own phones sync. Batch 2's checks come first.*

**Q267. How should people who don't know you share, in a Play Store
release?** (a) Google's review of the wider permission: weeks, yearly
re-verification, possibly a paid assessment, may be refused, and each
sharing user grants their whole Drive. (b) A small relay server you run
for shared properties: no review, a narrow permission, but a service to
build, pay for and look after, and a privacy policy. (c) Google's picker
with a fixed set of files: no review and no server, but photos need a tap
for each batch. (d) No sharing between accounts in the first public
release beyond one account per household and "Send changes".
*Recommendation: decide at that phase; build nothing for it now. Today I
would choose (d) for the first public release and (b) after it.*

**Q268. Should the app have "Send changes" and "Get changes" by file?**
One file through Android's share sheet, merged on the other phone. Not
automatic, but it needs no Google account and no signal, and it is small
once sync exists. *Recommendation: yes, as a "Next" story after the MVP's
sync.*

**Q269. May "Move this property to my Drive" replace O20's transfer of the
Drive folder's ownership?** The spike showed the other account's app can't
accept an offer, and files other members' apps made wouldn't move with the
folder. A co-owner's phone would instead make a new folder in their own
Drive from its full copy, and members would be invited again.
*Recommendation: yes. Co-owners, and "at least one Owner", stay as O20
says.*

**Q270. Should the app ask "Who is using this phone?" once, rather than
treat a Google account as a person?** When a phone joins a synced property
it would show the property's people, with the one whose Google account
matches already chosen, and "Someone new". *Recommendation: yes. It is
what makes "You" right on your second phone, and it lets a household use
one account.*

**Q271. Will you publish the Google consent screen as "In production" when
sync ships?** In "Testing", Google ends every grant after 7 days, so each
phone would be asked again weekly. With only the narrow permission,
publishing needs no review of the permission. *Recommendation: yes, at the
release that first has sync.*

**Q272. May SYN-12 (a new phone starts from a snapshot) move from "Next"
to MVP?** Turning sync on has to write a full copy anyway (SYN-11), and a
second phone has to read one. *Recommendation: yes; it is the same code.*

**Q273. When you sign in, should the app sync every property on the phone
after one confirming screen, or ask for each?** SYN-2 says signing in
syncs automatically. A screen would list what will be sent to Drive and
what will be added to the phone from Drive, and warn when a property on
the phone and one in Drive share a name but aren't the same.
*Recommendation: one screen, then all of them; "Stop syncing on this
phone" per property afterward.*

## 11. Proposed stories, for the analyst

Named by intent, in build order. Tags in brackets suggest how each is
verified. Groups 1 to 3 need no Google account and no phone: they are
built and tested here with a fake store. Group 4 needs phones. I suggest
groups 1 to 3 as one sprint and group 4 as the next, with batch 1's
checks between them; the sharing stories wait for Q266 and batch 2.

### Group 1: before sync (already decided)

- **Every older form's Save writes only what its user changed** (D41;
  review-v0.4.0.md L1). For each of the five record updates and three
  list writes: a field changed underneath an open form survives the
  form's Save of another field, and history has one row for the form's
  change. [unit, widget]
- **Every refused write is `WriteRefused`** (D45; L2). [unit, and the
  existing scan]
- **A late answer never closes a screen the user has since been given**
  (D48; map-overlays-small-screens.md 9.3). [widget, scan]

### Group 2: foundations for sync

- **A file's Drive id is not part of a shared row** (S1, D69). The three
  `drive_file_id` columns are `local` in the registry and nothing writes
  them; the wire-names test still passes. [unit]
- **No read of a shared table breaks when a merge makes a second row**
  (S4). A scan lists every single-row read that isn't by id; each is by
  a derived id, or takes the first by a stated order and has a registry
  rule. Two live drafts of one property don't throw. [unit, scan]
- **The write path reports the row it stored** (S3). `RowChange` carries
  the stored row; no existing sink changes behavior. [unit]
- **The sync schema** (v8; 6.1): the local sync tables, `members`,
  `member_actors`, their registry entries, the migration from v7 with
  its generated tests. [unit]
- **Every derived column can be worked out, and one step does it** (S7,
  D72). A registered derivation for each derived column and a repair for
  each rule that needs one; `status` is `draft` exactly when
  `effective_from` is null; the district copy comes from the directory;
  a test fails for a derived column with no derivation.
  `storeFromAnotherPhone` and its tests are removed (S8). [unit]

### Group 3: the engine, with a fake store

- **Stamps** (D67): pure functions for making, comparing, writing and
  reading a stamp; a phone's next stamp passes everything it has seen;
  ten thousand in one millisecond stay in order. [unit]
- **Every write to a shared row is stamped, and a syncing property's
  writes are queued** (D66): the sync sink beside the history sink, in
  the write's transaction; the history rows a write makes are queued
  with it; a record carries a whole group; one local
  transaction's records stay together; a property that doesn't sync
  queues nothing. Saving an entry stays within NFR-3. [unit]
- **Reading and writing sync files** (5.4, D70): change files, snapshots
  and `store.json`, with the limits; unknown keys ignored; a higher
  `format` reported as "made by a newer version". [unit]
- **The merge decision** (5.5): a pure function from a row, its stamps
  and a record to what is written. The convergence test: random records,
  orders, repeats and snapshots give one result on three simulated
  phones, with one clock slow and one fast. Each row of 5.5's table of
  cases is a test. [unit]
- **Applying a merge** (D71): the merge entry in `RowWriter`; one
  transaction with the foreign key check at its end; the type check; a
  record for another property's row is refused; held records and their
  retry; history rows inserted as received;
  `updated_at` and `updated_by` from the highest statement; then D72's
  step. A record whose parent arrives later is stored then. [unit]
- **Snapshots** (D73): written as a stream from the rows and stamps,
  with `covers`; read by the same merge; a store with none gets one.
  5,000 entries are written and read within a stated time and memory.
  [unit]
- **A sync run** (5.6) against the fake store: send, fetch, merge,
  positions; a gap is waited for; killing the run at every step and
  starting again loses and repeats nothing (NFR-4); two fake phones
  converge. [unit]
- **People** (D75): "Your name"; "Who is using this phone?"; "You" and
  the reminders a phone schedules follow the person. Entries made on a
  second install of the same person read "You". [unit, widget]

### Group 4: Drive

- **The spike's batch 1 checks** (section 8), as additions to the spike
  app. [manual, Needs device]
- **Signing in and out** (USR-3, NFR-6): the account interface over
  `google_sign_in`; a build without credentials shows sync as
  unavailable; signing out keeps every row. The owner's Cloud setup for
  the app's own id is listed for him. [widget with a fake; manual]
- **The Drive store** (D69): the store interface over `http`: folders
  and tags, streams, snapshots, files, resumable uploads, renewing a
  pass, backing off. Tested against recorded answers, and on a phone.
  [unit; manual, Needs device]
- **Turning sync on, adding a property from Drive, stopping** (SYN-2,
  SYN-11, D74; Q273): the four rows of 5.9's table; the sign-in list;
  "Export a backup first"; a property under another account isn't
  moved. [unit, widget; manual]
- **Sync status, and sync when it should run in the foreground** (SYN-5,
  SYN-6): the states of 5.6; on open, 30 seconds after a change, when a
  network returns, "Sync now"; the clock advice. [widget; manual]
- **Files up and down** (PHO-3, PHO-6, SYN-7, RPT-3): originals,
  documents and reports to their readable folders under worked-out
  names; display copies both ways; "Only on Wi-Fi" through the app's own
  Android code; hash checks; "not uploaded yet" on the other phone; the
  report's estimate. [unit; manual, Needs two phones]
- **Background sync** (SYN-5, NFR-8, S9): the database shared between
  isolates; a WorkManager task every 15 minutes with a network; a
  background merge refreshes an open screen; the backup rules still
  match. It also reschedules reminders, replacing O22's last
  notification. [manual, Needs device]
- **A restore, and Android's own backup, on a syncing phone** (S12,
  D74). [unit; manual]
- **Two phones for a week** (the device checklist): the owner's own use;
  NFR-3's timings with stamps on; what the status showed; data used.
  [manual]

### Later ("Next"), after the MVP's sync

- **Send changes and Get changes by file** (Q268; option E). [unit,
  widget; manual]
- **The spike's batch 2 checks**, then **sharing a property with another
  account** by the route Q266 chooses: invite, join, remove (USR-4,
  USR-7, SYN-9); the wider scope asked only then (D76). Before these,
  the architect writes the short members design (5.10).
- **Roles at the write path** (USR-4, D45).
- **Move this property to my Drive** (D77, Q269).
- **Deleted rows' files leave Drive** (D3), with LOG-10.
- **The Activity Log Sheet** (SYN-8), from the one list of columns
  (D54). A CSV uploaded for conversion may be enough for one tab; several
  tabs need the Sheets API, which `drive.file` covers for a file the app
  made (to be checked then).

### For the next requirements export

- SYN-9, the "main technical risk" paragraph and the Risks table: the
  spike's answer, and the route chosen.
- SYN-12 becomes MVP (Q272).
- NFR-6: "the app stores no sign-in token" (5.12).
- NFR-7: a third exception if a relay is ever chosen.
- The data model's "a per-field timestamp" becomes "a stamp per field,
  kept in one table"; `Member` gains "a person, with zero or one Google
  account"; `Photo`, `Document` and `Report` lose "Drive file".
- The phase 2 gate ("two accounts sync without lost or duplicated
  entries") stands for route A.
- The architecture diagram's "phones of shared members syncing through
  the same Drive folder" holds for route A only.

## 12. Not recommended

- **Planning on a picked folder.** Three reports and the grant's own
  definition say it grants the folder alone.
- **Building option C now.** Its checks are cheap; its build isn't, and
  nothing needs it before the Play Store decision.
- **A server now.** Two people don't need one.
- **Making `changes` the sync log**, or a stamp column per field. One is
  the history people read and covers part of the data on purpose; the
  other is a migration of every table.
- **Merging whole rows by `updated_at`.** It loses one of two edits to
  different fields, which SYN-4 rules out.
- **A sync or CRDT package.** The rules fit in one pure function this
  team can test; a package would own the wire format the owner must keep
  compatible from v1.0.
- **Drive's change feed or push notices.** A listing per stream is
  enough at this size and has no state to lose.
- **Deleting or packing old change files in v1.x.** They are small, and
  keeping them is what makes a bad merge recoverable.
- **Rebuilding the older tables for type checks.** The merge checks
  types (S11).
- **Renaming or dropping `drive_file_id`.** Unwritten and local is
  enough, and needs no migration.
- **Encrypting the app's files in the user's own Drive.** Requirement 5
  wants files usable without the app, and the Drive is the user's.
- **Role checks inside the merge.** Members are people the Owner chose;
  the write path and the store are enough until a relay exists.
- **`googleapis`.** Fifteen calls over `http` avoid a package whose
  dependency needs approval.
- **Combining two properties with the same name.** The app can't know
  they are the same land.

## 13. Sources, and what rests on memory

Read on 2026-12-19 (developers.google.com):

- "Choose Google Drive API scopes",
  `/workspace/drive/api/guides/api-specific-auth`: the scopes and their
  classes, the permitted application types, "migrate to a non-sensitive
  scope".
- "Integrate the Google Picker into desktop and mobile apps",
  `/workspace/drive/picker/guides/desktop-mobile-picker`, and "Overview
  of the Google Picker": the Android authorization request with a picker
  trigger, `drive.file` only, file ids, multiple and folder selection.
- "Restricted scope verification" and "Sensitive scope verification",
  `/identity/protocols/oauth2/production-readiness/…`: the yearly
  assessment and whom it applies to; the personal-use and testing
  exceptions.
- "Using OAuth 2.0 to Access Google APIs", `/identity/protocols/oauth2`:
  the 7-day expiry in "Testing".
- "Authorize access to Google user data" (Android),
  `/identity/authorization/android`: authorization separate from
  sign-in.
- "Add custom file properties", `/workspace/drive/api/guides/properties`:
  private properties and their limits.
- "Transfer file ownership", `/workspace/drive/api/guides/transfer-file`:
  between personal accounts only with the receiver's consent.

From the coordinator's web search, not read by me: the three reports on
picked folders; the assessment's cost and duration; how RxDB, Obsidian
plugins and `drive_sync_flutter` use `drive.file`.

Resting on my own knowledge, each with its check:

| Belief | Check |
| --- | --- |
| A `drive.file` grant belongs to the account and the app, not the phone | 0.1 |
| Files the app made stay visible after consent is withdrawn and given again | 1.4 |
| A background task can get a Drive pass without showing anything | 1.6 |
| Drive's listings can lag by seconds to minutes | 1.7 |
| With `drive`, a member's app works in the owner's folder like a second phone; the owner's phone needs it too | 2.1, 2.2 |
| A phone can be granted a further scope later | 2.4 |
| File properties are private to the app, not to the account | 2.5 |
| An unverified app is capped at 100 accounts | 2.8 (the page stating it wasn't reachable) |
| The version of Google Play services' library that Flutter's sign-in package brings has the picker parameters | 3.1 |
| A grant on a picked file survives its content being replaced, and holds on the account's other phones | 3.2, 3.3 |
| drift's sharing across isolates works with a WorkManager task | The background story's device check |
| WorkManager's shortest repeat is 15 minutes | Android's documented limit; seen in the same story |
| Firebase's file storage needs a paid plan for new projects | At the relay's own spike, if D is chosen |
| The Sheets API accepts `drive.file` for a spreadsheet the app made | With SYN-8's story |
