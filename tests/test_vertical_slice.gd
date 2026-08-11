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
	var meat_slot := main.get_node("SafeArea/Layout/Board/GrillZone/Grill/Inset/Surface/SurfaceLayout/MeatSlot")
	var plate_layout := main.get_node("SafeArea/Layout/Board/PlateStation/Content/Plate/PlateLayout")
	var grill_hint := main.get_node("SafeArea/Layout/Board/GrillZone/Grill/Inset/Surface/SurfaceLayout/Hint") as Label
	var plate_message := main.get_node("SafeArea/Layout/Board/PlateStation/Content/Plate/PlateLayout/Message") as Label
	var score_text := main.get_node("SafeArea/Layout/Header/Stats/Score/Text") as Label
	var status_text := main.get_node("SafeArea/Layout/Footer/Status") as Label
	var instruction_text := main.get_node("SafeArea/Layout/Footer/Hint") as Label

	start_button.pressed.emit()
	var first_meat := main.meat as Meat
	_expect(first_meat != null, "start creates one meat")
	_expect_equal(first_meat.get_parent(), tray, "new meat starts in tray")
	_expect_equal(first_meat.state, Meat.STATE_TRAY, "new meat has tray state")
	_expect(start_button.disabled, "start button disables while running")

	_send_mouse_button(first_meat, MOUSE_BUTTON_RIGHT)
	_expect_equal(first_meat.get_parent(), meat_slot, "secondary input moves meat to dedicated grill slot")
	_expect_equal(first_meat.state, Meat.STATE_GRILL, "meat enters grill state")
	_expect(first_meat.is_processing(), "grilling meat processes cooking delta")
	_expect(not grill_hint.visible, "grill hint hides when occupied")

	_send_mouse_button(first_meat, MOUSE_BUTTON_LEFT)
	_expect_equal(first_meat.visible_face, Meat.FACE_B, "primary input flips to visible face B")
	first_meat.cook_a = 42.0
	first_meat.cook_b = 66.0
	_send_mouse_button(first_meat, MOUSE_BUTTON_RIGHT)
	_expect_equal(first_meat.get_parent(), plate_layout, "secondary input serves grilled meat")
	_expect_equal(first_meat.state, Meat.STATE_SERVED, "served meat has served state")
	_expect(not first_meat.is_processing(), "served meat stops processing")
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
	_expect_equal(instruction_text.text, "트레이 고기를 우클릭해 불판에 올리세요", "restart resets instructions")
	_expect(instruction_text.visible, "running instructions stay visible")
	_expect(start_button.disabled, "restart disables button during new run")
	_expect_equal(start_button.text, "연습 중", "restart resets button text")

	main.queue_free()
	await process_frame
	if failures == 0:
		print("PASS: vertical slice scene integration tests")
	quit(failures)


func _send_mouse_button(target: Meat, button: MouseButton) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = button
	event.pressed = true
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
