class_name CharacterCatalog
extends RefCounted

# hp and speed are the run baseline; `stats` is layered on top as modifiers.
# `slots` and `kinds` are what turn a character into a strategy rather than a
# stat block: fewer weapons, or only one verb allowed, forces a whole build.
# `texture` is the character's own art in assets/sprites.
# An empty `kinds` means no restriction. `weapon` is the fallback starting
# weapon when the armory pick is not allowed.
static var _cache: Array[Dictionary] = []

static func all() -> Array[Dictionary]:
	if _cache.is_empty(): _cache = _definitions()
	return _cache

static func _definitions() -> Array[Dictionary]:
	return [
		{"name":"GRUNT", "texture":"char_runner", "description":"No plan, no fear, no way home", "cost":0,
			"hp":100.0, "speed":290.0, "slots":6, "kinds":[], "weapon":"pistol",
			"stats":{}, "color":Color("e0503f")},
		{"name":"HEX", "texture":"char_warden", "description":"Hits like a curse, breaks like glass", "cost":30,
			"hp":80.0, "speed":280.0, "slots":6, "kinds":[], "weapon":"wand",
			"stats":{"damage":22.0, "crit_chance":5.0, "armor":-3.0}, "color":Color("9a6bc9")},
		{"name":"BJORN", "texture":"char_revenant", "description":"Hard to kill. Many have tried", "cost":60,
			"hp":145.0, "speed":250.0, "slots":6, "kinds":[], "weapon":"pistol",
			"stats":{"armor":10.0, "damage":-8.0, "hp_regen":0.8}, "color":Color("d2a04a")},
		{"name":"SHADE", "texture":"char_dancer", "description":"Blades, hammers and spike balls. Close enough to smell them", "cost":80,
			"hp":110.0, "speed":350.0, "slots":6, "kinds":["melee", "orbital"], "weapon":"blade",
			"stats":{"damage":25.0, "attack_speed":15.0, "dodge":10.0, "armor":4.0}, "color":Color("48506b")},
		{"name":"SARGE", "texture":"char_siege", "description":"Three weapons. Each one is a cannon", "cost":110,
			"hp":130.0, "speed":215.0, "slots":3, "kinds":[], "weapon":"rifle",
			"stats":{"damage":90.0, "attack_speed":-15.0, "armor":6.0}, "color":Color("8aa055")},
		{"name":"SCRAPPER", "texture":"char_scav", "description":"Robs the dead. Fights like one too", "cost":90,
			"hp":95.0, "speed":300.0, "slots":6, "kinds":[], "weapon":"smg",
			"stats":{"harvesting":6.0, "luck":30.0, "pickup_radius":60.0, "damage":-15.0},
			"color":Color("f0913a")}
	]

static func get_character(index: int) -> Dictionary:
	return all()[clampi(index, 0, all().size() - 1)]
