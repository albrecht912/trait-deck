# TraitDeck — Handoff for the next Claude session

Written 2026-12-22 when the user moved from Opus 5.5 to Opus 5.6. It merges what four earlier chats did: **MAIN** (features and ideas), **Assets** (level layout, Blender, scene scripting), **DEBUG** and **HUD/UI**. Read this first, then [FEATURES.md](FEATURES.md). That file is the live tracker and has the detail.

## 1. What the project is

- A Godot 4.6.1 final-year project (IIUM, FYP 1). It measures the Big Five through a stealth-assessment story game and compares the result with the BFPT questionnaire.
- The player is a freshman during orientation week at IIUM Gombak, with a roommate, Haris, who has a hidden heart condition. The story has three acts and 17 choices (ITEM 101–117). Each choice deals 3–4 "competing-values" cards, each tagged with several traits.
- Repo: `G:\IIUM Docs\Year 3\Sem 2\FYP 1\trait-deck`, remote `https://github.com/albrecht912/trait-deck.git`, branch `main`.
- At handoff, `main` = `origin/main` = `a6c26b2`, and the working tree is clean apart from the junk files listed in §3.
- The story is written by the user in a Google Doc (id `1MpOjsPIA1OCgq7UOyL0ri4gnp9DFFs34fWjckq2HbkM`). Section 4, "Full Interactive Story Script & Dialogue (Competing-Values Edition)", is the source for scenes and events. Section 5, "Dialogue & Narration Script (Draft 2)", is the source for all text and trait values, and has been in the game since 2026-12-23 (approved by the user). Read it with the Google Docs connector. When the user says "I updated the doc", re-read both and sync `scenes/story.gd`, `data/seed.json`, the `line`/`prompt` texts in the room scenes, `inventory_manager.gd` and `scenes/ui/qte_ui.gd`, then run `tools/export_voice_lines.gd`. `trait_profile.gd` (Haris's trait-based lines, results summary) is at the end of section 5 too; sync it as well. A changed recorded line gets a new id and falls back to text-to-speech, so it needs a new clip and its old one deleted.

## 2. Standing rules from the user (follow every session)

- **FEATURES.md every session.** Update the status ticks, the "Last update" date and the **Current phase** line. Committing **never** clears a 🟡. Review items stay in "Waiting on you" until the user signs them off.
- **The user writes the story, and trait weights will change later.** Don't invent story text beyond what's needed. Flag anything you drafted as DRAFT.
- **Commit and push only when asked.**
  - The Assets chat's pattern: "Commit and push" puts the work on a new feature branch (e.g. `act2/prayer-hall`) and pushes the branch. "Merge and push" merges into `main` and pushes.
  - The MAIN chat committed straight to `main`.
  - If unsure, ask.
- **Commit messages** end with the `Co-Authored-By:` line the harness gives you.
- **Never commit:** `graphify-out/`, `art/src/*.blend1`, `data/seed.backup.json`, or `addons/godot-sqlite/bin/~libgdsqlite.windows.template_debug.x86_64.dll`. That last file is a copy Godot makes at runtime.
- **Commit only your own changes.** If a file mixes your edits with someone else's uncommitted work, stage only your hunks. One way: build the blob from `HEAD` plus your edits, then use `git hash-object -w` and `git update-index --cacheinfo`.
- **Godot editor open = no headless runs.**
  - Check first with `tasklist //FI "IMAGENAME eq Godot*"`. Never kill the user's Godot.
  - A headless `--import` while the editor is open corrupted `.godot/uid_cache.bin` once. The fix was to delete it, reimport once and reload the editor.
  - After any Godot run, if `git status` shows the sqlite DLL changed or deleted, run `git checkout -- "addons/godot-sqlite/bin/~libgdsqlite.windows.template_debug.x86_64.dll"`.
- **Blender:** the room art lives in `art/src/batch.blend` (plus `hero_room304.blend`). The Assets chat rebuilt rooms from the command line (`art/src/build_*.py`) and also used the Blender MCP. If the user has Blender open on the same `.blend`, tell them to reload it before saving, or it overwrites your rebuild.
- **Background voice lines:** speech bubbles and press-E lines (79, 2026-12-25) play through `Voice.murmur()`, 10 dB under the main dialogue (`BACKGROUND_DB`), and are cut off by it. Their id's speaker is the NPC's node name or the `interact_id`. There is no text-to-speech: any changed line, main or background, is silent until it is re-recorded. Extra voices in VoiceStudio start with "TD"; they need the OmniVoice engine (`engine=omnivoice` on `POST /generate`), CosyVoice refuses designed voices. For male students use "TD Student M" (a clone, steady); the designed "TD Student" drifts high. Yeap is a girl.
- **Onboarding (2026-12-25):** `scenes/ui/onboarding.gd` holds the study info, three consent ticks, demographics, optional follow-up contact and the participant code. The code is generated when the pages open and shown on the last one. Nothing is stored until Begin, and no `CONTACT` row is written if the follow-up is declined. Bump `CONSENT_VERSION` when the text changes. The Malay text is in `onboarding_ms.gd`, keyed by the English, in its own translation domain; stored answers stay in English and the version gets `-ms`.
- **Cards (2026-12-25):** the card face and text render in a SubViewport (`Face` in `card_ui.tscn`) so they tilt together. The card pile lives in `AnswerUI` and `hand.gd` slides it in and out.
- **Music:** `music.gd` (autoload "Music") crossfades the six tracks in `sounds/music/` and drops 8 dB while anyone speaks. Each story step names its track with `"music"` in `scenes/story.gd`; a step without one (musolla, plaza, prayer hall, foyer, storm, Bai'ah) is silent. Every participant hears the same music whatever they choose, so keep it independent of choices and scores.
- **Main voice lines:** all 142 are recorded (2026-12-24, the last eight 2026-12-25, VoiceStudio + CosyVoice 3 clones). Voices: narrator and presenter "The Narrator", Haris "Me" (the user's own), player "Kerizz", doctor, senior and queue cutter "Aqil", facilitator and lost freshman "Yeap". For new clips, write IIUM as "eye-eye-you-em" and KICT as "K I C T" in the text sent to the voice.
- **Choice card face (2026-12-25):** drawn in code by `scenes/card_ui/trait_frame.gd` from the card's strongest `CARD_EFFECT` trait (corner colour only; the trait symbols, star/gear/wave/feather/moon, are only on the results screen, `TraitFrame.badge`); `assets/ui/card_action.svg` is only the editor placeholder. Don't put symbols or trait names on the cards: they would hint at what is scored.
- **Lighting (2026-12-25):** every step in `scenes/story.gd` needs a `mood`, a key of `MOOD_LIGHT` in `scenes/reactive_lighting.gd` (sun, fill, ceiling, lamps, night). Lamps are found by mesh name; fixtures are `scenes/wall_sconce.tscn` and `scenes/tube_light.tscn`. Don't put "wall" in a fixture's mesh name: rooms cut away wall meshes near the camera.
- **Ponytail plugin:** the user switched it off more than once in MAIN, but a resume hook can turn it back on. Follow what the user says most recently.
- **The user's working style:**
  - For level work, the user sends an annotated screenshot or plan per scene, with marked spawn spots, objectives, rows and paths.
  - They usually ask for close-up camera angles and per-card animations.
  - They like replies with a plain summary and an honest "checked / not checked" list.

## 3. Repo map (what matters)

| Path | What |
|---|---|
| `scenes/story.gd` | The whole game flow, `STEPS` in play order. The header documents every key: room, item, beat, mood, auto, cast, place, spawn, talk, hide, queue, dress, rows, arrive, shots, fade, follow, midway, props, gait, opening, moves, view, intro, offers, pre, qte, gate, after_qte, quiz, post. It also holds `RESPONSES` (NPC reply bubbles keyed by card id) |
| `scenes/session_manager.gd` | Runs the steps: loads rooms, runs cutscenes, offers, gates, cast, moves, shots, the quiz, the hand, saving and telemetry |
| `data/seed.json` | ITEM (choice context text) / CARD_OPTION / CARD_EFFECT. Upserted into SQLite on launch, never deleted. Card id = item × 10 + option (A=1…D=4); a bag card (needs a held item) takes the last number |
| `database_manager.gd`, `telemetry_tracker.gd`, `trait_profile.gd` | Autoloads: the DB (`traitdeck_save.db`: beside the `.exe` in an exported game, `user://` in the editor; see `data_dir`; `participant_id` is the TD-XXXXXX code and keys `PARTICIPANT` and `PLAYER_RESPONSE`, and the view `PARTICIPANT_CHOICES` lists each choice in words), stealth telemetry, scoring/archetypes/results text |
| `inventory_manager.gd` | Items, names, descriptions. Every collectible is used by a card, a POI or an offer |
| `scenes/ui/` | `game_hud` (clock card, monologue, pixel portrait, item deck), `hand` (card fan + L9 bag-card flight), `quiz_ui` (dark-screen question panel + four answer bars), `item_popup`, `cutscene_ui`, `speech_bubble`, `qte_ui`, `chapter_eval`, `onboarding`, `settings_menu`, `palette.gd` + `game_theme.tres` |
| `scenes/optional_interactable.gd` | POIs, including two-way item prompts. "Leave It" doesn't lock the prompt; handing the item over does |
| `scenes/reactive_lighting.gd`, `scenes/ambience.gd`, `voice.gd`, `music.gd`, `settings.gd` | Lighting by trait and mood, per-room ambience, voice playback, music, settings |
| `tools/bake_navmeshes.gd` | **Re-run after moving anything in a room.** It carves props out of the walkable area. Don't use the editor's Bake button |
| `art/src/` | Blender build scripts (`build_l2_rooms.py`, `build_l2_remodels.py`, `l2_rooms_spec.py`, `build_characters.py`…) |
| `tests/` | 25 headless suites (`extends SceneTree`, PASS/FAIL lines, exit code). Run: `Godot.exe --headless --path . -s res://tests/<name>.gd`. Exception: `test_results.gd` takes a screenshot, so run it without `--headless` |
| `SCORING.md` | Every scoring formula and weight, and where to change it |
| `FEATURES.md` | The tracker: phases, "Waiting on you", the Later list (L1–L11), locations |
| `docs/l2_review/`, `docs/batch_review/`, `docs/hero_review/` | Render snapshots for the user to review |
| `CODEBASE_REFERENCE.md` | **Out of date** (2026-06). Don't trust it |

Godot executable: `/c/Program Files/Godot/Godot.exe`. Reference photos: `G:\Pictures\traitdeck reference\`. They are iPhone HEIC files; convert them with Windows WIC via PowerShell, because ffmpeg fails on them.

## 4. Gotchas learned the hard way

- **Keyboard input:** focus moves with `ui_left/right/up/down` (arrows + WASD). "Back" is its own action, `back` (Backspace, Esc), and `pause` is Esc. Never put Backspace in `ui_cancel`: text fields read that first and stop editing instead of deleting. Screens that ask something (cards, quiz, reflection) start with nothing chosen on purpose; see `scenes/ui/key_nav.gd`. `test_keyboard.gd` plays through them.
- **Controller input:** the `InputDevice` autoload (`input_device.gd`) knows whether keys, mouse or a controller was used last; ask it for button names, never write "Enter" in a hint. A held stick sends events non-stop, so screens that read directions themselves must use `KeyNav.direction()`, which counts one step per push. `test_controller.gd` uses simulated input.
- **Inventory button:** action `inventory` (I, Triangle / Y). `GameHUD._input` takes all keys while the fan is open and sets `player.browsing`, which is separate from `input_enabled` because the story switches that one.
- **Controller freeze:** Godot 4.5 to 4.7 hangs forever when some wireless pads (8BitDo, GameSir) disconnect: SDL's `SDL_PrivateJoystickForceRecentering` loops a `Uint8` up to 256 buttons (godotengine/godot#115667). Only 4.8 has the fix; no script can stop it. The user chose to stay on 4.6.1 (2026-12-25), so testers switch pads off.
- **Quit crash:** a coroutine still waiting at quit must not hold script-class-typed locals or a `PackedScene`. Return a `Signal` to await instead, and keep popups untyped. `_cutscene()`, `ItemPopup.choice()` and the quiz all follow this. The same crash came from the "Tip" locals sitting inside `_walk_path`, so quitting during any scripted move crashed; they now live in `_tip()`. If a test exits 139 after all its checks pass, look for this first.
- **Tests:**
  - Run the suites one at a time, or give each its own `APPDATA` folder holding a copy of `Godot/app_userdata/TraitDeck/traitdeck_save.db` (checked with 4 at once). Most share `user://traitdeck_save.db`, so parallel runs lock each other out ("Out of bounds get index '0'" at startup).
  - Lambdas capture arrays by reference. Set `done[0] = false`; don't rebind `done = [false]`.
  - Referencing `CardUI` by name at the top of a test can fail to compile before the main scene loads. Check the script path instead.
  - Headless frames aren't 1/60 s, so time loops with `Time.get_ticks_msec()`.
- **Dev start:** title menu → type `riko` → DEV: CHAPTER SELECT, or set `DatabaseManager.dev_session = true` and `dev_start_step` before loading `main_scene` in a script.
- **Baking rewrites every room's `.tscn`.** Restore the ones you didn't change (`git checkout -- <room>`), if they had no other edits.
- **Don't leave a coroutine awaiting a tween on a node the room swap frees:** it never resumes and crashes Godot on quit. Use `tween_callback` (see `_line_moves_up`).
- **Navmesh:** collectibles and the ActiveWaypoint are excluded from the bake. POIs (even with hidden capsules) are baked, and `test_collision` requires that. Spawned cast actors aren't carved, so the player walks through them.
- **The player clamp** (`scenes/player.gd` ~line 107) only clamps to the navmesh while input is on and a real floor is found. This was the DEBUG chat's fix: during a room swap, the empty map returned (0, 0) and dropped the player inside seat blocks.
- **Scripted walks belong to the character doing them,** so they stop when the room is freed. This fixed red errors at the end of Act I Scene 1.
- **Reactive lighting** skips lamps whose node is out of the tree, because rooms are removed a frame before they're freed.
- **A full-playthrough bot** existed in the MAIN chat's scratchpad and isn't in the repo. To recreate it: load `main_scene`, auto-advance cutscenes, play the first card each step, click Yes on popups, press the first quiz tile, satisfy gates (add `plastic_dish`, emit `TelemetryTracker.poi_interacted("old_noticeboard")`), and check that `ResultsUI` appears.

## 5. Where each line of work stands

### L2 scene-by-scene layout (the Assets chat's main job, ongoing)

The user annotates a plan per scene, and Claude lays the room out to match and scripts the scene. Done, merged into `main`, and signed off on 2026-12-25 after the user's full playthrough:

| Scene | Room | Choices | Commit |
|---|---|---|---|
| Act I-1 Mahallah Office | `mo_office` | 1–2 (queue scripted) | `6c98f7d` |
| Act I-2/3 Room 304 | `mahallah_room` | 3–4 | `5611668` |
| Act I-4 Mahallah Cafe | `cafe` | 5 | `29945b1` |
| Act I-5 Musolla | `musolla` | 6–7 (claps) | `cb1a602` |
| Act II-1 plaza, left side of SHAS | `left_side_mosque` | walk, Haris's tree lean | `4e1e242` |
| Act II-1 part 2 SHAS prayer hall | `shas_prayer_hall` | 8–9 (seated rows, close-ups) | `5b7a3d5`, merge `a6c26b2` |

Act II-2, the Queue Cutter (`shas_foyer`, choice 10), was built on 2026-12-22, and Act II-3 (safety briefing `kulliyyah_hall` 11, kitten `mosque_walkway` 12) Act II-4 (silent tremors, `kulliyyah_hall` 13), Act II-5 (lost freshman, `kulliyyah_courtyard` 14) and Act III-1 (rain collapse, `rain_corridor` 15: `qte_moves`, `call_moves`, `gait`, the arrow is a decoy and the trigger sits halfway) on 2026-12-23. All committed in `35af57c`. Act III-2 (clinic, `iium_clinic` 16) followed on 2026-12-23, committed in `0acbda6`: `["Fade", "out"/"in"]` drains the colour, `closing` plays after any card, the bed is `assets/props/clinic_bed.glb` (hidden until the fade). Clinic staff and patients are `seated_student.gd` nodes in the room scene; its `pose` picks the clip they hold. Act III-3 (Bai'ah, `shas_prayer_hall` 17), same day, committed in `0acbda6`: `rows` takes `"stand": clip`, `["Rows", clip]` poses the whole hall, `["Pan", ...]` drifts a close-up. Act III-4 (epilogue, `behind_masjid_courtyard` 18), same day, committed in `0acbda6`: camera mode `"Follow"` walks behind the player, `["Turn", who, yaw, seconds]`, mood `"sunset"`, `shots.start` can drift, `DressCode` skips `BoothRep*` nodes, and the HUD stays off once Haris is found. Booths, students and name signs are hand-placed in the `.tscn`.

**Staging pass, 2026-12-23 (merged into `main`):** Act I and Act II-1 were restaged with new shots and acting; steps 10 and 11 were improved; the rest were replayed and left alone. What changed in the scripting (the `story.gd` header has the details):
- New step keys: `props`, `opening`, `gait`. `midway` is now `{"trigger", "moves"}`. The `claps` and `stay` keys are gone; use `["Claps", who, times]` inside moves.
- New moves: `["At", who, pos, yaw]` puts someone in place for a cut, `["Gait", who, "_x"]` changes what they carry.
- Each step starts empty-handed: the loader resets the player's `gait` to the step's own `gait` (or none).
- Using an item always uses it up (offers, POI prompts, bag cards, the gate's `need` and `skip_if`). The `consume` and `consume_item` flags are gone.
- `UsrahCircle1`-`5` in `musolla.tscn` (`scenes/usrah_circle.gd`) are the background circles. Mahallah office and musolla are brothers only; `crowd_student_b` and `crowd_cluster` contain girls.
- `["Reply"]` must be a top-level entry in a phase. Inside `Seq` it isn't found, and the bubble plays twice.
- `stand_sad` is `stand_droop` without the phone. Check `PHONE_CLIPS` before picking a clip.
- Heads are about 0.4 m in radius, so put over-the-shoulder cameras well to the side.
- `mahallah_room` has a front wall that `mahallah_room.gd` shows in full only while a shot is inside the room.

**Next:** every scene has had its first layout pass. The user signed them off on 2026-12-25 and will report changes as they spot them. What is left is the gaps below.

Known gaps:
- There's only one model for female students (in tudung).
- The queue cutter, stranger and usrah circle reuse `crowd_student_*`.

### Features (the MAIN chat)

**Done, signed off 2026-12-25** (audio too; the few open Assets items are in FEATURES.md):
- Phases 0–6: WASD, onboarding/consent/demographics, end-of-act reflection, UI theme, interiors camera, the new storyline, voice.
- L1 story synced to doc section 4 (`9a90c31`).
- L3 lighting.
- L5 collision.
- L6 AA.
- L7 settings.
- L8 NPC reply bubbles.
- L9 item-to-hand flight (`d64ba2f`).
- The black-screen quiz for the post-crisis reflection, item 115 (`3d6b96e`).

**Not started:**
- **L4**, a hidden standard BFPT questionnaire on the start menu. Planned for after the game is finished.
- **L10**, one aggregate crowd model for big scenes like the Bai'ah. `crowd_cluster.glb` exists but is small. The prayer hall rows currently seat individual characters.
- **L11**, the animations from the doc's notes, listed in FEATURES.md. Many have since been done per scene by the Assets chat. Tick those off as you confirm them.

### HUD/UI chat (2026-11-24, finished)

- Built the cozy HUD (`ec761a1`): the clock/chapter/objective card, the typed monologue bubble, a live pixel portrait of the player, and the item deck that fans on hover.
- `STORY_BEATS` from that chat later moved into `beat` in `story.gd`.
- Nothing open beyond the FEATURES.md review items.

### DEBUG chat (2026-11-24, finished)

- Fixed the player being dropped behind the ICC seats on room change (the player clamp, §4).
- Unused rooms, first-version models, removed items and old card art were deleted on 2026-12-25 (`git log --diff-filter=D` finds them). `assets/cafe.glb`, `mo_office.glb` and `musolla.glb` look unused but `art/src/build_rooms.py` reads them.
- Nothing open.

## 6. Open questions and review items for the user

The full list is in FEATURES.md → **Waiting on you**. The big ones:
- **Text:** onboarding text still has `[RESEARCHER: …]` placeholders. The rest of the text is signed off (2026-12-25), including the credit line.
- **Scoring:** the event weights and QTE timing were approved on 2026-12-25 (SCORING.md §2). Agreeableness and Conscientiousness card values run high; the plan is per-trait cut-offs from pilot data (SCORING.md §6).
- **Study validity:** the "explore brightens the room" and "interactables glow" lighting may nudge the Open-Mindedness telemetry. Switches for both are documented.
- **By hand:** the user has played it start to finish and signed off the check list (2026-12-25).

## 7. How to start

1. Read FEATURES.md (Current phase, Waiting on you).
2. Run `git status` and `git log -5`. Confirm the Godot editor state before any headless run.
3. Ask the user which scene or feature is next, or take "Next" from §5 if they say "continue".
4. Before finishing a piece of work:
   - run the full suite (`for t in tests/test_*.gd`), and check the scene in game with a screenshot script when it's visual;
   - update FEATURES.md;
   - say plainly what was and wasn't checked.
