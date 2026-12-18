extends Node

const ITEMS := {
	"highlighter_pen": "Highlighting Pen",
	"wet_wipes": "Wet Wipes",
	"adapter_plug": "3-Pin Adapter",
	"cat_treats": "Cat Food",
	"campus_map": "Campus Map Leaflet",
	"electrolyte_sachet": "Electrolyte Sachet",
	"plastic_dish": "Clean Plastic Dish",
	"umbrella": "Foldable Umbrella",
	"flashlight_whistle": "Flashlight & Whistle",
	"ors_packets": "ORS Packets",
	"osem_hotline_note": "OSEM Hotline Note",
}

## One-line flavour text shown in the Pick Up / Leave It popup (DRAFT — author to rewrite).
const DESCRIPTIONS := {
	"highlighter_pen": "Might be useful for marking briefing schedules. A bright yellow highlighter, capped and waiting, left on an empty registration side-desk.",
	"wet_wipes": "Travel pack of wet wipes from the pantry cabinet. Always useful in this heat.",
	"adapter_plug": "Extra universal 3-pin adapter, tucked inside an unused desk drawer. Might come in handy.",
	"cat_treats": "Smells like tuna treats. Never know when a campus cat might cross my path.",
	"campus_map": "A campus directory and Kulliyyah map leaflet on an empty CELPAD table. Could save me from getting lost next week.",
	"electrolyte_sachet": "An electrolyte sachet, tucked near the refreshment table by the water dispenser.",
	"plastic_dish": "A clean plastic dish (a Tupperware lid, really), left by the walkway bench.",
	"umbrella": "A compact foldable umbrella, leaning against a covered walkway pillar.",
	"flashlight_whistle": "An emergency flashlight and whistle, hanging inside an open maintenance box along the back corridor.",
	"ors_packets": "Glucose and oral rehydration salt packets, resting by the clinic dispenser counter.",
	"osem_hotline_note": "The OSEM emergency hotline from the safety briefing, saved in your notes.",
}

signal item_added(id: String)
## Any change to the held `items` (add, consume, clear).
signal items_changed

var items: Array[String] = []
var found: Array[String] = []
# Lives on the autoload so the chime survives the collectible freeing itself.
var _pickup_sfx := AudioStreamPlayer.new()

func _ready() -> void:
	_pickup_sfx.stream = load("res://sounds/sfx/pickup.wav")
	_pickup_sfx.volume_db = -6.0
	add_child(_pickup_sfx)

func add(id: String) -> void:
	assert(ITEMS.has(id), "Unknown item id: %s" % id)
	if found.has(id):
		return
	found.append(id)
	items.append(id)
	item_added.emit(id)
	items_changed.emit()
	_pickup_sfx.play()
	# weight 0: Phase 3 will score the found/available ratio instead.
	DatabaseManager.log_event("Open-Mindedness", "collectible_found", 5.0, 0.0, {"item": id})

func was_found(id: String) -> bool:
	return found.has(id)

func has(id: String) -> bool:
	return items.has(id)

func consume(id: String) -> bool:
	if not items.has(id):
		return false
	items.erase(id)
	items_changed.emit()
	return true

func clear() -> void:
	items.clear()
	found.clear()
	items_changed.emit()
