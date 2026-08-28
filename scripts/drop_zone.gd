class_name DropZone
extends Control


## Emitted with the dragged meat and the drop point, in this zone's local
## coordinates, once the zone has taken the drop.
signal meat_dropped(meat, at_position)

const HOVER_MODULATE := Color(1.14, 1.1, 1.04, 1)

## Meat states this zone takes a drop from, e.g. PackedStringArray("tray").
@export var accepted_states := PackedStringArray()

var _highlighted := false


# The payload carries the state instead of a typed Meat so that DropZone stays
# independent of Meat, which needs to look zones up in its own ancestors.
func accepts_payload(data: Variant) -> bool:
	if typeof(data) != TYPE_DICTIONARY:
		return false
	var payload := data as Dictionary
	var meat: Variant = payload.get("meat")
	if not (meat is Object) or not is_instance_valid(meat):
		return false
	return accepts_state(String(payload.get("state", "")))


## Overridden by zones that also have room to run out of.
func accepts_state(state: String) -> bool:
	return accepted_states.has(state)


func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
	return accepts_payload(data)


func _drop_data(at_position: Vector2, data: Variant) -> void:
	if accepts_payload(data):
		meat_dropped.emit((data as Dictionary)["meat"], at_position)


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_DRAG_BEGIN:
			_set_highlighted(accepts_payload(get_viewport().gui_get_drag_data()))
		NOTIFICATION_DRAG_END:
			_set_highlighted(false)


func _set_highlighted(value: bool) -> void:
	if value == _highlighted:
		return
	_highlighted = value
	modulate = HOVER_MODULATE if value else Color(1, 1, 1, 1)
