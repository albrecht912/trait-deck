extends Control

## Pre-game flow: study info -> consent -> demographics -> contact -> "be yourself".
## Nothing is written to the database until the player presses Begin on the last page.

const MAIN_SCENE_PATH := "res://scenes/main_scene.tscn"
const MS := preload("res://scenes/ui/onboarding_ms.gd")
const TITLE_PATH := "res://scenes/title_screen.tscn"

## Bump this whenever the consent text changes, so each PARTICIPANT row records what they agreed to.
## "-ms" is added when they agreed in Malay. Change the Malay text (onboarding_ms.gd) along with it.
const CONSENT_VERSION := "v0.2-draft"

# Fill these in once here; the pages below use them.
const DETAILS := {
	"researcher": "[RESEARCHER: name and email]",
	"duration": "[RESEARCHER: duration]",
	"keep_until": "[RESEARCHER: date or period, e.g. 6 months after the project ends]",
	"keep_until_ms": "[RESEARCHER: same in Malay, e.g. 6 bulan selepas projek tamat]",
}

# DRAFT text: replace with the wording approved by your supervisor / ethics committee.
const PAGES := [
	{
		"title": "About This Study",
		"form": "",
		"body": """[b]In short[/b]
• You play a story game, and we study what your choices say about personality.
• Taking part is your choice. You can stop at any time.
• We never ask for your name, and your data is used only for this study.

[b]What this study is about[/b]
TraitDeck is a story game set during IIUM Ta'aruf Week. It is part of a Final Year Project that studies whether a game can describe personality as well as a standard questionnaire.

[b]What you will do[/b]
You will play three short chapters, which takes about {duration} minutes. There are no wrong answers, and you cannot fail.

[b]What we collect[/b]
• [b]Your choices[/b]: the cards you pick and your answers to a few short questions
• [b]How you play[/b]: how you move around, what you interact with and how quickly you react
• [b]About you[/b]: your age, and your gender, kulliyyah, year of study and nationality if you want to share them
• [b]Contact details[/b]: only if you agree to a follow-up

We don't explain how each action is scored before you play, because that could change how you play. You are welcome to ask us afterwards.

[b]How we use and protect it[/b]
• We use your data only for this study. We do not sell it or share it with anyone outside the research team.
• It is saved on this computer under a random participant code. The game does not send anything over the internet.
• Contact details are kept in a separate table from your answers.
• We keep your data until {keep_until}, then delete it.

[b]Your rights[/b]
You can ask to see, correct or delete your data, or withdraw your consent, without giving a reason. Contact {researcher} and give your participant code, which you will see before the game starts. If you stop early, what you have already played stays saved until you ask us to delete it.

We follow the principles of Malaysia's Personal Data Protection Act 2010 (PDPA).

[b]Please note[/b]
This game is a research tool, not a medical or psychological test. Its results are not a diagnosis.""",
	},
	{
		"title": "Consent",
		"form": "consent",
		"body": """Please tick each statement you agree with. You need all three to take part.

If you do not agree, the game will close and nothing will be saved. You can also change your mind later and ask us to delete your data.

Being contacted for a follow-up is a separate choice, which comes later.""",
	},
	{
		"title": "About You",
		"form": "demo",
		"body": "We use these only to describe the group of people who took part. They are saved with your participant code.\n\nOnly your age is required. For the rest, you can choose \"Prefer not to say\".",
	},
	{
		"title": "Contact Details",
		"form": "contact",
		"body": "After the game, we would like to invite you to a short follow-up assessment for this study. This is optional, and you can play without it.\n\nIf you agree, we will use your details only for that invitation.",
	},
	{
		"title": "Before You Begin",
		"form": "",
		"body": """[b]Your participant code is {code}[/b]
Please write it down or take a photo. You will need it if you want to see, correct or delete your data.

[b]Play as yourself[/b]
This is not a test, and there is no right way to play. Choose what you would really do, even when another option seems "better". Take your time, and explore as much or as little as you like.

[b]How to play[/b]
• [b]WASD[/b] or [b]arrow keys[/b]: walk around
• [b]Enter[/b] or [b]Space[/b]: talk to people or look at things near you, when a prompt appears
• [b]Cards[/b]: choose one with [b]WASD[/b] or the [b]arrow keys[/b], press [b]Enter[/b] to place it and [b]Enter[/b] again to confirm. [b]Backspace[/b] puts it back. You can also drag and click with the mouse
• [b]I[/b]: look through the items you are carrying
• [b]Controller[/b]: left stick or D-pad to move and choose, [b]Cross[/b] (A) to confirm, [b]Circle[/b] (B) to go back, [b]Triangle[/b] (Y) for your items, [b]Options[/b] (Menu) to pause
• [b]Esc[/b]: pause
• Your current goal is in the top left corner""",
	},
]

