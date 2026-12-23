class_name Story

## ==========================================
## Story.gd — the whole game flow in play order, from the storyline doc, section 4
## ("Full Interactive Story Script & Dialogue (Competing-Values Edition)").
##
## Each step:
##   room   scene to load
##   item   ITEM id in data/seed.json whose cards are dealt at the waypoint;
##          0 = cutscene-only step (walk to the waypoint, play "post", move on)
##   title  chapter card shown on a fade ("Act ..." titles also mark act boundaries
##          for the end-of-act reflection)
##   beat   HUD clock card: [time, weekday, date, objective, arrival monologue]
##   mood   lighting/ambience override: act1, golden, storm, bright, sunset
##   auto   true = scripted scene: no walking, the waypoint beat starts right after "intro"
##   cast   extra characters: {"NodeName": [model in assets/characters, offset from the
##          waypoint, optional yaw in degrees, optional "floor" / "sit" to start sat on the carpet / a chair,
##          "pose:<CharacterAnimator clip>", or "gait:_x" for their own walk_x / idle_x clips]};
##          a name the room already has is skipped.
##          Reply speakers (RESPONSES) must be a room node or in the step's cast.
##   place  room nodes to move (and show) for this step: {"NodeName": [position, optional yaw, optional "pose:<clip>"]}
##   props  small things from scenes/props set down for this step: {"NodeName": [prop, position, optional yaw, optional false: hidden until ["Show", node]]}
##   gait   the player's own walk_x / idle_x clips from the start of the step, e.g. "_plate"
##   opening  phases as in "moves" played as the step fades in, before "intro"
##   spawn  player start instead of the SpawnPoint: [position, optional yaw in degrees, optional "sit" / "floor" to start in a chair / on the carpet]
##   talk   room node to press E on ("Talk") to start the cards; walking into the waypoint doesn't
##   hide   room nodes to hide for this step
##   queue  "auto" steps: line ahead of the player that is served and leaves before the cards:
##          {"models": [character, ...], "front": first place, "exit": where they walk off to}
##   dress  "formal": everyone in white long sleeves, black trousers/skirt and a black tie
##   rows   {"fill": share 0-1, "empty": [Vector2(x, z) seats kept free], "stand": clip, on their feet instead} seats freshmen in the room's PrayerRows
##   arrive walk phases as in "moves", played on reaching the waypoint before "pre"
##   shots  {"arrive" or card id: [camera position, look-at point]} close-up for that moment (released after the moves);
##          "start" opens the step in close-up and the camera never pulls back on an "auto" step (otherwise it does after "intro");
##          three more entries on "start" drift it: [..., camera position, look-at point, seconds];
##          a third entry "cut" jumps there (wider lens) instead of gliding
##   hold_shot  true: the last close-up stays until the scene has faded out
##   fade   blink to black and back on load even without a title
##   follow cast character who walks beside the player (scenes/follower.gd)
##   midway scripted beat when the player crosses a trigger on the way to the waypoint:
##          {"trigger": Area3D node, "moves": [phase, ...] as in "moves"}
##   moves  after a card, characters walk paths: {card_id: [phase, ...]}; a phase is a list of
##          walks that run at once: [who ("Player" or a room/cast node), [points], end, yaw] where
##          end is "sit" (stool), "floor" (carpet), "stop", "back" (walks backwards, facing yaw), "lean" or "pose:<CharacterAnimator clip>";
##          [who, [points], "leave"] despawns (the player hides until the next room); no points
##          turns in place; ["Wait", seconds] pauses the phase; ["Shot", camera position, look-at
##          point] cuts the camera; ["Lines", i] plays "during" cutscene i; ["Queue", times, [who, ...]]
##          moves the "line" up, the listed people standing still
##          ["Seq", [walk, ...]] runs walks one after another inside a phase; ["Show", node] reveals a
##          prop (["Show", node, false] hides it); ["Reply"] says the card's RESPONSES at that point instead of
##          before the moves; a fourth "cut" on a "Shot" jumps there (wider lens); ["Go", who, [points]] sets off without anyone waiting (not the player);
##          a fifth number on a "Shot" tilts the horizon; ["Tip", who, head direction, face direction, position, seconds] tips a body over
##          (0 seconds: just puts them there); ["Drop", node] lets go of what a "gait" carries; ["Shake"] jolts the camera with lightning
##          ["Fade", "out"] drains the colour and fades to black, ["Fade", "in"] comes back;
##          ["Pan", camera position, look-at point, seconds] drifts the close-up there, nobody waits; ["Rows", clip] poses everyone in "rows";
##          ["Claps", [who, ...], times] claps in time; ["At", who, position, yaw] puts them there at once, for a camera cut;
##          ["Gait", who, "_x"] gives them their own walk_x / idle_x clips ("" ends it);
##          ["Turn", who, yaw, seconds] turns them round on the spot, keeping their pose
##   closing  phases as in "moves" played after any card's own moves
##   during cutscenes played from inside "arrive" by ["Lines", i]: [[line, ...], ...]
##   line   a queue already standing in the room: {"who": [names, front first], "exit": [points the
##          served walk out along]}; it moves up on ["Queue", ...] and again as the scene fades out
##   view   camera area (AABB) instead of the whole room, for a closer, fixed-area shot
##   intro  cutscene when the room loads, before the player can move
##   offers Yes/No prompts to use a held item (yes uses it up):
##          {"at": "intro" | "card", "cards": [card_id, ...] (at "card" only), "item",
##           "ask", "yes", "no", "effects": {"A": 5, ...}, "gait" (the player's walk from then on), "yes_lines", "no_lines"}
##   pre    cutscene at the waypoint, before the cards
##   qte    QTEUI sequence played after "pre", before the cards
##   gate   the player must find something before the story goes on:
##          {"at": "qte" | "card", "cards" (optional), "need": item to pick up |
##           "poi": interact_id to press E on, "skip_if": item that skips it, "objective", "lines",
##           "back": [[who, position, end, yaw], ...] free to search with the "follow" companion, then a blink back to these spots,
##           "read": phases as in "moves" played while the poi's text is up}
##   interlude  {card id: [text, optional prop to show]}: before that card's "moves", fade to black over the text and
##           come back at the gate's "back" spots (one fade if the player had to search)
##   qte_moves  {QTE id: {"before", "during", "hit", "miss"}}: phases as in "moves" that act each prompt out;
##          "during" must not wait for anything
##   call_moves  [["", [phase, ...], optional "has:"/"not:" item], ...] after the QTE and its gate, before the cards
##   quiz       true: answer as black-screen multiple choice (scenes/ui/quiz_ui.gd) instead of cards
##   post   cutscene after the card is played (after its offers, replies and gate)
##
## Cutscene lines: [speaker, text] — speaker "" is narration, "YOU" is the player.
## A third entry makes the line conditional: "has:<item>" / "not:<item>" on the bag,
## "card:<id>,<id>" on the card just played.
## ==========================================

## NPC replies to a played card, shown as speech bubbles over the speaker (no voice), after the
## card slides away and before the step's "post" cutscene. Keyed by card_id in data/seed.json
## (item id * 10 + option: a=1, b=2, c=3, d=4; a bag card is the last number). Each line is
## [speaker, text], where speaker is the node name of the NPC in the current room or the step's
## "cast"; an optional third entry "has:<item>" / "not:<item>" works as in cutscenes.
const RESPONSES := {
	# Act I, Scene 1 — the registration queue and the counter
	1013: [["Freshman1", "(laughs) Finally, someone else! Their GPS literally sent us past the bus depot twice."],
		["Freshman2", "Welcome to the club, bro. Good luck with check-in—maybe we'll bump into each other at the briefing later!"]],
	1021: [["Facilitator", "Wah, steady lah! Honestly? Tiring, lots of walking, tons of briefings—but you'll meet good people. Just keep water with you and don't skip meals, okay? Block C, third floor, straight that way."]],
	1022: [["Facilitator", "Yep, right through that doorway and up the stairwell on the left. Room 304 is the second door from the pantry. Safe settling in!"]],
	1023: [["Facilitator", "Oh, alright then. Must be tired from the drive. Block C, third floor—go get some rest before the online briefing."]],
	1024: [["Facilitator", "Er—Room 304 is up the stairs on your right! Don't get lost!"]],
	# Act I, Scene 2 — Room 304
	1031: [["Haris", "Same, man. First day always feels huge. Once we get through the first couple of talks, I bet it'll actually be fun."]],
	1032: [["Haris", "Ooh, I got paired with the responsible one! Good—you're officially in charge of keeping me from walking into the wrong lecture hall."]],
	1033: [["Haris", "Ayyy, that's what I like to hear! Lone wolves pack together, bro."]],
	1034: [["Haris", "Yeah, I get it—crowds drain me too sometimes. Just stick with me, okay? We don't have to talk to everyone."]],
	# Act I, Scene 3 — the online briefings
	1041: [["Haris", "Whoa, look at that handwriting. Send me a photo of that later, yeah? I definitely would've forgotten my IC."]],
	1042: [["Haris", "Deal! Though I'm warning you, my Arabic vocabulary right now is basically just shukran and ahlan wa sahlan."]],
	1043: [["Haris", "Hey—don't spiral yet. You'll do fine. And worst case? We laugh about it at dinner later."]],
	1044: [["Haris", "Honestly? Healthy mindset. The briefing's basically over anyway—let's go grab food before Maghrib hits."]],
	# Act I, Scene 5 — usrah circle
	1061: [["Circle", "Waalaikumussalam! Same here, bro—sit with us after this!"]],
	1062: [["CircleStudent", "Yes! Just turn left after the blue ramp, NOT the red stairs—trust me, I learned the hard way!"]],
	1071: [["Circle", "Okay, let's hear it! One, two, three—!"]],
	1072: [["Haris", "Wait, that's actually catchy—guys, listen to his idea!"]],
	1073: [["Circle", "Honestly? Fair—simple beats awkward silence."]],
	1074: [["Facilitator", "Alright, no worries, let's just borrow last year's chant!"]],
	# Act II, Scene 1 — the taken seat
	1091: [["Stranger", "Oh! Sorry bro, didn't see your bag tucked behind the pillar. Here, all yours."]],
	1092: [["Stranger", "Oh man, my bad! Yeah sure, let me shift over—there's plenty of room for both of us."]],
	# Act II, Scene 2 — the queue cutter
	1101: [["QueueCutter", "Oh... my bad, bro. Didn't realise the queue stretched all the way back there. Go ahead, go ahead."],
		["Haris", "Smooth lah. Didn't even raise your voice and he folded."]],
	1102: [["QueueCutter", "Alright, alright, fair enough. No need to stare, I'm going."],
		["Haris", "Whoa... okay. Remind me never to cut in front of you during exam hall check-in."]],
	1103: [["Haris", "Yeah... yeah, thanks bro. Not worth making a scene anyway."]],
	# Act II, Scene 3 — the kitten
	1123: [["Haris", "Yeah... maybe you're right. Come on."]],
	# Act II, Scene 4 — silent tremors
	1131: [["Haris", "Okay... okay, fine. You sound like my older brother right now. Thanks, bro."]],
	1132: [["Haris", "Appreciate it. I'll survive this slot."]],
	1133: [["Haris", "Nothing big... just not used to all this nonstop moving yet, I think. I'll sort it out tonight."]],
	1135: [["Haris", "Eh... you kept that? Thanks, man. Didn't think anyone even noticed."]],
	# Act II, Scene 5 — the lost student
	1141: [["LostFreshman", "Wallahi, thank you! I was honestly about to panic and miss attendance."]],
	1142: [["LostFreshman", "Fountain, right walkway, Level 2, blue signs. Got it! Thanks a lot, bro!"]],
	1143: [["LostFreshman", "Oh, okay... thanks anyway."]],
	1144: [["LostFreshman", "Oh, lifesaver! Seriously, thank you so much! May Allah ease your week, bro!"]],
	# Act III, Scene 2 — the clinic
	1161: [["Haris", "Alright, alright... deal. Guess I'm stuck with you checking on me now, huh?"]],
	1162: [["Haris", "Wallahi, I needed to hear that. I kept thinking I was slowing you down."]],
	1163: [["Haris", "Yes boss. One water bottle, three meals, zero passing out in the rain. Scout's honour."]],
	1164: [["Haris", "Sorry for putting you through that, bro. I'm really glad it was you there with me."]],
	# Act III, Scene 3 — the Bai'ah
	1171: [["Haris", "Can't believe it, man. From awkward Room 304 check-in to this—what a crazy week!"]],
	1172: [["Haris", "Same here, bro. Seriously—thank you for having my back."]],
	1173: [["Haris", "Right? Hopefully fewer storms... and way better stories."]],
	1174: [["Haris", "Agreed. No more marathon briefings—just sleep and food."]],
	1175: [["Haris", "Not planning on dying soon."]],
}

## Act III-3 prayer hall: you at (-1.2, -0.1), Haris at (-2.05, -0.1) on your left, both facing the front (-Z)
const BAIAH_BOTH := ["Shot", Vector3(-1.62, 1.25, -1.85), Vector3(-1.62, 0.88, -0.1), "cut"]
const BAIAH_CARDS := ["Shot", Vector3(-1.62, 1.4, -2.4), Vector3(-1.62, 1.18, -0.1), "cut"]
const BAIAH_YOU := ["Shot", Vector3(-2.15, 1.2, -1.3), Vector3(-1.3, 0.85, -0.1), "cut"]
const BAIAH_HARIS := ["Shot", Vector3(-1.1, 1.2, -1.3), Vector3(-1.95, 0.85, -0.1), "cut"]
## Act II-3 walkway, cards A, B and the cat food: you set the dish down, the kitten comes and eats, you watch.
const FEED_KITTEN := [
	[["Player", [], "pose:kneel_reach", 153.0], ["Wait", 0.6]],
	[["Show", "KittenDish"], ["Wait", 0.6]],
	[["Player", [], "pose:kneel", 153.0], ["StrayKitten", [Vector3(3.5, 0, -0.52)], "pose:eat", 0.0]],
	[["Wait", 3.6]],
]

## Act II-4 fixed camera angles, from the desks in front: both of you, Haris, his hands, you, and past you at Haris.
const TREMOR_BOTH := ["Shot", Vector3(3.25, 1.75, -1.3), Vector3(3.25, 0.88, 0.0), "cut"]
const TREMOR_HARIS := ["Shot", Vector3(3.5, 1.5, -1.15), Vector3(3.72, 0.92, 0.0), "cut"]
const TREMOR_HANDS := ["Shot", Vector3(3.6, 1.3, -1.05), Vector3(3.84, 0.78, -0.3), "cut"]
const TREMOR_YOU := ["Shot", Vector3(2.65, 1.35, -1.05), Vector3(2.85, 0.92, 0.05), "cut"]
const TREMOR_SIDE := ["Shot", Vector3(2.3, 1.5, -1.15), Vector3(3.4, 0.92, 0.05), "cut"]

