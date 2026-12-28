#!/usr/bin/env bash
# Runs ./gradlew with the given arguments, retrying when a Maven repository
# throttles or briefly fails (HTTP 429/5xx). Gradle's own retry settings proved
# too short: release v1.2.36 died on a 429 from Maven Central after ~6 seconds.
# Any other failure, such as a compile error, is returned immediately.
set -uo pipefail

log=$(mktemp)
trap 'rm -f "$log"' EXIT

for delay in 30 60 120 0; do
  ./gradlew "$@" 2>&1 | tee "$log"
  status=${PIPESTATUS[0]}
  if [ "$status" -eq 0 ]; then
    exit 0
  fi
  if [ "$delay" -eq 0 ] || ! grep -qE 'Received status code (429|5[0-9][0-9]) from server' "$log"; then
    exit "$status"
  fi
  echo "::warning title=Maven repository throttled::Retrying the build in ${delay}s."
  sleep "$delay"
done
