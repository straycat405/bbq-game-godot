class_name Grill
extends DropZone

## The cooking surface. Meat lands wherever the player drops it, kept apart
## just enough that each piece stays its own flip target.

const DROP_GAP := Meat.BASE_SIZE.x * 0.95

@onready var _field: MeatField = $Field

var _capacity := GameRules.GRILL_SLOTS_WIDE
var _cook_rate := GameRules.COOK_RATE_NORMAL


func set_capacity(capacity: int) -> void:
	_capacity = maxi(capacity, 1)


func capacity() -> int:
	return _capacity


func has_room() -> bool:
	return _field.count() < _capacity


## Lays a meat down at the drop point. Fails only when the grill is full.
func place(meat: Meat, at_position: Vector2) -> bool:
	if not has_room():
		return false
	_field.drop_at(meat, _to_field(at_position), DROP_GAP)
	meat.cook_rate = _cook_rate
	meat.place_on_grill()
	return true


## Slides a meat that is already on the grill to another spot. Cooking carries
## on untouched: moving a piece out of the way is not the same as placing it.
func move(meat: Meat, at_position: Vector2) -> void:
	_field.drop_at(meat, _to_field(at_position), DROP_GAP)


func set_cook_rate(rate: float) -> void:
	_cook_rate = rate
	for meat in meats():
		meat.cook_rate = rate


func current_cook_rate() -> float:
	return _cook_rate


func meats() -> Array[Meat]:
	return _field.meats()


func is_empty() -> bool:
	return _field.count() == 0


## Stops every meat on the grill without clearing the board, so the end of a
## round leaves the last state visible.
func freeze() -> void:
	for meat in meats():
		meat.set_process(false)


func clear() -> void:
	_field.clear()


func accepts_state(state: String) -> bool:
	if not super.accepts_state(state):
		return false
	# A meat already on the grill is only being flipped or moved, so it needs no
	# new room.
	if state == String(Meat.STATE_TRAY):
		return has_room()
	return true


func _to_field(at_position: Vector2) -> Vector2:
	return global_position + at_position - _field.global_position
