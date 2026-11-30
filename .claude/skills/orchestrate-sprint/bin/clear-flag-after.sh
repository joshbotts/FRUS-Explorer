#!/bin/bash
# Copyright 2026 The FRUS Explorer Contributors
#
# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
#     http://www.apache.org/licenses/LICENSE-2.0
#
# clear-flag-after.sh LOCKF_PID FLAG_TEXT
#
# Takes a landing flag down the moment one heavy job ends. Waits for the heavy job whose lockf
# process is LOCKF_PID to exit, then removes the landing flag if it still reads FLAG_TEXT, and prints
# when the job took the lock and when it ended. Use it for a landing set run as one Scripts/heavy.sh
# call; for a row that runs several calls in a row, use clear-flag-when-idle.sh.
#
# Why: a flag that outlives its job blocks every row whose loop waits on it, the critical row
# included. Keying on the job's own lockf process clears the flag even if the job fails or the
# row's session is slow to report.
#
# Find the PID: for p in $(pgrep -f 'lockf -k'); do lsof -a -p "$p" -d cwd -Fn; done
# Settings: FRUS_LANDING_FLAG (default ~/Library/Caches/FRUS-Explorer/landing-pending) and
# FRUS_HEAVY_LOCK (default ~/Library/Caches/FRUS-Explorer/heavy-job.lock).
set -u
pid=${1:?usage: clear-flag-after.sh LOCKF_PID FLAG_TEXT}
text=${2:?usage: clear-flag-after.sh LOCKF_PID FLAG_TEXT}
flag=${FRUS_LANDING_FLAG:-$HOME/Library/Caches/FRUS-Explorer/landing-pending}
holder=${FRUS_HEAVY_LOCK:-$HOME/Library/Caches/FRUS-Explorer/heavy-job.lock}.holder
started=""
while kill -0 "$pid" 2>/dev/null; do
  if [ -z "$started" ] && grep -q "pid $pid," "$holder" 2>/dev/null; then
    started=$(date -u +%H:%M:%S)
    echo "job $pid took the lock at $started UTC"
  fi
  sleep 20
done
echo "job $pid ended at $(date -u +%H:%M:%S) UTC (took the lock at ${started:-a time not seen})"
if [ "$(cat "$flag" 2>/dev/null)" = "$text" ]; then
  rm -f "$flag" && echo "flag '$text' removed"
else
  echo "flag now reads: $(cat "$flag" 2>/dev/null || echo none) (left as is)"
fi