# DRAFT option lists: edit freely. Index 0 is the "not chosen" placeholder.
const GENDERS := ["Select...", "Male", "Female", "Prefer not to say"]
const KULLIYYAHS := ["Select...",
	"AHAS KIRKHS (Islamic Revealed Knowledge & Human Sciences)",
	"KENMS (Economics & Management Sciences)",
	"AIKOL (Laws)",
	"KOE (Engineering)",
	"KICT (Information & Communication Technology)",
	"KAED (Architecture & Environmental Design)",
	"KOED (Education)",
	"KOS (Science)",
	"KOM (Medicine)",
	"KAHS (Allied Health Sciences)",
	"KOD (Dentistry)",
	"KON (Nursing)",
	"KOP (Pharmacy)",
	"KLM (Languages & Management)",
	"KSTCL (Sustainable Tourism & Contemporary Languages)",
	"CFS (Centre for Foundation Studies)",
	"Other",
	"Prefer not to say",
]
const YEARS := ["Select...", "Foundation", "Year 1", "Year 2", "Year 3", "Year 4", "Year 5 or above", "Postgraduate", "Prefer not to say"]
const NATIONALITIES := ["Select...", "Malaysian", "Non-Malaysian", "Prefer not to say"]

const AGE_MIN := 18  # also written in the consent page and the error below
const AGE_MAX := 80

var page := 0
var malay := false
# The Malay text lives in its own translation domain, so the rest of the game stays in English.
# Controls keep the English text and only display the Malay, so the stored answers are always English.
var _domain := TranslationServer.get_or_add_domain("onboarding")
var _code: String = DatabaseManager.new_participant_code()

@onready var _step: Label = %Step
@onready var _title: Label = %Title
@onready var _body: RichTextLabel = %Body
@onready var _consent_form: Control = %ConsentForm
@onready var _consent_checks: Array[CheckBox] = [%ConsentCheck, %DataCheck, %AgeCheck]
@onready var _follow_up: CheckBox = %FollowUp
@onready var _demo_form: Control = %DemoForm
@onready var _age: LineEdit = %Age
@onready var _gender: OptionButton = %Gender
@onready var _kulliyyah: OptionButton = %Kulliyyah
@onready var _year: OptionButton = %Year
@onready var _nationality: OptionButton = %Nationality
@onready var _contact_form: Control = %ContactForm
@onready var _email: LineEdit = %Email
@onready var _phone: LineEdit = %Phone
@onready var _error: Label = %Error
@onready var _back: Button = %Back
@onready var _decline: Button = %Decline
@onready var _next: Button = %Next

