# Sunbeam Harbor verification

Use [Windows setup](windows.md). Run `./tools/run-tests.ps1` from the root. To narrow a development run, use `./tools/run-tests.ps1 -Only foundation,question_check`. A release needs all suites. The runner checks process exit, script errors and the expected completion summary. A timed exit alone cannot pass. It filters a known root certificate store message.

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

Run `python -B tests/analytics_check.py` to reproduce all five rates from the labeled example. Package checks cover the seven original rejection cases plus a missing or altered project license. These checks and the graphical scripts are separate from the 25 headless suites.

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
