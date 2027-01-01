extends SceneTree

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
