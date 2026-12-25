# Sunbeam Harbor on Windows

Use Windows x64, an interactive desktop with OpenGL 3.3 support, Git, PowerShell 7 and Python 3.14 on PATH as `python`. No pip packages are required. Speech is bundled. Only the optional development renderer needs the separate [voice environment](voices.md).

## Checkout layout

Use Git or GitHub Desktop to open the repository root. Keep the external `Sunbeam-Harbor-Local` folder beside it, outside the checkout. On another computer, obtain a fresh checkout and install the tools locally. An existing clone can be added to GitHub Desktop as a local repository. GitHub Desktop is optional. No account or cloud data is needed for local builds.

| Location | Contents |
| --- | --- |
| Checkout | Source, tests, scripts, notices, reviewed media and one synthetic dataset |
| External Toolchain | Self-contained editor and export template |
| External Testing, Temporary and Screenshots | Disposable profiles, verification clones, assembly and capture files |
| External Builds and Review | Generated packages, checksums and administrative reports |
| Windows application data | Persistent profiles, transfers and learning events for normal play |

## External tools

Obtain the standard Windows x64 editor and matching export templates for Godot 4.8 stable from the [Godot archive](https://godotengine.org/download/archive/). Verify the downloaded files. Extract the two editor executables and the Windows x64 release template from the template archive. Put these three files and an empty `_sc_` file for self-contained editor settings in `Sunbeam-Harbor-Local/Toolchain/Godot-4.8` beside the checkout.

| Filename | SHA-256 of verified binary |
| --- | --- |
| Godot_v4.8-stable_win64.exe | 8c7728414c31641c0ce9411dc0e00f2f06915890d7fbf94e63b6592379ee491c |
| Godot_v4.8-stable_win64_console.exe | ed6b4ff9746751385a42427bc2000307002a220d3672a9aed9c0fea44669527e |
| windows_release_x86_64.exe | 582330ed96d4981bc408e6db5cf2c46033c5e46c43254f229a6ab1ee1711f9eb |

Check each file with `Get-FileHash`. For a different layout, set process variables `SUNBEAM_LOCAL` (working directory), `SUNBEAM_TOOLCHAIN` (folder with those files) and `SUNBEAM_OUTPUT` (new build folder) to absolute directories outside the checkout. Defaults are in [paths.ps1](../tools/paths.ps1). Use separate local folders for concurrent checkouts.

## Start and test

From the repository root in PowerShell 7, run

```powershell
./tools/engine.ps1 --headless --import
./tools/engine.ps1
```

Use `./tools/engine.ps1 --editor` to edit. The launcher redirects Windows application data into Testing/Engine and probes the data directory. Direct editor or executable launches can use real application storage. Close the game and editor before the [regression run](testing.md).

## Build a Windows package

```powershell
./tools/run-tests.ps1
python -B tests/analytics_check.py
./tools/build.ps1
. ./tools/paths.ps1
python -B tools/test_gate_privacy.py "$output/Play"
./tools/verify-windows.ps1
Get-FileHash "$output/*.zip"
```

Stop on any error. Use a fresh output folder on every build. The default is `Sunbeam-Harbor-Local/Builds/0.2.0B/Windows`. The release test needs the successful suite fixtures from the same local directory. Keep the generated Play folder together. `Playtest.cmd` beside it starts a new isolated temporary copy each time. It leaves that copy in the Windows temporary folder. Use synthetic data only.

The build stages the approved game files into a fresh Temporary folder. It generates engine notices and an offline controller guide, embeds the PCK, checks the archive and compares the six ZIP entries with Play. `Sunbeam Harbor License.txt` is an exact copy of the [project license](../LICENSE). `Licenses.txt` contains the engine and third-party notices. The launcher stays outside `Sunbeam-Harbor-v0.2.0-alpha.8-Windows.zip`. The preset writes the product name and file description into `Play/SunbeamHarbor.exe`. The 0.2.0B prerelease maps semantic version 0.2.0-alpha.8 to the four-part Windows version 0.2.0.8. Use a separate output directory to keep the prior 0.2.0A.1 build. Both executable version fields are checked. The export preset's relative template path resolves in staging. Use the script for exports.

## Updating the reviewed inputs

Review each changed file and dependency first. Update only the corresponding entries in `tools/approved.json`. The manifest covers all game files, both text guides, the controller page template, three controller layouts and eleven gameplay images. Hash UTF-8 text with CRLF converted to LF and PNGs as raw bytes. For example, from the checkout root

```powershell
python -B -c "import pathlib,hashlib,sys; p=pathlib.Path(sys.argv[1]); d=p.read_bytes(); print(hashlib.sha256(d if p.suffix=='.png' else d.replace(b'\r\n',b'\n')).hexdigest())" game/main.gd
```

New runtime files also require review of the expected PCK layout in `verify.py`. To refresh the controller pages, run the graphical controls suite in [testing](testing.md), inspect its three guide PNGs, then copy only the approved layouts into `media/controls` under their existing names. Review both the HTML template and generated guide. Never approve a directory just to satisfy a failing check.

The review launcher offers to retain completed HTML and JSON pairs after closing. Choose Y to copy them to a new Reports subdirectory next to the launcher. N leaves the original trial in temporary storage. Use `--smoke` for a short noninteractive test.

## Build and deploy the desktop app

For player instructions see [installation and updates](install.md). Use the [official NSIS distribution](https://nsis.sourceforge.io/Download) with zlib compression. The reviewed NSIS 3.13 ZIP has SHA-256 `ba63dffc4410ee89193e1cb5a41989991bd77c61068da17e3156d136b7b0b3d8`. Keep its complete extracted folder outside the source tree. Set SUNBEAM_NSIS to the absolute path of makensis.exe or put it on PATH.

After the export, package rejection tests and Windows checks above have passed, run the following from the repository root.

```powershell
./tools/installer.ps1
./tools/install.ps1
```

The second command is for an approved local installation. It verifies the generated digest, opens Setup and checks that the installed executable matches the approved export. Close the wizard with its launch option clear when using the script. The optional -Silent switch selects the registered folder and existing shortcut preference on updates. Setup uses a stable per-user identity. Keep its uninstall registry identifier and executable name stable. Increment the numeric prerelease component for an update. Build into a fresh output folder and keep the prior verified packages for recovery. Test an upgrade using disposable Windows data and an isolated registration before distributing a new build.

Only distribute the versioned installer, portable ZIP and SHA256SUMS.txt. The six ZIP entries are the installer payload. Leave Playtest.cmd, QA data and generated icon intermediates in the build workspace.
