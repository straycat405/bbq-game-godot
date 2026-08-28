class_name Tray
extends Control

## Keeps a full plate of raw meat, topping it back up whenever one is taken.
## Pieces are scattered rather than lined up, so the plate reads as a heap.

const SCATTER_GAP := Meat.BASE_SIZE.x * 0.55

signal meat_spawned(meat)

@export var meat_scene: PackedScene

@onready var _field: MeatField = $Field

var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()


func refill() -> void:
	while _field.count() < GameRules.TRAY_SIZE:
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
