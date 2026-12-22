# Sunbeam Harbor

**The Harbor Explorers · 0.2.0A.1** &nbsp; | &nbsp; Windows x64 &nbsp; · &nbsp; Godot 4.8 &nbsp; · &nbsp; Offline 3D adventure

The lighthouse has hiccupped two gears out of its tower. Pick an explorer, follow Pip’s clues and get the light working again. Along the way, children use math to balance baskets and choose a path across a glass bridge. They can also leave the trail, adopt a kitten or spend the afternoon delivering parcels.

[Meet the crew](#meet-the-crew) · [Explore the island](#explore-the-island) · [Run on Windows](#run-on-windows) · [Inside the game](#inside-the-game) · [Test results](docs/testing.md)

![Rudder salutes on the harbor path with Pip and the lighthouse behind him](media/explorers/harbor.jpg)

## Meet the crew

Choose **Explorers** from the title or pause screen. Turn the preview, listen to an introduction and try each explorer’s signature gesture. The first five characters are playable. **Pip Copperbolt** stays in the harbor as the mechanic and guide.

| Rudder Tidewell | Bloomie Meadowbell | Slyder Redfern |
| :---: | :---: | :---: |
| ![Rudder the otter salutes in his yellow captain’s hat](media/explorers/rudder.jpg) | ![Bloomie the rabbit peers through her magnifying glass](media/explorers/bloomie.jpg) | ![Slyder the fox studies a folded treasure map](media/explorers/slyder.jpg) |
| **Captain** · A steady hand at the helm, always looking for a sail on the horizon. | **Naturalist** · Curious enough to stop and see who lives in a daisy. | **Treasure hunter** · Give him a map and he’ll search for a secret trail. |
| **Figby Honeywick** | **Ripple Seabrook** | **Pip Copperbolt** |
| ![Figby the bear reads a red book with gold stars](media/explorers/figby.jpg) | ![Ripple the seal waves a flipper beneath turquoise goggles](media/explorers/ripple.jpg) | ![Pip the penguin raises a wrench beside his tool belt](media/explorers/pip.jpg) |
| **Storyteller** · Finds a good story in every outing. | **Marine explorer** · Happiest scooting down to the beach. | **Mechanic and guide** · Knows the lighthouse inside out and needs a hand with its latest hiccup. |

Each player can save a favorite color and outfit accent for each explorer. Switching characters keeps the same coins, home, pets and adventure progress.

## Explore the island

| The Lighthouse That Hiccupped | The glass bridge |
| --- | --- |
| ![Looking for the winding handle at the lighthouse door](media/explorers/lighthouse.jpg) | ![Three lanes offer different sums across the water](media/explorers/bridge.jpg) |
| Find the gears, help the ducks and fit the winding handle at the tower. | Find the expression equal to **5 + 10**, then walk to the matching lane and press **E**. |
| **Pip’s mail route** | **A picnic with Captain Quack** |
| ![Slyder carries a parcel marked with a flower](media/explorers/parcel.jpg) | ![Rudder joins Captain Quack at a picnic blanket](media/explorers/picnic.jpg) |
| Match the parcel’s symbol to a neighbor’s door and earn coins for delivery. | Follow the crumbs, gather the missing food and set out lunch. |
| **Pet Corner** | **A cottage of your own** |
| ![A kitten plays with a ball at Pet Corner](media/explorers/fetch.jpg) | ![Rudder and a kitten beside a rug in the furnished cottage](media/explorers/cottage.jpg) |
| Meet a puppy, kitten or bunny. Play fetch and take a companion out to find treasure. | Spend coins in the shop, place furniture and make room for your pet. |

All images on this page come from the 0.2.0A.1 game. The portraits use the in-engine character studio. The gameplay scenes use staged play with synthetic profiles.

## How the math adapts

The story and optional practice share **14 skills with five difficulty levels**. The game remembers an unfinished problem when a player leaves to explore. Hints, demonstrations and retries remain available without a timer. Free play stays open regardless of the daily goal.

Only unaided first submissions at the current level count toward a level change. With the default settings, a player can advance after at least nine correct answers in ten, covering six different successful problems. One difficult set cannot lower a level.

The parent dashboard separates first attempts, independent work and retries. In the [worked example](docs/analytics.md), the player gets three of four submissions right, but only one of two independent first answers right. The distinction lets a parent see where help mattered. These measures describe play and do not establish learning outcomes.

[Learning rules](docs/learning.md) · [Synthetic CSV](docs/examples/synthetic-learning.csv) · [Parent guide](Play/Parents%20and%20updates.txt)

## Run on Windows

This repository contains the source for a **pre-release**. The recovery tags identify source snapshots. A GitHub source ZIP requires the development tools below.

1. Use Windows x64 with OpenGL 3.3 support. Install Git, PowerShell 7 and Python 3.14. An installed English Windows voice enables narration.
2. Clone the repository and enter the checkout.

   ```powershell
   git clone https://github.com/Rene-Jacobs/Sunbeam-Harbor.git
   Set-Location Sunbeam-Harbor
   ```

3. Follow [Windows setup](docs/windows.md#external-tools) to put the standard Godot 4.8 stable editor, console executable, matching x64 release template and empty `_sc_` file in the sibling folder `Sunbeam-Harbor-Local/Toolchain/Godot-4.8`. Verify the listed hashes.
4. Run the isolated launcher from the checkout root in PowerShell 7.

   ```powershell
   ./tools/engine.ps1 --headless --import
   ./tools/engine.ps1
   ```

The launcher keeps development profiles outside ordinary game storage. If you already have an authorized portable Windows build, extract the whole package, keep the six files together and open `Play/SunbeamHarbor.exe`. The executable is unsigned. Set up the parent PIN before handing over the game.

### Controls, accessibility and privacy

- Walk with **WASD**, the arrow keys or the left stick. Use **E** to interact and **F1** for the illustrated controls. Keyboard, mouse and controller inputs work together.
- Adjust camera assistance, stick sensitivity, dead zones and button assignments. Use **Hear** to repeat spoken clues. The explorer preview and controller focus have distinct highlights.
- Two ordinary player slots have separate adventures and learning histories. The PIN protects parent administration and a separate Parent Testing profile. Both ordinary slots are accessible from the title screen.
- Play requires no account, external analytics service or internet connection. Saves, transfers and CSV reports are readable local files. Keep them private. A parent PIN cannot protect files from someone with access to the computer.

[How to play](Play/How%20to%20play.txt) · [Storage, backup and privacy](PRIVACY.md)

## Inside the game

| Engineering focus | Implementation |
| --- | --- |
| Procedural 3D characters | [GDScript poses](game/avatar.gd) drive eight expressions, eye movement, prop handling and individual strides. Ripple plants both flippers and pushes forward into a scoot. |
| Consistent movement | The [explorer controller](game/explorer.gd) keeps the same collision body when a player switches characters. The chooser renders five live previews in its own viewport. |
| Local persistence | Alternating snapshots, validated player transfers and backups support recovery. Saves from before character selection open with Rudder. |
| Audio | [Runtime synthesis](game/sounds.gd) generates the score and effects. Installed Windows voices handle speech. |
| Windows packaging | PowerShell stages approved inputs. Python checks embedded content, guide images, the license and the six-file portable archive. |

### Verification

The [A.1 verification runs](docs/testing.md) covered **27 regression suites**, 12 additional gameplay suites per selectable explorer and nine negative packaging tests. A 3,600-frame Ripple run averaged **60 FPS** at 1280 × 720 on a GTX 1650 Ti Max-Q under the game’s 60 FPS cap. The controller tests use simulated input. Physical controllers and Intel UHD 630 remain unverified.

Close the game before running the checks from the repository root.

```powershell
./tools/run-tests.ps1
python -B tests/analytics_check.py
```

[Architecture](docs/architecture.md) · [Testing methods](docs/testing.md) · [Windows packaging](docs/windows.md#build-a-windows-package) · [Contributing](CONTRIBUTING.md)

## Version history

| Milestone | Changes |
| --- | --- |
| [0.2.0A.1](https://github.com/Rene-Jacobs/Sunbeam-Harbor/tree/v0.2.0-alpha.2) | Refined faces, gestures, ground contact, carrying poses and chooser focus. Godot version `0.2.0-alpha.2`, Windows version `0.2.0.2`. |
| [0.2.0A](https://github.com/Rene-Jacobs/Sunbeam-Harbor/commit/d77efe86ff21b208dbc1e714bf87d9027e323ecc) | Introduced five playable explorers, personal palettes and character switching. |
| [0.1.0](https://github.com/Rene-Jacobs/Sunbeam-Harbor/tree/v0.1.0) | Established the lighthouse story, adaptive math, free play, profiles and parent reporting. |

The [roadmap](ROADMAP.md) prioritizes a second Windows test machine, hands-on controller checks, human review of readability and speech, and longer sessions to evaluate performance and storage. See the [change log](CHANGELOG.md) for development history.

## Credits and license

Human direction shaped the game, educational design, testing priorities and playtesting. OpenAI Codex assisted with implementation, automated tests and documentation. The game uses explicit learning rules and runs offline.

The [Sunbeam Harbor Free Use License](LICENSE) permits personal and household play, noncommercial education, source study, private noncommercial changes and professional evaluation. Commercial use, public redistribution and reuse of protected project material require prior written permission, subject to applicable law and GitHub’s terms.

Godot is distributed under the MIT license. Its components retain their own terms. See [third-party notices](THIRD_PARTY_NOTICES.md) and the [asset inventory](ASSETS.md).
