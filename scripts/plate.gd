class_name Plate
extends DropZone

## Shows the most recent servings. Older ones drop off so a long game cannot
## overflow the plate.

@onready var _message: Label = $PlateLayout/Message
@onready var _served: GridContainer = $PlateLayout/Served


func serve(meat: Meat) -> void:
	meat.reparent(_served)
	meat.mark_served()
	_served.move_child(meat, 0)
	while _served.get_child_count() > GameRules.PLATE_DISPLAY_LIMIT:
		var oldest := _served.get_child(_served.get_child_count() - 1)
		_served.remove_child(oldest)
		oldest.queue_free()
	_message.visible = false


func clear() -> void:
	for child in _served.get_children():
		_served.remove_child(child)
		child.queue_free()
	_message.visible = true
