extends Control

const TeamCaptainScript = preload("res://scripts/team_captain.gd")
const RogueliteCupScript = preload("res://scripts/roguelite_cup.gd")

@onready var _title_label: Label = Label.new()
@onready var _status_label: Label = Label.new()
@onready var _start_btn: Button = Button.new()

var _cup: RogueliteCupScript = null
var _captain_idx: int = 0
var _draft_box: HBoxContainer = null

func _ready() -> void:
	var bg := ColorRect.new()
	bg.color = Color("#0F172A")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 18)
	center.add_child(vbox)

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

func _refresh_captain_label() -> void:
	var roster: Array[Dictionary] = TeamCaptainScript.get_roster()
	var cap: Dictionary = roster[_captain_idx % roster.size()]
	_status_label.text = "Captain: %s (%s)" % [String(cap.get("name", "")), String(cap.get("ability", ""))]

func _unhandled_input(event: InputEvent) -> void:
	if _cup == null:
		if event.is_action_pressed("move_right"):
			_captain_idx = (_captain_idx + 1) % TeamCaptainScript.get_roster().size()
			_refresh_captain_label()
		elif event.is_action_pressed("move_left"):
			var n: int = TeamCaptainScript.get_roster().size()
			_captain_idx = (_captain_idx - 1 + n) % n
			_refresh_captain_label()
		elif event.is_action_pressed("action_primary"):
			_on_start_pressed()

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
