# The orchestrator's messages

Forms that worked on 2026-11-26 to 2026-11-29. `LNN` is the row, `<base>` the base branch (`v2`),
and `<…>` a value to fill in. Send them with `SendMessage` to the row's `local_…` session id. Keep
each message to what the row needs now, since the brief and the plan hold the rest.

## A held start (`start_session`, initiation `user_asked`)

> **Hold until the orchestrator sends "LNN: go".** Do not read or build anything yet: reply "LNN
> standing by" in one line and end your turn.
>
> **Task, after go:** build row LNN of `<the plan of record>`, which the owner added on `<date>`
> ("`<the owner's words>`"). `<two or three sentences on the task, with the file and function where
> it starts>`. The go message tells you where its brief is and gives the queue's current protocol.
>
> **House rules:**
> - Every heavy job goes through `Scripts/heavy.sh`, in the background.
> - Never run `devicectl --remove-existing-content`. Never launch the installed Mac app or
>   `open frusexplorer://`.
> - Work inline.
> - Use AskUserQuestion only for a question the row can't go on without, and send the orchestrator
>   one line first (SendMessage `to: <orchestrator id>`).

## The go

> LNN: go. `<where the row sits: before which build, beside which rows; whichever is ready first
> lands first>`.
> - **First:** `git fetch origin && git checkout -b claude/lNN-<slug> origin/<base>`, which is
>   `<sha>` or later. `<Whether its DerivedData is gone, so the first build is from empty>`. Check the
>   disk before it: the floor is 40 GB.
> - **Read:** `<the plan rows and records it meets, the issues, the memory notes>`.
> - **The task:** `<the owner's words; what done looks like>`.
> - **Owed:**
>   - the gap shown first (decision 183);
>   - the change, with its tests;
>   - pins re-taken, each with its reason;
>   - the manuals and EditableContent, where they describe it;
>   - the plan's records: the row in the rows' table, a brief, the owner's answer as a decision, and
>     any choice of its own as another;
>   - a session-log entry;
>   - a PR draft;
>   - the web edition's hand-over, if shared code changes.
> - **Decisions:** draft yours after the last on `<base>` (`<n>`), and renumber at your head.
> - **The lock:** `<the side-row loop, or the critical form>` (SKILL.md §4). Run one call per job, in
>   the background.
> - **Landing:** send "LNN ready to land" with the head and the counts. I'll name your landing set's
>   base and set your flag. At the head: merge `origin/<base>` normally (never `-s ours`), push, open
>   the PR, bind it with Auto-fix on, and send "LNN PR #N open". Never merge it yourself. After the
>   merge: the hand-over if owed, the memory hub's record, then "LNN done".
> - **House rules:** `<as in the held start>`.

## The landing set's base (on "LNN ready to land")

> LNN: you land after `<LMM>`, whose PR #`<n>` (head `<sha>`) is in CI. Run your landing set now, while
> it runs.
> 1. Merge `origin/<base>` (`<sha>`) normally. Then fetch and merge `<LMM>`'s pushed head `<sha>`
>    (`origin/<branch>`). `<What it also edits, so both rows' entries and ranges are kept.>`
> 2. The flag reads "landing LNN", so run `Scripts/heavy.sh` directly, with the whole set in ONE call:
>    `<the list, -only-testing:FRUSExplorerTests, OS pinned>`. Read each count back, and shut each
>    simulator down after its run.
> 3. Record the landing set in your plan row's record, then send "LNN READY TO PUSH" with the tested
>    tree's SHA and the counts. Don't push yet.

## At the head (after the PR ahead merges)

> LNN: you're at the head. #`<n>` merged as `<sha>`, a squash onto `<parent>` at `<time>` UTC, and its
> tree, `<tree>`, is the head's, which your tested tree already holds, so your run stands.
> 1. Merge `origin/<base>` (`<sha>`) normally. It should leave your code tree as tested. Check that,
>    and say so.
> 2. Write #`<n>`'s Merged line in `<LMM>`'s record: *Merged as #`<n>`, `<sha>`, a squash onto
>    `<parent>` (`<LKK>`, #`<k>`) at `<time>` UTC on `<date>`, from its head `<head>`, whose tree,
>    `<tree>`, it keeps; auto-merge was off, and it closed `<no issue | #…>`. Recorded by LNN, at its
>    head.*
> 3. Push, open the PR (one `Closes #N` line per issue), bind it with Auto-fix on, and send "LNN PR
>    #N open" with the head and the tested tree's SHA. Never merge it yourself.

## Merged (to the row whose PR just landed)

> LNN: merged. #`<n>` is `<sha>`, a squash onto `<parent>` at `<time>` UTC, and its tree, `<tree>`, is
> your head's. `<The next row>` writes its Merged line at its head. Now `<post the hand-over as a PR
> comment>`, write the memory hub's record, and send "LNN done". Keep the session until I've
> archived it.

## A hold (when a row must wait, or a build must wait for a new row)

> `<Row>`: HOLD your heavy job. If it has started, stop it cleanly and say so. `<Why, in the owner's
> words where they decided it.>` Keep preparing what needs no lock. When `<the row ahead>`'s PR opens,
> I'll send its head, so you can run your set on it during its CI.

Then check the lock yourself: a hold waits behind the row's current turn.

## While another row is critical

> `<Row>`: while `<LKK>` is the critical row, keep each development job to `-only-testing` on the
> suites you touch, plus `swift test --filter` for the kit's, and leave the full unit target and the
> full `swift test` to your landing set. A long development job holds the lock against `<LKK>`, whose
> flag can't interrupt a job already running.

## The standby CI fix

> CI fix: a C failure on `<base>` for you to diagnose. Read only, no push until we've talked.
> **What failed:** run `<id>` at `<sha>`, job `<id>`, on `<test>`: "`<message>`". `<Whether the rerun
> step ran.>` **Where it passes:** `<the Mac runs, the other CI runs>`. **My guess, to test rather than
> assume:** `<…>`. **The task:**
> 1. Read the log.
> 2. Find what the test waits on. If the app itself can fail, say so first.
> 3. Propose the smallest fix, with its evidence, before changing anything.

## The release build's go

> `<Build row>`: go. `<Its brief's part 2 stands, with what changed since it was held: the rows that
> landed, the base's SHA.>`
> 1. Merge `origin/<base>` and rebase the plan change.
> 2. The CloudKit promotion is done, `<with the read-back's facts>`, so clear
>    `identifiersAwaitingDeploy`, re-take the inventory's count and digest, and run the live gate in
>    the checkout the owner archives from.
> 3. Do the bump by CLAUDE.md's procedure.
> 4. Write the notes, against the last App Store release: new behaviour only, all fixes in one
>    undescribed line, each within 4,000 characters. `<The re-index line, and each row's notes line.>`
> 5. Run the heavy job in one call, under "landing `<build row>`".
> 6. Send "ready to land", then do the at-the-head steps, then write the archive card with the
>    lock-hold offer. The tag is pushed on the owner's word.

## A decision for the owner (AskUserQuestion)

- **The question:** "`<n>` of `<m>`. `<Row>` (`<what it is>`, merged as #`<n>`), choice `<k>`, built and
  on `<base>`: `<the choice in plain words, with its figures>`. Keep it?"
- **The options:**
  - "Keep it (Recommended)": "`<stands as built>`";
  - `<the realistic alternative, in a few words>`: "`<what it would change, and its cost>`";
  - "Change it otherwise": "Say what you'd want. A follow-up row changes it."

  Offer "Tell me more" in place of the third when the text is long.
- **Record the answer at once:** the answers file, then the roster. Then send it to the row that
  records it.
