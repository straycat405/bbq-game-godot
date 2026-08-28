class_name Meat
extends TextureRect


signal action_requested(action: StringName)

const STATE_TRAY := &"tray"
const STATE_GRILL := &"grill"
const STATE_SERVED := &"served"
const FACE_A := &"a"
const FACE_B := &"b"
const DRAG_SOURCE_MODULATE := Color(1, 1, 1, 0.35)
const DRAG_PREVIEW_MODULATE := Color(1, 1, 1, 0.9)

@export var frames: SpriteFrames

var state: StringName = STATE_TRAY
var visible_face: StringName = FACE_A
var cook_a := 0.0
var cook_b := 0.0
var cook_rate := GameRules.COOK_RATE_NORMAL

var _dragging := false


func _ready() -> void:
	_refresh_mouse_filter()
	set_process(state == STATE_GRILL)
	_update_appearance()


func _process(delta: float) -> void:
	advance_cooking(delta, cook_rate)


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
	_refresh_mouse_filter()


func flip() -> void:
	if state != STATE_GRILL:
		return
	visible_face = FACE_B if visible_face == FACE_A else FACE_A
	_update_appearance()


func mark_served() -> void:
	state = STATE_SERVED
	set_process(false)
	_dragging = false
	modulate = Color(1, 1, 1, 1)
	_refresh_mouse_filter()
	_update_appearance(true)


## Starts a drag and returns its payload, or an empty dictionary when the meat
## cannot be dragged. Split out of `_get_drag_data` so tests can drive a drag
## without a live viewport drag.
func begin_drag() -> Dictionary:
	if state == STATE_SERVED:
		return {}
	_dragging = true
	# The dragged meat must not shadow the drop zone underneath the pointer.
	_refresh_mouse_filter()
	modulate = DRAG_SOURCE_MODULATE
	return {"meat": self, "state": state}


func end_drag() -> void:
	if not _dragging:
		return
	_dragging = false
	modulate = Color(1, 1, 1, 1)
	_refresh_mouse_filter()


func _get_drag_data(_at_position: Vector2) -> Variant:
	var payload := begin_drag()
	if payload.is_empty():
		return null
	set_drag_preview(_build_drag_preview())
	return payload


# A meat resting in a zone would otherwise stop the drop search at itself.
func _can_drop_data(at_position: Vector2, data: Variant) -> bool:
	var zone := _enclosing_drop_zone()
	return zone != null and zone._can_drop_data(at_position, data)


func _drop_data(at_position: Vector2, data: Variant) -> void:
	var zone := _enclosing_drop_zone()
	if zone != null:
		zone._drop_data(at_position, data)


func _notification(what: int) -> void:
	if what == NOTIFICATION_DRAG_END:
		end_drag()


func _gui_input(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	if button == null or button.pressed:
		return
	if button.button_index != MOUSE_BUTTON_LEFT or state != STATE_GRILL:
		return
	accept_event()
	action_requested.emit(&"flip")


func _refresh_mouse_filter() -> void:
	var passive := state == STATE_SERVED or _dragging
	mouse_filter = Control.MOUSE_FILTER_IGNORE if passive else Control.MOUSE_FILTER_STOP


func _enclosing_drop_zone() -> DropZone:
	var node := get_parent()
	while node != null:
		if node is DropZone:
			return node as DropZone
		node = node.get_parent()
	return null


func _build_drag_preview() -> Control:
	var preview := TextureRect.new()
	preview.texture = texture
	preview.expand_mode = expand_mode
	preview.stretch_mode = stretch_mode
	preview.texture_filter = texture_filter
	preview.modulate = DRAG_PREVIEW_MODULATE
	preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var holder := Control.new()
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(preview)
	preview.size = size
	preview.position = -0.5 * size
	return holder


func _update_appearance(use_less_cooked_side := false) -> void:
	if frames == null:
		return
	var visible_cook := cook_a if visible_face == FACE_A else cook_b
	if use_less_cooked_side:
		visible_cook = minf(cook_a, cook_b)
	texture = frames.get_frame_texture(GameRules.frame_for(visible_cook), 0)
