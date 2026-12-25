# Asset inventory

| Material | Evidence and origin | Review before distribution |
| --- | --- | --- |
| Game, tests, tools and documentation | Project-specific GDScript, PowerShell, Python, HTML and text. AI-assisted development. | Confirm contributors and rights. Per-line human and tool contributions are not documented. |
| Otter, Pip, companions, harbor, furniture and UI | Geometry, poses, materials and icons are built by project scripts in game. | Confirm creative rights separately, including code that encodes designs. |
| Music and effects | `sounds.gd` synthesizes a marimba score, cues and animal sounds at runtime. No sampled audio files. | Confirm composition and sound rights. |
| Screenshots and guide PNGs | Godot viewport captures from staged synthetic play. The dashboard shows four synthetic submissions and one hint. | Check identity, branding, display rights and embedded metadata. |
| Controller layouts | `controller_art.gd` draws controls. Guides refer to Xbox, Nintendo and PlayStation conventions. | Review product names, button symbols and trade dress. No endorsement is implied. |
| Fonts | Installed system resources including fallback typefaces. No project font files. | Do not bundle system files. Review captures and engine fallback notices. |
| Optional English narration | Project text rendered offline with Piper and en_US-kristin-medium. The game reads Vorbis recordings from `game/speech.bank` using the index and timing in `game/speech.json`. | Keep the [voice credit and provenance](docs/voices.md). Exclude model weights, synthesis tools, comparison recordings and older voice banks from distribution. |
| Application mark | Original vector drawing of the game’s striped lighthouse, warm sun and harbor using project colors in [harbor_icon.gd](game/harbor_icon.gd). The same source generates the game window icon, executable and Setup resources. | Keep the editable source. |
| Portfolio screenshots | Lossless WebP frames from the final game using synthetic profiles and staged approaches. | Review metadata and content on each update. |
| Godot and dependencies | External engine and export template. No project plugins or imported asset packs identified. | Retain the [engine and component notices](THIRD_PARTY_NOTICES.md). |

The implementation documents the material used in this project. The contributor and rights record is incomplete. No claim of exclusive rights follows from the use of AI tools. Clear the game title and branding before distribution. See the [Free Use License](LICENSE) for permitted uses.
