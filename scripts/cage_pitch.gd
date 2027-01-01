class_name CagePitch
extends Node3D

const AIGoalieScript = preload("res://scripts/ai_goalie.gd")

signal ball_ricocheted(normal: Vector3, speed: float)
signal player_shocked(player_id: int, hit_position: Vector3)
signal goal_scored(scoring_team: int)

@export var pitch_length: float = 34.0
@export var pitch_width: float = 20.0
@export var wall_height: float = 4.2
@export var goal_width: float = 6.0
@export var goal_height: float = 3.0
@export var goal_depth: float = 2.2
@export var ball_radius: float = 0.45
@export var ball_friction: float = 1.8
@export var wall_restitution: float = 0.88
@export var shock_stun_duration: float = 1.1
@export var shock_knockback_speed: float = 9.5

var ball_pos: Vector3 = Vector3(0.0, 0.45, 0.0)
var ball_vel: Vector3 = Vector3.ZERO
var home_score: int = 0
var away_score: int = 0
var shock_flash_timer: float = 0.0

var home_goalie: AIGoalieScript = null
var away_goalie: AIGoalieScript = null

var _players: Dictionary = {}
var _ball_mesh: MeshInstance3D = null
var _wall_mat: StandardMaterial3D = null
var _player_meshes: Dictionary = {}
var _built: bool = false

func _ready() -> void:
	build_arena()
	register_player(0, Vector3(-5.0, 0.0, 0.0), 0)
	reset_kickoff()

func build_arena() -> void:
	if _built:
		return
	_built = true

	var half_l: float = pitch_length * 0.5
	var half_w: float = pitch_width * 0.5

	# Lighting & WorldEnvironment (GL Compatibility safe)
	var env_node := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#090D16")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#94A3B8")
	env.ambient_light_energy = 0.55
	env_node.environment = env
	add_child(env_node)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52.0, 28.0, 0.0)
	sun.light_energy = 1.1
	add_child(sun)

	var cam := Camera3D.new()
	cam.look_at_from_position(Vector3(0.0, 19.5, 21.0), Vector3(0.0, 0.0, 0.0), Vector3.UP)
	cam.current = true
	add_child(cam)

	# Turf floor
	var floor_mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(pitch_length + 4.0, 0.2, pitch_width + 4.0)
	floor_mesh.mesh = box
	var turf_mat := StandardMaterial3D.new()
	turf_mat.albedo_color = Color("#123524")
	floor_mesh.material_override = turf_mat
	floor_mesh.position = Vector3(0.0, -0.1, 0.0)
	add_child(floor_mesh)

	# Electrified perimeter wall material
	_wall_mat = StandardMaterial3D.new()
	_wall_mat.albedo_color = Color(0.15, 0.78, 0.98, 0.28)
	_wall_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_wall_mat.emission_enabled = true
	_wall_mat.emission = Color("#22D3EE")
	_wall_mat.emission_energy_multiplier = 1.4

	# Top & bottom sidelines
	_add_wall(Vector3(0.0, wall_height * 0.5, -half_w), Vector3(pitch_length, wall_height, 0.2))
	_add_wall(Vector3(0.0, wall_height * 0.5, half_w), Vector3(pitch_length, wall_height, 0.2))

	# End walls split around the goal mouth
	var side_seg_w: float = (pitch_width - goal_width) * 0.5
	var side_seg_z: float = goal_width * 0.5 + side_seg_w * 0.5
	for side_x: float in [-half_l, half_l]:
		_add_wall(Vector3(side_x, wall_height * 0.5, -side_seg_z), Vector3(0.2, wall_height, side_seg_w))
		_add_wall(Vector3(side_x, wall_height * 0.5, side_seg_z), Vector3(0.2, wall_height, side_seg_w))

	# Goal frames (Home on -X, Away on +X)
	_add_goal_frame(-half_l - goal_depth * 0.5, Color("#38BDF8"))
	_add_goal_frame(half_l + goal_depth * 0.5, Color("#FB7185"))

	# Ball mesh
	_ball_mesh = MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = ball_radius
	sphere.height = ball_radius * 2.0
	_ball_mesh.mesh = sphere
	var ball_mat := StandardMaterial3D.new()
	ball_mat.albedo_color = Color("#FACC15")
	ball_mat.emission_enabled = true
	ball_mat.emission = Color("#F59E0B") * 0.45
	_ball_mesh.material_override = ball_mat
	add_child(_ball_mesh)

	# AI Goalies
	home_goalie = AIGoalieScript.new()
	home_goalie.team = 0
	home_goalie.goal_x = -half_l
	home_goalie.goal_width = goal_width
	add_child(home_goalie)

	away_goalie = AIGoalieScript.new()
	away_goalie.team = 1
	away_goalie.goal_x = half_l
	away_goalie.goal_width = goal_width
	add_child(away_goalie)

func _add_wall(pos: Vector3, size: Vector3) -> void:
	var w := MeshInstance3D.new()
	var m := BoxMesh.new()
	m.size = size
	w.mesh = m
	w.material_override = _wall_mat
	w.position = pos
	add_child(w)

