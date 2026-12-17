# TraitDeck — Feature Tracker

Updated by Claude after each work session. Last update: 2026-12-16.

**Legend**
- ✅ Done: implemented, tested and committed, nothing left for you
- 🟡 Needs you: built (and maybe committed), but waiting on your review, text, assets or a decision
- 🔧 In progress
- ⬜ Not started

Committing does not clear a 🟡. Items stay in **Waiting on you** until you sign them off.

## Phases

**Current phase: L6 anti-aliasing + L7 settings menu committed, waiting for your review. Your ambience and footstep recordings are in, and the L8 NPC reply bubbles framework is built (all uncommitted).** Next up: L2 level design (after your reference photos)

| Phase | Covers | Built | Committed | Still needs you |
|-------|--------|-------|-----------|-----------------|
| 0 | WASD + E-to-interact | ✅ | `4dbb403` | Check the feel by hand |
| 1 | Pre-game flow: info, consent, demographics, contact (#1, #6, #7) | ✅ | `7ea55bb` | 🟡 DRAFT text, researcher details, field list |
| 2 | Post-chapter evaluation (#3) + title menu | ✅ | `7ea55bb` | 🟡 DRAFT questions, weight, version/credit text |
| 3 | UI/UX cleanup (#2) + monochrome #FFF9EC theme | ✅ | `7ea55bb` | 🟡 Check it by eye |
| 4 | Animal Crossing-style interiors (#8) | ✅ | see log | 🟡 Check the camera feel by hand; which rooms count as indoor |
| 5 | New storyline + competing-values cards (3–4 cards, multi-trait) + cutscenes (#4) | ✅ | `6a48121` | 🟡 Story text, card order, dropped rooms (see below) |
| 6 | Voice narration: line-ID playback + placeholder TTS (#5) | ✅ | `4db8bb5` | 🟡 Record real audio; check the TTS placeholder voices |
| Later | Story, level design, reactive lighting, BFPT questionnaire (L1–L4) | ⬜ | | After the game is finished |

## Waiting on you

Things already built where the final say is yours. Tick them off here (or tell me) when done.

**Text (you're writing the story; these will change)**
- [ ] Onboarding pages: study info, consent, "Before You Begin" (`PAGES` in `scenes/ui/onboarding.gd`). Placeholders: `[RESEARCHER: duration]`, `[RESEARCHER: name and email]`, `[RESEARCHER: confirm age requirement]`. Wording should match your ethics approval
- [ ] Reflection questions and their 1 / 5 labels (`QUESTIONS` in `scenes/ui/chapter_eval.gd`)
- [ ] The whole flow now lives in `scenes/story.gd` (`STEPS`): room, choice, act title, mood, HUD clock/objective/monologue, and the cutscene lines (`intro`, `pre`, `after_qte`, `post`). The cutscene lines are drafted from your Google Doc. Please read them through
- [ ] Choice situation text (`context_text` in `data/seed.json` ITEM 101–117). I wrote these short versions from the doc's scene descriptions
- [ ] HUD dates now run Fri 18 Sep – Fri 25 Sep 2026 (from the doc)
- [ ] Results moments are now tied to specific cards (`MOMENTS` in `trait_profile.gd`, keyed by card id)
- [ ] Item descriptions in the Pick Up popup (`DESCRIPTIONS` in `inventory_manager.gd`)
- [ ] Title screen version label (`ver 0.1.0`) and credit line
- [ ] Results archetype names and summaries (`trait_profile.gd`)

**Weights and scoring (to be updated later)**
- Every scoring formula, its weight and where to change it: see [SCORING.md](SCORING.md)
- [ ] Agreeableness and Open-Mindedness card values are almost all 4–5, so neither can come out low from cards (SCORING.md §6)
- [ ] `CHAPTER_EVAL_WEIGHT` (1.0) in `scenes/session_manager.gd`: how much each reflection answer counts against in-game evidence
- [ ] Multi-domain card weights and QTE timing (see the deferred-items list)
- [ ] Card trait values in `data/seed.json` `CARD_EFFECT` come straight from the doc's per-card trait tags. Each tagged trait counts with weight 1

**Decisions**
- [ ] Demographic fields and options match your ethics form (`GENDERS`, `KULLIYYAHS`, `YEARS`, `NATIONALITIES` in `onboarding.gd`)
- [ ] Contact details: currently at least one of email/phone is required
- [x] Card order: shuffled for every choice (your call). The corner number is now the card's place in the hand, and each card_choice log records the order shown (`shown` in `metadata_json`)
- [ ] Cutscenes are dialogue with letterbox bars over the room, not animated character scenes
- [ ] Sports centre room is no longer used (the new story has no scene there); icc_outside is now only the Act II stairs cutscene
- [ ] Doc says "cat_food" for the kitten card; the game uses the existing `cat_treats` pickup
- [ ] The safety-briefing card "write down the hotline" gives you an OSEM Hotline Note, which changes the Thursday rain cutscene

**Check by hand / by eye**
- [ ] Camera tweaks for the interiors (you'll do these later)
- [ ] Indoor camera feel: tilt 52°, FOV 32°, distance 14–30 m (`interior_*` on the Camera3D in `main_scene.tscn`)
- [ ] Which rooms count as indoor. Cafe and shas_foyer are open-air in the art, so they keep the outdoor camera
- [ ] mahallah_room: a few tidy-task clutter pieces sit just past the front floor edge
- [ ] Collision feel (L5): the player keeps 0.3 m from props (`NAV_AGENT_RADIUS` in `scenes/mahallah_room.gd`), so the big chibi head can overlap a furniture edge. 0.5 m matched the body capsule but closed the gaps between beds and wardrobes
- [ ] icc_inside (L2): its walkable area is a hand-drawn 0.4 m lane along the balcony aisle, so it isn't re-baked (`bake_navmesh = false`). The crowd stands in that lane and the collectible is past it, so the crowd still can't block you. Needs a wider aisle or a moved crowd
- [ ] Reactive lighting (L3): check the feel. Older rooms' own fixed suns now hand their direction to the reactive sun and switch off, so every room reacts the same way
- [ ] Rooms brighten as you explore (L3). This rewards exploring, which Open-Mindedness measures (exploration ratio), so it could nudge that score. Set `EXPLORE_START` to 1.0 in `scenes/reactive_lighting.gd` to switch it off for the study
- [ ] Interactables light up when you're near (L3), which makes hidden collectibles easier to spot. Same concern; set the 0.6 glow strength in `_process()` of `scenes/reactive_lighting.gd` to 0 to switch it off
- [ ] NPC card replies (L8): write the replies in `RESPONSES` in `scenes/story.gd` (empty for now; the format and an example for Act I scene 1, card c "shared icebreaker" = card 1013, are in the comment above it). Card ids are item id × 10 + option (a=1 … d=4). Speakers must be NPC nodes already in that room, e.g. `Crowd`, `Facilitator`, `InternationalStudent` in the MO office; `Haris` only exists in the Mahallah room so far; a character missing from a room needs a node added there first (the test flags it)
- [ ] Settings menu (L7): check the layout and the defaults. Brightness runs 0.5–1.5; post-processing only switches glow, since fog and colour grading carry story moods and the lighting formulas
- [ ] After rearranging a room in L2, re-run `tools/bake_navmeshes.gd` and widen `walk_bounds` in the Inspector if the walkable area grows
- [ ] Movement feel: speed 5, reach 1.6 m for E
- [ ] The new theme on every screen
- [ ] Reflection screen appears at the act boundaries in a full playthrough
- [ ] Play the new story start to finish (an automated run reaches the results screen; a human pass is still needed)
- [ ] Long card texts shrink to fit the card face; check they stay readable

**Assets**
- [ ] Ambience replaced with your recordings (`sounds/ambience/wind.mp3`, `rain.mp3`, `birds.mp3`, `chatter.mp3`; the old `.wav` placeholders are gone). Listen in each room and check the mix: the per-room volumes in `ROOMS` in `scenes/ambience.gd` were tuned for the placeholders, so a layer may now be too loud or too quiet. To swap one again, save over the `.mp3` with the same name; it loops automatically

  | Ambience (`sounds/ambience/`) | Where it plays |
  |---|---|
  | `wind.mp3` | ICC outside, mosque walkway, sports centre, Kulliyyah courtyard, rain corridor, every storm scene |
  | `rain.mp3` | Rain corridor and storm scenes (Act III) |
  | `birds.mp3` | Mahallah room (quietly, through the window), ICC outside, mosque walkway, sports centre, Kulliyyah courtyard |
  | `chatter.mp3` | MO office, cafe (loudest), ICC inside, SHAS foyer, musolla, sports centre, Kulliyyah courtyard, clinic |
- [ ] Sound effects other than footsteps are still placeholders. To replace one, save the new file over the old one with the same name
- [ ] Footsteps: your `generic footsteps.mp3` is now `sounds/sfx/footstep.wav` (trimmed to 0.3 s and boosted 24 dB, since the recording peaked at -30 dB). It plays every 1.8 m (`STEP_M` in `scenes/player.gd`) with a slight random pitch per step; overall volume is `_step_sfx.volume_db` (-16 dB) in the same file

  | Sound effect | Used for |
  |---|---|
  | `sounds/sfx/pickup.wav` | Picking up an item |
  | `sounds/click.mp3` | Button clicks in menus |
  | `sounds/fizz.mp3` | Card effect |
  | `sounds/success.wav` | Completing a step |
  | `sounds/swipe.wav`, `sounds/swoosh.wav` | Moving cards in the hand |
- [ ] Voice recordings: every spoken line is listed in `sounds/voice/lines.csv` (re-export with `tools/export_voice_lines.gd`). Save each as `sounds/voice/<id>.ogg`; see `sounds/voice/README.md`. Until then the OS text-to-speech reads them
- [ ] What gets voiced: cutscene lines, the arrival monologue, and the choice situation + Haris line (narrator). Card options are not read aloud
- [ ] Placeholder TTS voices/pitch per speaker (`TTS_PITCH` in `voice.gd`), and whether voice should be on in study sessions (`Voice.enabled`; players can turn it down or off with the Dialogue & narration slider in Settings)

## Primary

| # | Feature | Status | Notes |
|---|---------|--------|-------|
| 1 | Pre-game flow: study info, privacy, no secondary use, consent, "be yourself" note, controls | 🟡 | Committed `7ea55bb`. Tested (24 checks). No tutorial on *what* to do; "Before You Begin" lists the controls only. Text is DRAFT |
| 2 | UI/UX cleanup | 🟡 | Committed `7ea55bb`. One monochrome palette from #FFF9EC (`scenes/ui/palette.gd`) and one shared theme (`game_theme.tres`). Restyled every screen; pause is now an overlay with a controls line; results is one panel ("Assesment" typo and dead Quit button fixed). Not recoloured: the 3D world, the logo, the item icons |
| 3 | Post-chapter evaluation (feelings → neuroticism) | 🟡 | Committed `7ea55bb`. Tested. After each Act: 3 questions, 1–5, logged as Negative Emotionality `chapter_eval` events. Questions and weight are yours to set |
| 4 | Scripted cutscenes | ✅ | Phase 5. Dialogue cutscenes from the doc, in `scenes/story.gd` |
| 5 | Voice narration and acting | ✅ | Phase 6. `voice.gd` autoload: plays `sounds/voice/<id>` recordings, else OS text-to-speech |
| 6 | Demographic questions, stored | 🟡 | Committed `7ea55bb`. Age, gender, kulliyyah, year, nationality → `PARTICIPANT` table. Check the field list |
| 7 | Email/phone for post-assessment contact | ✅ | Committed `7ea55bb`. Separate `CONTACT` table. No data export tool yet |
| 8 | Interior rooms like Animal Crossing: small-looking objects, camera never sees outside the room | 🟡 | Phase 4. Indoor rooms (`camera_mode = "Interior"`): mahallah_room, mo_office, musolla, iium_clinic, icc_inside. High, narrow camera (32° FOV, 52° tilt) that follows the player, pulled back to fit the room width so walls stay in frame and objects look small; dark backdrop instead of sky; everything outside the walls hidden; wall nearest the camera cut away. Rooms were not resized, so navmeshes and placements are unchanged. Outdoor rooms keep the old camera. Tested (`test_interior.gd`, 7 checks) |

## Extra requests

| Feature | Status | Notes |
|---------|--------|-------|
| Title menu in the style of the reference (press-any-key screen, side menu with sliding highlight bar) | 🟡 | Committed `7ea55bb`. Cream background, your logo and font. Version and credit text are placeholders |
| Dev mode skip ("DEV: SKIP TO GAME" on title menu) | ✅ | Committed `7ea55bb`. Debug builds only. Session saved as `DEV`. Export the participant build with "Export With Debug" off |

## Later

| # | Feature | Status | Notes |
|---|---------|--------|-------|
| L1 | Extend story | ⬜ | You're writing it now |
| L2 | Fix level design | ⬜ | |
| L5 | Missing collision on some environment objects | ✅ | Props, NPCs, crowds and decor are now carved out of each room's walkable area by `tools/bake_navmeshes.gd` (re-run it after moving anything; don't use the editor's Bake button). Each room's `walk_bounds` keeps the player inside. `tests/test_collision.gd` checks every room |
| L3 | Reactive lighting | ✅ | `scenes/reactive_lighting.gd`: all five traits tint the light live (eases after each card), story moments (cutscene dim, QTE heartbeat and relief, storm lightning), lamps glow as you approach, interactables light up, rooms brighten as you explore. Formulas in [SCORING.md](SCORING.md) §4 |
| L4 | Hidden standard BFPT questionnaire on start menu | ⬜ | After the game is finished |
| L6 | Anti-aliasing (smooth jagged edges) | ✅ | `project.godot` → Rendering → Anti Aliasing: MSAA 3D 4× smooths object edges, SMAA cleans up the rest (thin legs, texture edges). Drop MSAA to 2× if a low-end lab PC struggles |
| L7 | Settings menu (title + pause) | ✅ | `settings.gd` (autoload, saved to `user://settings.cfg`) + `scenes/ui/settings_menu.gd`. Audio: master, dialogue & narration (Voice bus, also scales the speech fallback), ambient sounds (Ambience bus). Display: window mode, resolution (windowed only), anti-aliasing, post-processing (glow), brightness. Pause screen now sits above cutscenes so it can be clicked mid-cutscene, and narration pauses with it. `tests/test_settings.gd` |
| — | Crash on quit mid-cutscene | ✅ | Quitting (Quit Game or closing the window) while a cutscene was on screen crashed Godot on exit. Cause: the story coroutine left waiting held a loaded room scene and a script-typed cutscene variable, which Godot can't free safely at shutdown. `_cutscene()` now returns the signal to await, and rooms load in `_instance_room()`. Quitting during cutscenes, the QTE, reflections, popups, pause and settings all exit cleanly |
| L8 | NPC replies to played cards (speech bubbles) | 🟡 | Framework done, replies not written. `Story.RESPONSES` in `scenes/story.gd` maps a card_id to lines `[speaker, text]`; speaker is the NPC's node name in that room. After the card slides away, each line shows in a bubble above that NPC (`scenes/ui/speech_bubble.gd`: no voice, closes after reading time or on E / Space / click), then the step's "post" cutscene plays. `tests/test_speech_bubble.gd` also checks every reply points at a real card and an NPC that exists in its room |

## Already in the game

| Feature | Status | Notes |
|---------|--------|-------|
| WASD movement, E-to-interact, Pick Up / Leave It popup | 🟡 | Committed `4dbb403`. Check the feel by hand |
| Chapter title transitions | 🟡 | Titles are DRAFT text |
| Ambience and SFX | 🟡 | Placeholder sounds |
| Stealth telemetry and scoring | ✅ | |
| Item descriptions in popup | 🟡 | DRAFT flavour text |
