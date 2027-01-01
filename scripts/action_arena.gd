class_name ActionArena
extends Node3D

const StrikerPlayerScript = preload("res://scripts/striker_player.gd")
const StrikerBallScript = preload("res://scripts/striker_ball.gd")

@export var pitch_half_length: float = 16.0
@export var pitch_half_width: float = 10.0

var ball: StrikerBallScript = null
var players: Array = []
var mega_clones: Array = []
var active_player_idx: int = 0

func _ready() -> void:
	_build_scene()

func _build_scene() -> void:
	var env_node := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#090D16")
	env_node.environment = env
	add_child(env_node)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50.0, 25.0, 0.0)
	add_child(sun)

	var cam := Camera3D.new()
	cam.look_at_from_position(Vector3(0.0, 18.0, 19.0), Vector3.ZERO, Vector3.UP)
	cam.current = true
	add_child(cam)

	var turf := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(pitch_half_length * 2.0, 0.2, pitch_half_width * 2.0)
	turf.mesh = box
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#123524")
	turf.material_override = mat
	turf.position = Vector3(0.0, -0.1, 0.0)
	add_child(turf)

	ball = StrikerBallScript.new()
	add_child(ball)

	# 2v2 default roster
	spawn_player(0, 0, Vector3(-4.0, 0.0, 0.0))
	spawn_player(1, 0, Vector3(2.0, 0.0, -4.0))
	spawn_player(2, 1, Vector3(4.5, 0.0, 0.5))
	spawn_player(3, 1, Vector3(7.0, 0.0, 4.0))
	ball.carrier_id = 0

func spawn_player(pid: int, team_id: int, pos: Vector3) -> StrikerPlayerScript:
	var p := StrikerPlayerScript.new()
	p.player_id = pid
	p.team = team_id
	p.position = pos
	p.facing = Vector3.RIGHT if team_id == 0 else Vector3.LEFT
	add_child(p)
	players.append(p)
	return p

func get_active_player() -> StrikerPlayerScript:
	if players.is_empty():
		return null
	return players[active_player_idx] as StrikerPlayerScript

func execute_mega_strike_for(player: StrikerPlayerScript, aim_dir: Vector3) -> Array:
	var velocities: Array[Vector3] = player.release_mega_strike(aim_dir)
	var spawned: Array = []
	if velocities.is_empty():
		return spawned

	ball.launch_ground(velocities[0])
	spawned.append(ball)

	for i: int in range(1, velocities.size()):
		var clone := StrikerBallScript.new()
		clone.is_mega_clone = true
		clone.position = ball.position
		clone.mega_curve_z = (float(i) - float(velocities.size()) * 0.5) * 1.6
		add_child(clone)
		clone.launch_ground(velocities[i])
		mega_clones.append(clone)
		spawned.append(clone)
	return spawned

func _physics_process(delta: float) -> void:
	step_arena(delta)

func step_arena(delta: float) -> void:
	for p_var: Variant in players:
		var p: StrikerPlayerScript = p_var as StrikerPlayerScript
		p.step_timers(delta)
		p.position.x = clampf(p.position.x, -pitch_half_length, pitch_half_length)
		p.position.z = clampf(p.position.z, -pitch_half_width, pitch_half_width)
		if p.is_sliding:
			p.check_tackle_hit(players, ball)
		if ball != null and ball.carrier_id == p.player_id:
			ball.position = p.position + p.facing * 0.85 + Vector3(0.0, ball.radius, 0.0)

	if ball != null:
		ball.step_ball(delta)
		_clamp_ball_bounds(ball)
	for c_var: Variant in mega_clones:
		var clone: StrikerBallScript = c_var as StrikerBallScript
		if is_instance_valid(clone):
			clone.step_ball(delta)
			_clamp_ball_bounds(clone)

func _clamp_ball_bounds(b: StrikerBallScript) -> void:
	if absf(b.position.x) > pitch_half_length:
		b.position.x = clampf(b.position.x, -pitch_half_length, pitch_half_length)
		b.velocity.x = -b.velocity.x * 0.85
	if absf(b.position.z) > pitch_half_width:
		b.position.z = clampf(b.position.z, -pitch_half_width, pitch_half_width)
		b.velocity.z = -b.velocity.z * 0.85
