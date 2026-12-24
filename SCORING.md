# How TraitDeck scores the Big Five

Every trait score is on the BFI-2 1–5 scale, where 3 is neutral. This page lists every formula the game uses, where it lives in the code, and which numbers you can change.

## 1. The one formula behind every score

Everything the player does that says something about a trait is saved as an **event**: one row in the `TELEMETRY_LOG` table. Each event has:

- a **domain**: Extraversion, Agreeableness, Conscientiousness, Negative Emotionality or Open-Mindedness;
- a **value** from 1 to 5: what this event says about the trait;
- a **weight**: how much this event counts. Weight 0 means the event is only a record and doesn't count.

A trait's score is the **weighted mean** of that session's events for the trait:

```
score(trait) = Σ (value × weight) / Σ weight      over this session's events for the trait
             = 3.0                                 if the trait has no events with weight > 0
```

This is `get_domain_score()` in [database_manager.gd:244](database_manager.gd:244). Events are written by `log_event()` ([database_manager.gd:230](database_manager.gd:230)).

What this means in practice:

- **Each event counts on its own.** A trait with 10 events moves slowly, while one event can swing a trait that has only 2.
- **A trait only moves when something produces an event for it.** If a choice doesn't involve Openness, Openness is untouched. It isn't scored as low.
- **To make a source count more or less,** change its **weight**, or change how many events it produces.

## 2. Where events come from

| # | Event (`event_type`) | Trait | Value formula | Weight | How many per playthrough |
|---|---|---|---|---|---|
| A | `card_choice` | any (per card) | the card's value for that trait in `data/seed.json` | 1 | 1–3 per choice × 17 choices (about 40) |
| B | `chapter_eval` | Negative Emotionality | the player's 1–5 answer | `CHAPTER_EVAL_WEIGHT` = 1.0 | 3 questions × 3 acts = 9 |
| C | `qte_reaction` | Negative Emotionality | reaction formula (below) | 1 | 2 (Thursday rain collapse) |
| D | `qte_action` | Conscientiousness | 5 if done in time, 1 if missed | 1 | 1 (check his bag) |
| E | `crisis_preparation` | Conscientiousness | ratio formula (below) | 1 | 1 |
| F | `crowd_proximity` | Extraversion | proximity formula (below) | 1 | 1 per visit to a room with a crowd |
| G | `room_tidy` | Conscientiousness | ratio formula | 1 | 1 (Room 304, first visit only) |
| H | `exploration_ratio` | Open-Mindedness | ratio formula | 1 | 1 (end of game) |
| I | `optional_npc_ratio` | Extraversion | ratio formula | 1 | 1 (end of game) |
| J | `poi_choice` | per POI (below) | the POI's `yes_effects` / `no_effects` | 1 | 0–3 (Room 304 whiteboard, cafe freshmen, musolla charger student) |
| K | `item_offer` | per offer (below) | the offer's `effects` when the player says yes; nothing on no | 1 | 0–1 (wet wipes for Haris) |
| – | `collectible_found`, `optional_poi`, `optional_npc` | O / O / E | 5 | **0** (record only) | per pickup / talk |

### A. Choice cards (the main source)

Each card has 1–3 rows in `CARD_EFFECT` (in `data/seed.json`): `{card_id, domain_id, value}`. Playing a card logs one event per row ([scenes/session_manager.gd:375](scenes/session_manager.gd:375)).

```
for each CARD_EFFECT row of the played card:
    event(domain, value, weight = 1)
```

For example, card 1013, *"Same here, I took three wrong turns…"*, logs Extraversion 5 and Agreeableness 4.

Domain ids: 1 Extraversion, 2 Agreeableness, 3 Conscientiousness, 4 Negative Emotionality, 5 Open-Mindedness.

Fallback for the old research items (ids below 101), which have no `CARD_EFFECT` rows: the card logs its `likert_value`, or `6 − likert_value` if the item is `is_reverse`, into the item's own domain ([scenes/session_manager.gd:381](scenes/session_manager.gd:381)). The current story never reaches this path.

**To tweak:** edit `value` in `CARD_EFFECT`, or add or remove rows. To make one card count more than others, there's no per-card weight yet. Ask if you want one; it's a one-column change.

### B. End-of-act reflection (self-report)

After each act, three 1–5 questions ([scenes/ui/chapter_eval.gd:10](scenes/ui/chapter_eval.gd:10)) ask how the player felt (5 = more worried). Each answer logs `value = answer`, `weight = CHAPTER_EVAL_WEIGHT` ([scenes/session_manager.gd:63](scenes/session_manager.gd:63)).

**To tweak:** `CHAPTER_EVAL_WEIGHT`. At 1.0, the 9 answers are often most of the Negative Emotionality evidence. At 0.5, they count half as much as an in-game event.

### C. QTE reaction (Negative Emotionality)

```
missed (ran out of time)   → 5                      (froze / panicked)
done in time               → 1 + 3 × clamp(reaction_sec / window_sec, 0, 1)
                             instant → 1 (composed), right at the deadline → 4
```

