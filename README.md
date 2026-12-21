# Sunbeam Harbor

**Explore. Discover. Grow.** · Windows x64 · 0.2.0A.1 · The Harbor Explorers · Local review

Sunbeam Harbor is a 3D educational adventure game developed in Godot that combines open-world exploration with adaptive mathematics activities, learning analytics and automated software testing.

The project explores how educational software can adjust difficulty based on independent performance, distinguish assisted answers from unaided responses and provide meaningful progress reporting while keeping player data local.

Choose Rudder the otter, Bloomie the bunny, Slyder the fox, Figby the bear or Ripple the seal. Help Pip restore the lighthouse, complete adventures, care for pets and decorate your cottage. Open **Explorers** on the title or pause screen to change your look. **Switch player** on the title screen opens the other adventure.

In 0.2.0A.1 the chooser highlights the active preview separately from controller focus. Watch the new flipper stroke, inspect each explorer’s gestures and turn the preview to see the refined models.

The gameplay images below document the published 0.1.0 baseline. This development branch keeps private review captures outside Git.

![Carrying a parcel through the harbor during Pip’s mail route](media/gameplay/mail.png)

## Gameplay

In **The Lighthouse That Hiccupped**, players search for gears, balance baskets and cross a glass bridge by finding equivalent expressions. They can leave a problem, explore the harbor and return later.

| Choose a path across the bridge | Play fetch at Pet Corner |
| --- | --- |
| ![Three lanes with different sums](media/gameplay/bridge.png) | ![A kitten playing with a ball](media/gameplay/pets.png) |

- **Free play** includes mail delivery, picnics, beach outings, pets and [cottage decorating](media/gameplay/cottage.png). No math score gates access.
- **Practice** covers 14 skills with spoken clues, visual tools and optional hints.
- **Profiles** keep two players’ progress separate and provide a Parent Testing space.

## Adaptive learning

Each skill has five levels. The rules evaluate the last ten eligible, unaided first submissions. At the default settings, advancing requires at least nine correct answers across six or more distinct problems. A retry can finish a task while preserving the original result. [See how skills, thresholds and hints work.](docs/learning.md)

## Educational analytics

In the [five-event synthetic example](docs/analytics.md), three of four submissions are correct **(75%)**. Looking only at first submissions gives **2/3 (67%)**. Excluding a first answer made with help gives **1/2 (50%)**. The dashboard presents these rates separately so a reviewer can see which answers involved support.

![Parent overview with the five-event synthetic scenario](media/gameplay/dashboard.png)

These measures describe in-game activity. The sample is too small to establish a trend or educational effectiveness.

## Architecture and technology

A single 3D scene coordinates the world, challenges and profiles. Scripts generate the characters, environment and sound. Progress uses alternating snapshots. A separate event log feeds the dashboard and CSV export.

| Technology | Role |
| --- | --- |
| Godot 4.8 stable · GDScript | 3D gameplay, GL Compatibility rendering and learning rules |
| JSON · JSON Lines · CSV | Profile snapshots, event history and reports |
| PowerShell 7 · Python 3.14 | Isolated tests, Windows packaging and content validation |

## Testing and quality assurance

The 0.2.0A.1 verification workflow includes **27 regression suites**, a separate 12-suite run per explorer and nine negative package checks. Input tests simulate controllers. Physical devices and human usability still need review. [Testing methods and limitations](docs/testing.md)

## Privacy

Play works offline without accounts, advertising or application telemetry. The parent PIN controls the dashboard, testing profile and administration. Both ordinary player slots are accessible from the title screen. Local saves, reports and transfers are readable files. [Privacy and retention](PRIVACY.md)

## Run from source

Set up the external [Windows prerequisites](docs/windows.md), then run these commands from the checkout root in PowerShell 7.

```powershell
./tools/engine.ps1 --headless --import
./tools/engine.ps1
```

After closing the game, run `./tools/run-tests.ps1`. For an authorized Windows package, extract the ZIP and open `Play/SunbeamHarbor.exe`. Set up Parents before play. This unsigned pre-release has no public download.

## Documentation and roadmap

[Architecture](docs/architecture.md) · [Player guide](Play/How%20to%20play.txt) · [Parent guide](Play/Parents%20and%20updates.txt) · [Synthetic CSV](docs/examples/synthetic-learning.csv) · [Change log](CHANGELOG.md) · [Contributing](CONTRIBUTING.md)

The [roadmap](ROADMAP.md) prioritizes validation on another Windows PC, physical controller checks and human review of the interface and reports.

## Development methodology

Sunbeam Harbor was developed using an AI-assisted software development workflow. Human project direction covered requirements, educational design, performance metrics, implementation priorities, evaluation, playtesting and quality assurance. OpenAI Codex assisted with programming, automated testing and technical documentation. The game adapts through explicit rules and uses no trained model.

## License

You can play Sunbeam Harbor on your own or with your household, use it for noncommercial education, study and compile the source, make private noncommercial changes, and evaluate it for hiring or professional review, all free of charge.

Commercial use, public redistribution and reuse of protected code or assets in other products require prior written permission, subject to applicable law, GitHub’s platform terms and third-party licenses. See the [Free Use License](LICENSE) and [third-party notices](THIRD_PARTY_NOTICES.md).
