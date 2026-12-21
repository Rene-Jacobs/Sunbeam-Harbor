# Sunbeam Harbor runtime architecture

[main.tscn](../game/main.tscn) has one Node3D root, SunbeamHarbor. [main.gd](../game/main.gd) coordinates modes, actions and the current session. There is no scene asset library or service backend to provision.

```mermaid
flowchart LR
  Input[Keyboard / mouse / pad] --> Router[Input router and pad navigation]
  Router --> Main[Main scene]
  Main --> World[Harbor and explorer]
  Main --> Play[Story / outings / pets / home]
  Main --> Quiz[Challenges and bridge]
  Quiz --> Learn[Learning rules]
  Learn --> Gen[Question templates]
  Main --> UI[UI and parent area]
  Main --> Profiles[Profile manager]
  Profiles --> Progress[Active progress]
  Progress --> Learn
  Progress --> Saves[(Alternating snapshots)]
  Learn --> Events[(Event log)]
  Events --> UI
  Events --> CSV[CSV export]
```

## Scene and interaction

- `harbor.gd`, `harbor_mesh.gd`, `props.gd`, `playthings.gd` and `sunlight.gd` assemble geometry, activity props and lighting. `explorer.gd` handles locomotion and camera. `avatar.gd` poses the selected explorer. Pip uses the same rig as a resident. Pets retain their own models.
- `story.gd`, `outing.gd`, `pets.gd`, `home.gd` and `economy.gd` share the active progress dictionary. A switch rebuilds the session so a previous player's transient state does not drive the new scene.
- `input_router.gd` and `pad_nav.gd` translate events and menu navigation into actions. `control_panel.gd` provides layout selection and input checks. `ui.gd` builds the interface. `sounds.gd` synthesizes samples. Text to speech uses installed voices.
- `challenge.gd` and the bridge use [the same question and learning code](learning.md). `parents.gd` aggregates events for [reports](analytics.md) without recalculating skill levels.

## Explorer visuals

`roster.gd` owns the five stable save IDs, introductions and palettes. Pip is outside the playable ID list. The chooser in `lineup.gd` creates a separate 3D viewport for its five live previews. Back discards the draft. Choose saves through the active record and replaces only the visual child of the existing character body. During play the other four explorers are absent. A feedback portrait is temporary and reacts only after submission.

`sculpt.gd` extends the shared mesh batcher with interpolated cross sections. `explorer_face.gd`, `explorer_outfit.gd` and `explorer_props.gd` construct the face pivots, limbs, clothing and field kit. The arm solver blends toward moving targets. Walking phase uses ground distance. Ripple’s front and hind flippers have separate pivots and the scoot displaces the visual torso relative to a fixed parent each frame. Collision, reach, speed, camera aim and jumps remain in the common controller.

### Motion and contact

The rig uses local negative Z as forward. The controller supplies actual ground speed and turn input. During the planted portion of a stride, the ankle moves back in local space with the ground. Swing, landing and seated poses blend at the joints. Ripple uses a separate brace, push and recovery cycle with the ground target expressed relative to the pelvis. The torso tilts and changes length while the paired rear flippers stay near the floor. Pip steps in place at the story marker. None of these offsets feed back into physics.

`explorer_props.gd` resolves the flower, lens and hinged page targets in chest space after posing the kit. The elbow solver and front flippers use the same parcel center as `outing.gd`, which updates the visible parcel after physics. The pet treats and thrown toy meet the animated pet muzzle in `pets.gd`. The chooser keeps one moving highlight under the selected model and a separate controller or keyboard focus border. The studio fixes its camera and lighting for comparison between builds.

## Persistence boundary

```mermaid
flowchart TD
  Install[Installation] --> Index[Mirrored profile index]
  Index --> A[Explorer]
  Index --> B[Scout]
  Index --> T[Parent Testing]
  A --> Generation[Selected generation]
  Generation --> S[Two snapshot slots]
  Generation --> H[Learning history]
  Generation --> Export[Portable file]
  Export --> Validate[Check size, digest, schema and destination]
  Validate --> Replace[Back up and select new generation]
```

Each slot follows the Explorer branch above. `profiles.gd` keeps shared controls, local nicknames and parent access state in the installation. `progress.gd` validates snapshots and selects a usable revision. Damage to both copies or the index can require recovery. The event log is separate from the snapshots, so an interruption can leave different amounts of history and progress.

`portable.gd` wraps one slot and its history in a versioned payload with a SHA-256 checksum. The 64 MiB limit and schema checks reject malformed transfers. A checksum cannot identify the sender. A replacement uses a new generation and retains backup material. Recovery and unassigned single-slot handling are retained for compatibility. The explicit `pending-harbor-v4` marker is checked only in the current storage root. Product versions are independent of save schemas.

## Development boundary

[Tests](testing.md) load the runtime with disposable paths and exercise both direct actions and viewport events. The [export](windows.md) stages only approved game inputs and a Windows template. The editor, tests, development media, logs and local records are outside the embedded game. No engine extension, plugin or online API is required.

## Stable identifiers

`SunbeamHarborGame` is the Windows storage directory. Alternating `island1.json` and `island2.json` snapshots, `.island` transfer files, `SunbeamHarbor.LocalPlayer` and the profile schema retain their on-disk meanings. The optional `explorer` field contains a playable ID and a sparse dictionary of integer body and accent indices by species. Older saves acquire Rudder in memory. Corrupt new fields invalidate the affected revision or transfer. The portable reader fills just the missing explorer field before checking the complete key set. The installation index, nickname, PIN and learning schema are unchanged. Older binaries may reject new portable files. Keep original backups. The keyboard action prefix `island_` stays distinct from `harbor_` gamepad actions. Island mesh names and environmental descriptions refer to the setting.
