# TraitDeck — Feature Tracker

Updated by Claude after each work session. Last update: 2026-12-16.

**Legend**
- ✅ Done: implemented, tested and committed, nothing left for you
- 🟡 Needs you: built (and maybe committed), but waiting on your review, text, assets or a decision
- 🔧 In progress
- ⬜ Not started

Committing does not clear a 🟡. Items stay in **Waiting on you** until you sign them off.

## Phases

**Current phase: 3 done and committed.** Next up: Phase 4 (bigger interior rooms)

| Phase | Covers | Built | Committed | Still needs you |
|-------|--------|-------|-----------|-----------------|
| 0 | WASD + E-to-interact | ✅ | `4dbb403` | Check the feel by hand |
| 1 | Pre-game flow: info, consent, demographics, contact (#1, #6, #7) | ✅ | `7ea55bb` | 🟡 DRAFT text, researcher details, field list |
| 2 | Post-chapter evaluation (#3) + title menu | ✅ | `7ea55bb` | 🟡 DRAFT questions, weight, version/credit text |
| 3 | UI/UX cleanup (#2) + monochrome #FFF9EC theme | ✅ | `7ea55bb` | 🟡 Check it by eye |
| 4 | Bigger interior rooms (#8) | ⬜ | | Before cutscenes, so camera moves and character marks are set in the final room sizes |
| 5 | Scripted cutscenes (#4) | ⬜ | | Needs your list of cutscene events |
| 6 | Voice narration: line-ID playback + placeholder TTS (#5) | ⬜ | | You supply real audio later |
| Later | Story, level design, reactive lighting, BFPT questionnaire (L1–L4) | ⬜ | | After the game is finished |

## Waiting on you

Things already built where the final say is yours. Tick them off here (or tell me) when done.

**Text (you're writing the story; these will change)**
- [ ] Onboarding pages: study info, consent, "Before You Begin" (`PAGES` in `scenes/ui/onboarding.gd`). Placeholders: `[RESEARCHER: duration]`, `[RESEARCHER: name and email]`, `[RESEARCHER: confirm age requirement]`. Wording should match your ethics approval
- [ ] Reflection questions and their 1 / 5 labels (`QUESTIONS` in `scenes/ui/chapter_eval.gd`)
- [ ] Chapter titles (`CHAPTER_TITLES` in `scenes/session_manager.gd`)
- [ ] HUD clock, objective and monologue lines (`STORY_BEATS` in `scenes/session_manager.gd`)
- [ ] Item descriptions in the Pick Up popup (`DESCRIPTIONS` in `inventory_manager.gd`)
- [ ] Title screen version label (`ver 0.1.0`) and credit line
- [ ] Results archetype names and summaries (`trait_profile.gd`)

**Weights and scoring (to be updated later)**
- [ ] `CHAPTER_EVAL_WEIGHT` (1.0) in `scenes/session_manager.gd`: how much each reflection answer counts against in-game evidence
- [ ] Multi-domain card weights and QTE timing (see the deferred-items list)

**Decisions**
- [ ] Demographic fields and options match your ethics form (`GENDERS`, `KULLIYYAHS`, `YEARS`, `NATIONALITIES` in `onboarding.gd`)
- [ ] Contact details: currently at least one of email/phone is required

**Check by hand / by eye**
- [ ] Movement feel: speed 5, reach 1.6 m for E
- [ ] The new theme on every screen
- [ ] Reflection screen appears at the act boundaries in a full playthrough

**Assets**
- [ ] Ambience and SFX are placeholders
- [ ] Voice lines (Phase 6)

## Primary

| # | Feature | Status | Notes |
|---|---------|--------|-------|
| 1 | Pre-game flow: study info, privacy, no secondary use, consent, "be yourself" note, controls | 🟡 | Committed `7ea55bb`. Tested (24 checks). No tutorial on *what* to do; "Before You Begin" lists the controls only. Text is DRAFT |
| 2 | UI/UX cleanup | 🟡 | Committed `7ea55bb`. One monochrome palette from #FFF9EC (`scenes/ui/palette.gd`) and one shared theme (`game_theme.tres`). Restyled every screen; pause is now an overlay with a controls line; results is one panel ("Assesment" typo and dead Quit button fixed). Not recoloured: the 3D world, the logo, the item icons |
| 3 | Post-chapter evaluation (feelings → neuroticism) | 🟡 | Committed `7ea55bb`. Tested. After each Act: 3 questions, 1–5, logged as Negative Emotionality `chapter_eval` events. Questions and weight are yours to set |
| 4 | Scripted cutscenes | ⬜ | Phase 5. Needs your list of events that should be cutscenes |
| 5 | Voice narration and acting | ⬜ | Phase 6. Line-ID playback plus placeholder TTS; you provide real audio later |
| 6 | Demographic questions, stored | 🟡 | Committed `7ea55bb`. Age, gender, kulliyyah, year, nationality → `PARTICIPANT` table. Check the field list |
| 7 | Email/phone for post-assessment contact | ✅ | Committed `7ea55bb`. Separate `CONTACT` table. No data export tool yet |
| 8 | Bigger interior rooms so the player doesn't feel tiny and rooms aren't cramped | ⬜ | Phase 4. Scale up interiors, then re-bake navmeshes and re-place waypoints, collectibles, NPCs, tidy tasks and crowd markers. Camera distance may need tuning. Overlaps with L2 |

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
| L3 | Reactive lighting | ⬜ | |
| L4 | Hidden standard BFPT questionnaire on start menu | ⬜ | After the game is finished |

## Already in the game

| Feature | Status | Notes |
|---------|--------|-------|
| WASD movement, E-to-interact, Pick Up / Leave It popup | 🟡 | Committed `4dbb403`. Check the feel by hand |
| Chapter title transitions | 🟡 | Titles are DRAFT text |
| Ambience and SFX | 🟡 | Placeholder sounds |
| Stealth telemetry and scoring | ✅ | |
| Item descriptions in popup | 🟡 | DRAFT flavour text |
