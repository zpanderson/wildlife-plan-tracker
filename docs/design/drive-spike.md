# Drive sharing spike: two accounts, one folder, `drive.file` (S03-27)

Status: results recorded (2026-12-19), from the owner's run of 2026-12-18
(evening, US Central; 2026-12-18 23:56 to 2026-12-19 00:08 UTC). Checks 1 to 3
and 10 were run; checks 4 to 9 could not be, because each needs B's app to
read A's files. The architect's sync design that follows from it is
[sync.md](sync.md). The prototype (`spikes/drive_sharing/`) and its workflow
(`.github/workflows/drive-spike.yml`) stay until the follow-up checks in
sync.md section 8 are done. This file names no account and holds no id,
token, client id or key fingerprint (AC3, AC7): accounts are "A" (the owner)
and "B" (the second account), and no file, folder or permission id is
written here, shortened or not.

## Date

- Prototype built: 2026-12-12.
- Checks run: 2026-12-18 23:56 UTC to 2026-12-19 00:08 UTC, by the owner.

## Phones and Android versions

| Phone | Android version | Accounts signed in |
| --- | --- | --- |
| Pixel 10 (A's phone) | 17 | A |
| Pixel 10 (B's phone) | 17 | B |

Each account was used on its own phone only. One account on two phones was
not tried (see "Not tested").

## Package versions

Resolved on 2026-12-12 with Flutter 3.50.1 (`spikes/drive_sharing/pubspec.lock`).

| Package | Version | Released | Publisher | Why |
| --- | --- | --- | --- | --- |
| google_sign_in | 7.2.0 | 2025-09-17 | flutter.dev | Sign-in and the `drive.file` authorization (approved, "Later sprints") |
| google_sign_in_android | 7.2.20 | 2026-11-30 | flutter.dev | Its Android half (Credential Manager and the Identity authorization client) |
| google_sign_in_platform_interface | 3.1.0 | | flutter.dev | Brought in by google_sign_in |
| google_sign_in_ios, google_sign_in_web, google_identity_services_web | 6.4.1, 1.1.3, 0.3.3+1 | | flutter.dev | Brought in by google_sign_in (unused on Android) |
| plugin_platform_interface | 2.1.8 | | flutter.dev | Brought in by google_sign_in |
| http | 1.7.0 | 2026-12-10 | dart.dev | Drive's REST API (in place of `googleapis`, below) |
| http_parser, typed_data, web | 4.1.3, 1.4.0, 1.1.2 | | dart.dev | Brought in by http and google_sign_in |

Every other package in the lock file comes with Flutter's own template
(material_ui, flutter_lints and their test packages).

**`googleapis` was not used (AC2 departs from the story).** `googleapis`
19.0.0 (google.dev, 2026-11-12) is approved by CLAUDE.md's "Later sprints"
row, but it requires `_discoveryapis_commons` 1.0.8 (google.dev), which the
package policy doesn't cover (only the listed packages and those published by
flutter.dev, dart.dev or tools.dart.dev). So the spike calls Drive v3's REST
API with `http` (dart.dev): the dozen calls it makes are in
`spikes/drive_sharing/lib/drive.dart`. The sync code may want `googleapis`;
that needs the owner's approval of `_discoveryapis_commons` first. The calls
and their answers are the same either way, so the spike's results hold for
both.

**The web client id.** `google_sign_in` 7.x on Android signs in through
Credential Manager, which needs the **Web application** client id as
`serverClientId` when there is no `google-services.json`
(`google_sign_in_android`'s README). The spike reads it from
`--dart-define=WEB_CLIENT_ID`, which the workflow fills from the secret
`WPT_GOOGLE_WEB_CLIENT_ID`. Sign-in (`GoogleSignIn.instance.authenticate`) and
authorization (`authorizationClient.authorizeScopes([drive.file])`) are
separate steps in 7.x; the access token comes from the second.

## Consent screen

- Status: Testing, both accounts as test users (Q96). The owner confirmed
  "Testing".
- What A saw when signing in: not yet reported. Sign-in and the Drive grant
  took 2.7 s, so at most a short screen.
- What B saw when signing in: not yet reported. Sign-in took 22 s, so B went
  through at least one consent screen.
- The token's scopes, as the log's "token scopes" line shows them, the same
  for A and B: `email`, `profile`, `openid`,
  `https://www.googleapis.com/auth/userinfo.email`,
  `https://www.googleapis.com/auth/userinfo.profile` and
  `https://www.googleapis.com/auth/drive.file`. No broader Drive scope.
- Setup note: A's first attempt at check 1 failed with HTTP 403
  `accessNotConfigured`, because the Drive API was not enabled in the Cloud
  project. The owner enabled it and the check then passed. The app's own
  project needs the same switch.

## AC5's checks

Times are UTC on 2026-12-19 unless they say otherwise. "Evidence" means the
call was made after the share it depends on; two of B's early calls were
made before A had shared anything and are left out.

| # | Check | Result (passed or failed) | Error where it failed, and notes |
| --- | --- | --- | --- |
| 1 | A's app creates a folder "WPT spike <date>" and `a1.json` in it | Passed | 00:04:18 to 00:04:20 (1.7 s). The folder: `ownedByMe=true canEdit=true canAddChildren=true canShare=true`. The file the same, except `canAddChildren=false`. An earlier folder (23:58) was made the same way |
| 2 | A's app shares the folder with B as a writer through the Drive API; a second folder is shared from Drive's web page | API share: passed. Web share: not established | 00:04:29 (1.2 s): Drive returned a permission of type `user`, role `writer`, `pendingOwner=false`, and Google sent B its "shared with you" email. The second folder was created at 00:04:37; when it was shared on Drive's web page was not recorded, so nothing below is evidence about a web share |
| 3 | B's app finds each shared folder, by listing what is shared with B and by the folder's id pasted in | **Failed** | 00:05:06, 37 s after the share: the query `sharedWithMe` for folders returned 0 folders of any name. 00:05:11, 42 s after the share: `files.get` on the folder's id returned **HTTP 404 `notFound`, "File not found"**; listing its children returned 0 files. The second folder's id also returned 404 (not evidence, see check 2) |
| 4 | B's app reads `a1.json` | Not run | Needs check 3 |
| 5 | A's app adds `a2.json` after sharing, and B's app reads it, with nothing done in Drive's own apps | Not run | Needs check 3 |
| 6 | B's app creates `b1.json` and `b2.json` in the folder, and A's app lists and reads both | Not run | Needs check 3. Check 10's `b3.json` is the nearest evidence |
| 7 | B's app replaces `b1.json`'s content, and A's app reads the new content | Not run | Needs check 6 |
| 8 | A's app finds B's new file without listing everything again (changes feed or `modifiedTime`); time noted | Not run | Needs check 6 |
| 9 | A removes B's access, and B's next read fails (USR-7); error noted | Not run | B's app never had access to remove |
| 10 | A shares again and offers B ownership; B accepts (in the app, or in Drive's app, noted); B adds `b3.json`; A still lists and reads every file | A's part passed; B's accept **failed**; `b3.json` not seen by A | 00:06:46: A's app shared again and set `pendingOwner=true`; Drive returned the permission with `pendingOwner=true`. 00:06:59, 13 s later and 2 min 30 s after the first share: B's app's accept (`permissions.update` to `owner` with `transferOwnership=true`) returned **HTTP 404 `notFound`** on the folder. Accepting in Drive's own app was not tried. 00:07:25: B's app's create of `b3.json` with A's folder as its parent returned success, `ownedByMe=true`. 00:07:32, 7 s later: A's app listed the folder and saw `a1.json` only, and read it |

**What check 10's `b3.json` does and doesn't show.** A's app did not see the
file. The log does not print a created file's parents, so it does not show
where `b3.json` is. Two readings fit: Drive put it somewhere other than A's
folder; or it is in A's folder and A's app can't see it, because under
`drive.file` an app sees only the files its own account created or opened
with it. Looking in the folder on drive.google.com as A settles which
(sync.md section 8, check 0.2).

## What would make a failed check pass (AC6)

Nothing below was tried in the prototype. The first three rows rest on
Google's pages as read on 2026-12-19 (sync.md section 13 lists them) and on
developers' reports, and each is a follow-up check in sync.md section 8.

| Failed check | What would make it pass | Standing |
| --- | --- | --- |
| 3, and so 4 to 9 | The broader `https://www.googleapis.com/auth/drive` scope (or `drive.readonly` to read, with `drive.file` to write) on every phone that reads another account's files, A's included | Expected to work. Both are "restricted" scopes: fine for the owner and people he knows (Google's "personal use" exception), a review and a yearly re-verification for a public app |
| 3, for single files | Google's picker, opened by B's app with the ids of files A's app made: B selects them once, and B's app may then open those files | Google documents the per-file grant and an Android picker that takes file ids. Unproven here |
| 3, for a folder and what is added to it later | B picking the folder in Google's picker | **Not expected to work.** Developers report that a picked folder grants the folder alone, not the files in it or added later. Google's pages don't say |
| 10, the accept | Accepting in Drive's own app or web page | Not tried. It would move the folder only; files in it that B's or another account's app created keep their owners |
| 10, A seeing `b3.json` | As for check 3: A's app needs a grant for files another account's app created | See above |

The app's scope was not changed.

## Timings

| Step | Seconds | How measured |
| --- | --- | --- |
| Check 8, changes feed | Not run | |
| Check 8, `modifiedTime` query | Not run | |
| Sign in and the Drive grant | A 2.7, B 22.1 (with consent) | Each button's "OK (n ms)" line |
| Create a folder and one small file | 1.7 and 1.6 (two runs) | As above |
| Share a folder with one account | 1.2 | As above |
| List a query that finds nothing; get a folder that isn't visible | 0.6 and 0.7 | As above |
| Get a folder, list it and read one small file | 1.0 | As above |

## Conclusion

With `drive.file` alone, the app acting for B can't see, read, list or take
ownership of a folder that A's app created and shared with B as a writer,
although Google told B the person about the share. The evidence is check 3
(nothing listed at 37 s, 404 at 42 s) and check 10 (404 at 2 min 30 s). B's
app can create files of its own. Whether it can put one in A's folder is not
established, and A's app did not see the one it tried.

- SYN-2 (a folder per property in the user's Drive, synced automatically):
  one account's app can create a folder and files and read them back on the
  phone that made them (check 1, and A's listing at 00:07:32). Whether the
  same account's app on a second phone sees them was **not tested**. It is
  expected to, since the grant belongs to the account and the app, not to
  the phone. MVP sync rests on it: sync.md section 8, check 0.1, is a
  two-minute run with the prototype still installed.
- SYN-3 (each device writes its own append-only files): for one account,
  as SYN-2. Between accounts, no: neither app sees the other's files.
- SYN-7 (readable, well-named folders for photos, documents and reports):
  for one account, as SYN-2. A person can open a shared folder in Drive
  itself, so the readable files are readable by a member; another account's
  app can't read them.
- SYN-9 (sharing a property shares its folder; the invited app syncs from
  it): **not possible as written under `drive.file` alone.** Sharing the
  folder succeeds; the invited account's app can't sync from it.
- USR-7 (removing a member revokes their access): not tested. Removing a
  Drive permission is an ordinary call for the folder's owner.
- O20 (offering the folder's ownership): the offer can be made by the app.
  The other account's app can't accept it under `drive.file`.

## Not tested

- One account on two phones (above).
- A share made on Drive's web page, with its time noted.
- Anything with a broader scope, or with Google's picker.
- The consent screens' wording.
- Checks 4 to 9.

## What the architect's sync pass must decide

Decided or put to the owner in [sync.md](sync.md), dated 2026-12-19:

- Whether sync for the owner's own phones can go ahead on `drive.file`
  (sync.md 1 and 5: yes, after check 0.1).
- How a property is shared with another account, given the result above
  (sync.md 3: the options, their cost and what each needs proved; Q266 to
  Q268).
- What "Sign in with Google" changes and what the Drive scope changes
  (sync.md 1.2).
- The Drive layout, the file formats and what is fixed from v1.0 (sync.md
  5.3, 5.4, 5.11).
- How changes merge (SYN-4), snapshots (SYN-12), and moving a local-only
  property to sync (SYN-11) (sync.md 5.5, 5.8, 5.9).
- What happens to O20's ownership transfer (sync.md 5.10, Q269).
- The follow-up checks (sync.md 8).
