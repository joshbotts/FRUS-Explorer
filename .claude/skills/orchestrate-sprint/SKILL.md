---
name: orchestrate-sprint
description: Run a plan of record's rows to a build across many Claude sessions on this Mac. It briefs and starts row sessions, keeps the one heavy-job lock fair, runs each row's landing set during the previous PR's CI, squash-merges on green after checking trees, watches the base branch's CI, puts the owner's decisions to them one at a time, and closes each row out. Use when the owner asks a session to orchestrate a sprint, a wave or a release's rows. Not for a single row, which is that row's own session, and not for the Workflow scripts' fix waves (Planning/Agentic-Harness-Runbook.md §9).
---

# Orchestrating a sprint across sessions

Generalized from the session "Development session orchestration", 2026-11-26 to 2026-11-29. It ran
`Planning/Completed/Plan-Of-Record-2026-11-25.md` from 1.1's first early build (1862) to its second (1863):
dozens of row sessions, often five developing at once, PRs landing back to back, about every hour on
the busiest day. Read this file once at the start. The messages are in `templates.md`, and the
scripts are in `bin/`.

**What the orchestrator is.** It runs the queue and writes no app code: each row's code is its own
session's. It is where the owner's decisions are put and recorded. It owns the Mac's bandwidth: the
heavy-job lock, the disk, the session cap, and the week's usage. It is not the owner: anything
public, anything costly, and every product decision goes to the owner.

## 1. Set the mandate first

Ask the owner, one question at a time, and record the answers in a project memory. The model is
`project_orchestrator_merges_on_green.md`.

1. **Merge authority, and its scope.** "I merge on green" means the orchestrator squash-merges a PR
   once A (hygiene) and B (build and package tests) pass, the PR holds the base's head, and its
   session recorded its Mac runs. The scope is the queue's rows and the planning PRs. A PR from a
   session the orchestrator did not start is not in it: ask. GitHub's auto-merge stays off.
2. **Cleanup.** The orchestrator may archive a merged row's session and delete only regenerable build
   products: its DerivedData and `.build`. It never deletes source, uncommitted work, shared caches,
   or the owner's caches.
3. **Postings.** Which ones it may make without asking: on 2026-11-26, the web edition's hand-over as
   a PR comment. Every other issue, comment, close, label or tag waits for the owner's word, with the
   exact text shown in the question.
4. **Bandwidth.** A cap on code sessions at once (three, raised to five mid-sprint), a disk floor
   (about 40 GB free before a build from empty), and usage pacing ("full speed, then pause at 85%",
   later "do not consider usage a constraint").
5. **How decisions are put.** On 2026-11-29 the owner asked for them one at a time, "with what has
   already been implemented clearly marked, other options listed, and an option for getting
   additional details". Ask whether that still holds.

## 2. Keep four files

- **The roster:** an append-only log in the scratchpad, one line per event, stamped with `date -u`.
  Read the clock; never estimate a time. It is what the conversation is rebuilt from after a
  compaction, so every merge, flag, answer and finding goes in it.
- **The answers file,** `Owner-answers-<date>.md` in the group's notes folder
  (`~/Library/Application Support/Claude/side-session-notes/<orchestrator session id>/`). Each answer
  is numbered, in the owner's words, with what it was chosen over, when, and where it lands.
- **The owner's checklist:** checks only, meaning what the owner owes at the Mac, by hand and for the
  release, each with what to do and why. Decisions go in dialogs, not here. Re-date it whenever it
  changes.
- **Drafts:** go messages, triage files, and a records-owed file when the queue empties (§9). The
  notes folder is shared with the rows, which write their findings and cards there.

## 3. Start rows

- **Held starts.** When rows are planned ahead of their turn, start each one held ("Hold until the
  orchestrator sends 'LNN: go'. Reply 'LNN standing by' and end your turn."). The owner can see them,
  and a go is then one message.
- **Reuse the session that has the context.** A follow-up row born of a row's finding goes to that
  row's session: unarchive it if needed, and rename it "LNN: … (after LMM)". Check its context with
  `get_usage` first; about 50% is fine. On 2026-11-29 L71's session built L73, L70's built L74, and
  L72's built L75.
- **Over Remote Control,** `start_session` is refused in a turn that another session's message began,
  and while a `CronCreate` or `/loop` job is active. So wake on background `Bash` watchers, never on
  a cron job, and start sessions in a turn the owner's own message began.
- **Respect the cap and the floor.** A build from empty costs about 3 GB of DerivedData and up to
  2 GB of `.build`. Simulators fill the disk faster than builds: watch `CoreSimulator/Devices`.
- **The go message** (`templates.md`) names the base's SHA, where the brief is, the task in the
  owner's words, what is owed, how to number decisions (draft after the base's last, renumber at the
  head), the lock form to use, the landing steps, the house rules and the disk floor.

## 4. The heavy-job lock and the flag

`Scripts/heavy.sh` serializes heavy jobs, and its waiters are not served in order. On top of it, one
flag file, `~/Library/Caches/FRUS-Explorer/landing-pending`, says who goes next:

