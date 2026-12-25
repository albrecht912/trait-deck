extends Node

var db: SQLite = null
const DB_FILE := "traitdeck_save.db"
const RESULTS_FILE := "traitdeck_results.csv"

## Where the save, the results list and saved pictures go: beside the .exe in an exported game,
## user:// in the editor or when the game's folder is read-only (e.g. Program Files).
var data_dir := _find_data_dir()

static func _find_data_dir() -> String:
	if OS.has_feature("editor"):
		return "user://"
	var dir := OS.get_executable_path().get_base_dir()
	var probe := dir.path_join("traitdeck_write_test.tmp")
	var file := FileAccess.open(probe, FileAccess.WRITE)
	if file == null:
		return "user://"
	file.close()  # Windows can't delete an open file
	DirAccess.remove_absolute(probe)
	return dir

#initialize database at start
func _ready():
	initialize_database()

#SQLite connection and generate table
func initialize_database(path: String = data_dir.path_join(DB_FILE)):
	db = SQLite.new()
	db.path = path
	db.open_db()
	_set_aside_old_save(path)
	
	# Enforce Foreign Key Constraints in SQLite (Disabled by default)
	db.query("PRAGMA foreign_keys = ON;")
	
	create_schema_tables()
	load_seed()

func create_schema_tables():
	# 1. DOMAIN Table
	db.query("""
		CREATE TABLE IF NOT EXISTS DOMAIN (
			domain_id INTEGER PRIMARY KEY AUTOINCREMENT,
			name TEXT NOT NULL,
			base_math_val INTEGER DEFAULT 0
		);
	""")
	
	# 2. ITEM Table
	db.query("""
		CREATE TABLE IF NOT EXISTS ITEM (
			item_id INTEGER PRIMARY KEY AUTOINCREMENT,
			domain_id INTEGER NOT NULL,
			item_number INTEGER NOT NULL,
			context_text TEXT NOT NULL,
			is_reverse INTEGER DEFAULT 0,
			FOREIGN KEY (domain_id) REFERENCES DOMAIN(domain_id) ON DELETE CASCADE
		);
	""")
	
	# 3. CARD_OPTION Table
	db.query("""
		CREATE TABLE IF NOT EXISTS CARD_OPTION (
			card_id INTEGER PRIMARY KEY AUTOINCREMENT,
			item_id INTEGER NOT NULL,
			likert_value INTEGER NOT NULL,
			dialogue_text TEXT NOT NULL,
			requires_item TEXT,
			grants_item TEXT,
			FOREIGN KEY (item_id) REFERENCES ITEM(item_id) ON DELETE CASCADE
		);
	""")
	
	# 4. PARTICIPANT: consent record + demographics, one row per person. participant_id is the TD-XXXXXX code they see.
	db.query("""
		CREATE TABLE IF NOT EXISTS PARTICIPANT (
			participant_id TEXT NOT NULL PRIMARY KEY,
			consent_version TEXT NOT NULL,
			consent_time TEXT DEFAULT (datetime('now', 'localtime')),
			age INTEGER,
			gender TEXT,
			kulliyyah TEXT,
			year_of_study TEXT,
			nationality TEXT
		);
	""")

	# 5. SESSION: one playthrough. participant_id is NULL for DEV and Guest runs.
	db.query("""
		CREATE TABLE IF NOT EXISTS SESSION (
			session_id INTEGER PRIMARY KEY AUTOINCREMENT,
			participant_id TEXT,
			student_name TEXT NOT NULL,
			current_scene INTEGER DEFAULT 1,
			start_time TEXT DEFAULT (datetime('now', 'localtime')),
			FOREIGN KEY (participant_id) REFERENCES PARTICIPANT(participant_id) ON DELETE CASCADE
		);
	""")

	# PLAYER_RESPONSE: every card a participant chose. The session is in the key because they can play again.
	db.query("""
		CREATE TABLE IF NOT EXISTS PLAYER_RESPONSE (
			participant_id TEXT,
			session_id INTEGER NOT NULL,
			card_id INTEGER NOT NULL,
			timestamp TEXT DEFAULT (datetime('now', 'localtime')),
			PRIMARY KEY (participant_id, session_id, card_id),
			FOREIGN KEY (participant_id) REFERENCES PARTICIPANT(participant_id) ON DELETE CASCADE,
			FOREIGN KEY (session_id) REFERENCES SESSION(session_id) ON DELETE CASCADE,
			FOREIGN KEY (card_id) REFERENCES CARD_OPTION(card_id) ON DELETE CASCADE
		);
	""")

	# PARTICIPANT_CHOICES: the same choices in words, for reading in a database viewer.
	db.query("""
		CREATE VIEW IF NOT EXISTS PARTICIPANT_CHOICES AS
		SELECT r.participant_id, r.session_id, r.timestamp, i.item_id - 100 AS choice_number,
			i.context_text AS situation, c.dialogue_text AS chosen_card
		FROM PLAYER_RESPONSE r
		JOIN CARD_OPTION c ON c.card_id = r.card_id
		JOIN ITEM i ON i.item_id = c.item_id
		WHERE r.participant_id IS NOT NULL
		ORDER BY r.participant_id, r.session_id, i.item_id;
	""")

	# 6. TELEMETRY_LOG
	db.query("""
		CREATE TABLE IF NOT EXISTS TELEMETRY_LOG (
			log_id INTEGER PRIMARY KEY AUTOINCREMENT,
			session_id INTEGER NOT NULL,
			domain_id INTEGER NOT NULL,
			event_type TEXT NOT NULL,
			value REAL NOT NULL,
			weight REAL NOT NULL DEFAULT 1,
			metadata_json TEXT,
			timestamp TEXT DEFAULT (datetime('now', 'localtime')),
			FOREIGN KEY (session_id) REFERENCES SESSION(session_id) ON DELETE CASCADE,
			FOREIGN KEY (domain_id) REFERENCES DOMAIN(domain_id) ON DELETE CASCADE
		);
	""")

	# 7. CARD_EFFECT
	db.query("""
		CREATE TABLE IF NOT EXISTS CARD_EFFECT (
			card_id INTEGER NOT NULL,
			domain_id INTEGER NOT NULL,
			value REAL NOT NULL,
			PRIMARY KEY (card_id, domain_id),
			FOREIGN KEY (card_id) REFERENCES CARD_OPTION(card_id),
			FOREIGN KEY (domain_id) REFERENCES DOMAIN(domain_id)
		);
	""")

	# 9. CONTACT: kept apart from PARTICIPANT so scores can be exported without personal data.
	db.query("""
		CREATE TABLE IF NOT EXISTS CONTACT (
			participant_id TEXT NOT NULL PRIMARY KEY,
			email TEXT,
			phone TEXT,
			FOREIGN KEY (participant_id) REFERENCES PARTICIPANT(participant_id) ON DELETE CASCADE
		);
	""")

