class_name Tray
extends Control

## Keeps a full tray of raw meat, topping it back up whenever one is taken.

signal meat_spawned(meat)

@export var meat_scene: PackedScene

@onready var _slots: GridContainer = $Slots


func refill() -> void:
	while _slots.get_child_count() < GameRules.TRAY_SIZE:
		var meat := meat_scene.instantiate() as Meat
		_slots.add_child(meat)
		meat_spawned.emit(meat)


func clear() -> void:
	for child in _slots.get_children():
		_slots.remove_child(child)
		child.queue_free()


func count() -> int:
	return _slots.get_child_count()