func _ready() -> void:
	var t := Translation.new()
	t.locale = "ms"
	for key in MS.TEXT:
		t.add_message(key, MS.TEXT[key])
	for i in PAGES.size():
		t.add_message(PAGES[i].body, MS.BODIES[i])
	_domain.clear()
	_domain.add_translation(t)
	_domain.set_locale_override("en")
	set_translation_domain("onboarding")
	%Language.pressed.connect(func(): set_malay(not malay))
	for pair in [[_gender, GENDERS], [_kulliyyah, KULLIYYAHS], [_year, YEARS], [_nationality, NATIONALITIES]]:
		for label in pair[1]:
			pair[0].add_item(label)
		KeyNav.close_list_on_back(pair[0])
	_back.pressed.connect(func():
		if page == 0:
			get_tree().change_scene_to_file(TITLE_PATH)
		else:
			_show(page - 1))
	_next.pressed.connect(next)
	_decline.pressed.connect(func(): get_tree().quit())
	for box in _consent_checks:
		box.toggled.connect(func(_on): _refresh_next())
	for field: LineEdit in [_age, _email, _phone]:
		field.focus_entered.connect(field.edit)  # reached with the keys, it would otherwise wait for Enter
		field.gui_input.connect(func(event: InputEvent) -> void:  # and while editing it keeps the up / down arrows
			if (event.is_action_pressed("ui_up") or event.is_action_pressed("ui_down")) and not (event is InputEventKey and event.unicode):
				field.unedit())
	_age.gui_input.connect(_step_age)
	# Down from the end of a form goes to Next, never to "I Do Not Agree", which closes the game.
	for last: Control in [_consent_checks[2], _nationality, _follow_up, _phone]:
		last.focus_neighbor_bottom = last.get_path_to(_next)
	_follow_up.toggled.connect(func(on):
		_contact_form.visible = on
		_follow_up.focus_neighbor_bottom = _follow_up.get_path_to(_email if on else _next))
	(_body.get_parent() as ScrollContainer).get_v_scroll_bar().custom_minimum_size.x = 10  # too thin to notice otherwise
	_show(0)

