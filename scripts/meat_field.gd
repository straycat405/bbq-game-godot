class_name MeatField
extends Control

## An area meats sit in at free positions rather than in a grid. Positions are
## kept as a ratio of the field, so a resize moves everything with it.

const EDGE_INSET := 0.05
const SCATTER_TRIES := 24

## How much of a meat has to stay inside the field. 0.5 keeps every piece fully
## inside, which is what a grill needs; a plate looks better letting them hang
## over the rim a little.
@export var inset_ratio := 0.5


func meats() -> Array[Meat]:
	var found: Array[Meat] = []
	for child in get_children():
		if child is Meat:
			found.append(child)
	return found


func count() -> int:
	return meats().size()


func clear() -> void:
	for meat in meats():
		remove_child(meat)
		meat.queue_free()


## Puts a meat down where it was dropped, nudged inside the field and away from
## whatever is already there.
func drop_at(meat: Meat, local_center: Vector2, min_gap: float) -> void:
	if meat.get_parent() != self:
		meat.reparent(self)
	meat.field_ratio = _to_ratio(_settle(local_center, min_gap, meat))
	_apply(meat)


## Drops a meat somewhere free-looking, for trays and plates where the player
## does not choose the spot.
func scatter(meat: Meat, min_gap: float) -> void:
	if meat.get_parent() != self:
		meat.reparent(self)
	var best := _random_point()
	var best_clearance := -INF
	for i in SCATTER_TRIES:
		var candidate := _random_point()
		var clearance := _clearance(candidate, meat)
		if clearance >= min_gap:
			best = candidate
			best_clearance = clearance
			break
		if clearance > best_clearance:
			best = candidate
			best_clearance = clearance
	meat.field_ratio = _to_ratio(best)
	_apply(meat)


func refresh() -> void:
	for meat in meats():
		_apply(meat)


func _ready() -> void:
	resized.connect(refresh)


func _apply(meat: Meat) -> void:
	meat.size = Meat.BASE_SIZE
	meat.pivot_offset = Meat.BASE_SIZE * 0.5
	meat.position = _from_ratio(meat.field_ratio) - Meat.BASE_SIZE * 0.5


func _random_point() -> Vector2:
	var area := _usable_rect()
	return Vector2(
		randf_range(area.position.x, area.end.x),
		randf_range(area.position.y, area.end.y),
	)


## Pushes a point away from the meats already down, then back inside the field.
func _settle(point: Vector2, min_gap: float, ignore: Meat) -> Vector2:
	var settled := _clamp_point(point)
	if min_gap <= 0.0:
		return settled
	for i in SCATTER_TRIES:
		var crowder := _nearest(settled, ignore)
		if crowder == null:
			break
		var center := _from_ratio(crowder.field_ratio)
		var gap := center.distance_to(settled)
		if gap >= min_gap:
			break
		var away := settled - center
		if away.length() < 0.001:
			away = Vector2.from_angle(randf() * TAU)
		settled = _clamp_point(settled + away.normalized() * (min_gap - gap))
	return settled


func _clearance(point: Vector2, ignore: Meat) -> float:
	var nearest := _nearest(point, ignore)
	if nearest == null:
		return INF
	return _from_ratio(nearest.field_ratio).distance_to(point)


func _nearest(point: Vector2, ignore: Meat) -> Meat:
	var best: Meat = null
	var best_distance := INF
	for meat in meats():
		if meat == ignore:
			continue
		var distance := _from_ratio(meat.field_ratio).distance_to(point)
		if distance < best_distance:
			best = meat
			best_distance = distance
	return best


func _usable_rect() -> Rect2:
	var inset := Meat.BASE_SIZE * inset_ratio + size * EDGE_INSET
	var area := Rect2(inset, size - inset * 2.0)
	# A field too small for the inset still needs a point to aim at.
	if area.size.x <= 0.0 or area.size.y <= 0.0:
		return Rect2(size * 0.5, Vector2.ZERO)
	return area


func _clamp_point(point: Vector2) -> Vector2:
	var area := _usable_rect()
	return Vector2(
		clampf(point.x, area.position.x, area.end.x),
		clampf(point.y, area.position.y, area.end.y),
	)


func _to_ratio(point: Vector2) -> Vector2:
	return Vector2(point.x / maxf(size.x, 1.0), point.y / maxf(size.y, 1.0))


func _from_ratio(ratio: Vector2) -> Vector2:
	return Vector2(ratio.x * size.x, ratio.y * size.y)
