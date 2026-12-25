# Sunbeam Harbor verification

Use [Windows setup](windows.md). Run `./tools/run-tests.ps1` from the root. To narrow a development run, use `./tools/run-tests.ps1 -Only foundation,question_check`. A release needs all suites. The runner checks process exit, script errors and the expected completion summary. A timed exit alone cannot pass. It filters a known root certificate store message.

## 0.2.0B reading review

The 30-suite run includes `reading_check`, `reading_routes` and `reading_controls`. They check the [content and progression rules](reading.md), damaged records, wrong and helped decisions, actual interaction actions, interruption and resumption, duplicate completion, CSV, navigation and text layout. The route suite stages positions. The separate walk below uses continuous steering, staging job IDs and steps for access to every target.

```powershell
. ./tools/paths.ps1
$env:SUNBEAM_SHOTS = Join-Path $base 'Screenshots/Stories'
[void][IO.Directory]::CreateDirectory($env:SUNBEAM_SHOTS)
./tools/engine.ps1 --headless --fixed-fps 60 --quit-after 18000 --script ../tests/reading_walk.gd
foreach ($size in '960x540','1152x648','1280x720','1600x900') {
    ./tools/engine.ps1 --resolution $size --fixed-fps 60 --quit-after 4200 --script ../tests/reading_controls.gd
}
./tools/engine.ps1 --resolution 1280x720 --fixed-fps 60 --quit-after 5200 --script ../tests/reading_profiles.gd
./tools/engine.ps1 --resolution 1280x720 --fixed-fps 30 --quit-after 4100 --script ../tests/story_review.gd
./tools/engine.ps1 --resolution 1280x720 --quit-after 3600 --script ../tests/reading_benchmark.gd
```

Keep the input test window focused. Check the completion line of each script. The last command needs an installed English voice, an idle GPU and no fixed frame rate. It warms each scene for 40 frames and samples 210. The 30 local snapshot saves and read-only loads exclude engine startup. Use the same test driver with a separate copy of A.1 for the shared scenes. For the sustained movement run use the extended Ripple command in the A.1 section.

`story_review.gd` stages the approach to each stop and selects authored variants. The optional `movie` argument uses Godot Movie Maker at 30 FPS with live audio from the same channel as gameplay. Use at least 12,600 frames. No external voice files are used.

### Observed results

The clean Windows candidate passed 30 suites, all 60 additional explorer runs, five analytics rates and nine package rejection tests. Seven isolated Windows launches and the standalone review launcher passed. The three headless reading suites reported 2,691 content and record checks, 353 route checks and 8,217 controls checks. The graphical controls run passed 8,224 checks at each of four sizes. The separate Parent Testing flow passed 67 checks, including adding resources, cancel-safe backed-up reading resets, restore, export, import and ordinary-slot isolation. The continuous walk reached 20 prompts over 39 waypoints in 4,701 physics steps.

The A.1 donor test loaded a synthetic profile and its portable transfer into B. All 47 previous fields and the math history matched. Both presentation sizes, three chooser sizes, dashboard, scene and controller captures passed. A focus loss during an earlier concurrent window capture required a sequential repeat. Camera assist briefly lagged a fast reversal in the first full run. It now uses the stick heading, and the unchanged recovery test passed on the clean rerun.

| 1280 × 720 on GTX 1650 Ti Max-Q | A.1 mean FPS | B mean FPS | A.1 p95 ms | B p95 ms |
| --- | ---: | ---: | ---: | ---: |
| Square | 59.98 | 59.99 | 17.21 | 17.54 |
| Walking | 60.02 | 59.99 | 17.35 | 17.57 |
| Bag | 60.00 | 60.00 | 16.96 | 17.00 |
| Harbor rotation | 59.99 | 59.94 | 17.59 | 18.78 |
| Sustained Ripple | 60.00 | 60.00 | 17.13 | 17.30 |
| Storybook | — | 60.00 | — | 16.81 |
| Pip and player | — | 60.00 | — | 16.91 |
| Native speech | — | 58.24 | — | 17.11 |
| Witness | — | 59.99 | — | 17.06 |
| Clue | — | 60.00 | — | 17.03 |
| Tool search | — | 60.01 | — | 17.36 |
| Reward | — | 60.00 | — | 16.98 |
| Collection | — | 60.00 | — | 16.90 |

Fresh A.1 save/load medians were 0.508/1.490 ms, B medians were 0.410/1.446 ms, and B after one story measured 0.596/1.523 ms. The first narration request is included in its frame sample. There were 13 speech boundary updates and speech stopped on exit. Spot listening caught Windows expanding a period after “sun” to “Sunday”. Commas fixed this in the spoken choices. Other voices can behave differently. These measurements describe a capped run on one computer. Intel UHD 630, a physical controller, human accessibility and learning effectiveness remain unverified.

