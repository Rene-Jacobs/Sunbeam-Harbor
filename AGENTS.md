# Sunbeam Harbor maintenance

Maintain one offline educational game for Windows x64. Start with [README](README.md), [architecture](docs/architecture.md), [Windows setup](docs/windows.md) and [testing](docs/testing.md). The current baseline is 0.2.0B, prerelease 0.2.0-alpha.8.

Use `Sunbeam-Harbor` for the repository, `Sunbeam Harbor` on screen and `SunbeamHarbor.exe` in Windows packages. The initial story is The Lighthouse That Hiccupped. Keep generated work under the external `Sunbeam-Harbor-Local` tree. Use the `SUNBEAM_LOCAL`, `SUNBEAM_TOOLCHAIN`, `SUNBEAM_OUTPUT` and `SUNBEAM_SHOTS` overrides in [setup](docs/windows.md) and [testing](docs/testing.md) when needed.

## Orientation

- Godot 4.8 stable, GL Compatibility, 1280 × 720 and a 60 FPS cap. Open `game/project.godot` via the isolated launcher. `main.tscn` runs `main.gd`, which coordinates modes and session state.
- Keep the procedural otter, Pip, harbor, lighthouse story, free play, pets, outings, decorating, keyboard, mouse, controller and voice paths working together.
- Check `questions.gd`, `learning.gd` and `parents.gd` together for changes to math or metrics. Preserve independent first answers, optional practice and untimed play.
- Preserve the neutral storage identity, two player slots, separate Parent Testing, PIN setup, recovery, backups and portable format. Test damaged data and upgrades before changing schemas.
- `tests/` contains GDScript drivers, `tools/` contains launch and export scripts, `Play/` holds player text, `media/` holds reviewed images and `docs/` explains systems and synthetic data.

## Workflow

1. Check Git status and user instructions. Preserve unrelated work. Branch from main for a focused change. Use a reviewed public-safe author identity. Never add a remote, publish, change licensing or delete user data without authorization.
2. Use PowerShell 7, Python 3.14 and the external Windows toolchain described in setup. Run `./tools/engine.ps1 --headless --import` and `./tools/run-tests.ps1`. Use `-Only` for iteration, then run all suites.
3. Match local conventions. Use tabs and snake_case in GDScript, typed boundaries where practical, relative resource paths and stable UIDs. Prefer small modules and existing actions. Avoid new dependencies, services and unrelated redesigns.
4. Use only synthetic input and sandboxed profiles. Follow [privacy](PRIVACY.md). Review captures and staged files. Keep credentials, local paths, generated outputs and personal search terms outside Git.
5. Update tests, [learning rules](docs/learning.md), [analytics](docs/analytics.md), guides, notices and change log as affected. Review each changed runtime or guide input before updating the manifest. Never bypass a failing check.
6. For releases, align the semantic version in config and the four-part Windows preset, guides, docs and output paths. From a fresh checkout run the full suite, `python -B tests/analytics_check.py`, the supplemental graphical tests, `./tools/build.ps1`, package negative controls and `./tools/verify-windows.ps1`. Inspect the six package files, including the project license and third-party notices, and review screenshot metadata. Record hashes outside Git. Request explicit release approval.
7. Report changes, exact tests and results, data implications, known gaps and any follow-up. Simulated input, an unsigned build and one measured GPU do not establish broad hardware compatibility or learning outcomes.
