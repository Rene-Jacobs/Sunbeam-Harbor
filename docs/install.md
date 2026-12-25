# Sunbeam Harbor on your PC

**0.2.0B · Harbor Stories and Reading Adventures**

Windows x64 prerelease 0.2.0-alpha.8 · Windows file version 0.2.0.8

## Install from Setup

1. Visit [this prerelease](https://github.com/Rene-Jacobs/Sunbeam-Harbor/releases/tag/v0.2.0-alpha.8). Download the Setup executable. The program and installer are unsigned. Keep Windows security protections on.
2. If you already play, open Parents, make a backup and close the game before installing. Keep your recovery key private.
3. Run Setup with your regular Windows account. The suggested folder is `%LOCALAPPDATA%\Programs\Sunbeam Harbor`. A first installation needs an empty folder. Choose whether to add a desktop shortcut.
4. Open **Sunbeam Harbor** from Start. The title screen shows the version. Open Parents to configure a PIN and audio preferences. The game works offline.

The ZIP and Setup contain the same game. Ordinary play needs no separate editor, model, speech service or programming tools.

## Portable play

Use **Extract All** on the Windows ZIP. Open the new folder, then **Play → SunbeamHarbor.exe**. Keep the guides and both license files beside the game. Portable refers to the application files. All builds for your Windows account share the same local storage.

## Verify a download

Download SHA256SUMS.txt from the same prerelease. In PowerShell, run the following in the download folder and compare each reported SHA-256 with the matching line. A matching digest checks file integrity. It does not provide a publisher signature.

```powershell
Get-FileHash -Algorithm SHA256 .\Sunbeam-Harbor-v0.2.0-alpha.8-Setup.exe
Get-FileHash -Algorithm SHA256 .\Sunbeam-Harbor-v0.2.0-alpha.8-Windows.zip
```

## Update, recover or remove

- **Update** · Close the game. Run the newer Setup under the same account. It uses the registered installation folder, replaces the application and remembers the desktop choice. The Start Menu entry stays in place. Updates are manual.
- **Portable updates** · Extract into a new folder and keep the earlier folder until you have checked progress. Avoid opening two copies.
- **Interrupted installation** · Close any open game window, check that there is space and retry the same verified Setup. The installer stages its replacements and attempts to restore old files if replacement fails. Keep any leftover staging folder until the update is verified. Do not mix executable files from different packages.
- **Rollback** · The installer declines a lower build number. Preserve a pre-update backup. A downgraded game may reject newer records. Use the parent recovery tools with a compatible version.
- **Remove** · Use Windows Settings → Apps → Installed apps → Sunbeam Harbor → Uninstall. The uninstaller removes registered application files and shortcuts. It leaves the separate `%APPDATA%\SunbeamHarborGame` data, backups and transfers alone. Deleting a portable folder also leaves that storage in place.

See [Parents and updates](../Play/Parents%20and%20updates.txt), [privacy](../PRIVACY.md) and [building from source](windows.md).
