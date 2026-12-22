# TraitDeck — Feature Tracker

Updated by Claude after each work session. Last update: 2026-12-22.

**Legend**
- ✅ Done: implemented, tested and committed, nothing left for you
- 🟡 Needs you: built (and maybe committed), but waiting on your review, text, assets or a decision
- 🔧 In progress
- ⬜ Not started

Committing does not clear a 🟡. Items stay in **Waiting on you** until you sign them off.

## Phases

**Current phase: L2 scene-by-scene layout. Act I (office, Room 304, cafe, musolla) and Act II-1 (plaza, then the prayer hall for Choices 8 and 9) are laid out from your annotated plans and merged into `main` (`a6c26b2`, 2026-12-22), all waiting for your review. Everything is committed and pushed. Handoff for the next model: [HANDOFF.md](HANDOFF.md).** Next up: the Queue Cutter (Act II-2, `shas_foyer`), then Act II-3 to the epilogue in story order, your room reviews, then L10–L11

| Phase | Covers | Built | Committed | Still needs you |
|-------|--------|-------|-----------|-----------------|
| 0 | WASD + E-to-interact | ✅ | `4dbb403` | Check the feel by hand |
| 1 | Pre-game flow: info, consent, demographics, contact (#1, #6, #7) | ✅ | `7ea55bb` | 🟡 DRAFT text, researcher details, field list |
| 2 | Post-chapter evaluation (#3) + title menu | ✅ | `7ea55bb` | 🟡 DRAFT questions, weight, version/credit text |
| 3 | UI/UX cleanup (#2) + monochrome #FFF9EC theme | ✅ | `7ea55bb` | 🟡 Check it by eye |
| 4 | Animal Crossing-style interiors (#8) | ✅ | see log | 🟡 Check the camera feel by hand; which rooms count as indoor |
| 5 | New storyline + competing-values cards (3–4 cards, multi-trait) + cutscenes (#4) | ✅ | `6a48121` | 🟡 Story text, card order, dropped rooms (see below) |
| 6 | Voice narration: line-ID playback + placeholder TTS (#5) | ✅ | `4db8bb5` | 🟡 Record real audio; check the TTS placeholder voices |
| Later | L1–L11 (see **Later** below): story sync, level design, lighting, collision, AA, settings, NPC replies, bag-card flight done or in review; L2 layout in progress; L4, L10, L11 not started | 🔧 | see Later | L2 annotated plans for Act II-2 onward |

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
- [ ] Cutscenes are dialogue with letterbox bars over the room. Since 2026-12-19 the laid-out scenes also act out each card (walks, sitting, claps, close-up camera shots; story keys `moves`, `arrive`, `shots`, `claps`, `midway`)
- [ ] Sports centre room is no longer used (the new story has no scene there); icc_outside is no longer used either (Act II opens on `left_side_mosque`)
- [ ] Doc says "cat_food" for the kitten card; the game uses the existing `cat_treats` pickup
- [ ] The safety-briefing card "write down the hotline" gives you an OSEM Hotline Note, which changes the Thursday rain cutscene

**Check by hand / by eye**
- [ ] Camera tweaks for the interiors (you'll do these later)
- [ ] Indoor camera feel: tilt 52°, FOV 32°, distance 14–30 m (`interior_*` on the Camera3D in `main_scene.tscn`)
- [ ] Which rooms count as indoor. Cafe and shas_foyer are open-air in the art, so they keep the outdoor camera
- [ ] mahallah_room: a few tidy-task clutter pieces sit just past the front floor edge (may be gone: the tidy items moved into your compartment on 2026-12-18)
- [ ] **SHAS Main Prayer Hall (Act II-1 part 2, Choices 8 and 9), 2026-12-22.** Following your annotated plan: the big arches and the chandelier are gone (pillars kept), and so is the exhibition board you could inspect. The front three rows are empty; behind them, every other row is filled with freshmen sitting on the carpet facing the qibla, brothers left of the aisle and sisters right, all in white shirts, black ties and black trousers or skirts. The centre aisle stays clear. Choice 8 (rows half full): you come in at the back with Haris following, walk to your spot, you both sit, the facilitator walks down the aisle to your row, and the cards play in close-up: A, you take half his stack and hand brochures out down the aisle row by row; B, he hands you a few and you pass them round while seated; C, you turn to Haris (the wet wipes offer first, if you have them); D, head down over your phone. Choice 9: a fade to black, then you come back in at the entrance to a full hall, with a stranger in your spot beside Haris and one free place in the row behind. A, he gets up and moves a row forward and you sit by your bag; B, he shifts over and you squeeze in; C, you wave to Haris and take the free place behind; D, you shuffle on the spot, look around, then take it. Checked in the real game (the rows both times, the walk-in and sit, the facilitator's walk, cards A, B and D of Choice 8, and Choice 9's setup); the brochures are not shown as a prop, and there is only one sister model, so the girls' side looks alike
- [ ] **Left side of SHAS Mosque (Act II-1, first part), 2026-12-21.** Following your annotated plan: you can only walk the central strip between the trees, from the bottom of the plaza up to the mosque doors, where the objective now sits. Students stand in groups outside the strip: five by the back-left tree, three back-right, two and three on the left, and one alone at the front right. The group of five inside the strip (right of centre) is the one you can talk to ("Group of Freshmen"). You start at the bottom with Haris beside you, and he walks with you, a little behind on your left (story key `follow`). Halfway up, crossing the line between the two middle trees stops you: Haris stumbles to the left tree's planter and leans there panting, you step up beside him, and the camera moves in low in front of him with you at the edge of the frame while the doc's lines play (story key `midway`, new lean animation). Then the camera goes back, you have control again, and Haris falls in beside you. Checked in the real game (the start, Haris following, the close-up, getting control back); the lean is a whole-body tilt with one arm propped out, since the planter keeps him about a metre from the trunk. Everyone in this scene, you included, wears a white long-sleeve shirt, black trousers (black skirts for the students in tudung) and a black tie (story key `dress`); you change back for the next scene
- [ ] **Mahallah Musolla (Act I-5), 2026-12-21.** Following your annotated plan and the updated doc: the glass-front cabinet moved to the back-left corner, an imam's prayer mat lies at the front in its old place, the three pillars are evenly spaced across the hall, and the two standing fans and the rehal are gone. The CELPAD table stands against the front wall with the campus map on top. You now start by the front-right corner. The intro and Choice 6 lines follow the doc's new wording (inside the musolla hall). After Choice 6, the screen blinks to black and back, you stay where you were, and Choice 7 starts on its own (story keys `stay` and `auto`). In Choice 7, every answer ends with the circle clapping to your Mixkit one-clap sound (`sounds/sfx/clap.wav`, story key `claps`): A, everyone claps in sync; B, Haris claps your beat first and the circle joins; C, two short clean rounds; D, the facilitator claps twice, then everyone claps last year's chant. Characters got a clapping animation. While doing this I found the sitting pose from the cafe swung the right leg backward; both legs now go forward. Checked in the real game (the start view, that you stay put through the fade, and card B's claps up close); cards A, C and D were not run
- [ ] **Mahallah Cafe (Act I-4), 2026-12-19.** Following your annotated plan: the pillar and the student group in the middle are gone, and Pak Cik's drink stall is now a U-shaped island counter in the middle with him behind it. The hedges moved to your three spots (one long hedge at the back, one between the pillars on each side); the old green table under the left hedge is gone. The snack cart moved to the left wall, turned to face the room. The cat food sits by the right arches. The two solid canopy boards you hid in the editor are now gone from the model, leaving the open slats. Haris stands south of the stall under the objective arrow; press E on him ("Talk") to start Choice 5. Three new tables were added at your pink marks. Your three marked tables hold four seated students each, and each is a "Talk" group of dining freshmen (the existing one keeps its choice prompt). The corner table seats two seniors. I also seated students at the other four tables so the cafe looks packed; they aren't interactable. After the card (story key `moves`): A, you and Haris take the corner table's two free stools; B, the two seniors leave by the south exit, then you both sit there; C, you and Haris walk out along your yellow path; D, you walk out alone and Haris stays. The cafe camera now follows you from above like the indoor rooms, but keeps the grass and sky (`outdoor` room flag). Students sit with a new sitting pose. Checked in the real game (start view, cards B and C, and a close-up of the seated pose); cards A and D, and the Talk press, were not run
- [ ] **Mahallah Office (Act I-1), 2026-12-19.** Following your two annotated plans: the freshman group and the objective arrow moved to the right, and Choice 1 now starts only when you press E ("Talk") on the group (story key `talk`). The highlighter pen sits on the parcel trolley. The international student moved to the bottom left. A new chatting group stands at the top left; each Talk shows the next of three filler lines (`|`-separated `line`). The standing fan is gone, and a fire extinguisher with a wall sign stands against the right wall. Choice 2 is now scripted (`auto`): the five freshmen queue at the facilitator's desk with you behind them, each is served in turn and walks out of the exit doors, and you shuffle up until you reach the facilitator (story key `queue`). The camera keeps to your drawn region. Choice 1's closing line was shortened to "You join the queue behind them." because the queue now plays on screen. Checked by running the real game flow and taking screenshots; Choice 1's Talk press was not tried by hand. The chatting group also counts as an optional NPC for scoring
- [ ] **Room 304 layout (Act I-2 and I-3), 2026-12-18.** Following your annotated plan, on top of your furniture moves: adapter on the top-left desk, wet wipes on the left desk; books on the floor, stationery, luggage and backpack (on your bed) all in your compartment and tidying onto your desk or beside your bed; new whiteboard model on the right wall; arrow on your bed. Scene 3 is now scripted (`"auto"`): you and Haris stand at your desk with his new laptop model, and the camera frames only your compartment (story keys `view`, `spawn`, `place`). Desks now have a collision top so pickups rest on them. The desk lamp and mugs that floated where the old desks were moved onto the new desks. The bed objective text moved to Scene 2; Scene 3's is "Watch the online briefings with Haris". Not checked by playing through; on a wide screen the Scene 3 shot shows a little more than your red box
- [ ] Collision feel (L5): the player keeps 0.3 m from props (`NAV_AGENT_RADIUS` in `scenes/mahallah_room.gd`), so the big chibi head can overlap a furniture edge. 0.5 m matched the body capsule but closed the gaps between beds and wardrobes
- [ ] icc_inside (L2): its walkable area is a hand-drawn 0.4 m lane along the balcony aisle, so it isn't re-baked (`bake_navmesh = false`). The crowd stands in that lane and the collectible is past it, so the crowd still can't block you. Needs a wider aisle or a moved crowd
- [ ] Reactive lighting (L3): check the feel. Older rooms' own fixed suns now hand their direction to the reactive sun and switch off, so every room reacts the same way
- [ ] Rooms brighten as you explore (L3). This rewards exploring, which Open-Mindedness measures (exploration ratio), so it could nudge that score. Set `EXPLORE_START` to 1.0 in `scenes/reactive_lighting.gd` to switch it off for the study
- [ ] Interactables light up when you're near (L3), which makes hidden collectibles easier to spot. Same concern; set the 0.6 glow strength in `_process()` of `scenes/reactive_lighting.gd` to 0 to switch it off
- [ ] Story update (L1, from the doc's section 4): read through `scenes/story.gd` and the cards in `data/seed.json`. Choices 5, 10–16 and the post-crisis reflection have new card text and trait values; choices 13 and 16 gained a bag card (electrolyte sachet, ORS packets). Every reply in the doc is now an NPC speech bubble (`RESPONSES`); narration-only outcomes (e.g. "polite nods around the circle") play as a short cutscene for that card only
- [ ] Post-crisis reflection ("what hit you hardest?", item 115): answered over a black screen as four coloured multiple-choice tiles (Kahoot style: red ▲, blue ◆, yellow ●, green ■) instead of cards. The rain keeps playing underneath. Turn it on for any step with `"quiz": true` in `scenes/story.gd`; the screen is `scenes/ui/quiz_ui.gd`. Tiles follow the shuffled card order, so the colour doesn't give the answer away
- [ ] Item-to-hand animation (L9): check the timing and the sparkle. Two bag cards fly one after another, so a hand with both adds about 3 s before you can play
- [ ] Item prompts at a POI (3-pin adapter, highlighter whiteboard): "Leave It" no longer counts as an answer. You keep the item, nothing is scored, and pressing E again reopens the prompt. Only handing the item over is final. The cafe freshmen prompt (no item needed) still counts either answer, once
- [ ] Items now sit where the doc puts them: 3-pin adapter → Room 304 desk; electrolyte sachet → SHAS foyer; plastic dish → mosque walkway; umbrella → Kulliyyah courtyard; flashlight & whistle → rain corridor; ORS packets → clinic. Removed (not in the doc): dextrose tablets/lozenges, pocket notebook, Ta'aruf lapel pin, club handbook. Every remaining collectible is used by a card, a POI or an offer (see SCORING.md J/K)
- [ ] New item uses: Room 304 whiteboard (highlighter), musolla charger student (adapter), wet wipes offer after brochure card C, umbrella prompt at the start of the storm. Kitten feeding cards send you to find the plastic dish first if you don't have it; without the hotline note, after the QTE you search the corridor noticeboard for the number
- [ ] Characters the doc needs but the rooms didn't have (Haris outside Room 304, the usrah circle, the stranger, the queue cutter, the doctor) are added per step by `cast` in `scenes/story.gd`, placed next to the objective marker. Placeholders: they stand still, the player can walk through them, and the doctor uses the male facilitator model. Proper spots come with L2
- [ ] Act II scene 4 (tremors) and the Bai'ah now start straight away with no walk, as the doc says; the Act I scene 3 briefing starts when you reach the bed marker
- [ ] Kept from before although the doc doesn't mention them: the MO office international student, cafe pakcik drink stall, prayer hall exhibition board, foyer facilitator and prayer-times board, walkway sign and kitten, Kulliyyah directory, clinic queue screen. Say if any should go
- [ ] Settings menu (L7): check the layout and the defaults. Brightness runs 0.5–1.5; post-processing only switches glow, since fog and colour grading carry story moods and the lighting formulas
- [ ] After rearranging a room in L2, re-run `tools/bake_navmeshes.gd` and widen `walk_bounds` in the Inspector if the walkable area grows
- [ ] **L2 rooms (2026-12-18): walk through each one.** Renders in `docs/l2_review/`. Built from your photos: left side of SHAS (plaza, planters, stained-glass entrance), SHAS prayer hall (red carpet, white pillars and arches, mihrab, minbar, mezzanines), Kulliyyah hall (wooden floor, acoustic panels, projector, blue chairs), courtyard behind SHAS (club stall tents), plus remodels of the MO office lobby, cafe food court, musolla, SHAS foyer, shaded walkway, Kulliyyah courtyard (ECONS/CELPAD), back corridor (red-post zinc walkway ending at the ECONS pipe tunnel) and clinic
- [x] **Stairs text for Act II-1.** Rewritten in the doc by you on 2026-12-18; `scenes/story.gd` and the Card C text in `data/seed.json` now match (plaza walk, Haris leans on a shade tree, "heat just hits different"). You had already fixed the doc's Act II summary and Symptom #1. On 2026-12-18 Claude also changed the doc's "the stairs on Monday morning" to "the plaza tree", the Bai'ah meeting spot from "the foot of the SHAS Mosque stairs" to "the courtyard behind SHAS Mosque", and "white on the rail" to "white against the bark" (doc and game)
- [ ] SHAS domes are teal in the new rooms (as in your photos), not the terracotta of the old art brief. The prayer-hall exhibition board's line still says "copper domes" (`scenes/shas_prayer_hall.tscn`)
- [ ] Nodes moved to fit the new layouts: rain corridor spawn, waypoint, flashlight, noticeboard and the collapse pair (now inside the covered path); Kulliyyah umbrella (by a walkway pillar); MO office noticeboard POI (on the cork boards by the wall); musolla charger student (at the wall outlet)
- [ ] Musolla gained six fluorescent wall fittings (not in the photos) so the "lamps glow as you walk up" lighting still has lamps there
- [ ] `icc_inside` and `icc_outside` are no longer used by the story (like `sports_centre`). CELPAD exam halls (#4) still uses the musolla, since there were no photos
- [ ] The collapsed student in the rain corridor still reads mostly as a tudung on the ground (lying pose)
- [ ] Movement feel: speed 5, reach 1.6 m for E
- [ ] The new theme on every screen
- [ ] Reflection screen appears at the act boundaries in a full playthrough
- [ ] Play the new story start to finish (an automated run reaches the results screen; a human pass is still needed)
- [ ] Long card texts shrink to fit the card face; check they stay readable

**Assets**
- [ ] Character models the new story needs: a doctor (the clinic uses the male facilitator for now), and the queue cutter / stranger / usrah circle (they reuse `crowd_student_*`)
- [ ] Ambience replaced with your recordings (`sounds/ambience/wind.mp3`, `rain.mp3`, `birds.mp3`, `chatter.mp3`; the old `.wav` placeholders are gone). Listen in each room and check the mix: the per-room volumes in `ROOMS` in `scenes/ambience.gd` were tuned for the placeholders, so a layer may now be too loud or too quiet. To swap one again, save over the `.mp3` with the same name; it loops automatically

  | Ambience (`sounds/ambience/`) | Where it plays |
  |---|---|
  | `wind.mp3` | Left side of SHAS, mosque walkway, Kulliyyah courtyard, rain corridor, courtyard behind SHAS (quietly), every storm scene |
  | `rain.mp3` | Rain corridor and storm scenes (Act III) |
  | `birds.mp3` | Mahallah room (quietly, through the window), left side of SHAS, mosque walkway, Kulliyyah courtyard, courtyard behind SHAS |
  | `chatter.mp3` | MO office, cafe (loudest), SHAS prayer hall, Kulliyyah hall, SHAS foyer, musolla, Kulliyyah courtyard, left side of SHAS, courtyard behind SHAS, clinic |
  | (new rooms' levels) | Set by me in `ROOMS` in `scenes/ambience.gd`; listen and adjust |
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
| L1 | Extend story | 🟡 | Updated to the doc's section 4 (2026-12-18): cards, lines, NPC replies, POIs, item uses. Animations from the doc's notes are L11 |
| L2 | Fix level design | 🔧 | **Per-scene pass from your annotated plans** (room layout + scripted card outcomes): done for Act I-1 office `6c98f7d`, I-2/3 Room 304 `5611668`, I-4 cafe `29945b1`, I-5 musolla `cb1a602`, II-1 plaza `4e1e242`, II-1 prayer hall Choices 8–9 `5b7a3d5`/`a6c26b2`. Still to do: II-2 foyer (queue cutter), II-3 safety briefing + kitten walkway, II-4 tremors, II-5 Kulliyyah courtyard, III-1 rain corridor, III-2 clinic, III-3 Bai'ah, epilogue. First pass: built 2026-12-18 from your reference photos, in the Cozy Campus style (`art/src/batch.blend`). New rooms: `left_side_mosque`, `shas_prayer_hall`, `kulliyyah_hall`, `behind_masjid_courtyard` (`art/src/build_l2_rooms.py`, scenes from `art/src/l2_rooms_spec.py`). Remodelled: `mo_office`, `cafe`, `musolla`, `shas_foyer`, `mosque_walkway`, `kulliyyah_courtyard`, `rain_corridor`, `iium_clinic` (`art/src/build_l2_remodels.py`); each keeps its footprint and floor height. Story steps now use the new rooms; every walkable area re-baked; all test suites pass. In-engine renders: `docs/l2_review/`. See **Waiting on you** |
| L5 | Missing collision on some environment objects | ✅ | Props, NPCs, crowds and decor are now carved out of each room's walkable area by `tools/bake_navmeshes.gd` (re-run it after moving anything; don't use the editor's Bake button). Each room's `walk_bounds` keeps the player inside. `tests/test_collision.gd` checks every room |
| L3 | Reactive lighting | ✅ | `scenes/reactive_lighting.gd`: all five traits tint the light live (eases after each card), story moments (cutscene dim, QTE heartbeat and relief, storm lightning), lamps glow as you approach, interactables light up, rooms brighten as you explore. Formulas in [SCORING.md](SCORING.md) §4 |
| L4 | Hidden standard BFPT questionnaire on start menu | ⬜ | After the game is finished |
| L6 | Anti-aliasing (smooth jagged edges) | ✅ | `project.godot` → Rendering → Anti Aliasing: MSAA 3D 4× smooths object edges, SMAA cleans up the rest (thin legs, texture edges). Drop MSAA to 2× if a low-end lab PC struggles |
| L7 | Settings menu (title + pause) | ✅ | `settings.gd` (autoload, saved to `user://settings.cfg`) + `scenes/ui/settings_menu.gd`. Audio: master, dialogue & narration (Voice bus, also scales the speech fallback), ambient sounds (Ambience bus). Display: window mode, resolution (windowed only), anti-aliasing, post-processing (glow), brightness. Pause screen now sits above cutscenes so it can be clicked mid-cutscene, and narration pauses with it. `tests/test_settings.gd` |
| — | Crash on quit mid-cutscene | ✅ | Quitting (Quit Game or closing the window) while a cutscene was on screen crashed Godot on exit. Cause: the story coroutine left waiting held a loaded room scene and a script-typed cutscene variable, which Godot can't free safely at shutdown. `_cutscene()` now returns the signal to await, and rooms load in `_instance_room()`. Quitting during cutscenes, the QTE, reflections, popups, pause and settings all exit cleanly |
| L8 | NPC replies to played cards (speech bubbles) | 🟡 | Replies written from the doc in `Story.RESPONSES` (`scenes/story.gd`), keyed by card_id, `[speaker, text]` where speaker is the NPC's node name in the room or the step's `cast`. Shown in a bubble over that NPC (`scenes/ui/speech_bubble.gd`: no voice, closes after reading time or on E / Space / click), before the step's "post" cutscene. `tests/test_speech_bubble.gd` checks every reply points at a real card and a speaker that exists |
| L9 | Usable item flies from the bag to the hand | 🟡 | `scenes/ui/hand.gd` `_deal_from_bag()`: after the normal cards are dealt, each bag card's inventory card lifts out of the bag (bottom right), rises to the middle of the screen and grows, bursts into gold sparkles, then the answer card pops out of it and flies into the fan. The item is hidden from the bag while its card is in your hand and comes back once you play any card (`GameHUD.lend_items`). Timing constants `BAG_LIFT` / `BAG_RISE` / `BAG_HOLD` / `BAG_GAP` at the top of hand.gd. Tested in `tests/test_bag_cards.gd` |
| L10 | Big crowd as one model | ⬜ | One aggregate crowd mesh (many students in a single model, to save space) for big scenes: the Bai'ah in the prayer hall, the "sea of white" on the SHAS steps, the Act II prayer hall rows. `crowd_cluster.glb` is a small group today |
| L11 | Story animations from the doc's notes | 🔧 | Being done scene by scene with L2 (queue shuffle, cafe walks and sitting, musolla claps, Haris's tree lean, prayer-hall sitting, brochure hand-out, stranger moving/scooting). Tick these off as each is confirmed. From the doc: freshmen walk into the queue and the queue shuffles forward; facilitator slides the key; Haris's bedsheet tangle then sitting on his bed; sit/fade on the Room 304 bed; nodding/typing at the laptop; Haris's walk-up at the cafe and the four ending walks; plate of nasi goreng in hand; charger student's plug loop and happy wave; usrah mic pass, head turns, nods and claps; brochure pick-up/hand-out; stranger stepping aside or scooting over; player walking off to the back row; queue cutter retreating; player pulling Haris back half a step; walking away from the kitten or kneeling by the dish; Haris's tremor idle; walking off with the lost freshman; Haris following beside you in the rain; umbrella canopy; ambulance light sweep (no medics); black-and-white fade and moving to Haris's bed at the clinic; close-up camera at the Bai'ah |

## Locations (L2, from your reference photos)

Every place the story visits, in play order. Updated 2026-12-18 from your location changes; the story doc's `Location:` lines were updated to match. Reference photos: `G:\Pictures\traitdeck reference\`. ★ = no reference photos yet. "Room" is the scene the story uses once L2 is done.

| # | Location | Scenes in the story | Room | What's in it |
|---|---|---|---|---|
| 1 | Mahallah registration office (queue, shade tent, counter) | Act I-1 | `mo_office` (remodel from photos) | Queue of freshmen, facilitator's counter, noticeboard, highlighter on a side desk |
| 2 | Mahallah Room 304, Block C third floor (kept as is) | Act I-2, I-3 | `mahallah_room` (re-laid out 2026-12-18 from your annotated plan) | Haris, tidy-up spots, compartment whiteboard, desk drawer (adapter), pantry cabinet (wet wipes), bed |
| 3 | Mahallah Cafe (drink stall, string lights, food stalls, convenience kiosk, outdoor stone bench under walkway trees) | Act I-4 | `cafe` (remodel from photos) | Dining freshmen, drink stall, kiosk snack shelf (cat food) |
| 4 | ★ CELPAD exam halls | Act I-5 (mentioned) | `musolla` (stand-in, no photos) | Empty CELPAD table (campus map) |
| 5 | Mahallah Musolla + courtyard (usrah circles, wall outlet) | Act I-5 | `musolla` (remodel from photos) | Usrah circle, charger student at the outlet |
| 6 | Left side of SHAS Mosque: open paved plaza, planters, slender trees, lamp posts (was the grand stone staircase) | Act II-1 opening | `left_side_mosque` (new) | Haris stopping to catch his breath |
| 7 | SHAS Mosque Main Prayer Hall (red carpet rows, white pillars and arches, mezzanine) | Act II-1, III-3 (Bai'ah) | `shas_prayer_hall` (new, replaces `icc_inside`) | Seated rows (brothers left, sisters right), your spot, brochure aisle, the taken seat. Exhibition board, arches and chandelier removed 2026-12-22 |
| 8 | Kulliyyah hall (was the safety briefing hall) | Act II-3 | `kulliyyah_hall` (new, replaces `icc_inside`) | Presenter's slides |
| 9 | Kulliyyah hall (was the Main Auditorium): flat wooden floor, beige acoustic panels, projector screen, rows of blue chairs | Act II-4 | `kulliyyah_hall` (new) | Seated with Haris |
| 10 | SHAS Mosque foyer (registration line between pillars, refreshment / water dispenser table) | Act II-2 | `shas_foyer` (remodel from photos) | Queue, queue cutter, electrolyte sachet by the dispenser |
| 11 | Shaded mosque walkway (bushes, railing, bench) | Act II-3 | `mosque_walkway` (remodel from photos) | Kitten under the railing, plastic dish by the bench |
| 12 | Kulliyyah courtyard (ECONS or CELPAD): octagonal planters, gazebo, arcade, lawns | Act II-5 | `kulliyyah_courtyard` (remodel from photos) | Lost freshman, umbrella by a pillar |
| 13 | Back-corridor rain path (can be the ECONS tunnel): red-post zinc walkway, concrete pipe tunnel, hedges on stone banks | Act III-1 | `rain_corridor` (remodel from photos) | Collapse spot, noticeboard (hotline), flashlight & whistle |
| 14 | IIUM (Sejahtera) Clinic waiting room (consultation door, dispenser counter, treatment bed) | Act III-2 | `iium_clinic` (remodel from photos) | Doctor, Haris on the bed, ORS packets |
| 15 | Courtyard behind SHAS Mosque with club stall tents (was the SHAS foyer → CELPAD → IRK hallway walk) | Act III-4 (epilogue) | `behind_masjid_courtyard` (new, replaces `shas_foyer`) | Haris waiting at the far end |

**Act II-1 now crosses the plaza** (rewritten 2026-12-18). The doc and game no longer mention the mosque stairs; the remaining "stairs" lines are the hostel stairs in Act I.

## Already in the game

| Feature | Status | Notes |
|---------|--------|-------|
| WASD movement, E-to-interact, Pick Up / Leave It popup | 🟡 | Committed `4dbb403`. Check the feel by hand |
| Chapter title transitions | 🟡 | Titles are DRAFT text |
| Ambience and SFX | 🟡 | Placeholder sounds |
| Stealth telemetry and scoring | ✅ | |
| Item descriptions in popup | 🟡 | DRAFT flavour text |
