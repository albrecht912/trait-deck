extends SceneTree
# Run: godot --headless --path <project> -s res://tests/test_onboarding.gd

const TEST_DB := "user://test_onboarding.db"

var failed := false

func check(name: String, ok: bool) -> void:
	print("%s: %s" % ["PASS" if ok else "FAIL", name])
	if not ok:
		failed = true

func _count(dm, table: String) -> int:
	dm.db.query("SELECT COUNT(*) AS n FROM %s;" % table)
	return int(dm.db.query_result[0]["n"])

func _initialize() -> void:
	await process_frame
	var dm = root.get_node("DatabaseManager")
	# Own database file so fake participants never land in the real study data.
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_DB))
	dm.initialize_database(TEST_DB)

	dm.db.query("PRAGMA table_info(SESSION);")
	check("SESSION has participant_id column", dm.db.query_result.any(func(c): return c["name"] == "participant_id"))

	var ob = load("res://scenes/ui/onboarding.tscn").instantiate()
	root.add_child(ob)
	await process_frame

	check("valid email accepted", ob.is_valid_email("a.b@student.iium.edu.my"))
	check("bad email rejected", not ob.is_valid_email("ab@cd") and not ob.is_valid_email("a b@c.com"))
	check("MY phone accepted", ob.is_valid_phone("012-345 6789") and ob.is_valid_phone("+60123456789"))
	check("short phone rejected", not ob.is_valid_phone("12345"))

	check("starts on page 0", ob.page == 0)
	ob.next()
	check("consent page blocks Next until ticked", ob.page == 1 and ob.get_node("%Next").disabled and ob.next() != "")
	ob.get_node("%ConsentCheck").button_pressed = true
	check("ticking consent enables Next", not ob.get_node("%Next").disabled)
	ob.next()
	check("reaches demographics", ob.page == 2)

	check("empty demographics rejected", ob.next() != "" and ob.page == 2)
	ob.get_node("%Age").text = "19"
	for n in ["%Gender", "%Kulliyyah", "%Year"]:
		ob.get_node(n).select(1)
	check("missing one demographic rejected", ob.next() != "")
	ob.get_node("%Nationality").select(1)
	ob.get_node("%Age").text = "5"
	check("out-of-range age rejected", ob.next() != "")
	ob.get_node("%Age").text = "19"
	check("complete demographics accepted", ob.next() == "" and ob.page == 3)

	check("empty contact rejected", ob.next() != "")
	ob.get_node("%Email").text = "not-an-email"
	check("bad email blocks contact page", ob.next() != "")
	ob.get_node("%Email").text = "player@example.com"
	ob.get_node("%Phone").text = "012-345 6789"
	check("valid contact accepted", ob.next() == "" and ob.page == 4)

	ob.get_node("%Back").pressed.emit()
	check("Back goes to previous page and keeps answers", ob.page == 3 and ob.get_node("%Email").text == "player@example.com")
	ob.next()

	check("nothing stored before Begin", _count(dm, "PARTICIPANT") == 0 and _count(dm, "CONTACT") == 0)
	ob.next()
	check("Begin stores one participant and one contact", _count(dm, "PARTICIPANT") == 1 and _count(dm, "CONTACT") == 1)
	dm.db.query("SELECT * FROM PARTICIPANT;")
	var p: Dictionary = dm.db.query_result[0]
	check("demographics stored", int(p.age) == 19 and p.gender == "Male" and p.nationality == "Malaysian" and p.consent_version == ob.CONSENT_VERSION)
	check("participant code format", RegEx.create_from_string("^TD-[A-Z2-9]{6}$").search(p.participant_code) != null)
	check("contact details not in PARTICIPANT row", not p.has("email") and not p.has("phone"))
	dm.db.query("SELECT * FROM CONTACT;")
	var c: Dictionary = dm.db.query_result[0]
	check("contact stored and linked", int(c.participant_id) == int(p.participant_id) and c.email == "player@example.com" and c.phone == "0123456789")
	check("DatabaseManager remembers participant", dm.participant_id == int(p.participant_id) and dm.participant_code == p.participant_code)

	ob.queue_free()
	dm.db.close_db()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_DB))
	print("ALL PASS" if not failed else "SOME FAILED")
	quit(1 if failed else 0)
