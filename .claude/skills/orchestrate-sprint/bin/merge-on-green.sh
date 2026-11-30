#!/bin/bash
# Copyright 2026 The FRUS Explorer Contributors
#
# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
#     http://www.apache.org/licenses/LICENSE-2.0
#
# merge-on-green.sh PR HEAD_PREFIX TESTED_COMMIT
#
# Squash-merges a queue PR only when every check below holds, then proves that the base's new tree
# is the PR head's tree, and prints the facts the next row's Merged line needs. It stops at the
# first check that fails and merges nothing.
#   1. The PR's head starts with HEAD_PREFIX: the head the orchestrator checked, not a later push.
#   2. The PR is OPEN and its merge state is CLEAN, so its gate checks passed.
#   3. The base's head is an ancestor of the PR's head: the PR holds everything already landed.
#   4. Between TESTED_COMMIT (whose tree the row's landing set ran on) and the head, only records
#      changed: paths matching RECORDS. A change under Docs/EditableContent/ fails too, because the
#      unit target reads those files (EditableContentKeyTests); set ALLOW_EDITABLE=1 only when you
#      have read that change and know it moves no range.
# Then: gh pr merge --squash --match-head-commit with the subject "<title> (#N)" and an empty body,
# as the owner's merges are; the base's tree must equal the head's; and every issue the PR names to
# close is shown with its state, read again after a pause since GitHub closes them a few seconds late.
#
# Settings: BASE (default v2), REPO (default: gh's repository for this folder), RECORDS (an extended
# regex, default '^(Planning|Docs|\.github)/').
set -euo pipefail
n=${1:?usage: merge-on-green.sh PR HEAD_PREFIX TESTED_COMMIT}
want=${2:?usage: merge-on-green.sh PR HEAD_PREFIX TESTED_COMMIT}
tested=${3:?usage: merge-on-green.sh PR HEAD_PREFIX TESTED_COMMIT}
base=${BASE:-v2}
repo=${REPO:-$(gh repo view --json nameWithOwner -q .nameWithOwner)}
records=${RECORDS:-'^(Planning|Docs|\.github)/'}

head=$(gh pr view "$n" -R "$repo" --json headRefOid -q .headRefOid)
case "$head" in "$want"*) ;; *) echo "STOP: #$n's head is ${head:0:8}, not $want"; exit 1 ;; esac
git fetch -q origin "$head" && git fetch -q origin "$base"
state=$(gh pr view "$n" -R "$repo" --json state -q .state)
[ "$state" = OPEN ] || { echo "STOP: #$n is $state"; exit 1; }
merge=$(gh pr view "$n" -R "$repo" --json mergeStateStatus -q .mergeStateStatus)
[ "$merge" = CLEAN ] || { echo "STOP: #$n's merge state is $merge (gate checks not all passed, or behind)"; exit 1; }
git merge-base --is-ancestor "origin/$base" "$head" || { echo "STOP: $base's head is not in #$n"; exit 1; }
git cat-file -e "$tested^{commit}" 2>/dev/null || { echo "STOP: the tested commit $tested is not in this repository"; exit 1; }
code=$(git diff --name-only "$tested" "$head" | grep -vE "$records" || true)
[ -z "$code" ] || { echo "STOP: files outside the records changed after the tested tree:"; echo "$code"; exit 1; }
ec=$(git diff --name-only "$tested" "$head" -- Docs/EditableContent/ || true)
if [ -n "$ec" ] && [ "${ALLOW_EDITABLE:-0}" != 1 ]; then
  echo "STOP: EditableContent changed after the tested tree; the unit target reads it:"; echo "$ec"; exit 1
fi
echo "checks ok: #$n head ${head:0:8}, $base ${base:+$(git rev-parse --short "origin/$base")}, tested ${tested:0:8} differs only in records"

title=$(gh pr view "$n" -R "$repo" --json title -q .title)
gh pr merge "$n" -R "$repo" --squash --match-head-commit "$head" --subject "$title (#$n)" --body ""
sleep 3
git fetch -q origin "$base"
if [ "$(git rev-parse "origin/$base^{tree}")" = "$(git rev-parse "$head^{tree}")" ]; then
  echo "tree = head's ($(git rev-parse --short "$head^{tree}"))"
else
  echo "WARNING: $base's tree is not #$n's head's tree; read what landed before anything else"
fi
gh pr view "$n" -R "$repo" --json mergedAt,mergeCommit \
  -q '"merged \(.mergeCommit.oid[0:8]) at \(.mergedAt)"'
echo "parent: $(git rev-parse --short "origin/$base^")  head: ${head:0:8}  tree: $(git rev-parse --short "$head^{tree}")"
sleep 8
for i in $(gh pr view "$n" -R "$repo" --json closingIssuesReferences -q '.closingIssuesReferences[].number'); do
  gh issue view "$i" -R "$repo" --json number,state -q '"#\(.number) \(.state)"'
done
