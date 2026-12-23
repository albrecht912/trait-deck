class_name CharacterAnimator
extends RefCounted

## Builds "idle", "walk", "sit", "clap", "lean", "reach", "phone", "sit_reach" and "sit_phone" clips for a character model on its own AnimationPlayer and starts idle.
##   idle (4.8 s): breathing, weight shift, slow head turn; kitten ear twitch + tail swish.
##   walk (0.5 s, two steps): legs swing from HipPivot*, arms counter-swing from ShoulderPivot*,
##        body bobs at each passing step and squashes slightly on each footfall.
##   sit, clap: idle with the legs swung forward onto a seat / the arms clapping every CLAP_BEAT.
##   reach, sit_reach: right hand held out (standing / seated). phone, sit_phone: head down over a phone.
##   sit_type, sit_photo, sit_doze: typing on a phone and checking it against the front / holding it up for
##        a photo / nodding off and jerking awake. Phone clips put a phone in the right hand (PHONE_CLIPS).
##   kneel, kneel_reach: down on both knees looking low / setting something down with the right hand.
##   eat (kitten, no arms): head bobbing in a dish; its idle trembles.
##   lean: panting, body tipped to its -X side with that hand propped out (Haris at the tree).
## Pivot empties come from art/src/build_characters.py. Keys are offsets from each node's rest pose,
## so crowd students pre-rotated to face each other keep their facing. Both clips key the same
## body/head/limb properties, so blending between them always settles back to the rest pose.

