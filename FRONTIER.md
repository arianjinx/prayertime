# Frontier

The current score for each rung, then the evidence for every step, newest first. FRONTIER.jsonl holds the same steps as one JSON line each, including rejected attempts.

| Rung | Name          | Score                              | Frontier                            | Commit  |
| ---- | ------------- | ---------------------------------- | ----------------------------------- | ------- |
| R0   | Gate          | yes                                | yes                                 | cb9de44 |
| R1   | Offline times | 330/366 (first fail 2026-06-02 sunrise, 1 min early) | 366/366               | cb9de44 |
| R2   | Countdown     | 6/6 (worst 5 ms late)              | 6/6                                 | cb9de44 |
| R3   | Dependencies  | 0 flagged                          | 0 flagged                           | cb9de44 |
| R4   | Memory        | 55.5 MB                            | not set yet | cb9de44 |
| R5   | Taste         | manual                             | the owner's yes                     | cb9de44 |

## Speed and memory method

A speed or memory number counts only when measured this way:

- Same Mac, idle, on AC power. Record the platform, the CPU model and the core count, never the machine's name.
- Baseline and candidate run interleaved (A B, B A, A B, …), at least 6 pairs, each a fresh start of `scripts/score`.
- Report the median and a paired 95% confidence interval for the change. Accept only if the whole interval is a gain and no other rung drops.
- Record the exact command and both commits.

## Evidence

### 2026-12-11, cb9de44: baseline

`scripts/score --online` printed R0 yes, R1 330/366 with the first failure on 2026-06-02 at sunrise (1 minute early), R2 6/6 with the worst tick 5 ms late, R3 0 vulnerable packages and R4 55.5 MB. The first R1 and R4 measurement, at the scaffold, was 330/366 and 54.6 MB.
