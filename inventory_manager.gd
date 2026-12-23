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
	"ors_packets": "ORS Packets",
	"osem_hotline_note": "OSEM Hotline Note",
}

## One-line flavour text shown in the Pick Up / Leave It popup (DRAFT — author to rewrite).
const DESCRIPTIONS := {
	"highlighter_pen": "Could be useful for the briefing schedule.",
	"wet_wipes": "Always useful in this heat.",
	"adapter_plug": "Might come in handy.",
	"cat_treats": "Smells like tuna. I might meet a campus cat.",
	"campus_map": "Could save me from getting lost next week.",
	"electrolyte_sachet": "Good for a day this hot.",
	"plastic_dish": "A Tupperware lid. Clean enough.",
	"umbrella": "Someone left this behind. Looks like rain this week.",
	"ors_packets": "Rehydration salts. I know someone who needs these.",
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
