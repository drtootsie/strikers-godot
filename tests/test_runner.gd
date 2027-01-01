extends SceneTree

const CagePitchScript = preload("res://scripts/cage_pitch.gd")
const AIGoalieScript = preload("res://scripts/ai_goalie.gd")

var passed: int = 0
var failed: int = 0

func _initialize() -> void:
	await process_frame
	for t: String in [
		"test_autoloads",
		"test_input_actions",
		"test_main_scene_instantiates",
		"test_cage_pitch_ricochet_walls",
		"test_cage_pitch_electric_shock_stun",
		"test_cage_pitch_goals_and_kickoff",
		"test_ai_goalie_dive_and_clear",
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

func test_cage_pitch_ricochet_walls() -> bool:
	var packed := load("res://scenes/cage_pitch.tscn") as PackedScene
	assert_true(packed != null, "cage_pitch.tscn loads")
	var pitch := packed.instantiate() as CagePitchScript
	root.add_child(pitch)
	var ricochet_count: Array[int] = [0]
	pitch.ball_ricocheted.connect(func(_n: Vector3, _s: float) -> void: ricochet_count[0] += 1)
	# Drive ball into top sideline (-Z)
	pitch.ball_pos = Vector3(0.0, pitch.ball_radius, -pitch.pitch_width * 0.5 + 0.6)
	pitch.ball_vel = Vector3(4.0, 0.0, -15.0)
	for _i: int in range(6):
		pitch.step_simulation(0.016)
	assert_true(pitch.ball_vel.z > 0.0, "Ball ricochets inward from top cage wall")
	assert_true(ricochet_count[0] >= 1, "ball_ricocheted signal emitted")
	pitch.queue_free()
	return true

func test_cage_pitch_electric_shock_stun() -> bool:
	var pitch := CagePitchScript.new()
	root.add_child(pitch)
	var shocked_count: Array[int] = [0]
	pitch.player_shocked.connect(func(_pid: int, _pos: Vector3) -> void: shocked_count[0] += 1)
	pitch.register_player(1, Vector3(0.0, 0.0, pitch.pitch_width * 0.5 - 0.6), 0)
	pitch.set_player_input_velocity(1, Vector3(0.0, 0.0, 10.0))
	for _i: int in range(5):
		pitch.step_simulation(0.016)
	var p_state: Dictionary = pitch.get_player_state(1)
	var stun_t: float = float(p_state.get("stun_timer", 0.0))
	var p_vel: Vector3 = p_state.get("vel", Vector3.ZERO) as Vector3
	assert_true(shocked_count[0] >= 1, "Electric cage wall triggers player_shocked")
	assert_true(stun_t > 0.5, "Player receives electric shock stun timer")
	assert_true(p_vel.z < 0.0, "Player is knocked inward from electrified wall")
	pitch.queue_free()
	return true

func test_cage_pitch_goals_and_kickoff() -> bool:
	var pitch := CagePitchScript.new()
	root.add_child(pitch)
	var gs: Node = root.get_node("GameState")
	gs.start_new_run(101)
	var scored_teams: Array[int] = []
	pitch.goal_scored.connect(func(t: int) -> void: scored_teams.append(t))
	# Shoot into Away goal (+X)
	pitch.ball_pos = Vector3(pitch.pitch_length * 0.5 + 0.1, pitch.ball_radius, 0.0)
	pitch.ball_vel = Vector3(12.0, 0.0, 0.0)
	pitch.step_simulation(0.05)
	assert_true(pitch.home_score == 1, "Home score increments on +X goal")
	assert_true(scored_teams.size() == 1 and scored_teams[0] == 0, "goal_scored emits team 0")
	assert_true(pitch.ball_pos.x == 0.0 and pitch.ball_vel == Vector3.ZERO, "Ball resets to kickoff")
	pitch.queue_free()
	return true

func test_ai_goalie_dive_and_clear() -> bool:
	var goalie := AIGoalieScript.new()
	goalie.team = 1
	goalie.goal_x = 17.0
	root.add_child(goalie)
	goalie.reset_to_crease()
	# Fast angled shot approaching away goal
	var res_dive: Dictionary = goalie.step_ai(0.016, Vector3(12.0, 0.45, 2.0), Vector3(18.0, 0.0, 0.0))
	assert_true(bool(res_dive.get("dived", false)) == true, "AI goalie dives to intercept fast angled shot")
	assert_true(goalie.state == AIGoalieScript.State.DIVING, "AI goalie enters DIVING state")
	# Ball within goalie reach triggers clear outward (-X for team 1)
	var res_clear: Dictionary = goalie.step_ai(0.016, goalie.position + Vector3(-0.4, 0.0, 0.0), Vector3(10.0, 0.0, 0.0))
	var clear_vel: Vector3 = res_clear.get("clear_velocity", Vector3.ZERO) as Vector3
	assert_true(bool(res_clear.get("cleared", false)) == true, "AI goalie clears ball in reach")
	assert_true(clear_vel.x < 0.0, "Away goalie clears ball toward -X")
	goalie.queue_free()
	return true
