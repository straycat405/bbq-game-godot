class_name Meat
extends TextureRect


signal action_requested(action: StringName)

const STATE_TRAY := &"tray"
const STATE_GRILL := &"grill"
const STATE_SERVED := &"served"
const FACE_A := &"a"
const FACE_B := &"b"

const BASE_SIZE := Vector2(78, 100)
const DRAG_SOURCE_MODULATE := Color(1, 1, 1, 0.3)
const DRAG_PREVIEW_MODULATE := Color(1, 1, 1, 0.92)
const HOVER_MODULATE := Color(1.18, 1.12, 1.04, 1)
const HOVER_SCALE := 1.09
const MAX_TILT := 0.28
const MIN_PIECE_SCALE := 0.9
const MAX_PIECE_SCALE := 1.1

## How far the pointer may wander before a drag stops counting as a tap. A touch
## tap drifts a few pixels, and a drifted tap has to keep meaning "flip" instead
## of shoving the meat across the grill.
const TAP_SLOP := 18.0

## One entry per meat variety. A variety is a full four-stage sprite set, so
## dropping new art in here is all a new kind of meat needs.
@export var varieties: Array[SpriteFrames] = []

var state: StringName = STATE_TRAY
var visible_face: StringName = FACE_A
var cook_a := 0.0
var cook_b := 0.0
var cook_rate := GameRules.COOK_RATE_NORMAL

## Where this meat sits inside its field, as a ratio of the field's size.
var field_ratio := Vector2(0.5, 0.5)

var _variety := 0
var _tilt := 0.0
var _piece_scale := 1.0
var _dragging := false
var _hovered := false
var _drag_offset := Vector2.ZERO


func _ready() -> void:
	mouse_entered.connect(_on_hover_changed.bind(true))
	mouse_exited.connect(_on_hover_changed.bind(false))
	if size == Vector2.ZERO:
		size = BASE_SIZE
	pivot_offset = size * 0.5
	_refresh_input_mode()
	set_process(state == STATE_GRILL)
	set_process_input(false)
	_update_appearance()
	_refresh_transform()


## Gives this piece its own look, so a tray of eight never reads as one sprite
## stamped eight times.
func randomize_look(rng: RandomNumberGenerator) -> void:
	_variety = rng.randi_range(0, maxi(varieties.size() - 1, 0))
	_tilt = rng.randf_range(-MAX_TILT, MAX_TILT)
	_piece_scale = rng.randf_range(MIN_PIECE_SCALE, MAX_PIECE_SCALE)
	flip_h = rng.randf() < 0.5
	_update_appearance()
	_refresh_transform()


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
	_refresh_input_mode()


func flip() -> void:
	if state != STATE_GRILL:
		return
	visible_face = FACE_B if visible_face == FACE_A else FACE_A
	# Turning a piece over lands it at a slightly different angle.
	_tilt = -_tilt
	_update_appearance()
	_refresh_transform()


func mark_served() -> void:
	state = STATE_SERVED
	set_process(false)
	set_process_input(false)
	_dragging = false
	_hovered = false
	_refresh_input_mode()
	_update_appearance(true)
	_refresh_transform()


func is_interactive() -> bool:
	return state != STATE_SERVED


## Starts a drag and returns its payload, or an empty dictionary when the meat
## cannot be dragged. Split out of `_get_drag_data` so tests can drive a drag
## without a live viewport drag.
func begin_drag() -> Dictionary:
	if not is_interactive():
		return {}
	_dragging = true
	_drag_offset = Vector2.ZERO
	# Only a meat that is actually being dragged needs to follow the pointer.
	set_process_input(true)
	# The dragged meat must not shadow the drop zone underneath the pointer.
	_refresh_input_mode()
	_refresh_transform()
	return {"meat": self, "state": state}


func end_drag() -> void:
	if not _dragging:
		return
	_dragging = false
	set_process_input(false)
	_refresh_input_mode()
	_refresh_transform()


## True when the pointer never left the neighbourhood of where the drag started,
## which is what a tap that drifted into a drag looks like. Read at drop time,
## since the drag only ends after the drop has been handled.
func drag_was_tap() -> bool:
	return _drag_offset.length() <= TAP_SLOP


## Pointer travel is measured here rather than from the drop point, because the
## question is what the hand did, and because a headless run reports no
## drag-over position to compare against.
func _input(event: InputEvent) -> void:
	if not _dragging:
		return
	var motion := event as InputEventMouseMotion
	if motion != null:
		_drag_offset += motion.relative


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


func _on_hover_changed(hovered: bool) -> void:
	_hovered = hovered and is_interactive()
	_refresh_transform()


func _refresh_input_mode() -> void:
	var passive := not is_interactive() or _dragging
	mouse_filter = Control.MOUSE_FILTER_IGNORE if passive else Control.MOUSE_FILTER_STOP
	if passive:
		mouse_default_cursor_shape = Control.CURSOR_ARROW
	else:
		# A hand reads as "you can pick this up" far better than the drag cursor,
		# which most desktops draw as a plain arrow until a drag is under way.
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


func _refresh_transform() -> void:
	pivot_offset = size * 0.5
	rotation = _tilt
	var factor := _piece_scale
	if _hovered and not _dragging:
		factor *= HOVER_SCALE
	scale = Vector2.ONE * factor
	if _dragging:
		modulate = DRAG_SOURCE_MODULATE
	elif _hovered:
		modulate = HOVER_MODULATE
	else:
		modulate = Color(1, 1, 1, 1)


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
	preview.flip_h = flip_h
	preview.modulate = DRAG_PREVIEW_MODULATE
	preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var holder := Control.new()
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(preview)
	preview.size = size
	preview.pivot_offset = size * 0.5
	preview.rotation = _tilt
	preview.scale = Vector2.ONE * _piece_scale
	preview.position = -0.5 * size
	return holder


func _current_frames() -> SpriteFrames:
	if varieties.is_empty():
		return null
	return varieties[clampi(_variety, 0, varieties.size() - 1)]


func _update_appearance(use_less_cooked_side := false) -> void:
	var frames := _current_frames()
	if frames == null:
		return
	var visible_cook := cook_a if visible_face == FACE_A else cook_b
	if use_less_cooked_side:
		visible_cook = minf(cook_a, cook_b)
	texture = frames.get_frame_texture(GameRules.frame_for(visible_cook), 0)
