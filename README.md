# SUNBEAM HARBOR

**Explore. Discover. Grow.**

**0.2.0B · Harbor Stories and Reading Adventures**

Windows x64 · 0.2.0-alpha.8 · Prerelease in active development

Pip’s lighthouse has the hiccups. Walk the harbor, follow a trail of clues and help the puffin mechanic get the light working again. A letter gives you a reason to read. A broken bridge gives you a reason to work with numbers. When you want a break, visit the pets or make the cottage your own.

**[Download Windows Setup](https://github.com/Rene-Jacobs/Sunbeam-Harbor/releases/download/v0.2.0-alpha.8/Sunbeam-Harbor-v0.2.0-alpha.8-Setup.exe)** · **[Portable ZIP](https://github.com/Rene-Jacobs/Sunbeam-Harbor/releases/download/v0.2.0-alpha.8/Sunbeam-Harbor-v0.2.0-alpha.8-Windows.zip)** · [Current prerelease and checksums](https://github.com/Rene-Jacobs/Sunbeam-Harbor/releases/tag/v0.2.0-alpha.8) · [Installation guide](docs/install.md)

Players need a Windows x64 PC with OpenGL 3.3 support. The game runs offline without Godot Editor, development software or an account. The installer and game are **unsigned**. Keep Windows security protections enabled.

![Rudder and Pip at the harbor, with the striped lighthouse across the water](docs/images/title.webp)

## Meet the harbor explorers

![The five playable explorers lined up beside the harbor with the outfit controls visible](docs/images/choose.webp)

| Who | What to look for |
| --- | --- |
| **Rudder Tidewell** · otter captain | A confident stride, a captain’s hat and a steady tail. |
| **Bloomie Meadowbell** · rabbit naturalist | A light step and ears that follow the turn. Look for flowers along the trail. |
| **Slyder Redfern** · fox treasure hunter | Quick changes of direction and a nose for hidden treasure. |
| **Figby Honeywick** · bear storyteller | Deliberate steps and a friendly, thoughtful pause. |
| **Ripple Seabrook** · seal marine explorer | A front-flipper push, a short lift and a smooth settling motion. |
| **Pip Copperbolt** · puffin mechanic | The resident guide has a toolbox, a mystery and a lighthouse to fix. |

Choose any of the five explorers and customize their colors. Change explorers from the title or pause screen without restarting your player’s adventure. Pip stays in the harbor to guide you.

| Find your way to the lighthouse | Talk with Pip |
| --- | --- |
| ![Rudder following footprints through the harbor toward the lighthouse](docs/images/explore.webp) | ![Pip describing the missing gears in a written conversation](docs/images/pip-talk.webp) |

## Read a clue and act on it

A clue stays available in the journal while you explore. Need a little help? Ask for a hint, hear a word or request directions. A child can also leave a story, explore freely and come back later.

| Mixed-Up Mail | The Missing Picnic |
| --- | --- |
| ![A sun symbol on an open letter by the red postbox](docs/images/level-1.webp) | ![Bloomie delivering lemonade to the picnic blanket](docs/images/after-lemonade.webp) |
| Match a letter to a neighbor’s door. | Find the requested food and pack the longer lists in order. |
| **The Secret Beach Message** | **The Harbor Story Mystery** |
| ![A highlighted beach clue asks the reader to find five points](docs/images/voice-4.webp) | ![A selected word in Pip’s account of which doors he visited](docs/images/direct-word.webp) |
| Use one landmark to discover where to dig. | Ask a witness and work out which tool Pip needs. |

| Word Kites | Harbor Storybook |
| --- | --- |
| ![Ripple choosing a kite that rhymes with boat](docs/images/still-kites.webp) | ![A saved mystery page in the player’s storybook](docs/images/album.webp) |
| Explore letters, sounds, rhymes, vocabulary and word patterns. | Revisit discoveries one page at a time. |

### What counts as progress?

The [reading activities](docs/reading.md) have **226 primary cards across five difficulty bands**. The 96 adventure cards and 130 Word Kites items cover 14 skill categories. Short signs, linked clues, vocabulary and longer passages ask the reader to find details, follow sequences and draw inferences.

Math and reading adjust separately. Math practice balances eligible skills and can give extra attention to selected areas. Reading uses independent first decisions in the current band. The reports separate listening support, hints, retries, navigation and eventual resolution. The measures describe in-game decisions. They do not diagnose reading ability or establish learning outcomes.

| Read a sign along the way | Try an untimed math activity |
| --- | --- |
| ![The harbor post sign explains where the letters go](docs/images/sign.webp) | ![Addition practice with an on-screen keypad and optional Read to me button](docs/images/math-audio.webp) |

Practice addition, subtraction, missing numbers, place value, sequences, time, money, measurement and shapes. A problem stays available when you leave and return to that activity.

### Play at your own pace

Use a keyboard and mouse or a compatible controller. Camera assistance, visible focus, contextual hints, individual word help and sentence replay are available. Optional **prerecorded AI-generated narration** uses one US English voice, Kristin. Request the normal or slower passage, follow the highlighted words, pause, resume or stop. Written conversations, listening poses and gestures work with narration off.

| Visit Pet Corner | Check your bag |
| --- | --- |
| ![Bloomie approaching the animals at Pet Corner](docs/images/pet-corner.webp) | ![Bag showing coins, collectibles, map and Storybook](docs/images/bag.webp) |

## For families and educators

Two player slots keep adventures separate. Parent Testing has its own progress. The parent area offers PIN setup and recovery, difficulty and audio controls, history, CSV reports, backups, resets and portable transfers. Use the [report definitions](docs/analytics.md) when comparing independent answers with helped attempts.

| Example reading report | Explore as Ripple |
| --- | --- |
| ![Parent reading accuracy with independent and listening-supported results from synthetic play](docs/images/accuracy.webp) | ![Ripple using front flippers to cross the harbor square](docs/images/ripple.webp) |

All images are actual game captures from scripted play with invented records. Select an image to inspect the original 1280 × 720 frame.

**Local by design.** Profiles and learning history stay under `%APPDATA%\SunbeamHarborGame`. The PIN protects the menu. It does not encrypt local files. Keep transfers, backup keys and exported reports private. There is no in-game advertising, account, microphone, cloud sync or required online service. See [Privacy](PRIVACY.md).

## Install or update

- **Setup** · Run the installer for your Windows account. Choose the desktop shortcut if you want it, then open Sunbeam Harbor from Start.
- **Portable** · Extract the entire ZIP to a new folder. Open `Play/SunbeamHarbor.exe` and keep the guides and licenses beside it.
- **Update** · Export a backup, close the game and run the newer installer. For portable updates use a new folder. Both editions use the same local profiles. Uninstalling preserves them. Keep your pre-update backup for rollback.

See [installing, updating and removing the game](docs/install.md) and [all releases](https://github.com/Rene-Jacobs/Sunbeam-Harbor/releases).

## Inside the game

| System | Implementation |
| --- | --- |
| World and motion | Godot 4.8 stable, GDScript and GL Compatibility. Project scripts build the world, props and rigs. Measured travel drives foot placement, knee recovery, weight transfer and Ripple’s separate flipper stroke. Upper-body grip targets let explorers carry objects while moving. |
| Learning | Modular story, reading and math activities share the player session. Per-skill history, evidence windows and a weighted practice queue drive [adaptive practice](docs/learning.md). |
| Speech | 2,834 indexed recordings include native normal and slower passages, individual words and reusable math phrases. Timings follow the playback clock. No speech model or synthesis runtime ships. |
| Persistence | Versioned local snapshots, event history, rotating backups and migration checks protect existing profiles. Synthetic fixtures exercise damaged saves and transfers. |
| Verification | The 34-suite baseline includes gait checks at simulated 30, 60 and 120 Hz. Separate checks cover playback, rendered layouts, the Windows package and installer lifecycle. The 1280 × 720 target is 60 FPS. The review laptop used a GTX 1650 Ti Max-Q. Hardware coverage is limited to the tested machine. |

The [architecture guide](docs/architecture.md) maps the systems. [Testing](docs/testing.md) explains the checks and the limits of scripted input.

### Run and build from source

Follow [Windows development setup](docs/windows.md) for the isolated Godot 4.8 x64 toolchain, matching export template, PowerShell 7 and Python 3.14. The production speech bank is included.

```powershell
./tools/engine.ps1 --headless --import
./tools/engine.ps1
./tools/run-tests.ps1
python -B tests/analytics_check.py
./tools/build.ps1
./tools/installer.ps1
```

Close the game before testing. The final command requires the separate NSIS 3.13 compiler. Use the [release checks](docs/windows.md) before distribution.

## Milestones

| Version | Milestone |
| --- | --- |
| 0.1.0 | The Lighthouse That Hiccupped, adaptive math, free play and family profiles |
| 0.2.0A | Five playable harbor explorers and customization |
| 0.2.0A.1 | Character proportions, gestures, animation and illustrated controls |
| **0.2.0B** | **Harbor Stories and Reading Adventures**, optional narration, reading reports, grounded movement and Windows Setup |

Further work is described in the [roadmap](ROADMAP.md). This prerelease is still in development.

## License and credits

The [Sunbeam Harbor Free Use License](LICENSE) describes personal play, noncommercial education, private modifications, study and professional evaluation. Read its restrictions before commercial use or redistribution. Third-party licenses remain in force.

Built with [Godot](https://godotengine.org/license/). Narration was rendered offline with Piper and Bryce Beattie’s Kristin Medium, trained on LibriVox recordings. See [voice attribution](docs/voices.md), [third-party notices](THIRD_PARTY_NOTICES.md) and [asset provenance](ASSETS.md). The project uses AI-assisted development.
