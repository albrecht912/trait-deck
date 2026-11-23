extends SceneTree
# Run: godot --headless --path <project> -s res://tests/test_chapter.gd

var failed := false

func check(name: String, ok: bool) -> void:
	print("%s: %s" % ["PASS" if ok else "FAIL", name])
	if not ok:
		failed = true

func _initialize() -> void:
	await process_frame  # autoload names resolve only after the first frame
	var sm = load("res://scenes/session_manager.gd").new()
	var items: Array = sm.session_timeline.map(func(e): return e[0])
	check("every chapter title maps to a timeline item", sm.CHAPTER_TITLES.keys().all(func(id): return items.has(id)))
	check("first step opens a chapter", sm.CHAPTER_TITLES.has(items[0]))
	sm.free()

	var ct = load("res://scenes/ui/chapter_transition.tscn").instantiate()
	root.add_child(ct)
	check("hidden until used", not ct.visible)
	await ct.cover("Act I\nArrival in Solitude")
	check("cover ends fully black with the title shown", ct.visible and ct.get_node("Black").color.a == 1.0
		and ct.get_node("Black/Title").modulate.a == 1.0 and ct.get_node("Black/Title").text.begins_with("Act I"))
	await ct.reveal()
	check("reveal fades out and hides", not ct.visible and ct.get_node("Black").color.a == 0.0)

	quit(1 if failed else 0)
