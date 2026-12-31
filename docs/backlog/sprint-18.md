# Sprint 18: your records are saved in your Google Drive (v0.14.0)

Status: **planned, not started.** It waits for check 0.1 (`docs/design/sync.md` 1.5) and the owner's go.

Source: SYN-2, SYN-6, SYN-7, SYN-11, PHO-3, PHO-6, RPT-3, USR-3, NFR-4, NFR-6, NFR-8. The design is
`docs/design/sync.md` ("§" is its section). Schema v11. New packages, both on the approved list: `google_sign_in`,
`workmanager` (each checked for maintenance when added).

## Two releases, and why

| | v0.14.0 (this sprint) | v0.15.0 (`sprint-19.md`) |
| --- | --- | --- |
| What you get | Every record, photo and document is saved to your Drive by itself. A new phone gets it all back | Two or more phones on your account keep each other up to date |
| How | A copy of the phone's database, and each file once, go one way: phone to Drive | Each phone sends its changes and merges the others' |
| Can it harm your records? | No. It never writes to them, except when you ask for a restore, which works as today's does | A mistake in merging could spread, so it gets the most testing (§7, risk 2) |

Signing in, the Drive folders, file uploads and the status are the same work either way, and get proven on real phones
first. The daily copies stay useful afterward: they are the way back if a merge ever goes wrong.

**The change to the design (D110).** §5.8 has sync's snapshot as the first thing in Drive. Here a copy of the database
comes first, in the backup's own format, so today's restore, its checks and its upgrade of older versions are reused.
Nothing in it is part of sync's format, so v0.15.0 can still change that freely.

## Stories

| Story | Size | Reads | After |
| --- | --- | --- | --- |
| S18-1 Where a file is in Drive is this phone's knowledge (schema v11) | S | S1; §6.1 | none |
| S18-2 Sign in and out | M | §5.12; `spikes/drive_sharing` | none |
| S18-3 The Drive store | L | §5.2, 5.3, 5.6 (errors) | S18-1 |
| S18-4 Save the records | M | D110 | S18-3 |
| S18-5 Save photos, documents and reports | L | §5.7 | S18-3 |
| S18-6 The Google Drive screen, and Home when something needs you | M | §5.6 (status) | S18-2 |
| S18-7 Get everything back | L | §5.9 (a restore) | S18-4, S18-5 |
| S18-8 Send with the app closed | M | §5.12 (background) | S18-4, S18-5 |
| S18-9 The trial app, and the release build's client id | S | `drive-spike.yml` | S18-2 |

**How a story is done:** as in `sprint-17.md`. Everything is built and tested here with a fake store and a fake account;
only the lines marked [manual] need a phone.

### S18-1 Where a file is in Drive is this phone's knowledge

1. The three `drive_file_id` columns are `local` in the registry and nothing writes them (D69). [unit]
2. A local table holds, for a file and its part (original or display copy): its hash, whether it is waiting or saved, and
   the Drive id found for it. The one schema step of this sprint, with its generated tests. [unit]

### S18-2 Sign in and out

1. "Sign in with Google" asks for the account, then for Drive with the narrow permission only (`drive.file`, D76). [widget]
2. Before anything is sent, one screen says what will be saved, in whose Drive, and that the app can see only the files it
   made. "Photos and documents only on Wi-Fi" is on it, on at first. Its button is "Save to my Drive". [widget]
3. "Sign out" stops saving. Everything stays on the phone and in Drive, and the screen says so. [widget]
4. The app stores no sign-in token (§5.12). A pass that ends is renewed quietly; when Google needs the user, the status is
   "Sign in again" and no dialog opens by itself. [unit]
5. A build with no client id shows "Not available in this version" in place of the button. [widget]
6. Signing in with another account asks first: "Save to … instead?" The earlier account's files stay. [widget]

### S18-3 The Drive store

1. One interface: find or make a folder, put a file, list, read, move to the trash. Only its Drive half knows Drive ids
   (D69). It calls Drive with `http`, as the spike does. [unit, recorded answers]
2. The folder is "Wildlife Plan Tracker", with one folder a property. Files are found by private tags (§5.3 rule 1, with
   `backup` added to the kinds), never by name, so a renamed or moved file is still found. [unit; manual]
3. A file over 5 MB goes up in parts and carries on after a lost signal or a closed app. [unit; manual]
4. The same file sent twice is stored once. [unit]
5. A folder in Drive's trash, or gone, is "Folder not found", never remade silently. [unit; manual]
6. Rate limits and server errors wait longer each time. No error stops work on the phone. [unit]

### S18-4 Save the records

1. A copy is the backup's zip with the manifest and the database, and no files. Its manifest says it holds records only, so
   "Restore a backup" of one never empties the phone's photos. [unit]
