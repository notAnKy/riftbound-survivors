class_name EnemyCatalog
extends RefCounted

# `goo` is what comes out of it. `weight` is how much of a shove it feels, and
# `radius` is both how big it is to hit and how big it is drawn. Ranges are in paces, the unit speeds are in.
#
# `share` is how often it turns up next to an ordinary one. Anything that hurts
# from a distance has a small one: it survives at the back while the crowd at
# the front dies, so at even odds a late wave is all bullets and no slimes.
#
# One entry per enemy. `hp`/`speed` are multipliers against the round curve;
# `unlock_round` is the first round the type can appear in.
#
# The unlock rounds are deliberately one apart from wave 5 onward. Wave 5
# already carries the first boss and the spawn-batch step, and stacking two
# new enemy types onto wave 6 as well is what made it a wall.
static var _cache: Array[Dictionary] = []
static var _by_id: Dictionary = {}
static var _bosses: Array[Dictionary] = []

static func all() -> Array[Dictionary]:
	if _cache.is_empty(): _build()
	return _cache

static func _build() -> void:
	_cache = _definitions()
	_by_id = {}
	for def in _cache: _by_id[String(def.id)] = def

static func _definitions() -> Array[Dictionary]:
	return [
		{"id":"husk", "name":"HUSK", "texture":"e_husk", "behaviour":"chase",
			"hp":1.0, "speed":1.0, "radius":19.0, "damage":8.0,
			"cooldown":0.8, "material":1, "goo":Color("a3cf4c"), "unlock_round":1},
		{"id":"runner", "name":"RIPPER", "texture":"e_runner", "behaviour":"weave",
			"hp":0.82, "speed":1.5, "radius":17.0, "damage":6.0,
			"cooldown":0.7, "material":1, "goo":Color("f0a92e"), "unlock_round":2},
		{"id":"gunner", "name":"GUNNER", "texture":"e_gunner", "behaviour":"shooter",
			"hp":1.1, "speed":0.86, "radius":20.0, "damage":7.0,
			"cooldown":2.3, "material":2, "goo":Color("8595b3"), "unlock_round":3, "share":0.6,
			"range":230.0, "bullet_speed":300.0},
		{"id":"brute", "name":"BRUTE", "texture":"e_brute", "behaviour":"chase",
			"hp":3.6, "speed":0.56, "radius":31.0, "damage":16.0, "weight":0.55,
			"cooldown":1.1, "material":3, "goo":Color("a3402e"), "unlock_round":4},
		{"id":"splitter", "name":"SWALLOWER", "texture":"e_splitter", "behaviour":"chase",
			"hp":2.1, "speed":0.9, "radius":25.0, "damage":9.0,
			"cooldown":0.9, "material":2, "goo":Color("4fb8a8"), "unlock_round":5,
			"splits":{"into":"husk", "count":2}},
		{"id":"marauder", "name":"CUTTHROAT", "texture":"e_marauder", "behaviour":"chase",
			"hp":1.8, "speed":1.15, "radius":21.0, "damage":11.0,
			"cooldown":0.9, "material":2, "goo":Color("a12a2c"), "unlock_round":6},
		{"id":"spitter", "name":"SPOREHEAD", "texture":"e_spitter", "behaviour":"lobber",
			"hp":1.4, "speed":0.8, "radius":22.0, "damage":9.0,
			"cooldown":3.6, "material":2, "goo":Color("a8cc4a"), "unlock_round":7, "share":0.45,
			"range":300.0, "blast":92.0, "flight":1.0},
		{"id":"bloater", "name":"BLOATER", "texture":"e_bloater", "behaviour":"chase",
			"hp":1.3, "speed":1.0, "radius":24.0, "damage":5.0,
			"cooldown":1.0, "material":2, "goo":Color("d9402f"), "unlock_round":8,
			"explodes":{"radius":165.0, "damage":26.0}},
		{"id":"charger", "name":"GORER", "texture":"e_charger", "behaviour":"charge",
			"hp":1.35, "speed":0.75, "radius":24.0, "damage":15.0, "weight":0.7,
			"cooldown":1.2, "material":3, "goo":Color("a12a2c"), "unlock_round":9,
			"charge_range":340.0, "charge_speed":5.4, "charge_windup":0.65, "charge_time":0.5},
		{"id":"warden", "name":"WRAITH", "texture":"e_warden", "behaviour":"weave", "floats":true,
			"hp":1.5, "speed":1.25, "radius":20.0, "damage":10.0,
			"cooldown":0.85, "material":2, "goo":Color("b9bdd6"), "unlock_round":11},
		{"id":"mender", "name":"SAWBONES", "texture":"e_mender", "behaviour":"healer",
			"hp":1.6, "speed":0.95, "radius":20.0, "damage":6.0,
			"cooldown":2.6, "material":3, "goo":Color("b3303a"), "unlock_round":12, "share":0.4,
			"range":330.0, "heal_reach":240.0, "heal_share":0.16},
	]

