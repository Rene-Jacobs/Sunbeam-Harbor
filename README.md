# Sunbeam Harbor

**An offline reading and math adventure for Windows x64**

0.2.0B.1D.1 · Prerelease · Godot 4.8 stable

Pip’s lighthouse has the hiccups. Pick a friend, head down to the water and help the puffin mechanic get the light working again. Between errands you can care for a pet, furnish your cottage or go looking for a message on the beach.

![The five explorers in the harbor](docs/images/choose.png)

Rudder Tidewell is an otter with a captain’s hat. Bloomie Meadowbell is a rabbit with an eye for nature. Slyder Redfern is a fox who likes a good story. Figby Honeywick is a bear who hunts for treasure. Ripple Seabrook is a seal who scoots along on flippers. Change explorers without starting your story over. Pip stays in the harbor as your guide.

## Read a clue, then use it

| Adventure | What to try |
| --- | --- |
| Mixed-Up Mail | Match the letter to a neighbor’s door. |
| The Missing Picnic | Read the list, find the food and set the blanket. |
| The Secret Beach Message | Follow two signs to a buried chest. |
| The Harbor Story Mystery | Ask a witness which tool Pip needs. |
| Word Kites | Match letters, sounds and meanings to launch a kite. |

![A beach clue with optional help](docs/images/voice-4.png)

Revisit discoveries in the Harbor Storybook. Read at your own pace or ask the optional American English narrator for a passage, sentence or word. Pause, replay or use the slower reading speed. Word highlighting can be turned off. Neighbors communicate with written lines and gestures. There is no automatic character speech.

## Explore the numbers

Practice addition, subtraction, missing numbers, place value, sequences, money, time, shapes and measurement. Mix skills or choose one to revisit. Take as long as you like. Help is available during a problem.

![A spoken addition prompt highlights the plus sign](docs/images/math-audio.png)

Reading and math progress separately. The game tracks independent first decisions, help and later success so a successful retry stays visible without counting as a first-try answer. See [how practice adapts](docs/learning.md), [story activities](docs/reading.md) and [how reports count answers](docs/analytics.md).

## Play on Windows

1. Use a Windows x64 computer with OpenGL 3.3 support. If you have the Windows package, extract the entire ZIP into a new folder.
2. Open `Play/SunbeamHarbor.exe`. Keep the guides and licenses beside the game. The prerelease executable is unsigned.
3. Choose a player and an explorer. Try keyboard and mouse or a compatible controller. The included controller and keyboard guide shows the controls. Open the journal with **J**.
4. When updating, use the parent tools to export a backup first. Keep the old build separate.

Two local player slots and separate Parent Testing keep practice records apart. The adult area includes a PIN, recovery, portable transfers, difficulty, narration and reporting controls. No account, microphone, runtime speech service or connection is needed. Profiles and reports stay on the computer. Treat exported reports and transfers as private. Read the [privacy guide](PRIVACY.md).

![Bloomie taking food to a picnic](docs/images/after-lemonade.png)

## How it works

Project scripts build the harbor, characters and props. Measured travel drives joint targets and ground contact, with a separate flipper stroke for Ripple. The GL Compatibility renderer targets 60 FPS at 1280 × 720. A local bank of 2,834 prerecorded clips pairs speech with timing cues. Complete common questions and shorter phrases share a playback queue.

To build from source, follow [Windows setup](docs/windows.md) for the isolated editor, matching export template, PowerShell 7 and Python 3.14. Start with `./tools/engine.ps1 --headless --import` and `./tools/run-tests.ps1`. See the [architecture](docs/architecture.md) and [testing guide](docs/testing.md) for the remaining checks.

## Credits and terms

The [Sunbeam Harbor Free Use License](LICENSE) covers personal and noncommercial educational use, study and private changes. Review its terms before redistributing or using the game commercially. Godot and its components retain their licenses. AI-generated educational narration uses Piper and Bryce Beattie’s Kristin Medium, trained from LibriVox recordings. See the [narration notes](docs/voices.md), [asset inventory](ASSETS.md) and [third-party notices](THIRD_PARTY_NOTICES.md). Screenshots use staged, synthetic play.
