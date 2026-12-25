# How practice adapts in Sunbeam Harbor

The [question generator](../game/questions.gd) builds numeric and choice problems from the skill, level, cap and variant. Templates split totals, construct missing terms and patterns, or use activity-specific rules. Alternatives can include nearby numbers or swapped digits. Choice order is shuffled. A fingerprint uses the skill, wording and expression, independent of answer order.

[Learning](../game/learning.gd) persists a pending question per activity slot. Returning to that slot reuses it. For a new question the generator tries up to 24 candidates against the skill's 20 recent fingerprints, then favors the oldest available repeat. Small pools can repeat.

## Reading

[Reading progression](reading.md) has its own level, skill totals and evidence window. Only independent first decisions in the current reading band can move it. Instructions are free. Help, spoken decoding and retries stay out of the adjustment window. The remainder of this guide covers mathematics.

## Choosing a skill

Mixed practice uses weighted round robin. Each eligible group accrues its weight, the largest balance wins and the total weight is subtracted from that balance. The same rule selects a skill within the group, giving extra-practice skills weight two instead of one. Balances persist. Story and direct selections bypass the queue.

| Category | Skills | Default weight |
| --- | --- | ---: |
| 0 | gear, balance, bridge, missing_sub | 35 |
| 1 | addition, subtraction | 25 |
| 2 | place, sequence | 20 |
| 3 | duck, wall | 10 |
| 4 | time, money | 5 |
| 5 | shape, measure | 5 |

Default level is 3 of 5. Levels 1 and 2 cap the range at 5 and 10 or the lower configured value. Level 3 uses the configured base, normally 20 for arithmetic and 100 for place value. Unless fixed, level 4 raises the ceiling to at least 30, or 100 for place value, and level 5 to 100. Individual templates determine how the range is used.

## What changes a level

Only an unaided first submission at the skill's current level enters the rolling window. Both correct and incorrect answers count. The default rules take effect after ten eligible submissions.

- **90% or higher** can raise the level by one if correct responses cover at least six distinct problems. With custom thresholds the variety requirement is the smaller of six and the promotion percentage divided by ten, rounded up.
- **Below 70%** increases the skill's weight for subsequent mixed practice.
- **Below 60%** in two consecutive, non-overlapping sets of ten can lower the level by one. A single weak set cannot lower it.

The boundaries are configurable. Automatic level changes require adaptation to be enabled and clear the window. Changing a skill's level or cap in settings clears affected evidence and pending items. Extra weighting is calculated separately from level changes.

## Help, retries and goals

A strategy hint is tier 1, a visual tool tier 2 and a demonstration tier 3. The highest tier stays with the question. A demonstration retires the pending item. Incorrect answers allow retries. A correct submission closes the item. After an unaided miss, a successful retry still belongs to assisted or retried work.

The daily counter advances on the first valid submission, even a miss or a helped answer. It resets with the system's local date. The default goal is 15. Mixed practice batches can contain one, three or five items. Free play remains available and questions are untimed.

These are explicit rules. No model is trained, and a level is not an estimate of school attainment. See the [event dictionary](analytics.md) for the difference between a dashboard count and a level decision.

The dashboard and the difficulty window answer different questions. Dashboard accuracy includes all independent first attempts in the selected history. A pending item from a different level can appear there while being excluded from the current evaluation window. The rules operate per skill, so a mixed-practice session can update several windows.

## Harbor Stories revision

Open a clue at its physical source and use Explore to choose your own route. Help repeats the task, offers a strategy, suggests a match and finally offers guided travel or marks a kite. More exposes optional landmark navigation and recorded reading tools. A mistaken door, item, dig or interview requires an explicit action. Proximity never answers a card. Kites keep their saved shuffled order and can be held still. Two-step stories retain both clues in the journal. Five bands, the independent first-decision rule and all math thresholds are preserved.

## Optional narration in 0.2.0B.1D

Hearing a mathematics question never changes its answer, hint tier or first-response eligibility. A reading decision heard aloud remains listening-supported. It can earn full rewards but supplies no independent decoding evidence. The third reading hint offers guidance without printing the solution. Choosing Guide me then records navigation separately.
