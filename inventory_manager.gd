extends Node

const ITEMS := {
	"highlighter_pen": "Highlighting Pen",
	"wet_wipes": "Wet Wipes",
	"adapter_plug": "3-Pin Adapter",
	"cat_treats": "Cat Treats",
	"campus_map": "Campus Map Leaflet",
	"pocket_notebook": "Pocket Notebook",
	"electrolyte_sachet": "Electrolyte Sachet",
	"plastic_dish": "Small Plastic Dish",
	"lozenges": "Dextrose Tablets",
	"umbrella": "Foldable Umbrella",
	"flashlight_whistle": "Flashlight & Whistle",
	"ors_packets": "ORS Packets",
	"lapel_pin": "Ta'aruf Lapel Pin",
	"club_handbook": "Club Handbook",
	"osem_hotline_note": "OSEM Hotline Note",
}

## One-line flavour text shown in the Pick Up / Leave It popup (DRAFT — author to rewrite).
const DESCRIPTIONS := {
	"highlighter_pen": "A bright yellow highlighter, capped and waiting, left on an empty registration side-desk.",
	"wet_wipes": "A fresh pack of wet wipes, tucked inside an empty common pantry cabinet.",
	"adapter_plug": "A spare 3-pin adapter plug, tucked away in an unused drawer.",
	"cat_treats": "A sealed pouch of tuna cat treats, tucked behind the kiosk snack shelf.",
	"campus_map": "A Kulliyyah directory leaflet, left on an unattended CELPAD table.",
	"pocket_notebook": "A small pocket notebook, left near the mosque shoe racks.",
	"electrolyte_sachet": "A cool electrolyte sachet, tucked beside the bank brochure display.",
	"plastic_dish": "A clean little plastic dish, left by the stone garden bench.",
	"lozenges": "A packet of dextrose energy tablets, left on an empty info booth counter.",
	"umbrella": "A compact foldable umbrella, forgotten on a bench outside the lecture hall.",
	"flashlight_whistle": "A flashlight and whistle, hanging inside an open staff maintenance box.",
	"ors_packets": "Oral rehydration salt packets, left on the clinic waiting-room water station.",
	"lapel_pin": "A commemorative Ta'aruf lapel pin, left on an empty registration desk.",
	"club_handbook": "A student society handbook, left at the exhibition entrance.",
	"osem_hotline_note": "The OSEM and IIUM Clinic emergency numbers, written inside your notebook cover.",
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
