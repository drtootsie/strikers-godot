class_name RogueliteCup
extends RefCounted

const TeamCaptainScript = preload("res://scripts/team_captain.gd")
const RelicCatalogScript = preload("res://scripts/relic_catalog.gd")

const ROUND_NAMES: Array[String] = ["Quarterfinal", "Semifinal", "Championship"]

var run_seed: int = 1
var captain_id: String = "volt_striker"
var current_round: int = 0
var owned_relics: Array[String] = []
var pending_draft: Array[Dictionary] = []
var bracket_opponents: Array[String] = []
var cup_won: bool = false
var eliminated: bool = false

func start_cup(seed_val: int, chosen_captain_id: String) -> void:
	run_seed = seed_val
	captain_id = chosen_captain_id
	current_round = 0
	owned_relics = []
	pending_draft = []
	cup_won = false
	eliminated = false
	_generate_bracket()

func _generate_bracket() -> void:
	bracket_opponents = []
	var rng := RandomNumberGenerator.new()
	rng.seed = run_seed + 77
	var roster: Array[Dictionary] = TeamCaptainScript.get_roster()
	var pool: Array[String] = []
	for cap: Dictionary in roster:
		var cid: String = String(cap.get("id", ""))
		if cid != captain_id:
			pool.append(cid)
	for i: int in range(3):
		bracket_opponents.append(pool[rng.randi_range(0, pool.size() - 1)])

func get_current_round_name() -> String:
	if current_round < ROUND_NAMES.size():
		return ROUND_NAMES[current_round]
	return "Champion"

func get_current_opponent_id() -> String:
	if current_round < bracket_opponents.size():
		return bracket_opponents[current_round]
	return "blaze_bruiser"

func get_effective_stats() -> Dictionary:
	var cap: Dictionary = TeamCaptainScript.get_captain(captain_id)
	var base: Dictionary = cap.get("stats", {}) as Dictionary
	return RelicCatalogScript.compute_modified_stats(base, owned_relics)

func record_match_result(home_goals: int, away_goals: int) -> Dictionary:
	if cup_won or eliminated:
		return {"status": "finished"}
	if home_goals > away_goals:
		if current_round >= ROUND_NAMES.size() - 1:
			cup_won = true
			return {"status": "cup_won", "round": get_current_round_name()}
		pending_draft = RelicCatalogScript.roll_draft_choices(run_seed + current_round * 31, 3, owned_relics)
		return {"status": "relic_draft", "choices": pending_draft}
	else:
		eliminated = true
		return {"status": "eliminated", "round": get_current_round_name()}

func pick_relic(relic_id: String) -> bool:
	if pending_draft.is_empty():
		return false
	var valid: bool = false
	for choice: Dictionary in pending_draft:
		if String(choice.get("id", "")) == relic_id:
			valid = true
			break
	if not valid:
		return false
	owned_relics.append(relic_id)
	pending_draft = []
	current_round += 1
	return true
