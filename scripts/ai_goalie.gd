class_name AIGoalie
extends Node3D

signal dived(team: int, direction_z: float)
signal cleared_ball(team: int, clear_velocity: Vector3)

enum State {
	PATROL,
	DIVING,
	RECOVERING,
}

@export var team: int = 0
@export var goal_x: float = -16.2
@export var goal_width: float = 6.0
@export var move_speed: float = 6.5
@export var dive_speed: float = 14.0
@export var dive_duration: float = 0.35
@export var recovery_duration: float = 0.45
@export var clear_speed: float = 18.0
@export var reach_radius: float = 1.35

var state: State = State.PATROL
var state_timer: float = 0.0
var dive_dir_z: float = 0.0
var velocity: Vector3 = Vector3.ZERO
var dives_made: int = 0
var clears_made: int = 0

var _body_mesh: MeshInstance3D = null

func _ready() -> void:
	_build_visual()
	reset_to_crease()

func _build_visual() -> void:
	if _body_mesh != null:
		return
	_body_mesh = MeshInstance3D.new()
	var cap := CapsuleMesh.new()
	cap.radius = 0.48
	cap.height = 1.5
	_body_mesh.mesh = cap
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#38BDF8") if team == 0 else Color("#FB7185")
	mat.emission_enabled = true
	mat.emission = mat.albedo_color * 0.35
	_body_mesh.material_override = mat
	_body_mesh.position = Vector3(0.0, 0.85, 0.0)
	add_child(_body_mesh)

func reset_to_crease() -> void:
	var crease_offset: float = 0.9 if team == 0 else -0.9
	position = Vector3(goal_x + crease_offset, 0.0, 0.0)
	velocity = Vector3.ZERO
	state = State.PATROL
	state_timer = 0.0
	dive_dir_z = 0.0

func step_ai(delta: float, ball_pos: Vector3, ball_vel: Vector3) -> Dictionary:
	var result: Dictionary = {
		"dived": false,
		"cleared": false,
		"clear_velocity": Vector3.ZERO,
	}

	var max_z: float = goal_width * 0.42
	if state == State.DIVING:
		state_timer -= delta
		position.z = clampf(position.z + dive_dir_z * dive_speed * delta, -max_z, max_z)
		if state_timer <= 0.0:
			state = State.RECOVERING
			state_timer = recovery_duration
	elif state == State.RECOVERING:
		state_timer -= delta
		if state_timer <= 0.0:
			state = State.PATROL
	else:
		# Track ball Z along the goal mouth
		var target_z: float = clampf(ball_pos.z, -max_z, max_z)
		var dz: float = target_z - position.z
		var step_z: float = clampf(dz, -move_speed * delta, move_speed * delta)
		position.z = clampf(position.z + step_z, -max_z, max_z)

		# Check if a fast shot is approaching this goalie's goal
		var approaching_home: bool = (team == 0 and ball_vel.x < -7.0 and ball_pos.x < 0.0)
		var approaching_away: bool = (team == 1 and ball_vel.x > 7.0 and ball_pos.x > 0.0)
		if approaching_home or approaching_away:
			var dist_x: float = absf(position.x - ball_pos.x)
			var time_to_goal: float = dist_x / maxf(absf(ball_vel.x), 0.01)
			if time_to_goal <= 0.55:
				var predicted_z: float = clampf(ball_pos.z + ball_vel.z * time_to_goal, -max_z, max_z)
				var delta_to_pred: float = predicted_z - position.z
				if absf(delta_to_pred) >= 0.45:
					state = State.DIVING
					state_timer = dive_duration
					dive_dir_z = signf(delta_to_pred)
					dives_made += 1
					result["dived"] = true
					dived.emit(team, dive_dir_z)

	# Check ball clear if within reach
	var flat_ball := Vector2(ball_pos.x, ball_pos.z)
	var flat_goalie := Vector2(position.x, position.z)
	if flat_ball.distance_to(flat_goalie) <= reach_radius:
		var out_x: float = 1.0 if team == 0 else -1.0
		var out_z: float = clampf((ball_pos.z - position.z) * 1.4, -0.65, 0.65)
		var clear_dir := Vector3(out_x, 0.12, out_z).normalized()
		var clear_vel: Vector3 = clear_dir * clear_speed
		clears_made += 1
		result["cleared"] = true
		result["clear_velocity"] = clear_vel
		cleared_ball.emit(team, clear_vel)

	return result
