class_name GameRules
extends RefCounted


const GAME_DURATION := 60.0
const TRAY_SIZE := 8
const GRILL_SLOTS_WIDE := 8
const GRILL_SLOTS_COMPACT := 4
const PLATE_DISPLAY_LIMIT := 6

const COOK_RATE_LOW := 1.6
const COOK_RATE_NORMAL := 2.7
const COOK_RATE_HIGH := 4.1

const RAW_FRAME_LIMIT := 16.0
const PERFECT_MIN := 42.0
const PERFECT_MAX := 66.0
const SUCCESS_MIN := 28.0
const SUCCESS_MAX := 80.0

const PERFECT_POINTS := 30
const PERFECT_COMBO_BONUS := 3
const SUCCESS_POINTS := 15
const FAILURE_POINTS := -5


enum Heat {
	LOW,
	MEDIUM,
	HIGH,
}


enum Result {
	FAILED,
	SUCCESS,
	PERFECT,
}


static func cook_rate(heat: Heat) -> float:
	match heat:
		Heat.LOW:
			return COOK_RATE_LOW
		Heat.HIGH:
			return COOK_RATE_HIGH
		_:
			return COOK_RATE_NORMAL


static func heat_name(heat: Heat) -> String:
	match heat:
		Heat.LOW:
			return "약불"
		Heat.HIGH:
			return "강불"
		_:
			return "보통 불"


static func judge(cook_a: float, cook_b: float) -> Result:
	if _both_in_range(cook_a, cook_b, PERFECT_MIN, PERFECT_MAX):
		return Result.PERFECT
	if _both_in_range(cook_a, cook_b, SUCCESS_MIN, SUCCESS_MAX):
		return Result.SUCCESS
	return Result.FAILED


## Perfect plates pay more the longer the perfect streak runs. `combo` is the
## streak *before* this plate, so the first perfect one pays the base points.
static func points_for(result: Result, combo := 0) -> int:
	match result:
		Result.PERFECT:
			return PERFECT_POINTS + combo * PERFECT_COMBO_BONUS
		Result.SUCCESS:
			return SUCCESS_POINTS
		_:
			return FAILURE_POINTS


## Only an unbroken run of perfect plates keeps a combo alive.
static func next_combo(result: Result, combo: int) -> int:
	return combo + 1 if result == Result.PERFECT else 0


static func apply_points(score: int, points: int) -> int:
	return maxi(0, score + points)


static func frame_for(cook: float) -> StringName:
	if cook < RAW_FRAME_LIMIT:
		return &"raw"
	if cook < PERFECT_MIN:
		return &"light"
	if cook <= PERFECT_MAX:
		return &"done"
	return &"burnt"


static func result_message(result: Result, cook_a: float, cook_b: float, points: int, combo: int) -> String:
	match result:
		Result.PERFECT:
			if combo >= 2:
				return "%d연속 완벽! +%d" % [combo, points]
			return "양면 완벽! +%d" % points
		Result.SUCCESS:
			return "양면 잘 익었어요! +%d" % points
		_:
			if cook_a > SUCCESS_MAX or cook_b > SUCCESS_MAX:
				return "한 면이 너무 탔어요! %d" % points
			return "양면을 더 구워야 해요! %d" % points


static func format_time(seconds: float) -> String:
	var whole := int(ceilf(maxf(seconds, 0.0)))
	return "%02d:%02d" % [whole / 60, whole % 60]


static func _both_in_range(a: float, b: float, minimum: float, maximum: float) -> bool:
	return a >= minimum and a <= maximum and b >= minimum and b <= maximum
