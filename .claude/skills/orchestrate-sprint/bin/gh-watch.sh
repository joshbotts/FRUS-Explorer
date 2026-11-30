#!/bin/bash
# Copyright 2026 The FRUS Explorer Contributors
#
# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
#     http://www.apache.org/licenses/LICENSE-2.0
#
# gh-watch.sh STATE_DIR
#
# Waits for the next GitHub event on the merge queue, prints it, and exits: one exit per batch of
# events, so an orchestrator running it in the background is woken once per batch. Re-run it after
# every exit. The events:
#   - a pull request against BASE opened, or no longer open (merged or closed);
#   - a pull request's gate checks (CHECKS) all reaching a final state at its head, or one failing;
#   - a push run on BASE completing.
# After MAX_POLLS polls with no event it prints a heartbeat line and exits, so a stuck watcher never
# goes quiet for longer than that.
#
# Settings, from the environment:
#   REPO       owner/name (default: the repository gh reports for the current folder)
#   BASE       the branch PRs merge into (default: v2)
#   CHECKS     a regex over check names; those matching are the gate (default: '^[AB] ')
#   POLL       seconds between polls (default: 90)
#   MAX_POLLS  polls before a heartbeat (default: 40, one hour at POLL=90)
#
# STATE_DIR keeps the last snapshot (prs.old, runs.old), so a re-armed watcher reports only what
# changed since the last exit. Delete it to start from a fresh snapshot.
set -u
dir=${1:?usage: gh-watch.sh STATE_DIR}
mkdir -p "$dir"
repo=${REPO:-$(gh repo view --json nameWithOwner -q .nameWithOwner)}
base=${BASE:-v2}
checks=${CHECKS:-'^[AB] '}
poll=${POLL:-90}
max_polls=${MAX_POLLS:-40}

take() {
  gh pr list -R "$repo" --base "$base" --state open --limit 50 \
    --json number,headRefOid,statusCheckRollup \
    --jq ".[] | \"\(.number)|\(.headRefOid[0:8])|\" + ([.statusCheckRollup[]? | select(.name|test(\"$checks\")) | \"\(.name[0:1])=\(if .status==\"COMPLETED\" then .conclusion else .status end)\"] | sort | join(\",\"))" \
    > "$dir/prs.new" 2>"$dir/err" || return 1
  gh run list -R "$repo" --branch "$base" --event push --limit 5 \
    --json databaseId,status,conclusion,headSha \
    --jq '.[] | "\(.databaseId)|\(.headSha[0:8])|\(.status)|\(.conclusion)"' \
    > "$dir/runs.new" 2>>"$dir/err" || return 1
}

lookup() { awk -F'|' -v k="$1" '$1==k' "$2"; }

# Final when every gate check has a conclusion. The gate's names are the CHECKS regex's matches,
# shortened to their first character (A, B, ...), so this asks only that none is still running.
is_final() {
  [ -n "$1" ] || return 1
  case "$1" in *IN_PROGRESS*|*QUEUED*|*PENDING*|*WAITING*|*REQUESTED*|*EXPECTED*) return 1 ;; esac
  return 0
}
has_failure() {
  case "$1" in *FAILURE*|*CANCELLED*|*TIMED_OUT*|*STARTUP_FAILURE*|*ACTION_REQUIRED*) return 0 ;; esac
  return 1
}

if [ ! -f "$dir/prs.old" ] || [ ! -f "$dir/runs.old" ]; then
  until take; do sleep 30; done
  mv "$dir/prs.new" "$dir/prs.old"
  mv "$dir/runs.new" "$dir/runs.old"
fi

n=0
while [ "$n" -lt "$max_polls" ]; do
  n=$((n + 1))
  sleep "$poll"
  take || continue
  events=""
  while IFS='|' read -r num head state; do
    [ -z "$num" ] && continue
    old=$(lookup "$num" "$dir/prs.old")
    if [ -z "$old" ]; then
      events="$events
PR #$num opened (head $head; checks: ${state:-none yet})"
    elif [ "$old" != "$num|$head|$state" ]; then
      if is_final "$state" || has_failure "$state"; then
        events="$events
PR #$num checks at head $head: $state"
      fi
    fi
  done < "$dir/prs.new"
  while IFS='|' read -r num head state; do
    [ -z "$num" ] && continue
    [ -n "$(lookup "$num" "$dir/prs.new")" ] || events="$events
PR #$num is no longer open (merged or closed; last head $head)"
  done < "$dir/prs.old"
  while IFS='|' read -r id sha status concl; do
    [ -z "$id" ] && continue
    [ "$status" = "completed" ] || continue
    old=$(lookup "$id" "$dir/runs.old")
    case "$old" in *"|completed|"*) continue ;; esac
    events="$events
$base push run $id at $sha completed: $concl"
  done < "$dir/runs.new"
  mv "$dir/prs.new" "$dir/prs.old"
  mv "$dir/runs.new" "$dir/runs.old"
  if [ -n "$events" ]; then
    date -u '+[%Y-%m-%dT%H:%M:%SZ]'
    printf '%s\n' "$events" | sed '/^$/d'
    exit 0
  fi
done
echo "heartbeat: no GitHub event on the queue in $((max_polls * poll / 60)) minutes"