## Act II-5 courtyard angles: the lost freshman under the lamp, Haris from the front, all three, and your gestures.
const COURT_LOST := ["Shot", Vector3(4.7, 1.3, -1.9), Vector3(3.35, 0.85, -3.6), "cut"]
const COURT_HARIS := ["Shot", Vector3(2.2, 1.15, -4.5), Vector3(2.0, 0.75, -2.7), "cut"]
const COURT_YOU := ["Shot", Vector3(0.9, 1.6, -5.2), Vector3(2.9, 0.8, -3.05), "cut"]
const COURT_ALL := ["Shot", Vector3(5.6, 1.6, -1.5), Vector3(2.75, 0.8, -3.1), "cut"]

## Act III-2 clinic angles. The doctor stands / Haris sits at (-3.2, -7) facing yaw -20, you face them from 1.25 m;
## later you sit beside Haris on the bed.
const CLINIC_SIDE := ["Shot", Vector3(-5.81, 1.70, -7.15), Vector3(-3.31, 0.70, -6.40), "cut"]
const CLINIC_THEM := ["Shot", Vector3(-2.64, 1.20, -5.31), Vector3(-3.15, 0.88, -6.98), "cut"]
const CLINIC_YOU := ["Shot", Vector3(-2.08, 1.65, -6.70), Vector3(-3.63, 0.75, -5.83), "cut"]
const CLINIC_CARDS := ["Shot", Vector3(-6.11, 1.70, -5.72), Vector3(-3.18, 1.15, -6.46), "cut"]
const CLINIC_BED := ["Shot", Vector3(-3.68, 1.15, -4.51), Vector3(-2.82, 0.78, -6.86), "cut"]

## Act II-2 foyer, cards A and B: he steps out of the gap and walks round to the back of the line,
## then you and Haris close it up.
const CUTTER_TOLD := [["Shot", Vector3(1.75, 1.45, -4.35), Vector3(0.1, 0.95, -3.1), "cut"], ["Player", [], "pose:chat_talk", 180.0], ["Wait", 1.6]]
const CUTTER_SORRY := [["Shot", Vector3(1.9, 1.5, -2.6), Vector3(-0.05, 0.95, -4.0), "cut"], ["Player", [], "stop", 180.0], ["QueueCutter", [], "pose:chat_talk", 20.0], ["Reply"]]
const CUTTER_RETREATS := [
	[["QueueCutter", [Vector3(2.05, 0, -3.8), Vector3(2.05, 0, 0.4), Vector3(0, 0, 0.4), Vector3(0, 0, -1.3)], "stop", 180.0],
		["Shot", Vector3(3.2, 3.6, 1.8), Vector3(0, 0.6, -2.4)]],
	[["Haris", [Vector3(-0.4, 0, -4.6)], "stop", 180.0], ["Player", [Vector3(0.4, 0, -4.6)], "stop", 180.0],
		["QueueLate0", [Vector3(0, 0, -3.65)], "stop", 180.0], ["QueueLate1", [Vector3(0, 0, -2.9)], "stop", 180.0]],
]

## Act I-2 Room 304 angles: Haris by his bed past your shoulder, you from his side, then him sitting on the bed and you.
const ROOM_HARIS := ["Shot", Vector3(1.6, 1.5, -1.2), Vector3(3.2, 0.95, -0.3), "cut"]
const ROOM_YOU := ["Shot", Vector3(2.85, 1.45, -0.95), Vector3(1.5, 1.0, -0.25), "cut"]
const ROOM_BED := ["Shot", Vector3(2.3, 1.6, 0.15), Vector3(3.95, 1.2, -0.25), "cut"]
const ROOM_BED_YOU := ["Shot", Vector3(3.5, 1.6, 0.1), Vector3(2.3, 1.05, -0.75), "cut"]
## Act I-3 at the desk, from behind the laptop: you, and both of you.
const DESK_YOU := ["Shot", Vector3(3.95, 1.45, 0.85), Vector3(3.4, 1.15, 2.2), "cut"]
const DESK_BOTH := ["Shot", Vector3(4.15, 1.75, 0.7), Vector3(3.8, 1.1, 2.2), "cut"]
## Act I-4 cafe: the south entrance path, and dinner at the corner table (you at x -4.35, Haris at -5.35, facing -Z).
const CAFE_EXIT := [Vector3(-1.9, 0, 5.5), Vector3(-2.6, 0, 7.2), Vector3(-2.6, 0, 11.8)]
const CAFE_SEATED := [["Shot", Vector3(-4.85, 1.7, 4.1), Vector3(-4.85, 1.0, 6.1), "cut"], ["Haris", [], "sit", 180.0], ["Wait", 1.6]]
const CAFE_FRESH := [["Shot", Vector3(-4.85, 1.4, 5.25), Vector3(-5.25, 1.12, 6.1), "cut"], ["Haris", [], "pose:sit_tired", 180.0], ["Lines", 7]]
const CAFE_KEROPOK := [["Shot", Vector3(-4.85, 1.5, 5.15), Vector3(-4.95, 1.1, 6.1), "cut"], ["Haris", [], "pose:sit_steal", 180.0], ["Lines", 8]]
## Act I-5 musolla: twelve in the usrah circle besides you, seat by seat from your right (Haris) round to CircleStudent.
const USRAH_CAST := {
	"Haris": ["haris", Vector3(0.95, 0, -0.23), -152.0, "floor"],
	"Circle2": ["crowd_student_a", Vector3(1.69, 0, -0.89), -125.0, "floor"],
	"Circle3": ["crowd_student_c", Vector3(2.04, 0, -1.80), -97.0, "floor"],
	"Circle4": ["crowd_student_a", Vector3(1.92, 0, -2.78), -69.0, "floor"],
	"Circle5": ["crowd_student_c", Vector3(1.36, 0, -3.58), -42.0, "floor"],
	"Circle6": ["crowd_student_c", Vector3(0.49, 0, -4.04), -14.0, "floor"],
	"Circle": ["crowd_student_a", Vector3(-0.49, 0, -4.04), 14.0, "floor"],
	"Circle8": ["crowd_student_c", Vector3(-1.36, 0, -3.58), 42.0, "floor"],
	"Circle9": ["crowd_student_a", Vector3(-1.92, 0, -2.78), 69.0, "floor"],
	"Circle10": ["crowd_student_c", Vector3(-2.04, 0, -1.80), 97.0, "floor"],
	"Circle11": ["crowd_student_a", Vector3(-1.69, 0, -0.89), 125.0, "floor"],
	"CircleStudent": ["crowd_student_c", Vector3(-0.95, 0, -0.23), 152.0, "floor"],
	"Facilitator": ["facilitator_m", Vector3(0.9, 0, -4.95), -10.0],
}
const USRAH_CIRCLE := ["Haris", "Circle2", "Circle3", "Circle4", "Circle5", "Circle6", "Circle", "Circle8", "Circle9", "Circle10", "Circle11", "CircleStudent", "Player"]
const USRAH_YOU := ["Shot", Vector3(3.15, 1.15, 0.75), Vector3(3.5, 0.6, 2.65), "cut"]
const USRAH_FACE := ["Shot", Vector3(2.75, 1.05, 1.05), Vector3(3.04, 0.62, 2.74), "cut"]
const USRAH_ACROSS := ["Shot", Vector3(4.0, 2.1, 4.9), Vector3(2.8, 1.05, 0.5), "cut"]
const USRAH_LOOK := [USRAH_ACROSS, ["Haris", [], "pose:sit_right", -152.0],
	["Circle2", [], "pose:sit_right", -125.0], ["Circle3", [], "pose:sit_right", -97.0], ["Circle4", [], "pose:sit_right", -69.0], ["Circle5", [], "pose:sit_right", -52.0],
	["Circle8", [], "pose:sit_left", 52.0], ["Circle9", [], "pose:sit_left", 69.0], ["Circle10", [], "pose:sit_left", 97.0], ["Circle11", [], "pose:sit_left", 125.0], ["CircleStudent", [], "pose:sit_left", 152.0]]
const USRAH_LAUGH := [USRAH_ACROSS, ["Haris", [], "pose:sit_laugh", -152.0], ["Circle2", [], "pose:sit_laugh", -125.0], ["Circle4", [], "pose:sit_laugh", -69.0], ["Circle6", [], "pose:sit_laugh", -14.0],
	["Circle", [], "pose:sit_laugh", 14.0], ["Circle9", [], "pose:sit_laugh", 69.0], ["Circle10", [], "pose:sit_laugh", 97.0], ["CircleStudent", [], "pose:sit_laugh", 152.0]]

## Act II-1 prayer hall, from the row in front: you and Haris with the aisle at the edge, your taken seat, and the row behind.
const HALL_BOTH := ["Shot", Vector3(-0.45, 1.3, -2.2), Vector3(-1.2, 0.6, -0.1), "cut"]
const SEAT_WIDE := ["Shot", Vector3(0.3, 1.5, -2.5), Vector3(-1.1, 0.6, -0.1), "cut"]
const SEAT_BACK := ["Shot", Vector3(0.9, 1.7, -0.6), Vector3(-1.0, 0.5, 1.7), "cut"]

