#!/usr/bin/env bash
# Runs a test on the emulator, and once more only when it never started:
# now and then Flutter loses its connection to the app before the first test
# (four times on 2026-12-23 and 24). A test that ran and failed isn't run again, and
# an app that closes at its start fails both times.
#
#   bash ../tool/ci/retry_start.sh flutter test integration_test/x_test.dart …
log=$(mktemp)
"$@" 2>&1 | tee "$log"
status=${PIPESTATUS[0]}
never_started='Failed to load .*(Failed to start Dart Development Service|VmServiceDisappearedException|Service connection disposed)'
if [ "$status" -ne 0 ] && grep -qE "$never_started" "$log"; then
  echo "::warning::The emulator's test didn't start; trying once more."
  sleep "${RETRY_WAIT:-10}"
  exec "$@"
fi
exit "$status"