## 0.2.0A.1 refinement review

The full run now includes `motion_check`. It exercises all eight expressions on the six live rigs, blink recovery, idle interruptions, planted feet and flippers, jumps, stops, kit contacts and switching during a delivery. The checks use procedural targets and sampled poses. Inspect the captured movement as well, since a valid pose can still look awkward.

Use the studio and explorer commands below for captures and playthroughs. Run the chooser checks and benchmarks through the isolated launcher.

```powershell
. ./tools/paths.ps1
$env:SUNBEAM_SHOTS = Join-Path $base 'Screenshots/Focus'
[void][IO.Directory]::CreateDirectory($env:SUNBEAM_SHOTS)
foreach ($size in '960x540','1152x648','1280x720') {
    ./tools/engine.ps1 --resolution $size --fixed-fps 60 --quit-after 1100 --script ../tests/lineup_sizes.gd
}
foreach ($id in 'rudder','bloomie','slyder','figby','ripple') {
    $extra = @()
    if ($id -eq 'ripple') { $extra += 'sustain' }
    ./tools/engine.ps1 --resolution 1280x720 --quit-after 4800 --script ../tests/benchmark.gd '--' "$base/Testing" $id extended @extra
}
```

Run the same benchmark driver against both revisions. Use separate disposable roots. The extended run adds the chooser and a 3,600-frame steering and jumping route for Ripple. The rig geometry count sums indexed triangles including hidden parts on the active explorer and Pip during play or the five chooser previews. The rendered primitive and draw counts describe the whole final frame. Memory figures use Godot’s static and video monitors. Pose cost is the median of five batches of 240 updates to those rigs after each timed window. It excludes rendering.

### Candidate measurements

On the GTX 1650 Ti Max-Q laptop, all 27 suites passed, as did all five sets of 12 additional gameplay tests. Both presentation passes, the dashboard export, graphical scenes, controls, five analytics rates, nine negative controls, Windows launch and speech checks and the separate isolated launcher smoke test passed. The chooser passed 269 checks at each of the three sizes above.

The following figures are medians across the five explorer runs, including the median of the individual p95 values. The same benchmark driver ran on the 0.2.0A checkpoint and 0.2.0A.1 runtime. The five previews use about 12% fewer triangles. Their more complex pose updates take longer.

| Scene | Build | FPS | p95 ms | Calls | Rig triangles | Pose µs |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| Harbor | 0.2.0A | 59.98 | 19.21 | 293 | 61,920 | 53.91 |
| Harbor | 0.2.0A.1 | 59.93 | 18.52 | 297 | 52,900 | 72.28 |
| Cottage | 0.2.0A | 60.00 | 17.09 | 254 | 61,920 | 45.61 |
| Cottage | 0.2.0A.1 | 60.00 | 17.35 | 251 | 52,900 | 63.53 |
| Chooser | 0.2.0A | 60.01 | 17.14 | 508 | 175,308 | 115.85 |
| Chooser | 0.2.0A.1 | 60.01 | 17.42 | 516 | 154,392 | 166.98 |

On the 3,600-frame route, 0.2.0A averaged 60.00 FPS with a p95 frame time of 17.39 ms. 0.2.0A.1 averaged 60.00 FPS with a p95 frame time of 17.47 ms. The short route and the cap limit conclusions about performance headroom or sustained thermal load. Intel UHD 630 and physical controllers were unavailable for verification.

## 0.2.0A explorer review

The full run adds `explorers` to the 25 baseline suites. It exercises live keyboard, mouse and simulated pad input, draft cancellation, palette recall, camera and capsule bounds, repeated travel, stowing, jumps, the slide and both ordinary player slots. Portable tests include a missing explorer field and malformed revisions. The profile lifecycle suite follows customized Ripple through an interrupted adventure, copy, reset, backup and transfer.

Use these extra passes with the same isolated setup. The runner requires an explicit explorer selection in each game driver. Each pass covers twelve gameplay and input suites. The studio produces orthographic views, signature gestures and eight expressions. The gameplay driver stages locations between cuts. Its MP4 conversion, concept sheets and local report stay outside the checkout.

