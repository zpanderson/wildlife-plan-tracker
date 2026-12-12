# Drive sharing spike: two accounts, one folder, `drive.file` (S03-27)

Status: skeleton (2026-12-12). The prototype (`spikes/drive_sharing/`) and its
workflow (`.github/workflows/drive-spike.yml`) are built. The sections marked
"To fill" wait for the owner's run of AC5 and the logs it produces. This file
names no account and holds no id, token, client id or key fingerprint (AC3,
AC7): accounts are "A" (the owner) and "B" (the second account), and ids are
shortened as in the logs.

## Date

- Prototype built: 2026-12-12.
- Checks run: To fill.

## Phones and Android versions

| Phone | Android version | Accounts signed in |
| --- | --- | --- |
| To fill | To fill | A, B or both |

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

- Status: Testing, both accounts as test users (Q96). Confirm: To fill.
- What A saw when signing in: To fill.
- What B saw when signing in: To fill.
- The token's scopes, as the log's "token scopes" line shows them: To fill.

## AC5's checks

| # | Check | Result (passed or failed) | Error where it failed, and notes |
| --- | --- | --- | --- |
| 1 | A's app creates a folder "WPT spike <date>" and `a1.json` in it | | |
| 2 | A's app shares the folder with B as a writer through the Drive API; a second folder is shared from Drive's web page | | |
| 3 | B's app finds each shared folder, by listing what is shared with B and by the folder's id pasted in | | |
| 4 | B's app reads `a1.json` | | |
| 5 | A's app adds `a2.json` after sharing, and B's app reads it, with nothing done in Drive's own apps | | |
| 6 | B's app creates `b1.json` and `b2.json` in the folder, and A's app lists and reads both | | |
| 7 | B's app replaces `b1.json`'s content, and A's app reads the new content | | |
| 8 | A's app finds B's new file without listing everything again (changes feed or `modifiedTime`); time noted | | |
| 9 | A removes B's access, and B's next read fails (USR-7); error noted | | |
| 10 | A shares again and offers B ownership; B accepts (in the app, or in Drive's app, noted); B adds `b3.json`; A still lists and reads every file | | |

## What would make a failed check pass (AC6)

To fill, for each failed check: for example Google's file picker opening the
folder in B's app, or the broader `drive` scope (which needs Google's
verification for the Play Store). The app's scope does not change.

## Timings

| Step | Seconds | How measured |
| --- | --- | --- |
| Check 8, changes feed | | From the file's `createdTime` to the poll that saw it (phone clock against Google's) |
| Check 8, `modifiedTime` query | | As above |
| Other calls | | Each button's "OK (n ms)" line |

## Conclusion

To fill, with the evidence from the checks above:

- SYN-2 (a folder per property in the user's Drive, synced automatically):
- SYN-3 (each device writes its own append-only files):
- SYN-7 (readable, well-named folders for photos, documents and reports):
- SYN-9 (sharing a property shares its folder; the invited app syncs from it):
- USR-7 (removing a member revokes their access):

## What the architect's sync pass must decide

To fill.