## ==========================================
## PARTICIPANT
## ==========================================

# The TD-XXXXXX code, set by the onboarding flow; "" when main_scene is run directly from the editor.
var participant_id := ""
## True when the title screen's dev skip was used; sessions are then named "DEV" for filtering out.
var dev_session := false
## Story step the dev chapter picker starts from (scenes/ui/dev_chapters.gd).
var dev_start_step := 0

const CODE_CHARS := "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"  # no 0/O/1/I, easy to read out

## A random code nobody has yet.
func new_participant_code() -> String:
	var code := ""
	while true:
		code = "TD-"
		for i in 6:
			code += CODE_CHARS[randi() % CODE_CHARS.length()]
		db.query_with_bindings("SELECT 1 FROM PARTICIPANT WHERE participant_id = ?;", [code])
		if db.query_result.is_empty():
			break
	return code

## Writes consent, demographics and contact in one transaction. Returns the participant_id.
## No CONTACT row is written when both email and phone are empty (follow-up declined).
func create_participant(consent_version: String, demo: Dictionary, email: String, phone: String,
		code: String = new_participant_code()) -> String:
	db.query("BEGIN;")
	db.query_with_bindings(
		"INSERT INTO PARTICIPANT (participant_id, consent_version, age, gender, kulliyyah, year_of_study, nationality) VALUES (?, ?, ?, ?, ?, ?, ?);",
		[code, consent_version, demo.get("age"), demo.get("gender"), demo.get("kulliyyah"),
		 demo.get("year_of_study"), demo.get("nationality")])
	if email != "" or phone != "":
		db.query_with_bindings("INSERT INTO CONTACT (participant_id, email, phone) VALUES (?, ?, ?);",
			[code, email if email != "" else null, phone if phone != "" else null])
	db.query("COMMIT;")
	participant_id = code
	dev_session = false  # a real player after a dev run
	return code

## ==========================================
## OLD SAVES + SEED
## ==========================================

const SCHEMA_VERSION := 4

## A save from before participant_id was the key is renamed and kept; a new one takes its place.
func _set_aside_old_save(path: String) -> void:
	db.query("PRAGMA user_version;")
	var version := int(db.query_result[0]["user_version"])
	db.query("SELECT 1 FROM sqlite_master WHERE name = 'SESSION';")
	if version < SCHEMA_VERSION and not db.query_result.is_empty():
		db.close_db()
		var kept := "%s_old_%d.db" % [path.get_basename(), int(Time.get_unix_time_from_system())]
		if DirAccess.rename_absolute(path, kept) != OK:
			push_error("[TraitDeck] Could not set the old save aside: %s" % path)
		db = SQLite.new()
		db.path = path
		db.open_db()
	db.query("PRAGMA user_version = %d;" % SCHEMA_VERSION)

