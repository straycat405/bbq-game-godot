extends Control


const MEAT_SCENE := preload("res://scenes/meat.tscn")
const TRAY_INSTRUCTION := "트레이의 고기를 불판으로 드래그하세요"
const GRILL_INSTRUCTION := "탭 또는 클릭: 뒤집기 · 완성 접시로 드래그: 담기"
const DONE_INSTRUCTION := "한 점 굽기 완료 · 게임 전체 규칙은 다음 단계에서 확장됩니다"

@onready var tray: PanelContainer = $SafeArea/Layout/Board/TrayStation/Content/Tray
@onready var grill_zone: DropZone = $SafeArea/Layout/Board/GrillZone/Grill/Inset/Surface
@onready var grill_meat_slot: CenterContainer = $SafeArea/Layout/Board/GrillZone/Grill/Inset/Surface/SurfaceLayout/MeatSlot
@onready var grill_hint: Label = $SafeArea/Layout/Board/GrillZone/Grill/Inset/Surface/SurfaceLayout/Hint
@onready var plate_zone: DropZone = $SafeArea/Layout/Board/PlateStation/Content/Plate
@onready var plate_layout: VBoxContainer = $SafeArea/Layout/Board/PlateStation/Content/Plate/PlateLayout
@onready var plate_message: Label = $SafeArea/Layout/Board/PlateStation/Content/Plate/PlateLayout/Message
@onready var score_text: Label = $SafeArea/Layout/Header/Stats/Score/Text
@onready var timer_text: Label = $SafeArea/Layout/Header/Stats/Timer/Text
@onready var status_text: Label = $SafeArea/Layout/Footer/Status
@onready var instruction_text: Label = $SafeArea/Layout/Footer/Hint
@onready var start_button: Button = $SafeArea/Layout/Footer/StartButton

var score := 0
var meat: Meat
var running := false


func _ready() -> void:
	# Portrait/mobile board rearrangement belongs to phase 5.
	get_viewport().size_changed.connect(_update_compact_copy_visibility)
	start_button.pressed.connect(_start_game)
	grill_zone.meat_dropped.connect(_on_grill_drop)
	plate_zone.meat_dropped.connect(_on_plate_drop)
	start_button.disabled = false
	start_button.tooltip_text = "한 점 굽기 연습을 시작합니다."
	timer_text.text = "연습 모드"
	_update_compact_copy_visibility()


func _start_game() -> void:
	if running:
		return
	_remove_current_meat()
	running = true
	score = 0
	_update_score()
	grill_hint.visible = true
	plate_message.visible = true
	start_button.disabled = true
	start_button.text = "연습 중"
	status_text.text = "트레이의 생고기가 준비됐어요"
	instruction_text.text = TRAY_INSTRUCTION
	_spawn_meat()
	_update_instruction_visibility()


func _remove_current_meat() -> void:
	if meat == null or not is_instance_valid(meat):
		meat = null
		return
	var previous_meat := meat
	meat = null
	if previous_meat.get_parent() != null:
		previous_meat.get_parent().remove_child(previous_meat)
	previous_meat.queue_free()


func _spawn_meat() -> void:
	meat = MEAT_SCENE.instantiate()
	meat.action_requested.connect(_on_meat_action)
	tray.add_child(meat)


func _on_meat_action(action: StringName) -> void:
	if action == &"flip":
		_flip_meat()


func _on_grill_drop(dropped: Meat) -> void:
	if not _is_active_meat(dropped):
		return
	if dropped.state == Meat.STATE_TRAY:
		_move_meat_to_grill()
	elif dropped.state == Meat.STATE_GRILL:
		# Dropping back on the grill recovers a flip tap that drifted into a drag.
		_flip_meat()


func _on_plate_drop(dropped: Meat) -> void:
	if not _is_active_meat(dropped):
		return
	if dropped.state == Meat.STATE_GRILL:
		_serve_meat()


func _is_active_meat(candidate: Meat) -> bool:
	return running and meat != null and candidate == meat


func _flip_meat() -> void:
	if not _is_active_meat(meat) or meat.state != Meat.STATE_GRILL:
		return
	meat.flip()
	status_text.text = "뒤집기! 반대 면을 굽는 중"


func _move_meat_to_grill() -> void:
	meat.reparent(grill_meat_slot)
	meat.place_on_grill()
	grill_hint.visible = false
	status_text.text = "아래쪽 B면이 보통 불로 익고 있어요"
	instruction_text.text = GRILL_INSTRUCTION


func _serve_meat() -> void:
	var result := GameRules.judge(meat.cook_a, meat.cook_b)
	var points := GameRules.points_for(result)
	score = GameRules.apply_points(score, points)
	_update_score()
	meat.reparent(plate_layout)
	meat.mark_served()
	plate_layout.move_child(meat, 0)
	plate_message.visible = false
	status_text.text = GameRules.result_message(result, meat.cook_a, meat.cook_b)
	instruction_text.text = DONE_INSTRUCTION
	running = false
	start_button.disabled = false
	start_button.text = "다시 연습"
	_update_instruction_visibility()


func _update_score() -> void:
	score_text.text = "점수  %d" % score


func _update_compact_copy_visibility() -> void:
	var compact := get_viewport_rect().size.x < 900.0
	$SafeArea/Layout/Header/Subtitle.visible = not compact
	_update_instruction_visibility()


func _update_instruction_visibility() -> void:
	instruction_text.visible = running or get_viewport_rect().size.x >= 900.0
