extends SceneTree

const StrikerPlayerScript = preload("res://scripts/striker_player.gd")
const StrikerBallScript = preload("res://scripts/striker_ball.gd")
const ActionArenaScript = preload("res://scripts/action_arena.gd")

var passed: int = 0
var failed: int = 0

func _initialize() -> void:
	await process_frame
	for t: String in [
		"test_autoloads",
		"test_input_actions",
		"test_main_scene_instantiates",
		"test_gamepad_pass_targeting",
		"test_lob_airborne_arc",
		"test_slide_tackle_steal_and_knockdown",
		"test_mega_strike_charge_and_multiball",
	]:
		if call(t) != true:
			failed += 1
			push_error("FAIL %s" % t)
	print("Results: %d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)

func assert_true(cond: bool, label: String) -> void:
	if cond:
		passed += 1
	else:
		failed += 1
		push_error("FAIL %s" % label)

func test_autoloads() -> bool:
	var gs := root.get_node_or_null("GameState")
	var am := root.get_node_or_null("AudioManager")
	assert_true(gs != null, "GameState autoload present")
	assert_true(am != null, "AudioManager autoload present")
	gs.start_new_run(42)
	assert_true(gs.run_active and gs.run_seed == 42, "GameState start_new_run works")
	return true

func test_input_actions() -> bool:
	for action: String in ["move_left", "move_right", "move_up", "move_down", "action_primary", "action_secondary", "action_special", "action_turbo", "pause"]:
		assert_true(InputMap.has_action(action), "InputMap has %s" % action)
	return true

func test_main_scene_instantiates() -> bool:
	var packed := load("res://scenes/main.tscn") as PackedScene
	assert_true(packed != null, "main.tscn loads")
	var inst := packed.instantiate()
	root.add_child(inst)
	assert_true(inst != null, "main.tscn instantiates")
	inst.queue_free()
	return true

func test_gamepad_pass_targeting() -> bool:
	var arena := ActionArenaScript.new()
	root.add_child(arena)
	var passer: StrikerPlayerScript = arena.players[0] as StrikerPlayerScript
	var teammate: StrikerPlayerScript = arena.players[1] as StrikerPlayerScript
	teammate.position = Vector3(6.0, 0.0, -3.0)
	var pass_res: Dictionary = passer.perform_pass(arena.ball, arena.players, Vector3(1.0, 0.0, -0.3))
	var target_id: int = int(pass_res.get("target_id", -1))
	var p_vel: Vector3 = pass_res.get("velocity", Vector3.ZERO) as Vector3
	assert_true(target_id == teammate.player_id, "Pass selects aligned teammate")
	assert_true(p_vel.length() > 15.0 and arena.ball.carrier_id == -1, "Pass launches ball and clears carrier")
	arena.queue_free()
	return true

func test_lob_airborne_arc() -> bool:
	var ball := StrikerBallScript.new()
	root.add_child(ball)
	var p := StrikerPlayerScript.new()
	root.add_child(p)
	p.perform_lob(ball, Vector3.RIGHT)
	ball.step_ball(0.1)
	assert_true(ball.is_airborne(), "Lob puts ball airborne above tackle plane")
	for _i: int in range(40):
		ball.step_ball(0.05)
	assert_true(not ball.is_airborne(), "Lobbed ball returns to ground under gravity")
	p.queue_free()
	ball.queue_free()
	return true

func test_slide_tackle_steal_and_knockdown() -> bool:
	var arena := ActionArenaScript.new()
	root.add_child(arena)
	var carrier: StrikerPlayerScript = arena.players[0] as StrikerPlayerScript
	var tackler: StrikerPlayerScript = arena.players[2] as StrikerPlayerScript
	carrier.position = Vector3(0.0, 0.0, 0.0)
	tackler.position = Vector3(1.0, 0.0, 0.0)
	arena.ball.carrier_id = carrier.player_id
	var started: bool = tackler.start_slide_tackle(Vector3.LEFT)
	assert_true(started, "Slide tackle activates when off cooldown")
	var victim_id: int = tackler.check_tackle_hit(arena.players, arena.ball)
	assert_true(victim_id == carrier.player_id, "Slide tackle hits opposing carrier")
	assert_true(arena.ball.carrier_id == tackler.player_id, "Slide tackle steals ball from grounded carrier")
	assert_true(carrier.knockdown_timer > 0.5, "Tackled opponent receives knockdown timer")
	arena.queue_free()
	return true

func test_mega_strike_charge_and_multiball() -> bool:
	var packed := load("res://scenes/action_arena.tscn") as PackedScene
	assert_true(packed != null, "action_arena.tscn loads")
	var arena := packed.instantiate() as ActionArenaScript
	root.add_child(arena)
	var shooter: StrikerPlayerScript = arena.get_active_player()
	shooter.start_mega_charge()
	shooter.step_mega_charge(0.95) # Sweet-spot >= 0.85 -> 5 balls
	assert_true(shooter.mega_charge >= 0.85, "Mega-Strike charges into sweet-spot")
	var launched: Array = arena.execute_mega_strike_for(shooter, Vector3.RIGHT)
	assert_true(launched.size() == 5, "Sweet-spot Mega-Strike launches 5 balls")
	assert_true(arena.mega_clones.size() == 4, "4 Mega-Strike clone balls spawned alongside primary ball")
	arena.queue_free()
	return true