## A controller can't type, so left and right on the D-pad count the age up and down.
func _step_age(event: InputEvent) -> void:
	if event is InputEventJoypadButton and (event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right")):
		var step := 1 if event.is_action_pressed("ui_right") else -1
		_age.text = str(clampi((int(_age.text) if _age.text.is_valid_int() else AGE_MIN - step) + step, AGE_MIN, AGE_MAX))
		accept_event()

func set_malay(on: bool) -> void:
	malay = on
	_domain.set_locale_override("ms" if on else "en")
	propagate_notification(NOTIFICATION_TRANSLATION_CHANGED)
	_fill_text()

func _fill_text() -> void:
	_step.text = tr("Step %d of %d") % [page + 1, PAGES.size()]
	_body.text = tr(PAGES[page].body).format(DETAILS).format({"code": _code})

func _show(p: int) -> void:
	page = clampi(p, 0, PAGES.size() - 1)
	var data: Dictionary = PAGES[page]
	_title.text = data.title
	_fill_text()
	var scroll: ScrollContainer = _body.get_parent()
	scroll.scroll_vertical = 0
	# Text pages scroll and fill the panel; form pages shrink the text so the form sits under it.
	var text_page: bool = data.form == ""
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO if text_page else ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL if text_page else Control.SIZE_FILL
	%Spacer.visible = not text_page
	_consent_form.visible = data.form == "consent"
	_demo_form.visible = data.form == "demo"
	_follow_up.visible = data.form == "contact"
	_contact_form.visible = data.form == "contact" and _follow_up.button_pressed
	_back.text = "Main Menu" if page == 0 else "Back"
	_decline.visible = data.form == "consent"
	_next.text = "Begin" if page == PAGES.size() - 1 else ("I Agree" if data.form == "consent" else "Next")
	_error.text = ""
	_refresh_next()
	var first := {"consent": _consent_checks[0], "demo": _age, "contact": _follow_up}
	(first.get(data.form, _next) as Control).grab_focus()

var _scroll_by := 0.0

## Holding up or down scrolls a long text page.
func _process(delta: float) -> void:
	if PAGES[page].form != "":
		return
	_scroll_by += Input.get_axis("ui_up", "ui_down") * 900.0 * delta
	(_body.get_parent() as ScrollContainer).scroll_vertical += int(_scroll_by)
	_scroll_by -= int(_scroll_by)

## While the page can still scroll that way, up and down don't move between the buttons.
func _input(event: InputEvent) -> void:
	var bar: VScrollBar = (_body.get_parent() as ScrollContainer).get_v_scroll_bar()
	if PAGES[page].form == "" and (event.is_action("ui_up") and bar.value > 0.0
			or event.is_action("ui_down") and bar.value < bar.max_value - bar.page - 1.0):
		get_viewport().set_input_as_handled()

## Backspace, Esc or the controller's back button goes back a page.
func _unhandled_input(event: InputEvent) -> void:
	# In a text field Backspace is for deleting, even before the player starts typing.
	if event.is_action_pressed("back") and not (event is InputEventKey and get_viewport().gui_get_focus_owner() is LineEdit):
		get_viewport().set_input_as_handled()
		_back.pressed.emit()

func _refresh_next() -> void:
	_next.disabled = PAGES[page].form == "consent" and not _consented()

func _consented() -> bool:
	return _consent_checks.all(func(box): return box.button_pressed)

## Validates the current page and moves on; returns the error shown, or "" on success.
func next() -> String:
	var err := ""
	match PAGES[page].form:
		"consent":
			if not _consented():
				err = "Please tick all three boxes to take part."
		"demo":
			err = demographics_error()
		"contact":
			err = contact_error()
	_error.text = err
	if err != "":
		return err
	if page == PAGES.size() - 1:
		_finish()
	else:
		_show(page + 1)
	return ""

func demographics_error() -> String:
	var age := _age.text.strip_edges()
	if not age.is_valid_int() or int(age) > AGE_MAX:
		return "Please enter your age as a number."
	if int(age) < AGE_MIN:
		return "You need to be 18 or above to take part."
	for ob in [_gender, _kulliyyah, _year, _nationality]:
		if ob.selected <= 0:
			return "Please choose an option for each question. You can pick \"Prefer not to say\"."
	return ""

func contact_error() -> String:
	if not _follow_up.button_pressed:
		return ""
	var email := _email.text.strip_edges()
	var phone := _clean_phone(_phone.text)
	if email == "" and phone == "":
		return "Please give an email address or a phone number, or untick the box to skip this."
	if email != "" and not is_valid_email(email):
		return "That email address doesn't look right."
	if phone != "" and not is_valid_phone(phone):
		return "That phone number doesn't look right."
	return ""

static func is_valid_email(s: String) -> bool:
	var re := RegEx.create_from_string("^[^@\\s]+@[^@\\s]+\\.[^@\\s]+$")
	return re.search(s) != null

static func is_valid_phone(s: String) -> bool:
	var re := RegEx.create_from_string("^\\+?\\d{9,15}$")
	return re.search(_clean_phone(s)) != null

static func _clean_phone(s: String) -> String:
	return s.strip_edges().replace(" ", "").replace("-", "")

func demographics() -> Dictionary:
	return {
		"age": int(_age.text.strip_edges()),
		"gender": _gender.get_item_text(_gender.selected),
		"kulliyyah": _kulliyyah.get_item_text(_kulliyyah.selected),
		"year_of_study": _year.get_item_text(_year.selected),
		"nationality": _nationality.get_item_text(_nationality.selected),
	}

func _finish() -> void:
	var follow_up := _follow_up.button_pressed
	DatabaseManager.create_participant(CONSENT_VERSION + ("-ms" if malay else ""), demographics(),
		_email.text.strip_edges() if follow_up else "", _clean_phone(_phone.text) if follow_up else "", _code)
	if is_inside_tree() and get_tree().current_scene == self:
		get_tree().change_scene_to_file(MAIN_SCENE_PATH)
