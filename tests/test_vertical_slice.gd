extends SceneTree

## Covers a whole round: filling the tray, taking grill slots, scoring with
## combos, pausing, running the clock out, and restarting.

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

	var tray := main.tray as Tray
	var grill := main.grill as Grill
	var plate := main.plate as Plate
	var start_button := main.get_node("SafeArea/Layout/Footer/StartButton") as Button
	var pause_button := main.get_node("SafeArea/Layout/Footer/PauseButton") as Button
	var grill_hint := main.get_node("SafeArea/Layout/Board/GrillZone/Grill/Inset/Surface/Hint") as Label
	var score_text := main.get_node("SafeArea/Layout/Header/Stats/Score/Text") as Label
	var combo_text := main.get_node("SafeArea/Layout/Header/Stats/Combo/Text") as Label
	var timer_text := main.get_node("SafeArea/Layout/Header/Stats/Timer/Text") as Label
	var result_overlay := main.get_node("ResultOverlay") as Control
	var pause_overlay := main.get_node("PauseOverlay") as Control
	var heat_buttons := main.get_node("SafeArea/Layout/Board/GrillZone/Controls/Heat")

	_expect_equal(tray.count(), 0, "the tray stays empty before the first round")
	_expect(not result_overlay.visible, "no result overlay before the first round")
	_expect(pause_button.disabled, "pause is unavailable before the first round")

	start_button.pressed.emit()
	await process_frame
	_expect_equal(tray.count(), GameRules.TRAY_SIZE, "starting fills the tray with eight")
	_expect_equal(timer_text.text, "남은 시간  01:00", "the clock starts at a minute")
	_expect(start_button.disabled, "start is disabled during a round")
	_expect(not pause_button.disabled, "pause is available during a round")

	# --- tray to grill, and the tray tops itself back up -----------------
	var first := _tray_meat(tray, 0)
	_expect(_drag(first, grill), "the grill takes a raw meat")
	_expect_equal(first.state, Meat.STATE_GRILL, "a dropped meat starts grilling")
	_expect_equal(tray.count(), GameRules.TRAY_SIZE, "the tray refills after one is taken")
	_expect(not grill_hint.visible, "the grill hint hides once something is on it")
	_expect(_inside_field(first), "a dropped meat stays inside the grill")
	_expect_near(first.cook_rate, GameRules.COOK_RATE_NORMAL, "a placed meat takes the current heat")

	# --- heat selection reaches the meats already cooking -----------------
	(heat_buttons.get_child(2) as Button).pressed.emit()
	_expect_near(first.cook_rate, GameRules.COOK_RATE_HIGH, "changing heat re-rates cooking meat")
	(heat_buttons.get_child(0) as Button).pressed.emit()
	_expect_near(first.cook_rate, GameRules.COOK_RATE_LOW, "low heat reaches cooking meat too")
	(heat_buttons.get_child(1) as Button).pressed.emit()

	# --- the grill runs out of room --------------------------------------
	for i in GameRules.GRILL_SLOTS_WIDE - 1:
		_expect(_drag(_tray_meat(tray, 0), grill), "the grill takes meat %d" % (i + 2))
	_expect_equal(grill.meats().size(), GameRules.GRILL_SLOTS_WIDE, "the grill holds eight at once")
	_expect(not grill.has_room(), "a full grill reports no room")
	_expect(not _drag(_tray_meat(tray, 0), grill), "a full grill refuses another meat")
	_expect_equal(tray.count(), GameRules.TRAY_SIZE, "a refused drop leaves the tray full")

	# --- scoring, combo, and the plate ------------------------------------
	var cooking := grill.meats()
	_serve(cooking[0], 50.0, 50.0, plate)
	_expect_equal(main.score, 30, "the first perfect pays thirty")
	_expect_equal(main.combo, 1, "a perfect opens a combo")
	_expect_equal(score_text.text, "점수  30", "the score label follows the score")
	_expect_equal(combo_text.text, "콤보  1", "the combo label follows the combo")

	_serve(cooking[1], 50.0, 50.0, plate)
	_expect_equal(main.score, 63, "a second perfect adds the combo bonus")
	_expect_equal(main.combo, 2, "the combo keeps counting")

	_serve(cooking[2], 30.0, 30.0, plate)
	_expect_equal(main.score, 78, "a plain success pays fifteen")
	_expect_equal(main.combo, 0, "a plain success breaks the combo")

	_serve(cooking[3], 90.0, 20.0, plate)
	_expect_equal(main.score, 73, "a burnt meat costs five")
	_expect_equal(main.best_combo, 2, "the best combo of the round is kept")

	# --- the plate never grows without bound ------------------------------
	for i in 4:
		_serve(grill.meats()[0], 50.0, 50.0, plate)
	_expect_equal(plate.count(), GameRules.PLATE_DISPLAY_LIMIT, "the plate shows only its last six")
	_expect(grill.is_empty(), "the grill empties as meat is served")
	_expect(grill_hint.visible, "the hint comes back on an empty grill")

	# --- pause freezes both the clock and the cooking ----------------------
	var pausing := _tray_meat(tray, 0)
	_expect(_drag(pausing, grill), "the grill takes meat again after being emptied")
	pausing.cook_b = 10.0
	pause_button.pressed.emit()
	_expect(pause_overlay.visible, "pausing shows the overlay")
	var paused_time: float = main.time_left
	for i in 5:
		await process_frame
	_expect_near(pausing.cook_b, 10.0, "cooking does not advance while paused")
	_expect_near(main.time_left, paused_time, "the clock does not advance while paused")
	pause_button.pressed.emit()
	_expect(not pause_overlay.visible, "resuming hides the overlay")
	for i in 5:
		await process_frame
	_expect(pausing.cook_b > 10.0, "cooking resumes after the pause")
	_expect(main.time_left < paused_time, "the clock resumes after the pause")

	# --- running the clock out --------------------------------------------
	main.time_left = 0.01
	for i in 4:
		await process_frame
	_expect(not main.running, "the round ends when the clock runs out")
	_expect(result_overlay.visible, "the result overlay appears at the end")
	_expect_equal(timer_text.text, "남은 시간  00:00", "the clock reads zero at the end")
	_expect(pause_button.disabled, "pause is unavailable after the round")
	_expect(not start_button.disabled, "start comes back after the round")
	_expect(not pausing.is_processing(), "leftover meat stops cooking at the end")
	var ended_score: int = main.score
	for i in 3:
		await process_frame
	_expect_equal(main.score, ended_score, "nothing scores after time is up")

	# --- restarting clears the board ---------------------------------------
	(main.get_node("ResultOverlay/Panel/Content/Restart") as Button).pressed.emit()
	await process_frame
	_expect(not result_overlay.visible, "restarting hides the result overlay")
	_expect_equal(main.score, 0, "restarting resets the score")
	_expect_equal(main.combo, 0, "restarting resets the combo")
	# A frame of the new round has already elapsed by the time this is checked.
	_expect(main.time_left > GameRules.GAME_DURATION - 1.0, "restarting resets the clock")
	_expect(grill.is_empty(), "restarting clears the grill")
	_expect_equal(plate.count(), 0, "restarting clears the plate")
	_expect_equal(tray.count(), GameRules.TRAY_SIZE, "restarting refills the tray")
	_expect_equal(_count_meats(main), GameRules.TRAY_SIZE, "restarting leaves only the tray meats")

	# --- meat lands where it was dropped, not on a fixed spot --------------
	start_button.pressed.emit()
	await process_frame
	var near_point := Vector2(150, 140)
	var far_point := Vector2(330, 280)
	var near_meat := _tray_meat(tray, 0)
	_expect(_drag(near_meat, grill, near_point), "the grill takes a meat dropped at a chosen point")
	var far_meat := _tray_meat(tray, 0)
	_expect(_drag(far_meat, grill, far_point), "the grill takes a second meat elsewhere")
	_expect(_center(near_meat).distance_to(grill.global_position + near_point) < 1.0,
			"a meat lands exactly where it was dropped")
	_expect(_center(far_meat).distance_to(grill.global_position + far_point) < 1.0,
			"a second meat lands at its own drop point")
	_expect(_center(near_meat).distance_to(_center(far_meat)) > 200.0,
			"two drops keep the distance the player put between them")

	# --- a portrait window cuts the grill down to four slots ---------------
	start_button.pressed.emit()
	await process_frame
	root.size = Vector2i(720, 1080)
	await process_frame
	await process_frame
	_expect(main.is_compact(), "a portrait window counts as compact")
	var placed := 0
	while placed < GameRules.GRILL_SLOTS_WIDE and _drag(_tray_meat(tray, 0), grill):
		placed += 1
	_expect_equal(placed, GameRules.GRILL_SLOTS_COMPACT, "a portrait window limits the grill to four")
	for meat in grill.meats():
		_expect(_inside_field(meat), "a portrait grill keeps its meat inside too")
	root.size = Vector2i(1280, 720)
	await process_frame
	_expect(not main.is_compact(), "a landscape window counts as wide again")

	main.queue_free()
	await process_frame
	if failures == 0:
		print("PASS: full round integration tests")
	quit(failures)


