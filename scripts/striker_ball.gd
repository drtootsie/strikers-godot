class_name StrikerBall
extends Node3D

signal landed(bounce_speed: float)

@export var radius: float = 0.42
@export var ground_friction: float = 2.6
@export var lob_gravity: float = 24.0
@export var bounce_restitution: float = 0.45

var velocity: Vector3 = Vector3.ZERO
var carrier_id: int = -1
var is_mega_clone: bool = false
var mega_curve_z: float = 0.0
var _mesh: MeshInstance3D = null

func _ready() -> void:
	_build_visual()
	position.y = radius

func _build_visual() -> void:
	if _mesh != null:
		return
	_mesh = MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = radius
	s.height = radius * 2.0
	_mesh.mesh = s
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#FF6B00") if is_mega_clone else Color("#FACC15")
	mat.emission_enabled = true
	mat.emission = Color("#FF4500") if is_mega_clone else Color("#EAB308") * 0.4
	_mesh.material_override = mat
	add_child(_mesh)

func is_airborne() -> bool:
	return position.y > radius + 0.35

func launch_ground(vel: Vector3) -> void:
	carrier_id = -1
	velocity = Vector3(vel.x, 0.0, vel.z)
	position.y = radius

func launch_lob(horiz_vel: Vector3, up_vel: float = 9.5) -> void:
	carrier_id = -1
	velocity = Vector3(horiz_vel.x, up_vel, horiz_vel.z)
	position.y = maxf(position.y, radius + 0.05)

func step_ball(delta: float) -> void:
	if carrier_id != -1:
		return
	if is_mega_clone and absf(mega_curve_z) > 0.01:
		velocity.z += mega_curve_z * delta

	position += velocity * delta

	if position.y > radius or velocity.y > 0.0:
		velocity.y -= lob_gravity * delta
		if position.y <= radius:
			position.y = radius
			if velocity.y < -1.5:
				velocity.y = -velocity.y * bounce_restitution
				landed.emit(velocity.y)
			else:
				velocity.y = 0.0
	else:
		position.y = radius
		var flat := Vector2(velocity.x, velocity.z)
		var spd: float = flat.length()
		if spd > 0.0:
			var new_spd: float = maxf(0.0, spd - ground_friction * delta)
			var dir: Vector2 = flat.normalized() * new_spd
			velocity.x = dir.x
			velocity.z = dir.y