const IDLE_LENGTH := 4.8
const WALK_LENGTH := 0.5
const BLEND := 0.15
const PHONE_CLIPS: Array[StringName] = [&"phone", &"sit_phone", &"sit_type", &"sit_photo", &"stand_lost", &"stand_ask", &"stand_listen", &"stand_droop", &"stand_call", &"kneel_call"]
## Scripted acting (Act II-4 seated, Act II-5 standing), built from "sit" (or "base") the first time each is played. Tracks hold [seconds, degrees
## from the resting pose]: "head", "body", and the arms "L" (model -X: Haris's side when you sit beside
## him) and "R"; -X lifts an arm forward. "eyes": [seconds, openness]. "shake": degrees of tremor per arm.
## "lift": [seconds, metres] raises the body. "loop" repeats, the others hold their last key. "holds": [prop in HELD, hand].
const ACTING := {
	&"sit_tremble": {"loop": true, "shake": {"L": 3.0, "R": 3.0}, "body": [[0, Vector3(5, 0, 0)]],
		"head": [[0, Vector3(6, 0, 0)], [2.4, Vector3(10, -4, 4)], [4.8, Vector3(6, 0, 0)]],
		"L": [[0, Vector3(-52, 14, 0)]], "R": [[0, Vector3(-52, -14, 0)]]},
	&"sit_pen": {"loop": true, "shake": {"L": 5.0, "R": 2.0}, "holds": ["pen", "Hand-1"], "body": [[0, Vector3(4, 0, 0)]],
		"head": [[0, Vector3(6, -6, 0)], [2.4, Vector3(10, -4, 4)], [4.8, Vector3(6, -6, 0)]], "L": [[0, Vector3(-93, 6, 0)]], "R": [[0, Vector3(-90, -18, 0)]]},
	&"sit_neck": {"length": 3.0, "body": [[0, Vector3(0, 0, 0)]],
		"head": [[0, Vector3(10, 0, 0)], [0.6, Vector3(-4, 28, -7)], [3.0, Vector3(-2, 24, -5)]],
		"eyes": [[0, 1.0], [0.5, 1.0], [0.7, 0.25], [2.2, 0.25], [2.4, 1.0]],
		"L": [[0, Vector3(-60, 0, 0)], [0.6, Vector3(-165, -8, -34)], [0.95, Vector3(-158, -8, -26)], [1.3, Vector3(-165, -8, -34)],
			[1.65, Vector3(-158, -8, -26)], [2.0, Vector3(-165, -8, -34)], [3.0, Vector3(-160, -8, -30)]],
		"R": [[0, Vector3(-52, -14, 0)]]},
	&"sit_offer": {"length": 1.0, "holds": ["sachet", "Hand-1"], "body": [[0, Vector3.ZERO], [0.7, Vector3(3, -14, 4)]],
		"head": [[0, Vector3.ZERO], [0.5, Vector3(6, -46, 0)]],
		"L": [[0, Vector3(-40, 0, 0)], [0.8, Vector3(-98, -20, 0)]], "R": [[0, Vector3(-45, -10, 0)]]},
	&"sit_turn": {"length": 1.0, "body": [[0, Vector3(3, -14, 4)]], "head": [[0, Vector3(6, -46, 0)]],
		"L": [[0, Vector3(-98, -20, 0)], [0.6, Vector3(-45, 10, 0)]], "R": [[0, Vector3(-45, -10, 0)]]},
	&"sit_take": {"length": 1.6, "body": [[0, Vector3(4, 0, 0)]],
		"head": [[0, Vector3(8, 0, 0)], [0.4, Vector3(8, 36, 0)]], "eyes": [[0, 1.0], [0.6, 1.0], [0.68, 0.1], [0.8, 1.0], [0.95, 1.0], [1.03, 0.1], [1.15, 1.0]],
		"L": [[0, Vector3(-52, 14, 0)]], "R": [[0, Vector3(-52, -14, 0)], [0.9, Vector3(-52, -14, 0)], [1.5, Vector3(-96, 22, 0)]]},
	&"sit_hold": {"length": 1.4, "holds": ["sachet", "Hand1"], "body": [[0, Vector3(4, 0, 0)]],
		"head": [[0, Vector3(8, 30, 0)], [0.5, Vector3(11, 6, 0)], [1.4, Vector3(7, 10, 5)]],
		"L": [[0, Vector3(-52, 14, 0)], [0.6, Vector3(-94, 22, 0)]], "R": [[0, Vector3(-96, 22, 0)], [0.6, Vector3(-100, -18, 0)]]},
	&"sit_drink": {"length": 3.0, "holds": ["bottle", "Hand-1"], "body": [[0, Vector3(4, 0, 0)], [0.8, Vector3(-4, 0, 0)]],
		"head": [[0, Vector3(10, 0, 0)], [0.8, Vector3(-12, 0, 0)], [2.2, Vector3(-16, 0, 0)], [2.9, Vector3(2, 0, 0)]],
		"eyes": [[0, 1.0], [0.8, 1.0], [1.0, 0.15], [2.2, 0.15], [2.4, 1.0]],
		"L": [[0, Vector3(-94, 0, 0)], [0.8, Vector3(-122, 30, 0)], [2.2, Vector3(-126, 30, 0)], [2.9, Vector3(-94, 0, 0)]],
		"R": [[0, Vector3(-52, -14, 0)]]},
	&"sit_rest": {"length": 2.0, "body": [[0, Vector3.ZERO], [1.0, Vector3(-9, 0, 0)]],
		"head": [[0, Vector3(4, 0, 0)], [1.1, Vector3(-8, 0, 5)], [2.0, Vector3(-6, 0, 7)]], "eyes": [[0, 1.0], [0.8, 1.0], [1.2, 0.1]],
		"L": [[0, Vector3(-46, 10, 0)]], "R": [[0, Vector3(-46, -10, 0)]]},
	&"sit_write": {"loop": true, "holds": ["pen", "Hand-1"], "shake": {"L": 2.5}, "body": [[0, Vector3(4, 0, 0)]],
		"head": [[0, Vector3(13, 0, 0)], [1.7, Vector3(13, 0, 0)], [2.1, Vector3(-9, 0, 0)], [2.9, Vector3(-9, 0, 0)], [3.3, Vector3(13, 0, 0)], [4.8, Vector3(13, 0, 0)]],
		"L": [[0, Vector3(-95, 16, 0)], [1.6, Vector3(-95, 2, 0)], [1.9, Vector3(-95, 16, 0)], [3.2, Vector3(-95, 16, 0)], [4.8, Vector3(-95, 4, 0)]],
		"R": [[0, Vector3(-92, -20, 0)]]},
	&"sit_pat": {"length": 2.6, "body": [[0, Vector3.ZERO], [0.5, Vector3(0, -8, 6)], [2.0, Vector3(0, -8, 6)], [2.6, Vector3.ZERO]],
		"head": [[0, Vector3.ZERO], [0.4, Vector3(2, -44, 0)], [2.0, Vector3(2, -44, 0)], [2.6, Vector3(-2, 0, 0)]],
		"L": [[0, Vector3(-45, 0, 0)], [0.6, Vector3(-92, -72, 0)], [0.85, Vector3(-80, -72, 0)], [1.1, Vector3(-92, -72, 0)],
			[1.35, Vector3(-80, -72, 0)], [1.9, Vector3(-86, -72, 0)], [2.6, Vector3(-45, 10, 0)]], "R": [[0, Vector3(-45, -10, 0)]]},
	&"sit_nod": {"length": 2.0, "shake": {"L": 1.5, "R": 1.5}, "body": [[0, Vector3(5, 0, 0)]],
		"head": [[0, Vector3(14, 0, 0)], [0.4, Vector3(2, 34, 0)], [0.7, Vector3(16, 34, 0)], [1.0, Vector3(2, 34, 0)], [1.3, Vector3(14, 34, 0)], [1.6, Vector3(4, 30, 0)]],
		"L": [[0, Vector3(-52, 14, 0)]], "R": [[0, Vector3(-52, -14, 0)]]},
	&"sit_ask": {"length": 1.2, "body": [[0, Vector3.ZERO], [0.7, Vector3(6, -16, 9)]],
		"head": [[0, Vector3.ZERO], [0.6, Vector3(4, -48, 0)], [1.2, Vector3(4, -46, 7)]],
		"L": [[0, Vector3(-45, 10, 0)], [0.8, Vector3(-62, -14, 0)]], "R": [[0, Vector3(-45, -10, 0)]]},
	&"sit_hands": {"length": 4.0, "shake": {"L": 3.5, "R": 3.5}, "body": [[0, Vector3(4, 0, 0)]],
		"head": [[0, Vector3(8, 0, 0)], [0.5, Vector3(0, 38, 0)], [1.5, Vector3(0, 38, 0)], [2.2, Vector3(13, 0, 0)], [4.0, Vector3(14, -3, 4)]],
		"L": [[0, Vector3(-93, 6, 0)], [1.4, Vector3(-93, 6, 0)], [2.1, Vector3(-97, 16, 0)]],
		"R": [[0, Vector3(-90, -18, 0)], [1.4, Vector3(-90, -18, 0)], [2.1, Vector3(-97, -16, 0)]]},
	&"sit_watch": {"length": 1.0, "body": [[0, Vector3.ZERO]], "head": [[0, Vector3.ZERO], [0.7, Vector3(16, -42, 0)]],
		"L": [[0, Vector3(-45, 10, 0)]], "R": [[0, Vector3(-45, -10, 0)]]},
	&"sit_worry": {"length": 4.0, "body": [[0, Vector3(2, 0, 0)]],
		"head": [[0, Vector3(16, -42, 0)], [1.2, Vector3(16, -42, 0)], [2.4, Vector3(12, 0, 0)], [3.2, Vector3(-3, 0, 0)]],
		"eyes": [[0, 1.0], [1.3, 1.0], [1.6, 0.15], [2.2, 0.15], [2.6, 1.0]],
		"L": [[0, Vector3(-45, 10, 0)]], "R": [[0, Vector3(-45, -10, 0)], [0.8, Vector3(-80, -52, 0)]]},
	# standing: the lost freshman hunting for signal, asking, following directions, nodding, let down, given the map
	&"stand_lost": {"base": &"idle", "loop": true, "body": [[0, Vector3(4, 0, 0)], [1.8, Vector3(4, -16, 0)], [3.4, Vector3(2, 18, 0)], [4.8, Vector3(4, 0, 0)]],
		"head": [[0, Vector3(14, 0, 0)], [1.4, Vector3(14, 0, 0)], [2.0, Vector3(-8, -28, 0)], [2.8, Vector3(-10, 6, 0)], [3.6, Vector3(-6, 28, 0)], [4.8, Vector3(14, 0, 0)]],
		"L": [[0, Vector3(-20, 0, 0)], [2.0, Vector3(-150, -10, -20)], [3.6, Vector3(-150, -10, -20)], [4.8, Vector3(-20, 0, 0)]],
		"R": [[0, Vector3(-78, -14, 0)], [1.4, Vector3(-78, -14, 0)], [2.0, Vector3(-128, 0, 0)], [3.6, Vector3(-128, 0, 0)], [4.4, Vector3(-78, -14, 0)]]},
	&"stand_ask": {"base": &"idle", "loop": true, "lift": [[0, 0.0], [0.6, 0.02], [1.2, 0.0], [1.8, 0.02], [2.4, 0.0], [3.0, 0.02], [3.6, 0.0], [4.2, 0.02], [4.8, 0.0]],
		"body": [[0, Vector3(6, 0, 0)]], "head": [[0, Vector3(-6, 0, 4)], [2.4, Vector3(-6, 0, -4)], [4.8, Vector3(-6, 0, 4)]],
		"L": [[0, Vector3(-60, 6, 0)], [1.2, Vector3(-78, -10, 0)], [2.4, Vector3(-60, 6, 0)], [3.6, Vector3(-78, -10, 0)], [4.8, Vector3(-60, 6, 0)]],
		"R": [[0, Vector3(-66, -10, 0)]]},
	&"stand_listen": {"base": &"idle", "length": 5.2, "body": [[0, Vector3(3, 0, 0)]],
		"head": [[0, Vector3(-4, 0, 0)], [0.8, Vector3(-4, -42, 0)], [1.7, Vector3(-4, -42, 0)], [2.3, Vector3(-4, 48, 0)], [3.2, Vector3(-4, 48, 0)], [3.8, Vector3(-14, 0, 0)], [5.2, Vector3(-6, 0, 0)]],
		"L": [[0, Vector3(-20, 0, 0)]], "R": [[0, Vector3(-60, -10, 0)]]},
	&"stand_nod": {"base": &"idle", "loop": true,
		"head": [[0, Vector3(-4, 0, 0)], [0.35, Vector3(14, 0, 0)], [0.7, Vector3(-4, 0, 0)], [1.05, Vector3(14, 0, 0)], [1.4, Vector3(-4, 0, 0)], [2.6, Vector3(-4, 0, 4)], [2.95, Vector3(14, 0, 0)], [3.3, Vector3(-4, 0, 0)], [4.8, Vector3(-4, 0, 0)]],
		"L": [[0, Vector3(-72, 24, 0)]], "R": [[0, Vector3(-72, -24, 0)]]},
	&"stand_droop": {"base": &"idle", "length": 2.0, "body": [[0, Vector3(4, 0, 0)], [1.0, Vector3(9, 0, 0)]],
		"head": [[0, Vector3(-6, 0, 0)], [1.0, Vector3(14, 0, 0)], [2.0, Vector3(12, 8, 5)]],
		"L": [[0, Vector3(-40, 0, 0)], [1.0, Vector3(-6, 0, 0)]], "R": [[0, Vector3(-66, -10, 0)], [1.2, Vector3(-30, -6, 0)]]},
	&"stand_sad": {"base": &"idle", "length": 2.0, "body": [[0, Vector3(4, 0, 0)], [1.0, Vector3(9, 0, 0)]],
		"head": [[0, Vector3(-6, 0, 0)], [1.0, Vector3(14, 0, 0)], [2.0, Vector3(12, 8, 5)]],
		"L": [[0, Vector3(-40, 0, 0)], [1.0, Vector3(-6, 0, 0)]], "R": [[0, Vector3(-66, -10, 0)], [1.2, Vector3(-30, -6, 0)]]},
	&"stand_take": {"base": &"idle", "length": 1.4, "body": [[0, Vector3(4, 0, 0)], [1.2, Vector3(9, 0, 0)]],
		"head": [[0, Vector3(-4, 0, 0)], [0.6, Vector3(8, 0, 0)]], "eyes": [[0, 1.0], [0.7, 1.0], [0.78, 0.1], [0.9, 1.0]],
		"L": [[0, Vector3(-20, 0, 0)], [0.5, Vector3(-20, 0, 0)], [1.2, Vector3(-86, 14, 0)]], "R": [[0, Vector3(-20, 0, 0)]]},
	&"stand_glad": {"base": &"idle", "length": 3.0, "holds": ["map", "Hand-1"], "lift": [[0, 0.0], [0.8, 0.0], [0.95, 0.1], [1.1, 0.0], [1.25, 0.1], [1.4, 0.0], [3.0, 0.0]],
		"head": [[0, Vector3(10, 0, 0)], [0.6, Vector3(12, 0, 0)], [0.9, Vector3(-8, 0, 0)], [3.0, Vector3(-6, 0, 5)]], "eyes": [[0, 1.0], [0.7, 1.0], [0.9, 1.15]],
		"L": [[0, Vector3(-86, 14, 0)], [0.6, Vector3(-80, 20, 0)]], "R": [[0, Vector3(-20, 0, 0)], [0.8, Vector3(-86, -20, 0)]]},
	&"stand_relief": {"base": &"idle", "length": 2.4, "lift": [[0, 0.0], [0.5, 0.05], [1.2, -0.02], [2.4, 0.0]],
		"body": [[0, Vector3(6, 0, 0)], [0.6, Vector3(-3, 0, 0)]], "head": [[0, Vector3(-4, 0, 0)], [0.6, Vector3(-10, 0, 0)], [1.3, Vector3(4, 0, 0)], [2.0, Vector3(-5, 0, 6)]],
		"L": [[0, Vector3(-60, 6, 0)], [0.8, Vector3(-84, 44, 0)]], "R": [[0, Vector3(-40, -6, 0)], [1.0, Vector3(-10, 0, 0)]]},
	# standing: you (fountain behind on +X, walkway on -X, stairs ahead) and Haris hiding the empty strip
	&"stand_point": {"base": &"idle", "length": 5.2,
		"body": [[0, Vector3.ZERO], [0.7, Vector3(0, 52, 0)], [1.6, Vector3(0, 52, 0)], [2.3, Vector3(0, -14, 0)], [3.2, Vector3(0, -14, 0)], [3.8, Vector3.ZERO]],
		"head": [[0, Vector3.ZERO], [0.7, Vector3(0, 16, 0)], [1.6, Vector3(0, 16, 0)], [2.3, Vector3(0, -34, 0)], [3.2, Vector3(0, -34, 0)], [3.8, Vector3(-10, 0, 0)], [4.7, Vector3(-10, 0, 0)], [5.2, Vector3.ZERO]],
		"R": [[0, Vector3.ZERO], [0.7, Vector3(-92, 56, 0)], [1.6, Vector3(-92, 56, 0)], [2.2, Vector3.ZERO]],
		"L": [[0, Vector3.ZERO], [1.7, Vector3.ZERO], [2.3, Vector3(-92, -46, 0)], [3.2, Vector3(-92, -46, 0)], [3.8, Vector3(-132, -6, 0)], [4.7, Vector3(-132, -6, 0)], [5.2, Vector3(-10, 0, 0)]]},
	&"stand_invite": {"base": &"idle", "length": 3.2,
		"body": [[0, Vector3.ZERO], [0.5, Vector3(0, 34, 0)], [1.4, Vector3(0, 34, 0)], [2.0, Vector3(0, -8, 0)]],
		"head": [[0, Vector3.ZERO], [0.5, Vector3(0, 44, 0)], [1.4, Vector3(0, 44, 0)], [2.0, Vector3(-4, 0, 0)]],
		"R": [[0, Vector3.ZERO], [0.6, Vector3(-86, 36, 0)], [0.9, Vector3(-74, 36, 0)], [1.2, Vector3(-86, 36, 0)], [1.8, Vector3.ZERO]],
		"L": [[0, Vector3.ZERO], [1.6, Vector3.ZERO], [2.2, Vector3(-96, -34, 0)], [3.2, Vector3(-92, -40, 0)]]},
	&"stand_give": {"base": &"idle", "length": 1.0, "holds": ["map", "Hand-1"], "body": [[0, Vector3.ZERO], [0.7, Vector3(7, 0, 0)]],
		"L": [[0, Vector3(-30, 0, 0)], [0.7, Vector3(-94, 10, 0)]]},
	&"stand_awkward": {"base": &"idle", "length": 4.0,
		"body": [[0, Vector3.ZERO], [0.6, Vector3(-4, 10, 0)], [2.0, Vector3(-4, 10, 0)], [2.7, Vector3(0, 40, 0)], [3.4, Vector3(0, 40, 0)], [4.0, Vector3.ZERO]],
		"head": [[0, Vector3.ZERO], [0.6, Vector3(12, 26, 0)], [2.0, Vector3(12, 22, 0)], [2.7, Vector3(2, 26, 0)], [3.4, Vector3(2, 10, 0)], [4.0, Vector3(10, -4, 6)]],
		"R": [[0, Vector3.ZERO], [0.6, Vector3(-160, 8, 34)], [0.95, Vector3(-152, 8, 26)], [1.3, Vector3(-160, 8, 34)], [1.65, Vector3(-152, 8, 26)], [2.0, Vector3(-160, 8, 34)], [2.7, Vector3(-80, 48, 0)], [3.4, Vector3(-80, 48, 0)], [4.0, Vector3(-8, 0, 0)]],
		"L": [[0, Vector3.ZERO]]},
	&"stand_pocket": {"base": &"idle", "length": 3.0, "holds": ["blister", "Hand-1"],
		"body": [[0, Vector3(4, 0, 0)], [1.6, Vector3(4, 0, 0)], [2.4, Vector3(0, 0, -3)]],
		"head": [[0, Vector3(14, -8, 0)], [1.2, Vector3(14, -8, 0)], [1.6, Vector3(2, -36, 0)], [2.2, Vector3(2, -36, 0)], [2.8, Vector3(0, 0, 0)]],
		"L": [[0, Vector3(-80, 14, 0)], [1.5, Vector3(-80, 14, 0)], [2.6, Vector3(6, 0, 0)]], "R": [[0, Vector3(-66, -26, 0)], [1.4, Vector3(-66, -26, 0)], [2.0, Vector3.ZERO]]},
	# Act III-1. Gaits: you with the umbrella up, Haris barely keeping up with a hand on his chest
	&"walk_umbrella": {"base": &"walk", "length": 0.5, "loop": true, "holds": ["umbrella", "Hand1"], "R": [[0, Vector3(-88, 0, 0)]]},
	&"idle_umbrella": {"base": &"idle", "loop": true, "holds": ["umbrella", "Hand1"], "R": [[0, Vector3(-88, 0, 0)]]},
	&"walk_weak": {"base": &"walk", "length": 0.5, "loop": true, "holds": ["backpack", "Torso"], "body": [[0, Vector3(9, 0, 4)], [0.25, Vector3(12, 0, -3)], [0.5, Vector3(9, 0, 4)]],
		"head": [[0, Vector3(6, 0, 4)], [0.25, Vector3(10, 0, -2)], [0.5, Vector3(6, 0, 4)]], "R": [[0, Vector3(-80, -52, 0)]]},
	&"idle_weak": {"base": &"idle", "length": 1.6, "loop": true, "holds": ["backpack", "Torso"], "body": [[0, Vector3(8, 0, 0)], [0.7, Vector3(13, 0, 0)], [1.6, Vector3(8, 0, 0)]],
		"head": [[0, Vector3(4, 0, 3)], [0.7, Vector3(10, 0, 3)], [1.6, Vector3(4, 0, 3)]], "R": [[0, Vector3(-80, -52, 0)]], "L": [[0, Vector3(-8, 0, 0)]]},
	&"stand_dizzy": {"base": &"idle", "length": 3.2, "loop": true, "holds": ["backpack", "Torso"], "shake": {"L": 2.0, "R": 2.0},
		"body": [[0, Vector3(6, 0, 7)], [1.6, Vector3(10, 0, -7)], [3.2, Vector3(6, 0, 7)]], "head": [[0, Vector3(4, 8, 10)], [1.6, Vector3(10, -8, -10)], [3.2, Vector3(4, 8, 10)]],
		"eyes": [[0, 0.5], [0.6, 0.15], [1.2, 0.6], [2.2, 0.6], [2.4, 0.1], [2.8, 0.5], [3.2, 0.5]],
		"L": [[0, Vector3(-150, -8, -26)]], "R": [[0, Vector3(-80, -52, 0)]]},
	&"limp": {"base": &"idle", "length": 1.0, "holds": ["backpack", "Torso"], "head": [[0, Vector3(8, 0, 0)], [0.8, Vector3(-12, 0, -14)]], "eyes": [[0, 0.5], [0.4, 0.06]],
		"L": [[0, Vector3(-60, 0, -10)], [0.6, Vector3(-28, 0, -24)]], "R": [[0, Vector3(-80, -52, 0)], [0.6, Vector3(-24, 0, 24)]]},
	&"lie": {"base": &"idle", "length": 2.4, "loop": true, "lift": [[0, 0.0], [1.0, 0.012], [2.4, 0.0]], "eyes": [[0, 0.06]],
		"head": [[0, Vector3(0, -48, 0)]], "L": [[0, Vector3(-34, 0, 0)]], "R": [[0, Vector3(0, 0, 22)]]},
	&"stand_catch": {"base": &"idle", "length": 0.8, "body": [[0, Vector3(4, 0, 0)], [0.25, Vector3(18, 0, 0)]], "head": [[0, Vector3(-8, 0, 0)], [0.25, Vector3(-10, 0, 0)]],
		"L": [[0, Vector3(-60, 0, 0)], [0.2, Vector3(-88, 14, 0)]], "R": [[0, Vector3(-60, 0, 0)], [0.2, Vector3(-76, -14, 0)]]},
	&"stand_shock": {"base": &"idle", "length": 1.0, "loop": true, "shake": {"L": 3.0, "R": 3.0}, "body": [[0, Vector3(-6, 0, 0)]], "head": [[0, Vector3(8, 0, 0)]], "eyes": [[0, 1.15]],
		"L": [[0, Vector3(-122, 26, 0)]], "R": [[0, Vector3(-122, -26, 0)]]},
	&"kneel_hold": {"base": &"kneel", "body": [[0, Vector3(14, 0, 0)]], "head": [[0, Vector3(8, 0, 0)]], "L": [[0, Vector3(-62, 12, 0)]], "R": [[0, Vector3(-62, -12, 0)]]},
	&"kneel_check": {"base": &"kneel", "length": 2.0, "loop": true, "body": [[0, Vector3(14, -14, 0)], [1.0, Vector3(18, -6, 0)], [2.0, Vector3(14, -14, 0)]],
		"head": [[0, Vector3(6, -24, 0)], [0.8, Vector3(6, -24, 0)], [1.1, Vector3(10, 30, 0)], [1.8, Vector3(10, 30, 0)], [2.0, Vector3(6, -24, 0)]],
		"L": [[0, Vector3(-66, -6, 0)]], "R": [[0, Vector3(-50, 34, 0)], [0.5, Vector3(-62, 44, 0)], [1.0, Vector3(-46, 30, 0)], [1.5, Vector3(-62, 44, 0)], [2.0, Vector3(-50, 34, 0)]]},
	&"kneel_card": {"base": &"kneel", "length": 2.2, "holds": ["medcard", "Hand1"], "body": [[0, Vector3(14, 10, 0)], [0.6, Vector3(4, 0, 0)]],
		"head": [[0, Vector3(10, 20, 0)], [0.6, Vector3(12, 8, 0)], [1.4, Vector3(12, -4, 0)], [1.8, Vector3(2, -6, 0)]],
		"L": [[0, Vector3(-60, 0, 0)], [0.6, Vector3(-86, 34, 0)]], "R": [[0, Vector3(-56, 34, 0)], [0.6, Vector3(-114, 8, 26)]]},
	&"kneel_freeze": {"base": &"kneel", "length": 1.0, "loop": true, "shake": {"L": 4.0, "R": 4.0}, "body": [[0, Vector3(2, 0, 0)]], "head": [[0, Vector3(10, 0, -4)], [0.5, Vector3(10, 0, 4)], [1.0, Vector3(10, 0, -4)]],
		"eyes": [[0, 1.15]], "L": [[0, Vector3(-150, -6, -20)]], "R": [[0, Vector3(-150, 6, 20)]]},
	&"kneel_call": {"base": &"kneel", "length": 3.0, "loop": true, "body": [[0, Vector3(6, 0, 0)]], "head": [[0, Vector3(2, -10, -4)], [1.5, Vector3(8, 6, -4)], [3.0, Vector3(2, -10, -4)]],
		"L": [[0, Vector3(-58, 0, 0)]], "R": [[0, Vector3(-138, -4, 15)]]},
	&"stand_call": {"base": &"idle", "length": 3.0, "loop": true, "body": [[0, Vector3(2, 0, 0)]], "head": [[0, Vector3(-4, 8, -4)], [1.5, Vector3(4, 26, -4)], [3.0, Vector3(-4, 8, -4)]],
		"L": [[0, Vector3(-30, 0, 0)], [1.5, Vector3(-70, -30, 0)], [3.0, Vector3(-30, 0, 0)]], "R": [[0, Vector3(-138, -4, 15)]]},
	# Act III-2. The doctor with a clipboard, you waiting for news and then on your feet, Haris on the edge of the bed
	&"stand_chart": {"base": &"idle", "loop": true, "holds": ["clipboard", "Hand-1"], "body": [[0, Vector3(3, 0, 0)]],
		"head": [[0, Vector3(14, -6, 0)], [2.2, Vector3(14, 6, 0)], [3.0, Vector3(16, 6, 5)], [4.8, Vector3(14, -6, 0)]], "eyes": [[0, 0.75]],
		"L": [[0, Vector3(-84, 24, 0)]], "R": [[0, Vector3(-86, -30, 0)], [1.2, Vector3(-80, -36, 0)], [2.4, Vector3(-86, -30, 0)], [3.6, Vector3(-80, -36, 0)], [4.8, Vector3(-86, -30, 0)]]},
	&"stand_explain": {"base": &"idle", "loop": true, "holds": ["clipboard", "Hand-1"], "body": [[0, Vector3(3, 0, 0)], [2.4, Vector3(4, 5, 0)], [4.8, Vector3(3, 0, 0)]],
		"head": [[0, Vector3(-2, 0, 0)], [0.9, Vector3(8, 0, 0)], [1.4, Vector3(-2, 0, 3)], [3.0, Vector3(15, -6, 0)], [3.8, Vector3(-2, 0, 0)], [4.8, Vector3(-2, 0, 0)]], "eyes": [[0, 0.8]],
		"L": [[0, Vector3(-70, 24, 0)]], "R": [[0, Vector3(-52, 0, 0)], [0.8, Vector3(-78, 18, 0)], [1.8, Vector3(-56, -8, 0)], [2.8, Vector3(-82, 14, 0)], [3.8, Vector3(-56, -8, 0)], [4.8, Vector3(-52, 0, 0)]]},
	&"stand_usher": {"base": &"idle", "length": 2.4, "holds": ["clipboard", "Hand-1"], "body": [[0, Vector3(3, 0, 0)], [0.8, Vector3(5, 26, 0)]],
		"head": [[0, Vector3(-2, 0, 0)], [0.6, Vector3(2, 26, 0)], [1.3, Vector3(2, 26, 0)], [1.9, Vector3(4, -26, 4)]],
		"L": [[0, Vector3(-60, 24, 0)]], "R": [[0, Vector3(-40, 0, 0)], [0.8, Vector3(-84, 52, 0)]]},
	&"stand_wring": {"base": &"idle", "loop": true, "shake": {"L": 1.5, "R": 1.5}, "body": [[0, Vector3(5, 0, 0)], [2.4, Vector3(7, 0, 2)], [4.8, Vector3(5, 0, 0)]],
		"head": [[0, Vector3(-5, 0, 0)], [2.4, Vector3(-3, 0, 5)], [4.8, Vector3(-5, 0, 0)]],
		"L": [[0, Vector3(-68, 40, 0)], [0.8, Vector3(-74, 46, 0)], [1.6, Vector3(-68, 40, 0)], [2.4, Vector3(-74, 46, 0)], [3.2, Vector3(-68, 40, 0)], [4.8, Vector3(-68, 40, 0)]],
		"R": [[0, Vector3(-74, -46, 0)], [0.8, Vector3(-68, -40, 0)], [1.6, Vector3(-74, -46, 0)], [2.4, Vector3(-68, -40, 0)], [3.2, Vector3(-74, -46, 0)], [4.8, Vector3(-74, -46, 0)]]},
	&"stand_scold": {"base": &"idle", "length": 3.4, "body": [[0, Vector3.ZERO], [0.4, Vector3(9, 0, 0)], [2.4, Vector3(9, 0, 0)], [3.0, Vector3(0, 0, 0)]],
		"head": [[0, Vector3.ZERO], [0.4, Vector3(2, 0, 0)], [0.8, Vector3(2, 12, 0)], [1.1, Vector3(2, -12, 0)], [1.4, Vector3(2, 10, 0)], [1.8, Vector3(2, 0, 0)], [2.8, Vector3(4, 0, 8)]],
		"L": [[0, Vector3.ZERO], [0.4, Vector3(-30, 0, -34)]],
		"R": [[0, Vector3.ZERO], [0.4, Vector3(-112, -8, 0)], [0.7, Vector3(-88, -8, 0)], [1.0, Vector3(-112, -8, 0)], [1.3, Vector3(-88, -8, 0)], [1.6, Vector3(-112, -8, 0)], [2.0, Vector3(-88, -8, 0)], [2.8, Vector3(-20, 0, 0)]]},
	&"stand_comfort": {"base": &"idle", "length": 3.0, "body": [[0, Vector3.ZERO], [0.8, Vector3(7, 0, 0)]],
		"head": [[0, Vector3.ZERO], [0.5, Vector3(2, 14, 0)], [0.9, Vector3(2, -14, 0)], [1.4, Vector3(0, 0, 7)]],
		"L": [[0, Vector3.ZERO], [0.8, Vector3(-94, 6, 0)], [1.3, Vector3(-84, 6, 0)], [1.8, Vector3(-94, 6, 0)], [2.3, Vector3(-84, 6, 0)], [2.8, Vector3(-90, 6, 0)]], "R": [[0, Vector3.ZERO]]},
	&"stand_count": {"base": &"idle", "length": 3.6, "body": [[0, Vector3(3, 0, 0)]],
		"head": [[0, Vector3(8, 0, 0)], [0.5, Vector3(14, 0, 0)], [0.8, Vector3(2, 0, 0)], [1.3, Vector3(14, 0, 0)], [1.6, Vector3(2, 0, 0)], [2.1, Vector3(14, 0, 0)], [2.5, Vector3(-3, 0, 0)]],
		"L": [[0, Vector3(-82, 26, 0)], [2.4, Vector3(-82, 26, 0)], [2.8, Vector3(-30, 0, -34)]],
		"R": [[0, Vector3(-70, -10, 0)], [0.5, Vector3(-84, -40, 0)], [0.8, Vector3(-74, -14, 0)], [1.3, Vector3(-84, -40, 0)], [1.6, Vector3(-74, -14, 0)], [2.1, Vector3(-84, -40, 0)], [2.6, Vector3(-104, 0, 0)], [3.0, Vector3(-88, 0, 0)]]},
	&"stand_shaky": {"base": &"idle", "length": 4.0, "shake": {"L": 4.0, "R": 4.0}, "body": [[0, Vector3(4, 0, 0)], [2.6, Vector3(6, 0, 0)], [3.2, Vector3(0, 0, 0)]],
		"head": [[0, Vector3(16, 0, 0)], [2.4, Vector3(17, 0, 0)], [3.0, Vector3(-6, 0, 0)], [4.0, Vector3(-4, 0, 6)]], "eyes": [[0, 1.0], [2.5, 1.0], [2.7, 0.15], [3.1, 0.15], [3.3, 1.0]],
		"L": [[0, Vector3(-86, 14, 0)], [2.6, Vector3(-86, 14, 0)], [3.2, Vector3(-84, 44, 0)]], "R": [[0, Vector3(-86, -14, 0)], [2.6, Vector3(-86, -14, 0)], [3.2, Vector3(-84, -44, 0)]]},
	&"sit_sorry": {"loop": true, "body": [[0, Vector3(6, 0, 0)]], "head": [[0, Vector3(16, 0, 0)], [2.0, Vector3(17, 5, 3)], [2.8, Vector3(3, 0, 3)], [3.6, Vector3(3, 0, 3)], [4.8, Vector3(16, 0, 0)]],
		"L": [[0, Vector3(-58, 26, 0)]], "R": [[0, Vector3(-58, -26, 0)]]},
	&"sit_sheepish": {"loop": true, "body": [[0, Vector3(2, 0, 3)]], "head": [[0, Vector3(8, 10, 5)], [1.6, Vector3(-3, 0, 8)], [3.4, Vector3(-3, 0, 8)], [4.8, Vector3(8, 10, 5)]],
		"L": [[0, Vector3(-52, 14, 0)]], "R": [[0, Vector3(-160, 8, 34)], [0.6, Vector3(-152, 8, 26)], [1.2, Vector3(-160, 8, 34)], [1.8, Vector3(-152, 8, 26)], [2.4, Vector3(-160, 8, 34)], [3.6, Vector3(-156, 8, 30)], [4.8, Vector3(-160, 8, 34)]]},
	&"sit_laugh": {"length": 4.0, "lift": [[0, 0.0], [0.2, 0.02], [0.4, 0.0], [0.6, 0.02], [0.8, 0.0], [1.0, 0.02], [1.2, 0.0], [4.0, 0.0]], "body": [[0, Vector3(4, 0, 0)], [0.5, Vector3(-6, 0, 0)], [1.6, Vector3(3, 0, 0)]],
		"head": [[0, Vector3(6, 0, 0)], [0.5, Vector3(-10, 0, 4)], [1.4, Vector3(10, 0, -4)], [3.0, Vector3(10, 0, 4)], [3.6, Vector3(-3, 0, 5)]], "eyes": [[0, 1.0], [0.3, 0.12], [3.0, 0.12], [3.4, 1.0]],
		"L": [[0, Vector3(-52, 14, 0)]], "R": [[0, Vector3(-52, -14, 0)], [1.0, Vector3(-52, -14, 0)], [1.5, Vector3(-128, -30, 0)], [1.8, Vector3(-122, -20, 0)], [2.1, Vector3(-128, -30, 0)], [2.4, Vector3(-122, -20, 0)], [2.8, Vector3(-128, -30, 0)], [3.5, Vector3(-52, -14, 0)]]},
	&"sit_exhale": {"length": 3.4, "lift": [[0, 0.0], [0.9, 0.035], [2.0, -0.025], [3.4, 0.0]], "body": [[0, Vector3(4, 0, 0)], [0.9, Vector3(-5, 0, 0)], [2.0, Vector3(8, 0, 0)]],
		"head": [[0, Vector3(6, 0, 0)], [0.9, Vector3(-9, 0, 0)], [2.0, Vector3(15, 0, 0)], [2.7, Vector3(15, 0, 0)], [3.3, Vector3(-3, 0, 5)]], "eyes": [[0, 1.0], [0.8, 0.12], [2.2, 0.12], [2.8, 1.0]],
		"L": [[0, Vector3(-60, 26, 0)], [0.9, Vector3(-60, 26, 0)], [2.0, Vector3(-44, 4, 0)]], "R": [[0, Vector3(-60, -26, 0)], [0.9, Vector3(-60, -26, 0)], [2.0, Vector3(-44, -4, 0)]]},
	&"sit_salute": {"length": 3.4, "body": [[0, Vector3(4, 0, 0)], [0.5, Vector3(-3, 0, 0)], [2.4, Vector3(-3, 0, 5)], [3.0, Vector3(2, 0, 0)]],
		"head": [[0, Vector3(6, 0, 0)], [0.5, Vector3(-6, 0, 0)], [1.0, Vector3(-6, 0, -7)], [2.4, Vector3(-4, 0, -7)], [3.0, Vector3(-2, 0, 5)]],
		"L": [[0, Vector3(-52, 14, 0)]], "R": [[0, Vector3(-52, -14, 0)], [0.5, Vector3(-166, -4, 30)], [0.7, Vector3(-150, -4, 16)], [0.95, Vector3(-160, -4, 22)], [2.3, Vector3(-160, -4, 22)], [2.6, Vector3(-96, 10, 0)], [3.2, Vector3(-52, -14, 0)]]},
	&"sit_soften": {"length": 3.2, "body": [[0, Vector3(4, 0, 0)], [1.4, Vector3(8, 0, 0)]], "head": [[0, Vector3(-2, 0, 0)], [0.9, Vector3(14, 0, 4)], [2.0, Vector3(14, 0, 4)], [2.8, Vector3(-4, 0, 7)]],
		"eyes": [[0, 1.0], [0.9, 0.55], [2.0, 0.55], [2.6, 1.0]], "L": [[0, Vector3(-52, 14, 0)], [1.0, Vector3(-60, 26, 0)]], "R": [[0, Vector3(-52, -14, 0)], [1.0, Vector3(-60, -26, 0)]]},
	&"sit_confess": {"loop": true, "body": [[0, Vector3(9, 0, 0)], [2.4, Vector3(11, 0, 0)], [4.8, Vector3(9, 0, 0)]], "head": [[0, Vector3(17, 0, 0)], [1.6, Vector3(18, -7, 0)], [3.2, Vector3(18, 5, 3)], [4.8, Vector3(17, 0, 0)]],
		"eyes": [[0, 0.65], [1.5, 0.65], [1.6, 0.1], [1.8, 0.65]], "L": [[0, Vector3(-66, 30, 0)], [1.2, Vector3(-70, 36, 0)], [2.4, Vector3(-66, 30, 0)], [3.6, Vector3(-70, 36, 0)], [4.8, Vector3(-66, 30, 0)]],
		"R": [[0, Vector3(-70, -36, 0)], [1.2, Vector3(-66, -30, 0)], [2.4, Vector3(-70, -36, 0)], [3.6, Vector3(-66, -30, 0)], [4.8, Vector3(-70, -36, 0)]]},
	&"sit_open": {"length": 2.4, "body": [[0, Vector3(9, 0, 0)], [1.2, Vector3(3, 0, 0)]], "head": [[0, Vector3(17, 0, 0)], [1.0, Vector3(-4, 0, 0)], [1.8, Vector3(-2, 36, 0)]], "eyes": [[0, 0.65], [1.0, 1.0]],
		"L": [[0, Vector3(-62, 28, 0)]], "R": [[0, Vector3(-62, -28, 0)]]},
	# Act III-3, the Bai'ah: right hand (model -X, "L") up for the pledge and down again, then talk in the rows
	&"pledge": {"base": &"idle", "loop": true, "body": [[0, Vector3.ZERO]],
		"head": [[0, Vector3(-4, 0, 0)], [0.6, Vector3(0, 0, 0)], [1.2, Vector3(-4, 0, 0)], [1.8, Vector3(0, 0, 0)], [2.4, Vector3(-4, 0, 0)], [3.0, Vector3(1, 0, 0)], [3.6, Vector3(-4, 0, 0)], [4.8, Vector3(-4, 0, 0)]],
		"L": [[0, Vector3(-156, 0, -20)], [2.4, Vector3(-159, 0, -20)], [4.8, Vector3(-156, 0, -20)]], "R": [[0, Vector3.ZERO]]},
	&"pledge_raise": {"base": &"idle", "length": 2.6, "lift": [[0, 0.0], [0.7, 0.03], [1.4, 0.0]], "body": [[0, Vector3(4, 0, 0)], [1.0, Vector3.ZERO]],
		"head": [[0, Vector3(10, 0, 0)], [0.9, Vector3(-4, 0, 0)], [1.5, Vector3(-3, -20, 0)], [2.2, Vector3(-3, -20, 4)], [2.6, Vector3(-4, 0, 0)]],
		"L": [[0, Vector3.ZERO], [1.1, Vector3(-156, 0, -20)]], "R": [[0, Vector3.ZERO]]},
	&"pledge_lower": {"base": &"idle", "length": 1.6, "lift": [[0, 0.0], [0.4, 0.03], [1.1, -0.01], [1.6, 0.0]], "body": [[0, Vector3.ZERO]], "head": [[0, Vector3(-4, 0, 0)], [0.9, Vector3(7, 0, 0)], [1.6, Vector3.ZERO]],
		"L": [[0, Vector3(-156, 0, -20)], [1.1, Vector3.ZERO]], "R": [[0, Vector3.ZERO]]},
	&"stand_cheer": {"base": &"idle", "length": 3.2, "lift": [[0, 0.0], [0.4, -0.03], [0.65, 0.09], [0.9, 0.0], [1.15, 0.06], [1.4, 0.0]], "body": [[0, Vector3(6, 0, 0)], [0.6, Vector3(-5, 0, 0)], [1.6, Vector3(2, 0, 0)]],
		"head": [[0, Vector3(6, 0, 0)], [0.6, Vector3(-10, 0, 0)], [1.6, Vector3(-3, 0, 6)], [2.4, Vector3(-3, 0, -5)], [3.2, Vector3(-3, 0, 5)]], "eyes": [[0, 1.0], [0.5, 0.2], [1.3, 0.2], [1.6, 1.0]],
		"L": [[0, Vector3(-60, 10, 0)], [0.6, Vector3(-120, 12, 0)], [0.9, Vector3(-98, 18, 0)], [1.15, Vector3(-120, 12, 0)], [1.5, Vector3(-94, 22, 0)]],
		"R": [[0, Vector3(-60, -10, 0)], [0.6, Vector3(-120, -12, 0)], [0.9, Vector3(-98, -18, 0)], [1.15, Vector3(-120, -12, 0)], [1.5, Vector3(-94, -22, 0)]]},
	&"stand_grin": {"base": &"idle", "loop": true, "lift": [[0, 0.0], [0.2, 0.025], [0.4, 0.0], [0.6, 0.025], [0.8, 0.0], [1.0, 0.02], [1.2, 0.0], [4.8, 0.0]], "body": [[0, Vector3(-4, 0, 0)], [1.4, Vector3(2, 0, 0)], [4.8, Vector3(-4, 0, 0)]],
		"head": [[0, Vector3(-10, 0, 4)], [1.3, Vector3(-2, 0, -4)], [2.0, Vector3(-3, 16, 0)], [2.8, Vector3(-3, -16, 0)], [3.6, Vector3(-3, 0, 5)], [4.8, Vector3(-10, 0, 4)]], "eyes": [[0, 0.15], [1.2, 0.15], [1.5, 1.0], [4.4, 1.0], [4.7, 0.15]],
		"L": [[0, Vector3(-40, 0, -20)], [1.6, Vector3(-78, 0, -28)], [2.4, Vector3(-58, 0, -28)], [3.2, Vector3(-78, 0, -28)], [4.8, Vector3(-40, 0, -20)]], "R": [[0, Vector3(-10, 0, 6)]]},
	&"stand_nudge": {"base": &"idle", "length": 3.0, "body": [[0, Vector3.ZERO], [0.5, Vector3(0, 0, -5)], [0.8, Vector3(0, 0, 13)], [1.2, Vector3(0, 0, 2)], [3.0, Vector3.ZERO]],
		"head": [[0, Vector3(0, -26, 0)], [0.8, Vector3(4, -34, 8)], [1.6, Vector3(-3, -36, 0)], [3.0, Vector3(-3, -30, 5)]], "L": [[0, Vector3(-8, 0, 0)]], "R": [[0, Vector3.ZERO]]},
	&"stand_nudged": {"base": &"idle", "length": 3.0, "body": [[0, Vector3.ZERO], [0.75, Vector3.ZERO], [0.95, Vector3(0, 0, 9)], [1.4, Vector3(0, 0, -2)], [1.9, Vector3.ZERO]],
		"head": [[0, Vector3(-2, 26, 0)], [0.95, Vector3(-2, 26, 10)], [1.6, Vector3(-3, 34, 0)], [3.0, Vector3(-3, 34, -5)]], "L": [[0, Vector3(-84, 44, 0)], [1.0, Vector3(-84, 44, 0)], [1.8, Vector3(-10, 0, 0)]], "R": [[0, Vector3.ZERO]]},
	&"stand_wonder": {"base": &"idle", "length": 4.0, "body": [[0, Vector3.ZERO], [0.9, Vector3(-4, 0, 0)]],
		"head": [[0, Vector3(4, 0, 0)], [0.9, Vector3(-16, -14, 0)], [1.9, Vector3(-17, 14, 0)], [2.9, Vector3(-4, 30, 5)]], "L": [[0, Vector3.ZERO], [0.8, Vector3(-112, 34, 0)]], "R": [[0, Vector3.ZERO], [0.8, Vector3(-58, -40, 0)]]},
	&"stand_pockets": {"base": &"idle", "loop": true, "lift": [[0, 0.0], [2.4, 0.012], [4.8, 0.0]], "body": [[0, Vector3(-3, 0, 2)], [2.4, Vector3(-3, 0, -2)], [4.8, Vector3(-3, 0, 2)]],
		"head": [[0, Vector3(-4, 0, 6)], [2.4, Vector3(-6, 0, 3)], [4.8, Vector3(-4, 0, 6)]], "L": [[0, Vector3(-6, 0, 32)]], "R": [[0, Vector3(-6, 0, -32)]]},
	&"stand_ponder": {"base": &"idle", "loop": true, "body": [[0, Vector3(2, 0, 0)]],
		"head": [[0, Vector3(-3, 0, 3)], [0.7, Vector3(11, 0, 3)], [1.4, Vector3(-3, 0, 3)], [2.1, Vector3(11, 0, 3)], [2.8, Vector3(-9, 0, -4)], [4.2, Vector3(-9, 0, -4)], [4.8, Vector3(-3, 0, 3)]],
		"L": [[0, Vector3(-70, 34, 0)]], "R": [[0, Vector3(-66, -40, 0)]]},
	&"stand_weary": {"base": &"idle", "length": 4.0, "lift": [[0, 0.0], [0.6, 0.04], [1.5, -0.03], [4.0, -0.01]],
		"body": [[0, Vector3.ZERO], [0.6, Vector3(-5, 0, 0)], [1.5, Vector3(9, 0, 0)], [2.2, Vector3(6, 0, 6)], [3.0, Vector3(6, 0, -6)], [3.8, Vector3(4, 0, 0)]],
		"head": [[0, Vector3.ZERO], [0.6, Vector3(-12, 0, 0)], [1.5, Vector3(18, 0, 0)], [2.9, Vector3(18, 0, 0)], [3.7, Vector3(-3, 12, 6)]], "eyes": [[0, 1.0], [0.5, 0.15], [1.4, 0.15], [1.8, 1.0]],
		"L": [[0, Vector3.ZERO], [0.6, Vector3(-20, 0, -12)], [1.5, Vector3(-8, 0, 0)]], "R": [[0, Vector3.ZERO], [0.6, Vector3(-20, 0, 12)], [1.5, Vector3(-8, 0, 0)]]},
	&"stand_chuckle": {"base": &"idle", "length": 3.4, "lift": [[0, 0.0], [0.2, 0.015], [0.4, 0.0], [0.6, 0.015], [0.8, 0.0], [1.0, 0.01], [1.2, 0.0]], "body": [[0, Vector3(4, 0, 0)], [1.6, Vector3.ZERO]],
		"head": [[0, Vector3(9, 0, 0)], [0.6, Vector3(11, 0, 4)], [1.5, Vector3(-3, 0, 5)], [2.0, Vector3(-3, 10, 4)], [2.5, Vector3(-3, -10, 4)], [3.2, Vector3(-3, 0, 4)]], "eyes": [[0, 0.2], [1.2, 0.2], [1.5, 1.0]],
		"L": [[0, Vector3(-10, 0, 0)]], "R": [[0, Vector3(-10, 0, 0)]]},
	&"stand_slip": {"base": &"idle", "length": 2.6, "holds": ["ors", "Hand-1"], "body": [[0, Vector3.ZERO], [0.8, Vector3(8, 0, 0)]],
		"head": [[0, Vector3(4, 0, 0)], [0.4, Vector3(4, 24, 0)], [0.8, Vector3(4, -20, 0)], [1.3, Vector3(6, 0, 0)], [2.0, Vector3(3, 0, 9)]], "L": [[0, Vector3(-10, 0, 0)], [1.2, Vector3(-66, 16, 0)]], "R": [[0, Vector3.ZERO]]},
	&"stand_smother": {"base": &"idle", "length": 3.6, "holds": ["ors", "Hand-1"], "lift": [[0, 0.0], [0.2, 0.015], [0.4, 0.0], [0.6, 0.015], [0.8, 0.0], [1.0, 0.015], [1.2, 0.0]], "body": [[0, Vector3(4, 0, 0)], [1.0, Vector3(8, 0, 0)], [2.2, Vector3.ZERO]],
		"head": [[0, Vector3(10, 0, 0)], [1.2, Vector3(14, 0, -5)], [2.2, Vector3(-3, 0, 4)]], "eyes": [[0, 1.0], [0.2, 0.15], [1.3, 0.15], [1.7, 1.0]],
		"L": [[0, Vector3(-62, 10, 0)], [1.6, Vector3(-62, 10, 0)], [2.4, Vector3(-14, 10, -6)]], "R": [[0, Vector3.ZERO], [0.4, Vector3(-124, -34, 0)], [1.5, Vector3(-124, -34, 0)], [2.2, Vector3.ZERO]]},
	# Act I. Background chatter: laughing, telling a story; then you with the offer letter folder, the noticeboard, earbuds, the key
	&"chat_laugh": {"base": &"idle", "length": 3.6, "loop": true, "lift": [[0, 0.0], [0.2, 0.02], [0.4, 0.0], [0.6, 0.02], [0.8, 0.0], [1.0, 0.02], [1.2, 0.0]], "body": [[0, Vector3(2, 0, 0)], [0.5, Vector3(-7, 0, 0)], [1.5, Vector3(6, 0, 0)], [2.6, Vector3(2, 0, 0)]],
		"head": [[0, Vector3.ZERO], [0.5, Vector3(-12, 0, 5)], [1.5, Vector3(8, 0, -4)], [2.6, Vector3(0, 12, 0)], [3.6, Vector3.ZERO]], "eyes": [[0, 1.0], [0.2, 0.15], [1.7, 0.15], [1.9, 1.0]],
		"L": [[0, Vector3(-10, 0, 0)]], "R": [[0, Vector3(-20, 0, 0)], [0.6, Vector3(-74, -44, 0)], [1.8, Vector3(-74, -44, 0)], [2.6, Vector3(-20, 0, 0)]]},
	&"chat_talk": {"base": &"idle", "loop": true, "body": [[0, Vector3(2, 0, 0)], [1.4, Vector3(4, 10, 0)], [3.2, Vector3(3, -10, 0)], [4.8, Vector3(2, 0, 0)]],
		"head": [[0, Vector3.ZERO], [0.8, Vector3(6, 14, 0)], [1.6, Vector3(-4, 14, 4)], [2.8, Vector3(5, -14, 0)], [3.8, Vector3(-4, -10, -4)], [4.8, Vector3.ZERO]],
		"L": [[0, Vector3(-40, 0, 0)], [1.0, Vector3(-86, -14, 0)], [2.0, Vector3(-52, 10, 0)], [3.0, Vector3(-96, -30, 0)], [4.8, Vector3(-40, 0, 0)]],
		"R": [[0, Vector3(-52, 0, 0)], [1.2, Vector3(-88, 22, 0)], [2.4, Vector3(-52, -8, 0)], [3.4, Vector3(-80, 26, 0)], [4.8, Vector3(-52, 0, 0)]]},
	&"stand_folder": {"base": &"idle", "loop": true, "holds": ["folder", "Torso"], "shake": {"L": 0.8, "R": 0.8}, "body": [[0, Vector3(3, 0, 0)]],
		"head": [[0, Vector3(8, 0, 0)], [1.0, Vector3(8, 0, 0)], [1.6, Vector3(0, 30, 0)], [2.6, Vector3(0, 30, 0)], [3.2, Vector3(2, -30, 0)], [4.0, Vector3(2, -30, 0)], [4.8, Vector3(8, 0, 0)]],
		"L": [[0, Vector3(-62, 34, 0)]], "R": [[0, Vector3(-62, -34, 0)]]},
	&"stand_papers": {"base": &"idle", "length": 3.6, "loop": true, "holds": ["folder", "Torso"], "body": [[0, Vector3(5, 0, 0)]],
		"head": [[0, Vector3(20, -8, 0)], [0.8, Vector3(22, 8, 0)], [1.2, Vector3(20, -8, 0)], [2.0, Vector3(24, 8, 0)], [2.6, Vector3(12, 0, 0)], [3.0, Vector3(20, 0, 0)], [3.6, Vector3(20, -8, 0)]],
		"L": [[0, Vector3(-62, 34, 0)]], "R": [[0, Vector3(-62, -30, 0)], [0.5, Vector3(-92, -26, 0)], [0.9, Vector3(-86, 10, 0)], [1.3, Vector3(-62, -30, 0)], [2.0, Vector3(-92, -26, 0)], [2.4, Vector3(-86, 10, 0)], [2.8, Vector3(-62, -30, 0)]]},
	&"stand_read": {"base": &"idle", "loop": true, "body": [[0, Vector3(-2, 0, 0)]],
		"head": [[0, Vector3(-10, -16, 0)], [1.4, Vector3(-10, 16, 0)], [1.8, Vector3(-4, -16, 0)], [3.2, Vector3(-4, 16, 0)], [3.8, Vector3(-6, 0, 6)], [4.8, Vector3(-10, -16, 0)]],
		"L": [[0, Vector3(-66, 44, 0)]], "R": [[0, Vector3(-128, -26, 0)]]},
	&"stand_earbuds": {"base": &"idle", "length": 4.0, "body": [[0, Vector3.ZERO], [2.4, Vector3(6, 0, 0)]], "head": [[0, Vector3.ZERO], [0.6, Vector3(4, 0, 0)], [1.8, Vector3(4, 0, 0)], [2.8, Vector3(26, 0, 0)]], "eyes": [[0, 1.0], [2.2, 1.0], [2.8, 0.55]],
		"L": [[0, Vector3(-10, 0, 0)], [0.7, Vector3(-158, 0, -22)], [1.1, Vector3(-152, 0, -22)], [1.4, Vector3(-158, 0, -22)], [2.4, Vector3(-4, 0, 0)]], "R": [[0, Vector3(-10, 0, 0)], [0.7, Vector3(-158, 0, 22)], [1.1, Vector3(-152, 0, 22)], [1.4, Vector3(-158, 0, 22)], [2.4, Vector3(-4, 0, 0)]]},
	&"stand_key": {"base": &"idle", "length": 1.6, "holds": ["key", "Hand-1"], "body": [[0, Vector3.ZERO], [1.0, Vector3(12, 0, 0)]], "head": [[0, Vector3(10, 0, 0)], [1.0, Vector3(-6, 0, 0)]],
		"L": [[0, Vector3(-60, 20, 0)], [1.0, Vector3(-92, 8, 0)]], "R": [[0, Vector3(-20, 0, 0)]]},
	&"stand_got_key": {"base": &"idle", "length": 2.6, "holds": ["key", "Hand-1"], "body": [[0, Vector3(4, 0, 0)]], "head": [[0, Vector3.ZERO], [0.5, Vector3(20, -6, 0)], [1.9, Vector3(20, 4, 0)], [2.4, Vector3(-3, 0, 0)]],
		"L": [[0, Vector3(-60, 0, 0)], [0.5, Vector3(-98, 26, 0)]], "R": [[0, Vector3(-20, 0, 0)]]},
	&"stand_wave": {"base": &"idle", "length": 1.6, "loop": true, "body": [[0, Vector3(0, 0, -3)]], "head": [[0, Vector3(-5, 0, -5)], [0.8, Vector3(-5, 0, 3)], [1.6, Vector3(-5, 0, -5)]],
		"R": [[0, Vector3(-168, 0, 8)], [0.4, Vector3(-164, 0, 36)], [0.8, Vector3(-168, 0, 8)], [1.2, Vector3(-164, 0, 36)], [1.6, Vector3(-168, 0, 8)]], "L": [[0, Vector3.ZERO]]},
	# Room 304: Haris losing to the bedsheet, making the bed, the pouch in the wardrobe, on his bed; at the laptop
	&"stand_tangle": {"base": &"idle", "length": 2.4, "loop": true, "holds": ["bedsheet", "Torso"], "lift": [[0, 0.0], [0.3, 0.06], [0.6, 0.0], [1.4, 0.0], [1.7, 0.05], [2.0, 0.0]],
		"body": [[0, Vector3(6, -20, 5)], [0.6, Vector3(12, 18, -7)], [1.2, Vector3(4, -14, 6)], [1.8, Vector3(12, 22, -5)], [2.4, Vector3(6, -20, 5)]], "head": [[0, Vector3(14, 10, 0)], [0.8, Vector3(18, -14, 0)], [1.6, Vector3(12, 14, 0)], [2.4, Vector3(14, 10, 0)]],
		"eyes": [[0, 0.5]], "L": [[0, Vector3(-70, -20, 0)], [0.6, Vector3(-130, 20, 0)], [1.2, Vector3(-60, 10, 0)], [1.8, Vector3(-110, -30, 0)], [2.4, Vector3(-70, -20, 0)]],
		"R": [[0, Vector3(-120, -10, 0)], [0.6, Vector3(-60, 24, 0)], [1.2, Vector3(-124, -20, 0)], [1.8, Vector3(-66, 10, 0)], [2.4, Vector3(-120, -10, 0)]]},
	&"stand_caught": {"base": &"idle", "length": 4.6, "holds": ["bedsheet", "Torso"], "lift": [[0, 0.0], [1.5, 0.0], [1.7, 0.025], [1.9, 0.0], [2.1, 0.025], [2.3, 0.0], [2.5, 0.025], [2.7, 0.0]],
		"body": [[0, Vector3(6, 10, 0)], [0.2, Vector3(0, 0, 0)], [1.4, Vector3(0, 0, 0)], [1.8, Vector3(-8, 0, 0)], [3.0, Vector3(4, 0, 0)]], "head": [[0, Vector3(14, -8, 0)], [0.25, Vector3(0, 0, 0)], [1.0, Vector3(0, 0, 12)], [1.8, Vector3(-12, 0, 4)], [3.0, Vector3(2, 0, -5)]],
		"eyes": [[0, 1.2], [1.4, 1.2], [1.7, 0.12], [3.2, 0.12], [3.5, 1.0]], "L": [[0, Vector3(-100, 10, 0)], [1.4, Vector3(-100, 10, 0)], [1.9, Vector3(-64, 28, 0)]], "R": [[0, Vector3(-60, 10, 0)], [1.4, Vector3(-60, 10, 0)], [2.0, Vector3(-150, 0, 30)], [2.4, Vector3(-144, 0, 22)], [2.8, Vector3(-150, 0, 30)], [3.4, Vector3(-60, -20, 0)]]},
	&"stand_zip": {"base": &"idle", "length": 4.4, "holds": ["pouch", "Hand-1"], "body": [[0, Vector3(6, 0, 0)], [2.6, Vector3(6, 0, 0)], [3.6, Vector3(26, 0, 0)]], "head": [[0, Vector3(18, 0, 0)], [0.9, Vector3(4, -34, 0)], [1.3, Vector3(4, -34, 0)], [1.7, Vector3(18, 0, 0)], [3.6, Vector3(12, 0, 0)]],
		"L": [[0, Vector3(-78, 22, 0)], [2.6, Vector3(-78, 22, 0)], [3.6, Vector3(-62, 8, 0)]], "R": [[0, Vector3(-80, -46, 0)], [1.5, Vector3(-80, -46, 0)], [2.3, Vector3(-78, -16, 0)], [3.6, Vector3(-62, -8, 0)]]},
	&"stand_shut": {"base": &"idle", "length": 1.6, "body": [[0, Vector3(14, 0, 0)], [0.4, Vector3(2, -10, 0)], [1.1, Vector3(2, 0, 0)]], "head": [[0, Vector3(10, 0, 0)], [0.3, Vector3(0, -48, 0)], [1.6, Vector3(-3, -48, 5)]],
		"L": [[0, Vector3(-80, -40, 0)], [0.8, Vector3(-92, 10, 0)], [1.5, Vector3(-6, 0, 0)]], "R": [[0, Vector3(-80, 40, 0)], [0.8, Vector3(-92, -10, 0)], [1.5, Vector3(-6, 0, 0)]]},
	&"sit_fist": {"length": 3.0, "lift": [[0, 0.0], [0.3, 0.04], [0.55, 0.0], [0.8, 0.04], [1.05, 0.0]], "body": [[0, Vector3(4, 0, 0)], [0.4, Vector3(-5, 0, 0)]], "head": [[0, Vector3(4, 0, 0)], [0.4, Vector3(-12, 0, 0)], [1.4, Vector3(-3, 0, 6)]],
		"eyes": [[0, 1.0], [0.25, 0.15], [1.3, 0.15], [1.6, 1.0]], "L": [[0, Vector3(-52, 14, 0)]], "R": [[0, Vector3(-70, 0, 0)], [0.35, Vector3(-168, 0, 10)], [0.6, Vector3(-118, 0, 0)], [0.85, Vector3(-168, 0, 10)], [1.5, Vector3(-124, -6, 0)], [2.4, Vector3(-52, -14, 0)]]},
	&"sit_screen": {"loop": true, "body": [[0, Vector3(9, 0, 0)], [2.4, Vector3(11, 0, 0)], [4.8, Vector3(9, 0, 0)]], "head": [[0, Vector3(6, 0, 0)], [1.0, Vector3(6, 0, 0)], [1.3, Vector3(12, 0, 0)], [1.6, Vector3(6, 0, 0)], [3.4, Vector3(5, 0, 5)], [4.8, Vector3(6, 0, 0)]],
		"L": [[0, Vector3(-60, 20, 0)]], "R": [[0, Vector3(-60, -20, 0)]]},
	&"sit_nudge": {"length": 2.0, "body": [[0, Vector3(6, 0, 0)], [0.4, Vector3(6, 0, -9)], [0.7, Vector3(6, 0, -2)], [1.0, Vector3(6, 0, -9)], [1.4, Vector3(6, 10, -3)]], "head": [[0, Vector3(4, 0, 0)], [0.4, Vector3(4, 40, 0)], [1.6, Vector3(0, 40, 5)]],
		"L": [[0, Vector3(-60, 20, 0)]], "R": [[0, Vector3(-60, -20, 0)], [0.4, Vector3(-64, 6, 34)], [0.7, Vector3(-60, 0, 16)], [1.0, Vector3(-64, 6, 34)], [1.6, Vector3(-60, -14, 6)]]},
	&"sit_peek": {"length": 2.4, "body": [[0, Vector3(5, 0, 0)], [0.8, Vector3(8, 8, -4)]], "head": [[0, Vector3(4, 0, 0)], [0.7, Vector3(12, 32, 0)], [1.7, Vector3(12, 32, 0)], [2.2, Vector3(-3, 32, 5)]], "eyes": [[0, 1.0], [0.8, 1.15]],
		"L": [[0, Vector3(-60, 20, 0)]], "R": [[0, Vector3(-60, -14, 0)]]},
	&"sit_stretch": {"length": 3.0, "lift": [[0, 0.0], [0.9, 0.03], [2.2, 0.0]], "body": [[0, Vector3(6, 0, 0)], [0.9, Vector3(-9, 0, 0)], [2.0, Vector3(-9, 0, 4)], [2.8, Vector3(-2, 0, 0)]], "head": [[0, Vector3(6, 0, 0)], [0.9, Vector3(-14, 0, 0)], [2.8, Vector3(-3, 0, 4)]], "eyes": [[0, 1.0], [0.6, 0.12], [2.2, 0.12], [2.5, 1.0]],
		"L": [[0, Vector3(-60, 10, 0)], [0.9, Vector3(-176, 0, -14)], [2.0, Vector3(-176, 0, -22)], [2.8, Vector3(-52, 12, 0)]], "R": [[0, Vector3(-60, -10, 0)], [0.9, Vector3(-176, 0, 14)], [2.0, Vector3(-176, 0, 6)], [2.8, Vector3(-52, -12, 0)]]},
	# the cafe. Gaits: you with your plate, Haris with two cups of teh o' limau; the tablet; dinner
	&"walk_plate": {"base": &"walk", "length": 0.5, "loop": true, "holds": ["plate", "Torso"], "L": [[0, Vector3(-66, 24, 0)]], "R": [[0, Vector3(-66, -24, 0)]]},
	&"idle_plate": {"base": &"idle", "loop": true, "holds": ["plate", "Torso"], "L": [[0, Vector3(-66, 24, 0)]], "R": [[0, Vector3(-66, -24, 0)]]},
	&"walk_cups": {"base": &"walk", "length": 0.5, "loop": true, "holds": ["cups", "Torso"], "L": [[0, Vector3(-84, 0, 0)]], "R": [[0, Vector3(-84, 0, 0)]]},
	&"idle_cups": {"base": &"idle", "loop": true, "holds": ["cups", "Torso"], "L": [[0, Vector3(-84, 0, 0)]], "R": [[0, Vector3(-84, 0, 0)]]},
	&"stand_swallow": {"base": &"idle", "length": 3.0, "body": [[0, Vector3(4, 0, 0)], [0.9, Vector3(-6, 0, 0)], [2.0, Vector3(2, 0, 0)]], "head": [[0, Vector3(16, 0, 0)], [0.5, Vector3(16, 0, 0)], [1.0, Vector3(-26, 0, 0)], [1.6, Vector3(-26, 0, 0)], [2.0, Vector3(10, 0, 0)], [2.6, Vector3.ZERO]], "eyes": [[0, 1.0], [0.9, 0.12], [1.9, 0.12], [2.2, 1.0]],
		"L": [[0, Vector3(-78, 24, 0)], [0.6, Vector3(-78, 24, 0)], [1.0, Vector3(-138, 30, 0)], [1.5, Vector3(-138, 30, 0)], [2.3, Vector3(-4, 0, 0)]], "R": [[0, Vector3(-10, 0, 0)]]},
	&"stand_temple": {"base": &"idle", "length": 3.0, "body": [[0, Vector3.ZERO], [0.4, Vector3(0, 0, -4)]], "head": [[0, Vector3.ZERO], [0.4, Vector3(-3, 0, -8)]],
		"R": [[0, Vector3(-20, 0, 0)], [0.4, Vector3(-158, 0, 20)], [0.7, Vector3(-150, 0, 26)], [1.0, Vector3(-158, 0, 20)], [1.3, Vector3(-150, 0, 26)], [2.0, Vector3(-158, 0, 20)], [2.6, Vector3(-6, 0, 0)]], "L": [[0, Vector3.ZERO]]},
	&"stand_stunned": {"base": &"idle", "length": 3.4, "holds": ["cups", "Torso"], "lift": [[0, 0.0], [0.15, 0.05], [0.35, 0.0]], "body": [[0, Vector3.ZERO], [0.2, Vector3(-6, 0, 0)], [2.2, Vector3(4, 0, 0)]], "head": [[0, Vector3.ZERO], [0.2, Vector3(-4, 0, 0)], [1.4, Vector3(-2, 0, 10)], [2.6, Vector3(16, 0, 0)]], "eyes": [[0, 1.2], [1.8, 1.2], [2.6, 0.8]],
		"L": [[0, Vector3(-84, 0, 0)]], "R": [[0, Vector3(-84, 0, 0)]]},
	&"sit_eat": {"loop": true, "holds": ["plate", "Torso"], "body": [[0, Vector3(4, 0, 0)]], "head": [[0, Vector3(14, 0, 0)], [0.9, Vector3(4, 0, 0)], [1.5, Vector3(0, 0, 0)], [2.6, Vector3(0, -34, 0)], [3.8, Vector3(0, -34, 4)], [4.8, Vector3(14, 0, 0)]],
		"L": [[0, Vector3(-66, 24, 0)]], "R": [[0, Vector3(-74, -22, 0)], [0.9, Vector3(-136, -30, 0)], [1.4, Vector3(-136, -30, 0)], [2.2, Vector3(-74, -22, 0)]]},
	&"sit_chat": {"loop": true, "body": [[0, Vector3(3, 0, 0)], [2.4, Vector3(5, 10, 0)], [4.8, Vector3(3, 0, 0)]], "head": [[0, Vector3(0, -34, 0)], [0.8, Vector3(8, -34, 0)], [1.4, Vector3(-3, -30, 4)], [2.6, Vector3(0, 20, 0)], [3.6, Vector3(6, 20, 0)], [4.8, Vector3(0, -34, 0)]],
		"L": [[0, Vector3(-52, 14, 0)], [1.0, Vector3(-92, -10, 0)], [2.0, Vector3(-52, 14, 0)]], "R": [[0, Vector3(-52, -14, 0)], [2.4, Vector3(-52, -14, 0)], [3.0, Vector3(-92, 14, 0)], [4.0, Vector3(-52, -14, 0)]]},
	&"sit_tired": {"length": 5.4, "body": [[0, Vector3(2, 0, 0)], [3.0, Vector3(8, 0, 0)]], "head": [[0, Vector3(-3, -32, 0)], [1.6, Vector3(0, -26, 5)], [3.0, Vector3(16, -6, 0)], [5.0, Vector3(14, -4, 0)]], "eyes": [[0, 1.0], [2.4, 0.9], [3.0, 0.35]],
		"L": [[0, Vector3(-52, 14, 0)], [0.8, Vector3(-84, -8, 0)], [2.4, Vector3(-56, 26, 0)]], "R": [[0, Vector3(-56, -26, 0)]]},
	&"sit_steal": {"length": 3.4, "lift": [[0, 0.0], [2.0, 0.0], [2.15, 0.02], [2.3, 0.0], [2.45, 0.02], [2.6, 0.0]], "body": [[0, Vector3(6, 0, 0)], [0.8, Vector3(8, -18, 9)], [1.7, Vector3(-4, 0, 0)]], "head": [[0, Vector3(12, -20, 0)], [0.8, Vector3(10, -40, 0)], [1.7, Vector3(-6, -20, 6)]], "eyes": [[0, 1.0], [1.7, 1.0], [1.9, 0.12], [3.0, 0.12], [3.3, 1.0]],
		"L": [[0, Vector3(-56, 14, 0)], [0.8, Vector3(-88, -50, 0)], [1.1, Vector3(-84, -50, 0)], [1.7, Vector3(-138, 30, 0)], [2.6, Vector3(-138, 30, 0)], [3.2, Vector3(-56, 14, 0)]], "R": [[0, Vector3(-52, -14, 0)]]},
	# the usrah circle, on the carpet
	&"sit_mic": {"loop": true, "holds": ["mic", "Hand-1"], "body": [[0, Vector3(3, 0, 0)], [2.4, Vector3(3, 6, 0)], [4.8, Vector3(3, 0, 0)]], "head": [[0, Vector3(4, 0, 0)], [0.5, Vector3(-2, 10, 0)], [1.0, Vector3(4, 14, 0)], [1.6, Vector3(-2, 4, 0)], [2.2, Vector3(4, -14, 0)], [3.0, Vector3(-3, -10, 4)], [3.8, Vector3(4, 0, 0)], [4.8, Vector3(4, 0, 0)]],
		"L": [[0, Vector3(-112, 34, 0)]], "R": [[0, Vector3(-52, -14, 0)], [1.0, Vector3(-52, -14, 0)], [1.6, Vector3(-86, 14, 0)], [2.6, Vector3(-52, -14, 0)]]},
	&"sit_rush": {"length": 2.6, "holds": ["mic", "Hand-1"], "shake": {"L": 4.0, "R": 3.0}, "body": [[0, Vector3(9, 0, 0)], [1.4, Vector3(9, 0, 0)], [1.9, Vector3(10, 34, 0)]], "head": [[0, Vector3(20, 0, 0)], [0.3, Vector3(14, 0, 0)], [0.6, Vector3(20, 0, 0)], [0.9, Vector3(14, 0, 0)], [1.2, Vector3(22, 0, 0)], [1.9, Vector3(20, 10, 0)]], "eyes": [[0, 0.6]],
		"L": [[0, Vector3(-112, 34, 0)], [1.3, Vector3(-112, 34, 0)], [1.8, Vector3(-94, 30, 0)]], "R": [[0, Vector3(-60, -34, 0)]]},
	&"sit_shrink": {"loop": true, "body": [[0, Vector3(10, 0, 0)]], "head": [[0, Vector3(24, 0, 0)], [2.4, Vector3(24, 0, 5)], [4.8, Vector3(24, 0, 0)]], "eyes": [[0, 0.5]], "shake": {"L": 1.5, "R": 1.5}, "L": [[0, Vector3(-62, 34, 0)]], "R": [[0, Vector3(-62, -34, 0)]]},
	&"sit_thumbs": {"length": 3.0, "body": [[0, Vector3(3, 0, 0)], [0.5, Vector3(3, 12, 0)]], "head": [[0, Vector3(0, 0, 0)], [0.5, Vector3(0, 34, 0)], [0.9, Vector3(12, 34, 0)], [1.3, Vector3(-3, 34, 5)]], "L": [[0, Vector3(-52, 14, 0)]], "R": [[0, Vector3(-60, -14, 0)], [0.5, Vector3(-108, 10, 0)], [0.8, Vector3(-94, 10, 0)], [1.1, Vector3(-108, 10, 0)], [2.8, Vector3(-104, 10, 0)]]},
	&"sit_tap": {"length": 3.0, "body": [[0, Vector3(3, 0, 0)], [0.7, Vector3(4, 14, -8)]], "head": [[0, Vector3.ZERO], [0.6, Vector3(4, 44, 0)]], "L": [[0, Vector3(-52, 14, 0)]], "R": [[0, Vector3(-52, -14, 0)], [0.7, Vector3(-98, 62, 0)], [1.0, Vector3(-86, 62, 0)], [1.3, Vector3(-98, 62, 0)], [1.6, Vector3(-86, 62, 0)], [1.9, Vector3(-94, 62, 0)]]},
	&"sit_wave": {"length": 1.6, "loop": true, "body": [[0, Vector3(0, 0, -3)]], "head": [[0, Vector3(-4, 0, -5)], [0.8, Vector3(-4, 0, 3)], [1.6, Vector3(-4, 0, -5)]], "L": [[0, Vector3(-52, 14, 0)]],
		"R": [[0, Vector3(-168, 0, 8)], [0.4, Vector3(-164, 0, 36)], [0.8, Vector3(-168, 0, 8)], [1.2, Vector3(-164, 0, 36)], [1.6, Vector3(-168, 0, 8)]]},
	&"sit_left": {"loop": true, "head": [[0, Vector3(0, -38, 0)]], "body": [[0, Vector3(2, -6, 0)]], "L": [[0, Vector3(-52, 14, 0)]], "R": [[0, Vector3(-52, -14, 0)]]},
	&"sit_right": {"loop": true, "head": [[0, Vector3(0, 38, 0)]], "body": [[0, Vector3(2, 6, 0)]], "L": [[0, Vector3(-52, 14, 0)]], "R": [[0, Vector3(-52, -14, 0)]]},
	&"sit_stuck": {"loop": true, "body": [[0, Vector3(6, 0, 0)]], "head": [[0, Vector3(16, 0, 0)], [1.0, Vector3(16, 0, 0)], [1.5, Vector3(4, 34, 0)], [2.4, Vector3(4, 34, 0)], [2.9, Vector3(4, -34, 0)], [3.8, Vector3(4, -34, 0)], [4.8, Vector3(16, 0, 0)]], "L": [[0, Vector3(-62, 34, 0)]], "R": [[0, Vector3(-62, -34, 0)]]},
	&"sit_whisper": {"length": 3.0, "body": [[0, Vector3(3, 0, 0)], [0.7, Vector3(5, -14, 9)]], "head": [[0, Vector3.ZERO], [0.7, Vector3(4, -46, 0)], [1.2, Vector3(8, -46, 0)], [1.7, Vector3(3, -46, 0)], [2.2, Vector3(8, -46, 0)]], "L": [[0, Vector3(-52, 14, 0)], [0.7, Vector3(-128, 12, 0)]], "R": [[0, Vector3(-52, -14, 0)]]},
	&"sit_pitch": {"length": 3.6, "lift": [[0, 0.0], [0.2, 0.04], [0.4, 0.0]], "body": [[0, Vector3(3, 0, 0)], [0.4, Vector3(-3, 0, 0)]], "head": [[0, Vector3(10, 0, 0)], [0.3, Vector3(-6, 0, 0)], [1.0, Vector3(-3, 24, 0)], [1.8, Vector3(-3, -24, 0)], [2.6, Vector3(-3, 0, 0)]], "eyes": [[0, 1.0], [0.3, 1.15]],
		"L": [[0, Vector3(-52, 14, 0)], [1.0, Vector3(-52, 14, 0)], [1.5, Vector3(-86, -14, 0)], [3.0, Vector3(-78, 6, 0)]], "R": [[0, Vector3(-52, -14, 0)], [0.4, Vector3(-156, 0, 6)], [0.9, Vector3(-156, 0, 6)], [1.5, Vector3(-86, 14, 0)], [3.0, Vector3(-78, -6, 0)]]},
	&"lean_wave": {"base": &"lean", "length": 2.8, "head": [[0, Vector3(18, 0, 0)], [0.6, Vector3(-2, 26, 0)], [2.8, Vector3(4, 22, 0)]], "eyes": [[0, 0.5], [0.8, 0.8]], "R": [[0, Vector3(-20, 0, 0)], [0.6, Vector3(-104, 0, 20)], [0.9, Vector3(-100, 0, 44)], [1.2, Vector3(-104, 0, 16)], [1.5, Vector3(-100, 0, 44)], [2.2, Vector3(-30, 0, 0)]]},
	# Act II-1. The brochure stack (facilitator's gait and yours), the stranger in your place, Haris's shrug, picking up your bag
	&"walk_stack": {"base": &"walk", "length": 0.5, "loop": true, "holds": ["brochures", "Torso"], "L": [[0, Vector3(-52, 26, 0)]], "R": [[0, Vector3(-52, -26, 0)]]},
	&"idle_stack": {"base": &"idle", "loop": true, "holds": ["brochures", "Torso"], "L": [[0, Vector3(-52, 26, 0)]], "R": [[0, Vector3(-52, -26, 0)]]},
	&"stand_handout": {"base": &"idle", "length": 1.0, "holds": ["brochures", "Torso"], "body": [[0, Vector3(4, 0, 0)], [0.5, Vector3(14, 0, 0)], [1.0, Vector3(6, 0, 0)]], "head": [[0, Vector3(4, 0, 0)], [0.5, Vector3(10, 0, 0)]], "L": [[0, Vector3(-52, 26, 0)]], "R": [[0, Vector3(-52, -26, 0)], [0.5, Vector3(-88, 4, 0)], [1.0, Vector3(-52, -26, 0)]]},
	&"sit_handout": {"length": 1.0, "holds": ["brochure", "Hand-1"], "body": [[0, Vector3(4, 0, 0)], [0.5, Vector3(10, 0, 0)]], "head": [[0, Vector3(6, 0, 0)]], "L": [[0, Vector3(-60, 14, 0)], [0.5, Vector3(-96, 4, 0)]], "R": [[0, Vector3(-52, -14, 0)]]},
	&"sit_shrug": {"length": 3.0, "body": [[0, Vector3(3, 0, 0)]], "lift": [[0, 0.0], [0.5, 0.03], [1.6, 0.03], [2.1, 0.0]], "head": [[0, Vector3(0, 0, 0)], [0.5, Vector3(-3, 0, 12)], [1.6, Vector3(-3, 0, 12)], [2.2, Vector3(0, 0, -6)]],
		"L": [[0, Vector3(-52, 14, 0)], [0.5, Vector3(-74, -44, 0)], [1.6, Vector3(-74, -44, 0)], [2.2, Vector3(-52, 14, 0)]], "R": [[0, Vector3(-52, -14, 0)], [0.5, Vector3(-74, 44, 0)], [1.6, Vector3(-74, 44, 0)], [2.2, Vector3(-52, -14, 0)]]},
	&"sit_jolt": {"length": 2.8, "lift": [[0, 0.0], [0.15, 0.06], [0.35, 0.0]], "body": [[0, Vector3(3, 0, 0)], [0.2, Vector3(-5, 0, 0)], [1.0, Vector3(6, 0, 0)]], "head": [[0, Vector3(6, 0, 0)], [0.2, Vector3(-6, -30, 0)], [0.8, Vector3(-6, -30, 0)], [1.2, Vector3(18, -34, 0)], [1.9, Vector3(18, -34, 0)], [2.3, Vector3(-4, -34, 0)]], "eyes": [[0, 1.2]],
		"L": [[0, Vector3(-52, 14, 0)], [0.2, Vector3(-90, 0, 0)], [1.4, Vector3(-60, 10, 0)]], "R": [[0, Vector3(-52, -14, 0)], [0.2, Vector3(-90, 0, 0)], [1.4, Vector3(-150, -6, 26)], [2.6, Vector3(-150, -6, 26)]]},
	&"stand_bend": {"base": &"idle", "length": 1.4, "body": [[0, Vector3.ZERO], [0.6, Vector3(46, 0, 0)], [0.9, Vector3(46, 0, 0)], [1.4, Vector3.ZERO]], "head": [[0, Vector3.ZERO], [0.6, Vector3(-14, 0, 0)], [1.4, Vector3.ZERO]], "L": [[0, Vector3.ZERO], [0.6, Vector3(-62, 6, 0)], [1.4, Vector3(-20, 6, 0)]], "R": [[0, Vector3.ZERO], [0.6, Vector3(-62, -6, 0)], [1.4, Vector3(-20, -6, 0)]]},
	&"stand_fidget": {"base": &"idle", "length": 4.0, "lift": [[0, 0.0]], "body": [[0, Vector3(3, 0, 5)], [0.8, Vector3(3, 0, -5)], [1.6, Vector3(3, 0, 5)], [2.4, Vector3(3, 0, -5)], [3.4, Vector3(6, 0, 0)]], "head": [[0, Vector3(4, 40, 0)], [0.9, Vector3(4, 40, 0)], [1.5, Vector3(4, -40, 0)], [2.4, Vector3(4, -40, 0)], [3.2, Vector3(20, 0, 0)]], "L": [[0, Vector3(-66, 44, 0)]], "R": [[0, Vector3(-70, -44, 0)]]},
}
## What ACTING clips hold: [scene, position in the hand, degrees]. The hand's +Z points up while the arm is held forward.
const HELD := {
	"folder": ["res://scenes/props/folder.tscn", Vector3(0, 0.2, 0.3), Vector3(-8, 0, 0)],
	"key": ["res://scenes/props/room_key.tscn", Vector3(0, -0.1, 0.09), Vector3.ZERO],
	"bedsheet": ["res://scenes/props/bedsheet.tscn", Vector3(0, 0.05, 0), Vector3.ZERO],
	"pouch": ["res://scenes/props/medical_pouch.tscn", Vector3(0.1, -0.1, 0.09), Vector3(90, 0, 0)],
	"plate": ["res://scenes/props/plate.tscn", Vector3(0, 0.22, 0.44), Vector3.ZERO],
	"cups": ["res://scenes/props/iced_drinks.tscn", Vector3(0, 0.33, 0.45), Vector3.ZERO],
	"mic": ["res://scenes/props/microphone.tscn", Vector3(0, -0.05, 0.1), Vector3(65, 0, 0)],
	"brochures": ["res://scenes/props/brochures.tscn", Vector3(0, 0.16, 0.36), Vector3.ZERO],
	"brochure": ["res://scenes/props/brochure.tscn", Vector3(0, -0.12, 0.05), Vector3(90, 0, 0)],
	"pen": ["res://scenes/props/pen.tscn", Vector3(0, -0.09, 0.03), Vector3(115, 0, 0)],
	"bottle": ["res://scenes/props/water_bottle.tscn", Vector3(0, -0.08, -0.08), Vector3(90, 0, 0)],
	"umbrella": ["res://scenes/props/umbrella_open.tscn", Vector3(0, -0.05, 0.1), Vector3(90, 0, 0)],
	"medcard": ["res://scenes/props/medical_card.tscn", Vector3(0, -0.08, 0.13), Vector3.ZERO],
	"backpack": ["res://scenes/props/haris_backpack.tscn", Vector3(0, 0.02, -0.24), Vector3.ZERO],
	"clipboard": ["res://scenes/props/clipboard.tscn", Vector3(0, -0.1, 0.08), Vector3(-25, 0, 0)],
	"map": ["res://assets/collectibles/campus_map.glb", Vector3(0, -0.1, 0.08), Vector3(180, 0, 0)],
	"blister": ["res://scenes/props/blister_pack.tscn", Vector3(0, -0.12, 0.08), Vector3(0, 0, 0)],
	"ors": ["res://assets/collectibles/ors_packets.glb", Vector3(0, -0.1, 0.06), Vector3(180, 0, 0)],
	"sachet": ["res://assets/collectibles/electrolyte_sachet.glb", Vector3(0, -0.09, 0.09), Vector3(180, 0, 0)],
}
const CLAP_BEAT := 0.4  # seconds per clap
const CLAP_HIT := 0.12  # into each beat, when the hands meet

