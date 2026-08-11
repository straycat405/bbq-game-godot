class_name Meat
extends TextureRect


signal action_requested(action: StringName)

const STATE_TRAY := &"tray"
const STATE_GRILL := &"grill"
const STATE_SERVED := &"served"
const FACE_A := &"a"
const FACE_B := &"b"

@export var frames: SpriteFrames

var state: StringName = STATE_TRAY
var visible_face: StringName = FACE_A
var cook_a := 0.0
var cook_b := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_process(state == STATE_GRILL)
	_update_appearance()


func _process(delta: float) -> void:
	advance_cooking(delta)


func advance_cooking(delta: float, rate: float = GameRules.COOK_RATE_NORMAL) -> void:
	if state != STATE_GRILL:
		return
	if visible_face == FACE_A:
		cook_b += delta * rate
	else:
		cook_a += delta * rate
	_update_appearance()


func place_on_grill() -> void:
	state = STATE_GRILL
	set_process(true)


func flip() -> void:
	if state != STATE_GRILL:
		return
	visible_face = FACE_B if visible_face == FACE_A else FACE_A
	_update_appearance()


func mark_served() -> void:
	state = STATE_SERVED
	set_process(false)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_update_appearance(true)


func _gui_input(event: InputEvent) -> void:
	if not event is InputEventMouseButton or not event.pressed:
		return
	if event.button_index == MOUSE_BUTTON_LEFT and state == STATE_GRILL:
		accept_event()
		action_requested.emit(&"flip")
	elif event.button_index == MOUSE_BUTTON_RIGHT and state != STATE_SERVED:
		accept_event()
		action_requested.emit(&"secondary")


func _update_appearance(use_less_cooked_side := false) -> void:
	if frames == null:
		return
	var visible_cook := cook_a if visible_face == FACE_A else cook_b
	if use_less_cooked_side:
		visible_cook = minf(cook_a, cook_b)
	texture = frames.get_frame_texture(GameRules.frame_for(visible_cook), 0)
