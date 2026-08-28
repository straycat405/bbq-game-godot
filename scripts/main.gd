extends Control


const TRAY_INSTRUCTION := "트레이의 고기를 불판으로 드래그하세요"
const GRILL_INSTRUCTION := "탭/클릭: 뒤집기 · 완성 접시로 드래그: 담기"
const IDLE_INSTRUCTION := "게임을 시작하면 고기를 구울 수 있어요"

@onready var tray: Tray = $SafeArea/Layout/Board/TrayStation/Content/TrayFrame/Tray
@onready var grill: Grill = $SafeArea/Layout/Board/GrillZone/Grill/Inset/Surface
@onready var grill_hint: Label = $SafeArea/Layout/Board/GrillZone/Grill/Inset/Surface/Hint
@onready var plate: Plate = $SafeArea/Layout/Board/PlateStation/Content/PlateFrame/Plate
@onready var heat_buttons: HBoxContainer = $SafeArea/Layout/Board/GrillZone/Controls/Heat
@onready var score_text: Label = $SafeArea/Layout/Header/Stats/Score/Text
@onready var combo_text: Label = $SafeArea/Layout/Header/Stats/Combo/Text
@onready var timer_text: Label = $SafeArea/Layout/Header/Stats/Timer/Text
@onready var status_text: Label = $SafeArea/Layout/Footer/Status
@onready var instruction_text: Label = $SafeArea/Layout/Footer/Hint
@onready var pause_button: Button = $SafeArea/Layout/Footer/PauseButton
@onready var start_button: Button = $SafeArea/Layout/Footer/StartButton
@onready var pause_overlay: Control = $PauseOverlay
@onready var result_overlay: Control = $ResultOverlay
@onready var result_score: Label = $ResultOverlay/Panel/Content/Score
@onready var result_detail: Label = $ResultOverlay/Panel/Content/Detail
@onready var result_button: Button = $ResultOverlay/Panel/Content/Restart
@onready var resume_button: Button = $PauseOverlay/Panel/Content/Resume

var score := 0
var combo := 0
var best_combo := 0
var time_left := GameRules.GAME_DURATION
var running := false
var heat := GameRules.Heat.MEDIUM
var perfect_count := 0
var success_count := 0
var failed_count := 0


func _ready() -> void:
	get_viewport().size_changed.connect(_update_for_viewport)
	tray.meat_spawned.connect(_on_meat_spawned)
	grill.meat_dropped.connect(_on_grill_drop)
	plate.meat_dropped.connect(_on_plate_drop)
	start_button.pressed.connect(_start_game)
	result_button.pressed.connect(_start_game)
	pause_button.pressed.connect(_toggle_pause)
	resume_button.pressed.connect(_toggle_pause)
	for index in heat_buttons.get_child_count():
		var button := heat_buttons.get_child(index) as Button
		button.pressed.connect(_select_heat.bind(index))
	_select_heat(heat)
	_update_for_viewport()
	_reset_board()


func _process(delta: float) -> void:
	if not running or get_tree().paused:
		return
	time_left = maxf(time_left - delta, 0.0)
	_update_stats()
	if time_left <= 0.0:
		_finish_game()


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("pause_game"):
		return
	if running:
		_toggle_pause()
	get_viewport().set_input_as_handled()


func _reset_board() -> void:
	running = false
	score = 0
	combo = 0
	best_combo = 0
	perfect_count = 0
	success_count = 0
	failed_count = 0
	time_left = GameRules.GAME_DURATION
	grill.clear()
	plate.clear()
	tray.clear()
	grill_hint.visible = true
	pause_button.disabled = true
	start_button.disabled = false
	start_button.text = "게임 시작"
	status_text.text = "준비 완료!"
	instruction_text.text = IDLE_INSTRUCTION
	_update_stats()


func _start_game() -> void:
	if get_tree().paused:
		_toggle_pause()
	_reset_board()
	result_overlay.visible = false
	running = true
	tray.refill()
	pause_button.disabled = false
	start_button.disabled = true
	start_button.text = "굽는 중"
	status_text.text = "트레이의 생고기가 준비됐어요"
	instruction_text.text = TRAY_INSTRUCTION
	_update_instruction_visibility()