static func attach(model: Node3D) -> AnimationPlayer:
	var heads := model.find_children("HeadPivot*", "Node3D", true, false)
	if heads.is_empty():
		return null
	var idle := _clip(IDLE_LENGTH)
	var walk := _clip(WALK_LENGTH)
	var hips := {}  # sit clip: hip pivot -> legs swung straight forward
	var arms := {}  # clap clip: shoulder pivot -> [hands apart, hands together]
	var it := [0.0, 1.2, 2.4, 3.6, 4.8]
	var wt := [0.0, 0.125, 0.25, 0.375, 0.5]  # contact, passing, contact, passing, contact
	for hp: Node3D in heads:
		var body := hp.get_parent() as Node3D
		var s := body.scale
		var r := body.rotation
		var p := body.position
		var h := hp.rotation
		var breathe := s * Vector3(1.015, 1.03, 1.015)
		var sway := Vector3(0, 0, deg_to_rad(2.0))
		_track(idle, model, body, "scale", it, [s, breathe, s, breathe, s])
		_track(idle, model, body, "rotation", it, [r, r + sway, r, r - sway, r])
		_track(idle, model, body, "position", [0.0, IDLE_LENGTH], [p, p])
		_track(idle, model, hp, "rotation", [0.0, 1.0, 2.0, 2.8, 3.8, 4.8],
			[h, h + Vector3(0.05, deg_to_rad(14), 0), h + Vector3(0.05, deg_to_rad(14), 0), h, h + Vector3(-0.03, deg_to_rad(-9), 0), h])
		var squash := s * Vector3(1.04, 0.95, 1.04)
		var roll := Vector3(0, 0, deg_to_rad(3.0))
		var up := p + Vector3(0, 0.06, 0)
		var nod := h + Vector3(0.06, 0, 0)
		_track(walk, model, body, "scale", wt, [squash, s, squash, s, squash])
		_track(walk, model, body, "rotation", wt, [r + roll, r, r - roll, r, r + roll])
		_track(walk, model, body, "position", wt, [p, up, p, up, p])
		_track(walk, model, hp, "rotation", wt, [h, nod, h, nod, h])
		for limb: Node3D in body.get_children().filter(func(n): return n is Node3D and (n.name.begins_with("HipPivot") or n.name.begins_with("ShoulderPivot"))):
			var rest := limb.rotation
			var left := limb.name.contains("PivotL")
			var amp := deg_to_rad(28.0) if limb.name.begins_with("Hip") else deg_to_rad(-22.0)  # arms swing opposite the legs
			var fwd := rest - Vector3(amp if left else -amp, 0, 0)  # rotating -X swings a limb toward +Z (forward)
			var back := rest + Vector3(amp if left else -amp, 0, 0)
			_track(walk, model, limb, "rotation", wt, [fwd, rest, back, rest, fwd])
			_track(idle, model, limb, "rotation", [0.0, IDLE_LENGTH], [rest, rest])
			if limb.name.begins_with("Hip"):
				hips[limb] = rest - Vector3(PI / 2, 0, 0)  # -X swings both legs forward
			else:  # clap: arms raised forward, swung in to meet in front of the chest and back out
				var side := 1.0 if left else -1.0  # +Y turns the left arm (on -X) inward
				arms[limb] = [rest + Vector3(-deg_to_rad(80), side * deg_to_rad(25), 0), rest + Vector3(-deg_to_rad(80), side * deg_to_rad(58), 0)]
	for ear: Node3D in model.find_children("EarPivot*", "Node3D", true, false):
		var e := ear.rotation
		var at := 3.0 if ear.name.begins_with("EarPivotL") else 1.5
		_track(idle, model, ear, "rotation", [0.0, at, at + 0.08, at + 0.2, IDLE_LENGTH],
			[e, e, e + Vector3(deg_to_rad(-25), 0, 0), e, e])
	for tail: Node3D in model.find_children("TailPivot*", "Node3D", true, false):
		var t := tail.rotation
		var keys: Array = []
		for i in 9:
			keys.append(t + Vector3(0, 0, deg_to_rad(18) * (1 if i % 2 else -1) * (0 if i in [0, 8] else 1)))
		_track(idle, model, tail, "rotation", [0.0, 0.6, 1.2, 1.8, 2.4, 3.0, 3.6, 4.2, 4.8], keys)
	var sit: Animation = idle.duplicate(true)  # idle breathing, legs forward onto a stool
	for limb: Node3D in hips:
		var i := sit.find_track(NodePath(str(model.get_path_to(limb)) + ":rotation"), Animation.TYPE_VALUE)
		for k in sit.track_get_key_count(i):
			sit.track_set_key_value(i, k, hips[limb])
	var clap: Animation = idle.duplicate(true)  # idle breathing, a clap every CLAP_BEAT
	var sit_clap: Animation = sit.duplicate(true)
	for limb: Node3D in arms:
		var at := [IDLE_LENGTH]
		var swing := [arms[limb][0]]
		for k in roundi(IDLE_LENGTH / CLAP_BEAT):
			at.append_array([k * CLAP_BEAT, k * CLAP_BEAT + CLAP_HIT])
			swing.append_array(arms[limb])
		for clip: Animation in [clap, sit_clap]:
			_rekey(clip, model, limb, "rotation", at, swing)
	var lean_clip: Animation = idle.duplicate(true)  # out of breath, leaning on something at the model's -X side
	for hp: Node3D in heads:
		var body := hp.get_parent() as Node3D
		var pant: Array = []
		var times: Array = []
		for k in 9:  # a heavy breath every 1.2 s
			times.append(k * IDLE_LENGTH / 8.0)
			pant.append(body.scale * (Vector3(1.04, 1.08, 1.04) if k % 2 else Vector3.ONE))
		_rekey(lean_clip, model, body, "scale", times, pant)
		var tilt := body.rotation + Vector3(0, 0, deg_to_rad(12))  # +Z tips the body toward -X
		_rekey(lean_clip, model, body, "rotation", [0.0, IDLE_LENGTH], [tilt, tilt])
		var hung := hp.rotation + Vector3(0.3, 0, 0)
		_rekey(lean_clip, model, hp, "rotation", [0.0, IDLE_LENGTH], [hung, hung])
		for arm: Node3D in body.get_children().filter(func(n): return n is Node3D and n.name.begins_with("ShoulderPivotL")):
			var brace := arm.rotation + Vector3(0, 0, -deg_to_rad(60))  # hand out to the -X side, propped
			_rekey(lean_clip, model, arm, "rotation", [0.0, IDLE_LENGTH], [brace, brace])
	var reach: Animation = idle.duplicate(true)  # right hand held out (taking or handing something)
	var sit_reach: Animation = sit.duplicate(true)
	var phone: Animation = idle.duplicate(true)
	var sit_type: Animation = sit.duplicate(true)
	var sit_photo: Animation = sit.duplicate(true)
	var sit_doze: Animation = sit.duplicate(true)
	var sit_phone: Animation = sit.duplicate(true)  # head down, both hands low in front
	for limb: Node3D in arms:
		var rest := limb.rotation
		var side := 1.0 if limb.name.contains("PivotL") else -1.0
		if side < 0:
			var out := rest + Vector3(-deg_to_rad(100), 0, 0)
			_rekey(reach, model, limb, "rotation", [0.0, IDLE_LENGTH], [out, out])
			_rekey(sit_reach, model, limb, "rotation", [0.0, IDLE_LENGTH], [out, out])
		var low := rest + Vector3(-deg_to_rad(55), side * deg_to_rad(30), 0)
		for clip: Animation in [phone, sit_phone]:
			_rekey(clip, model, limb, "rotation", [0.0, IDLE_LENGTH], [low, low])
		var hold := rest + Vector3(-deg_to_rad(78), side * deg_to_rad(28), 0)  # above the desk
		var tap := hold + Vector3(deg_to_rad(9), 0, 0) if side > 0 else hold  # the free hand taps away
		var times: Array = range(17).map(func(k: int) -> float: return k * IDLE_LENGTH / 16.0)
		_rekey(sit_type, model, limb, "rotation", times, times.map(func(t: float) -> Vector3:
			return tap if roundi(t * 16.0 / IDLE_LENGTH) % 2 and not (t > 2.0 and t < 3.2) else hold))
		var up := rest + Vector3(-deg_to_rad(100), side * deg_to_rad(5), 0)
		_rekey(sit_photo, model, limb, "rotation", [0.0, 0.7, 3.3, 4.0, IDLE_LENGTH], [low, up, up, low, low])
	for hp: Node3D in heads:
		var h := hp.rotation
		var read := h + Vector3(0.4, 0, 0)
		var look := h + Vector3(-0.12, 0, 0)
		_rekey(sit_type, model, hp, "rotation", [0.0, 1.9, 2.3, 3.0, 3.4, IDLE_LENGTH], [read, read, look, look, read, read])
		_rekey(sit_photo, model, hp, "rotation", [0.0, 0.7, 3.3, 4.0, IDLE_LENGTH], [read, look, look, read, read])
		var drop := h + Vector3(0.3, 0, 0.14)
		_rekey(sit_doze, model, hp, "rotation", [0.0, 1.5, 1.8, 2.1, 3.9, 4.2, IDLE_LENGTH], [h, drop, look, h, drop, look, h])
		var down := hp.rotation + Vector3(0.45, 0, 0)
		for clip: Animation in [phone, sit_phone]:
			_rekey(clip, model, hp, "rotation", [0.0, IDLE_LENGTH], [down, down])
	for eye: Node3D in model.find_children("Eye*", "Node3D", true, false):
		var s := eye.scale
		var shut := s * Vector3(1, 0.12, 1)
		_track(sit_doze, model, eye, "scale", [0.0, 0.9, 1.5, 1.65, 2.6, 3.4, 3.9, 4.05, IDLE_LENGTH], [s, shut, shut, s, s, shut, shut, s, s])
		sit_doze.track_set_interpolation_type(sit_doze.get_track_count() - 1, Animation.INTERPOLATION_LINEAR)  # cubic overshoots
		_track(sit, model, eye, "scale", [0.0, IDLE_LENGTH], [s, s])  # play sit after sit_doze: opens them again
	var kneel: Animation = idle.duplicate(true)
	var kneel_reach: Animation = idle.duplicate(true)
	var eat: Animation = idle.duplicate(true)
	for hp: Node3D in heads:
		var body := hp.get_parent() as Node3D
		for clip: Animation in [kneel, kneel_reach]:
			var tip := body.rotation + Vector3(0.3 if clip == kneel_reach else 0.08, 0, 0)
			var down := body.position + Vector3(0, -0.25, 0)
			var low := hp.rotation + Vector3(0.22, 0, 0)
			_rekey(clip, model, body, "rotation", [0.0, IDLE_LENGTH], [tip, tip])
			_rekey(clip, model, body, "position", [0.0, IDLE_LENGTH], [down, down])
			_rekey(clip, model, hp, "rotation", [0.0, 1.4, 2.8, IDLE_LENGTH], [low, low + Vector3(0.05, 0.08, 0), low + Vector3(0, -0.06, 0), low])
		if arms.is_empty():
			var tip := body.rotation + Vector3(0.2, 0, 0)
			_rekey(eat, model, body, "rotation", [0.0, IDLE_LENGTH], [tip, tip])
			var bites: Array = range(17).map(func(k: int) -> float: return k * IDLE_LENGTH / 16.0)
			_rekey(eat, model, hp, "rotation", bites, range(17).map(func(k: int) -> Vector3: return hp.rotation + Vector3(0.95 if k % 2 else 1.12, 0, 0)))
			var shakes: Array = range(61).map(func(k: int) -> float: return k * IDLE_LENGTH / 60.0)
			_rekey(idle, model, body, "position", shakes, range(61).map(func(k: int) -> Vector3: return body.position + Vector3(0.005 * [0, 1, 0, -1][k % 4], 0, 0)))
	for limb: Node3D in hips:
		var folded: Vector3 = hips[limb] + Vector3(PI, 0, 0)  # shins back along the floor
		for clip: Animation in [kneel, kneel_reach]:
			_rekey(clip, model, limb, "rotation", [0.0, IDLE_LENGTH], [folded, folded])
	for limb: Node3D in arms:
		var side := 1.0 if limb.name.contains("PivotL") else -1.0
		var lap := limb.rotation + Vector3(-deg_to_rad(38), side * deg_to_rad(25), 0)
		var out := limb.rotation + Vector3(-deg_to_rad(70), 0, 0)
		_rekey(kneel, model, limb, "rotation", [0.0, IDLE_LENGTH], [lap, lap])
		_rekey(kneel_reach, model, limb, "rotation", [0.0, IDLE_LENGTH], [out if side < 0 else lap, out if side < 0 else lap])
	var lib := AnimationLibrary.new()
	lib.add_animation(&"kneel", kneel)
	lib.add_animation(&"kneel_reach", kneel_reach)
	if arms.is_empty():
		lib.add_animation(&"eat", eat)
	lib.add_animation(&"reach", reach)
	lib.add_animation(&"phone", phone)
	lib.add_animation(&"sit_reach", sit_reach)
	lib.add_animation(&"sit_phone", sit_phone)
	lib.add_animation(&"sit_type", sit_type)
	lib.add_animation(&"sit_photo", sit_photo)
	lib.add_animation(&"sit_doze", sit_doze)
	lib.add_animation(&"lean", lean_clip)
	lib.add_animation(&"idle", idle)
	lib.add_animation(&"sit", sit)
	lib.add_animation(&"clap", clap)
	lib.add_animation(&"sit_clap", sit_clap)
	lib.add_animation(&"walk", walk)
	var player := AnimationPlayer.new()
	player.name = "CharacterAnimation"
	model.add_child(player)  # root_node defaults to "..", i.e. the model
	player.add_animation_library(&"", lib)
	player.speed_scale = randf_range(0.85, 1.15)  # so a crowd does not breathe in sync
	player.play(&"idle")
	player.seek(randf() * IDLE_LENGTH, true)
	return player

