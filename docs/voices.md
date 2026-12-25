# Optional English narration

The game plays requested recordings only. The single voice is Piper en_US-kristin-medium. Bryce Beattie lists the model as public domain. The card documents 2,000 epochs from scratch on approximately 11.5 hours of LibriVox recordings. No parent model is identified. The female US voice uses the supplied phoneme configuration. The US English frontend and pronunciation dictionary supply “zee” for the letter Z.

The [trainer’s account](https://brycebeattie.com/files/tts/), [pinned model directory](https://huggingface.co/rhasspy/piper-voices/tree/97f2183611472245675bc257b5849a85ad0e853e/en/en_US/kristin/medium), [recording policy](https://librivox.org/pages/public-domain/), [Piper licensing](https://github.com/OHF-Voice/piper1-gpl/blob/main/docs/LICENSING.md) and [voice table](https://github.com/OHF-Voice/piper1-gpl/blob/main/docs/COMMERCIAL_USE.md) are distinct evidence. The engine is GPL-3.0-or-later. Section 2 of the [GPL](https://github.com/OHF-Voice/piper1-gpl/blob/main/COPYING) limits its application to output that itself constitutes covered material. Only project lines rendered to audio ship. No engine, model or corpus is bundled. The recording source makes a US public-domain statement. Individual recordings and other territories have not been independently cleared. No separate output fee or attribution condition was found. The package credits the trainer, source and AI generation voluntarily. Recheck terms and jurisdiction before publishing.

## Development only

Keep a private external environment. The reference workstation uses CPython 3.11 for speech preparation, separate from the Python 3.14 packaging tools. Use piper-tts 1.9.2, onnx 1.24.0, onnxruntime 1.32.0, numpy 2.4.6, soundfile 0.14.0 and scipy 1.17.1. Set SUNBEAM_NARRATOR to the external folder with the ONNX, matching .onnx.json and MODEL_CARD. The exact accepted SHA-256 values are in [voice_content.py](../tools/voice_content.py). Set SUNBEAM_VOICE_CACHE to an external cache. Use these commands from the repository root with that environment active.

```powershell
python -B -X utf8 tools/render_speech.py
python -B -X utf8 tools/audit_speech.py
./tools/run-tests.ps1 -Only speech_catalog
```

The [renderer](../tools/render_speech.py) uses native length scales for normal (0.95×) and slower (0.82×) passages. Slow variants have independent phoneme durations. It splits sentences, measures native sample counts, removes the carrier used for very short clips, normalizes, fades boundaries and records sentence cuts inside inserted quiet gaps. Check letter names, accents, short consonants, contextual words, blanks and dynamic joins by ear. No equal-time highlighting is used. Production cards omit the spoken placeholder “blank” from the selectable word indices. Single words and math use the normal speed.

Keep the renderer, text, input phonemes, timing, recipe and output hashes together. A key is normalized English text or its slow variant. Use separate contextual keys before adding conflicting pronunciations. Extend [phrases.json](../tools/phrases.json) and the tests when adding a template. Change the appropriate recipe version after altering processing. The external cache holds float WAV masters, Ogg and metadata. Missing or modified Ogg slices regenerate. Matching PCM is packed once. Fresh inference and Vorbis stream serials can vary. Preserve the verified cache to reproduce exact bytes.

Review the changed inputs before updating the approved file hashes. The engine verifies the embedded table and bank through the package audit. No runtime speech service, microphone, voice picker or download is needed.

## Pronunciation and timing

[pronunciation.json](../tools/pronunciation.json) lists token replacements, letter names and sentence patterns. It covers the six full names, Skipper, waiting, lives and the following contrasting senses.

| Word | Default | Context override |
| --- | --- | --- |
| read | present or imperative | yesterday, last night or week, had or already read |
| lead | guide | pipe, metal or weight |
| wind | breeze | wind up, the clock or the toy |
| live | reside | live music, a live show or “is live” |
| close | near | shut the named object |
| bow | ship or gesture | ribbon, hair bow, archery or violin |
| row | boat or line | argument or noisy row |
| tear | from the eye | rip something |

Rules match a sentence and serve this finite catalog. A single isolated word uses the default sense. Review new uses individually, especially mixed senses in a single sentence. Phoneme spellings target this model, including a lengthened vowel in present “read” and a shorter high vowel in Pip. Letter prompts spell out A, I, U, Y, W and Z before applying the A, G, W and Z overrides. A short carrier steadies isolated clips. E, G, V and D use the letter carrier. The renderer reinforces voicing at the start of “zee”, expands r-colored vowels and uses t for the flap. It supplies “blank” for a gap, “Hick!” for HIC! and lowercase quacks for QUACKS! without changing the displayed material.

Common results up to 20, missing subtraction operands up to 10 and tens-and-ones prompts are recorded in one take. Other equations use shorter lead-ins, operators and number recordings. Word timings come from the actual generated durations. Numeric cues group multiple spoken words under one glyph. Pages reserve at least 245 ms from the last cue to the end. Duration checks and forced alignment can expose drift. Neither establishes pronunciation quality. Review the packed audio by ear before release.
