class_name Tray
extends Control

## Holds a plate of raw meat. The pile shrinks as the player works through it
## and is restocked only once the last piece is gone, so the tray reads as a
## real plate rather than a dispenser. Pieces are scattered rather than lined
## up, so the plate reads as a heap.

const SCATTER_GAP := Meat.BASE_SIZE.x * 0.55

signal meat_spawned(meat)

@export var meat_scene: PackedScene

@onready var _field: MeatField = $Field

var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()


## Brings out a whole new plate, but only once the last piece has been taken.
func refill() -> void:
	if _field.count() > 0:
		return
	for i in GameRules.TRAY_SIZE:
		var meat := meat_scene.instantiate() as Meat
		_field.add_child(meat)
		meat.randomize_look(_rng)
		_field.scatter(meat, SCATTER_GAP)
		meat_spawned.emit(meat)


func clear() -> void:
	_field.clear()


func count() -> int:
	return _field.count()


func meats() -> Array[Meat]:
	return _field.meats()