## Switch between idle and walk with a short blend; repeated calls with the same state do nothing.
static func set_walking(player: AnimationPlayer, walking: bool) -> void:
	if player:
		var gait: String = player.get_meta("gait", "")  # e.g. "_weak": this person's own walk and idle (ACTING)
		_play(player, StringName(("walk" if walking else "idle") + gait))

## Replaces the keys of an existing track (clips duplicated from idle).
static func _rekey(anim: Animation, model: Node3D, node: Node3D, prop: String, times: Array, values: Array) -> void:
	var i := anim.find_track(NodePath(str(model.get_path_to(node)) + ":" + prop), Animation.TYPE_VALUE)
	while anim.track_get_key_count(i) > 0:
		anim.track_remove_key(i, 0)
	for k in times.size():
		anim.track_insert_key(i, times[k], values[k])

static func _clip(length: float) -> Animation:
	var a := Animation.new()
	a.length = length
	a.loop_mode = Animation.LOOP_LINEAR
	return a

static func _track(anim: Animation, model: Node3D, node: Node3D, prop: String, times: Array, values: Array) -> void:
	var i := anim.add_track(Animation.TYPE_VALUE)
	anim.track_set_path(i, NodePath(str(model.get_path_to(node)) + ":" + prop))
	anim.track_set_interpolation_type(i, Animation.INTERPOLATION_CUBIC)
	for k in times.size():
		anim.track_insert_key(i, times[k], values[k])