This is `reaction_to_n()` in [scenes/ui/qte_ui.gd:31](scenes/ui/qte_ui.gd:31). The windows are in `SEQUENCES` ([scenes/ui/qte_ui.gd:11](scenes/ui/qte_ui.gd:11)): catch Haris 1.5 s, check his bag 3.0 s.

**To tweak:** the windows (shorter means slower players score more anxious), the 1 / 3 / 5 constants.

### D. QTE action (Conscientiousness)

A QTE marked `"c": true` also logs Conscientiousness: 5 if done in time, 1 if missed ([scenes/ui/qte_ui.gd:85](scenes/ui/qte_ui.gd:85)). Only "check his bag" has this flag.

### Ratio formula (used by E, G, H, I)

```
ratio_to_value(found, available) = 1 + 4 × found / available
    none → 1,  half → 3,  all → 5
```

This is in [telemetry_tracker.gd:23](telemetry_tracker.gd:23). It is only logged when `available > 0`.

| Event | found / available |
|---|---|
| E `crisis_preparation` | crisis items carried into the storm / crisis items that were placed in rooms the player visited (the umbrella; the flashlight & whistle was removed from the game on 2026-12-23). The electrolyte sachet was taken off this list: the story now has you give it to Haris on Tuesday, so carrying it to Thursday would mean you hadn't helped |
| G `room_tidy` | tidy tasks done in Room 304 / tidy tasks in Room 304 (first visit only) |
| H `exploration_ratio` | optional points of interest inspected + collectibles found / all of those in rooms the player visited |
| I `optional_npc_ratio` | optional NPCs talked to / optional NPCs in rooms the player visited |

### J and K. POI prompts and item offers

