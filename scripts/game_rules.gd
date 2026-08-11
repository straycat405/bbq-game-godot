class_name GameRules
extends RefCounted


const COOK_RATE_NORMAL := 2.7
const RAW_FRAME_LIMIT := 16.0
const PERFECT_MIN := 42.0
const PERFECT_MAX := 66.0
const SUCCESS_MIN := 28.0
const SUCCESS_MAX := 80.0


enum Result {
	FAILED,
	SUCCESS,
	PERFECT,
}


static func judge(cook_a: float, cook_b: float) -> Result:
	if _both_in_range(cook_a, cook_b, PERFECT_MIN, PERFECT_MAX):
		return Result.PERFECT
	if _both_in_range(cook_a, cook_b, SUCCESS_MIN, SUCCESS_MAX):
		return Result.SUCCESS
	return Result.FAILED


static func points_for(result: Result) -> int:
	match result:
		Result.PERFECT:
			return 30
		Result.SUCCESS:
			return 15
		_:
			return -5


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


static func result_message(result: Result, cook_a: float, cook_b: float) -> String:
	match result:
		Result.PERFECT:
			return "양면 완벽! +30"
		Result.SUCCESS:
			return "양면 잘 익었어요! +15"
		_:
			if cook_a > SUCCESS_MAX or cook_b > SUCCESS_MAX:
				return "한 면이 너무 탔어요! -5"
			return "양면을 더 구워야 해요! -5"


static func _both_in_range(a: float, b: float, minimum: float, maximum: float) -> bool:
	return a >= minimum and a <= maximum and b >= minimum and b <= maximum
