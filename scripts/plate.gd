class_name Plate
extends DropZone

## Shows the most recent servings piled on the plate. Older ones drop off so a
## long game cannot overflow it.

const SCATTER_GAP := Meat.BASE_SIZE.x * 0.5

@onready var _field: MeatField = $Field
@onready var _message: Label = $Message


func serve(meat: Meat) -> void:
	_field.scatter(meat, SCATTER_GAP)
	meat.mark_served()
	while _field.count() > GameRules.PLATE_DISPLAY_LIMIT:
		var oldest := _field.meats()[0]
		_field.remove_child(oldest)
		oldest.queue_free()
	_message.visible = false


func count() -> int:
	return _field.count()


func clear() -> void:
	_field.clear()
	_message.visible = true
