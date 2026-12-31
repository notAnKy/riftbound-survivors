class_name EnemyCatalog
extends RefCounted

# `goo` is what comes out of it and `foot` the colour of its feet. `weight` is
# how much of a shove it feels. Ranges are in paces, the unit speeds are in.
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
			"hp":1.0, "speed":1.0, "radius":17.0, "scale":0.92, "damage":8.0,
			"cooldown":0.8, "material":1, "goo":Color("7fd63f"), "foot":Color("4f9a33"), "unlock_round":1},
		{"id":"runner", "name":"RUNNER", "texture":"e_runner", "behaviour":"weave",
			"hp":0.82, "speed":1.5, "radius":15.0, "scale":0.86, "damage":6.0,
			"cooldown":0.7, "material":1, "goo":Color("48b4ff"), "foot":Color("2268c9"), "unlock_round":2},
		{"id":"gunner", "name":"GUNNER", "texture":"e_gunner", "behaviour":"shooter",
			"hp":1.1, "speed":0.86, "radius":16.0, "scale":0.92, "damage":7.0,
			"cooldown":1.5, "material":2, "goo":Color("9aa6cc"), "foot":Color("4c5578"), "unlock_round":3,
			"range":230.0, "bullet_speed":300.0},
		{"id":"brute", "name":"BRUTE", "texture":"e_brute", "behaviour":"chase",
			"hp":3.6, "speed":0.56, "radius":27.0, "scale":1.4, "damage":16.0, "weight":0.55,
			"cooldown":1.1, "material":3, "goo":Color("ff8a3a"), "foot":Color("a8481c"), "unlock_round":4},
		{"id":"splitter", "name":"SPLITTER", "texture":"e_splitter", "behaviour":"chase",
			"hp":2.1, "speed":0.9, "radius":22.0, "scale":1.2, "damage":9.0,
			"cooldown":0.9, "material":2, "goo":Color("b4ee3a"), "foot":Color("6f9e1c"), "unlock_round":5,
			"splits":{"into":"husk", "count":2}},
		{"id":"marauder", "name":"MARAUDER", "texture":"e_marauder", "behaviour":"chase",
			"hp":1.8, "speed":1.15, "radius":18.0, "scale":1.02, "damage":11.0,
			"cooldown":0.9, "material":2, "goo":Color("8a55d8"), "foot":Color("4a2a80"), "unlock_round":6},
		{"id":"spitter", "name":"SPITTER", "texture":"e_spitter", "behaviour":"lobber",
			"hp":1.4, "speed":0.8, "radius":18.0, "scale":1.0, "damage":9.0,
			"cooldown":3.0, "material":2, "goo":Color("e566dc"), "foot":Color("8a2a90"), "unlock_round":7,
			"range":300.0, "blast":92.0, "flight":1.0},
		{"id":"bloater", "name":"BLOATER", "texture":"e_bloater", "behaviour":"chase",
			"hp":1.3, "speed":1.0, "radius":20.0, "scale":1.1, "damage":5.0,
			"cooldown":1.0, "material":2, "goo":Color("ff5a5f"), "foot":Color("a82a42"), "unlock_round":8,
			"explodes":{"radius":165.0, "damage":26.0}},
		{"id":"charger", "name":"CHARGER", "texture":"e_charger", "behaviour":"charge",
			"hp":1.35, "speed":0.75, "radius":19.0, "scale":1.08, "damage":15.0, "weight":0.7,
			"cooldown":1.2, "material":3, "goo":Color("f2c230"), "foot":Color("a87a12"), "unlock_round":9,
			"charge_range":340.0, "charge_speed":5.4, "charge_windup":0.65, "charge_time":0.5},
		{"id":"warden", "name":"WARDEN", "texture":"e_warden", "behaviour":"weave", "floats":true,
			"hp":1.5, "speed":1.25, "radius":17.0, "scale":0.98, "damage":10.0,
			"cooldown":0.85, "material":2, "goo":Color("38d8b8"), "foot":Color.WHITE, "unlock_round":11},
		{"id":"mender", "name":"MENDER", "texture":"e_mender", "behaviour":"healer", "floats":true,
			"hp":1.6, "speed":0.95, "radius":16.0, "scale":0.95, "damage":6.0,
			"cooldown":2.6, "material":3, "goo":Color("ffe08a"), "foot":Color.WHITE, "unlock_round":12,
			"range":330.0, "heal_reach":240.0, "heal_share":0.16},
	]

static func get_enemy(id: String) -> Dictionary:
	if _by_id.is_empty(): _build()
	return _by_id.get(id, _cache[0])

# One per five waves, each with its own list of attacks, so no two boss fights in
# a run are the same fight.
static func bosses() -> Array[Dictionary]:
	if _bosses.is_empty(): _bosses = _boss_definitions()
	return _bosses

static func _boss_definitions() -> Array[Dictionary]:
	return [
		{"id":"riftlord", "name":"RIFTLORD", "title":"First through the breach", "texture":"e_riftlord", "behaviour":"boss",
			"hp":1.0, "speed":1.0, "radius":52.0, "scale":2.4, "damage":26.0, "weight":0.12,
			"cooldown":1.1, "material":25, "goo":Color("ff4a8c"), "foot":Color("8a1650"), "unlock_round":5,
			"patterns":["cross", "star", "slam"]},
		{"id":"voidcaller", "name":"VOIDCALLER", "title":"It has already seen you", "texture":"e_voidcaller", "behaviour":"shooter", "floats":true,
			"hp":1.0, "speed":1.15, "radius":48.0, "scale":2.3, "damage":19.0, "weight":0.12,
			"cooldown":1.3, "material":25, "goo":Color("8c62ff"), "foot":Color.WHITE, "unlock_round":10,
			"range":330.0, "bullet_speed":360.0, "patterns":["spiral", "rain", "star"]},
		{"id":"hollowking", "name":"HOLLOW KING", "title":"The furnace that walks", "texture":"e_hollowking", "behaviour":"boss",
			"hp":1.0, "speed":1.05, "radius":56.0, "scale":2.6, "damage":24.0, "weight":0.08,
			"cooldown":1.1, "material":32, "goo":Color("ff8a3a"), "foot":Color("2b3350"), "unlock_round":15,
			"patterns":["slam", "aimed", "ring", "rain"]},
		{"id":"riftmother", "name":"RIFTMOTHER", "title":"Every one of them was hers", "texture":"e_riftmother", "behaviour":"boss",
			"hp":1.0, "speed":0.9, "radius":60.0, "scale":2.9, "damage":24.0, "weight":0.05,
			"cooldown":1.1, "material":45, "goo":Color("c9a8ff"), "foot":Color("6b52c8"), "unlock_round":20,
			"patterns":["summon", "spiral", "ring", "rain", "slam"], "brood":"runner"},
	]

static func boss(round_number: int = 5) -> Dictionary:
	var index: int = maxi(0, int(round_number / 5) - 1)
	var list := bosses()
	return list[index % list.size()]

static func available(round_number: int) -> Array[Dictionary]:
	return all().filter(func(def: Dictionary) -> bool: return round_number >= int(def.unlock_round))
