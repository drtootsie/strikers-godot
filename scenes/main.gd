extends Control

const CagePitchScript = preload("res://scripts/cage_pitch.gd")
const CagePitchScene := preload("res://scenes/cage_pitch.tscn")
const ActionArenaScript = preload("res://scripts/action_arena.gd")
const ActionArenaScene := preload("res://scenes/action_arena.tscn")
const StrikerPlayerScript = preload("res://scripts/striker_player.gd")
const TeamCaptainScript = preload("res://scripts/team_captain.gd")
const RogueliteCupScript = preload("res://scripts/roguelite_cup.gd")

@onready var _title_label: Label = Label.new()
@onready var _status_label: Label = Label.new()
@onready var _start_btn: Button = Button.new()

var _menu_container: CenterContainer = null
var _pitch: CagePitchScript = null
var _arena: ActionArenaScript = null
var _hud_label: Label = null
var _cup: RogueliteCupScript = null
var _captain_idx: int = 0
var _draft_box: HBoxContainer = null

func _ready() -> void:
	var bg := ColorRect.new()
	bg.color = Color("#0F172A")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	_menu_container = CenterContainer.new()
	_menu_container.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_menu_container)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 18)
	_menu_container.add_child(vbox)

	_title_label.text = "Strikers Godot — Roguelite Cup"
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_label.add_theme_font_size_override("font_size", 40)
	vbox.add_child(_title_label)

	var sub := Label.new()
	sub.text = "Select Captain (Left/Right) | Press A / Space to Start Cup"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(sub)

	_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(_status_label)
	_refresh_captain_label()

	_start_btn.text = "Start Roguelite Cup (Gamepad A)"
	_start_btn.pressed.connect(_on_start_pressed)
	vbox.add_child(_start_btn)
	_start_btn.grab_focus()

	_draft_box = HBoxContainer.new()
	_draft_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_draft_box.add_theme_constant_override("separation", 14)
	vbox.add_child(_draft_box)

	_hud_label = Label.new()
	_hud_label.visible = false
	_hud_label.position = Vector2(24, 18)
	_hud_label.add_theme_font_size_override("font_size", 20)
	add_child(_hud_label)

func _refresh_captain_label() -> void:
	var roster: Array[Dictionary] = TeamCaptainScript.get_roster()
	var cap: Dictionary = roster[_captain_idx % roster.size()]
	_status_label.text = "Captain: %s (%s)" % [String(cap.get("name", "")), String(cap.get("ability", ""))]

func _physics_process(delta: float) -> void:
	if _arena == null and _pitch == null:
		return
	var move_vec := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var aim_dir := Vector3(move_vec.x, 0.0, move_vec.y)
	var mega_pct: int = 0
	if _arena != null:
		var p: StrikerPlayerScript = _arena.get_active_player()
		if p != null:
			p.move_with_input(move_vec, Input.is_action_pressed("action_turbo"), delta)
			var has_ball: bool = (_arena.ball != null and _arena.ball.carrier_id == p.player_id)
			if has_ball and Input.is_action_just_pressed("action_primary"):
				p.perform_pass(_arena.ball, _arena.players, aim_dir)
				AudioManager.play_pass()
			elif Input.is_action_just_pressed("action_secondary"):
				if has_ball:
					p.perform_lob(_arena.ball, aim_dir)
					AudioManager.play_lob()
				else:
					if p.start_slide_tackle(aim_dir):
						AudioManager.play_tackle()
			if has_ball and Input.is_action_just_pressed("action_special"):
				p.start_mega_charge()
			elif p.is_charging_mega and Input.is_action_pressed("action_special"):
				p.step_mega_charge(delta)
			elif p.is_charging_mega and Input.is_action_just_released("action_special"):
				_arena.execute_mega_strike_for(p, aim_dir)
				AudioManager.play_mega_strike()
			mega_pct = int(p.mega_charge * 100.0)
	var home_s: int = _pitch.home_score if _pitch != null else 0
	var away_s: int = _pitch.away_score if _pitch != null else 0
	var round_str: String = _cup.get_current_round_name() if _cup != null else "Exhibition"
	_hud_label.text = "%s | HOME %d - %d AWAY | [A] Pass [B] Lob/Tackle [Hold X] Mega: %d%% | [Start] Menu" % [round_str, home_s, away_s, mega_pct]

func _unhandled_input(event: InputEvent) -> void:
	if _arena == null and _pitch == null:
		if event.is_action_pressed("move_right"):
			_captain_idx = (_captain_idx + 1) % TeamCaptainScript.get_roster().size()
			_refresh_captain_label()
		elif event.is_action_pressed("move_left"):
			var n: int = TeamCaptainScript.get_roster().size()
			_captain_idx = (_captain_idx - 1 + n) % n
			_refresh_captain_label()
		elif event.is_action_pressed("action_primary"):
			_on_start_pressed()
	elif event.is_action_pressed("pause"):
		_exit_arena()

func _on_start_pressed() -> void:
	GameState.start_new_run()
	AudioManager.play_confirm()
	var roster: Array[Dictionary] = TeamCaptainScript.get_roster()
	var cap: Dictionary = roster[_captain_idx % roster.size()]
	var cap_id: String = String(cap.get("id", "volt_striker"))
	GameState.selected_captain_id = cap_id
	_cup = RogueliteCupScript.new()
	_cup.start_cup(GameState.run_seed, cap_id)
	_status_label.text = "%s vs %s | Seed: %d | Relics: %d" % [_cup.get_current_round_name(), _cup.get_current_opponent_id(), GameState.run_seed, _cup.owned_relics.size()]
	if _pitch == null:
		_pitch = CagePitchScene.instantiate() as CagePitchScript
		add_child(_pitch)
	if _arena == null:
		_arena = ActionArenaScene.instantiate() as ActionArenaScript
		add_child(_arena)
	_menu_container.visible = false
	_hud_label.visible = true

func _exit_arena() -> void:
	if _pitch != null:
		_pitch.queue_free()
		_pitch = null
	if _arena != null:
		_arena.queue_free()
		_arena = null
	_hud_label.visible = false
	_menu_container.visible = true
	_refresh_captain_label()
	_start_btn.grab_focus()
