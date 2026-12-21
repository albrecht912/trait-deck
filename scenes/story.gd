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
##   mood   lighting/ambience override: act1, golden, storm, bright
##   auto   true = scripted scene: no walking, the waypoint beat starts right after "intro"
##   cast   extra characters: {"NodeName": [model in assets/characters, offset from the
##          waypoint, optional yaw in degrees, optional "floor" to start sat on the carpet]};
##          a name the room already has is skipped.
##          Reply speakers (RESPONSES) must be a room node or in the step's cast.
##   place  room nodes to move (and show) for this step: {"NodeName": [position, optional yaw]}
##   spawn  player start instead of the SpawnPoint: [position, optional yaw in degrees]
##   talk   room node to press E on ("Talk") to start the cards; walking into the waypoint doesn't
##   hide   room nodes to hide for this step
##   queue  "auto" steps: line ahead of the player that is served and leaves before the cards:
##          {"models": [character, ...], "front": first place, "exit": where they walk off to}
##   dress  "formal": everyone in white long sleeves, black trousers/skirt and a black tie
##   rows   {"fill": share 0-1, "empty": [Vector2(x, z) seats kept free]} seats freshmen in the room's PrayerRows
##   arrive walk phases as in "moves", played on reaching the waypoint before "pre"
##   shots  {"arrive" or card id: [camera position, look-at point]} close-up for that moment (released after the moves)
##   fade   blink to black and back on load even without a title
##   follow cast character who walks beside the player (scenes/follower.gd)
##   midway scripted beat when the player crosses a trigger on the way to the waypoint:
##          {"trigger": Area3D node, "walks": [walk, ...] as in "moves" (a walk may end
##           [who, [points], "lean" or "stop", yaw]), "shot": [camera position, look-at point], "lines"}
##   stay   same room as the step before: a short fade, the player kept where they stand
##   claps  after a card, the circle claps: {card_id: [[[who, ...], claps], ...]}, phases in turn
##   moves  after a card, characters walk paths: {card_id: [phase, ...]}; a phase is a list of
##          walks that run at once: [who ("Player" or a room/cast node), [points], end, yaw] where
##          end is "sit" (stool), "floor" (carpet), "stop", "lean" or "pose:<CharacterAnimator clip>";
##          [who, [points], "leave"] despawns (the player hides until the next room); no points
##          turns in place; ["Wait", seconds] pauses the phase
##   view   camera area (AABB) instead of the whole room, for a closer, fixed-area shot
##   intro  cutscene when the room loads, before the player can move
##   offers Yes/No prompts to use a held item:
##          {"at": "intro" | "card", "cards": [card_id, ...] (at "card" only), "item",
##           "ask", "yes", "no", "effects": {"A": 5, ...}, "consume", "yes_lines", "no_lines"}
##   pre    cutscene at the waypoint, before the cards
##   qte    QTEUI sequence played after "pre", before the cards
##   gate   the player must find something before the story goes on:
##          {"at": "qte" | "card", "cards" (optional), "need": item to pick up |
##           "poi": interact_id to press E on, "skip_if": item that skips it, "objective", "lines"}
##   after_qte  cutscene right after the QTE (and its gate), before the cards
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
	1013: [["Crowd", "(laughs) Finally, someone else! Their GPS literally sent us past the bus depot twice."],
		["Crowd", "Welcome to the club, bro. Good luck with check-in—maybe we'll bump into each other at the briefing later!"]],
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

## Act I-5 musolla: everyone in your usrah circle who claps along in Choice 7.
const USRAH_CIRCLE := ["Circle", "CircleStudent", "Haris", "Player"]
## Act I-4 cafe: the cafe's south entrance path, and you and Haris taking the corner table's two free stools.
const CAFE_EXIT := [Vector3(-0.2, 0, 3.3), Vector3(-1.7, 0, 5.5), Vector3(-2.6, 0, 7.2), Vector3(-2.6, 0, 11.8)]
const CAFE_TAKE_SEATS := [["Player", [Vector3(-2.0, 0, 6.7), Vector3(-4.35, 0, 6.7), Vector3(-4.35, 0, 6.1)], "sit", 180.0],
	["Haris", [Vector3(-2.9, 0, 7.2), Vector3(-5.35, 0, 7.2), Vector3(-5.35, 0, 6.1)], "sit", 180.0]]

