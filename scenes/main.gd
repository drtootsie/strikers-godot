extends Control

@onready var _title_label: Label = Label.new()
@onready var _status_label: Label = Label.new()
@onready var _start_btn: Button = Button.new()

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

	_title_label.text = "Strikers Godot"
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_label.add_theme_font_size_override("font_size", 42)
	vbox.add_child(_title_label)

	var sub := Label.new()
	sub.text = "Arcade Soccer Roguelite — Tape to Tape x Mario Strikers"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(sub)

	_status_label.text = "Press A / Space to start run"
	_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(_status_label)

	_start_btn.text = "Start Run (Gamepad A)"
	_start_btn.pressed.connect(_on_start_pressed)
	vbox.add_child(_start_btn)
	_start_btn.grab_focus()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("action_primary"):
		_on_start_pressed()

func _on_start_pressed() -> void:
	GameState.start_new_run()
	AudioManager.play_confirm()
	_status_label.text = "Run active | Seed: %d | Score: %d" % [GameState.run_seed, GameState.score]
