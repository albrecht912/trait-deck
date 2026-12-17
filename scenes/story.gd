class_name Story

## ==========================================
## Story.gd — the whole game flow in play order, from the storyline doc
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
##   intro  cutscene when the room loads, before the player can move
##   pre    cutscene at the waypoint, before the cards
##   qte    QTEUI sequence played after "pre", before the cards
##   after_qte  cutscene right after the QTE, before the cards
##   post   cutscene after the card is played
##
## Cutscene lines: [speaker, text] — speaker "" is narration, "YOU" is the player.
## A third entry makes the line conditional on the bag: "has:<item>" or "not:<item>".
## ==========================================

## NPC replies to a played card, shown as speech bubbles over the speaker (no voice), after the
## card slides away and before the step's "post" cutscene. Keyed by card_id in data/seed.json
## (item id * 10 + option: a=1, b=2, c=3, d=4). Each line is [speaker, text], where speaker is the
## node name of the NPC in the current room (e.g. "Facilitator", "Crowd", "InternationalStudent");
## an optional third entry "has:<item>" / "not:<item>" works as in cutscenes. Lines play in order.
## Example (Act I, scene 1, card c "shared icebreaker"):
##   1013: [["Crowd", "Ha! The roundabout got us too. I'm Amir, this is Daniel and Hakim."]],
## TODO: write the replies (see FEATURES.md, "NPC card replies").
const RESPONSES := {
}