func _add_goal_frame(center_x: float, tint: Color) -> void:
	var g := MeshInstance3D.new()
	var m := BoxMesh.new()
	m.size = Vector3(goal_depth, goal_height, goal_width)
	g.mesh = m
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(tint.r, tint.g, tint.b, 0.22)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.emission_enabled = true
	mat.emission = tint
	g.material_override = mat
	g.position = Vector3(center_x, goal_height * 0.5, 0.0)
	add_child(g)

func register_player(player_id: int, start_pos: Vector3, team: int = 0) -> void:
	_players[player_id] = {
		"pos": start_pos,
		"vel": Vector3.ZERO,
		"stun_timer": 0.0,
		"team": team,
		"radius": 0.55,
	}
	if not _player_meshes.has(player_id):
		var pm := MeshInstance3D.new()
		var cap := CapsuleMesh.new()
		cap.radius = 0.42
		cap.height = 1.4
		pm.mesh = cap
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color("#60A5FA") if team == 0 else Color("#F472B6")
		pm.material_override = mat
		pm.position = start_pos + Vector3(0.0, 0.75, 0.0)
		add_child(pm)
		_player_meshes[player_id] = pm

func get_player_state(player_id: int) -> Dictionary:
	if not _players.has(player_id):
		return {}
	return _players[player_id]

func set_player_input_velocity(player_id: int, desired_vel: Vector3) -> void:
	if not _players.has(player_id):
		return
	var p: Dictionary = _players[player_id]
	var stun: float = float(p.get("stun_timer", 0.0))
	if stun > 0.0:
		return
	p["vel"] = Vector3(desired_vel.x, 0.0, desired_vel.z)

func reset_kickoff() -> void:
	ball_pos = Vector3(0.0, ball_radius, 0.0)
	ball_vel = Vector3.ZERO
	if _ball_mesh != null:
		_ball_mesh.position = ball_pos
	for pid_variant: Variant in _players.keys():
		var pid: int = int(pid_variant)
		var p: Dictionary = _players[pid]
		var team: int = int(p.get("team", 0))
		p["pos"] = Vector3(-4.5 if team == 0 else 4.5, 0.0, 0.0)
		p["vel"] = Vector3.ZERO
		p["stun_timer"] = 0.0
	if home_goalie != null:
		home_goalie.reset_to_crease()
	if away_goalie != null:
		away_goalie.reset_to_crease()

func _audio() -> Node:
	if not is_inside_tree():
		return null
	return get_tree().root.get_node_or_null("AudioManager")

func _game_state() -> Node:
	if not is_inside_tree():
		return null
	return get_tree().root.get_node_or_null("GameState")

func _physics_process(delta: float) -> void:
	step_simulation(delta)

func step_simulation(delta: float) -> void:
	if shock_flash_timer > 0.0:
		shock_flash_timer = maxf(0.0, shock_flash_timer - delta)
		if _wall_mat != null:
			_wall_mat.emission_energy_multiplier = 3.2 if shock_flash_timer > 0.0 else 1.4

	# Update players & electric cage wall shocks
	for pid_variant: Variant in _players.keys():
		var pid: int = int(pid_variant)
		_step_player(pid, delta)

	# Move ball & check ricochet / goals
	ball_pos += ball_vel * delta
	var speed: float = ball_vel.length()
	if speed > 0.0:
		var new_speed: float = maxf(0.0, speed - ball_friction * delta)
		ball_vel = ball_vel.normalized() * new_speed

	_resolve_ball_walls()

	# AI Goalies
	if home_goalie != null:
		var res_h: Dictionary = home_goalie.step_ai(delta, ball_pos, ball_vel)
		if bool(res_h.get("cleared", false)):
			ball_vel = res_h.get("clear_velocity", Vector3.ZERO) as Vector3
			var am_h := _audio()
			if am_h != null:
				am_h.play_goalie_clear()
	if away_goalie != null:
		var res_a: Dictionary = away_goalie.step_ai(delta, ball_pos, ball_vel)
		if bool(res_a.get("cleared", false)):
			ball_vel = res_a.get("clear_velocity", Vector3.ZERO) as Vector3
			var am_a := _audio()
			if am_a != null:
				am_a.play_goalie_clear()

	# Check goals
	var scored_team: int = check_goal()
	if scored_team != -1:
		if scored_team == 0:
			home_score += 1
		else:
			away_score += 1
		var gs := _game_state()
		if gs != null:
			gs.record_goal(scored_team)
		var am_g := _audio()
		if am_g != null:
			am_g.play_goal()
		goal_scored.emit(scored_team)
		reset_kickoff()

	if _ball_mesh != null:
		_ball_mesh.position = Vector3(ball_pos.x, maxf(ball_radius, ball_pos.y), ball_pos.z)

