# Releasing a version

When a sprint is done, the main session gets it ready on `main`: the app
version in `app/pubspec.yaml` (for example `0.3.0+3`) and the same version in
`appVersion` in `app/lib/core/app_version.dart` (a test fails when the two
differ), and the release notes in `docs/releases/v0.3.0.md`. It then tells the owner the version to release.

The release itself needs the owner, because this cloud session can't push
tags. There are two ways to do it, and both run the same checks, build and
signing.

## The Release button (from anywhere)

You can do this in a phone's browser or on a computer. The GitHub app also
works if it shows "Run workflow".

1. Open the repository on GitHub, then **Actions**, then the **CI** workflow.
2. Tap **Run workflow**.
3. Fill in the form:
   - **Use workflow from:** leave it on `main`.
   - **Version to release:** the version you were given, with its `v`, for
     example `v0.3.0`.
   - **Move the tag…:** leave it unticked unless you were told to tick it. It
     is only for a version whose earlier attempt failed before a release was
     published.
4. Tap **Run workflow**. It takes about 25 minutes. When it finishes, the
   version is under **Releases**, with the APK and the notes.

If the run fails, nothing is published. The first job stops in under a
minute, with a message saying what is wrong, if:

- the version doesn't look like `v0.3.0`;
- the run isn't on `main`;
- the release notes are missing;
- the app version doesn't match the version you typed;
- the version is already published;
- the tag already exists at another commit and the box isn't ticked.

## Pushing a tag (from a computer)

```bash
git fetch origin
git tag v0.3.0 origin/main
git push origin v0.3.0
```

## What a release run does

1. Checks the version, as above.
2. Runs analyze and the tests, in UTC and in Central time.
3. Builds the release APK, signed with your key from the repository's secrets
   (see `docs/release-signing.md`), and checks the signature.
4. For the button, creates the tag on the commit it built.
5. Publishes the GitHub Release with `docs/releases/<version>.md` as its
   description and the APK attached.
