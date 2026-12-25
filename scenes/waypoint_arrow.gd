extends Node3D

## The objective marker: a see-through glowing arrow that points straight down and bounces slowly
## over its spot. The swiping light is in waypoint_glow.gdshader.

const HEIGHT := 0.6  ## in the arrow's own units (rooms scale it by 0.275)
const PERIOD := 2.4  ## seconds for one bounce

var _time := 0.0

@onready var _model: Node3D = $Model

func _process(delta: float) -> void:
	_time += delta
	_model.position.y = HEIGHT * (0.5 - 0.5 * cos(_time * TAU / PERIOD))  # only ever above the spot, never into it
