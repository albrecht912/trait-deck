class_name ItemPopup
extends CanvasLayer

## Pick Up / Leave It prompt for a found item: ItemPopup.open(tree, item_id).
## The same box asks any two-way question: ItemPopup.choice(tree, title, text, yes, no).

signal _chosen(pick: bool)

@onready var _title: Label = %Title
@onready var _desc: Label = %Description
@onready var _pick: Button = %PickUp
@onready var _leave: Button = %LeaveIt

func _ready() -> void:
	_pick.pressed.connect(choose.bind(true))
	_leave.pressed.connect(choose.bind(false))

func ask(item_id: String) -> bool:
	_title.text = InventoryManager.ITEMS.get(item_id, item_id)
	_desc.text = InventoryManager.DESCRIPTIONS.get(item_id, "")
	show()
	_pick.grab_focus()
	return await _chosen

func choose(pick: bool) -> void:
	_chosen.emit(pick)

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()  # keeps the pause screen from opening
		choose(false)

static func open(tree: SceneTree, item_id: String) -> bool:
	var popup: ItemPopup = load("res://scenes/ui/item_popup.tscn").instantiate()
	tree.root.add_child(popup)
	var pick: bool = await popup.ask(item_id)
	popup.queue_free()
	return pick

static func choice(tree: SceneTree, title: String, text: String, yes: String, no: String) -> bool:
	var popup = load("res://scenes/ui/item_popup.tscn").instantiate()  # untyped: see SessionManager._cutscene
	tree.root.add_child(popup)
	popup._pick.text = yes
	popup._leave.text = no
	popup._title.text = title
	popup._desc.text = text
	popup.show()
	popup._pick.grab_focus()
	var pick: bool = await popup._chosen
	popup.queue_free()
	return pick
