# Sunbeam Harbor learning reports

## Reading report

**Parents → Reading** shows all-time counters since reset and up to 500 recent events per profile. First-try accuracy includes assisted first attempts. The independent fraction uses only first attempts with no hint or clue, word or choice audio. A successful retry counts under **Helped or retried**, since the child already received feedback. A linked adventure can produce two decisions and one completion. Unplayed skills have no denominator. See [Reading rules](reading.md).

**Reading CSV** writes a separate local `SunbeamHarbor-reading-` report in event order. The columns are `utc, activity, item, step, event, response, attempt, hint_tier, reads, correct, independent, skill, level, passage, target`. Item IDs start at zero within an activity. A choice belongs to an attempt. Filter to `attempt` before computing correctness. Separate unprompted retries from requested assistance using the attempt, hint and read columns. Completion and request rows do not represent wrong answers. The report can include commas and line breaks in quoted passages. Cumulative counters can cover more events than the CSV.

## Mathematics report

[Learning](../game/learning.gd) appends a JSON object per submission, hint or demonstration to the active generation's `learning.jsonl`. Simply opening a question produces no event. The exported filename starts with `SunbeamHarbor-learning-`. The parent area exports parsed events as a 23-column CSV. Malformed or incomplete rows can be skipped. The dashboard separates earlier-format entries from current events and groups by day and skill. It also lists misses and word-problem results.

## CSV dictionary in file order

| Fields | Meaning |
| --- | --- |
| timestamp, day | UTC event time without a zone suffix and local goal date. They can differ near midnight. |
| kind, legacy | attempt, hint or demo and an earlier-format flag. Analyze current rows separately. |
| id, task, skill | Skill and serial identifier, activity slot and skill key. IDs can repeat across profiles or resets. |
| category, word | Zero-based [group](learning.md) and word-problem flag. |
| level, cap | Difficulty and configured range at generation. |
| question | Combined prompt and math text. |
| answer, response, expected | Numeric input or zero-based choice index, displayed response and target text. Help uses -1 and an empty response. |
| attempt, correct | Submission count so far and correctness. Help rows are false and must be filtered out of accuracy. |
| guided, help, used_hint | Demonstration flag, tier from 0 to 3, and positive-tier flag. Attempts retain prior assistance. |
| independent | True only for a first submission with no help, including a miss. |
| practice_seconds, explore_seconds | Cumulative whole seconds at the event. Practice includes unfinished challenges and bridge play. Exploration covers other counted play modes. Never sum these columns as durations. |

The exporter prefixes risky leading characters in string cells with an apostrophe. Treat files as private input. Use a CSV reader to preserve quoted text. Reports contain no separate player column. Local timestamps and answer patterns can still identify activity.

## Worked example

The [synthetic CSV](examples/synthetic-learning.csv) contains five invented events. A player solves one problem, misses another and retries, then requests a hint before solving the third. The [dashboard](../game/parents.gd) rounds percentages to whole numbers and displays “0 answers” for an empty denominator.

| Metric | Calculation | Result |
| --- | --- | ---: |
| First answers correct | Correct attempts numbered 1 / all attempts numbered 1 | 2/3 · 67% |
| Independent first accuracy | Correct independent attempts / independent attempts | 1/2 · 50% |
| All answers correct | Correct attempts / attempts | 3/4 · 75% |
| Assisted or retried | Non-independent attempts / attempts | 2/4 · 50% |
| Help before first answer | Non-independent first attempts / first attempts | 1/3 · 33% |

The daily counter advances by three. Only two are eligible for the level window assuming unchanged levels. Word-problem first accuracy uses the first-answer calculation filtered to `word=true`. Strategy, visual and demo counts are event totals.

A useful follow-up is to group first attempts by skill and compare help use at the same level. Skill selection, retries and changing difficulty affect the sample. A change in accuracy alone cannot establish a learning effect.

![Parent overview with three first answers and one retry](../media/gameplay/dashboard.png)

The dashboard capture replays the same event sequence with newly generated questions. Its dates, elapsed time and prompts can differ from the CSV. Logs and exports persist locally, and backups can survive resets. See [privacy and retention](../PRIVACY.md).

## Interpreting the differences

The first submission preserves what happened before feedback or retrying. An independent first miss stays in the denominator even when a player later solves that problem. A helped first answer counts toward first-answer accuracy and the daily goal. It stays outside independent accuracy. A retry contributes to the all-answer rate and the assisted-or-retried share even when the player requests no hint.

In this example the second problem produces both a miss and a successful retry. The third produces a hint and a successful first answer. Filtering out the hint event prevents it from becoming a fifth submission. The response on the last row is a choice, so its numeric answer field is the option index.

With only two independent attempts, changing one answer moves accuracy by 50 percentage points. Increasing difficulty can lower accuracy while a player takes on harder work. For comparisons, report counts alongside rates and stratify by skill, level, question format and help use. These observational logs lack a comparison group and cannot demonstrate educational effectiveness.

Run `python -B tests/analytics_check.py` from the repository root to compare the example schema with the exporter and recalculate all five rates. The graphical [dashboard test](../tests/review.gd) submits the same sequence through the learning code and checks the parent report totals before capture.

## Reading accuracy in 0.2.0B.1B

Each decision starts with the first deliberate response at an interaction or on a kite. The second step of a linked clue starts a new decision. The independent rate divides unaided first correct answers by all unaided first answers. The assisted rate subtracts the independent numerator and denominator from their respective first-attempt totals. Eventual resolution divides all solved decisions by started decisions, including unfinished ones. No denominator means no percentage. Misses include every wrong response. Retries count responses beyond the first. Walking and returning items have no score.

The event CSV repeats lifetime totals for reference. Do not sum these columns across rows. The separate word, read-aloud and route request counts cover the retained window of up to 500 events. Earlier route requests cannot be reconstructed. A voluntary landmark request records navigation only. Guided travel after hints remains assisted. An automatic level change records the new band separately from the card's level. The optional playtest files contain no educational answers.

## Reading event additions in 1C

Attempts include first tries and retries. Distinct challenges are distinct (activity, card, step) tuples with an attempt in the retained 500 events. Starting the same card twice does not increase this count. Completion of a linked adventure still pays once. The retained log adds start, resume and exit markers for story selection and explicit departures. Earlier absent events cannot be reconstructed. Closing the clue to walk is part of play. Lifetime totals and recent counts are exported as snapshot values repeated per event. Do not sum those columns across CSV rows.

## Optional narration in 0.2.0B.1D

The optional local playtest counts math_narration, narration_repeat (same consecutive requested text), narrate_read, narrate_sentence, narrate_choices, narrate_word, guided, hint, reading_independent and reading_supported. Counts cover the active test. The reading event log and CSV keep the established read and word categories. They do not reconstruct detailed past playback. The master volume, speed and highlight settings are never educational evidence.
