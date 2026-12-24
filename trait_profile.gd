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
	"Agreeableness:high": "The Gentle Soul",
	"Agreeableness:low": "The Straight Talker",
	"Conscientiousness:high": "The One With a Plan",
	"Conscientiousness:low": "The Improviser",
	"Negative Emotionality:high": "The Brave Worrier",
	"Negative Emotionality:low": "The Calm in the Storm",
	"Open-Mindedness:high": "The Curious Wanderer",
	"Open-Mindedness:low": "The Loyal Regular",
}
const BALANCED_TITLE := "The All-Rounder"
## Opens the summary when no trait stands out.
const BALANCED_SENTENCE := "No single trait ran your week. You read each situation and adjusted, which is a skill of its own."

const TRAIT_SENTENCES := {
	"Extraversion": {
		"high": "You kept walking up to strangers. Some of them know your name now.",
		"mid": "You spoke up when it counted, and saved your voice when it didn't.",
		"low": "You kept your circle small. The people in it got all of you.",
	},
	"Agreeableness": {
		"high": "You kept making room for other people, even when nobody asked you to.",
		"mid": "You were kind, but you knew where to stop. That's harder than it sounds.",
		"low": "You said what you meant. Nobody had to guess, whether they wanted to know or not.",
	},
	"Conscientiousness": {
		"high": "You double-checked everything. I made jokes about it. I take them back.",
		"mid": "You kept track of what mattered. The rest was, let's say, flexible.",
		"low": "You never had a plan, and you never pretended to. Somehow the week still happened.",
	},
	"Negative Emotionality": {
		"high": "You were scared for a lot of it. You kept showing up anyway.",
		"mid": "Some of it got to you. You took a breath and carried on.",
		"low": "When everyone else panicked, you didn't. Somebody needed that.",
	},
	"Open-Mindedness": {
		"high": "You stayed curious, even about the things nobody told you to look at.",
		"mid": "You wandered off when something caught your eye, and you always found your way back.",
		"low": "You found what worked and stuck with it. The path was there for a reason.",
	},
}

## Specific story moments, keyed by the CARD_OPTION card_id the player chose (data/seed.json).
const MOMENTS := {
	1101: "You talked a queue cutter to the back of the line, and you never raised your voice.",
	1102: "You sent a queue cutter to the back of the line. Nobody has cut in front of you since.",
	1103: "You let the queue cutter win, because Haris mattered more than the line.",
	1104: "A queue cutter pushed in, and you had the perfect reply. About an hour later.",
	1111: "You saved a phone number on Monday. On Thursday, it was the only one that mattered.",
	1121: "You stopped for a starving kitten. It never did ask about your schedule.",
	1122: "You let the schedule wait for a starving kitten. The schedule survived. So did the kitten.",
	1123: "You walked past the kitten to be on time. You were on time.",
	1124: "You carried cat food around for days, for no good reason. Then a starving kitten gave you one.",
	1135: "You noticed Haris's hands were shaking, and you had something for it.",
	1141: "You walked a lost freshman to the stairs yourself.",
	1142: "You gave a lost freshman directions, and they were even correct.",
	1143: "You left a lost freshman to someone else. You were a bit lost too.",
	1144: "You gave your map to a lost freshman. You didn't need it anymore.",
	1175: "You slipped Haris an ORS packet at the Bai'ah. It was a joke. Mostly.",
}

## Haris's flavour lines per ITEM id, chosen by the player's dominant trait.
const HARIS_LINES := {
	103: {
		"Extraversion:high": "Haris grins: \"You talk to everyone, bro. I'm just going to follow you around.\"",
		"Extraversion:low": "Haris nudges you: \"It's okay to just listen tonight. I'll do the talking.\"",
		"Negative Emotionality:high": "Haris lowers his voice: \"Nervous? Me too, honestly.\"",
	},
	110: {
		"Agreeableness:high": "Haris mutters: \"Don't start a fight for me, okay?\"",
		"Extraversion:high": "Haris whispers: \"You're good at talking, bro. Say something.\"",
		"Conscientiousness:high": "Haris whispers: \"We queued properly, bro. We did everything right.\"",
	},
	112: {
		"Agreeableness:high": "Haris smiles: \"You're going to stop, aren't you?\"",
		"Conscientiousness:high": "Haris checks the time: \"Five minutes, then we run.\"",
	},
	117: {
		"Extraversion:high": "Haris laughs: \"You were the loudest one here, bro.\"",
		"Negative Emotionality:low": "Haris taps his pocket: \"Took my meds. Thanks for staying calm on Thursday.\"",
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

## Three short paragraphs: why they got their title, what they did, then their other traits.
## choices: card_ids the player chose this session.
static func summary(scores: Dictionary, choices: Array) -> String:
	var lead := dominant(scores).get_slice(":", 0)
	var moments: Array[String] = []
	for card_id in MOMENTS:
		if choices.has(card_id):
			moments.append(MOMENTS[card_id])
	var others: Array[String] = []
	for d in DOMAINS:
		if d != lead:
			others.append(TRAIT_SENTENCES[d][band(scores.get(d, 3.0))])
	var parts: Array[String] = [BALANCED_SENTENCE if lead == "" else TRAIT_SENTENCES[lead][band(scores[lead])]]
	if not moments.is_empty():
		parts.append(" ".join(moments))
	parts.append(" ".join(others))
	return "\n\n".join(parts)

static func haris_line(item_id: int, scores: Dictionary) -> String:
	return HARIS_LINES.get(item_id, {}).get(dominant(scores), "")