func _step_player(player_id: int, delta: float) -> void:
	var p: Dictionary = _players[player_id]
	var pos: Vector3 = p.get("pos", Vector3.ZERO) as Vector3
	var vel: Vector3 = p.get("vel", Vector3.ZERO) as Vector3
	var stun: float = float(p.get("stun_timer", 0.0))
	var radius: float = float(p.get("radius", 0.55))

	if stun > 0.0:
		stun = maxf(0.0, stun - delta)
		p["stun_timer"] = stun
		vel = vel.move_toward(Vector3.ZERO, 16.0 * delta)

	pos += vel * delta

	var half_l: float = pitch_length * 0.5
	var half_w: float = pitch_width * 0.5
	var in_goal_mouth: bool = absf(pos.z) < (goal_width * 0.5 - radius)
	var shocked: bool = false
	var knock_dir := Vector3.ZERO

	if pos.z - radius <= -half_w:
		pos.z = -half_w + radius
		shocked = true
		knock_dir = Vector3(0.0, 0.0, 1.0)
	elif pos.z + radius >= half_w:
		pos.z = half_w - radius
		shocked = true
		knock_dir = Vector3(0.0, 0.0, -1.0)

	if not in_goal_mouth:
		if pos.x - radius <= -half_l:
			pos.x = -half_l + radius
			shocked = true
			knock_dir = Vector3(1.0, 0.0, 0.0)
		elif pos.x + radius >= half_l:
			pos.x = half_l - radius
			shocked = true
			knock_dir = Vector3(-1.0, 0.0, 0.0)
	else:
		pos.x = clampf(pos.x, -half_l - goal_depth + radius, half_l + goal_depth - radius)

	if shocked:
		p["stun_timer"] = shock_stun_duration
		vel = knock_dir * shock_knockback_speed
		shock_flash_timer = 0.25
		var am_s := _audio()
		if am_s != null:
			am_s.play_shock()
		player_shocked.emit(player_id, pos)

	p["pos"] = pos
	p["vel"] = vel

	# Player-ball dribble/kick push
	var flat_dist: float = Vector2(pos.x, pos.z).distance_to(Vector2(ball_pos.x, ball_pos.z))
	if flat_dist < (radius + ball_radius) and stun <= 0.0:
		var push_dir := Vector3(ball_pos.x - pos.x, 0.0, ball_pos.z - pos.z)
		if push_dir.length_squared() < 0.0001:
			push_dir = Vector3(1.0, 0.0, 0.0)
		push_dir = push_dir.normalized()
		ball_pos = pos + push_dir * (radius + ball_radius + 0.05)
		ball_pos.y = ball_radius
		ball_vel = push_dir * maxf(vel.length() * 1.25, 6.0)

	if _player_meshes.has(player_id):
		var pm: MeshInstance3D = _player_meshes[player_id] as MeshInstance3D
		pm.position = pos + Vector3(0.0, 0.75, 0.0)

func _resolve_ball_walls() -> void:
	var half_l: float = pitch_length * 0.5
	var half_w: float = pitch_width * 0.5
	var ricochet_normal := Vector3.ZERO

	if ball_pos.z - ball_radius <= -half_w:
		ball_pos.z = -half_w + ball_radius
		ball_vel.z = absf(ball_vel.z) * wall_restitution
		ricochet_normal = Vector3(0.0, 0.0, 1.0)
	elif ball_pos.z + ball_radius >= half_w:
		ball_pos.z = half_w - ball_radius
		ball_vel.z = -absf(ball_vel.z) * wall_restitution
		ricochet_normal = Vector3(0.0, 0.0, -1.0)

	var in_goal_mouth: bool = absf(ball_pos.z) < (goal_width * 0.5 - ball_radius * 0.5)
	if not in_goal_mouth:
		if ball_pos.x - ball_radius <= -half_l:
			ball_pos.x = -half_l + ball_radius
			ball_vel.x = absf(ball_vel.x) * wall_restitution
			ricochet_normal = Vector3(1.0, 0.0, 0.0)
		elif ball_pos.x + ball_radius >= half_l:
			ball_pos.x = half_l - ball_radius
			ball_vel.x = -absf(ball_vel.x) * wall_restitution
			ricochet_normal = Vector3(-1.0, 0.0, 0.0)

	if ricochet_normal != Vector3.ZERO:
		shock_flash_timer = 0.15
		var am_r := _audio()
		if am_r != null:
			am_r.play_ricochet()
		ball_ricocheted.emit(ricochet_normal, ball_vel.length())

func check_goal() -> int:
	var half_l: float = pitch_length * 0.5
	if absf(ball_pos.z) <= goal_width * 0.5:
		if ball_pos.x < -half_l - ball_radius * 0.5:
			return 1 # Away scores on Home's left goal
		if ball_pos.x > half_l + ball_radius * 0.5:
			return 0 # Home scores on Away's right goal
	return -1

func kick_ball(direction: Vector3, power: float = 16.0) -> void:
	var flat := Vector3(direction.x, 0.0, direction.z)
	if flat.length_squared() < 0.0001:
		flat = Vector3.RIGHT
	ball_vel = flat.normalized() * power
