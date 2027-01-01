extends SceneTree

const CagePitchScript = preload("res://scripts/cage_pitch.gd")
const AIGoalieScript = preload("res://scripts/ai_goalie.gd")
const StrikerPlayerScript = preload("res://scripts/striker_player.gd")
const StrikerBallScript = preload("res://scripts/striker_ball.gd")
const ActionArenaScript = preload("res://scripts/action_arena.gd")
const PowerUpCrateScript = preload("res://scripts/powerup_crate.gd")
const TeamCaptainScript = preload("res://scripts/team_captain.gd")
const RelicCatalogScript = preload("res://scripts/relic_catalog.gd")
const RogueliteCupScript = preload("res://scripts/roguelite_cup.gd")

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
		"test_gamepad_pass_targeting",
		"test_lob_airborne_arc",
		"test_slide_tackle_steal_and_knockdown",
		"test_mega_strike_charge_and_multiball",
		"test_powerup_crate_spawn_and_collect",
		"test_team_captains_and_relic_stats",
		"test_roguelite_cup_bracket_and_draft",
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

func test_powerup_crate_spawn_and_collect() -> bool:
	var crate := PowerUpCrateScript.new()
	root.add_child(crate)
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	crate.spawn_with_seed(rng, Vector3(3.0, 0.0, -2.0))
	assert_true(crate.is_active, "Power-up crate is active on spawn")
	var miss: Dictionary = crate.try_collect(0, Vector3(10.0, 0.0, 0.0))
	assert_true(bool(miss.get("collected", false)) == false, "Crate ignores player out of pickup radius")
	var hit: Dictionary = crate.try_collect(0, Vector3(3.2, 0.0, -2.0))
	assert_true(bool(hit.get("collected", false)) == true, "Crate collects when player is in range")
	assert_true(not crate.is_active, "Crate deactivates after collection")
	assert_true(String(hit.get("name", "")) != "", "Power-up payload includes name")
	crate.queue_free()
	return true

func test_team_captains_and_relic_stats() -> bool:
	var roster: Array[Dictionary] = TeamCaptainScript.get_roster()
	assert_true(roster.size() == 4, "Captain roster has 4 team captains")
	var blaze: Dictionary = TeamCaptainScript.get_captain("blaze_bruiser")
	var base_stats: Dictionary = blaze.get("stats", {}) as Dictionary
	var base_shot: float = float(base_stats.get("shot_power", 0.0))
	var modded: Dictionary = RelicCatalogScript.compute_modified_stats(base_stats, ["overcharged_core", "golden_boot"])
	var modded_shot: float = float(modded.get("shot_power", 0.0))
	assert_true(modded_shot > base_shot + 7.0, "Relic upgrades stack onto captain stats")
	return true

func test_roguelite_cup_bracket_and_draft() -> bool:
	var cup := RogueliteCupScript.new()
	cup.start_cup(1337, "volt_striker")
	assert_true(cup.get_current_round_name() == "Quarterfinal", "Cup starts at Quarterfinal")
	var qf_res: Dictionary = cup.record_match_result(3, 1)
	assert_true(String(qf_res.get("status", "")) == "relic_draft", "Quarterfinal win offers relic draft")
	var choices: Array = qf_res.get("choices", []) as Array
	assert_true(choices.size() == 3, "Relic draft offers 3 choices")
	var first_id: String = String((choices[0] as Dictionary).get("id", ""))
	assert_true(cup.pick_relic(first_id), "Picking drafted relic succeeds")
	assert_true(cup.get_current_round_name() == "Semifinal", "Cup advances to Semifinal")
	var sf_res: Dictionary = cup.record_match_result(2, 0)
	var sf_choices: Array = sf_res.get("choices", []) as Array
	assert_true(cup.pick_relic(String((sf_choices[0] as Dictionary).get("id", ""))), "Semifinal relic pick succeeds")
	assert_true(cup.get_current_round_name() == "Championship", "Cup advances to Championship")
	var final_res: Dictionary = cup.record_match_result(4, 2)
	assert_true(String(final_res.get("status", "")) == "cup_won" and cup.cup_won, "Winning Championship wins Roguelite Cup")
	return true