func _tray_meat(tray: Tray, index: int) -> Meat:
	return tray.meats()[index]


func _serve(meat: Meat, cook_a: float, cook_b: float, plate: Plate) -> void:
	meat.cook_a = cook_a
	meat.cook_b = cook_b
	if not _drag(meat, plate):
		_fail("the plate refused a grilled meat")


## Meats are tilted and scaled about their pivot, so their visual centre is not
## the corner of a global rect.
func _center(control: Control) -> Vector2:
	return control.get_global_transform() * (control.size * 0.5)


## True when a meat sits fully inside the field it was placed in.
func _inside_field(meat: Meat) -> bool:
	var field := meat.get_parent() as Control
	var bounds := Rect2(Vector2.ZERO, field.size).grow(1.0)
	return bounds.encloses(Rect2(meat.position, meat.size))


## Mirrors what the viewport does for a pointer drag: pick the meat up, ask the
## zone whether it takes the payload, drop it there, then end the drag.
func _drag(meat: Meat, zone: DropZone, at := Vector2.ZERO) -> bool:
	var payload := meat.begin_drag()
	if payload.is_empty():
		return false
	var accepted := zone._can_drop_data(at, payload)
	if accepted:
		zone._drop_data(at, payload)
	meat.end_drag()
	return accepted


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


func _expect_near(actual: float, expected: float, label: String) -> void:
	if not is_equal_approx(actual, expected):
		_fail("%s: expected %.4f, got %.4f" % [label, expected, actual])


func _fail(message: String) -> void:
	failures += 1
	push_error(message)
