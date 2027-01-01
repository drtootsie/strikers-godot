class_name TeamCaptain
extends RefCounted

static func get_roster() -> Array[Dictionary]:
	return [
		{
			"id": "volt_striker",
			"name": "Volt Striker",
			"ability": "Arc Dash",
			"color": Color("#38BDF8"),
			"stats": {"speed": 9.5, "shot_power": 18.0, "tackle_force": 12.0, "pass_skill": 1.1},
		},
		{
			"id": "glacier_keeper",
			"name": "Glacier Keeper",
			"ability": "Cryo Wall",
			"color": Color("#67E8F9"),
			"stats": {"speed": 7.8, "shot_power": 16.5, "tackle_force": 15.0, "pass_skill": 1.25},
		},
		{
			"id": "blaze_bruiser",
			"name": "Blaze Bruiser",
			"ability": "Meteor Strike",
			"color": Color("#FB7185"),
			"stats": {"speed": 8.2, "shot_power": 22.0, "tackle_force": 17.5, "pass_skill": 0.9},
		},
		{
			"id": "phantom_wing",
			"name": "Phantom Wing",
			"ability": "Blink Pass",
			"color": Color("#C084FC"),
			"stats": {"speed": 10.2, "shot_power": 16.0, "tackle_force": 11.0, "pass_skill": 1.4},
		},
	]

static func get_captain(captain_id: String) -> Dictionary:
	for cap: Dictionary in get_roster():
		if String(cap.get("id", "")) == captain_id:
			return cap
	return get_roster()[0]
