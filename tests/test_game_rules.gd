extends SceneTree


var failures := 0


func _initialize() -> void:
	_test_judgement_boundaries()
	_test_score_floor()
	_test_delta_and_independent_sides()
	_test_frame_boundaries()
	if failures == 0:
		print("PASS: game rules and meat cooking tests")
	quit(failures)


func _test_judgement_boundaries() -> void:
	_expect_equal(GameRules.judge(27.99, 27.99), GameRules.Result.FAILED, "27.99 fails")
	_expect_equal(GameRules.judge(28.0, 28.0), GameRules.Result.SUCCESS, "28 succeeds")
	_expect_equal(GameRules.judge(42.0, 42.0), GameRules.Result.PERFECT, "42 is perfect")
	_expect_equal(GameRules.judge(66.0, 66.0), GameRules.Result.PERFECT, "66 is perfect")
	_expect_equal(GameRules.judge(66.01, 66.01), GameRules.Result.SUCCESS, "66.01 succeeds")
	_expect_equal(GameRules.judge(80.0, 80.0), GameRules.Result.SUCCESS, "80 succeeds")
	_expect_equal(GameRules.judge(80.01, 80.01), GameRules.Result.FAILED, "80.01 fails")
	_expect_equal(GameRules.judge(42.0, 27.99), GameRules.Result.FAILED, "both sides must pass")


func _test_score_floor() -> void:
	_expect_equal(GameRules.apply_points(0, -5), 0, "score never falls below zero")
	_expect_equal(GameRules.apply_points(3, -5), 0, "partial score floors at zero")
	_expect_equal(GameRules.apply_points(15, -5), 10, "failure subtracts five")


func _test_delta_and_independent_sides() -> void:
	var subject := Meat.new()
	_expect_equal(subject.visible_face, Meat.FACE_A, "face A starts visible")
	subject.place_on_grill()
	subject.advance_cooking(1.0)
	subject.advance_cooking(0.5)
	_expect_near(subject.cook_a, 0.0, "visible A does not cook")
	_expect_near(subject.cook_b, 4.05, "underside B accumulates delta")
	subject.flip()
	subject.advance_cooking(2.0)
	_expect_equal(subject.visible_face, Meat.FACE_B, "flip reveals B")
	_expect_near(subject.cook_a, 5.4, "underside A cooks after flip")
	_expect_near(subject.cook_b, 4.05, "B remains independent after flip")
	subject.free()


func _test_frame_boundaries() -> void:
	_expect_equal(GameRules.frame_for(15.99), &"raw", "raw below 16")
	_expect_equal(GameRules.frame_for(16.0), &"light", "light starts at 16")
	_expect_equal(GameRules.frame_for(41.99), &"light", "light below 42")
	_expect_equal(GameRules.frame_for(42.0), &"done", "done starts at 42")
	_expect_equal(GameRules.frame_for(66.0), &"done", "done includes 66")
	_expect_equal(GameRules.frame_for(66.01), &"burnt", "final frame starts above 66")


func _expect_equal(actual: Variant, expected: Variant, label: String) -> void:
	if actual != expected:
		_fail("%s: expected %s, got %s" % [label, expected, actual])


func _expect_near(actual: float, expected: float, label: String) -> void:
	if not is_equal_approx(actual, expected):
		_fail("%s: expected %.4f, got %.4f" % [label, expected, actual])


func _fail(message: String) -> void:
	failures += 1
	push_error(message)
