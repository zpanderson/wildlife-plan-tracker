#!/usr/bin/env bash
# Runs a test on the emulator, and up to twice more only when it never started:
# now and then Flutter loses its connection to the app before the first test
# (five times on 2026-12-23 and 24, once twice in a row). A test that ran and
# failed isn't run again. An app that closes at its start fails every time, and
# Android's crash log, printed after each failed start, names it.
#
#   bash ../tool/ci/retry_start.sh flutter test integration_test/x_test.dart …
never_started='Failed to load .*(Failed to start Dart Development Service|VmServiceDisappearedException|Service connection disposed)'
log=$(mktemp)
for try in 1 2 3; do
  "$@" 2>&1 | tee "$log"
  status=${PIPESTATUS[0]}
  if [ "$status" -eq 0 ] || ! grep -qE "$never_started" "$log"; then
    break
  fi
  echo "Android's crash log, empty unless an app closed:"
  timeout 20 adb logcat -b crash -d -t 80 2>&1 || true
  if [ "$try" -lt 3 ]; then
    echo "::warning::The emulator's test didn't start; trying again."
    sleep "${RETRY_WAIT:-10}"
  fi
done
exit "$status"