2. One is made when a record has changed since the last: when the app opens, when it leaves the screen, and by "Save now".
   At most one an hour by itself. [unit]
3. It goes on any network. [unit]
4. This phone's newest 10 are kept, and the last of each of the past 12 months; older ones go to Drive's trash. Another
   phone's copies are never touched. [unit]
5. Saving never holds up a screen: an entry still saves within NFR-3. [manual]

### S18-5 Save photos, documents and reports

1. Originals go up unchanged (PHO-3): `Photos/2026/2026-03-14 Brush management 01.jpg`, `Plan/`, `Documents/`,
   `Reports/2026 Annual Report.pdf`. Each photo's smaller copy goes to `_app/display/`. [unit]
2. With "only on Wi-Fi" on, originals, documents and reports wait for it; smaller copies don't. [unit; manual]
3. Photos already on the phone when you sign in go up too, newest first, and a stop at any point loses and repeats nothing
   (NFR-4). [unit]
4. A file is given its readable name once. §5.3 rule 4's renaming when an entry's date changes is left out. [unit]
5. A deleted record's files stay in Drive (D3; later with LOG-10). [unit]

### S18-6 The Google Drive screen

1. Home's menu and "Backup and restore" open it. It says: the account, "Last saved today at 4:12 PM", and what is waiting
   ("3 photos waiting for Wi-Fi"). It has "Save now", the Wi-Fi switch and "Sign out". [widget]
2. States: off, saved, saving, waiting for a network, sign in again, folder not found, Drive is full, error. [widget]
3. Home says something only when it needs you: sign in again, folder not found, Drive is full, or nothing saved for 7 days
   with changes waiting. [widget]
4. It says that phones don't update each other yet, and that each phone saves its own copy. [widget]
5. A local-only phone sees no advice about Drive, and nothing else in the app changes (USR-3). [widget]

### S18-7 Get everything back

1. A phone with no property offers "Get my records from Google Drive" on Home; "Backup and restore" has it on any phone.
   [widget]
2. It lists the copies, newest first, each with its phone, date and number of entries. [widget]
3. A chosen copy passes every check a backup does, asks as today, and is swapped in by today's `RestoreSwap`. A copy from
   an older version is upgraded; one from a newer version is refused with "Update the app". [unit]
4. Photos' smaller copies then download by themselves; originals, documents and reports when opened, each checked against
   its hash. Until then a photo says "In Drive, not downloaded yet". [unit, widget]
5. On a phone that has records, files the restored records name are kept, not downloaded again; and the question says how
   many photos on this phone aren't in Drive yet. [unit, widget]
6. Afterward the phone saves under its own name, and doesn't replace the first phone's copies (D4). [unit]
7. A whole property comes back on a second phone: records, map, photos, plan document and a report built there. [manual]

### S18-8 Send with the app closed

1. What was waiting when the app closed is sent when a network returns, without opening the app. The task sends files
   already made and never opens the database, so §4's S9 isn't needed yet. [unit; manual]
2. It shows nothing. If Google gives no pass in the background, it does nothing and the next opening sends. [unit; manual]

If the phone shows that Android or Google blocks this, the story is dropped and the screen says that saving happens when
the app is open.

### S18-9 The trial app, and the release build

1. A button run on GitHub builds the whole app as a separate trial app, beside the real one, with its own data and its own
   Drive folder ("Wildlife Plan Tracker (trial)", tagged apart, since Google sees both as one app). It uses the test app's
   package and key, so it needs **no new Google setup** and replaces the test app. [manual]
2. The release job passes the client id from the secret. No id is in the repository; a scan pins it. [unit]

## Who and when

At most two developers at once, focused tests, one lean QA round, as in sprint 17.

1. Main session: S18-1, S18-9. Dev A: S18-3. Dev B: S18-2, S18-6.
2. **The owner tries the trial app: sign in, and see the folder appear** (S18-2, S18-3 on a real phone, early).
3. Dev A: S18-4, S18-5. Dev B: S18-7, then S18-8.
4. QA, then **the owner's trial**: the [manual] lines, about 20 minutes with both phones, as one list.
5. Release, on the owner's yes.

## What the owner does

| When | What | About |
| --- | --- | --- |
| Before the build | Check 0.1 with the Drive test app on both phones | 2 minutes |
| Step 2 | Install the trial app over the test app and sign in | 5 minutes |
| Step 4 | The trial list, on both phones | 20 minutes |
| Before release | In Google Cloud: add an Android client for `com.wildlifeplantracker.app` with the release key's fingerprint (the main session gives it), and publish the consent screen "In production" (Q271), so Google doesn't ask again every 7 days | 10 minutes |

Every step gets exact instructions when it comes.

## Left out

Phones updating each other (sprint 19); sharing with another account (Q266); the Google Sheet (SYN-8); renaming files in
Drive when an entry changes; removing deleted records' files from Drive.