```powershell
. ./tools/paths.ps1
foreach ($id in 'rudder','bloomie','slyder','figby','ripple') {
    ./tools/run-tests.ps1 -Explorer $id
}
$env:SUNBEAM_SHOTS = Join-Path $base 'Screenshots/Explorers'
[void][IO.Directory]::CreateDirectory($env:SUNBEAM_SHOTS)
./tools/engine.ps1 --resolution 720x800 --fixed-fps 60 --quit-after 1200 --script ../tests/studio.gd
./tools/engine.ps1 --resolution 1280x720 --fixed-fps 30 --quit-after 5600 --script ../tests/explorer_review.gd
./tools/engine.ps1 --resolution 1280x720 --fixed-fps 30 --quit-after 5600 --script ../tests/explorer_review.gd --write-movie "$env:SUNBEAM_SHOTS/review.avi" '--' movie
```

For each timed comparison append the explorer ID after the benchmark’s disposable path. Omit the ID to measure the default. Run one process at a time without fixed FPS. The scripted runs do not establish sustained performance or physical device coverage.

### Local candidate results

A clean Windows x64 checkout passed all 26 suites and all 12 additional gameplay suites for each of the five explorers. The full run covered 1,968 explorer checks, 19,880 generated problems, 237 learning checks, 78 progress checks, 358 portable checks, 88 recovery checks and 1,170 profile gameplay checks. The independent analytics calculation reproduced all five rates.

Windowed and fullscreen presentation each passed 55 checks at 1280 × 720. Scenes, the synthetic dashboard export and 264 graphical controls checks passed. The unsigned ZIP passed content and Windows metadata verification. The nine negative controls rejected all nine altered samples. Two launches apiece with clean, unassigned and existing synthetic data passed, along with a redirected normal launch and a separate `Playtest.cmd --smoke` run. Windows speech, keyboard, mouse and simulated pad checks passed.

The following measurements compare 0.1.0 and 0.2.0A on the same GeForce GTX 1650 Ti Max-Q laptop. Both runs used Godot 4.8 stable, GL Compatibility, Sunny, 2× MSAA, 1280 × 720 and the 60 FPS cap. See the sampling method below.

| Model | Harbor FPS | Harbor p95 ms | Harbor calls | Cottage FPS | Cottage p95 ms | Cottage calls |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| 0.1.0 otter | 59.99 | 18.51 | 263 | 60.00 | 17.27 | 216 |
| Rudder | 59.98 | 18.99 | 293 | 59.99 | 17.50 | 251 |
| Bloomie | 59.99 | 19.21 | 293 | 60.01 | 19.16 | 251 |
| Slyder | 59.98 | 17.73 | 293 | 60.00 | 17.27 | 251 |
| Figby | 59.97 | 19.01 | 289 | 60.01 | 17.32 | 245 |
| Ripple | 59.96 | 18.57 | 275 | 60.02 | 17.61 | 224 |

Average frame rates stayed close to the cap. Draw calls rose by 12–30 in the harbor and 8–35 in the cottage. The largest observed p95 increase was 1.89 ms for Bloomie in the cottage. One short pass per model cannot establish how much timing variation comes from geometry or system load. Intel UHD 630 remains unmeasured for this candidate.

## 0.1.0 local results

All 25 headless suites passed, including 19,880 generated problems, 237 learning checks and 78 persistence checks. The Windows package passed fresh, unassigned and existing synthetic profile launches, plus a normal launch in redirected application storage. These results describe one Windows 11 x64 environment with Intel UHD Graphics 630, Godot 4.8 stable, GL Compatibility, PowerShell 7 and Python 3.14.

| Area | Suites |
| --- | --- |
| Foundation and learning | foundation, question_check, learning_check, props/save_check |
| Parent access and profiles | parent_check, parent_integration, dashboard, portable, save_recovery, profile_lifecycle |
| World and progression | first_trip, free_play, bridge, story_check, decorating, pets_check, outings, outing_routes |
| Input | pad_story, pad_math, pad_play, controls, input_recovery, pad_parents, keyboard |

Fixtures create invented profiles, temporary PINs, malformed files, answer histories and transfers under Testing. Use a new `SUNBEAM_LOCAL` for an independent run. Preserve failing logs locally. No player data is required. The package checks validate the embedded file list, inspect decompressed script content, compare guide images and reject substituted inputs. See [export commands](windows.md).

## Supplemental checks

Run `python -B tests/analytics_check.py` to reproduce all five rates from the labeled example. Package checks cover the seven original rejection cases plus a missing or altered project license. These checks and the graphical scripts are separate from the main headless run.

The presentation script checks title text, menu bounds, controller focus, start navigation and generated PCM audio samples. Inspect the reported viewport dimensions because Windows can constrain windowed sizes. The dashboard script recreates the example's event pattern in a separate profile, checks the counters and exports a disposable report.

## Graphical checks