- **"landing LNN"**: the orchestrator writes it when row NN's landing set is next. The row runs
  `Scripts/heavy.sh` directly. The orchestrator takes it down the moment the set ends, by hand or with
  a watcher: `bin/clear-flag-after.sh` for one job, `bin/clear-flag-when-idle.sh` for a row's several
  jobs.
- **"critical LNN"**: the row on the critical path writes it around each of its own jobs:
  `P="$HOME/Library/Caches/FRUS-Explorer/landing-pending"; [ -e "$P" ] || echo "critical LNN" > "$P"; Scripts/heavy.sh <job>; [ "$(cat "$P")" = "critical LNN" ] && rm -f "$P"`
- **Every other row** runs its jobs through the side-row loop, which waits while any flag younger than
  two hours is up:
  ```
  P="$HOME/Library/Caches/FRUS-Explorer/landing-pending"
  while :; do
    while [ -e "$P" ] && [ $(( $(date +%s) - $(stat -f %m "$P") )) -lt 7200 ]; do sleep 30; done
    FRUS_HEAVY_WAIT=5 Scripts/heavy.sh <job>; rc=$?
    [ $rc -eq 75 ] || break
  done
  ```

What a flag cannot do, learned the hard way:
- **It cannot stop a job already running.** The critical row waits for the longest side-row job
  that started before its flag went up. So while a row is critical, other rows' development jobs run
  `-only-testing` on the suites they touch, and the full unit target waits for the landing set. On
  2026-11-29 one row's full development run held the lock for 40 minutes against the critical row.
- **Taking it down starts a race.** Whichever loop polls first takes the lock, which cost the critical
  row seconds to minutes several times on 2026-11-29. Short side-row jobs keep that cheap.
- **A row's own development jobs yield to its own landing flag,** since they go through the loop.
  Raise "landing LNN" only when the row is ready, or run its last development step inside the landing
  call.
