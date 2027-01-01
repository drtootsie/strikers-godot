extends Control

const CagePitchScript = preload("res://scripts/cage_pitch.gd")
const CagePitchScene := preload("res://scenes/cage_pitch.tscn")

@onready var _title_label: Label = Label.new()
@onready var _status_label: Label = Label.new()
@onready var _start_btn: Button = Button.new()

var _menu_container: CenterContainer = null
var _pitch: CagePitchScript = null
var _hud_label: Label = null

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

	_title_label.text = "Strikers Godot"
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_label.add_theme_font_size_override("font_size", 42)
	vbox.add_child(_title_label)

	var sub := Label.new()
	sub.text = "Arcade Soccer Roguelite — Tape to Tape x Mario Strikers"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(sub)

	_status_label.text = "Press A / Space to enter 3D Electrified Cage Pitch"
	_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(_status_label)

	_start_btn.text = "Start Run (Gamepad A)"
	_start_btn.pressed.connect(_on_start_pressed)
	vbox.add_child(_start_btn)
	_start_btn.grab_focus()

	_hud_label = Label.new()
	_hud_label.visible = false
	_hud_label.position = Vector2(24, 18)
	_hud_label.add_theme_font_size_override("font_size", 22)
	add_child(_hud_label)

func _physics_process(_delta: float) -> void:
	if _pitch == null:
		return
	var move_vec := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var speed: float = 12.0 if Input.is_action_pressed("action_turbo") else 8.0
	_pitch.set_player_input_velocity(0, Vector3(move_vec.x, 0.0, move_vec.y) * speed)
	if Input.is_action_just_pressed("action_primary"):
		var aim := Vector3(move_vec.x, 0.0, move_vec.y)
		if aim.length_squared() < 0.01:
			aim = Vector3.RIGHT
		_pitch.kick_ball(aim, 20.0)
	_hud_label.text = "HOME %d - %d AWAY | Seed %d | [Start/Esc] Menu" % [_pitch.home_score, _pitch.away_score, GameState.run_seed]

func _unhandled_input(event: InputEvent) -> void:
	if _pitch == null and event.is_action_pressed("action_primary"):
		_on_start_pressed()
	elif _pitch != null and event.is_action_pressed("pause"):
		_exit_pitch()

func _on_start_pressed() -> void:
	GameState.start_new_run()
	AudioManager.play_confirm()
	_status_label.text = "Run active | Seed: %d | Score: %d" % [GameState.run_seed, GameState.score]
	if _pitch == null:
		_pitch = CagePitchScene.instantiate() as CagePitchScript
		add_child(_pitch)
		_menu_container.visible = false
		_hud_label.visible = true

func _exit_pitch() -> void:
	if _pitch != null:
		_pitch.queue_free()
		_pitch = null
	_hud_label.visible = false
	_menu_container.visible = true
	_start_btn.grab_focus()
