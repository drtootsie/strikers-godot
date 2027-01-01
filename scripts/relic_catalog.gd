class_name RelicCatalog
extends RefCounted

static func get_all_relics() -> Array[Dictionary]:
	return [
		{"id": "capacitor_cleats", "name": "Capacitor Cleats", "desc": "+1.5 Speed", "stat": "speed", "add": 1.5},
		{"id": "overcharged_core", "name": "Overcharged Core", "desc": "+3.5 Shot Power", "stat": "shot_power", "add": 3.5},
		{"id": "titanium_guards", "name": "Titanium Shin Guards", "desc": "+3.0 Tackle Force", "stat": "tackle_force", "add": 3.0},
		{"id": "ricochet_magnets", "name": "Ricochet Magnets", "desc": "+0.25 Pass Skill", "stat": "pass_skill", "add": 0.25},
		{"id": "adrenaline_surge", "name": "Adrenaline Surge", "desc": "+1.2 Speed", "stat": "speed", "add": 1.2},
		{"id": "golden_boot", "name": "Golden Boot", "desc": "+4.0 Shot Power", "stat": "shot_power", "add": 4.0},
		{"id": "ice_spikes", "name": "Ice Spikes", "desc": "+2.5 Tackle Force", "stat": "tackle_force", "add": 2.5},
		{"id": "twin_splitter", "name": "Twin Ball Splitter", "desc": "+0.3 Pass Skill", "stat": "pass_skill", "add": 0.3},
	]

static func get_relic(relic_id: String) -> Dictionary:
	for r: Dictionary in get_all_relics():
		if String(r.get("id", "")) == relic_id:
			return r
	return {}

static func roll_draft_choices(seed_val: int, count: int = 3, owned_ids: Array[String] = []) -> Array[Dictionary]:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	var pool: Array[Dictionary] = []
	for r: Dictionary in get_all_relics():
		var rid: String = String(r.get("id", ""))
		if not owned_ids.has(rid):
			pool.append(r)
	if pool.is_empty():
		pool = get_all_relics()

	# Fisher-Yates shuffle
	for i: int in range(pool.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var tmp: Dictionary = pool[i]
		pool[i] = pool[j]
		pool[j] = tmp

	var choices: Array[Dictionary] = []
	for k: int in range(mini(count, pool.size())):
		choices.append(pool[k])
	return choices

static func compute_modified_stats(base_stats: Dictionary, owned_ids: Array[String]) -> Dictionary:
	var out: Dictionary = {
		"speed": float(base_stats.get("speed", 8.0)),
		"shot_power": float(base_stats.get("shot_power", 16.0)),
		"tackle_force": float(base_stats.get("tackle_force", 12.0)),
		"pass_skill": float(base_stats.get("pass_skill", 1.0)),
	}
	for rid: String in owned_ids:
		var relic: Dictionary = get_relic(rid)
		if relic.is_empty():
			continue
		var stat_key: String = String(relic.get("stat", ""))
		var add_val: float = float(relic.get("add", 0.0))
		if out.has(stat_key):
			out[stat_key] = float(out.get(stat_key, 0.0)) + add_val
	return out
