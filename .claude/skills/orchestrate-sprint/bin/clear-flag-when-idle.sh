#!/bin/bash
# Copyright 2026 The FRUS Explorer Contributors
#
# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
#     http://www.apache.org/licenses/LICENSE-2.0
#
# clear-flag-when-idle.sh WORKTREE_NAME FLAG_TEXT [GRACE_SECONDS]
#
# Takes a landing flag down once a row has finished all its heavy jobs. Waits until a heavy job
# from the worktree named WORKTREE_NAME (the folder under .claude/worktrees/) has held the lock,
# then until no heavy job from it has existed for GRACE_SECONDS (default 600), and then removes the
# landing flag if it still reads FLAG_TEXT. It exits at once, leaving the flag, if the flag stops
# reading FLAG_TEXT, for example when the orchestrator takes it down by hand.
#
# Use it when a row's landing window holds several Scripts/heavy.sh calls with work between them
# (a count, a commit of its figures, then the landing set): the grace bridges the gaps, and the
# flag still comes down without waiting on the row's report. Take it down by hand sooner when the
# row reports its last job done.
#
# Settings: FRUS_LANDING_FLAG and FRUS_HEAVY_LOCK, as clear-flag-after.sh reads them.
set -u
wt=${1:?usage: clear-flag-when-idle.sh WORKTREE_NAME FLAG_TEXT [GRACE_SECONDS]}
text=${2:?usage: clear-flag-when-idle.sh WORKTREE_NAME FLAG_TEXT [GRACE_SECONDS]}
grace=${3:-600}
flag=${FRUS_LANDING_FLAG:-$HOME/Library/Caches/FRUS-Explorer/landing-pending}
holder=${FRUS_HEAVY_LOCK:-$HOME/Library/Caches/FRUS-Explorer/heavy-job.lock}.holder
held=""
idle_since=""
jobs_from_worktree() {
  for p in $(pgrep -f 'lockf -k'); do
    lsof -a -p "$p" -d cwd -Fn 2>/dev/null | grep -q "^n.*/worktrees/$wt\$" && echo "$p"
  done
}
while :; do
  if [ "$(cat "$flag" 2>/dev/null)" != "$text" ]; then
    echo "$(date -u +%H:%M:%S) the flag no longer reads '$text' ($(cat "$flag" 2>/dev/null || echo none)); leaving it"
    exit 0
  fi
  if [ -z "$held" ] && grep -q "/worktrees/$wt:" "$holder" 2>/dev/null; then
    held=$(date -u +%H:%M:%S)
    echo "$held a job from $wt holds the lock"
  fi
  if [ -n "$held" ]; then
    if [ -n "$(jobs_from_worktree)" ]; then
      idle_since=""
    else
      if [ -z "$idle_since" ]; then
        idle_since=$(date +%s)
        echo "$(date -u +%H:%M:%S) no job from $wt; waiting ${grace}s"
      fi
      if [ $(( $(date +%s) - idle_since )) -ge "$grace" ]; then
        rm -f "$flag" && echo "$(date -u +%H:%M:%S) flag '$text' removed after ${grace}s with no job from $wt"
        exit 0
      fi
    fi
  fi
  sleep 20
done
