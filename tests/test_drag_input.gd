extends SceneTree

## Drives the real viewport drag pipeline with pointer events, so the drop
## target search itself stays covered and not just the zone callbacks.
##
## Touch is not simulated here: it reaches these same handlers through
## `pointing/emulate_mouse_from_touch`, and a headless run has no DisplayServer
## to dispatch `Input.parse_input_event`, so touch stays a manual check.

var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	# Headless opens a square viewport, which the board reads as a phone-shaped
	# screen, so pin the window to the project's own landscape base size.
	root.size = Vector2i(1280, 720)
	var main := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await process_frame
	await process_frame

	var start_button := main.get_node("SafeArea/Layout/Footer/StartButton") as Button
	var tray := main.tray as Tray
	var grill := main.grill as Grill
	var plate := main.plate as Plate
	var served := main.get_node("SafeArea/Layout/Board/PlateStation/Content/Plate/PlateLayout/Served")

	start_button.pressed.emit()
	await process_frame
	var meat := tray.get_node("Slots").get_child(0) as Meat
	var tray_slots := meat.get_parent()

	await _drag_pointer(_center(meat), _center(plate))
	_expect_equal(meat.get_parent(), tray_slots, "the plate refuses a raw meat dragged straight from the tray")
	_expect_equal(meat.state, Meat.STATE_TRAY, "a refused drop leaves the meat raw")

	await _drag_pointer(_center(meat), _center(grill))
	_expect_equal(meat.state, Meat.STATE_GRILL, "pointer drag moves tray meat onto the grill")
	_expect_equal(grill.meats().size(), 1, "the grill holds the dropped meat in a slot")
	_expect_equal(meat.mouse_filter, Control.MOUSE_FILTER_STOP, "meat takes input again after the drop")
	_expect_equal(meat.modulate, Color(1, 1, 1, 1), "meat is fully opaque again after the drop")
	_expect_equal(tray.count(), GameRules.TRAY_SIZE, "the tray refills behind the dragged meat")

	var slot_holder := meat.get_parent()
	await _click_pointer(_center(meat))
	_expect_equal(meat.visible_face, Meat.FACE_B, "a click that never moves flips instead of dragging")

	await _drag_pointer(_center(meat), _center(meat))
	_expect_equal(meat.visible_face, Meat.FACE_A, "a drag that ends back on the grill flips too")
	_expect_equal(meat.get_parent(), slot_holder, "flipping by re-drop keeps the meat in its slot")

	# Mid-band values, so the frames the drag itself takes cannot cook the meat
	# out of the perfect range before it lands on the plate.
	meat.cook_a = 50.0
	meat.cook_b = 50.0
	await _drag_pointer(_center(meat), _center(plate))
	_expect_equal(meat.get_parent(), served, "pointer drag serves the meat onto the plate")
	_expect_equal(meat.state, Meat.STATE_SERVED, "served meat reaches the served state")
	_expect_equal(main.score, 30, "perfect meat awards 30 through the pointer path")

	await _drag_pointer(_center(meat), _center(grill))
	_expect_equal(meat.get_parent(), served, "a served meat cannot be dragged back off the plate")

	# A second meat proves the slot search keeps finding free room.
	var second := tray.get_node("Slots").get_child(0) as Meat
	await _drag_pointer(_center(second), _center(grill))
	_expect_equal(second.state, Meat.STATE_GRILL, "a second pointer drag finds another free slot")
	_expect_equal(grill.meats().size(), 1, "the second meat is the only one left cooking")

	main.queue_free()
	await process_frame
	if failures == 0:
		print("PASS: pointer drag integration tests")
	quit(failures)


func _center(control: Control) -> Vector2:
	return control.get_global_rect().get_center()


func _drag_pointer(from: Vector2, to: Vector2) -> void:
	_push_button(from, true)
	await process_frame
	var steps := 8
	var previous := from
	for i in range(1, steps + 1):
		var point := from.lerp(to, float(i) / float(steps))
		_push_motion(point, point - previous)
		previous = point
		await process_frame
	_push_button(to, false)
	await process_frame
	await process_frame


func _click_pointer(at: Vector2) -> void:
	_push_button(at, true)
	await process_frame
	_push_button(at, false)
	await process_frame


func _push_button(at: Vector2, pressed: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = pressed
	event.position = at
	event.global_position = at
	event.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
	root.push_input(event, true)


func _push_motion(at: Vector2, relative: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.position = at
	event.global_position = at
	event.relative = relative
	event.button_mask = MOUSE_BUTTON_MASK_LEFT
	root.push_input(event, true)


func _expect_equal(actual: Variant, expected: Variant, label: String) -> void:
	if actual != expected:
		failures += 1
		push_error("%s: expected %s, got %s" % [label, expected, actual])
