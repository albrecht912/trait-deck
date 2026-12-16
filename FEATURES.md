# TraitDeck — Feature Tracker

Updated by Claude after each work session. Last update: 2026-12-16.

**Legend**
- ✅ Done: implemented and tested
- 🟡 Needs you: built, but waiting on your review, text, assets or a decision
- 🔧 In progress
- ⬜ Not started

## Phases

**Current phase: 3 done, waiting for your review.** Next up: Phase 4 (bigger interior rooms)

| Phase | Covers | Status |
|-------|--------|--------|
| 0 | Commit WASD + E-to-interact work | ✅ `4dbb403` |
| 1 | Pre-game flow: info, consent, demographics, contact (#1, #6, #7) | 🟡 Tested; DRAFT text needs you. Not committed |
| 2 | Post-chapter evaluation (#3) + title menu redesign | 🟡 Tested; DRAFT questions and weight need you. Not committed |
| 3 | UI/UX cleanup (#2) + monochrome #FFF9EC theme | 🟡 Tested and screenshot-checked. Not committed |
| 4 | Bigger interior rooms (#8) | ⬜ Before cutscenes, so camera moves and character marks are set in the final room sizes |
| 5 | Scripted cutscenes (#4) | ⬜ Needs your list of cutscene events |
| 6 | Voice narration: line-ID playback + placeholder TTS (#5) | ⬜ You supply real audio later |
| Later | Story, level design, reactive lighting, BFPT questionnaire (L1–L4) | ⬜ After the game is finished |

## Primary

| # | Feature | Status | Notes |
|---|---------|--------|-------|
| 1 | Pre-game flow: study info, privacy, no secondary use, consent, "be yourself" note (no tutorial) | 🟡 | Built and tested (`scenes/ui/onboarding.tscn`, 24 checks). All text is DRAFT and needs your/ethics wording, researcher name/email, duration, age requirement |
| 2 | UI/UX cleanup | 🟡 | Done in Phase 3. One monochrome palette built from #FFF9EC (`scenes/ui/palette.gd`) and one shared theme (`game_theme.tres`) for buttons, inputs, dropdowns, checkboxes, panels, bars. Restyled: title (cream background), onboarding, reflection, item popup, QTE, HUD, cards, chapter fade, pause (now an overlay panel; old click-to-move tutorial replaced by a controls line), results (one panel; "Assesment" typo fixed; Quit button now works). Not recoloured: the 3D world, the logo and the item icons. Check it by eye |
| 3 | Post-chapter evaluation (feelings → neuroticism) | 🟡 | Built and tested (16 checks). After each Act (I→II, II→III, and before results): 3 questions, 1–5, logged as Negative Emotionality `chapter_eval` events. Questions are DRAFT (`scenes/ui/chapter_eval.gd`); weight `CHAPTER_EVAL_WEIGHT` = 1.0 in `session_manager.gd` is your call |
| 4 | Scripted cutscenes | ⬜ | Phase 5. Needs your list of events that should be cutscenes |
| 5 | Voice narration and acting | ⬜ | Phase 6. Line-ID playback plus placeholder TTS; you provide real audio later |
| 6 | Demographic questions, stored | 🟡 | Done and tested. Check the field list matches your ethics form. Age, gender, kulliyyah, year, nationality → `PARTICIPANT` table. Option lists are editable consts in `onboarding.gd` |
| 7 | Email/phone for post-assessment contact | ✅ | At least one required → separate `CONTACT` table. No data export tool yet |
| 8 | Bigger interior rooms so the player doesn't feel tiny and rooms aren't cramped | ⬜ | Phase 4. Scale up interiors, then re-bake navmeshes and re-place waypoints, collectibles, NPCs, tidy tasks and crowd markers. Camera distance may need tuning. Overlaps with L2 (level design) |

## Extra requests

| Feature | Status | Notes |
|---------|--------|-------|
| Title menu in the style of the reference (press-any-key screen, side menu with sliding highlight bar) | 🟡 | Built and tested. Uses your navy/cream colours, logo and font. Version label and credit line are placeholders. Check it by eye |
| Dev mode skip ("DEV: SKIP TO GAME" on title menu) | ✅ | Debug builds only (editor runs). Skips consent and demographics; session saved as `DEV` with no participant, so you can filter it out. Tested. Export the participant build with "Export With Debug" off so it is hidden |

## Later

| # | Feature | Status | Notes |
|---|---------|--------|-------|
| L1 | Extend story | ⬜ | |
| L2 | Fix level design | ⬜ | |
| L3 | Reactive lighting | ⬜ | |
| L4 | Hidden standard BFPT questionnaire on start menu | ⬜ | After the game is finished |

## Already in the game

| Feature | Status | Notes |
|---------|--------|-------|
| WASD movement, E-to-interact, Pick Up / Leave It popup | 🟡 | Tests pass. Check the feel by hand (speed, 1.6 m reach) |
| Chapter title transitions | ✅ | Chapter titles are DRAFT text |
| Ambience and SFX | 🟡 | Placeholder sounds; replace with real ones |
| Stealth telemetry and scoring | ✅ | |
| Item descriptions in popup | 🟡 | DRAFT flavour text |
