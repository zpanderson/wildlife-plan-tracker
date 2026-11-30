# Release signing: the owner's one-time setup

From v0.2.0, the app published for each release tag is signed with a release
key that only you hold (decision O2). Android installs an update only when it
is signed with the same key as the app already on the phone, so nobody without
your key can build an update that replaces the app and reads its data.

The key never goes in the repository. It lives in two places only: your own
safe backup, and four GitHub Actions secrets that only the release build reads
(story S02-20).

You do this once. It takes about 15 minutes.

## What you need

- A computer with a Java JDK, which includes `keytool`. Any JDK 17 or later
  works, and Android Studio has one. Android Studio doesn't put its `keytool`
  on the PATH, so if typing `keytool` gives "not recognized" or "command not
  found" (or, on macOS, "Unable to locate a Java Runtime", which comes from
  Apple's `/usr/bin/keytool` stub when no JDK is on the PATH),
  use the full path instead of `keytool` in the commands below:
  - Windows (PowerShell): `& "C:\Program Files\Android\Android Studio\jbr\bin\keytool.exe"`
  - macOS: `"/Applications/Android Studio.app/Contents/jbr/Contents/Home/bin/keytool"`
  - Linux: `<Android Studio folder>/jbr/bin/keytool`

  For example, step 1 on Windows starts
  `& "C:\Program Files\Android\Android Studio\jbr\bin\keytool.exe" -genkeypair -v …`.
  If Android Studio is installed somewhere else, use that folder.
- Admin access to the GitHub repository.
- A password manager, or another safe place for two passwords.

## Steps

1. **Create the key.** Open a terminal (on Windows, PowerShell) in a folder
   that is **not** inside your copy of the repository, and run:

   ```
   keytool -genkeypair -v -keystore wildlife-plan-tracker-release.jks -keyalg RSA -keysize 4096 -validity 10000 -alias wildlife-plan-tracker
   ```

   - keytool asks for a **keystore password**. Choose a long one and enter it
     twice.
   - It then asks for your name, organisation and location. These go into the
     certificate inside every APK, which anyone can read, so enter only what
     you are happy to make public. Your name, or just "Wildlife Plan Tracker",
     is enough. Answer `yes` to confirm.
   - If it asks for a separate **key password**, choose one, or press Enter to
     use the keystore password. Recent JDKs don't ask: the key password is then
     the same as the keystore password.

   You now have the file `wildlife-plan-tracker-release.jks`. It is valid for
   10,000 days (about 27 years).

2. **Keep the key safe.** Save the keystore file, the keystore password and
   the key password in your password manager, or in two backups in different
   places (for example an encrypted USB drive and an encrypted cloud folder).
   - Never put the file or the passwords in the repository, in an email or
     chat, or on the phone.
   - If the file or a password is lost, no later version of the app can be
     installed over the one on your phone. The only way forward is to
     uninstall the app, which deletes its data, install the new version fresh,
     and enter the data again.
   - If someone else gets the file and its passwords, they can build an update
     that replaces your app. Tell the developer straight away if that happens.

3. **Turn the key into one line of text,** so it fits in a GitHub secret. In
   the same folder:

   - Linux:

     ```
     base64 -w 0 wildlife-plan-tracker-release.jks > release-keystore-base64.txt
     ```

   - macOS:

     ```
     base64 -i wildlife-plan-tracker-release.jks | tr -d '\n' > release-keystore-base64.txt
     ```

   - Windows PowerShell:

     ```
     [Convert]::ToBase64String([IO.File]::ReadAllBytes((Resolve-Path .\wildlife-plan-tracker-release.jks))) | Set-Content -NoNewline release-keystore-base64.txt
     ```

   `release-keystore-base64.txt` now holds one long line of letters, digits,
   `+`, `/` and `=`. It is as secret as the keystore itself: you delete it in
   step 5.

4. **Add the four repository secrets.** On GitHub, open the repository, then
   **Settings → Secrets and variables → Actions → New repository secret**.
   Add each of these, one at a time (the name exactly as written, then the
   value, then **Add secret**):

   | Name | Value |
   | --- | --- |
   | `RELEASE_KEYSTORE_BASE64` | The whole line from `release-keystore-base64.txt` |
   | `RELEASE_KEYSTORE_PASSWORD` | The keystore password from step 1 |
   | `RELEASE_KEY_ALIAS` | The alias from step 1: `wildlife-plan-tracker` |
   | `RELEASE_KEY_PASSWORD` | The key password from step 1 (the keystore password if keytool didn't ask for a separate one) |

   GitHub never shows a secret's value again, and hides it in build logs.
   When all four are there, the **Repository secrets** list shows the four
   names.

5. **Delete the text copy.** Delete `release-keystore-base64.txt`, and empty
   the recycle bin or trash. Keep only the backups from step 2.

6. **Check the first release.** When the next release tag (v0.2.0) is pushed,
   open the repository's **Actions** tab and the run for that tag:
   - The job **Build release-signed APK** passes, and the job **Publish GitHub
     Release** publishes `wildlife-plan-tracker-v0.2.0.apk` (no "-debug" in
     the name).
   - If a secret is missing or empty, **Build release-signed APK** stops at
     its first step, "Check the release signing secrets", and names the
     missing ones. Nothing is built or published. Add the missing secrets as
     in step 4, then open the failed run and choose **Re-run all jobs**.

## Reading the key's fingerprints later

Some Google services identify the app by its key's fingerprint. For example,
the Drive spike's OAuth client (Sprint 3, S03-27) needs the SHA-1 fingerprint.
To read the fingerprints, run in the folder that holds your keystore:

```
keytool -list -v -keystore wildlife-plan-tracker-release.jks -alias wildlife-plan-tracker
```

Enter the keystore password. The output lists the certificate's **SHA1** and
**SHA256** fingerprints. Copy them from this output when you need them; they
are not written into the repository.

The release build's log shows the SHA-256 too: in the job **Build
release-signed APK**, the step "Verify the APK's signature" prints "Release
certificate SHA-256" (the same digest, in lower case without colons).

## What changes for you

- **v0.2.0 can't be installed over v0.1.0.** v0.1.0 was signed with the
  project's public debug key, and v0.2.0 is signed with your release key, so
  Android refuses the update. Uninstall v0.1.0 first. That deletes its data
  (v0.1.0 has no export), so properties, plans and entries are entered again
  in v0.2.0.
- **Later versions install over v0.2.0 as usual** and keep your data, as long
  as they are signed with the same key. That is why step 2 matters.
- **Debug builds are a separate app.** The APK from a branch build is
  `com.wildlifeplantracker.app.debug`, shown on the phone as "WPT debug". It
  installs beside the real app, with its own separate data, so testing a
  debug build never touches your records.