const STEPS: Array[Dictionary] = [
	# ---------------- ACT I: SETUP ----------------
	{
		"room": "res://scenes/mo_office.tscn", "item": 101, "talk": "Crowd",
		"title": "Act I\nArrival in Solitude", "mood": "act1",
		"beat": ["09:00", "Fri", "18 Sep", "Register at the Mahallah Office", "Nobody from my school came here. Just me."],
		"intro": [
			["", "You stand at the edge of the Mahallah registration queue, clutching your offer letter folder until the plastic sleeve warps under your thumb."],
			["", "Around you, clusters of freshmen are already trading jokes: old schoolmates, boarding-school batches, cousins. Nobody from your secondary school enrolled at IIUM."],
		],
		"pre": [
			["", "Just ahead in line, a group of three freshmen are laughing about taking the wrong turn at the Gombak roundabout. One of them glances back toward the queue."],
		],
		"post": [
			["", "The freshmen finish laughing and walk forward into the registration line. You join the queue behind them."],
		],
	},
	{
		"room": "res://scenes/mo_office.tscn", "item": 102, "mood": "act1", "auto": true,
		# the freshmen are served one by one and leave by the exit doors; the player shuffles up to the counter
		"view": AABB(Vector3(-8.3, -5, -3.0), Vector3(13.2, 20, 8.65)),
		"spawn": [Vector3(-2.15, 0.1, 3.9), 180.0],
		"hide": ["Crowd"],
		"queue": {"models": ["crowd_student_a", "crowd_student_b", "crowd_student_c", "crowd_student_a", "crowd_student_b"],
			"front": Vector3(-2.15, 0.1, 0.15), "exit": Vector3(9.3, 0.1, 4.5)},
		"beat": ["09:40", "Fri", "18 Sep", "Collect your room key", ""],
		"pre": [
			["", "The senior Ta'aruf facilitator in a crisp vest checks your slip and slides a brass key across the table."],
			["FACILITATOR", "Room 304, third floor. Alone ah? Where are you from? Long drive to Gombak?"],
		],
	},
	{
		"room": "res://scenes/mahallah_room.tscn", "item": 103,
		"title": "Room 304 & The Hidden Pillbox", "mood": "act1",
		"beat": ["13:00", "Fri", "18 Sep", "Settle in, then rest on your bed before the 14:45 briefing", ""],
		"intro": [
			["", "You push open the heavy wooden door of Room 304, bracing yourself for an awkward nod from a stranger. Instead, a guy your age is tangled waist-deep in a navy-blue fitted bedsheet, losing the fight with his mattress."],
			["", "He freezes, peeks out from behind the fabric, and bursts out laughing."],
			["HARIS", "Assalamualaikum! Give me five seconds—I swear this bedsheet is winning the fight. I'm Haris, by the way. KICT."],
			["YOU", "Waalaikumussalam. KICT too."],
			["HARIS", "No way! Wait—did you come with anyone from your old school?"],
			["YOU", "No. Just me."],
			["HARIS", "Seriously? Same here! Everyone from my batch went down south. Looks like it's you and me against Gombak, bro."],
		],
		"pre": [
			["", "As you unpack, you turn to ask where the wall socket is, and catch Haris zipping a small padded black medical pouch and sliding it beneath his folded baju Melayu."],
			["", "He notices you looking and closes the wardrobe door with a smooth, practiced smile."],
			["HARIS", "Just travel stuff my mom overpacked. You know how mothers are—panadol, plasters, enough minyak angin for a whole battalion."],
		],
	},
	{
		"room": "res://scenes/mahallah_room.tscn", "item": 104, "auto": true,
		"title": "Surviving the Online Briefings", "mood": "act1",
		"beat": ["14:45", "Fri", "18 Sep", "Watch the online briefings with Haris", ""],
		# the player's compartment only: both at the player's desk, Haris's laptop between them
		"view": AABB(Vector3(0.7, -5, 1.1), Vector3(4.3, 20, 2.9)),
		"spawn": [Vector3(4.3, 0.1, 2.45), 180.0],
		"place": {"Haris": [Vector3(3.2, 0.1, 2.45), 180.0], "Laptop": [Vector3(3.85, 0.88, 1.5)]},
		"pre": [
			["", "Your student Wi-Fi login hasn't activated yet, so Haris props his laptop right in the middle of the shared desk and you both watch the CELPAD and CCC broadcasts together."],
			["", "On screen, slides flash past: English Proficiency Test. Arabic Proficiency Test. Fardhu Ain Test. Tomorrow already looks packed, and your chest tightens at the thought of an unfamiliar exam hall."],
			["HARIS", "Relax, bro. If we fail Arabic, we just learn it together. At least neither of us has to suffer alone."],
		],
	},
	{
		"room": "res://scenes/cafe.tscn", "item": 105,
		"title": "First Dinner at the Mahallah Cafe", "mood": "golden",
		"beat": ["19:30", "Fri", "18 Sep", "Meet Haris at the drink stall", ""],
		"spawn": [Vector3(-2.6, 0.1, 8.8), 180.0],
		"talk": "Haris",
		"cast": {"Haris": ["haris", Vector3.ZERO]},
		"moves": {
			1051: [CAFE_TAKE_SEATS],
			1052: [[["DinerB1", [Vector3(-3.6, 0, 4.9), Vector3(-3.0, 0, 7.4), Vector3(-2.5, 0, 11.5)], "leave"],
					["DinerB2", [Vector3(-6.1, 0, 4.9), Vector3(-6.1, 0, 7.2), Vector3(-2.9, 0, 9.0), Vector3(-2.5, 0, 11.5)], "leave"]],
				CAFE_TAKE_SEATS],
			1053: [[["Player", CAFE_EXIT, "leave"],
					["Haris", [Vector3(0.4, 0, 3.1), Vector3(-1.2, 0, 5.6), Vector3(-2.0, 0, 7.4), Vector3(-2.0, 0, 11.8)], "leave"]]],
			1054: [[["Player", CAFE_EXIT, "leave"]]],
		},
		"intro": [
			["", "After Maghrib, Haris invites you down to the Mahallah Cafe for your first proper dinner on campus. You're already carrying a warm plate of nasi goreng; Haris is ordering at the drink stall."],
		],
		"pre": [
			["", "As you reach the drink stall, Haris steps over from the water dispenser, where a second earlier you glimpsed him dry-swallowing a small white tablet."],
			["", "He spots you watching, taps his temple with a grin, and walks up holding two cups of iced teh o' limau."],
			["HARIS", "Vitamin C, bro. Cannot afford to catch a flu during orientation week."],
		],
		"post": [
			["", "You walk over holding your plate. \"Hey, mind if we join you? We're new here!\" One of the seniors grins and scoots a chair out.", "card:1051"],
			["SENIOR", "Of course, sit lah! Welcome to IIUM!", "card:1051"],
			["", "You and Haris spend dinner trading jokes with the whole table.", "card:1051"],
			["", "A pair of students stand up and bus their trays. You and Haris slip into the warm little corner table by the string lights, talking comfortably, just the two of you.", "card:1052"],
			["", "You carry your plate out to the quiet stone bench beneath the walkway trees and wave Haris over. The evening air is cool, and the chatter inside softens to a cozy hum.", "card:1053"],
			["HARIS", "You know, back in secondary school, people always put me in a box the moment they met me. It's nice... starting fresh.", "card:1051,1052,1053"],
			["", "He smiles, though for half a second his eyes look tired. Then he laughs and steals a keropok off your plate.", "card:1051,1052,1053"],
			["", "You turn and walk back toward the Mahallah exit without Haris, leaving him briefly surprised with both drinks in hand.", "card:1054"],
			["", "Back in the quiet of Room 304, you eat alone while the campus hums outside.", "card:1054"],
		],
	},
	{
		"room": "res://scenes/musolla.tscn", "item": 106,
		"title": "Placement Tests & My Mahallah My Second Home", "mood": "act1",
		"beat": ["20:00", "Sun", "20 Sep", "Join your usrah circle at the musolla", ""],
		"spawn": [Vector3(8.3, 0.1, 8.5), -138.0],  # by the front-right corner, facing into the hall
		"cast": {"Haris": ["haris", Vector3(-1.0, 0, 0.6)], "Circle": ["crowd_student_a", Vector3(1.2, 0, -0.8)],
			"CircleStudent": ["crowd_student_b", Vector3(-1.2, 0, -0.9)]},
		"intro": [
			["", "The weekend blurs into exam slips and waves of Former-CFS students arriving with mountains of luggage. Inside the quiet interior and hall of the Mahallah Musolla, you have a brief window to look around."],
		],
		"pre": [
			["", "By Sunday night at 20:00, the Mahallah Musolla hall is packed for My Mahallah My Second Home. Facilitators split everyone into tight usrah circles across the carpeted floor."],
			["", "The microphone travels from hand to hand, one nervous introduction at a time. Haris gives you an encouraging thumbs-up as it lands in your lap. Twelve pairs of eyes turn toward you."],
		],
		"post": [
			["", "A couple of polite nods around the circle as the microphone moves quietly to the next student.", "card:1063"],
			["", "A brief awkward hush as you hand off the mic. Haris gives you a subtle, reassuring tap on the shoulder.", "card:1064"],
		],
	},
	{
		"room": "res://scenes/musolla.tscn", "item": 107, "mood": "act1",
		"auto": true, "stay": true,
		"claps": {
			1071: [[USRAH_CIRCLE, 8]],
			1072: [[["Haris"], 3], [USRAH_CIRCLE, 6]],
			1073: [[USRAH_CIRCLE, 4], [USRAH_CIRCLE, 4]],
			1074: [[["Facilitator"], 2], [USRAH_CIRCLE, 6]],
		},
		"beat": ["20:30", "Sun", "20 Sep", "Come up with a group chant", ""],
		"cast": {"Haris": ["haris", Vector3(-1.0, 0, 0.6)], "Circle": ["crowd_student_a", Vector3(1.2, 0, -0.8)],
			"CircleStudent": ["crowd_student_b", Vector3(-1.2, 0, -0.9)], "Facilitator": ["facilitator_m", Vector3(0.2, 0, -1.8)]},
		"pre": [
			["", "Ten minutes later, the facilitator asks each circle to invent a group chant. Five minutes in, your circle is stuck in awkward silence. A catchy rhythm has been sitting in your head the whole time."],
		],
		"post": [
			["", "By the second try, the whole circle is clapping in sync and grinning.", "card:1071"],
			["", "The circle nods along and adopts your beat.", "card:1072"],
			["", "The group rehearses it cleanly twice and nails the timing.", "card:1073"],
			["", "You feel a tiny twinge of wish-you-had-spoken-up.", "card:1074"],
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
		"midway": {
			"trigger": "CutsceneTrigger",
			"walks": [  # Haris stumbles to the left tree's planter; you stop beside him
				["Haris", [Vector3(-2.1, 0, -2.0), Vector3(-2.5, 0, -2.3)], "lean", 0.0],
				["Player", [Vector3(-1.5, 0, -2.0)], "stop", -107.0],
			],
			"shot": [Vector3(-1.3, 1.15, 0.0), Vector3(-2.5, 0.7, -2.3)],  # low, in front of Haris, you at the frame edge
			"lines": [
				["", "Walking across the outdoor plaza toward SHAS Mosque before the 08:30 STADD briefing, the sheer scale of the crowd makes your shoulders tense. Halfway across the courtyard, Haris abruptly stops and leans his shoulder heavily against one of the shade trees, his chest heaving."],
				["YOU", "Haris? You okay?"],
				["", "Haris forces a breath and waves his hand, though his knuckles are white against the bark."],
				["HARIS", "Yeah—yeah, heat just hits different on an empty stomach, bro. Come on, before STADD locks the back doors."],
			],
		},
	},
	{  # Act II-1 part 2: cast positions are relative to the waypoint, your seat at (-1.2, -0.1)
		"room": "res://scenes/shas_prayer_hall.tscn", "item": 108,
		"beat": ["09:20", "Mon", "21 Sep", "Find a spot in the Main Prayer Hall", ""],
		"spawn": [Vector3(0, 0, 4.2), 180.0],
		"dress": "formal",
		"rows": {"fill": 0.5, "empty": [Vector2(-1.2, -0.1), Vector2(-1.9, -0.1)]},
		"cast": {"Haris": ["haris", Vector3(0.45, 0, 4.65), 180.0], "Facilitator": ["facilitator_m", Vector3(1.3, 0, -5.5), 0.0]},
		"follow": "Haris",
		"arrive": [  # you and Haris sit down, then the facilitator comes down the aisle to your row
			[["Player", [Vector3(-1.2, 0, -0.1)], "floor", 180.0], ["Haris", [Vector3(-1.2, 0, 0.5), Vector3(-1.9, 0, -0.1)], "floor", 180.0]],
			[["Facilitator", [Vector3(0.1, 0, -0.3)], "stop", -90.0]],
		],
		"shots": {
			"arrive": [Vector3(-0.5, 1.15, -1.9), Vector3(-1.5, 0.45, -0.1)],  # you two centre, the facilitator at the edge
			1081: [Vector3(1.6, 1.2, -0.9), Vector3(-0.4, 0.5, 1.5)],
			1082: [Vector3(0.9, 1.1, -1.8), Vector3(-1.2, 0.4, 0.0)],
			1083: [Vector3(-0.2, 1.0, -1.6), Vector3(-1.6, 0.45, -0.1)],
			1084: [Vector3(0.4, 1.2, -2.2), Vector3(-1.4, 0.4, -0.1)],
		},
		"moves": {
			1081: [  # A: take half the stack, hand them out down the aisle row by row
				[["Player", [Vector3(-0.45, 0, -0.1)], "pose:reach", 90.0], ["Facilitator", [], "pose:reach", -90.0]],
				[["Wait", 1.0]],
				[["Facilitator", [], "stop", -90.0], ["Player", [Vector3(-0.45, 0, 1.9)], "pose:reach", -90.0]],
				[["Wait", 0.8]],
				[["Player", [Vector3(0.45, 0, 1.9)], "pose:reach", 90.0]],
				[["Wait", 0.8]],
				[["Player", [Vector3(-0.45, 0, 3.9)], "pose:reach", -90.0]],
				[["Wait", 0.8]],
			],
			1082: [  # B: take a few sitting down and pass them round your spot
				[["Facilitator", [Vector3(-0.6, 0, -0.15)], "pose:reach", -90.0], ["Player", [], "pose:sit_reach", 90.0]],
				[["Wait", 1.0]],
				[["Facilitator", [Vector3(0.1, 0, 0.6), Vector3(0.1, 0, 4.6)], "exit", 0.0], ["Player", [], "pose:sit_reach", 0.0]],
				[["Wait", 1.0]],
				[["Player", [], "pose:sit_reach", -90.0]],
				[["Wait", 1.0]],
				[["Player", [], "floor", 180.0]],
			],
			1083: [  # C: stay with Haris (the wet wipes offer plays first)
				[["Player", [], "pose:sit", -60.0], ["Facilitator", [Vector3(0.1, 0, 4.6)], "exit", 0.0]],
				[["Wait", 2.0]],
				[["Player", [], "floor", 180.0]],
			],
			1084: [  # D: head down over your phone while he moves on
				[["Player", [], "pose:sit_phone", 180.0], ["Facilitator", [Vector3(0.1, 0, 4.6)], "exit", 0.0]],
				[["Wait", 1.5]],
			],
		},
		"pre": [
			["", "Inside the massive prayer hall, you find a spot near the pillars, surrounded by rows of white-clad freshmen."],
			["", "Before the Deputy Rector's Welcoming Session (09:30), a harried facilitator walks down the crowded aisle carrying a towering stack of orientation brochures."],
			["FACILITATOR", "Anyone with some energy wanna help hand these out to the rows behind?"],
		],
		"offers": [
			{"at": "card", "cards": [1083], "item": "wet_wipes",
				"ask": "Haris is still catching his breath, sweat beading on his brow.",
				"yes": "Offer Wet Wipes to Haris", "no": "Keep Them in Bag", "effects": {"A": 5, "C": 5}, "consume": true,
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
		"shots": {
			"arrive": [Vector3(0.9, 1.2, -1.9), Vector3(-1.3, 0.45, 0.3)],
			1091: [Vector3(0.6, 1.0, -1.9), Vector3(-1.2, 0.4, -0.1)],
			1092: [Vector3(0.6, 1.0, -1.9), Vector3(-1.2, 0.4, -0.1)],
			1093: [Vector3(0.9, 1.3, -1.2), Vector3(-0.9, 0.4, 1.0)],
			1094: [Vector3(0.9, 1.3, -1.2), Vector3(-0.9, 0.4, 1.0)],
		},
		"moves": {
			1091: [  # A: he gets up and takes the free spot a row ahead; you sit by your bag
				[["Stranger", [Vector3(-1.2, 0, -1.1), Vector3(-1.2, 0, -2.1)], "floor", 180.0]],
				[["Player", [Vector3(-1.2, 0, -0.1)], "floor", 180.0]],
			],
			1092: [  # B: he shifts over and you squeeze in beside him
				[["Stranger", [Vector3(-1.5, 0, -0.1)], "floor", 180.0]],
				[["Player", [Vector3(-0.85, 0, -0.1)], "floor", 180.0]],
			],
			1093: [  # C: pick up your bag, wave to Haris, take the free spot a row back
				[["Player", [], "pose:reach", -90.0], ["Haris", [], "pose:sit_reach", 90.0]],
				[["Wait", 1.2]],
				[["Haris", [], "floor", 180.0], ["Player", [Vector3(-0.45, 0, 1.9), Vector3(-1.2, 0, 1.9)], "floor", 180.0]],
			],
			1094: [  # D: shift on your feet, look across the rows, then go for the free spot a row back
				[["Player", [], "stop", -60.0]],
				[["Wait", 0.9]],
				[["Player", [], "stop", 60.0]],
				[["Wait", 0.9]],
				[["Player", [], "stop", 0.0]],
				[["Wait", 0.7]],
				[["Player", [Vector3(-0.45, 0, 1.9), Vector3(-1.2, 0, 1.9)], "floor", 180.0]],
			],
		},
		"pre": [
			["", "Between the AMAD & CCC Forum and the Finance & Endowment Forum, you step out to the washroom. When you return, a stranger has settled right into your spot next to your bag and notebook."],
			["", "Two seats down, Haris gives you a confused shrug."],
		],
		"post": [
			["", "Haris gives a small apologetic wave from two seats down.", "card:1093"],
			["", "The stranger stays focused forward, oblivious, until another row finally opens up.", "card:1094"],
		],	},
	{
		"room": "res://scenes/shas_foyer.tscn", "item": 110,
		"title": "The Queue Cutter",
		"beat": ["12:50", "Mon", "21 Sep", "Join the registration line in the foyer", "This line hasn't moved in ages."],
		"cast": {"Haris": ["haris", Vector3(-0.9, 0, 0.4)], "QueueCutter": ["crowd_student_c", Vector3(0, 0, -1.0)]},
		"pre": [
			["", "The midday sun beats down outside the foyer. The registration line snakes past the pillars, slow and humid. Haris is clutching his lanyard and dabbing sweat from his forehead."],
			["HARIS", "Eh bro, I think I'm melting out here. Hopefully it's our turn soon—"],
			["", "Before he finishes, a tall senior-looking student in a neat collared shirt slips straight into the gap in front of you both, scrolling on his phone as if nobody is standing there."],
			["QUEUE CUTTER", "(glancing sideways) Just a second, bro. Quick thing."],
			["HARIS", "(whispering) Uh... did he just cut right in front of us?"],
		],
		"post": [
			["", "The seconds stretch awkwardly. Haris glances at you, then quietly shuffles half a step back without another word.", "card:1104"],
		],
	},
	{
		"room": "res://scenes/kulliyyah_hall.tscn", "item": 111,
		"title": "The Starving Kitten",
		"beat": ["14:30", "Mon", "21 Sep", "Attend the afternoon safety briefing", ""],
		"pre": [
			["PRESENTER", "Remember, Ta'aruf students—keep the OSEM emergency hotline saved somewhere accessible. Never assume someone else has it written down."],
		],
	},
	{
		"room": "res://scenes/mosque_walkway.tscn", "item": 112,
		"beat": ["16:00", "Mon", "21 Sep", "Head to the next session", "Was that a meow?"],
		"cast": {"Haris": ["haris", Vector3(1.0, 0, 0.5)]},
		"pre": [
			["", "Stepping out onto the shaded mosque walkway between sessions, you hear a faint, trembling meow from beneath the bushes."],
			["HARIS", "Wait... do you hear that? Look under the railing—tiny thing looks starving."],
		],
		"gate": {"at": "card", "cards": [1121, 1122, 1124], "need": "plastic_dish",
			"objective": "Find a clean plastic dish nearby",
			"lines": [["", "The kitten needs something to eat from. There must be a clean dish or lid lying around the walkway."]]},
		"post": [
			["", "You set the plastic dish down and kneel beside it, quietly watching the kitten eat.", "card:1121,1122,1124"],
			["", "You walk on along the walkway. Haris trails a step behind, glancing back once.", "card:1123"],
		],
	},
	{
		"room": "res://scenes/kulliyyah_hall.tscn", "item": 113, "auto": true,
		"title": "Marathon Briefings & Silent Tremors",
		"beat": ["15:30", "Tue", "22 Sep", "Sit through the marathon briefings", "Nine hours of briefings."],
		"cast": {"Haris": ["haris", Vector3(1.0, 0, 0.4)]},
		"pre": [
			["", "Hours of consecutive briefings blur together under cool fluorescent light. Beside you, Haris tries to stay upright, hands resting awkwardly on his knees."],
			["", "When he reaches for his pen, his fingers tremble just enough to tap against his notepad."],
		],
	},
	{
		"room": "res://scenes/kulliyyah_courtyard.tscn", "item": 114,
		"title": "The Lost Student & Empty Blister Pack",
		"beat": ["10:30", "Wed", "23 Sep", "Get to your next session", ""],
		"cast": {"Haris": ["haris", Vector3(-1.0, 0, 0.5)]},
		"intro": [
			["", "Between morning sessions, the courtyard bustles with new students hurrying in different directions."],
		],
		"pre": [
			["", "Near a signpost, a breathless freshman squints hopelessly at a phone with zero signal. Out of the corner of your eye, Haris discreetly slips an empty blister pack into his pocket."],
		],
		"post": [
			["", "You and the freshman head off across the courtyard together while Haris waits by the signpost.", "card:1141"],
		],
	},

	# ---------------- ACT III: RESOLUTION ----------------
	{
		"room": "res://scenes/rain_corridor.tscn", "item": 115,
		"title": "Act III\nRainstorm on the Unfamiliar Path", "mood": "storm", "qte": "rain_collapse", "quiz": true,
		"beat": ["17:05", "Thu", "24 Sep", "Get Haris back through the rain", "He's barely said a word all day."],
		"cast": {"Haris": ["haris", Vector3(1.0, 0, 0.5)]},
		"intro": [
			["", "Slate-blue storm clouds roll in fast over Gombak. Heavy rain hammers the zinc awning, and thunder rumbles across the hills."],
		],
		"offers": [
			{"at": "intro", "item": "umbrella", "ask": "It's pouring hard. Use your umbrella?",
				"yes": "Use Umbrella", "no": "Save It",
				"yes_lines": [["", "You snap the umbrella open over you and Haris as you walk."]]},
		],
		"pre": [
			["", "Haris walks right beside you along the rain-slicked path, breathing unevenly, one hand pressed briefly against his chest."],
			["HARIS", "(voice strained over the rain) Bro... slow down a bit... my vision's going kinda fuzzy—"],
		],
		"gate": {"at": "qte", "skip_if": "osem_hotline_note", "poi": "old_noticeboard",
			"objective": "Find an emergency number on the corridor noticeboard",
			"lines": [["", "You don't have the OSEM number. Somewhere along this corridor there has to be a noticeboard."]]},
		"after_qte": [
			["", "You pull up the OSEM hotline from your notes and dial straight away, giving your exact location over the thunder.", "has:osem_hotline_note"],
			["", "You read the OSEM hotline off the noticeboard and place the call, shouting your location over the thunder.", "not:osem_hotline_note"],
			["", "A distant siren cuts through the downpour. Sweeping red-and-blue ambulance lights flood the wet concrete walls and the puddles at your feet."],
			["", "The screen fades slowly to black."],
		],
	},
	{
		"room": "res://scenes/iium_clinic.tscn", "item": 116,
		"title": "The Waiting Room & The Truth",
		"beat": ["21:15", "Thu", "24 Sep", "Talk to the doctor", ""],
		"cast": {"Doctor": ["facilitator_m", Vector3(0.9, 0, -0.6)], "Haris": ["haris", Vector3(-1.0, 0, -1.0)]},
		"intro": [
			["", "The hum of air-conditioning replaces the roar of the rain. A tired-looking doctor stands near the consultation door."],
		],
		"pre": [
			["DOCTOR", "Assalamualaikum. Are you the roommate who called it in? Haris is stable now—severe dehydration, low electrolytes, and exhaustion piled up over the week. Good thing you didn't leave him out there. You can head in and see him now."],
			["", "When you step in, Haris is sitting upright on the edge of the clinic bed, looking apologetic."],
		],
	},
	{
		"room": "res://scenes/shas_prayer_hall.tscn", "item": 117, "auto": true,
		"title": "Standing Together at the Bai'ah", "mood": "bright",
		"beat": ["09:00", "Fri", "25 Sep", "Recite the Bai'ah pledge", ""],
		"cast": {"Haris": ["haris", Vector3(1.0, 0, 0.4)]},
		"pre": [
			["", "Morning sunlight pours through the high arched windows of SHAS Mosque. Rows of new students in crisp white baju Melayu stand shoulder to shoulder."],
			["", "Right next to you, Haris raises his hand alongside yours, pale but smiling steadily, and your voices blend into the calm hall as you recite the Bai'ah pledge together."],
		],
	},
	{
		"room": "res://scenes/behind_masjid_courtyard.tscn", "item": 0,
		"title": "Beyond Ta'aruf Week", "mood": "bright",
		"beat": ["16:00", "Fri", "25 Sep", "Find Haris", ""],
		"cast": {"Haris": ["haris", Vector3(0, 0, -0.9)]},
		"intro": [
			["", "Warm late-afternoon gold fills the courtyard. The week's rush has finally settled into a peaceful hum."],
		],
		"post": [
			["", "When you reach Haris, he turns around with his hands in his pockets and an easy grin."],
			["HARIS", "What should we makan tonight?"],
		],
	},
]
