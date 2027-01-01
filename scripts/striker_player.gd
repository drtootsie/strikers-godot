class_name StrikerPlayer
extends Node3D

signal passed_ball(from_id: int, target_id: int, pass_velocity: Vector3)
signal lobbed_ball(from_id: int, lob_velocity: Vector3)
signal slide_tackled(tackler_id: int, victim_id: int, stole_ball: bool)
signal mega_strike_launched(shooter_id: int, ball_count: int, charge_ratio: float, velocities: Array[Vector3])

@export var player_id: int = 0
@export var team: int = 0
@export var base_speed: float = 8.5
@export var turbo_speed: float = 12.2
@export var pass_speed: float = 18.0
@export var lob_speed: float = 13.5
@export var lob_up_vel: float = 9.5
@export var tackle_speed: float = 17.0
@export var tackle_duration: float = 0.28
@export var tackle_cooldown: float = 0.65
@export var tackle_radius: float = 1.4
@export var mega_charge_time: float = 1.0
@export var mega_shot_speed: float = 26.0

var facing: Vector3 = Vector3.RIGHT
var velocity: Vector3 = Vector3.ZERO
var is_sliding: bool = false
var slide_timer: float = 0.0
var slide_cooldown_timer: float = 0.0
var knockdown_timer: float = 0.0
var is_charging_mega: bool = false
var mega_charge: float = 0.0

var _mesh: MeshInstance3D = null

func _ready() -> void:
	_build_visual()

func _build_visual() -> void:
	if _mesh != null:
		return
	_mesh = MeshInstance3D.new()
	var cap := CapsuleMesh.new()
	cap.radius = 0.42
	cap.height = 1.45
	_mesh.mesh = cap
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#38BDF8") if team == 0 else Color("#FB7185")
	_mesh.material_override = mat
	_mesh.position = Vector3(0.0, 0.78, 0.0)
	add_child(_mesh)

func can_act() -> bool:
	return knockdown_timer <= 0.0 and not is_sliding

func step_timers(delta: float) -> void:
	if knockdown_timer > 0.0:
		knockdown_timer = maxf(0.0, knockdown_timer - delta)
	if slide_cooldown_timer > 0.0:
		slide_cooldown_timer = maxf(0.0, slide_cooldown_timer - delta)
	if is_sliding:
		slide_timer -= delta
		position += velocity * delta
		if slide_timer <= 0.0:
			is_sliding = false
			velocity = Vector3.ZERO

func move_with_input(input_vec: Vector2, turbo: bool, delta: float) -> void:
	if not can_act():
		return
	if is_charging_mega:
		# Slow walk while charging Mega-Strike
		var slow_dir := Vector3(input_vec.x, 0.0, input_vec.y)
		if slow_dir.length_squared() > 0.01:
			facing = slow_dir.normalized()
			position += facing * (base_speed * 0.35) * delta
		return

	var move_dir := Vector3(input_vec.x, 0.0, input_vec.y)
	if move_dir.length_squared() > 0.01:
		facing = move_dir.normalized()
		var spd: float = turbo_speed if turbo else base_speed
		velocity = facing * spd
		position += velocity * delta
	else:
		velocity = Vector3.ZERO

func find_pass_target(teammates: Array, aim_dir: Vector3) -> Variant:
	var best_target: Variant = null
	var best_score: float = -999.0
	var norm_aim: Vector3 = aim_dir.normalized() if aim_dir.length_squared() > 0.01 else facing
	for tm_variant: Variant in teammates:
		var tm: StrikerPlayer = tm_variant as StrikerPlayer
		if tm == null or tm.player_id == player_id or tm.team != team:
			continue
		var to_tm: Vector3 = tm.position - position
		to_tm.y = 0.0
		var dist: float = to_tm.length()
		if dist < 0.5 or dist > 26.0:
			continue
		var align: float = norm_aim.dot(to_tm / dist)
		if align < 0.15:
			continue
		var score: float = align * 2.0 - (dist / 26.0)
		if score > best_score:
			best_score = score
			best_target = tm
	return best_target