Some points of interest ask a two-way question once per playthrough (`choice_yes` / `choice_no` on the node, in the room's `.tscn`), and some story steps offer to use a held item (`offers` in `scenes/story.gd`). The answer logs one event per trait letter, weight 1, exactly like a card's `CARD_EFFECT` rows ([database_manager.gd](database_manager.gd), `log_effects`).

| Where | Yes | No |
|---|---|---|
| Room 304 compartment whiteboard (needs the highlighting pen) | Write Your Name: C 4, E 3 | nothing |
| Cafe dining freshmen | Say "Hey, how are you guys?": E 4, A 4 | Just Keep Walking: E 2 |
| Musolla charger student (needs the 3-pin adapter, uses it up) | Lend Spare 3-Pin Adapter: A 5, C 5, O 3 | nothing |
| Brochure choice, card C, while carrying wet wipes | Offer Wet Wipes to Haris: A 5, C 5 (uses them up) | nothing |
| Rain storm, while carrying the umbrella | Use Umbrella: no trait effect (it still counts as carried for E) | nothing |

**To tweak:** edit the effects in the room's `.tscn` (Inspector → Choice group) or in the step's `offers` in `scenes/story.gd`.

### F. Crowd proximity (Extraversion)

While the player explores a room, every 0.5 s the game measures the distance to the nearest `crowd` marker. When the player reaches the waypoint, it averages those distances and logs:

```
proximity_to_value(avg_m) = 1 + 4 × clamp((FAR_M − avg_m) / (FAR_M − NEAR_M), 0, 1)
    NEAR_M = 1.5 m  → 5  (stayed with the crowd)
    FAR_M  = 8.0 m  → 1  (kept away)
```

This is in [telemetry_tracker.gd:20](telemetry_tracker.gd:20), with the constants on lines 6–8. Rooms with a crowd: mo_office, cafe, icc_inside, shas_foyer, mosque_walkway, kulliyyah_courtyard and behind_masjid_courtyard. A room that is visited again logs again, and icc_inside is visited five times.

**To tweak:** `NEAR_M`, `FAR_M`, or where the `Crowd` markers sit. A crowd next to the waypoint pulls every player close, whatever their personality.

## 3. From scores to the results screen

`TraitProfile` in [trait_profile.gd](trait_profile.gd) turns the five scores into words:

```
band(score) = "high" if score ≥ 3.67,  "low" if score ≤ 2.33,  else "mid"      (HIGH / LOW, lines 8–9)
dominant    = the trait furthest from 3.0 among those not in the mid band;
              a tie goes to the earlier trait in E, A, C, N, O order;
              "" if every trait is mid
archetype   = ARCHETYPES[dominant]  or  "The Steady Newcomer" if none
summary     = story moments for the cards played + one sentence per trait for its band
Haris line  = HARIS_LINES[choice][dominant]   (shown on 4 choices)
```

**To tweak:** `HIGH` / `LOW`. These are BFI-2-style cut-offs; narrowing them gives more players a dominant trait.

## 4. Scores feeding the lighting (L3)

The lighting only displays the scores; it never feeds back into them. All of it is in [scenes/reactive_lighting.gd](scenes/reactive_lighting.gd), and every number below is a constant at the top of that file or in `trait_targets()`.

**Traits.** Each score becomes `t = (score − 1) / 4`, so 1 gives 0 and 5 gives 1:

```
sun colour   = cool blue (0.6, 0.75, 1.0) → warm (1.0, 0.85, 0.6)      by tE
sun energy   = lerp(0.5, 1.5, tE) × lerp(1.1, 0.75, tN)
saturation   = lerp(0.9, 1.35, tO) × lerp(1.05, 0.85, tN)           (whole picture)
contrast     = lerp(0.95, 1.1, tC)
ambient tint = cool grey (0.72, 0.76, 0.85) → warm (0.92, 0.78, 0.64)  by tA
```

These targets are recomputed on every room load and after every card, and the light eases towards them (`EASE` = 1.5, about 1.5 s to settle). Every story step also has a light for its place and time (its `mood`, a key of `MOOD_LIGHT`). That sets the sun and the ambient light; the traits then tint it: the ambient tint counts for 30 %, and the trait sun for the step's `traits` share (0 on the steps whose light belongs to the story, 30–40 % on the others):

```
sun colour = step's colour → trait colour           by share
sun energy = step's energy × lerp(1, trait energy, share)
```

Indoors the main light is one soft ceiling light (`ceiling` in `MOOD_LIGHT`), tinted by the same formula; the sun only fills in, without shadows.

Saturation and contrast follow the traits on every step. A new room starts in its own light at once; only changes within a room ease.

**Story moments** (multipliers on the sun and the ceiling light):

| Moment | Effect | Constant |
|---|---|---|
| Cutscene playing | sun, ceiling light and ambient × 0.88 | `CUTSCENE_DIM` |
| QTE (crisis) | sun × 0.6 with a ±12 % heartbeat at 1.2 Hz, colour 70 % towards cold blue, one flash at the start | `CRISIS_DIM`, `CRISIS_COLOUR` |
| After the QTE | warm glow fading over 5 s (up to +25 % energy) | `RELIEF_SEC`, `RELIEF_COLOUR` |
| Storm mood | a lightning double strike every 6–14 s | `LIGHTNING_EVERY` |

**The player in the room:**

```
room ambient = step's fill × lerp(0.8, 1.0, explored)        explored = floor cells visited / floor cells   (EXPLORE_START, EXPLORE_CELL = 1.5 m)
lamp glow    = the step's resting glow (`lamps` in `MOOD_LIGHT`) at 8 m → +0.4 within 2.5 m; without one, 0.15 → 1.4        (LAMP_NEAR / LAMP_FAR)
interactable = 0.6 within 1.6 m → off beyond 4 m                                                       (GLOW_NEAR / GLOW_FAR)
```

Lamps are room meshes whose name contains shade, globe, walllamp, lantern, bulb or tubelight (`LAMP_NAME`).

## 5. A real run, for scale

Here is an automated playthrough (session 437, always playing the last card in the hand). It shows how much each source counts:

| Trait | Events that counted | Mix | Score |
|---|---|---|---|
| Agreeableness | 10 | 10 cards (average 4.3) | 4.30 |
| Conscientiousness | 11 | 8 cards, QTE action, crisis prep, room tidy | 3.09 |
| Extraversion | 12 | 11 cards, NPC ratio | 2.50 |
| Negative Emotionality | 16 | 5 cards, 9 reflection answers, 2 QTE reactions | 2.89 |
| Open-Mindedness | 6 | 5 cards, exploration ratio | 3.50 |

The bot jumped straight to each waypoint, so it never logged any crowd-proximity samples. A real player logs about 10 more Extraversion events.

## 6. Things worth knowing before you tweak

1. **Cards are most of the evidence.** In the run above, 39 of 55 counted events are card events. The behavioural measures (crowds, tidying, exploring, QTEs) are 1 event each, so one card effect counts as much as the whole Room 304 tidy task. If you want behaviour to matter more, raise those events' weights (the `1.0` in each `log_event` call listed in section 2).
2. **Agreeableness cards are almost all high.** Of the 33 Agreeableness values in the seed, 31 are 4 or 5, so a player who picks any kind card ends up high on Agreeableness, and nothing in the game can push it low. Open-Mindedness is similar: 11 of 15 card values are 4–5, and only the exploration ratio can pull it down. Extraversion is the most balanced (values from 1 to 5). If the doc intends some cards to show *low* Agreeableness or Openness, those cards need low values in `CARD_EFFECT`.
3. **Not choosing something isn't scored.** Skipping the kind option logs nothing for Agreeableness; it just logs whatever the chosen card says. That's how competing-values choices work, but it means a trait's score rests only on the choices where the player picked a card that names it.
4. **Self-report can outweigh behaviour for Negative Emotionality.** The 9 reflection answers at weight 1.0 are more than half of its evidence. `CHAPTER_EVAL_WEIGHT` is the lever.
5. **A trait with no events shows exactly 3.00**, which the results screen reads as "mid". Look for `3.0` in the data before reading it as a neutral player.