# Primary-key columns per seeded table, in load order.
const SEED_PKS: Dictionary = {
	"DOMAIN": ["domain_id"],
	"ITEM": ["item_id"],
	"CARD_OPTION": ["card_id"],
	"CARD_EFFECT": ["card_id", "domain_id"],
}

# Upsert (not INSERT OR REPLACE) so the FK cascade never wipes PLAYER_RESPONSE.
func load_seed():
	var seed_path: String = "res://data/seed.json"
	if not FileAccess.file_exists(seed_path):
		push_warning("[TraitDeck] Seed file missing: %s" % seed_path)
		return
	var data = JSON.parse_string(FileAccess.get_file_as_string(seed_path))
	if typeof(data) != TYPE_DICTIONARY:
		push_warning("[TraitDeck] Seed file is not a JSON object.")
		return

	db.query("BEGIN;")
	if data.get("CARD_EFFECT", []) != []:
		db.query("DELETE FROM CARD_EFFECT;")  # nothing points at it, and an upsert alone would keep effects the seed dropped
	for table in SEED_PKS:
		var pks: Array = SEED_PKS[table]
		for row in data.get(table, []):
			var cols: Array = row.keys()
			var marks: Array = []
			var updates: Array = []
			var args: Array = []
			for c in cols:
				marks.append("?")
				args.append(row[c])
				if not pks.has(c):
					updates.append("%s = excluded.%s" % [c, c])
			var sql: String = "INSERT INTO %s (%s) VALUES (%s) ON CONFLICT(%s) " % [
				table, ", ".join(cols), ", ".join(marks), ", ".join(pks)]
			sql += ("DO UPDATE SET " + ", ".join(updates)) if not updates.is_empty() else "DO NOTHING"
			db.query_with_bindings(sql + ";", args)
	db.query("COMMIT;")

## ==========================================
## RESULTS LIST
## ==========================================

## Adds one finished playthrough to the results spreadsheet. No contact details.
func save_result(player: String, scores: Dictionary, title: String, dir: String = data_dir) -> void:
	var path := dir.path_join(RESULTS_FILE)
	var is_new := not FileAccess.file_exists(path)
	var file := FileAccess.open(path, FileAccess.WRITE if is_new else FileAccess.READ_WRITE)
	if file == null:  # e.g. open in Excel; the scores can still be worked out from TELEMETRY_LOG
		push_warning("[TraitDeck] Could not write %s" % path)
		return
	var domains: Array = scores.keys()
	if is_new:
		file.store_csv_line(PackedStringArray(["Participant", "Session", "Finished"] + domains + ["Title"]))
	file.seek_end()
	file.store_csv_line(PackedStringArray([player, str(active_session_id), Time.get_datetime_string_from_system(false, true)]
		+ domains.map(func(d): return "%.2f" % scores[d]) + [title]))

## ==========================================
## TELEMETRY
## ==========================================

var active_session_id: int = -1

## Trait letters used in story data (offers, POI choices) -> DOMAIN names.
const TRAIT_NAMES := {"E": "Extraversion", "A": "Agreeableness", "C": "Conscientiousness",
	"N": "Negative Emotionality", "O": "Open-Mindedness"}

## Logs {"A": 5, "C": 5}-style effects, one event per trait, weight 1 (like a card's CARD_EFFECT rows).
func log_effects(effects: Dictionary, event_type: String, meta: Dictionary = {}) -> void:
	for t in effects:
		log_event(TRAIT_NAMES[t], event_type, float(effects[t]), 1.0, meta)

func log_event(domain: String, event_type: String, value: float, weight: float = 1.0, meta: Dictionary = {}) -> void:
	if active_session_id == -1:
		push_warning("[TraitDeck] log_event: no active session.")
		return
	db.query_with_bindings("SELECT domain_id FROM DOMAIN WHERE name = ?;", [domain])
	if db.query_result.is_empty():
		push_warning("[TraitDeck] log_event: unknown domain '%s'." % domain)
		return
	var domain_id: int = int(db.query_result[0]["domain_id"])
	db.query_with_bindings(
		"INSERT INTO TELEMETRY_LOG (session_id, domain_id, event_type, value, weight, metadata_json) VALUES (?, ?, ?, ?, ?, ?);",
		[active_session_id, domain_id, event_type, value, weight, JSON.stringify(meta)])

# Weighted mean of the session's events; weight-0 events are records only.
func get_domain_score(domain: String, session_id: int = active_session_id) -> float:
	db.query_with_bindings(
		"""SELECT SUM(t.value * t.weight) / SUM(t.weight) AS score
		FROM TELEMETRY_LOG t JOIN DOMAIN d ON t.domain_id = d.domain_id
		WHERE t.session_id = ? AND d.name = ?;""",
		[session_id, domain])
	if not db.query_result.is_empty() and db.query_result[0].get("score") != null:
		return float(db.query_result[0]["score"])
	return 3.0