```powershell
. ./tools/paths.ps1
$env:SUNBEAM_SHOTS = Join-Path $base 'Screenshots/Session'
./tools/engine.ps1 --resolution 1280x720 --fixed-fps 60 --quit-after 1800 --script ../tests/presentation.gd
./tools/engine.ps1 --fullscreen --fixed-fps 60 --quit-after 1800 --script ../tests/presentation.gd
./tools/engine.ps1 --fixed-fps 60 --quit-after 6500 --script ../tests/scenes.gd
./tools/engine.ps1 --fixed-fps 60 --quit-after 6500 --script ../tests/review.gd
./tools/engine.ps1 --fixed-fps 60 --quit-after 6500 --script ../tests/controls.gd
./tools/engine.ps1 --quit-after 720 --script ../tests/benchmark.gd '--' "$base/Testing"
```

Check that the capture scripts finish, review the actual viewport images and locate the controller layouts in `Testing/Engine/SunbeamHarborGame/fixtures/input`. The benchmark warms each scene for 48 frames and samples 210 rotating-camera frames at 1280 × 720. It reports mean FPS, frame time at sorted index 199 and the final draw call count. Run without fixed FPS or competing loads.

Menus, button events and gamepad connections are exercised by scripts. This does not establish physical controller support on every driver, audio quality, accessibility, educational outcomes or sustained performance. Test on real hardware with human input before release.

## 0.2.0B.1B additions

The suite now includes a continuous four-adventure walk and a seeded speech inventory test. Run the additional real-time playback test with `./tools/engine.ps1 --headless --script ../tests/audio_controls.gd` without fixed FPS. Run `tools/audit_speech.py` in the isolated development speech environment. The two prior-profile fixtures are generated by running `tests/prior_profiles.gd` with the user argument `write` against each previous revision and `read` against this one. Always use empty, disposable SUNBEAM_SHOTS directories. Older results below or above describe their named checkpoints only.

## 0.2.0B.1C checks

The default suite includes dialogue_check.gd. Also run audio_controls.gd at normal playback speed and reading_soak.gd headless with --fixed-fps 60 --quit-after 124000. Run reading_benchmark.gd at 1280×720 with --quit-after 7000 and no fixed frame rate. For the review film allow 18000 frames at 30 FPS. The mail portion follows a continuous walking route. Other scenes use staged approaches and card examples. The earlier version-specific recording limits do not apply to this longer film.

## Optional narration in 0.2.0B.1D

Run the complete suite, the additional 1C checks above, the four synthetic prior-profile round trips and the offline bank audit in [voice production](voices.md). The film driver now includes silent conversation, explicit playback, supported and independent reading, mathematics and disabled audio. Validate the single identity, on-demand controls, absence of automatic speech in the packaged smoke test, and a clean Windows archive. Capture with --fixed-fps 30 --write-movie and the movie user argument.

## 0.2.0B.1D.1

Run all 34 suites including gait_check. It advances the production rig at 30, 60 and 120 updates per second and drives the playable controllers into a wall. These are simulated time steps. Inspect actual turns, contacts, load transitions and the six silhouettes visually too. Run the extra explorer matrix with -Explorer for rudder, bloomie, slyder, figby and ripple.

Use the 1D supplemental commands above, including the real-time audio test, plus the [offline bank audit](voices.md) with the pinned model available. Verify the current save reader against synthetic direct and portable documents made on the same calendar day at each donor revision. A new day resets the daily counter on load.

For a paired comparison use the same reading_benchmark.gd on each checkout with --quit-after 7800. It adds rapid turns, carrying, median frame times, 1% lows (reciprocal of the average of the slowest three of 210 intervals), and per-rig pose microseconds (median of 11 batches of 120 calls). Run alone with normal timing. Inspect the completion line and actual viewport.

## 0.2.0B final checks

Run the default 34 suites and the previous supplemental checks. For the continuous wall-clock test use the following in a new isolated environment with no fixed time step.

```powershell
./tools/engine.ps1 --resolution 1280x720 --quit-after 140000 --script ../tests/realtime.gd
```

Check ten loops, the elapsed clock, successful final reload, stall counts and the real-time completion summary. This stays in one engine process and stages scene reloads and landmark approaches. It pre-funds adoption for the synthetic player. It exercises movement, five explorers, letters, Word Kites, math, pets, inventory, parents, reports and saves. Use the separate benchmark on a quiet GPU for paired comparisons. Slowest-frame samples in the continuous run also include scene rebuilds.

The packaged smoke driver records title, process and speech timings only in the isolated check-launch path. For release testing use disposable player data, new processes and actual shortcut targets. Verify the game, portable ZIP and installed binary by hash. Test install, reinstall, earlier-version upgrade, file lock rollback and uninstall without using household profiles.