func _finish_game() -> void:
	running = false
	time_left = 0.0
	grill.freeze()
	pause_button.disabled = true
	start_button.disabled = false
	start_button.text = "다시 시작"
	status_text.text = "시간 종료!"
	instruction_text.text = "결과를 확인하고 다시 시작하세요"
	result_score.text = "총점  %d" % score
	result_detail.text = "완벽 %d · 성공 %d · 실패 %d\n최고 콤보 %d" % [
		perfect_count, success_count, failed_count, best_combo,
	]
	result_overlay.visible = true
	_update_stats()


func _toggle_pause() -> void:
	var paused := not get_tree().paused
	get_tree().paused = paused
	pause_overlay.visible = paused
	pause_button.text = "재개" if paused else "일시정지"


func _on_meat_spawned(meat: Meat) -> void:
	meat.action_requested.connect(_on_meat_action.bind(meat))


func _on_meat_action(action: StringName, meat: Meat) -> void:
	if running and action == &"flip":
		meat.flip()


func _on_grill_drop(meat: Meat, at_position: Vector2) -> void:
	if not running:
		return
	if meat.state == Meat.STATE_GRILL:
		# A drag across the grill rearranges the board, while a drop that never
		# really travelled is a flip tap that drifted, so it still flips.
		if meat.drag_was_tap():
			meat.flip()
		else:
			grill.move(meat, at_position)
		return
	if meat.state != Meat.STATE_TRAY:
		return
	if not grill.place(meat, at_position):
		status_text.text = "불판이 가득 찼어요"
		return
	tray.refill()
	grill_hint.visible = false
	status_text.text = "아래쪽 B면이 %s로 익고 있어요" % GameRules.heat_name(heat)
	instruction_text.text = GRILL_INSTRUCTION


func _on_plate_drop(meat: Meat, _at_position: Vector2) -> void:
	if not running or meat.state != Meat.STATE_GRILL:
		return
	var result := GameRules.judge(meat.cook_a, meat.cook_b)
	var points := GameRules.points_for(result, combo)
	score = GameRules.apply_points(score, points)
	combo = GameRules.next_combo(result, combo)
	best_combo = maxi(best_combo, combo)
	match result:
		GameRules.Result.PERFECT:
			perfect_count += 1
		GameRules.Result.SUCCESS:
			success_count += 1
		_:
			failed_count += 1
	status_text.text = GameRules.result_message(result, meat.cook_a, meat.cook_b, points, combo)
	plate.serve(meat)
	grill_hint.visible = grill.is_empty()
	_update_stats()


func _select_heat(value: GameRules.Heat) -> void:
	heat = value
	grill.set_cook_rate(GameRules.cook_rate(heat))
	for index in heat_buttons.get_child_count():
		var button := heat_buttons.get_child(index) as Button
		button.button_pressed = index == int(heat)


func _update_stats() -> void:
	score_text.text = "점수  %d" % score
	combo_text.text = "콤보  %d" % combo
	timer_text.text = "남은 시간  %s" % GameRules.format_time(time_left)


func _update_for_viewport() -> void:
	var compact := is_compact()
	$SafeArea/Layout/Header/Subtitle.visible = not compact
	grill.set_capacity(GameRules.GRILL_SLOTS_COMPACT if compact else GameRules.GRILL_SLOTS_WIDE)
	_update_instruction_visibility()


## `canvas_items` stretch with an expanding aspect keeps the logical viewport at
## the base width whatever the window does, so only the shape of the viewport
## tells a phone-ish screen from a desktop one. Phase 5 does the real portrait
## layout; this only decides how much board fits.
func is_compact() -> bool:
	var view := get_viewport_rect().size
	return view.x / maxf(view.y, 1.0) < 1.15


func _update_instruction_visibility() -> void:
	instruction_text.visible = running or not is_compact()
