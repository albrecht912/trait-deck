extends Control

## Pre-game flow: study info -> consent -> demographics -> contact -> "be yourself".
## Nothing is written to the database until the player presses Begin on the last page.

const MAIN_SCENE_PATH := "res://scenes/main_scene.tscn"

## Bump this whenever the consent text changes, so each PARTICIPANT row records what they agreed to.
const CONSENT_VERSION := "v0.1-draft"

# DRAFT text: replace with the wording approved by your supervisor / ethics committee.
const PAGES := [
	{
		"title": "About This Study",
		"form": "",
		"body": """[b]What is TraitDeck?[/b]
TraitDeck is a short story game set during IIUM Ta'aruf Week. It is part of a Final Year Project that studies whether a game can describe personality as well as a standard questionnaire.

[b]What you will do[/b]
You will play through three short chapters (about [RESEARCHER: duration] minutes). Along the way you will make choices and explore. There are no right or wrong answers, and you cannot fail.

[b]What is recorded[/b]
The game records the choices you make and how you play, your answers to a few short questions, the demographic details you give, and your contact details.

[b]Privacy[/b]
Your gameplay data is stored under a random participant code, not your name. Your contact details are stored separately and are only used to contact you about this study's follow-up assessment. Data is kept on this device and by the research team only.

[b]No secondary use[/b]
Your data will be used only for this study. It will not be sold, shared with third parties, or used for any other purpose.

[b]Your rights[/b]
Taking part is voluntary. You may stop at any time by closing the game, and you may ask for your data to be withdrawn by contacting [RESEARCHER: name and email].

[b]Disclaimer[/b]
This game is a research tool, not a clinical or diagnostic test. Its results are not a professional psychological assessment.""",
	},
	{
		"title": "Consent",
		"form": "consent",
		"body": """Please read the statements below.

• I have read and understood the information about this study.
• I understand that taking part is voluntary and that I can stop at any time.
• I understand what data is collected, and that it will be used only for this study.
• I agree to be contacted about the follow-up assessment.
• I am 18 years old or above. [RESEARCHER: confirm age requirement]""",
	},
	{
		"title": "About You",
		"form": "demo",
		"body": "These details help us describe who took part. They are stored with your participant code, not your name.",
	},
	{
		"title": "Contact Details",
		"form": "contact",
		"body": "We will use these only to contact you about the follow-up assessment for this study. Please give at least one.",
	},
	{
		"title": "Before You Begin",
		"form": "",
		"body": """This is not a test, and there is no right way to play.

[b]Be yourself.[/b] Act and answer the way you genuinely would, not the way you think you should.

[b]Be honest.[/b] Choose what feels true to you, even when another option seems "better".

[b]Take your time.[/b] Explore as much or as little as you like.

[b]How to play[/b]
• [b]WASD[/b] or [b]arrow keys[/b]: walk around
• [b]E[/b]: talk to people or look at things near you, when a prompt appears
• [b]Cards[/b]: drag the card you choose to the middle of the screen, then click it to confirm. Right-click to put it back
• [b]Esc[/b]: pause

The game will not tell you what to do. When you are ready, press [b]Begin[/b].""",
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
]
const YEARS := ["Select...", "Foundation", "Year 1", "Year 2", "Year 3", "Year 4", "Year 5 or above", "Postgraduate"]
const NATIONALITIES := ["Select...", "Malaysian", "Non-Malaysian"]

const AGE_MIN := 16
const AGE_MAX := 80

var page := 0

@onready var _step: Label = %Step
@onready var _title: Label = %Title
@onready var _body: RichTextLabel = %Body
@onready var _consent_form: Control = %ConsentForm
@onready var _consent_check: CheckBox = %ConsentCheck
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
	for pair in [[_gender, GENDERS], [_kulliyyah, KULLIYYAHS], [_year, YEARS], [_nationality, NATIONALITIES]]:
		for label in pair[1]:
			pair[0].add_item(label)
	_back.pressed.connect(func(): _show(page - 1))
	_next.pressed.connect(next)
	_decline.pressed.connect(func(): get_tree().quit())
	_consent_check.toggled.connect(func(_on): _refresh_next())
	_show(0)

func _show(p: int) -> void:
	page = clampi(p, 0, PAGES.size() - 1)
	var data: Dictionary = PAGES[page]
	_step.text = "Step %d of %d" % [page + 1, PAGES.size()]
	_title.text = data.title
	_body.text = data.body
	var scroll: ScrollContainer = _body.get_parent()
	scroll.scroll_vertical = 0
	# Text pages scroll and fill the panel; form pages shrink the text so the form sits under it.
	var text_page: bool = data.form == ""
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO if text_page else ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL if text_page else Control.SIZE_FILL
	%Spacer.visible = not text_page
	_consent_form.visible = data.form == "consent"
	_demo_form.visible = data.form == "demo"
	_contact_form.visible = data.form == "contact"
	_back.visible = page > 0
	_decline.visible = data.form == "consent"
	_next.text = "Begin" if page == PAGES.size() - 1 else ("I Agree" if data.form == "consent" else "Next")
	_error.text = ""
	_refresh_next()
	_next.grab_focus()

func _refresh_next() -> void:
	_next.disabled = PAGES[page].form == "consent" and not _consent_check.button_pressed

## Validates the current page and moves on; returns the error shown, or "" on success.
func next() -> String:
	var err := ""
	match PAGES[page].form:
		"consent":
			if not _consent_check.button_pressed:
				err = "Please tick the box to agree before continuing."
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
	if not age.is_valid_int() or int(age) < AGE_MIN or int(age) > AGE_MAX:
		return "Please enter your age as a number."
	for ob in [_gender, _kulliyyah, _year, _nationality]:
		if ob.selected <= 0:
			return "Please answer every question (you may choose \"Prefer not to say\" for gender)."
	return ""

func contact_error() -> String:
	var email := _email.text.strip_edges()
	var phone := _clean_phone(_phone.text)
	if email == "" and phone == "":
		return "Please give an email address or a phone number."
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
	DatabaseManager.create_participant(CONSENT_VERSION, demographics(),
		_email.text.strip_edges(), _clean_phone(_phone.text))
	if is_inside_tree() and get_tree().current_scene == self:
		get_tree().change_scene_to_file(MAIN_SCENE_PATH)