## Sitting pose (legs forward). The caller lifts the model onto the seat; set_walking leaves it.
static func sit(player: AnimationPlayer) -> void:
	if player:
		_play(player, &"sit")

## Clapping in time (speed reset so a whole circle claps in sync). set_walking(false) stops it.
static func clap(player: AnimationPlayer, seated := false) -> void:
	if player:
		player.speed_scale = 1.0
		_play(player, &"sit_clap" if seated else &"clap")

## Out of breath, leaning on something at the model's -X side. set_walking stops it.
static func lean(player: AnimationPlayer) -> void:
	if player:
		_play(player, &"lean")

## Any clip by name (the poses above); set_walking ends it.
static func pose(player: AnimationPlayer, clip: StringName) -> void:
	if player:
		_play(player, clip)

## Plays a clip, with a phone in the right hand for PHONE_CLIPS only.
static func _play(player: AnimationPlayer, clip: StringName) -> void:
	var seated: Dictionary = ACTING.get(clip, {})
	if seated:
		if not player.has_animation(clip):
			player.get_animation_library(&"").add_animation(clip, _acting(player, seated))
		player.speed_scale = 1.0  # two people act together
	player.play(clip, 0.3 if seated else BLEND)
	var holds: Array = seated.get("holds", ["", ""])
	if holds[0] != "" and not player.has_meta(holds[0]):
		var thing := (load(HELD[holds[0]][0]) as PackedScene).instantiate() as Node3D
		thing.position = HELD[holds[0]][1]
		thing.rotation_degrees = HELD[holds[0]][2]
		player.get_parent().find_children(holds[1] + "*", "Node3D", true, false)[0].add_child(thing)
		player.set_meta(holds[0], thing)
	for prop: String in HELD:
		if player.has_meta(prop):
			(player.get_meta(prop) as Node3D).visible = prop == holds[0]
	var wants := PHONE_CLIPS.has(clip)
	if wants and not player.has_meta("phone"):
		player.set_meta("phone", _phone(player.get_parent()))
	if player.has_meta("phone"):
		(player.get_meta("phone") as Node3D).visible = wants

