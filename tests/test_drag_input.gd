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

	start_button.pressed.emit()
	await process_frame
	# The last child is drawn last, so it is the piece a pointer actually hits.
	var meat := _top_tray_meat(tray)
	var tray_field := meat.get_parent()

	await _drag_pointer(_center(meat), _center(plate))
	_expect_equal(meat.get_parent(), tray_field, "the plate refuses a raw meat dragged straight from the tray")
	_expect_equal(meat.state, Meat.STATE_TRAY, "a refused drop leaves the meat raw")

	await _drag_pointer(_center(meat), _center(grill))
	_expect_equal(meat.state, Meat.STATE_GRILL, "pointer drag moves tray meat onto the grill")
	_expect_equal(grill.meats().size(), 1, "the grill holds the dropped meat")
	_expect_equal(meat.mouse_filter, Control.MOUSE_FILTER_STOP, "meat takes input again after the drop")
	_expect_equal(tray.count(), GameRules.TRAY_SIZE - 1, "the tray keeps the pieces still on it")

	var grill_field := meat.get_parent()
	await _click_pointer(_center(meat))
	_expect_equal(meat.visible_face, Meat.FACE_B, "a click that never moves flips instead of dragging")

	await _drag_pointer(_center(meat), _center(meat))
	_expect_equal(meat.visible_face, Meat.FACE_A, "a drag that never travels flips instead of moving")
	_expect_equal(meat.get_parent(), grill_field, "flipping by re-drop keeps the meat on the grill")

	# A drag with real pointer travel rearranges the grill instead of flipping.
	# Only the flip can be checked here: a headless run carries no drop position,
	# so where the meat lands is covered by the full round test.
	var face_before := meat.visible_face
	await _drag_pointer(_center(meat), _center(grill) + Vector2(-120, 80))
	_expect_equal(meat.visible_face, face_before, "a drag across the grill moves rather than flips")
	_expect_equal(meat.get_parent(), grill_field, "a moved meat is still on the grill")
	_expect_equal(grill.meats().size(), 1, "moving a meat does not add or lose one")

	# Mid-band values, so the frames the drag itself takes cannot cook the meat
	# out of the perfect range before it lands on the plate.
	meat.cook_a = 50.0
	meat.cook_b = 50.0
	await _drag_pointer(_center(meat), _center(plate))
	_expect_equal(plate.count(), 1, "pointer drag serves the meat onto the plate")
	_expect_equal(meat.state, Meat.STATE_SERVED, "served meat reaches the served state")
	_expect_equal(main.score, 30, "perfect meat awards 30 through the pointer path")

	await _drag_pointer(_center(meat), _center(grill))
	_expect_equal(plate.count(), 1, "a served meat cannot be dragged back off the plate")
	_expect_equal(meat.state, Meat.STATE_SERVED, "a served meat stays served")

	# A second meat proves the slot search keeps finding free room.
	var second := _top_tray_meat(tray)
	await _drag_pointer(_center(second), _center(grill))
	_expect_equal(second.state, Meat.STATE_GRILL, "a second pointer drag finds another free slot")
	_expect_equal(grill.meats().size(), 1, "the second meat is the only one left cooking")

	# Where exactly a pointer drop lands is checked in the full round test: a
	# headless run never dispatches the drag-over position these events would
	# carry on a real display, so only the outcome is observable here.
	var third := _top_tray_meat(tray)
	await _drag_pointer(_center(third), _center(grill) + Vector2(150, 60))
	_expect_equal(third.state, Meat.STATE_GRILL, "a third pointer drag reaches the grill too")
	_expect_equal(grill.meats().size(), 2, "both remaining meats stay on the grill")

	main.queue_free()
	await process_frame
	if failures == 0:
		print("PASS: pointer drag integration tests")
	quit(failures)


func _top_tray_meat(tray: Tray) -> Meat:
	var pile := tray.meats()
	return pile[pile.size() - 1]


## Meats are tilted and scaled about their pivot, so their visual centre is not
## the corner of a global rect.
func _center(control: Control) -> Vector2:
	return control.get_global_transform() * (control.size * 0.5)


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


func _expect(condition: bool, label: String) -> void:
	if not condition:
		failures += 1
		push_error(label)


func _expect_equal(actual: Variant, expected: Variant, label: String) -> void:
	if actual != expected:
		failures += 1
		push_error("%s: expected %s, got %s" % [label, expected, actual])
