extends SceneTree


var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var meat_scene := load("res://scenes/meat.tscn") as PackedScene
	var standalone_meat := meat_scene.instantiate()
	_expect(standalone_meat is Meat, "meat.tscn instantiates a Meat")
	standalone_meat.free()

	var main_scene := load("res://scenes/main.tscn") as PackedScene
	var main := main_scene.instantiate()
	root.add_child(main)
	await process_frame

	var start_button := main.get_node("SafeArea/Layout/Footer/StartButton") as Button
	var tray := main.get_node("SafeArea/Layout/Board/TrayStation/Content/Tray")
	var grill_zone := main.get_node("SafeArea/Layout/Board/GrillZone/Grill/Inset/Surface") as DropZone
	var meat_slot := main.get_node("SafeArea/Layout/Board/GrillZone/Grill/Inset/Surface/SurfaceLayout/MeatSlot")
	var plate_zone := main.get_node("SafeArea/Layout/Board/PlateStation/Content/Plate") as DropZone
	var plate_layout := main.get_node("SafeArea/Layout/Board/PlateStation/Content/Plate/PlateLayout")
	var grill_hint := main.get_node("SafeArea/Layout/Board/GrillZone/Grill/Inset/Surface/SurfaceLayout/Hint") as Label
	var plate_message := main.get_node("SafeArea/Layout/Board/PlateStation/Content/Plate/PlateLayout/Message") as Label
	var score_text := main.get_node("SafeArea/Layout/Header/Stats/Score/Text") as Label
	var status_text := main.get_node("SafeArea/Layout/Footer/Status") as Label
	var instruction_text := main.get_node("SafeArea/Layout/Footer/Hint") as Label

	_expect(grill_zone != null, "grill surface is a drop zone")
	_expect(plate_zone != null, "plate is a drop zone")

	start_button.pressed.emit()
	var first_meat := main.meat as Meat
	_expect(first_meat != null, "start creates one meat")
	_expect_equal(first_meat.get_parent(), tray, "new meat starts in tray")
	_expect_equal(first_meat.state, Meat.STATE_TRAY, "new meat has tray state")
	_expect(start_button.disabled, "start button disables while running")
	_expect_equal(instruction_text.text, "트레이의 고기를 불판으로 드래그하세요", "start asks for a drag")

	_expect(not _drag(first_meat, plate_zone), "plate refuses raw tray meat")
	_expect_equal(first_meat.get_parent(), tray, "refused drop leaves meat in tray")

	_expect(_drag(first_meat, grill_zone), "grill accepts tray meat")
	_expect_equal(first_meat.get_parent(), meat_slot, "dropping on the grill moves meat to its slot")
	_expect_equal(first_meat.state, Meat.STATE_GRILL, "meat enters grill state")
	_expect(first_meat.is_processing(), "grilling meat processes cooking delta")
	_expect(not grill_hint.visible, "grill hint hides when occupied")
	_expect_equal(first_meat.mouse_filter, Control.MOUSE_FILTER_STOP, "drag end restores meat input")

	_send_click_release(first_meat)
	_expect_equal(first_meat.visible_face, Meat.FACE_B, "tap on the grill flips to visible face B")

	_expect(_drag(first_meat, grill_zone), "grill takes a meat dropped back onto itself")
	_expect_equal(first_meat.visible_face, Meat.FACE_A, "re-dropping on the grill flips instead of moving")
	_expect_equal(first_meat.get_parent(), meat_slot, "re-drop keeps meat on the grill")

	first_meat.cook_a = 42.0
	first_meat.cook_b = 66.0
	_expect(_drag(first_meat, plate_zone), "plate accepts grilled meat")
	_expect_equal(first_meat.get_parent(), plate_layout, "dropping on the plate serves the meat")
	_expect_equal(first_meat.state, Meat.STATE_SERVED, "served meat has served state")
	_expect(not first_meat.is_processing(), "served meat stops processing")
	_expect_equal(first_meat.mouse_filter, Control.MOUSE_FILTER_IGNORE, "served meat ignores input")
	_expect_equal(first_meat.begin_drag(), {}, "served meat cannot be dragged again")
	_expect_equal(main.score, 30, "perfect meat awards 30")
	_expect_equal(score_text.text, "점수  30", "score label updates")
	_expect(not start_button.disabled, "serve enables restart")
	_expect_equal(start_button.text, "다시 연습", "serve labels restart action")

	start_button.pressed.emit()
	var second_meat := main.meat as Meat
	_expect(second_meat != first_meat, "restart creates a fresh meat")
	_expect_equal(first_meat.get_parent(), null, "restart immediately detaches previous served meat")
	_expect_equal(second_meat.get_parent(), tray, "restart places fresh meat in tray")
	_expect_equal(_count_meats(main), 1, "restart leaves exactly one attached meat")
	_expect_equal(main.score, 0, "restart resets score")
	_expect_equal(score_text.text, "점수  0", "restart resets score label")
	_expect(grill_hint.visible, "restart restores grill hint")
	_expect(plate_message.visible, "restart restores plate message")
	_expect_equal(status_text.text, "트레이의 생고기가 준비됐어요", "restart resets status")
	_expect_equal(instruction_text.text, "트레이의 고기를 불판으로 드래그하세요", "restart resets instructions")
	_expect(instruction_text.visible, "running instructions stay visible")
	_expect(start_button.disabled, "restart disables button during new run")
	_expect_equal(start_button.text, "연습 중", "restart resets button text")

	main.queue_free()
	await process_frame
	if failures == 0:
		print("PASS: vertical slice scene integration tests")
	quit(failures)


## Mirrors what the viewport does for a pointer drag: pick the meat up, ask the
## zone whether it takes the payload, drop it there, then end the drag.
func _drag(meat: Meat, zone: DropZone) -> bool:
	var payload := meat.begin_drag()
	if payload.is_empty():
		return false
	if meat.mouse_filter != Control.MOUSE_FILTER_IGNORE:
		_fail("dragged meat must not block the zone under the pointer")
	var accepted := zone._can_drop_data(Vector2.ZERO, payload)
	if accepted:
		zone._drop_data(Vector2.ZERO, payload)
	meat.end_drag()
	return accepted


func _send_click_release(target: Meat) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = false
	target._gui_input(event)


func _count_meats(node: Node) -> int:
	var count := 1 if node is Meat else 0
	for child in node.get_children():
		count += _count_meats(child)
	return count


func _expect(condition: bool, label: String) -> void:
	if not condition:
		_fail(label)


func _expect_equal(actual: Variant, expected: Variant, label: String) -> void:
	if actual != expected:
		_fail("%s: expected %s, got %s" % [label, expected, actual])


func _fail(message: String) -> void:
	failures += 1
	push_error(message)