func perform_pass(ball: Node3D, teammates: Array, aim_dir: Vector3) -> Dictionary:
	var target: StrikerPlayer = find_pass_target(teammates, aim_dir) as StrikerPlayer
	var dir: Vector3 = aim_dir.normalized() if aim_dir.length_squared() > 0.01 else facing
	var target_id: int = -1
	if target != null:
		var to_t: Vector3 = target.position - position
		to_t.y = 0.0
		if to_t.length_squared() > 0.01:
			dir = to_t.normalized()
		target_id = target.player_id
	var vel: Vector3 = dir * pass_speed
	ball.call("launch_ground", vel)
	passed_ball.emit(player_id, target_id, vel)
	return {"target_id": target_id, "velocity": vel}

func perform_lob(ball: Node3D, aim_dir: Vector3) -> Vector3:
	var dir: Vector3 = aim_dir.normalized() if aim_dir.length_squared() > 0.01 else facing
	var horiz: Vector3 = dir * lob_speed
	ball.call("launch_lob", horiz, lob_up_vel)
	lobbed_ball.emit(player_id, Vector3(horiz.x, lob_up_vel, horiz.z))
	return Vector3(horiz.x, lob_up_vel, horiz.z)

func start_slide_tackle(aim_dir: Vector3) -> bool:
	if not can_act() or slide_cooldown_timer > 0.0:
		return false
	var dir: Vector3 = aim_dir.normalized() if aim_dir.length_squared() > 0.01 else facing
	facing = dir
	is_sliding = true
	slide_timer = tackle_duration
	slide_cooldown_timer = tackle_cooldown
	velocity = dir * tackle_speed
	return true

func check_tackle_hit(opponents: Array, ball: Node3D) -> int:
	if not is_sliding:
		return -1
	for opp_variant: Variant in opponents:
		var opp: StrikerPlayer = opp_variant as StrikerPlayer
		if opp == null or opp.team == team or opp.knockdown_timer > 0.0:
			continue
		var flat_dist: float = Vector2(position.x, position.z).distance_to(Vector2(opp.position.x, opp.position.z))
		if flat_dist <= tackle_radius:
			opp.knockdown_timer = 0.75
			opp.is_charging_mega = false
			opp.mega_charge = 0.0
			var stole: bool = false
			if int(ball.get("carrier_id")) == opp.player_id and not bool(ball.call("is_airborne")):
				ball.set("carrier_id", player_id)
				stole = true
			slide_tackled.emit(player_id, opp.player_id, stole)
			return opp.player_id
	return -1

func start_mega_charge() -> void:
	if not can_act():
		return
	is_charging_mega = true
	mega_charge = 0.0

func step_mega_charge(delta: float) -> void:
	if not is_charging_mega:
		return
	mega_charge = clampf(mega_charge + delta / maxf(mega_charge_time, 0.05), 0.0, 1.0)

func release_mega_strike(aim_dir: Vector3) -> Array[Vector3]:
	var charge: float = mega_charge
	is_charging_mega = false
	mega_charge = 0.0

	var ball_count: int = 1
	if charge >= 0.85:
		ball_count = 5
	elif charge >= 0.35:
		ball_count = 3

	var base_dir: Vector3 = aim_dir.normalized() if aim_dir.length_squared() > 0.01 else facing
	var speed: float = lerpf(mega_shot_speed * 0.7, mega_shot_speed * 1.25, charge)
	var spread_step: float = 0.16
	var half_span: float = float(ball_count - 1) * 0.5
	var velocities: Array[Vector3] = []

	for i: int in range(ball_count):
		var angle_offset: float = (float(i) - half_span) * spread_step
		var rotated: Vector3 = base_dir.rotated(Vector3.UP, angle_offset).normalized()
		velocities.append(rotated * speed)

	mega_strike_launched.emit(player_id, ball_count, charge, velocities)
	return velocities
