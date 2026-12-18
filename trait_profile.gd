class_name TraitProfile

## Turns a {domain_name: 1–5 score} dictionary into narrative output:
## dominant trait, Haris's flavour lines, archetype title and character summary.
## All text below is a DRAFT for the author to rewrite.

const DOMAINS := ["Extraversion", "Agreeableness", "Conscientiousness", "Negative Emotionality", "Open-Mindedness"]
const HIGH := 3.67  # BFI-2 style bands on the 1–5 scale
const LOW := 2.33

const ARCHETYPES := {
	"Extraversion:high": "The Spark of the Mahallah",
	"Extraversion:low": "The Quiet Observer",
	"Agreeableness:high": "The Gentle Brother",
	"Agreeableness:low": "The Straight Shooter",
	"Conscientiousness:high": "The Dependable Anchor",
	"Conscientiousness:low": "The Free Spirit",
	"Negative Emotionality:high": "The Feeling Heart",
	"Negative Emotionality:low": "The Steady Hand",
	"Open-Mindedness:high": "The Curious Wanderer",
	"Open-Mindedness:low": "The Grounded Traditionalist",
}
const BALANCED_TITLE := "The Steady Newcomer"

const TRAIT_SENTENCES := {
	"Extraversion": {
		"high": "You stepped toward the crowd instead of away from it, and the hall at SHAS Mosque started to feel like yours.",
		"mid": "You found your voice when it mattered, and kept your quiet when you needed it.",
		"low": "You moved through the crowds carefully, saving your energy for the people who mattered most.",
	},
	"Agreeableness": {
		"high": "Kindness came first: for a lost freshman, a starving kitten and a roommate who wouldn't admit he was hurting.",
		"mid": "You balanced fairness with warmth, standing your ground without forgetting others.",
		"low": "You said what needed saying, even when a softer word would have been easier.",
	},
	"Conscientiousness": {
		"high": "You came prepared: room in order, notes taken, the right thing in your bag when it counted.",
		"mid": "You kept on top of what mattered most, even if not every corner was tidy.",
		"low": "You lived the week in the moment, trusting yourself to figure things out as they came.",
	},
	"Negative Emotionality": {
		"high": "The week weighed on you, and you felt every moment of it — yet you kept showing up.",
		"mid": "Your nerves rose and settled; you bent without breaking.",
		"low": "When the storm hit, you kept a level head while everything around you shook.",
	},
	"Open-Mindedness": {
		"high": "You wandered off the marked path, noticing noticeboards, balconies and details others walked past.",
		"mid": "You explored when something caught your eye, and stayed on course when time was short.",
		"low": "You kept to the path you knew, focused on getting where you needed to be.",
	},
}

## Specific story moments, keyed by the CARD_OPTION card_id the player chose (data/seed.json).
const MOMENTS := {
	1101: "You talked the queue cutter back into line without raising your voice.",
	1102: "You held the line against the queue cutter.",
	1103: "You put Haris first and let the queue cutter go.",
	1104: "You stayed quiet as the queue cutter pushed in.",
	1111: "You saved the hotline that mattered on Thursday.",
	1121: "You stopped to feed a starving kitten between sessions.",
	1122: "You let the schedule wait to rescue a starving kitten.",
	1123: "You hurried past the kitten to stay on time.",
	1124: "The cat food you picked up days earlier fed a starving kitten.",
	1135: "The electrolyte sachet you kept steadied Haris's shaking hands.",
	1141: "You walked a lost freshman to the IRK briefing room.",
	1142: "You pointed a lost freshman the right way.",
	1143: "You left the lost freshman to someone else.",
	1144: "The map you picked up at CELPAD got a lost freshman there in time.",
	1175: "You slipped Haris an ORS packet during the Bai'ah, just in case.",
}

## Haris's flavour lines per ITEM id, chosen by the player's dominant trait.
const HARIS_LINES := {
	103: {
		"Extraversion:high": "Haris grins: \"You're getting used to the noise around here, bro.\"",
		"Extraversion:low": "Haris nudges you: \"It's okay to just listen tonight. I'll do the talking.\"",
		"Negative Emotionality:high": "Haris whispers: \"Nervous about tomorrow? Me too, honestly.\"",
	},
	110: {
		"Agreeableness:high": "Haris mutters, pale: \"Don't start a fight for me, okay?\"",
		"Extraversion:high": "Haris dabs his forehead: \"You've got this, bro. I'm just melting over here.\"",
		"Conscientiousness:high": "Haris checks the queue number you noted earlier: \"At least someone's organised.\"",
	},
	112: {
		"Agreeableness:high": "Haris smiles weakly: \"Of course you'd stop. Go on, I'll rest here.\"",
		"Conscientiousness:high": "Haris glances at his watch: \"Five minutes, then we run for the next slot.\"",
	},
	117: {
		"Extraversion:high": "Haris laughs: \"Look at you, front row. Who are you and what did you do with my roommate?\"",
		"Negative Emotionality:low": "Haris taps his pocket: \"Took my meds. Thanks for keeping your head on Thursday.\"",
		"Negative Emotionality:high": "Haris squeezes your shoulder: \"We made it. Both of us.\"",
	},
}

static func band(score: float) -> String:
	return "high" if score >= HIGH else ("low" if score <= LOW else "mid")

## The domain furthest from the neutral 3.0, as "Domain:high|low"; "" if every score is mid-band.
static func dominant(scores: Dictionary) -> String:
	var best := ""
	var best_dev := 0.0
	for d in DOMAINS:
		var dev: float = absf(scores.get(d, 3.0) - 3.0)
		if band(scores.get(d, 3.0)) != "mid" and dev > best_dev:
			best_dev = dev
			best = "%s:%s" % [d, band(scores[d])]
	return best

static func archetype(scores: Dictionary) -> String:
	return ARCHETYPES.get(dominant(scores), BALANCED_TITLE)

## choices: card_ids the player chose this session.
static func summary(scores: Dictionary, choices: Array) -> String:
	var parts: Array[String] = []
	for card_id in MOMENTS:
		if choices.has(card_id):
			parts.append(MOMENTS[card_id])
	for d in DOMAINS:
		parts.append(TRAIT_SENTENCES[d][band(scores.get(d, 3.0))])
	return " ".join(parts)

static func haris_line(item_id: int, scores: Dictionary) -> String:
	return HARIS_LINES.get(item_id, {}).get(dominant(scores), "")