static func get_enemy(id: String) -> Dictionary:
	if _by_id.is_empty(): _build()
	return _by_id.get(id, _cache[0])

# One per five waves, each with its own list of attacks, so no two boss fights in
# a run are the same fight. `rage` is what it adds at two thirds of its health and
# again at one third.
static func bosses() -> Array[Dictionary]:
	if _bosses.is_empty(): _bosses = _boss_definitions()
	return _bosses

static func _boss_definitions() -> Array[Dictionary]:
	return [
		{"id":"riftlord", "name":"THE ROT KING", "title":"He ate the last king", "texture":"e_riftlord", "behaviour":"boss",
			"hp":1.0, "speed":1.0, "radius":66.0, "damage":18.0, "weight":0.12,
			"cooldown":1.1, "material":45, "goo":Color("7fae3a"), "unlock_round":5,
			"patterns":["leap", "star", "slam"], "rage":[["quake", "summon"], ["rush", "cross"]]},
		{"id":"voidcaller", "name":"THE BONE WITCH", "title":"She is saving a place for your skull", "texture":"e_voidcaller", "behaviour":"shooter",
			"hp":1.0, "speed":1.15, "radius":60.0, "damage":17.0, "weight":0.12,
			"cooldown":1.3, "material":60, "goo":Color("a12a2c"), "unlock_round":10,
			"range":330.0, "bullet_speed":360.0, "patterns":["spiral", "rain", "star"], "rage":[["cage", "summon"], ["whirl", "leap"]], "brood":"runner"},
		{"id":"hollowking", "name":"THE FROZEN TYRANT", "title":"Dead a thousand years. Still angry", "texture":"e_hollowking", "behaviour":"boss",
			"hp":1.0, "speed":1.05, "radius":70.0, "damage":24.0, "weight":0.08,
			"cooldown":1.1, "material":80, "goo":Color("6fb4dc"), "unlock_round":15,
			"patterns":["slam", "aimed", "rush", "ring"], "rage":[["quake", "rain"], ["wall", "leap"]]},
		{"id":"riftmother", "name":"MOTHER OF THE PIT", "title":"Every one of them was hers", "texture":"e_riftmother", "behaviour":"boss",
			"hp":1.0, "speed":0.9, "radius":76.0, "damage":24.0, "weight":0.05,
			"cooldown":1.1, "material":120, "goo":Color("ee5a22"), "unlock_round":20,
			"patterns":["summon", "spiral", "leap", "ring"], "rage":[["rush", "rain", "quake"], ["whirl", "cage", "wall"]], "brood":"runner"},
	]

static func boss(round_number: int = 5) -> Dictionary:
	var index: int = maxi(0, int(round_number / 5) - 1)
	var list := bosses()
	return list[index % list.size()]

static func pick(rng: RandomNumberGenerator, options: Array[Dictionary]) -> Dictionary:
	var total := 0.0
	for def in options: total += float(def.get("share", 1.0))
	var roll := rng.randf() * total
	for def in options:
		roll -= float(def.get("share", 1.0))
		if roll <= 0.0: return def
	return options[-1]

static func available(round_number: int) -> Array[Dictionary]:
	return all().filter(func(def: Dictionary) -> bool: return round_number >= int(def.unlock_round))
