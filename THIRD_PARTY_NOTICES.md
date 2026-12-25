# Sunbeam Harbor third-party notices

Sunbeam Harbor uses [Godot Engine](https://godotengine.org/license/) 4.8 stable under the MIT license. The source tree does not bundle the engine. Windows exports include the engine and supporting components under their respective terms.

[credits.gd](tools/credits.gd) writes `Play/Licenses.txt` during export from the engine license, copyright inventory and component license texts. Keep this file with the executable. Compare it with the exact export template and [Godot's distribution guidance](https://docs.godotengine.org/en/stable/about/complying_with_licenses.html) before shipping. Review changes to engine builds, fonts and optional components.

Optional narration is AI-generated from original game text with [Piper](https://github.com/OHF-Voice/piper1-gpl) and [Bryce Beattie’s Kristin medium model](https://brycebeattie.com/files/tts/). The [model card](https://huggingface.co/rhasspy/piper-voices/blob/97f2183611472245675bc257b5849a85ad0e853e/en/en_US/kristin/medium/MODEL_CARD) identifies training from scratch on [LibriVox recordings](https://librivox.org/pages/public-domain/). The player package contains the rendered recordings. Piper and the model stay in the external [voice production environment](docs/voices.md).

Git, PowerShell and Python are external development prerequisites. Windows supplies local system fonts. Playback works offline without a Windows speech voice. Product names identify supported input layouts. See the [asset inventory](ASSETS.md) for remaining review items.

The [Sunbeam Harbor Free Use License](LICENSE) applies only to project materials the licensor can license. Third-party terms remain unchanged.

## Windows installer

Setup and its uninstaller use [NSIS 3.13](https://nsis.sourceforge.io/License), copyright © 1999–2026 Contributors. Their installer engine and zlib compression use the zlib/libpng license. The build uses the standard user-level wizard, system resources and original game icon. No NSIS compiler is distributed with the game. Its license applies independently of the game license. See [zlib license](https://www.zlib.net/zlib_license.html).

The development-only speech tools include [eSpeak NG](https://github.com/espeak-ng/espeak-ng/blob/master/COPYING), [ONNX](https://github.com/onnx/onnx/blob/main/LICENSE), [ONNX Runtime](https://github.com/microsoft/onnxruntime/blob/main/LICENSE), [libsndfile](https://libsndfile.github.io/libsndfile/), [SoundFile](https://github.com/bastibe/python-soundfile/blob/master/LICENSE), [NumPy](https://numpy.org/doc/stable/license.html) and [SciPy](https://github.com/scipy/scipy/blob/main/LICENSE.txt). Their software and training data are excluded from the installer and the ZIP. The game plays prerecorded Vorbis audio through Godot. Music and sound effects use existing project synthesis code. System fonts remain on the user's computer.
