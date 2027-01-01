extends Node

signal run_started
signal score_changed(new_score: int)
signal match_score_changed(home_goals: int, away_goals: int)

var game_title: String = "Strikers Godot"
var run_active: bool = false
var score: int = 0
var run_seed: int = 0
var home_goals: int = 0
var away_goals: int = 0
var selected_captain_id: String = "volt_striker"
var active_relics: Array[String] = []
var cup_round: int = 0

func start_new_run(seed_value: int = -1) -> void:
	run_seed = seed_value if seed_value >= 0 else randi()
	seed(run_seed)
	score = 0
	home_goals = 0
	away_goals = 0
	active_relics = []
	cup_round = 0
	run_active = true
	run_started.emit()
	score_changed.emit(score)
	match_score_changed.emit(home_goals, away_goals)

func add_score(delta: int) -> void:
	score += delta
	score_changed.emit(score)

func record_goal(scoring_team: int) -> void:
	if scoring_team == 0:
		home_goals += 1
		add_score(100)
	else:
		away_goals += 1
	match_score_changed.emit(home_goals, away_goals)
