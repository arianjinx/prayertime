# LOOP: one hill-climb iteration

Repeat until every rung in GOAL.md is at its frontier.

1. **Measure.** `git pull --rebase`, then `scripts/score > /tmp/score-prayertime.json`. Add `--online` for R3, which needs the network. Compare it with the last lines of FRONTIER.jsonl. An unmeasured rung is not a drop.
2. **Pick the lowest rung below its frontier.** Work on the `first_fail` the score names. Skip anything FRONTIER.jsonl already rejected, unless you have a new reason.
3. **Find the cause, not the symptom.** For R1, compare the failing day in `test/fixtures` with what Kemenag publishes for the same day, then with its method: Fajr at 20°, Isha at 18°, plus ihtiyat. For R2, run `TRACE=1 STATUS_ITEM_HOST=cat bun src/main.ts` and read the late frame. For R4, profile the shell before you read code. Do not guess.
4. **Fix it with a check that fails before and passes after.** Use the recorded Kemenag schedule. Compare against Kemenag, not against a copy of this code. Do not edit `scripts/score` or `scripts/score.ts` to make a number go up.
5. **Gate.** `scripts/verify.sh` passes. Never silence a check or weaken a test: change the code until it passes.
6. **Prove it went up.** Score again. If any measured rung went down, revert. A speed or memory claim needs the method in FRONTIER.md.
7. **Record and push.** Append one line to FRONTIER.jsonl and update the table in FRONTIER.md. Commit with `type(scope): summary`. Name the rung, the old score, the new score and the cause. Then `git pull --rebase && scripts/verify.sh && git push` to main. The pre-push hook runs `scripts/verify.sh` again on the commit it pushes.

Log a rejected attempt too, with `"accepted": false` and the numbers, so no one retries it.

## Folders

Give each agent one folder, and never two agents one folder.

| Folder                         | Rungs it moves                         |
| ------------------------------ | -------------------------------------- |
| `src/schedule.ts`, `test/`     | R1                                     |
| `src/main.ts`, `src/kemenag.ts` | R2 and R4                             |
| `package.json`, `bun.lock`     | R3                                     |
| `host/`                        | R5. `host/Signature.swift` stays as it is in every one of the maker's menubar apps; ask the lead before you change it |

`scripts/score` and `scripts/score.ts` are the meter. Nobody edits them to pass. `test/fixtures` and the frontier files are shared.

## Working beside other agents

- Own one folder. Never edit a folder another agent owns. Ask the lead instead.
- Work in your own git worktree. Rebase before every push. On a conflict in someone else's change, keep theirs and redo yours on top.
- Everyone appends FRONTIER.jsonl. `.gitattributes` merges it by keeping both sides. In FRONTIER.md, keep both sides by hand.
- Keep slices small and push often. Unpushed work is lost when an agent dies.
- One run of the app at a time on a machine: two copies fight over the menubar and the cache.
- End every session with nothing unpushed.