const STEPS: Array[Dictionary] = [
	# ---------------- ACT I: SETUP ----------------
	{  # the three freshmen talk by the waypoint; two people already queue where the next step's line stands
		"room": "res://scenes/mo_office.tscn", "item": 101, "talk": "Freshman1",
		"title": "Act I\nArrival in Solitude", "mood": "act1",
		"beat": ["09:00", "Fri", "18 Sep", "Register at the Mahallah Office", "Nobody from my school came here. Just me."],
		"spawn": [Vector3(-1.2, 0.1, 3.4), 150.0],
		"hide": ["Crowd"],
		"cast": {"Freshman1": ["crowd_student_c", Vector3(-0.55, 0, -0.35), 57.0, "pose:chat_talk"],
			"Freshman2": ["crowd_student_a", Vector3(0.6, 0, -0.3), -62.0, "pose:chat_laugh"],
			"Freshman3": ["crowd_student_a", Vector3(0.1, 0, 0.7), -175.0, "pose:chat_laugh"],
			"Queue0": ["crowd_student_a", Vector3(-8.1, 0, -0.9), 180.0], "Queue1": ["crowd_student_c", Vector3(-8.1, 0, -0.15), 180.0]},
		"shots": {"start": [Vector3(-0.5, 1.35, 1.3), Vector3(-1.2, 0.95, 3.4), Vector3(-0.8, 1.25, 1.75), Vector3(-1.2, 0.95, 3.4), 7.0]},
		"hold_shot": true,
		"opening": [
			[["Player", [], "pose:stand_folder", 165.0], ["Lines", 0]],
			[["Shot", Vector3(3.6, 1.7, 3.4), Vector3(5.9, 0.85, 1.0), "cut"], ["Pan", Vector3(3.2, 2.3, 4.6), Vector3(3.4, 0.7, 0.4), 6.0], ["Lines", 1]],
		],
		"arrive": [
			[["Shot", Vector3(4.05, 1.35, 2.6), Vector3(5.95, 0.95, 0.95), "cut"], ["At", "Player", Vector3(4.2, 0, 0.7), 80.0],
				["Lines", 2], ["Seq", [["Wait", 2.2], ["Freshman3", [], "stop", -175.0], ["Turn", "Freshman3", -88.0, 0.5]]]],
			[["Shot", Vector3(3.0, 1.75, 2.3), Vector3(5.4, 0.95, 0.8), "cut"]],
		],
		"moves": {
			1011: [  # A: over at the noticeboard, one ear on the group
				[["Shot", Vector3(-6.7, 1.5, 3.7), Vector3(-8.5, 1.05, 2.0), "cut"], ["At", "Player", Vector3(-8.0, 0, 2.05), -90.0], ["Freshman3", [], "pose:chat_laugh", -175.0]],
				[["Player", [], "pose:stand_read", -90.0], ["Pan", Vector3(-7.0, 1.4, 3.2), Vector3(-8.6, 1.1, 2.0), 3.6], ["Wait", 3.6]],
			],
			1012: [  # B: every document in the folder
				[["Shot", Vector3(5.1, 1.35, 1.9), Vector3(4.2, 0.95, 0.7), "cut"], ["Player", [], "pose:stand_papers", 60.0]],
				[["Wait", 3.6]],
			],
			1013: [  # C: laughing along
				[["Shot", Vector3(4.6, 1.7, 3.7), Vector3(5.3, 0.95, 0.7), "cut"], ["Player", [], "pose:chat_laugh", 80.0], ["Freshman1", [], "pose:chat_laugh", -80.0], ["Freshman2", [], "pose:chat_laugh", -88.0], ["Freshman3", [], "pose:stand_wave", -110.0], ["Reply"]],
			],
			1014: [  # D: earbuds in, eyes down
				[["Shot", Vector3(3.0, 1.3, 1.75), Vector3(4.2, 0.95, 0.75), "cut"], ["Player", [], "pose:stand_earbuds", -55.0], ["Freshman3", [], "pose:chat_laugh", -175.0]],
				[["Pan", Vector3(3.25, 1.2, 1.5), Vector3(4.2, 0.9, 0.75), 4.0], ["Wait", 4.0]],
			],
		},
		"closing": [  # the freshmen stroll into the line and you fall in behind them, where the next step picks up
			[["Shot", Vector3(1.9, 2.0, 5.6), Vector3(0.3, 0.7, 1.4), "cut"], ["Pan", Vector3(0.6, 1.8, 5.7), Vector3(-1.6, 0.7, 1.4), 4.5], ["At", "Player", Vector3(4.2, 0, 3.4), -90.0],
				["At", "Freshman1", Vector3(2.6, 0, 1.3), -90.0], ["At", "Freshman2", Vector3(3.4, 0, 1.9), -90.0], ["At", "Freshman3", Vector3(4.1, 0, 2.5), -90.0]],
			[["Freshman1", [Vector3(-2.15, 0, 1.65)], "stop", 180.0], ["Freshman2", [Vector3(-2.15, 0, 2.4)], "stop", 180.0], ["Freshman3", [Vector3(-2.15, 0, 3.15)], "stop", 180.0],
				["Player", [Vector3(-2.15, 0, 3.9)], "stop", 180.0], ["Lines", 3]],
		],
		"during": [
			[["", "You stand at the edge of the Mahallah registration queue, clutching your offer letter folder until the plastic sleeve warps under your thumb."]],
			[["", "Around you, clusters of freshmen are already trading jokes: old schoolmates, boarding-school batches, cousins. Nobody from your secondary school enrolled at IIUM."]],
			[["", "Just ahead in line, a group of three freshmen are laughing about taking the wrong turn at the Gombak roundabout. One of them glances back toward the queue."]],
			[["", "The freshmen finish laughing and walk forward into the registration line. You join the queue behind them."]],
		],
	},
	{
		"room": "res://scenes/mo_office.tscn", "item": 102, "mood": "act1", "auto": true,
		# the freshmen are served one by one and leave by the exit doors; the player shuffles up to the counter
		"spawn": [Vector3(-2.15, 0.1, 3.9), 180.0],
		"hide": ["Crowd"],
		"queue": {"models": ["crowd_student_a", "crowd_student_c", "crowd_student_a", "crowd_student_c", "crowd_student_a"],
			"front": Vector3(-2.15, 0.1, 0.15), "exit": Vector3(9.3, 0.1, 4.5)},
		"beat": ["09:40", "Fri", "18 Sep", "Collect your room key", ""],
		"shots": {"start": [Vector3(1.3, 2.3, -2.4), Vector3(-2.0, 0.6, 2.0), Vector3(-0.3, 1.6, -1.9), Vector3(-2.2, 0.85, 0.9), 14.0]},
		"arrive": [
			[["Shot", Vector3(-0.3, 1.6, 0.9), Vector3(-2.35, 0.95, -0.75), "cut"], ["Facilitator", [], "pose:stand_chart", 5.0]],
			[["Seq", [["Wait", 1.8], ["Facilitator", [], "pose:stand_key", 5.0], ["Wait", 0.6], ["Player", [], "pose:stand_take", 180.0]]], ["Lines", 0]],
			[["Shot", Vector3(-1.15, 1.45, -0.05), Vector3(-2.3, 1.08, -1.25), "cut"], ["Facilitator", [], "pose:chat_talk", 5.0], ["Lines", 1]],
			[["Shot", Vector3(0.6, 1.6, 1.0), Vector3(-2.1, 1.0, -0.4), "cut"], ["Player", [], "stop", 180.0], ["Facilitator", [], "stop", 5.0]],
		],
		"moves": {
			1021: [[["Shot", Vector3(-0.95, 1.45, -1.35), Vector3(-2.1, 1.0, 0.1), "cut"], ["Player", [], "pose:chat_talk", 180.0], ["Wait", 1.4]],
				[["Shot", Vector3(-1.15, 1.45, -0.05), Vector3(-2.3, 1.08, -1.25), "cut"], ["Facilitator", [], "pose:chat_laugh", 5.0], ["Reply"]]],
			1022: [[["Shot", Vector3(-0.95, 1.45, -1.35), Vector3(-2.1, 1.0, 0.1), "cut"], ["Player", [], "pose:stand_nod", 180.0], ["Wait", 1.4]],
				[["Shot", Vector3(-0.6, 1.6, 0.4), Vector3(-2.3, 1.0, -1.2), "cut"], ["Facilitator", [], "pose:stand_point", 5.0], ["Reply"]]],
			1023: [[["Shot", Vector3(-0.95, 1.45, -1.35), Vector3(-2.1, 1.0, 0.1), "cut"], ["Player", [], "pose:stand_got_key", 180.0], ["Wait", 2.4]],
				[["Shot", Vector3(-1.15, 1.45, -0.05), Vector3(-2.3, 1.08, -1.25), "cut"], ["Facilitator", [], "pose:stand_nod", 5.0], ["Reply"]]],
			1024: [[["Shot", Vector3(-0.95, 1.45, -1.35), Vector3(-2.1, 1.0, 0.1), "cut"], ["Player", [], "pose:stand_sad", 180.0], ["Wait", 1.0]],
				[["Shot", Vector3(1.5, 1.6, 2.4), Vector3(-1.6, 1.0, -0.2), "cut"], ["Player", [Vector3(0.6, 0, 1.6)], "stop", 60.0], ["Facilitator", [], "pose:stand_wave", 30.0], ["Reply"]]],
		},
		"closing": [  # off to the Block C stairwell
			[["Shot", Vector3(4.6, 1.7, 6.6), Vector3(1.4, 0.8, 2.4), "cut"], ["At", "Player", Vector3(-0.4, 0, 1.8), 75.0], ["Pan", Vector3(5.6, 1.7, 7.0), Vector3(4.2, 0.8, 3.8), 3.4]],
			[["Player", [Vector3(5.6, 0, 3.9)], "stop", 75.0]],
		],
		"during": [
			[["", "The senior Ta'aruf facilitator in a crisp vest checks your slip and slides a brass key across the table."]],
			[["FACILITATOR", "Room 304, third floor. Alone ah? Where are you from? Long drive to Gombak?"]],
		],
	},
	{
		"room": "res://scenes/mahallah_room.tscn", "item": 103,
		"title": "Room 304 & The Hidden Pillbox", "mood": "act1",
		"beat": ["13:00", "Fri", "18 Sep", "Settle in, then rest on your bed before the 14:45 briefing", ""],
		"spawn": [Vector3(0.1, 0.1, 3.0), 160.0],
		"place": {"Haris": [Vector3(3.25, 0.1, -0.35), -80.0, "pose:stand_tangle"]},
		"shots": {"start": [Vector3(-1.45, 2.0, 2.75), Vector3(2.0, 0.8, 0.45), Vector3(-0.95, 1.75, 2.2), Vector3(2.6, 0.9, 0.0), 7.0]},
		"hold_shot": true,
		"opening": [
			[["Player", [Vector3(0.25, 0, 2.0)], "stop", 128.0], ["Lines", 0]],
			[ROOM_HARIS, ["At", "Player", Vector3(1.45, 0, -0.3), 92.0], ["Haris", [], "pose:stand_caught", -88.0], ["Lines", 1]],
			[["Haris", [], "stop", -88.0], ["Lines", 2]],
			[ROOM_YOU, ["Player", [], "pose:stand_wave", 92.0], ["Lines", 3]],
			[ROOM_HARIS, ["Player", [], "stop", 92.0], ["Haris", [], "pose:chat_talk", -88.0], ["Lines", 4]],
			[ROOM_YOU, ["Player", [], "pose:stand_awkward", 92.0], ["Lines", 5]],
			[ROOM_HARIS, ["Player", [], "stop", 92.0], ["Haris", [], "pose:chat_laugh", -88.0], ["Lines", 6]],
			[["Haris", [Vector3(2.66, 0, -0.61)], "stop", -34.0]],  # back to his desk while you unpack
		],
		"arrive": [  # Haris at his wardrobe; then on his bed, phone out
			[["Shot", Vector3(0.95, 1.5, -1.05), Vector3(2.95, 0.95, 0.1), "cut"], ["At", "Player", Vector3(0.6, 0, 1.4), 120.0], ["At", "Haris", Vector3(2.95, 0, -0.1), 0.0]],
			[["Haris", [], "pose:stand_zip", 0.0], ["Pan", Vector3(1.5, 1.4, -0.95), Vector3(2.95, 0.95, 0.05), 5.0], ["Lines", 7]],
			[["Haris", [], "pose:stand_shut", 0.0], ["Lines", 8]],
			[["Turn", "Haris", -60.0, 0.4]],
			[["Haris", [], "pose:chat_talk", -60.0], ["Lines", 9]],
			[["Shot", Vector3(1.75, 1.7, 0.3), Vector3(3.8, 1.3, -0.1), "cut"], ["At", "Player", Vector3(2.3, 0, -0.75), 80.0], ["At", "Haris", Vector3(4.0, 0.13, -0.25), -90.0]],
			[["Haris", [], "sit", -90.0]],
			[["Haris", [], "pose:sit_phone", -90.0]],
		],
		"moves": {
			1031: [[ROOM_BED_YOU, ["Player", [], "pose:chat_talk", 75.0], ["Haris", [], "sit", -90.0], ["Wait", 1.6]], [ROOM_BED, ["Player", [], "stop", 75.0], ["Haris", [], "pose:sit_chat", -80.0], ["Reply"]]],
			1032: [[ROOM_BED_YOU, ["Player", [], "pose:stand_count", 75.0], ["Haris", [], "sit", -90.0], ["Wait", 2.4]], [ROOM_BED, ["Player", [], "stop", 75.0], ["Haris", [], "pose:sit_laugh", -80.0], ["Reply"]]],
			1033: [[ROOM_BED_YOU, ["Player", [], "pose:stand_cheer", 75.0], ["Haris", [], "sit", -90.0], ["Wait", 1.6]], [ROOM_BED, ["Player", [], "stop", 75.0], ["Haris", [], "pose:sit_fist", -80.0], ["Reply"]]],
			1034: [[ROOM_BED_YOU, ["Player", [], "pose:stand_sad", 75.0], ["Haris", [], "sit", -90.0], ["Wait", 1.6]], [ROOM_BED, ["Player", [], "stop", 75.0], ["Haris", [], "pose:sit_soften", -80.0], ["Reply"]]],
		},
		"closing": [  # your own bed, a breath before the briefing
			[["Shot", Vector3(2.7, 1.8, 1.7), Vector3(3.85, 0.95, 3.2), "cut"], ["At", "Player", Vector3(3.75, 0.13, 3.15), 180.0]],
			[["Player", [], "sit", 180.0]],
			[["Player", [], "pose:sit_exhale", 180.0], ["Wait", 2.2]],
		],
		"during": [
			[["", "You push open the heavy wooden door of Room 304, bracing yourself for an awkward nod from a stranger. Instead, a guy your age is tangled waist-deep in a navy-blue fitted bedsheet, losing the fight with his mattress."]],
			[["", "He freezes, peeks out from behind the fabric, and bursts out laughing."]],
			[["HARIS", "Assalamualaikum! Give me five seconds—I swear this bedsheet is winning the fight. I'm Haris, by the way. KICT."]],
			[["YOU", "Waalaikumussalam. KICT too."]],
			[["HARIS", "No way! Wait—did you come with anyone from your old school?"]],
			[["YOU", "No. Just me."]],
			[["HARIS", "Seriously? Same here! Everyone from my batch went down south. Looks like it's you and me against Gombak, bro."]],
			[["", "As you unpack, you turn to ask where the wall socket is, and catch Haris zipping a small padded black medical pouch and sliding it beneath his folded baju Melayu."]],
			[["", "He notices you looking and closes the wardrobe door with a smooth, practiced smile."]],
			[["HARIS", "Just travel stuff my mom overpacked. You know how mothers are—panadol, plasters, enough minyak angin for a whole battalion."]],
		],
	},
	{  # side by side at your desk, Haris (4.35) at your right on a spare stool, his laptop between you
		"room": "res://scenes/mahallah_room.tscn", "item": 104, "auto": true,
		"title": "Surviving the Online Briefings", "mood": "act1",
		"beat": ["14:45", "Fri", "18 Sep", "Watch the online briefings with Haris", ""],
		"spawn": [Vector3(3.3, 0.1, 2.2), 180.0, "sit"],
		"place": {"Haris": [Vector3(4.35, 0.27, 2.2), 180.0, "pose:sit_screen"], "Laptop": [Vector3(3.8, 0.88, 1.5)]},
		"props": {"StoolYou": ["stool", Vector3(3.3, 0.1, 2.2)], "StoolHaris": ["stool", Vector3(4.35, 0.1, 2.2)], "Glow": ["laptop_glow", Vector3(3.8, 1.15, 1.6)]},
		"shots": {"start": [Vector3(2.75, 1.95, 3.6), Vector3(3.85, 0.95, 1.5), Vector3(3.05, 1.8, 3.35), Vector3(3.85, 0.95, 1.5), 8.0]},
		"arrive": [
			[["Player", [], "pose:sit_screen", 180.0], ["Lines", 0]],
			[DESK_YOU, ["Player", [], "pose:sit_worry", 180.0], ["Lines", 1]],
			[DESK_BOTH, ["Haris", [], "pose:sit_nudge", 180.0], ["Lines", 2]],
		],
		"moves": {
			1041: [[DESK_YOU, ["Player", [], "pose:sit_write", 180.0], ["Wait", 2.0]], [DESK_BOTH, ["Haris", [], "pose:sit_peek", 180.0], ["Reply"]]],
			1042: [[DESK_YOU, ["Player", [], "pose:sit_ask", 180.0], ["Wait", 1.4]], [DESK_BOTH, ["Haris", [], "pose:sit_laugh", 180.0], ["Reply"]]],
			1043: [[["Shot", Vector3(3.75, 1.35, 1.05), Vector3(3.35, 1.2, 2.2), "cut"], ["Player", [], "pose:sit_hands", 180.0], ["Wait", 2.6]], [DESK_BOTH, ["Haris", [], "pose:sit_peek", 180.0], ["Reply"]]],
			1044: [[DESK_BOTH, ["Player", [], "pose:sit_stretch", 180.0], ["Wait", 1.4]], [["Haris", [], "pose:sit_stretch", 180.0], ["Reply"]]],
		},
		"closing": [  # laptop shut, up and off to dinner
			[["Shot", Vector3(2.5, 2.1, 4.1), Vector3(3.85, 0.9, 1.9), "cut"], ["Haris", [], "pose:sit_reach", 180.0], ["Player", [], "sit", 180.0], ["Wait", 0.5]],
			[["Show", "Glow", false], ["Show", "Laptop", false], ["Wait", 0.4]],
			[["Haris", [Vector3(4.2, 0, 2.6)], "stop", -110.0], ["Player", [Vector3(3.3, 0, 2.5)], "stop", 120.0]],
		],
		"during": [
			[["", "Your student Wi-Fi login hasn't activated yet, so Haris props his laptop right in the middle of the shared desk and you both watch the CELPAD and CCC broadcasts together."]],
			[["", "On screen, slides flash past: English Proficiency Test. Arabic Proficiency Test. Fardhu Ain Test. Tomorrow already looks packed, and your chest tightens at the thought of an unfamiliar exam hall."]],
			[["HARIS", "Relax, bro. If we fail Arabic, we just learn it together. At least neither of us has to suffer alone."]],
		],
	},
	{
		"room": "res://scenes/cafe.tscn", "item": 105,
		"title": "First Dinner at the Mahallah Cafe", "mood": "golden",
		"beat": ["19:30", "Fri", "18 Sep", "Meet Haris at the drink stall", ""],
		"spawn": [Vector3(-2.6, 0.1, 8.8), 180.0],
		"gait": "_plate",
		"talk": "Haris",
		"cast": {"Haris": ["haris", Vector3.ZERO, 180.0]},
		"props": {"Bench": ["stone_bench", Vector3(-3.6, 0.08, 13.6), 180.0]},
		"shots": {"start": [Vector3(-1.2, 1.5, 6.7), Vector3(-2.6, 0.95, 8.8), Vector3(-1.5, 1.4, 7.0), Vector3(-2.6, 0.95, 8.8), 4.0]},
		"hold_shot": true,
		"opening": [
			[["Lines", 11], ["Seq", [["Wait", 3.0], ["Shot", Vector3(-4.4, 2.9, 12.0), Vector3(-1.0, 0.8, 3.0), "cut"], ["Pan", Vector3(-3.2, 2.4, 10.8), Vector3(-0.6, 0.8, 2.5), 5.0]]]],
		],
		"arrive": [
			[["Shot", Vector3(1.7, 1.45, 3.4), Vector3(0.15, 0.95, 1.8), "cut"], ["At", "Player", Vector3(-1.3, 0, 4.2), 145.0], ["Haris", [], "pose:stand_swallow", 60.0], ["Lines", 0]],
			[["Haris", [], "pose:stand_temple", -30.0], ["Shot", Vector3(-0.75, 1.55, 3.9), Vector3(0.2, 1.05, 1.9), "cut"], ["Wait", 1.9]],
			[["Gait", "Haris", "_cups"], ["Haris", [Vector3(-0.55, 0, 3.05)], "stop", -30.0], ["Shot", Vector3(0.9, 1.6, 5.0), Vector3(-0.8, 0.9, 3.3), "cut"], ["Lines", 1]],
			[["Lines", 2]],
		],
		"moves": {
			1051: [
				[["Shot", Vector3(-6.9, 2.1, 8.0), Vector3(-3.9, 0.85, 5.9), "cut"], ["Player", [Vector3(-2.0, 0, 6.7), Vector3(-3.3, 0, 6.9)], "stop", -140.0], ["Haris", [Vector3(-1.4, 0, 6.6), Vector3(-2.5, 0, 7.4)], "stop", -130.0],
					["Seq", [["Wait", 1.6], ["DinerB1", [], "pose:sit_wave", 20.0]]]],
				[["Lines", 3]],
				[["DinerB1", [], "pose:sit_chat", 0.0], ["DinerB2", [], "pose:sit_chat", 0.0], ["Player", [Vector3(-4.35, 0, 6.8), Vector3(-4.35, 0, 6.1)], "pose:sit_eat", 180.0], ["Haris", [Vector3(-5.35, 0, 7.4), Vector3(-5.35, 0, 6.1)], "stop", 180.0]],
				[["Shot", Vector3(-7.0, 1.7, 5.9), Vector3(-4.8, 1.0, 5.5), "cut"], ["Haris", [], "pose:sit_laugh", 180.0], ["DinerB1", [], "pose:sit_laugh", 0.0], ["Lines", 4]],
				CAFE_FRESH, CAFE_KEROPOK,
			],
			1052: [
				[["Shot", Vector3(-1.9, 2.0, 8.1), Vector3(-4.4, 0.7, 5.6), "cut"], ["DinerB1", [Vector3(-3.6, 0, 4.9), Vector3(-3.0, 0, 7.4), Vector3(-2.9, 0, 8.9)], "leave"],
					["DinerB2", [Vector3(-6.1, 0, 4.9), Vector3(-6.1, 0, 7.2), Vector3(-4.6, 0, 9.0)], "leave"], ["Lines", 5]],
				[["Shot", Vector3(-6.9, 2.1, 8.0), Vector3(-3.9, 0.85, 5.9), "cut"], ["At", "Player", Vector3(-2.6, 0, 6.7), -90.0], ["At", "Haris", Vector3(-1.8, 0, 6.8), -90.0], ["Player", [Vector3(-4.35, 0, 6.8), Vector3(-4.35, 0, 6.1)], "pose:sit_eat", 180.0], ["Haris", [Vector3(-3.4, 0, 7.4), Vector3(-5.35, 0, 7.4), Vector3(-5.35, 0, 6.1)], "stop", 180.0]],
				CAFE_SEATED,
				CAFE_FRESH, CAFE_KEROPOK,
			],
			1053: [  # the bench outside: you first, then you wave Haris over
				[["Shot", Vector3(-1.2, 1.7, 11.6), Vector3(-2.4, 0.8, 8.6), "cut"], ["At", "Player", Vector3(-2.2, 0, 7.2), 0.0], ["Pan", Vector3(-1.2, 1.7, 15.2), Vector3(-3.6, 0.8, 13.2), 3.4], ["Player", [Vector3(-2.4, 0, 10.4), Vector3(-3.15, 0, 13.0)], "stop", 0.0]],
				[["Shot", Vector3(-4.6, 1.5, 15.6), Vector3(-3.0, 0.9, 12.6), "cut"], ["Gait", "Player", ""], ["Player", [], "pose:stand_wave", 170.0], ["At", "Haris", Vector3(-2.4, 0, 9.4), 0.0], ["Lines", 6]],
				[["Haris", [Vector3(-3.0, 0, 11.6), Vector3(-4.05, 0, 12.9), Vector3(-4.05, 0, 13.55)], "stop", 0.0]],
				[["At", "Player", Vector3(-3.15, 0, 13.55), 0.0], ["Haris", [], "sit", 0.0], ["Shot", Vector3(-2.3, 1.45, 16.0), Vector3(-3.6, 1.0, 13.5), "cut"]],
				[["Player", [], "sit", 0.0]],
				[["Player", [], "pose:sit_eat", 0.0], ["Haris", [], "pose:sit_exhale", 0.0], ["Wait", 1.8]],
				[["Shot", Vector3(-3.5, 1.45, 15.1), Vector3(-4.0, 1.2, 13.5), "cut"], ["Haris", [], "pose:sit_tired", 0.0], ["Lines", 7]],
				[["Shot", Vector3(-3.5, 1.6, 15.7), Vector3(-3.6, 1.05, 13.5), "cut"], ["Haris", [], "pose:sit_peek", 0.0], ["Lines", 8]],
			],
			1054: [
				[["Shot", Vector3(-1.9, 1.45, 2.9), Vector3(-1.25, 1.0, 4.2), "cut"], ["Gait", "Player", ""], ["Player", [], "pose:stand_lost", 200.0], ["Wait", 0.1]],
				[["Player", [], "pose:phone", 200.0], ["Wait", 1.8]],
				[["Shot", Vector3(-4.0, 1.6, 7.6), Vector3(-1.0, 0.95, 3.6), "cut"], ["Player", CAFE_EXIT, "leave"], ["Seq", [["Wait", 0.9], ["Haris", [], "pose:stand_stunned", -20.0], ["Lines", 9]]]],
				[["Shot", Vector3(-1.4, 1.4, 4.5), Vector3(-0.55, 1.05, 3.05), "cut"], ["Haris", [], "pose:stand_stunned", -20.0], ["Wait", 2.2]],
				[["Fade", "out"]],
				[["Lines", 10]],
			],
		},
		"during": [
			[["", "As you reach the drink stall, Haris steps over from the water dispenser, where a second earlier you glimpsed him dry-swallowing a small white tablet."]],
			[["", "He spots you watching, taps his temple with a grin, and walks up holding two cups of iced teh o' limau."]],
			[["HARIS", "Vitamin C, bro. Cannot afford to catch a flu during orientation week."]],
			[["", "You walk over holding your plate. \"Hey, mind if we join you? We're new here!\" One of the seniors grins and scoots a chair out."], ["SENIOR", "Of course, sit lah! Welcome to IIUM!"]],
			[["", "You and Haris spend dinner trading jokes with the whole table."]],
			[["", "A pair of students stand up and bus their trays. You and Haris slip into the warm little corner table by the string lights, talking comfortably, just the two of you."]],
			[["", "You carry your plate out to the quiet stone bench beneath the walkway trees and wave Haris over. The evening air is cool, and the chatter inside softens to a cozy hum."]],
			[["HARIS", "You know, back in secondary school, people always put me in a box the moment they met me. It's nice... starting fresh."]],
			[["", "He smiles, though for half a second his eyes look tired. Then he laughs and steals a keropok off your plate."]],
			[["", "You turn and walk back toward the Mahallah exit without Haris, leaving him briefly surprised with both drinks in hand."]],
			[["", "Back in the quiet of Room 304, you eat alone while the campus hums outside."]],
			[["", "After Maghrib, Haris invites you down to the Mahallah Cafe for your first proper dinner on campus. You're already carrying a warm plate of nasi goreng; Haris is ordering at the drink stall."]],
		],
	},
	{  # twelve in the circle besides you, seat by seat from your right; the microphone comes round to you
		"room": "res://scenes/musolla.tscn", "item": 106,
		"title": "Placement Tests & My Mahallah My Second Home", "mood": "act1",
		"beat": ["20:00", "Sun", "20 Sep", "Join your usrah circle at the musolla", ""],
		"spawn": [Vector3(8.3, 0.1, 8.5), -138.0],  # by the front-right corner, facing into the hall
		"cast": USRAH_CAST,
		"shots": {"start": [Vector3(7.8, 3.6, 6.6), Vector3(2.6, 0.4, 0.4), Vector3(6.6, 2.8, 5.4), Vector3(2.8, 0.4, 0.6), 7.0]},
		"hold_shot": true,
		"intro": [
			["", "The weekend blurs into exam slips and waves of Former-CFS students arriving with mountains of luggage. Inside the quiet interior and hall of the Mahallah Musolla, you have a brief window to look around."],
		],
		"arrive": [
			[["Shot", Vector3(6.0, 3.1, 5.4), Vector3(3.0, 0.4, 0.7), "cut"], ["Player", [Vector3(3.04, 0, 2.74)], "floor", 180.0], ["Pan", Vector3(5.0, 2.5, 5.2), Vector3(3.0, 0.4, 0.7), 6.0]],
			[["Circle4", [], "pose:sit_mic", -69.0], ["Lines", 0]],
			[["Shot", Vector3(2.2, 1.0, 0.1), Vector3(5.0, 0.62, 0.4), "cut"], ["Pan", Vector3(2.2, 1.0, 0.5), Vector3(4.6, 0.62, 2.0), 4.5], ["Circle4", [], "floor", -69.0], ["Circle3", [], "pose:sit_mic", -97.0], ["Wait", 1.5]],
			[["Circle3", [], "floor", -97.0], ["Circle2", [], "pose:sit_mic", -125.0], ["Wait", 1.5]],
			[["Circle2", [], "floor", -125.0], ["Haris", [], "pose:sit_mic", -152.0], ["Wait", 1.5]],
			[USRAH_YOU, ["Haris", [], "pose:sit_thumbs", -152.0], ["Player", [], "pose:sit_mic", 180.0], ["Lines", 1]],
			USRAH_LOOK,
		],
		"moves": {
			1061: [[USRAH_FACE, ["Wait", 1.8]], [["Shot", Vector3(3.5, 1.05, 0.7), Vector3(2.5, 0.65, -1.2), "cut"], ["Circle", [], "pose:sit_wave", 14.0], ["Circle6", [], "pose:sit_chat", -14.0], ["Circle8", [], "pose:sit_nod", 41.0], ["Reply"]]],
			1062: [[USRAH_FACE, ["Wait", 1.8]], USRAH_LAUGH, [["Wait", 1.2]], [["Shot", Vector3(3.3, 1.05, 0.9), Vector3(1.9, 0.6, 2.4), "cut"], ["CircleStudent", [], "pose:sit_chat", 152.0], ["Reply"]]],
			1063: [[USRAH_FACE, ["Wait", 1.8]], [USRAH_ACROSS, ["Circle", [], "pose:sit_nod", 14.0], ["Circle5", [], "pose:sit_nod", -42.0], ["Circle9", [], "pose:sit_nod", 69.0], ["Player", [], "floor", 180.0], ["CircleStudent", [], "pose:sit_mic", 152.0], ["Lines", 2]]],
			1064: [[USRAH_FACE, ["Player", [], "pose:sit_rush", 180.0], ["Wait", 2.2]], [["Player", [], "pose:sit_shrink", 180.0], ["CircleStudent", [], "pose:sit_mic", 152.0], USRAH_YOU, ["Haris", [], "pose:sit_tap", -152.0], ["Lines", 3]]],
		},
		"during": [
			[["", "By Sunday night at 20:00, the Mahallah Musolla hall is packed for My Mahallah My Second Home. Facilitators split everyone into tight usrah circles across the carpeted floor."]],
			[["", "The microphone travels from hand to hand, one nervous introduction at a time. Haris gives you an encouraging thumbs-up as it lands in your lap. Twelve pairs of eyes turn toward you."]],
			[["", "A couple of polite nods around the circle as the microphone moves quietly to the next student."]],
			[["", "A brief awkward hush as you hand off the mic. Haris gives you a subtle, reassuring tap on the shoulder."]],
		],
	},
	{
		"room": "res://scenes/musolla.tscn", "item": 107, "mood": "act1",
		"auto": true, "fade": true,
		"beat": ["20:30", "Sun", "20 Sep", "Come up with a group chant", ""],
		"spawn": [Vector3(3.04, 0.1, 2.74), 180.0, "floor"],
		"cast": USRAH_CAST,
		"shots": {"start": [Vector3(0.3, 2.3, 3.9), Vector3(3.0, 0.4, 0.7), Vector3(1.2, 1.7, 4.3), Vector3(3.0, 0.45, 0.7), 8.0]},
		"arrive": [
			[["Player", [], "pose:sit_stuck", 180.0], ["Haris", [], "pose:sit_stuck", -152.0], ["Circle", [], "pose:sit_shrink", 14.0], ["Circle5", [], "pose:sit_stuck", -42.0], ["Circle9", [], "pose:sit_stuck", 69.0], ["Lines", 0]],
			[USRAH_ACROSS],
		],
		"moves": {
			1071: [
				[USRAH_FACE, ["Player", [], "pose:sit_pitch", 180.0], ["Wait", 2.2]],
				[USRAH_ACROSS, ["Reply"]],
				[["Shot", Vector3(5.6, 2.7, 4.2), Vector3(3.0, 0.5, 0.7), "cut"], ["Pan", Vector3(4.2, 2.5, 5.0), Vector3(3.0, 0.5, 0.7), 5.0], ["Claps", USRAH_CIRCLE, 8], ["Lines", 1]],
				USRAH_LAUGH, [["Wait", 1.2]],
			],
			1072: [
				[USRAH_YOU, ["Player", [], "pose:sit_whisper", 180.0], ["Haris", [], "pose:sit_peek", -152.0], ["Wait", 2.6]],
				[["Player", [], "floor", 180.0], ["Haris", [], "pose:sit_pitch", -152.0], ["Reply"]],
				[["Claps", ["Haris"], 3]],
				[["Shot", Vector3(5.6, 2.7, 4.2), Vector3(3.0, 0.5, 0.7), "cut"], ["Pan", Vector3(4.2, 2.5, 5.0), Vector3(3.0, 0.5, 0.7), 5.0], ["Claps", USRAH_CIRCLE, 6], ["Lines", 2]],
			],
			1073: [
				[USRAH_FACE, ["Player", [], "pose:sit_ask", 180.0], ["Wait", 1.6]],
				[USRAH_ACROSS, ["Circle", [], "pose:sit_nod", 14.0], ["Reply"]],
				[["Shot", Vector3(5.6, 2.7, 4.2), Vector3(3.0, 0.5, 0.7), "cut"], ["Pan", Vector3(4.2, 2.5, 5.0), Vector3(3.0, 0.5, 0.7), 5.0], ["Seq", [["Claps", USRAH_CIRCLE, 4], ["Wait", 0.5], ["Claps", USRAH_CIRCLE, 4]]], ["Lines", 3]],
			],
			1074: [
				[USRAH_FACE, ["Player", [], "pose:sit_shrink", 180.0], ["Wait", 2.4]],
				[["Shot", Vector3(3.0, 1.3, 1.0), Vector3(3.9, 1.0, -2.2), "cut"], ["Claps", ["Facilitator"], 2]],
				[["Facilitator", [], "pose:chat_talk", -10.0], ["Reply"]],
				[USRAH_FACE, ["Pan", Vector3(2.9, 1.0, 1.35), Vector3(3.04, 0.62, 2.74), 4.0], ["Lines", 4]],
			],
		},
		"during": [
			[["", "Ten minutes later, the facilitator asks each circle to invent a group chant. Five minutes in, your circle is stuck in awkward silence. A catchy rhythm has been sitting in your head the whole time."]],
			[["", "By the second try, the whole circle is clapping in sync and grinning."]],
			[["", "The circle nods along and adopts your beat."]],
			[["", "The group rehearses it cleanly twice and nails the timing."]],
			[["", "You feel a tiny twinge of wish-you-had-spoken-up."]],
		],
	},

	# ---------------- ACT II: CONFRONTATION ----------------
	{
		"room": "res://scenes/left_side_mosque.tscn", "item": 0,
		"title": "Act II\nSea of White at SHAS Mosque",
		"beat": ["08:20", "Mon", "21 Sep", "Cross the plaza to SHAS Mosque", "Thousands of people. All in white."],
		"spawn": [Vector3(0.3, 0, 3.6), 180.0],
		"cast": {"Haris": ["haris", Vector3(-0.45, 0, 12.45), 180.0]},  # beside the spawn (cast is waypoint-relative)
		"dress": "formal",  # white long sleeves, black trousers/skirt, black tie (scenes/dress_code.gd)
		"follow": "Haris",
		"shots": {"start": [Vector3(0, 7.0, 1.0), Vector3(0, 4.2, -14.0), Vector3(0, 2.3, 7.8), Vector3(0, 1.3, 0.0), 3.6]},
		"opening": [[["Wait", 3.4]]],
		"midway": {
			"trigger": "CutsceneTrigger",
			"moves": [  # Haris stumbles to the left tree's planter; you stop beside him
				[["Shot", Vector3(-1.3, 1.15, 0.0), Vector3(-2.5, 0.7, -2.3)], ["Haris", [Vector3(-2.1, 0, -2.0), Vector3(-2.5, 0, -2.3)], "lean", 0.0], ["Player", [Vector3(-1.5, 0, -2.0)], "stop", -107.0]],
				[["Pan", Vector3(-1.75, 1.05, -0.75), Vector3(-2.5, 0.85, -2.3), 5.0], ["Lines", 0]],
				[["Shot", Vector3(-2.75, 1.25, -0.95), Vector3(-1.5, 0.95, -2.05), "cut"], ["Player", [], "pose:stand_catch", -107.0], ["Lines", 1]],
				[["Shot", Vector3(-1.95, 1.0, -0.85), Vector3(-2.5, 0.92, -2.3), "cut"], ["Haris", [], "pose:lean_wave", 0.0], ["Lines", 2]],
				[["Shot", Vector3(-2.2, 1.35, 0.1), Vector3(-2.0, 0.85, -2.15), "cut"], ["Haris", [], "pose:chat_talk", 60.0], ["Player", [], "stop", -107.0], ["Lines", 3]],
			],
		},
		"during": [
			[["", "Walking across the outdoor plaza toward SHAS Mosque before the 08:30 STADD briefing, the sheer scale of the crowd makes your shoulders tense. Halfway across the courtyard, Haris abruptly stops and leans his shoulder heavily against one of the shade trees, his chest heaving."]],
			[["YOU", "Haris? You okay?"]],
			[["", "Haris forces a breath and waves his hand, though his knuckles are white against the bark."]],
			[["HARIS", "Yeah—yeah, heat just hits different on an empty stomach, bro. Come on, before STADD locks the back doors."]],
		],
	},
	{  # Act II-1 part 2: cast positions are relative to the waypoint, your seat at (-1.2, -0.1)
		"room": "res://scenes/shas_prayer_hall.tscn", "item": 108,
		"beat": ["09:20", "Mon", "21 Sep", "Find a spot in the Main Prayer Hall", ""],
		"spawn": [Vector3(0, 0, 4.2), 180.0],
		"dress": "formal",
		"rows": {"fill": 0.5, "empty": [Vector2(-1.2, -0.1), Vector2(-1.9, -0.1)]},
		"cast": {"Haris": ["haris", Vector3(0.45, 0, 4.65), 180.0], "Facilitator": ["facilitator_m", Vector3(1.3, 0, -5.5), 0.0, "gait:_stack"]},
		"hold_shot": true,
		"opening": [[["Wait", 3.2]]],
		"follow": "Haris",
		"shots": {"start": [Vector3(2.6, 4.4, 5.4), Vector3(-0.6, 0.2, -3.0), Vector3(0.6, 2.2, 6.4), Vector3(-0.4, 0.6, -2.0), 3.6]},
		"arrive": [  # you and Haris sit down, then the facilitator comes down the aisle to your row
			[["Shot", Vector3(1.2, 2.2, -2.6), Vector3(-1.2, 0.4, 1.0), "cut"], ["Player", [Vector3(-1.2, 0, -0.1)], "floor", 180.0], ["Haris", [Vector3(-1.2, 0, 0.5), Vector3(-1.9, 0, -0.1)], "floor", 180.0], ["Lines", 0]],
			[["At", "Facilitator", Vector3(0.1, 0, -3.6), 0.0], ["Shot", Vector3(-0.75, 1.5, 1.4), Vector3(0.1, 0.9, -1.8), "cut"], ["Haris", [], "pose:sit_exhale", 180.0], ["Lines", 1],
				["Facilitator", [Vector3(0.1, 0, -0.5)], "stop", -80.0]],
			[["Shot", Vector3(-1.1, 1.0, -1.5), Vector3(0.05, 1.05, -0.45), "cut"], ["Lines", 2]],
			[HALL_BOTH, ["Player", [], "pose:sit_left", 170.0]],
		],
		"moves": {
			1081: [  # A: take half the stack, hand them out down the aisle row by row
				[HALL_BOTH, ["Player", [Vector3(-0.45, 0, -0.3)], "pose:stand_take", 90.0], ["Facilitator", [], "pose:stand_handout", -80.0]],
				[["Wait", 0.6]],
				[["Gait", "Player", "_stack"], ["Facilitator", [], "pose:stand_nod", -80.0]],
				[["Shot", Vector3(1.0, 1.7, 0.3), Vector3(-0.8, 0.6, 2.3), "cut"], ["Player", [Vector3(-0.35, 0, 1.9)], "pose:stand_handout", -90.0], ["Go", "Facilitator", [Vector3(0.6, 0, -0.5), Vector3(0.6, 0, -4.5)]]],
				[["Wait", 0.9]],
				[["Player", [Vector3(0.3, 0, 1.9)], "pose:stand_handout", 90.0]],
				[["Wait", 0.9]],
				[["Shot", Vector3(0.0, 2.3, 7.2), Vector3(0.0, 0.6, 2.6), "cut"], ["Player", [Vector3(-0.3, 0, 3.9)], "pose:stand_handout", -90.0]],
				[["Wait", 0.9]],
				[["Player", [], "pose:stand_handout", 90.0], ["Wait", 0.9]],
			],
			1082: [  # B: take a few sitting down and pass them round your spot
				[["Shot", Vector3(-1.6, 1.15, -1.6), Vector3(-0.8, 0.7, -0.15), "cut"], ["Facilitator", [Vector3(-0.55, 0, -0.35)], "pose:stand_handout", -90.0], ["Player", [], "pose:sit_reach", 110.0]],
				[["Wait", 0.9]],
				[HALL_BOTH, ["Go", "Facilitator", [Vector3(0.1, 0, 0.6), Vector3(0.1, 0, 4.6)]], ["Player", [], "pose:sit_handout", 0.0]],
				[["Wait", 1.2]],
				[["Haris", [], "pose:sit_take", 90.0], ["Player", [], "pose:sit_handout", -90.0]],
				[["Wait", 1.2]],
				[["Player", [], "floor", 180.0], ["Haris", [], "pose:sit_nod", 180.0], ["Wait", 0.8]],
			],
			1083: [  # C: stay with Haris (the wet wipes offer plays first)
				[["Shot", Vector3(-1.0, 1.05, -1.65), Vector3(-1.75, 0.6, -0.1), "cut"], ["Player", [], "pose:sit_right", 200.0], ["Haris", [], "pose:sit_exhale", 165.0], ["Go", "Facilitator", [Vector3(0.1, 0, 4.6)]]],
				[["Wait", 2.4]],
				[["Haris", [], "pose:sit_soften", 150.0], ["Player", [], "pose:sit_nod", 200.0], ["Wait", 2.0]],
			],
			1084: [  # D: head down over your phone while he moves on
				[["Shot", Vector3(-1.75, 1.0, -1.35), Vector3(-1.0, 0.65, 0.1), "cut"], ["Player", [], "pose:sit_phone", 180.0], ["Facilitator", [], "pose:stand_weary", -80.0]],
				[["Wait", 1.0]],
				[["Facilitator", [Vector3(0.1, 0, 4.6)], "exit", 0.0], ["Pan", Vector3(-1.6, 0.95, -1.1), Vector3(-1.2, 0.6, -0.1), 3.0]],
			],
		},
		"during": [
			[["", "Inside the massive prayer hall, you find a spot near the pillars, surrounded by rows of white-clad freshmen."]],
			[["", "Before the Deputy Rector's Welcoming Session (09:30), a harried facilitator walks down the crowded aisle carrying a towering stack of orientation brochures."]],
			[["FACILITATOR", "Anyone with some energy wanna help hand these out to the rows behind?"]],
		],
		"offers": [
			{"at": "card", "cards": [1083], "item": "wet_wipes",
				"ask": "Haris is still catching his breath, sweat beading on his brow.",
				"yes": "Offer Wet Wipes to Haris", "no": "Keep Them in Bag", "effects": {"A": 5, "C": 5},
				"yes_lines": [
					["", "You pull the cool travel pack from your pocket and hand him a sheet for the sweat on his brow."],
					["HARIS", "(blinks, smiles warmly) Whoa... bro, you actually carry these? You're a lifesaver."],
				],
				"no_lines": [["", "You sit quietly beside him until he catches his breath."]]},
		],
	},
	{  # after the washroom: back in from the entrance, your seat taken (waypoint moved to the aisle beside it)
		"room": "res://scenes/shas_prayer_hall.tscn", "item": 109,
		"fade": true,
		"beat": ["12:00", "Mon", "21 Sep", "Get back to your spot", "Was gone for one minute."],
		"spawn": [Vector3(0, 0, 4.2), 180.0],
		"dress": "formal",
		"rows": {"fill": 1.0, "empty": [Vector2(-1.2, -0.1), Vector2(-1.9, -0.1), Vector2(-1.2, 1.9), Vector2(-1.2, -2.1)]},
		"cast": {"Haris": ["haris", Vector3(-0.7, 0, 0), 180.0, "floor"], "Stranger": ["crowd_student_c", Vector3(0, 0, 0), 180.0, "floor"]},
		"place": {"ActiveWaypoint": [Vector3(-0.45, 0.5, -0.1)]},
		"props": {"YourBag": ["player_bag", Vector3(-1.0, 0, -0.62), 10.0]},
		"hold_shot": true,
		"arrive": [
			[SEAT_WIDE, ["Player", [Vector3(-0.45, 0, -0.1)], "stop", -100.0], ["Lines", 0]],
			[["Shot", Vector3(-1.05, 1.1, -1.75), Vector3(-1.75, 0.65, -0.1), "cut"], ["Haris", [], "pose:sit_shrug", 160.0], ["Lines", 1]],
			[SEAT_WIDE, ["Haris", [], "pose:sit_left", 180.0]],
		],
		"moves": {
			1091: [  # A: he starts, sees the notebook, and takes the free spot a row ahead; you sit by your bag
				[["Shot", Vector3(-1.9, 1.35, -1.7), Vector3(-0.75, 0.8, -0.15), "cut"], ["Player", [], "pose:stand_ask", -100.0], ["Wait", 1.2]],
				[["Shot", Vector3(-0.35, 1.0, -1.6), Vector3(-1.2, 0.6, -0.2), "cut"], ["Player", [], "stop", -100.0], ["Stranger", [], "pose:sit_jolt", 180.0], ["Reply"]],
				[SEAT_WIDE, ["Stranger", [Vector3(-1.45, 0, -1.1), Vector3(-1.2, 0, -2.1)], "floor", 180.0]],
				[["Player", [Vector3(-1.2, 0, -0.1)], "floor", 180.0]],
				[["Haris", [], "pose:sit_nod", 170.0], ["Wait", 1.4]],
			],
			1092: [  # B: he shifts over and you squeeze in beside him
				[["Shot", Vector3(-1.9, 1.35, -1.7), Vector3(-0.75, 0.8, -0.15), "cut"], ["Player", [], "pose:stand_ask", -100.0], ["Wait", 1.2]],
				[["Shot", Vector3(-0.35, 1.0, -1.6), Vector3(-1.2, 0.6, -0.2), "cut"], ["Player", [], "stop", -100.0], ["Stranger", [], "pose:sit_nod", 165.0], ["Reply"]],
				[SEAT_WIDE, ["Stranger", [Vector3(-1.5, 0, -0.1)], "floor", 180.0]],
				[["Player", [Vector3(-0.85, 0, -0.1)], "floor", 180.0]],
				[["Stranger", [], "pose:sit_left", 180.0], ["Wait", 1.4]],
			],
			1093: [  # C: pick up your bag, wave to Haris, take the free spot a row back
				[SEAT_WIDE, ["Player", [Vector3(-0.7, 0, -0.35)], "pose:stand_bend", -140.0]],
				[["Wait", 0.7]],
				[["Show", "YourBag", false], ["Wait", 0.7]],
				[["Shot", Vector3(-2.6, 1.3, -1.7), Vector3(-1.2, 0.8, -0.2), "cut"], ["Player", [], "pose:stand_wave", -90.0], ["Haris", [], "pose:sit_wave", 140.0], ["Lines", 2]],
				[SEAT_BACK, ["Haris", [], "floor", 180.0], ["Player", [Vector3(-0.45, 0, 1.9), Vector3(-1.2, 0, 1.9)], "floor", 180.0]],
				[["Wait", 1.0]],
			],
			1094: [  # D: shift on your feet, look across the rows, then go for the free spot a row back
				[["Shot", Vector3(0.7, 1.5, -1.5), Vector3(-0.6, 0.95, 0.0), "cut"], ["Player", [], "pose:stand_fidget", 160.0], ["Lines", 3], ["Wait", 3.4]],
				[SEAT_BACK, ["Player", [Vector3(-0.45, 0, 1.9), Vector3(-1.2, 0, 1.9)], "floor", 180.0]],
				[["Player", [], "pose:sit_shrink", 180.0], ["Wait", 1.0]],
			],
		},
		"during": [
			[["", "Between the AMAD & CCC Forum and the Finance & Endowment Forum, you step out to the washroom. When you return, a stranger has settled right into your spot next to your bag and notebook."]],
			[["", "Two seats down, Haris gives you a confused shrug."]],
			[["", "Haris gives a small apologetic wave from two seats down."]],
			[["", "The stranger stays focused forward, oblivious, until another row finally opens up."]],
		],
	},
	{  # Act II-2: Haris holds a place in the middle line; you two stand side by side in it (x -0.4 / 0.4)
		"room": "res://scenes/shas_foyer.tscn", "item": 110, "talk": "Haris",
		"title": "The Queue Cutter",
		"beat": ["12:50", "Mon", "21 Sep", "Join Haris in the middle line", "This line hasn't moved in ages."],
		"spawn": [Vector3(-4.3, 0, 3.0), 143.0],
		"dress": "formal",
		"cast": {"Haris": ["haris", Vector3(0, 0, 0), 0.0]},  # under the waypoint, looking out for you
		"line": {
			"who": ["QueueM0", "QueueM1", "QueueM2", "QueueM3", "QueueM4", "QueueM5", "Haris", "Player", "QueueLate0", "QueueLate1", "QueueCutter"],
			"exit": [Vector3(-2.4, 0, -6.1), Vector3(-2.4, 0, 2.9), Vector3(-10, 0, 2.9)],  # between the lines, out through the arch
		},
		"arrive": [
			[  # you step in beside Haris, two more freshmen queue up behind
				["Shot", Vector3(3.2, 3.6, 1.8), Vector3(0, 0.6, -2.4)],
				["Player", [Vector3(0.4, 0, 0.3), Vector3(0.4, 0, -1.6)], "stop", 180.0],
				["Haris", [Vector3(-0.4, 0, -1.6)], "stop", 180.0],
				["QueueLate0", [Vector3(0, 0, 0.9), Vector3(0, 0, -0.65)], "stop", 180.0],
				["QueueLate1", [Vector3(0, 0, 1.6), Vector3(0, 0, 0.1)], "stop", 180.0],
			],
			[["Lines", 0]],
			[  # the line moves up twice while the cutter wanders over, eyes on his phone
				["Queue", 2, ["QueueCutter"]],
				["QueueCutter", [Vector3(2.05, 0, 1.0), Vector3(2.05, 0, -2.6)], "pose:phone", 180.0],
			],
			[["Shot", Vector3(-1.7, 1.45, -4.05), Vector3(-0.1, 0.8, -3.2)]],  # from Haris's side
			[["Lines", 1]],
			[["Queue", 1, ["QueueCutter", "Haris", "Player", "QueueLate0", "QueueLate1"]]],  # a gap opens ahead of you...
			[  # ...and he takes it
				["Shot", Vector3(2.4, 1.7, -5.4), Vector3(0, 0.75, -3.7)],
				["Queue", 1, ["QueueCutter", "Haris", "Player", "QueueLate0", "QueueLate1"]],
				["QueueCutter", [Vector3(2.05, 0, -3.8), Vector3(0, 0, -4.3)], "pose:phone", 180.0],
			],
			[["Lines", 2]],
		],
		"during": [
			[["", "The midday sun beats down outside the foyer. The registration line snakes past the pillars, slow and humid. Haris is clutching his lanyard and dabbing sweat from his forehead."]],
			[["HARIS", "Eh bro, I think I'm melting out here. Hopefully it's our turn soon—"]],
			[
				["", "Before he finishes, a tall senior-looking student in a neat collared shirt slips straight into the gap in front of you both, scrolling on his phone as if nobody is standing there."],
				["QUEUE CUTTER", "(glancing sideways) Just a second, bro. Quick thing."],
			],
		],
		"pre": [
			["HARIS", "(whispering) Uh... did he just cut right in front of us?"],
		],
		"shots": {
			"arrive": [Vector3(2.4, 1.7, -5.4), Vector3(0, 0.75, -3.7)],
			1101: [Vector3(2.4, 1.7, -5.4), Vector3(0, 0.75, -3.7)],
			1102: [Vector3(2.4, 1.7, -5.4), Vector3(0, 0.75, -3.7)],
			1103: [Vector3(1.9, 1.4, -4.6), Vector3(0, 0.8, -2.9)],
			1104: [Vector3(1.9, 1.4, -4.6), Vector3(0, 0.8, -2.9)],
		},
		"moves": {
			1101: [CUTTER_TOLD, CUTTER_SORRY, CUTTER_RETREATS[0], CUTTER_RETREATS[1]],
			1102: [CUTTER_TOLD, CUTTER_SORRY, CUTTER_RETREATS[0], CUTTER_RETREATS[1]],
			1103: [  # C: draw Haris back half a step beside you
				[["Player", [], "pose:reach", -90.0], ["Haris", [], "stop", 90.0]],
				[["Wait", 0.7]],
				[["Haris", [Vector3(-0.4, 0, -2.85)], "back", 180.0], ["Player", [Vector3(0.4, 0, -2.85)], "back", 180.0]],
				[["Wait", 0.8]],
			],
			1104: [  # D: you look away, Haris glances over and shuffles half a step back by himself
				[["Player", [], "pose:stand_sad", 150.0], ["Haris", [], "pose:stand_ponder", 120.0], ["Wait", 1.8]],
				[["Haris", [Vector3(-0.4, 0, -2.85)], "back", 180.0], ["Wait", 0.8]],
			],
		},
		"post": [
			["", "The seconds stretch awkwardly. Haris glances at you, then quietly shuffles half a step back without another word.", "card:1104"],
		],
	},
	{
		"room": "res://scenes/kulliyyah_hall.tscn", "item": 111,
		"title": "The Starving Kitten", "auto": true,  # seated throughout: fourth row, second and third chairs from the aisle
		"beat": ["14:30", "Mon", "21 Sep", "Attend the afternoon safety briefing", ""],
		"spawn": [Vector3(2.8, 0, 0.05), 180.0, "sit"],
		"dress": "formal",
		"rows": {"fill": 1.0, "empty": [Vector2(2.8, 0.05), Vector2(3.7, 0.05)]},
		"cast": {"Haris": ["haris", Vector3(3.7, 0, 1.25), 180.0, "sit"]},
		"place": {"SlideTitle": [Vector3(0, 4.35, -8.74)]},
		"shots": {  # over your shoulder, up at the stage
			"start": [Vector3(3.25, 2.0, 1.4), Vector3(1.6, 1.8, -7.0), Vector3(2.9, 1.9, 0.9), Vector3(1.4, 1.9, -7.0), 5.0],
			"arrive": [Vector3(3.25, 2.0, 1.4), Vector3(1.6, 1.8, -7.0), "cut"],
			1111: [Vector3(2.65, 1.35, -1.05), Vector3(2.85, 0.92, 0.05), "cut"],  # from the desk in front: your hands and face
			1112: [Vector3(2.65, 1.35, -1.05), Vector3(2.85, 0.92, 0.05), "cut"],
			1113: [Vector3(2.65, 1.35, -1.05), Vector3(2.85, 0.92, 0.05), "cut"],
		},
		"moves": {
			1111: [  # A: type the number in, look up to check it against the slide, back to the phone
				[["Player", [], "pose:sit_type", 180.0]],
				[["Wait", 4.6]],
				[["Player", [], "pose:sit", 180.0]],
				[["Wait", 0.6]],
			],
			1112: [  # B: phone up for a quick photo, then pocket it
				[["Player", [], "pose:sit_photo", 180.0]],
				[["Wait", 4.2]],
				[["Player", [], "pose:sit", 180.0]],
				[["Wait", 0.6]],
			],
			1113: [  # C: nod off, jerk awake, nod off again
				[["Player", [], "pose:sit_doze", 180.0]],
				[["Wait", 4.4]],
				[["Player", [], "pose:sit", 180.0]],
				[["Wait", 0.4]],
			],
		},
		"arrive": [
			[["Lines", 0]],
			[["Shot", Vector3(1.0, 1.9, -4.6), Vector3(2.0, 1.55, -7.4), "cut"], ["Lines", 1]],
			[TREMOR_BOTH, ["Haris", [], "pose:sit_nod", 180.0], ["Wait", 1.4]],
		],
		"during": [
			[["", "The afternoon safety briefing wraps up with slides on campus emergencies, clinic hours, and campus security."]],
			[["PRESENTER", "Remember, Ta'aruf students—keep the OSEM emergency hotline saved somewhere accessible. Never assume someone else has it written down."]],
		],
	},
	{
		"room": "res://scenes/mosque_walkway.tscn", "item": 112, "fade": true,
		"beat": ["16:00", "Mon", "21 Sep", "Look under the railing", "Was that a meow?"],
		"dress": "formal",
		"spawn": [Vector3(-3.4, 0, 2.6), 135.0],
		"cast": {"Haris": ["haris", Vector3(-7.7, 0, 2.3), 135.0]},
		"follow": "Haris",
		"hold_shot": true,
		"intro": [
			["", "Stepping out onto the shaded mosque walkway between sessions, you hear a faint, trembling meow from beneath the bushes."],
			["HARIS", "Wait... do you hear that? Look under the railing—tiny thing looks starving."],
		],
		"arrive": [
			[["Shot", Vector3(2.35, 0.5, -0.5), Vector3(3.5, 0.28, -0.75)]],
			[["Wait", 0.9], ["Player", [Vector3(3.1, 0, 0.1)], "pose:kneel", 153.0], ["Haris", [Vector3(4.1, 0, -0.15)], "pose:kneel", -132.0]],
		],
		"shots": {
			"arrive": [Vector3(1.7, 0.95, -0.95), Vector3(3.5, 0.45, -0.2)],
			1121: [Vector3(2.1, 0.8, -0.95), Vector3(3.4, 0.35, -0.25)],
			1122: [Vector3(2.1, 0.8, -0.95), Vector3(3.4, 0.35, -0.25)],
			1124: [Vector3(2.1, 0.8, -0.95), Vector3(3.4, 0.35, -0.25)],
		},
		"interlude": {
			1121: ["You and Haris went to buy cat food at the nearest mart.", "CatFood"],
			1122: ["You and Haris went to buy cat food at the nearest mart.", "CatFood"],
		},
		"moves": {
			1121: FEED_KITTEN,
			1122: FEED_KITTEN,
			1124: [[["Show", "CatFood"]], FEED_KITTEN[0], FEED_KITTEN[1], FEED_KITTEN[2], FEED_KITTEN[3]],
			1123: [  # C: you get up and walk on; Haris follows late and looks back once
				[["Shot", Vector3(1.0, 1.7, 3.6), Vector3(5.0, 0.5, 0.0)],
					["Player", [Vector3(3.5, 0, 1.2), Vector3(7.6, 0, 1.2)], "stop", 90.0],
					["Seq", [["Wait", 1.0], ["Haris", [Vector3(4.4, 0, 1.0), Vector3(5.2, 0, 1.1)], "stop", -135.0], ["Wait", 1.1]]]],
				[["Go", "Haris", [Vector3(9.0, 0, 1.2)]]],
				[["Player", [Vector3(9.0, 0, 1.2)], "stop", 90.0]],
			],
		},
		"pre": [
			["", "A thin ginger kitten blinks up at you both, ribs faintly visible."],
		],
		"gate": {"at": "card", "cards": [1121, 1122, 1124], "need": "plastic_dish",
			"objective": "Find a clean plastic dish nearby",
			"lines": [
				["", "Before you go to buy the food, you must find a plastic dish first.", "card:1121,1122"],
				["", "The kitten needs something to eat from. There must be a clean dish or lid lying around the walkway.", "card:1124"]],
			"back": [["Player", Vector3(3.1, 0, 0.1), "pose:kneel", 153.0], ["Haris", Vector3(4.1, 0, -0.15), "pose:kneel", -132.0]]},
	},
	{
		"room": "res://scenes/kulliyyah_hall.tscn", "item": 113, "auto": true,
		"title": "Marathon Briefings & Silent Tremors",  # cutscene only: same seats as the safety briefing
		"beat": ["15:30", "Tue", "22 Sep", "Sit through the marathon briefings", ""],
		"spawn": [Vector3(2.8, 0, 0.05), 180.0, "sit"],
		"dress": "formal",
		"rows": {"fill": 1.0, "empty": [Vector2(2.8, 0.05), Vector2(3.7, 0.05)]},
		"cast": {"Haris": ["haris", Vector3(3.7, 0, 1.25), 180.0, "sit"]},
		"place": {"SlideTitleAsnb": [Vector3(0, 4.35, -8.74)], "HarisNotepad": [Vector3(3.97, 0.72, -0.43)], "HarisBottle": [Vector3(4.24, 0.72, -0.45)]},
		"shots": {"start": [Vector3(3.25, 2.0, 1.4), Vector3(1.6, 1.8, -7.0)]},  # over your shoulder, up at the stage
		"arrive": [
			[["Haris", [], "pose:sit_tremble", 180.0], ["Lines", 0]],
			[TREMOR_HANDS, ["Haris", [], "pose:sit_pen", 180.0], ["Wait", 0.8]],
			[["Lines", 1]],
			[TREMOR_HARIS, ["Haris", [], "pose:sit_neck", 180.0], ["Wait", 0.7]],
			[["Lines", 2]],
			[TREMOR_BOTH, ["Haris", [], "pose:sit_pen", 180.0]],
		],
		"during": [
			[["", "Hours of consecutive briefings blur together under cool fluorescent light. Beside you, Haris tries to stay upright, hands resting awkwardly on his knees."]],
			[["", "When he reaches for his pen, his fingers tremble just enough to tap against his notepad."]],
			[["HARIS", "Man, these chairs are brutal. Maybe I just didn't sleep enough last night."]],
		],
		"moves": {
			1135: [  # sachet: you hold it out, he blinks at it and takes it, then drinks it down
				[["Player", [], "pose:sit_offer", 180.0], ["Haris", [], "pose:sit_take", 180.0], ["Wait", 1.7]],
				[TREMOR_HARIS, ["Player", [], "pose:sit_turn", 180.0], ["Haris", [], "pose:sit_hold", 180.0], ["Wait", 1.2]],
				[["Reply"]],
				[TREMOR_BOTH, ["Show", "HarisBottle", false], ["Haris", [], "pose:sit_drink", 180.0], ["Wait", 3.0]],
			],
			1131: [  # A: he drinks and leans back with his eyes shut while you copy the slides
				[["Player", [], "pose:sit_pat", 180.0], ["Wait", 1.6]],
				[TREMOR_HARIS, ["Show", "HarisBottle", false], ["Haris", [], "pose:sit_drink", 180.0], ["Wait", 3.0]],
				[["Show", "HarisBottle"], ["Haris", [], "pose:sit_rest", 180.0], ["Wait", 1.2]],
				[["Reply"]],
				[TREMOR_BOTH, ["Show", "YourNotepad"], ["Player", [], "pose:sit_write", 180.0], ["Wait", 3.6]],
			],
			1132: [  # B: a light pat, a small nod back, and both of you face the stage again
				[["Player", [], "pose:sit_pat", 180.0], ["Wait", 1.0]],
				[["Haris", [], "pose:sit_nod", 180.0], ["Wait", 1.6]],
				[TREMOR_HARIS, ["Reply"]],
				[["Shot", Vector3(3.25, 2.0, 1.4), Vector3(1.6, 1.8, -7.0), "cut"], ["Haris", [], "pose:sit_tremble", 180.0], ["Wait", 1.4]],
			],
			1133: [  # C: you lean in; he meets your eyes, then looks down at his shaking hands
				[TREMOR_SIDE, ["Player", [], "pose:sit_ask", 180.0], ["Haris", [], "pose:sit_hands", 180.0], ["Wait", 1.6]],
				[TREMOR_HARIS, ["Wait", 1.6]],
				[["Reply"]],
				[TREMOR_HANDS, ["Wait", 1.4]],
			],
			1134: [  # D: his fingers, your face, then back to the slides without a word
				[["Player", [], "pose:sit_watch", 180.0], ["Wait", 1.0]],
				[TREMOR_HANDS, ["Haris", [], "pose:sit_pen", 180.0], ["Wait", 2.4]],
				[TREMOR_YOU, ["Player", [], "pose:sit_worry", 180.0], ["Wait", 3.8]],
				[["Shot", Vector3(3.25, 2.0, 1.4), Vector3(1.6, 1.8, -7.0), "cut"], ["Wait", 1.4]],
			],
		},
	},
	{
		"room": "res://scenes/kulliyyah_courtyard.tscn", "item": 114,
		"title": "The Lost Student & Empty Blister Pack",
		"beat": ["10:30", "Wed", "23 Sep", "Get to your next session", ""],
		"talk": "LostFreshman", "follow": "Haris", "hold_shot": true,
		"spawn": [Vector3(0.2, 0, 3.4), 180.0],
		"cast": {"Haris": ["haris", Vector3(-3.9, 0, 7.4), 180.0],
			"LostFreshman": ["lost_freshman", Vector3(0, 0, 0), -20.0, "pose:stand_lost"]},  # under the lamp
		"intro": [
			["", "Between morning sessions, the courtyard bustles with new students hurrying in different directions."],
		],
		"arrive": [
			[COURT_LOST, ["Player", [Vector3(3.05, 0, -2.8)], "stop", 159.0], ["Haris", [Vector3(2.0, 0, -2.7)], "stop", 125.0]],
			[["Lines", 0]],
			[COURT_HARIS, ["Haris", [], "pose:stand_pocket", 125.0], ["Lines", 1], ["Wait", 3.0]],
			[COURT_LOST, ["Haris", [], "stop", 125.0], ["LostFreshman", [], "pose:stand_ask", -20.0], ["Lines", 2]],
			[COURT_ALL],
		],
		"during": [
			[["", "Near a signpost, a breathless freshman squints hopelessly at a phone with zero signal."]],
			[["", "Out of the corner of your eye, Haris discreetly slips an empty blister pack into his pocket."]],
			[["LOST FRESHMAN", "Excuse me, salam! Do you know where the IRK briefing room is? I've circled this courtyard twice already..."]],
		],
		"moves": {
			1144: [  # map: you hand it over, their eyes light up
				[["Player", [], "pose:stand_give", 159.0], ["LostFreshman", [], "pose:stand_take", -20.0], ["Wait", 1.4]],
				[COURT_LOST, ["Player", [], "stop", 159.0], ["LostFreshman", [], "pose:stand_glad", -20.0], ["Wait", 1.4]],
				[["Reply"]],
			],
			1141: [  # A: "Haris, wait here a sec", then the two of you walk off to the stairs together
				[COURT_YOU, ["Player", [], "pose:stand_invite", 159.0], ["Wait", 3.0]],
				[COURT_LOST, ["LostFreshman", [], "pose:stand_relief", -20.0], ["Reply"]],
				[["Shot", Vector3(1.7, 1.9, 0.3), Vector3(4.0, 0.9, -6.5), "cut"],
					["Player", [Vector3(4.3, 0, -4.3), Vector3(4.4, 0, -7.4)], "stop", 180.0],
					["LostFreshman", [Vector3(5.1, 0, -4.6), Vector3(5.2, 0, -7.4)], "stop", 180.0],
					["Seq", [["Wait", 1.2], ["Haris", [], "stop", 150.0]]]],
			],
			1142: [  # B: fountain, walkway, up to Level 2; they look where you point, then nod it back
				[COURT_YOU, ["Player", [], "pose:stand_point", 159.0], ["LostFreshman", [], "pose:stand_listen", -20.0], ["Wait", 5.2]],
				[COURT_LOST, ["LostFreshman", [], "pose:stand_nod", -20.0], ["Reply"]],
			],
			1143: [  # C: a hand to the back of your neck, a vague wave at the committee; they droop
				[COURT_YOU, ["Player", [], "pose:stand_awkward", 159.0], ["Wait", 3.4]],
				[COURT_LOST, ["LostFreshman", [], "pose:stand_droop", -20.0], ["Wait", 0.8]],
				[["Reply"]],
			],
		},
	},

	# ---------------- ACT III: RESOLUTION ----------------
	{
		"room": "res://scenes/rain_corridor.tscn", "item": 115,
		"title": "Act III\nRainstorm on the Unfamiliar Path", "mood": "storm", "qte": "rain_collapse", "quiz": true,
		"beat": ["17:05", "Thu", "24 Sep", "Get Haris back through the rain", "He's barely said a word all day."],
		"follow": "Haris", "hold_shot": true,
		"spawn": [Vector3(0.4, 0, 4.0), 180.0],
		"cast": {"Haris": ["haris", Vector3(-0.35, 0, 12.6), 180.0, "gait:_weak"]},  # the waypoint is the far end; its area is halfway
		"intro": [
			["", "Slate-blue storm clouds roll in fast over Gombak. Heavy rain hammers the zinc awning, and thunder rumbles across the hills."],
		],
		"offers": [
			{"at": "intro", "item": "umbrella", "ask": "It's pouring hard. Use your umbrella?",
				"yes": "Use Umbrella", "no": "Save It", "gait": "_umbrella",
				"yes_lines": [["", "You snap the umbrella open over you and Haris as you walk."]]},
		],
		"arrive": [
			[["Shot", Vector3(0.1, 0.95, -5.4), Vector3(0.1, 0.95, -1.5), "cut"],
				["Player", [Vector3(0.95, 0, -0.9), Vector3(0.95, 0, -2.4)], "stop", 180.0],
				["Haris", [Vector3(-0.4, 0, -0.9), Vector3(-0.4, 0, -2.4)], "stop", 180.0], ["Lines", 0]],
			[["Shot", Vector3(-0.95, 1.0, -4.0), Vector3(-0.3, 0.9, -2.4), "cut", -6.0],
				["Haris", [], "pose:stand_dizzy", 180.0], ["Lines", 1]],
		],
		"during": [
			[["", "Haris walks right beside you along the rain-slicked path, breathing unevenly, one hand pressed briefly against his chest."]],
			[["HARIS", "(voice strained over the rain) Bro... slow down a bit... my vision's going kinda fuzzy—"]],
			[["", "You pull up the OSEM hotline from your notes and dial straight away, giving your exact location over the thunder."]],
			[["", "You read the OSEM hotline off the noticeboard and place the call, shouting your location over the thunder."]],
			[["", "A distant siren cuts through the downpour. Sweeping red-and-blue ambulance lights flood the wet concrete walls and the puddles at your feet."]],
		],
		"qte_moves": {
			"catch_haris": {
				"before": [  # he stumbles sideways towards you, the horizon tilts
					[["Shot", Vector3(0.3, 0.45, -5.2), Vector3(0.3, 0.6, -2.4), "cut", 9.0], ["Drop", "DroppedUmbrella"],
						["Player", [], "stop", 230.0], ["Haris", [], "pose:limp", 180.0], ["Shake"],
						["Tip", "Haris", Vector3(0.2, 1, 0), Vector3.FORWARD, Vector3(-0.4, 0, -2.4), 0.35], ["Wait", 0.35]],
				],
				"during": [  # slow motion: he keeps going over while the bar runs
					[["Shot", Vector3(0.3, 0.55, -4.7), Vector3(0.3, 0.42, -2.4), "", 17.0],
						["Tip", "Haris", Vector3(0.85, 1, 0), Vector3.FORWARD, Vector3(-0.4, 0, -2.4), 1.6]],
				],
				"hit": [
					[["Tip", "Player", Vector3.UP, Vector3.LEFT, Vector3(0.95, 0, -2.4), 0.12], ["Player", [], "pose:stand_catch", -90.0],
						["Tip", "Haris", Vector3(1, 1, 0), Vector3.FORWARD, Vector3(-0.4, 0, -2.4), 0.15], ["Wait", 0.8]],
					[["Shot", Vector3(1.0, 0.8, -4.3), Vector3(0.45, 0.45, -2.4), ""], ["Player", [], "pose:kneel_hold", -90.0],
						["Tip", "Player", Vector3.UP, Vector3.LEFT, Vector3(1.3, 0, -2.4), 0.9],
						["Tip", "Haris", Vector3(1, 0.32, 0), Vector3.UP, Vector3(-0.4, 0.1, -2.4), 1.0], ["Wait", 1.0]],
					[["Haris", [], "pose:lie", 0.0], ["Tip", "Haris", Vector3(1, 0.32, 0), Vector3.UP, Vector3(-0.4, 0.1, -2.4), 0], ["Wait", 0.8]],
				],
				"miss": [
					[["Tip", "Haris", Vector3(1, 0.32, 0), Vector3.UP, Vector3(-0.4, 0.1, -2.4), 0.3], ["Player", [], "pose:stand_shock", 230.0], ["Wait", 0.3]],
					[["Shake"], ["Haris", [], "pose:lie", 0.0], ["Tip", "Haris", Vector3(1, 0.32, 0), Vector3.UP, Vector3(-0.4, 0.1, -2.4), 0], ["Wait", 1.2]],
				],
			},
			"check_vitals": {
				"before": [  # from the rafters: you on your knees beside him
					[["Shot", Vector3(0.2, 3.1, -3.0), Vector3(0.2, 0, -2.15), "cut", 12.0], ["Show", "HarisBag"],
						["Player", [], "pose:kneel_hold", 180.0], ["Tip", "Player", Vector3.UP, Vector3.FORWARD, Vector3(0.35, 0, -1.4), 0], ["Wait", 1.3]],
				],
				"during": [
					[["Shot", Vector3(-1.0, 1.0, -4.0), Vector3(0.25, 0.25, -1.8), "cut", -8.0], ["Player", [], "pose:kneel_check", 180.0]],
					[["Shot", Vector3(-0.8, 0.95, -3.6), Vector3(0.25, 0.25, -1.8), "", -13.0]],
				],
				"hit": [
					[["Shot", Vector3(-0.45, 0.95, -3.0), Vector3(0.3, 0.55, -1.4), "cut"], ["Player", [], "pose:kneel_card", 180.0], ["Wait", 2.4]],
				],
				"miss": [
					[["Shot", Vector3(-0.3, 0.85, -2.95), Vector3(0.35, 0.6, -1.4), "cut", 10.0], ["Shake"], ["Player", [], "pose:kneel_freeze", 180.0], ["Wait", 2.0]],
				],
			},
		},
		"gate": {"at": "qte", "skip_if": "osem_hotline_note", "poi": "old_noticeboard",
			"objective": "Find an emergency number on the corridor noticeboard",
			"read": [[["Shot", Vector3(-0.7, 1.45, 1.0), Vector3(-2.9, 1.4, 0.45), "cut"], ["Player", [], "stop", -70.0],
				["Tip", "Player", Vector3.UP, Vector3(-1, 0, 0.35), Vector3(-2.5, 0, -0.35), 0], ["Wait", 3.8]]],
			"lines": [["", "You don't have the OSEM number. Somewhere along this corridor there has to be a noticeboard."]]},
		"call_moves": [
			["", [  # you have the number: dial on your knees beside him
				[["Shot", Vector3(-0.75, 1.0, -3.5), Vector3(0.3, 0.45, -1.6), "cut"], ["Player", [], "pose:kneel_call", 180.0], ["Lines", 2]],
			], "has:osem_hotline_note"],
			["", [  # you found it: dial at the board, then back to him
				[["Shot", Vector3(-0.6, 1.35, 1.3), Vector3(-2.7, 1.0, 0.6), "cut"], ["Tip", "Player", Vector3.UP, Vector3.LEFT, Vector3(-2.5, 0, 0.65), 0],
					["Player", [], "pose:stand_call", -90.0], ["Lines", 3]],
				[["Player", [], "pose:kneel_hold", 180.0], ["Tip", "Player", Vector3.UP, Vector3.FORWARD, Vector3(0.35, 0, -1.4), 0]],
			], "not:osem_hotline_note"],
			["", [
				[["Shot", Vector3(-1.5, 0.45, -4.9), Vector3(0.3, 0.85, -1.4), "cut"], ["Show", "AmbulanceLights"], ["Wait", 1.2]],
				[["Shot", Vector3(-1.1, 0.6, -5.4), Vector3(0.2, 1.1, -1.4), ""], ["Lines", 4]],
				[["Wait", 1.6]],
			]],
		],
	},
	{
		"room": "res://scenes/iium_clinic.tscn", "item": 116,
		"title": "The Waiting Room & The Truth",
		"beat": ["21:15", "Thu", "24 Sep", "Talk to the doctor", ""],
		"talk": "Doctor", "hold_shot": true, "hide": ["Haris"],
		"spawn": [Vector3(-3.6, 0, 4.1), 180.0],
		"cast": {"Doctor": ["doctor", Vector3.ZERO, -20.0, "pose:stand_chart"], "Haris": ["haris", Vector3.ZERO, -20.0, "sit"]},
		"intro": [
			["", "The hum of air-conditioning replaces the roar of the rain. A tired-looking doctor stands near the consultation door."],
		],
		"arrive": [
			[CLINIC_SIDE, ["Player", [Vector3(-3.63, 0, -5.83)], "pose:stand_wring", 160.0]],
			[["Doctor", [], "pose:stand_explain", -20.0], ["Lines", 0]],
			[CLINIC_THEM, ["Lines", 1]],
			[CLINIC_YOU, ["Player", [], "pose:stand_relief", 160.0], ["Lines", 2]],
			[CLINIC_THEM, ["Doctor", [], "pose:stand_usher", -20.0], ["Lines", 3]],
			[["Fade", "out"]],
			[["Show", "Doctor", false], ["Show", "ClinicBed"], ["Show", "Haris"], ["Haris", [], "pose:sit_sorry", -20.0],
				["Player", [], "stop", 160.0], CLINIC_SIDE],
			[["Fade", "in"]],
			[["Wait", 0.8]],
			[CLINIC_THEM, ["Haris", [], "pose:sit_sheepish", -20.0], ["Lines", 4]],
			[CLINIC_CARDS],
		],
		"during": [
			[["DOCTOR", "Assalamualaikum. Are you the roommate who called it in?"]],
			[["DOCTOR", "Haris is stable now—severe dehydration, low electrolytes, and exhaustion piled up over the week."]],
			[["DOCTOR", "Good thing you didn't leave him out there."]],
			[["DOCTOR", "You can head in and see him now."]],
			[["HARIS", "So... uh. Surprise? Guess I wasn't as invincible as I thought."]],
			[["HARIS", "Back in secondary school, the moment people found out about my condition, everything changed."]],
			[["HARIS", "Nobody invited me to play futsal, nobody let me carry anything, and everyone looked at me like I was made of glass."]],
			[["HARIS", "When I got into IIUM and realized nobody from my old school was coming here... I thought I could finally just be a normal guy."]],
			[["HARIS", "I wanted to be the reliable friend for once, instead of the burden."]],
			[["YOU", "You're not a burden. You're a strong person."]],
			[["YOU", "We have each other backs don't we? Now let's go, my friend."]],
		],
		"moves": {
			1161: [  # A: a mock telling-off; he laughs weakly and rubs his eyes
				[CLINIC_YOU, ["Player", [], "pose:stand_scold", 160.0], ["Wait", 3.0]],
				[CLINIC_THEM, ["Haris", [], "pose:sit_laugh", -20.0], ["Reply"]],
			],
			1162: [  # B: you step in, a hand out to his shoulder; he breathes out and his shoulders drop
				[CLINIC_YOU, ["Player", [Vector3(-3.58, 0, -5.97)], "pose:stand_comfort", 160.0], ["Wait", 2.4]],
				[["Shot", Vector3(-2.20, 1.20, -5.36), Vector3(-3.20, 0.85, -7.00), "cut"], ["Haris", [], "pose:sit_exhale", -20.0], ["Reply"]],
			],
			1163: [  # C: counted off on your fingers; a clumsy salute
				[CLINIC_YOU, ["Player", [], "pose:stand_count", 160.0], ["Wait", 3.2]],
				[CLINIC_THEM, ["Haris", [], "pose:sit_salute", -20.0], ["Reply"]],
			],
			1164: [  # D: your hands still shaking; he goes quiet
				[CLINIC_YOU, ["Player", [], "pose:stand_shaky", 160.0], ["Wait", 3.4]],
				[CLINIC_THEM, ["Haris", [], "pose:sit_soften", -20.0], ["Reply"]],
			],
		},
		"closing": [  # Haris opens up, you sit with him, then you leave together
			[CLINIC_SIDE, ["Player", [Vector3(-2.63, 0, -5.99), Vector3(-2.37, 0, -6.70)], "sit", -20.0], ["Haris", [], "pose:sit_confess", -20.0]],
			[["Shot", Vector3(-4.04, 1.20, -5.71), Vector3(-3.20, 0.82, -7.00), "cut"], ["Player", [], "pose:sit_watch", -20.0], ["Lines", 5]],
			[["Shot", Vector3(-3.96, 2.50, -4.62), Vector3(-2.80, 0.55, -6.85), "cut", -5.0], ["Lines", 6]],
			[["Shot", Vector3(-3.49, 0.75, -5.77), Vector3(-3.20, 0.95, -7.00), "cut"], ["Lines", 7]],
			[["Shot", Vector3(-3.45, 1.00, -5.28), Vector3(-3.06, 0.95, -6.95), ""], ["Haris", [], "pose:sit_open", -20.0], ["Lines", 8]],
			[["Shot", Vector3(-2.97, 1.10, -4.84), Vector3(-2.80, 0.85, -6.85), "cut"], ["Player", [], "pose:sit_pat", -20.0], ["Lines", 9]],
			[CLINIC_BED, ["Haris", [], "pose:sit_nod", -20.0], ["Player", [], "pose:sit_ask", -20.0], ["Lines", 10]],
			[["Shot", Vector3(-3.3, 1.5, -0.4), Vector3(-3.1, 0.8, -6.0), "cut"], ["Player", [Vector3(-2.86, 0, -5.60), Vector3(-2.7, 0, -3.0)], "stop", 0.0],
				["Seq", [["Wait", 0.4], ["Haris", [Vector3(-3.61, 0, -5.87), Vector3(-3.6, 0, -3.2)], "stop", 10.0]]]],
		],
	},
	{
		"room": "res://scenes/shas_prayer_hall.tscn", "item": 117, "auto": true,
		"title": "Standing Together at the Bai'ah", "mood": "bright",
		"beat": ["15:00", "Fri", "25 Sep", "Recite the Bai'ah pledge", ""],
		"spawn": [Vector3(-1.2, 0, -0.1), 180.0], "dress": "formal", "hold_shot": true,
		"rows": {"fill": 1.0, "empty": [Vector2(-1.2, -0.1), Vector2(-2.05, -0.1), Vector2(-1.2, -2.1), Vector2(-2.05, -2.1)], "stand": "pledge"},
		"cast": {"Haris": ["haris", Vector3(-0.85, 0, 0), 180.0], "Facilitator": ["facilitator_m", Vector3(1.2, 0, -5.5), 0.0, "pose:pledge"]},
		"shots": {"start": [Vector3(0, 2.6, 4.4), Vector3(-0.3, 1.0, -4.0)]},
		"arrive": [  # the hall mid-pledge, Haris's hand going up beside yours, a slow pan over both of you, hands down
			[["Shot", Vector3(0, 2.6, 4.4), Vector3(-0.3, 1.0, -4.0), "cut"], ["Pan", Vector3(0, 1.9, 2.6), Vector3(-0.3, 1.0, -4.0), 6.0], ["Player", [], "pose:pledge", 180.0], ["Lines", 0]],
			[["Shot", Vector3(0.6, 1.3, -1.3), Vector3(-3.2, 0.75, 0.0), "cut"], ["Lines", 1]],
			[BAIAH_BOTH, ["Haris", [], "pose:pledge_raise", 180.0], ["Lines", 2]],
			[["Haris", [], "pose:pledge", 180.0], ["Shot", Vector3(-0.7, 1.15, -1.45), Vector3(-1.15, 0.9, -0.1), "cut"],
				["Pan", Vector3(-2.5, 1.15, -1.45), Vector3(-2.1, 0.9, -0.1), 6.0], ["Lines", 3], ["Wait", 6.0]],
			[BAIAH_BOTH, ["Rows", "pledge_lower"], ["Facilitator", [], "pose:pledge_lower", 0.0], ["Player", [], "pose:pledge_lower", 180.0], ["Haris", [], "pose:pledge_lower", 180.0], ["Wait", 1.7]],
			[BAIAH_CARDS, ["Player", [], "stop", 215.0], ["Haris", [], "stop", 145.0]],
		],
		"during": [
			[["", "Afternoon sunlight pours through the high arched windows of SHAS Mosque."]],
			[["", "Rows of new students in crisp white baju Melayu and formal attire stand shoulder to shoulder."]],
			[["", "Right next to you, Haris raises his hand alongside yours, pale but smiling steadily."]],
			[["", "Your voices blend into the calm hall as you recite the Bai'ah pledge together."]],
		],
		"moves": {
			1171: [  # A: a little jump, fists up; he grins ear to ear
				[BAIAH_YOU, ["Player", [], "pose:stand_cheer", 215.0], ["Wait", 2.8]],
				[BAIAH_HARIS, ["Haris", [], "pose:stand_grin", 145.0], ["Reply"]],
			],
			1172: [  # B: hand on your heart; he nudges your shoulder
				[BAIAH_YOU, ["Player", [], "pose:stand_relief", 215.0], ["Wait", 2.6]],
				[BAIAH_BOTH, ["Haris", [], "pose:stand_nudge", 170.0], ["Player", [], "pose:stand_nudged", 190.0], ["Reply"]],
			],
			1173: [  # C: you look up around the hall, hand on your chin; he nods it over
				[BAIAH_YOU, ["Player", [], "pose:stand_wonder", 200.0], ["Wait", 3.4]],
				[BAIAH_HARIS, ["Haris", [], "pose:stand_ponder", 145.0], ["Reply"]],
			],
			1174: [  # D: a long breath out, shifting on sore feet; he chuckles
				[BAIAH_YOU, ["Player", [], "pose:stand_weary", 200.0], ["Wait", 3.8]],
				[BAIAH_HARIS, ["Haris", [], "pose:stand_chuckle", 145.0], ["Reply"]],
			],
			1175: [  # ORS: a look around, then the packet slipped into his hand; he swallows a laugh and pockets it
				[BAIAH_BOTH, ["Player", [], "pose:stand_slip", 235.0], ["Haris", [], "stop", 125.0], ["Wait", 2.2]],
				[BAIAH_HARIS, ["Player", [], "stop", 215.0], ["Seq", [["Haris", [], "pose:stand_smother", 135.0], ["Wait", 2.4], ["Haris", [], "pose:stand_chuckle", 140.0]]], ["Reply"]],
			],
		},
	},
	{
		"room": "res://scenes/behind_masjid_courtyard.tscn", "item": 0,
		"title": "Beyond Ta'aruf Week", "mood": "sunset", "dress": "formal",  # straight from the Bai'ah
		"beat": ["16:00", "Fri", "25 Sep", "Find Haris", ""], "hold_shot": true,
		"spawn": [Vector3(-0.15, 0, 4.1), 180.0],
		"cast": {"Haris": ["haris", Vector3(0, 0, -0.9), 205.0, "pose:stand_pockets"]},
		"shots": {"start": [Vector3(0, 8.5, 10.0), Vector3(0, 5.0, -10.0), Vector3(0, 4.2, 9.2), Vector3(0, 0.8, -5.0), 6.0]},
		"intro": [
			["", "Warm late-afternoon gold fills the courtyard. The week's rush has finally settled into a peaceful hum."],
		],
		"arrive": [  # over your shoulder as he turns; close on his grin; then up into the sunset
			[["Shot", Vector3(1.7, 1.45, -3.2), Vector3(0.75, 0.9, -6.0), "cut"], ["Player", [Vector3(0.3, 0, -5.1)], "stop", 150.0]],
			[["Turn", "Haris", 330.0, 1.1], ["Lines", 0]],
			[["Shot", Vector3(1.8, 1.0, -4.5), Vector3(0.95, 0.8, -6.3), "cut"], ["Lines", 1]],
			[["Shot", Vector3(-1.8, 1.2, -4.6), Vector3(0.65, 0.85, -5.75), "cut"], ["Player", [], "pose:stand_nod", 150.0], ["Wait", 1.6]],
			[["Pan", Vector3(0, 6.5, 6.0), Vector3(0, 12.0, -14.0), 5.0], ["Wait", 5.2]],
		],
		"during": [
			[["", "When you reach Haris, he turns around with his hands in his pockets and an easy grin."]],
			[["HARIS", "What should we makan tonight?"]],
		],
	},
]

## The chapter a step belongs to, on one line: its own title or the last one before it.
static func chapter_at(step: int) -> String:
	while step > 0 and not STEPS[step].has("title"):
		step -= 1
	return STEPS[step].get("title", "").replace("\n", ": ")

## The act a step carries on ("" if it opens one), for the end-of-act reflection.
static func act_before(step: int) -> String:
	for i in range(step, -1, -1):
		if STEPS[i].get("title", "").begins_with("Act"):
			return "" if i == step else STEPS[i]["title"]
	return ""
