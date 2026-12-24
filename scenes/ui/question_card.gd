class_name QuestionCard
extends Control

## ==========================================
## QuestionCard.gd
## Manages the question text box's slide-in / slide-out animations.
## Attach to the root Control node of question_card.tscn.
## ==========================================

## ==========================================
## SIGNALS
## ==========================================

# Emitted when the slide-out tween finishes so SessionManager can await it.
signal slide_out_finished

## ==========================================
## POSITION CONSTANTS
## ==========================================

# Resting position: centred near the top of the screen.
const POS_CENTER: Vector2    = Vector2(630.0, 130.0)

# Fully off-screen to the right — used for spawn point.
const POS_OFF_RIGHT: Vector2 = Vector2(1950.0, 130.0)

# Fully off-screen to the left — used for exit target.
const POS_OFF_LEFT: Vector2 = Vector2(-690.0, 130.0)

## ==========================================
## ANIMATION DURATIONS
## ==========================================

const SLIDE_IN_DURATION: float  = 0.5
const SLIDE_OUT_DURATION: float = 0.35

# Largest text size; long questions shrink to fit.
const FONT_SIZE: int = 28

## ==========================================
## NODE REFERENCES
## ==========================================

@onready var prompt_label: Label = $Box/PromptLabel

## ==========================================
## LIFECYCLE
## ==========================================

func _ready() -> void:
	# Start off-screen so the first slide_in_from_right() call is seamless.
	position = POS_OFF_RIGHT

## ==========================================
## PUBLIC API
## ==========================================

## Instantly snaps the card off-screen right, updates its text content,
## then tweens it to the center resting position.
## Call this at the end of _load_scenario() in SessionManager.
func slide_in_from_right(text: String) -> void:
	# Snap to the off-screen spawn point immediately (no visual flash).
	position = POS_OFF_RIGHT

	# Update the text while the card is hidden off-screen.
	prompt_label.text = text
	CardUI.fit_text.call_deferred(prompt_label, FONT_SIZE)

	# Tween the card into its resting center position.
	var tween: Tween = create_tween()
	tween.set_ease(Tween.EASE_OUT)
	tween.set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(self, "position", POS_CENTER, SLIDE_IN_DURATION)

## Sweeps the card off-screen to the left, then emits slide_out_finished.
## SessionManager should `await question_card.slide_out_finished` after calling this.
func slide_out_to_left() -> void:
	var tween: Tween = create_tween()
	tween.set_ease(Tween.EASE_IN)
	tween.set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(self, "position", POS_OFF_LEFT, SLIDE_OUT_DURATION)
	# Emit the signal once the card is fully off-screen.
	tween.tween_callback(func() -> void:
		slide_out_finished.emit()
	)
