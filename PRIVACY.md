# Sunbeam Harbor local data and privacy

The game has no application-level analytics service, account, advertising, cloud sync or network requirement. It uses the local clock, installed fonts and Windows speech. The operating system and development tools have their own settings.

## What stays on disk

- Normal storage is `%APPDATA%\SunbeamHarborGame`. Explorer and Scout have separate adventures and learning histories. Parent Testing has separate progress. An installation shares parent access and input preferences.
- Snapshots retain settings, progress, pending questions, skill state, the selected explorer and each explorer’s color choices. Both ordinary player slots are accessible from the title screen without a PIN. The [event log](docs/analytics.md) includes timestamps, questions, answers, assistance and time counters. Nicknames are optional. Use fictional labels.
- Reports, backups, troubleshooting logs, old generations and recovery files can remain after a reset. No guaranteed expiration or secure erasure is provided. Close the game before managing local copies. Check transfers, reports, backups and any OS-managed copies separately.

## Parent access

Set the four-digit PIN before handing over the game. There is no universal PIN. The first setup controls the menu. The installation stores a salted PBKDF2-HMAC-SHA256 verifier. Five failed attempts trigger a session delay. This short PIN is a menu barrier. It cannot protect files from someone who controls the computer. Keep the optional recovery key offline and separate. See [parent instructions](Play/Parents%20and%20updates.txt).

Saves, learning logs, reports and transfers are not encrypted. A portable file includes progress, explorer choices, settings and learning history, excluding the local nickname, controls and PIN. Import trusted files only. Transfer checks detect damage without establishing origin.

## Development

Use disposable profiles and the isolated launchers. Never submit local records, keys, logs, machine paths, crash dumps or identifiable screenshots. Ignore rules cannot prevent forced additions. Inspect staged contents, history and packages before distribution. No privacy certification or compliance assessment is claimed.
