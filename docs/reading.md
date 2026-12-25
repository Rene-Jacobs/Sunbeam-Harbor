# Harbor Stories

Open **Stories** while walking, press **J** or open **Bag → Storybook**. A nearby open-book sign offers a short text without starting a quest. The boards cover the postbox, slide, market recipe and beach code. The original mail, picnic, beach, math and lighthouse routes are still available. No placement test or reading goal limits exploration.

## What the player does

| Story | First stop | Action and outcome |
| --- | --- | --- |
| Mixed-Up Mail | Postbox | Open a letter. Compare the door pictures and names. Hand it to Skipper, Nibbles or Bramble and watch the delivery. |
| The Missing Picnic | Blanket | Find the requested food among three choices. At levels 4 and 5 pack two things in order. Return to set the picnic for the guests. |
| The Secret Beach Message | Shell stand | Open a bottle. Search a sign for a second clue, then dig under a different sign for the chest. |
| The Harbor Story Mystery | Pip | Read Pip’s note, ask the right neighbor and use the witness clue to identify a bell, key or wrench. Bring the item back to see the lamp shine. |
| Word Kites | Storybook | Choose one of three shuffled words or letters. The short activity stays available without a trip across the island. |

Explore closes a clue for a free search. More → Landmarks offers an optional heading. The game checks the current step and proximity when a player acts. The four trips grant ten coins each. A kite grants one. Completion clears the active job, saves the reward and adds a unique keepsake in the same player snapshot. A fresh replay pays again. My discoveries includes both pages of the beach and mystery clues.

## Content inventory

The five bands organize play. They have no tested grade equivalence. Each adventure has 24 primary cards, distributed 3, 3, 7, 6 and 5 across the bands. Counts below use the primary skill of each card.

| Skill | Emerging | Beginning | Developing | Independent early | Confident early |
| --- | ---: | ---: | ---: | ---: | ---: |
| Letters | 8 | 0 | 0 | 0 | 0 |
| Letter pairs | 18 | 0 | 0 | 0 | 0 |
| First sounds | 10 | 0 | 0 | 0 | 0 |
| Short words | 0 | 13 | 0 | 0 | 0 |
| Sight words | 0 | 8 | 0 | 0 | 0 |
| Rhymes | 0 | 10 | 0 | 0 | 0 |
| Vocabulary | 0 | 0 | 36 | 10 | 10 |
| Word patterns | 0 | 0 | 8 | 0 | 0 |
| Directions | 0 | 11 | 8 | 5 | 0 |
| Details | 0 | 0 | 8 | 3 | 4 |
| Sequence | 0 | 0 | 0 | 5 | 5 |
| Inference | 0 | 0 | 7 | 7 | 7 |
| Meaning | 0 | 0 | 5 | 4 | 4 |
| Signs | 12 | 0 | 0 | 0 | 0 |
| **Total** | **48** | **42** | **72** | **34** | **30** |

There are 226 route cards. Word Kites supplies 130 foundational and vocabulary items, including 104 beyond the 26 alphabet cards. The 96 world cards include 24 starter directions or signs, 52 distinct sentence and direction challenges at levels 3 and 4, and 20 short level 5 passages. The first mail and mystery signs reuse the same three words for different tasks. The totals exclude repeat plays, reordered choices, four boards, hints and the 30 authored secondary beach and witness clues.

## Content and state boundaries

- [reading_cards.gd](../game/reading_cards.gd) holds levels, skills, text, answer keys and secondary clues. Each card uses a stable route and zero-based item number. Word Kites flattens the band arrays. Append with care. Inserting before a saved ID requires an explicit remap and migration tests. Avoid changing the meaning of a saved key.
- [reading.gd](../game/reading.gd) validates reading state and handles selection, assistance, outcomes, pages and exports. [story_trail.gd](../game/story_trail.gd) connects it to movement, camera, the journal and voice. [story_props.gd](../game/story_props.gd) builds landmarks and effects. [story_pages.gd](../game/story_pages.gd) and [story_art.gd](../game/story_art.gd) render the paper and pictures. [reading_report.gd](../game/reading_report.gd) draws the parent view.
- Each player can park one job per activity. Step 0 is a source, 1 a first decision, 2 a linked decision and 3 a return or payout. Kites start at 1. Closing a page leaves the route available. Wander pauses navigation. Opening the story again resumes it. Changing explorers keeps the job and its evidence. A saved job retains its original level.
- For a new job the selector filters by band, favors unseen pages, weighs misses and supported successes relative to attempts, and penalizes the 20 most recent IDs on that route, newest most heavily. Random variation breaks ties. Every route has at least three choices of card per band.

## Support and difficulty

Instructions explain an action without reading the target. Passage, sentence, choice and word playback mark a decision assisted. Help repeats the goal, adds a strategy, offers a choice, then guides only on explicit request. Travel guidance stays separate from reading requests. Two-item lists carry support to the second step. Beach and witness pages start fresh help counters. Speech uses [recorded clips and phoneme timings](voices.md).

Each profile starts at band 1. With automatic adjustment enabled, the game evaluates non-overlapping blocks of eight unaided first decisions at the current band, at most one per card played. Seven or eight correct, covering at least three different successful cards, raises the level by one. Three or fewer correct lowers it by one. Other results hold it steady. Levels stay between 1 and 5. A manual change or toggling automatic adjustment clears partial evidence. Retries, second steps and helped decisions stay out of the adjustment window. Math settings and math evidence remain separate.

## Parent controls and storage

Parents → Reading has Progress, History, Settings, Accuracy and Reading CSV. An adult can choose the band and separately toggle automatic adjustment, hints and clue audio. Parent Testing alone offers a 30-coin grant. See the [report dictionary](analytics.md) and [privacy notes](../PRIVACY.md).

The optional `reading` field carries its own version 1 in existing alternating saves and player transfers. An absent field initializes a fresh reading state in memory. Invalid present data rejects that revision or import. Skill totals, completed activities, page IDs, active clues and the most recent 500 events travel together. Older builds may reject newer transfers. Keep a backup before upgrading.

Reset reading backs up the active slot, clears reading records, pages and jobs, and keeps its band, assistance settings, coins, math and other adventure data. Math and adventure resets preserve reading. Resetting the entire profile clears progress in all three areas. Backup files, transfers and earlier CSVs can outlive a reset.

Before expanding the catalog, verify each route ID against the world, check the distracting answers aloud, exercise the real proximity action and review every layout. Run [the tests](testing.md) against old and current saves. Human feedback is still needed on difficulty, pacing, voice quality and enjoyment.

## Journal controls in 1D

Tap any printed word, use the bracket keys or press a controller bumper. Sentence follows the selected word. More opens instructions, sentence controls, stories and optional landmark guidance. The default clue leaves the choice of destination to the explorer. An optional outing near a reading objective remains playable. A close encounter with the active story takes precedence. A kite remains under the pointer while hovered and controller targets stay still.