## One ACTING clip: its base with the listed tracks replaced.
static func _acting(player: AnimationPlayer, spec: Dictionary) -> Animation:
	var clip: Animation = player.get_animation(spec.get("base", &"sit")).duplicate(true)
	clip.length = spec.get("length", IDLE_LENGTH)
	clip.loop_mode = Animation.LOOP_LINEAR if spec.get("loop", false) else Animation.LOOP_NONE
	for i in clip.get_track_count():
		var node := String(clip.track_get_path(i))
		var key := ""
		if node.ends_with(":scale"):
			key = "eyes" if node.get_file().begins_with("Eye") else ""
		elif node.ends_with(":position"):
			key = "lift"
		elif node.ends_with(":rotation"):
			node = node.get_file()
			key = "head" if node.begins_with("HeadPivot") else "L" if node.begins_with("ShoulderPivotL") \
				else "R" if node.begins_with("ShoulderPivotR") else "" if node.begins_with("HipPivot") else "body"
		if not spec.has(key):
			continue
		var rest: Vector3 = clip.track_get_key_value(i, 0)
		while clip.track_get_key_count(i) > 0:
			clip.track_remove_key(i, 0)
		clip.track_set_interpolation_type(i, Animation.INTERPOLATION_LINEAR)
		var keys: Array = spec[key]
		if key == "eyes":
			for k: Array in keys:
				clip.track_insert_key(i, k[0], rest * Vector3(1, k[1], 1))
			continue
		if key == "lift":
			for k: Array in keys:
				clip.track_insert_key(i, k[0], rest + Vector3(0, k[1], 0))
			continue
		var amp: float = spec.get("shake", {}).get(key, 0.0)
		var steps := roundi(clip.length / 0.05)
		for s in steps + 1:  # sampled, so moves ease in and out and the tremor rides on top
			var t := minf(s * 0.05, clip.length)
			var n := 0
			while n < keys.size() - 1 and keys[n + 1][0] <= t:
				n += 1
			var at: Vector3 = keys[n][1]
			if n < keys.size() - 1:
				at = at.lerp(keys[n + 1][1], smoothstep(keys[n][0], keys[n + 1][0], t))
			at.x += amp * [0.0, 1.0, -0.4, 0.7, -1.0][s % 5]
			clip.track_insert_key(i, t, rest + at * (PI / 180.0))
	return clip

## A phone in the model's right hand: long side along the hand's +Z, screen toward the shoulder (+Y).
static func _phone(model: Node3D) -> Node3D:
	var phone := Node3D.new()
	phone.name = "Phone"
	for part: Array in [[Vector3(0.17, 0.025, 0.3), 0.0, Color(0.12, 0.12, 0.15)], [Vector3(0.14, 0.006, 0.26), 0.015, Color(0.75, 0.9, 1.0)]]:
		var box := BoxMesh.new()
		box.size = part[0]
		var mat := StandardMaterial3D.new()
		mat.albedo_color = part[2]
		if part[1] > 0.0:  # the screen is lit
			mat.emission_enabled = true
			mat.emission = part[2]
			mat.emission_energy_multiplier = 0.4
		box.material = mat
		var mi := MeshInstance3D.new()
		mi.mesh = box
		mi.position.y = part[1]
		phone.add_child(mi)
	phone.position = Vector3(-0.04, -0.13, 0.1)
	model.find_children("Hand1*", "Node3D", true, false)[0].add_child(phone)
	return phone
