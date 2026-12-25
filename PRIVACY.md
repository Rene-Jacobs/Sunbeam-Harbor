# Sunbeam Harbor local data and privacy

The game has no application-level analytics service, account, advertising, cloud sync or network requirement. It uses the local clock, installed fonts and locally recorded synthetic speech. The operating system and development tools have their own settings.

## What stays on disk

- Normal storage is `%APPDATA%\SunbeamHarborGame`. Explorer and Scout have separate adventures and learning histories. Parent Testing has separate progress. An installation shares parent access and input preferences.
- Snapshots retain settings, progress, pending questions, skill state, the selected explorer and each explorer’s color choices. Both ordinary player slots are accessible from the title screen without a PIN. The [event log](docs/analytics.md) includes timestamps, questions, answers, assistance and time counters. Nicknames are optional. Use fictional labels.
- Each player snapshot and portable transfer includes reading settings, active stories, pages, skill counts and up to 500 recent reading events. These hold timestamps, item and response IDs, retries, hint use and requests for speech. The reading CSV expands those IDs into words. Only requested audio plays from the bundled recordings. The game records no voice or microphone input.
- Reports, backups, troubleshooting logs, old generations and recovery files can remain after a reset. No guaranteed expiration or secure erasure is provided. Close the game before managing local copies. Check transfers, reports, backups and any OS-managed copies separately.

## Parent access

Set the four-digit PIN before handing over the game. There is no universal PIN. The first setup controls the menu. The installation stores a salted PBKDF2-HMAC-SHA256 verifier. Five failed attempts trigger a session delay. This short PIN is a menu barrier. It cannot protect files from someone who controls the computer. Keep the optional recovery key offline and separate. See [parent instructions](Play/Parents%20and%20updates.txt).

Saves, learning logs, reports and transfers are not encrypted. A portable file includes progress, explorer choices, settings and learning history, excluding the local nickname, controls and PIN. Import trusted files only. Transfer checks detect damage without establishing origin.

## Development

Use disposable profiles and the isolated launchers. Never submit local records, keys, logs, machine paths, crash dumps or identifiable screenshots. Ignore rules cannot prevent forced additions. Inspect staged contents, history and packages before distribution. No privacy certification or compliance assessment is claimed.

### Optional playtest reports

In Parents → Reading → Settings, Start playtest enables in-memory counters for this session. Save report writes HTML and JSON beside the selected profile. End test clears the counters. Profile changes and closing the game also discard them. Exported reports remain on disk. Reports contain aggregate event counts, frame timing, engine memory and version information. No free text, identity, account data, file paths or player answers are collected. There is no upload. Educational records and CSV exports remain separate.

## Review sessions in 1C

Opt-in session totals cover named activities, active time, repeated actions and playback or save problems. Report files have no raw inputs or personal identifiers. End test clears counters. Delete last report removes the current export pair after confirmation. Older copies remain until removed by the owner. After closing an isolated trial, Y copies only saved report pairs to Reports beside the launcher. Declining does not erase temporary files. Nothing is sent over the network.
