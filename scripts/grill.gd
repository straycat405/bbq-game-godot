class_name Grill
extends DropZone

## Owns the cooking slots: how many are usable at the current screen width,
## which one a drop lands in, and what heat the meats on it cook at.

const SLOT_MIN_SIZE := Vector2(96, 122)

@onready var _slots_row: GridContainer = $SurfaceLayout/Slots

var _slots: Array[PanelContainer] = []
var _capacity := GameRules.GRILL_SLOTS_WIDE
var _cook_rate := GameRules.COOK_RATE_NORMAL


func _ready() -> void:
	for i in GameRules.GRILL_SLOTS_WIDE:
		var slot := _build_slot()
		_slots_row.add_child(slot)
		_slots.append(slot)
	set_capacity(_capacity)


func set_capacity(capacity: int) -> void:
	_capacity = clampi(capacity, 1, _slots.size())
	_slots_row.columns = 4 if _capacity > GameRules.GRILL_SLOTS_COMPACT else 2
	for i in _slots.size():
		# A slot past the limit stays until whatever is cooking on it comes off.
		_slots[i].visible = i < _capacity or not _is_free(_slots[i])


func set_cook_rate(rate: float) -> void:
	_cook_rate = rate
	for meat in meats():
		meat.cook_rate = rate


func current_cook_rate() -> float:
	return _cook_rate


func has_free_slot() -> bool:
	return _first_free_index() >= 0


func is_empty() -> bool:
	return meats().is_empty()


## The free slot closest to where the meat was dropped, so a rough drop still
## lands somewhere sensible. `at_position` is local to this zone.
func holder_near(at_position: Vector2) -> Node:
	var target := global_position + at_position
	var best: PanelContainer = null
	var best_distance := INF
	for i in mini(_capacity, _slots.size()):
		var slot := _slots[i]
		if not _is_free(slot):
			continue
		var distance := slot.get_global_rect().get_center().distance_to(target)
		if distance < best_distance:
			best_distance = distance
			best = slot
	return null if best == null else best.get_child(0)


func meats() -> Array[Meat]:
	var found: Array[Meat] = []
	for slot in _slots:
		var holder := slot.get_child(0)
		for child in holder.get_children():
			if child is Meat:
				found.append(child)
	return found


## Stops every meat on the grill without clearing the board, so the end of a
## round leaves the last state visible.
func freeze() -> void:
	for meat in meats():
		meat.set_process(false)


func clear() -> void:
	for meat in meats():
		meat.get_parent().remove_child(meat)
		meat.queue_free()
	set_capacity(_capacity)


func accepts_state(state: String) -> bool:
	if not super.accepts_state(state):
		return false
	# A meat already on the grill is being flipped, so it needs no free slot.
	if state == String(Meat.STATE_TRAY):
		return has_free_slot()
	return true


func _first_free_index() -> int:
	for i in mini(_capacity, _slots.size()):
		if _is_free(_slots[i]):
			return i
	return -1


func _is_free(slot: PanelContainer) -> bool:
	return slot.get_child(0).get_child_count() == 0


func _build_slot() -> PanelContainer:
	var slot := PanelContainer.new()
	slot.custom_minimum_size = SLOT_MIN_SIZE
	slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slot.size_flags_vertical = Control.SIZE_EXPAND_FILL
	slot.add_theme_stylebox_override("panel", _slot_style())
	var holder := CenterContainer.new()
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot.add_child(holder)
	return slot


func _slot_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(1, 0.45, 0.15, 0.05)
	style.border_color = Color(1, 0.6, 0.28, 0.2)
	style.set_border_width_all(2)
	style.set_corner_radius_all(10)
	return style
