# Wildlife Plan Tracker (Flutter app)

Offline-first Android app for tracking a Texas wildlife management plan. See the
repository's `CLAUDE.md` for the stack, layout, conventions and commands.

```
export PATH=/opt/flutter/bin:$PATH   # cloud environment only
flutter pub get
dart run build_runner build --delete-conflicting-outputs
flutter analyze
flutter test
```

Debug builds are signed with the committed debug-only key in
`android/keystores/debug.keystore` (alias `androiddebugkey`, password `android`),
so every debug APK installs over the previous one. Release signing is not set up
yet.
