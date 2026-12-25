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

	var tags := RegEx.create_from_string("\\{\\w+\\}")
	for i in ob.PAGES.size():
		var pair: Array = [ob.PAGES[i].body, ob.MS.BODIES[i]].map(func(s): return tags.search_all(s).map(func(m): return m.get_string().replace("_ms", "")))
		pair.map(func(a): a.sort())
		check("Malay page %d has the same blanks to fill" % (i + 1), pair[0] == pair[1])
	ob.set_malay(true)
	var missing := []
	for n in ob.find_children("*", "Control", true, false):
		var texts := []
		if n is OptionButton:
			for i in n.item_count:
				texts.append(n.get_item_text(i))
		elif n is LineEdit:
			texts.append(n.placeholder_text)
		elif (n is Label and n.name != "Step") or n is Button:
			texts.append(n.text)
		missing.append_array(texts.filter(func(s): return s != "" and s != "Kulliyyah" and not s.contains("(") and not ob.MS.TEXT.has(s)))
	check("every label, button and option has Malay text %s" % [missing], missing.is_empty())
	check("Malay page shown", ob.get_node("%Body").text.begins_with("[b]Secara ringkas") and ob.get_node("%Step").text == "Langkah 1 daripada 5")
	check("the rest of the game stays English", root.tr("Back") == "Back")
	ob.set_malay(false)
	check("back to English", ob.get_node("%Body").text.begins_with("[b]In short") and ob.tr("Back") == "Back")
	check("starts on page 0", ob.page == 0)
	check("first page offers the main menu", ob.get_node("%Back").visible and ob.get_node("%Back").text == "Main Menu")
	ob.next()
	check("consent page blocks Next until ticked", ob.page == 1 and ob.get_node("%Next").disabled and ob.next() != "")
	ob.get_node("%ConsentCheck").button_pressed = true
	ob.get_node("%DataCheck").button_pressed = true
	check("two of three ticks are not enough", ob.get_node("%Next").disabled)
	ob.get_node("%AgeCheck").button_pressed = true
	check("ticking all three enables Next", not ob.get_node("%Next").disabled)
	ob.next()
	check("reaches demographics", ob.page == 2)

	check("empty demographics rejected", ob.next() != "" and ob.page == 2)
	ob.get_node("%Age").text = "19"
	for n in ["%Gender", "%Kulliyyah", "%Year"]:
		ob.get_node(n).select(1)
	check("missing one demographic rejected", ob.next() != "")
	ob.get_node("%Nationality").select(1)
	ob.get_node("%Age").text = "17"
	check("under 18 rejected", ob.next() != "")
	for n in ["%Gender", "%Kulliyyah", "%Year", "%Nationality"]:
		var o: OptionButton = ob.get_node(n)
		check("%s can be skipped" % n, o.get_item_text(o.item_count - 1) == "Prefer not to say")
	ob.get_node("%Age").text = "19"
	check("complete demographics accepted", ob.next() == "" and ob.page == 3)

	check("follow-up starts unticked, fields hidden", not ob.get_node("%FollowUp").button_pressed and not ob.get_node("%ContactForm").visible)
	check("contact can be skipped", ob.contact_error() == "")
	ob.get_node("%FollowUp").button_pressed = true
	check("ticking follow-up shows the fields", ob.get_node("%ContactForm").visible)
	check("empty contact rejected once follow-up is ticked", ob.next() != "")
	ob.get_node("%Email").text = "not-an-email"
	check("bad email blocks contact page", ob.next() != "")
	ob.get_node("%Email").text = "player@example.com"
	ob.get_node("%Phone").text = "012-345 6789"
	check("valid contact accepted", ob.next() == "" and ob.page == 4)

	ob.get_node("%Back").pressed.emit()
	check("Back goes to previous page and keeps answers", ob.page == 3 and ob.get_node("%Email").text == "player@example.com")
	ob.next()

	var shown: String = ob._code
	check("the last page shows the participant code", ob.get_node("%Body").text.contains(shown) and not ob.get_node("%Body").text.contains("{"))
	check("nothing stored before Begin", _count(dm, "PARTICIPANT") == 0 and _count(dm, "CONTACT") == 0)
	ob.next()
	check("Begin stores one participant and one contact", _count(dm, "PARTICIPANT") == 1 and _count(dm, "CONTACT") == 1)
	dm.db.query("SELECT * FROM PARTICIPANT;")
	var p: Dictionary = dm.db.query_result[0]
	check("demographics stored", int(p.age) == 19 and p.gender == "Male" and p.nationality == "Malaysian" and p.consent_version == ob.CONSENT_VERSION)
	check("the stored code is the one shown", p.participant_id == shown)
	check("participant code format", RegEx.create_from_string("^TD-[A-Z2-9]{6}$").search(p.participant_id) != null)
	check("contact details not in PARTICIPANT row", not p.has("email") and not p.has("phone"))
	dm.db.query("SELECT * FROM CONTACT;")
	var c: Dictionary = dm.db.query_result[0]
	check("contact stored and linked", c.participant_id == p.participant_id and c.email == "player@example.com" and c.phone == "0123456789")
	check("DatabaseManager remembers participant", dm.participant_id == p.participant_id)

	# Every choice hangs off the participant.
	dm.db.query_with_bindings("INSERT INTO SESSION (student_name, participant_id) VALUES (?, ?);", [shown, shown])
	var session: int = dm.db.get_last_insert_rowid()
	for card in [1011, 1121]:
		dm.db.query_with_bindings("INSERT INTO PLAYER_RESPONSE (participant_id, session_id, card_id) VALUES (?, ?, ?);", [shown, session, card])
	dm.db.query_with_bindings("SELECT * FROM PARTICIPANT_CHOICES WHERE participant_id = ?;", [shown])
	var rows: Array = dm.db.query_result
	check("choices are listed by participant, in words", rows.size() == 2 and int(rows[0].choice_number) == 1 and int(rows[1].choice_number) == 12 and rows[1].chosen_card != "")

	ob.get_node("%FollowUp").button_pressed = false
	ob._code = dm.new_participant_code()
	dm.dev_session = true
	ob.set_malay(true)
	ob._finish()
	dm.db.query("SELECT * FROM PARTICIPANT WHERE participant_id != '%s';" % shown)
	var ms: Dictionary = dm.db.query_result[0]
	check("Malay consent is recorded, answers stay in English", ms.consent_version == ob.CONSENT_VERSION + "-ms" and ms.gender == "Male")
	check("no contact row without follow-up consent", _count(dm, "PARTICIPANT") == 2 and _count(dm, "CONTACT") == 1)

	check("a real player after a dev run is not saved as DEV", not dm.dev_session)

	dm.db.query("DELETE FROM PARTICIPANT WHERE participant_id = '%s';" % shown)
	check("deleting a participant deletes their choices and contact", _count(dm, "PLAYER_RESPONSE") == 0 and _count(dm, "SESSION") == 0 and _count(dm, "CONTACT") == 0)

	# A save with the old numeric key is kept under another name.
	dm.db.query("INSERT INTO SESSION (student_name) VALUES ('old');")
	dm.db.query("PRAGMA user_version = 3;")
	dm.db.close_db()
	dm.initialize_database(TEST_DB)
	var kept: Array = Array(DirAccess.get_files_at("user://")).filter(func(f): return f.begins_with("test_onboarding_old_"))
	check("an old save is set aside, not erased", kept.size() == 1 and _count(dm, "SESSION") == 0 and _count(dm, "ITEM") > 0)
	for f in kept:
		DirAccess.remove_absolute("user://" + f)

	ob.queue_free()
	dm.db.close_db()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_DB))
	print("ALL PASS" if not failed else "SOME FAILED")
	quit(1 if failed else 0)
