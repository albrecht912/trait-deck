# Voice lines

`lines.csv` lists every line the game speaks: `id`, `speaker`, where it's used, whether a recording exists, and the text.

To add a recording, save it here as `<id>.ogg` (or `.wav` / `.mp3`), e.g. `haris_1a2b3c4d.ogg`. A line without a recording stays silent (its text still shows).

Speech bubbles and press-E lines ("reply card" / "press E" in the `where` column) play quieter than the main dialogue.

The id comes from the speaker and the exact text. If you edit a line in `scenes/story.gd` or `data/seed.json`, its id changes and the old recording stops playing until you re-record it. Re-export the list after editing (Godot editor closed):

    godot --headless --path . -s res://tools/export_voice_lines.gd