const STEPS: Array[Dictionary] = [
	# ---------------- ACT I: SETUP ----------------
	{
		"room": "res://scenes/mo_office.tscn", "item": 101,
		"title": "Act I\nArrival in Solitude", "mood": "act1",
		"beat": ["09:00", "Fri", "18 Sep", "Register at the Mahallah Office", "Nobody from my school came here. Just me."],
		"intro": [
			["", "You stand at the edge of the Mahallah registration queue, clutching your offer letter folder until the plastic sleeve warps under your thumb."],
			["", "Around you, freshmen are already trading jokes: old schoolmates, boarding-school batches, cousins. Nobody from your secondary school enrolled at IIUM."],
		],
	},
	{
		"room": "res://scenes/mo_office.tscn", "item": 102, "mood": "act1",
		"beat": ["09:40", "Fri", "18 Sep", "Collect your room key", ""],
		"pre": [
			["", "Ten minutes later, the line reaches the counter. A senior Ta'aruf facilitator in a crisp vest slides a brass key across the table."],
			["FACILITATOR", "Room 304, third floor. Alone ah? Where are you from? Long drive to Gombak?"],
		],
	},
	{
		"room": "res://scenes/mahallah_room.tscn", "item": 103,
		"title": "Room 304 & The Hidden Pillbox", "mood": "act1",
		"beat": ["13:00", "Fri", "18 Sep", "Unpack before the 14:45 briefing", ""],
		"intro": [
			["", "You push open the door of Room 304. A guy your age is tangled waist-deep in a navy-blue fitted bedsheet, losing the fight with his mattress."],
			["HARIS", "Assalamualaikum! Give me five seconds, I swear this bedsheet is winning. I'm Haris, by the way. KICT."],
			["YOU", "Waalaikumussalam. KICT too."],
			["HARIS", "No way! Wait, did you come with anyone from your old school?"],
			["YOU", "No. Just me."],
			["HARIS", "Seriously? Same here! Looks like it's you and me against Gombak, bro."],
			["", "As you unpack, you catch Haris sliding a small padded black medical pouch under his folded baju Melayu. He closes the wardrobe with a practiced smile."],
			["HARIS", "Just travel stuff my mom overpacked. Panadol, plasters, enough minyak angin for a whole battalion."],
		],
	},
	{
		"room": "res://scenes/mahallah_room.tscn", "item": 104, "mood": "act1",
		"beat": ["14:45", "Fri", "18 Sep", "Watch the CELPAD & CCC online briefings", "Tomorrow already looks packed."],
		"intro": [
			["", "Your student Wi-Fi isn't active yet, so Haris props his laptop in the middle of the shared desk for the CELPAD and CCC broadcasts."],
		],
	},
	{
		"room": "res://scenes/cafe.tscn", "item": 105,
		"title": "First Dinner at the Mahallah Cafe", "mood": "golden",
		"beat": ["19:30", "Fri", "18 Sep", "Find a table at the Mahallah Cafe", ""],
		"intro": [
			["", "After Maghrib, Haris refuses to let you eat dry instant noodles in the room and drags you down to the Mahallah Cafe."],
		],
		"pre": [
			["", "By the water dispenser, Haris dry-swallows a small white tablet and washes it down. He catches your eye and taps his temple."],
			["HARIS", "Vitamin C, bro. Cannot afford a flu during orientation week. Go grab us a table, I'll bring the teh o' limau."],
		],
		"post": [
			["", "Once Haris joins you, the tension eases. You trade stories: why KICT, your families, how strange it feels to start where nobody knows your name."],
			["HARIS", "Back in secondary school, people always put me in a box the moment they met me. It's nice... starting fresh."],
			["", "For half a second his eyes look tired. Then he laughs and steals a keropok off your plate."],
		],
	},
	{
		"room": "res://scenes/musolla.tscn", "item": 106,
		"title": "My Mahallah, My Second Home", "mood": "act1",
		"beat": ["20:00", "Sun", "20 Sep", "Join your usrah circle at the musolla", ""],
		"intro": [
			["", "The weekend blurs into placement tests and waves of Former-CFS students arriving with mountains of luggage."],
			["", "By Sunday night, the Mahallah Musolla courtyard is packed. Facilitators split everyone into tight usrah circles."],
		],
		"pre": [
			["", "The microphone travels from hand to hand. Haris gives you a thumbs-up as it lands in your lap."],
		],
	},
	{
		"room": "res://scenes/musolla.tscn", "item": 107, "mood": "act1",
		"beat": ["20:30", "Sun", "20 Sep", "Come up with a group chant", ""],
	},

	# ---------------- ACT II: CONFRONTATION ----------------
	{
		"room": "res://scenes/icc_outside.tscn", "item": 0,
		"title": "Act II\nSea of White at SHAS Mosque",
		"beat": ["08:20", "Mon", "21 Sep", "Climb the steps to SHAS Mosque", "Thousands of people. All in white."],
		"post": [
			["", "Halfway up the grand stairs, Haris stops and grips the brass handrail, his chest heaving."],
			["YOU", "Haris? You okay?"],
			["HARIS", "Yeah, yeah. Stairs just hit different on an empty stomach, bro. Come on, before STADD locks the back doors."],
		],
	},
	{
		"room": "res://scenes/icc_inside.tscn", "item": 108,
		"beat": ["09:20", "Mon", "21 Sep", "Find a seat in the Main Prayer Hall", ""],
	},
	{
		"room": "res://scenes/icc_inside.tscn", "item": 109,
		"beat": ["12:00", "Mon", "21 Sep", "Get back to your seat", "Was gone for one minute."],
	},
	{
		"room": "res://scenes/shas_foyer.tscn", "item": 110,
		"title": "The Queue Cutter",
		"beat": ["12:50", "Mon", "21 Sep", "Queue for RHB card activation", "This queue hasn't moved in ages."],
		"pre": [
			["", "Haris leans heavily against a stone pillar. Sweat beads along his hairline; his chatter has gone completely quiet."],
			["YOU", "Hey, almost our turn. Hang in there."],
			["HARIS", "Yeah... just need to sit down for a minute once we're done."],
		],
	},
	{
		"room": "res://scenes/icc_inside.tscn", "item": 111,
		"beat": ["14:30", "Mon", "21 Sep", "Attend the OLA, OSHBE & OSEM safety briefing", ""],
	},
	{
		"room": "res://scenes/mosque_walkway.tscn", "item": 112,
		"title": "The Starving Kitten",
		"beat": ["18:05", "Mon", "21 Sep", "Head back before Maghrib", "Was that a meow?"],
		"post": [
			["", "Whatever you chose, Haris sits on the bench a moment longer, catching his breath with a quiet, grateful smile."],
		],
	},
	{
		"room": "res://scenes/icc_inside.tscn", "item": 113,
		"title": "Marathon Briefings & Silent Tremors",
		"beat": ["15:30", "Tue", "22 Sep", "Sit through the afternoon forums", "Nine hours of briefings."],
		"pre": [
			["", "Haris has his forehead pressed against his knees. When he reaches for his water, his hand trembles so hard the bottle rattles against the carpet."],
			["", "The mosque stairs. The sweat in the queue. The pill at dinner."],
			["YOU", "Haris... are you sure nothing's wrong? Your hand is shaking."],
		],
	},
	{
		"room": "res://scenes/kulliyyah_courtyard.tscn", "item": 114,
		"title": "The Lost Student",
		"beat": ["08:50", "Wed", "23 Sep", "Get to the Insan Madani session", ""],
		"intro": [
			["HARIS", "Go ahead first, bro. Washroom! Save me a seat!"],
			["", "He disappears down the side corridor, clutching his collar."],
		],
		"post": [
			["", "That night, on the dark walk back from Syarahan Madani, Haris's toe catches the curb and he stumbles hard against your shoulder."],
			["", "Later, under his desk lamp, you hear the crinkle of foil. Haris stares at an empty blister pack, then tucks his very last tablet into his sling bag."],
		],
	},

	# ---------------- ACT III: RESOLUTION ----------------
	{
		"room": "res://scenes/rain_corridor.tscn", "item": 115,
		"title": "Act III\nRainstorm on the Unfamiliar Path", "mood": "storm", "qte": "rain_collapse",
		"beat": ["17:05", "Thu", "24 Sep", "Get Haris back through the rain", "He's barely said a word all day."],
		"intro": [
			["HARIS", "Let's cut through the back wing. Looks covered all the way to the hill path."],
		],
		"pre": [
			["", "Every office door is locked. Nobody else is around, only rain hammering the concrete overhang."],
			["HARIS", "Hey... wait a second. The floor's... the floor's spinning..."],
		],
		"after_qte": [
			["", "You flip open your notebook, dial the OSEM hotline, give your exact block landmark, and sprint to the junction to wave down the clinic vehicle.", "has:osem_hotline_note"],
			["", "You search the locked corridor for any emergency number, find a faded security line on a noticeboard, and shout your location over the thunder until medics arrive.", "not:osem_hotline_note"],
		],
	},
	{
		"room": "res://scenes/iium_clinic.tscn", "item": 116,
		"title": "The Waiting Room & The Truth",
		"beat": ["21:15", "Thu", "24 Sep", "Wait for news of Haris", ""],
		"intro": [
			["", "Soaked to the bone, you wait on a plastic chair outside the treatment bay. The WADAH & ABIM broadcast plays softly on the lobby screen."],
		],
		"pre": [
			["DOCTOR", "His roommate? Good call getting him here fast. Dehydration, exhaustion and a missed dose. He's on a drip and his prescription is refilled. He's stable."],
			["HARIS", "I'm sorry, bro. I really scared you, didn't I?"],
			["HARIS", "Back in school, the moment people found out about my condition, everything changed. Everyone looked at me like I could break at any second."],
		],
		"post": [
			["", "Haris laughs, a real, unguarded laugh, as the doctor hands him a slip to rest through Friday morning so he'll be strong enough for the Bai'ah."],
		],
	},
	{
		"room": "res://scenes/icc_inside.tscn", "item": 117,
		"title": "Standing Together at the Bai'ah", "mood": "bright",
		"beat": ["15:00", "Fri", "25 Sep", "Take your place for the Bai'ah", ""],
		"intro": [
			["", "That morning you crossed the prayer hall alone. Your chest wasn't tight. You even saved a spot by the aisle for Haris."],
			["HARIS", "Took it with lunch. Two glasses of water. Zero excuses."],
			["", "At 15:00, thousands of freshmen rise together. Shoulder to shoulder with Haris, you raise your right hand and recite the pledge."],
		],
	},
	{
		"room": "res://scenes/shas_foyer.tscn", "item": 0,
		"title": "Beyond Ta'aruf Week", "mood": "bright",
		"beat": ["16:00", "Fri", "25 Sep", "Explore the Clubs & Societies exhibition", ""],
		"post": [
			["", "Week 1. Walking to KICT lectures side by side, you wave at the freshman from the courtyard, and pass a once-skinny calico kitten sunbathing by the mosque walkway."],
			["", "At night, under the cafe's string lights, you argue over deadlines and share fries. No longer the quiet kid counting the hours until home."],
		],
	},
]

