class_name PowerUpCrate
extends Node3D

signal collected(collector_id: int, powerup_type: int)

enum PowerUpType {
	TURBO_BOOST,
	LIGHTNING_BOLT,
	FREEZE_SHELL,
	SHIELD_ORB,
	BOMB_BLAST,
}

@export var pickup_radius: float = 1.25
@export var spin_speed: float = 1.8

var powerup_type: PowerUpType = PowerUpType.TURBO_BOOST
var is_active: bool = true
var _mesh: MeshInstance3D = null

func _ready() -> void:
	_build_visual()

func _build_visual() -> void:
	if _mesh != null:
		return
	_mesh = MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.9, 0.9, 0.9)
	_mesh.mesh = box
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#F59E0B")
	mat.emission_enabled = true
	mat.emission = Color("#FBBF24") * 0.55
	_mesh.material_override = mat
	_mesh.position = Vector3(0.0, 0.55, 0.0)
	add_child(_mesh)

func _process(delta: float) -> void:
	if is_active and _mesh != null:
		_mesh.rotate_y(spin_speed * delta)

func spawn_with_seed(rng: RandomNumberGenerator, spawn_pos: Vector3) -> void:
	position = Vector3(spawn_pos.x, 0.0, spawn_pos.z)
	var idx: int = rng.randi_range(0, PowerUpType.size() - 1)
	powerup_type = idx as PowerUpType
	is_active = true
	visible = true

func try_collect(collector_id: int, collector_pos: Vector3) -> Dictionary:
	if not is_active:
		return {"collected": false}
	var flat_dist: float = Vector2(position.x, position.z).distance_to(Vector2(collector_pos.x, collector_pos.z))
	if flat_dist > pickup_radius:
		return {"collected": false}
	is_active = false
	visible = false
	collected.emit(collector_id, int(powerup_type))
	return get_effect_payload(powerup_type)

static func get_effect_payload(ptype: PowerUpType) -> Dictionary:
	match ptype:
		PowerUpType.TURBO_BOOST:
			return {"collected": true, "type": int(ptype), "name": "Turbo Boost", "speed_mult": 1.45, "duration": 4.0}
		PowerUpType.LIGHTNING_BOLT:
			return {"collected": true, "type": int(ptype), "name": "Lightning Bolt", "stun_duration": 1.3, "target_all_opponents": true}
		PowerUpType.FREEZE_SHELL:
			return {"collected": true, "type": int(ptype), "name": "Freeze Shell", "freeze_duration": 2.2, "projectile_speed": 18.0}
		PowerUpType.SHIELD_ORB:
			return {"collected": true, "type": int(ptype), "name": "Shield Orb", "shield_duration": 5.0, "reflect_tackles": true}
		PowerUpType.BOMB_BLAST:
			return {"collected": true, "type": int(ptype), "name": "Bomb Blast", "blast_radius": 4.5, "knockback": 14.0}
	return {"collected": true, "type": int(ptype), "name": "Unknown"}
