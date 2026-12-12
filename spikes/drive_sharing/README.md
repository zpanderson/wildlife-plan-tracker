# Drive sharing spike (S03-27)

A throwaway prototype, not the app. It answers one question before any sync
code is written: can a second Google account's app read, and write into, a
folder the owner shares, including files added later, under the narrow
`https://www.googleapis.com/auth/drive.file` scope? Its results go to
`docs/design/drive-spike.md`. Delete this folder (and
`.github/workflows/drive-spike.yml`) once the architect's sync pass no longer
needs it.

- Application id `com.wildlifeplantracker.drivespike`, labeled "WPT Drive
  spike", so it installs beside the app.
- It asks only for `drive.file`. Sign-in is `google_sign_in` 7.x
  (`authenticate`, then `authorizeScopes` for the Drive scope). Drive calls are
  plain REST over `http`, not `googleapis` (see `drive-spike.md`).
- Every build is signed with the repository's committed debug key,
  `app/android/keystores/debug.keystore`. The owner's Android OAuth client for
  this application id uses that key's SHA-1.
- On Android, `google_sign_in` needs the **Web application** client id as
  `serverClientId`. It is passed only at build time, as
  `--dart-define=WEB_CLIENT_ID=...`. It is never in the repository. Without
  it, the log's first line says "Web client id: NOT SET" and sign-in fails.

## Building

In GitHub: Actions, "Drive spike", Run workflow (any branch that has the
workflow; a push that changes this folder starts it too). It needs the
repository secret `WPT_GOOGLE_WEB_CLIENT_ID` and stops with a message if it is
missing. The run's page has the artifact `drive-spike-apk` (kept 7 days): a zip
holding `app-release.apk`.

On your own machine, with Flutter 3.50.1 and the Android SDK:

```
cd spikes/drive_sharing
flutter pub get
flutter build apk --release --dart-define=WEB_CLIENT_ID=<the web client id>
```

`flutter test` runs the log redaction tests; they need no device.

## The log

Every result and every error, with its HTTP status, Google's reason and
message, goes to the log at the bottom of the screen. "Copy log" copies it.
The log is meant to be pasted into a chat:

- accounts are "A" (the owner) and "B" (the second account); any other address
  shows as `<email>`;
- no token and no client id is ever written;
- file, folder and permission ids are shortened to their first 6 characters
  (`1AbCdE…`).

"Copy my ids" copies the full folder and file ids for the other phone only.
Send them to the other phone by a private message, not with the log.

## Running the checks (AC5)

You need account A (the owner), account B (a second account), both test users
on the consent screen, and one or two Android phones.

**Setup**

1. Download the artifact, unzip it, and install `app-release.apk` on each
   phone (allow installs from this source when Android asks).
2. On A's phone: choose "A (owner)", tap "Sign in as A" and pick A's account.
   Note what the consent screens said (the "unverified app" warning, the
   permission wording); `drive-spike.md` records it. The log shows the token's
   scopes: only `drive.file` is expected (plus sign-in's `openid`, `email` and
   `profile`, if Android adds them).
3. Type B's Google address in "Account B's Google address" (shown as "B" in
   the log).
4. On B's phone: choose "B (second)" and sign in as B.

With **one phone**, do A's steps signed in as A, then "Sign out", choose B,
sign in as B, and so on. The log keeps both, labeled.

**The checks**, in order. Each button's label says whose phone presses it.

1. A: "1 (A) create": makes the folder "WPT spike <date>" and `a1.json`.
   Then "Copy my ids" and send them to B's phone; on B's phone paste them into
   "Ids pasted from the other phone".
2. A: "2 (A) share with B" shares the folder through the API.
   Then "2b (A) create second folder" makes "WPT spike <date> web"; open
   drive.google.com as A, and share that folder with B as an editor from
   Drive's web page. Copy the ids again and paste them on B's phone (they now
   include `folder2`).
3. B: "3 (B) list shared with me", then "3b (B) open by pasted id" (both
   folders).
4. B: "4 (B) read a1".
5. A: "5 (A) add a2". Copy the ids to B again (for the fallback below). Then B:
   "5b (B) read a2". Do nothing in Drive's own apps between the two.
6. B: "6 (B) create b1, b2". Then A: "6b (A) list and read all".
7. B: "7 (B) replace b1". Then A: "7b (A) read b1".
8. A: "8 (A) take page token". B: "8b (B) add new file". A: "8c (A) poll"
   (every 5 seconds, up to 10 minutes, or until "Stop polling"). The log gives
   the seconds each way took to see the file. On two phones, start 8c right
   after 8, before 8b, to time it.
9. A: "9 (A) remove B". Then B: "9b (B) try to read" (the errors are the
   result).
10. A: "10 (A) share and offer" (shares again, then offers B ownership). B:
    "10b (B) accept". If the app's accept fails, accept in Drive's own app
    (the notice or the folder's Share dialog) and write that down. Then B:
    "10c (B) add b3", and A: "10d (A) list and read all".

When a file isn't found by listing, the app says so and tries the id pasted
from the other phone, so the log shows whether a file is unlisted but
readable.

**Sending the results**

On each phone, "Copy log" and paste it into the chat, with: the phones'
models and Android versions, the consent screen's status (Testing), and what
each account saw when signing in. Nothing else is needed.
