#!/bin/bash
# Called alongside xcodebuild on the iOS 17.5 runner. A marker from the test step stops collection.
set -u
out=$1
device=$2
root="$HOME/Library/Developer/CoreSimulator/Devices/$device/data/Library/Application Support/ScoutTests"

# Endpoint Security keeps the executable and PID together with the affected paths.
# Some runner images deny access. Keep the error and collect fs_usage independently.
# eslogger excludes its own process group. Give it a separate group from xcodebuild.
set -m
# shellcheck disable=SC2024 # The unprivileged runner owns the output files.
sudo -n /usr/bin/eslogger unlink rename 2>"$out/endpoint-errors.log" > >(
  jq --unbuffered -c '
    . as $message | (.event | [.. | objects | .path? // empty]) as $paths
    | select(any($paths[]; contains("/ScoutTests/") or endswith("/ScoutTests") or endswith("/data/Library/Application Support") or endswith("/scout-sqlite/trace-pulse")))
    | {time, operation: (.event | keys[]), paths: $paths,
       executable: $message.process.executable.path, pid: $message.process.audit_token.pid}
  ' > "$out/endpoint.jsonl" 2>>"$out/endpoint-errors.log"
) &
endpoint=$!
set +m
trap 'kill "$endpoint" 2>/dev/null || true' EXIT

# Keep all simulator IDs because XCTest can use a clone. Restart the kernel trace
# periodically because a trace started before simulator boot can stop seeing events.
while [[ ! -e "$out/done" ]]; do
  sudo -n /usr/bin/fs_usage -w -f filesys -t 10 2>>"$out/kernel-errors.log" |
    awk '/ScoutTests|ScoutModel\.sqlite|Seed\.sqlite|scout-sqlite\/trace-pulse/ && /mkdir|rmdir|unlink|rename|removefile/ {print; fflush()}' >> "$out/kernel.log"
  sleep 1
done &
kernel=$!

printf 'destination=%s\npath=%s\n' "$device" "$root" > "$out/directory.log"
previous=unknown
next_pulse=0
while [[ ! -e "$out/done" ]]; do
  # Distinguish a quiet test store from a tracer that stopped receiving events.
  if (( SECONDS >= next_pulse )); then
    touch "$out/trace-pulse" && rm -f "$out/trace-pulse"
    next_pulse=$((SECONDS + 15))
  fi
  inode=$(stat -f '%i' "$root" 2>/dev/null) || inode=absent
  if [[ "$inode" != "$previous" ]]; then
    printf '%s inode=%s\n' "$(date -u '+%Y-%m-%dT%H:%M:%SZ')" "$inode" >> "$out/directory.log"
    previous=$inode
  fi
  sleep 1
done
wait "$kernel"
