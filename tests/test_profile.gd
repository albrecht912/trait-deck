extends SceneTree
# Run: godot --headless --path <project> -s res://tests/test_profile.gd

var failed := false

func check(name: String, ok: bool) -> void:
	print("%s: %s" % ["PASS" if ok else "FAIL", name])
	if not ok:
		failed = true

func _initialize() -> void:
	await process_frame
	var tp = load("res://trait_profile.gd")
	var neutral := {"Extraversion": 3.0, "Agreeableness": 3.0, "Conscientiousness": 3.0, "Negative Emotionality": 3.0, "Open-Mindedness": 3.0}
	check("all mid -> no dominant", tp.dominant(neutral) == "")
	check("all mid -> balanced title", tp.archetype(neutral) == tp.BALANCED_TITLE)

	var s := neutral.duplicate()
	s["Agreeableness"] = 4.5
	s["Extraversion"] = 1.8  # deviation 1.2 < 1.5
	check("largest deviation wins", tp.dominant(s) == "Agreeableness:high")
	check("archetype from dominant", tp.archetype(s) == "The Gentle Soul")
	s["Extraversion"] = 1.2
	check("low trait can dominate", tp.dominant(s) == "Extraversion:low")

	var text: String = tp.summary(s, [1121, 1143, 1012])
	check("summary opens with the trait behind the title", text.begins_with(tp.TRAIT_SENTENCES["Extraversion"]["low"]) and text.count(tp.TRAIT_SENTENCES["Extraversion"]["low"]) == 1)
	check("balanced summary has its own opening, no empty paragraph", tp.summary(neutral, []).begins_with(tp.BALANCED_SENTENCE) and tp.summary(neutral, []).count("\n\n") == 1)
	check("summary has kitten moment", text.contains("starving kitten"))
	check("summary has freshman moment", text.contains("lost freshman to someone else"))
	check("card without a moment adds none", not text.contains("queue"))
	check("haris line by dominant", tp.haris_line(103, s).contains("listen tonight"))
	check("no haris line -> empty", tp.haris_line(101, s) == "")

	quit(1 if failed else 0)