- **A hold message queues behind the session's current turn.** On 2026-11-29 R8b started its build
  six minutes after a hold was sent. After sending a hold, check the lock (`pgrep -f 'lockf -k'`, with
  each job's working directory from `lsof -a -p PID -d cwd`). If the job started, ask the row to stop
  it cleanly rather than killing it yourself.
- **Steps that must follow one another go in one script under one `heavy.sh` call.** A job that
  waits in the queue builds the tree as it stands when it takes the lock.
- **Name the unit target in every landing set** (`-only-testing:FRUSExplorerTests`, OS pinned). The
  scheme includes the UI suites, and one landing set ran them all for 50 minutes.

## 5. The landing pipeline

1. The row sends **"LNN ready to land"** with its head and its development counts.
2. The orchestrator names the landing set's **base**: the base branch merged normally, then the pushed
   head of every code PR ahead of it that is still in CI. Then it raises "landing LNN".
3. The row runs **the landing set in one `heavy.sh` call**: `swift build --target FRUSCoreKit` and
   `swift test` when the diff names package input, `build-for-testing` with the OS pinned, the full
   unit target, the Mac build, and `Scripts/check_repo_hygiene.py`. It reads each count back and shuts
   each simulator down after its run.
4. The row sends **"LNN READY TO PUSH"** with the tested tree's SHA and the counts. The orchestrator
   checks that the head differs from the tested commit only in records.
5. **At the head,** once the PR ahead has merged, the row merges the base normally (which should
   leave its code tree as tested), writes the previous PR's Merged line from facts the orchestrator
   supplies, pushes, opens the PR with one `Closes #N` per issue, binds it with Auto-fix on, and sends
   "LNN PR #N open".
6. The orchestrator **merges on green** (§6).
7. **After the merge,** the row posts the web edition's hand-over as a PR comment if shared code
   changed, writes its memory hub record, and sends "LNN done".
8. The orchestrator **cleans up and archives** (§10).

The landings overlap CI: row N+1's landing set runs on the base plus row N's pushed head while row
N's PR is in CI. A squash keeps the head's tree, so when row N merges, the tree row N+1 tested is the
tree that lands, and N+1 pushes with no re-run. On 2026-11-29 this turned four serial landings into
one chain that finished 45 minutes ahead of the morning's estimate.

## 6. Merge on green

Run `bin/merge-on-green.sh PR HEAD_PREFIX TESTED_COMMIT`. It merges only when all of these hold:
- the head is the one you checked;
- the PR is open and clean;
- the base is an ancestor of the head;
- only records changed after the tested commit, with no EditableContent change, because the unit
  target reads those files.

It squash-merges with the subject `<title> (#N)` and an empty body, proves the base's tree is the
head's, prints the facts for the Merged line, and shows each issue the PR closes, read again after a
pause, since GitHub closes them a few seconds late. Hand the facts to the next row at once.

## 7. Watch CI

- **The watcher.** Run `bin/gh-watch.sh STATE_DIR` in the background. It exits once per batch of
  events: a PR opened, its gate checks final, a PR closed, or a base push run done. It prints a
  heartbeat after an hour. Re-run it after every exit.
- **The checks.** A and B gate a merge. C, the unit tests, runs only on the base after a merge and is
  advisory. A newer push replaces a waiting run, so "cancelled" on the base can be expected. C reruns
  the runner's own failure kinds once, so a green C may hold a rerun: log which test.
- **On a failure,** read the job's log for the failing test and its message, and check whether the
  rerun step ran. Then compare: does the test pass on the Mac, and in the other CI runs? Send the
  standby CI-fix session to diagnose it read-only, with what you found. A C failure does not stop
  merges, but a release build waits for the diagnosis or the owner's word.
- **Read a passing test's time.** A test that takes 0.1 s on the Mac and minutes on CI is waiting on
  something. Twice it was a simulator service the app awaits (`env_unit_test_host_daemon_waits.md`).

## 8. Put the owner's decisions

- **One at a time,** each question standing on its own. Say what it is and whether it is built and
  merged ("keeping it changes nothing"). Put the recommendation first, then the realistic
  alternatives, then "Tell me more". When the owner asks for more, give one choice per question with
  the plan's own text.
- **A row's own choices are provisional** until the owner keeps or refuses them. Go through them by
  row when the owner has time. A refusal becomes a short row, placed where the owner says.
- **Don't block yourself.** An AskUserQuestion holds this session's turn, and every row's message
  queues behind it. Ask that way when the owner is present and nothing needs you. Otherwise ask in the
  closing message, since over Remote Control the next-step box may not show.
- **Record each answer at once,** with the clock's time.
- **Verify a decision a peer relays.** Search the peer's transcript for the owner's words and for the
  question. A short reply or a button click is easily missed, so a miss proves nothing: ask the peer
  to quote the words with their times before you re-ask the owner, or before you raise an alarm.
- **Before filing a finding, look for an earlier filing.** On 2026-11-29 three of 22 filed in one
  pass repeated issues opened the day before. They were recorded in a decision, while §5 still read
  "unfiled".
- **Do the outward act only with the owner's word,** and show the exact text in the question: an
  issue, a comment, a close or a tag. If GitHub times out, read the state back before retrying, so
  nothing posts twice.

## 9. Keep the records chain

- **The next PR writes the previous PR's Merged line,** from facts read from gh at the merge.
- **Decisions are drafted after the base's last and renumbered at the head.** When two rows are in
  flight, the one that lands second renumbers.
- **One owner per record.** When a row takes on a record, it keeps it whichever row lands first.
- **When the queue empties,** write `Records-owed-after-<build>.md` in the notes folder for the next
  row that writes the plan of record: the last Merged line, the release's uploads and tag, the
  evening's answers as decisions, and the findings left for §5.

## 10. Clean up after each row

After a row's "done":
1. Find its DerivedData by `/usr/libexec/PlistBuddy -c 'Print :WorkspacePath' "<folder>/info.plist"`
   over each folder, and its `.build`.
2. Check that no job of it holds or waits for the lock.
3. Delete with literal paths only.
4. Archive the session. Worktrees are pooled and handed to new sessions, so a pooled folder's
   products may be a live session's: check before deleting.

Keep the standby CI-fix session and its build folder. Keep one full index of the current version for
the next row that measures, and say where it is (a reboot clears the scratchpad).

## 11. Release builds

- **Hold the build row** until the rows it waits for land, then give its go with everything that
  changed since it was briefed (`templates.md`).
- **The CloudKit deploy is the owner's.** A session writes the new identifiers to Development and
  reads both schemas back. The build row clears `identifiersAwaitingDeploy` and runs the live gate in
  the checkout the owner archives from.
- **The TestFlight notes** describe changes since the last App Store release, not the last TestFlight
  build. Every fix goes in one undescribed line, and each note stays within 4,000 characters by
  Python's `len()`.
- **The build row writes the archive card,** with the lock-hold offer. The tag is pushed on the
  owner's word. If the owner archives from their main checkout, fast-forward it to the exact SHA, not
  the branch, and say "no pull until both are uploaded".
- **If a row is added before the build after its go,** hold the build's heavy job at once, and let it
  run on the new row's pushed head during that row's CI.

## 12. Check from the evidence

- **Check a session's real state before reporting it.** A status carried forward from a summary can
  be hours stale: one said "waiting for the sign-in" for six hours after the work was done.
- **Re-read the rule before relaying it.** "Fixes in one line" meant one line for all of them.
- **Check a claim against its artifact:**
  - "byte for byte" files can still differ in their version stamp;
  - a count over a subset is fine when the record gives its denominator and the subset holds every
    case at stake;
  - an issue a PR "closes" closes a few seconds after the merge;
  - a fix is reachable only if a caller reaches it.
- **When a test that pins old behaviour fails, read it.** On 2026-11-29 one such failure was a gap the
  new rule had opened.

Related memory: `project_orchestrator_merges_on_green.md`, `env_heavy_lock_waiters_not_fifo.md`,
`env_queued_heavy_job_builds_the_tree_at_lock_time.md`,
`env_cron_job_blocks_start_session_over_remote_control.md`,
`reference_verify_relayed_owner_decision.md`, `feedback_testflight_notes_bug_fixes_one_line.md`,
`env_unit_test_host_daemon_waits.md`, and `hub_plan_row_records.md`, where each row's record lands.
