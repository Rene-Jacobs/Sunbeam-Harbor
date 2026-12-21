# Sunbeam Harbor verification

Use [Windows setup](windows.md). Run `./tools/run-tests.ps1` from the root. To narrow a development run, use `./tools/run-tests.ps1 -Only foundation,question_check`. A release needs all suites. The runner checks process exit, script errors and the expected completion summary. A timed exit alone cannot pass. It filters a known root certificate store message.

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
