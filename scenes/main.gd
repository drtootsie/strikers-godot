extends Control

const ActionArenaScript = preload("res://scripts/action_arena.gd")
const ActionArenaScene := preload("res://scenes/action_arena.tscn")
const StrikerPlayerScript = preload("res://scripts/striker_player.gd")

@onready var _title_label: Label = Label.new()
@onready var _status_label: Label = Label.new()
@onready var _start_btn: Button = Button.new()

var _menu_container: CenterContainer = null
var _arena: ActionArenaScript = null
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

	_status_label.text = "Press A / Space to test Pass, Lob, Slide Tackle & Mega-Strike"
	_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(_status_label)

	_start_btn.text = "Start Run (Gamepad A)"
	_start_btn.pressed.connect(_on_start_pressed)
	vbox.add_child(_start_btn)
	_start_btn.grab_focus()

	_hud_label = Label.new()
	_hud_label.visible = false
	_hud_label.position = Vector2(24, 18)
	_hud_label.add_theme_font_size_override("font_size", 20)
	add_child(_hud_label)

func _physics_process(delta: float) -> void:
	if _arena == null:
		return
	var p: StrikerPlayerScript = _arena.get_active_player()
	if p == null:
		return
	var move_vec := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var aim_dir := Vector3(move_vec.x, 0.0, move_vec.y)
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

	_hud_label.text = "[A] Pass | [B] Lob/Tackle | [Hold X] Mega-Strike: %d%% | [Start] Menu" % int(p.mega_charge * 100.0)

func _unhandled_input(event: InputEvent) -> void:
	if _arena == null and event.is_action_pressed("action_primary"):
		_on_start_pressed()
	elif _arena != null and event.is_action_pressed("pause"):
		_exit_arena()

func _on_start_pressed() -> void:
	GameState.start_new_run()
	AudioManager.play_confirm()
	_status_label.text = "Run active | Seed: %d | Score: %d" % [GameState.run_seed, GameState.score]
	if _arena == null:
		_arena = ActionArenaScene.instantiate() as ActionArenaScript
		add_child(_arena)
		_menu_container.visible = false
		_hud_label.visible = true

func _exit_arena() -> void:
	if _arena != null:
		_arena.queue_free()
		_arena = null
	_hud_label.visible = false
	_menu_container.visible = true
	_start_btn.grab_focus()
