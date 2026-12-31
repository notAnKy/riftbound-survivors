class_name GunCatalog
extends RefCounted

# The armory picks which weapon a run starts with. Each entry points at a
# WeaponCatalog id; the cost and unlock live here because they are profile
# progression, not weapon balance.
static var _cache: Array[Dictionary] = []

static func all() -> Array[Dictionary]:
	if _cache.is_empty(): _cache = _definitions()
	return _cache

static func _definitions() -> Array[Dictionary]:
	return [
		{"name": "POPGUN", "description": "Good at everything, a bit", "cost":0, "weapon":"pistol", "color": Color("e0a765")},
		{"name": "STAR WAND", "description": "Goes through three at once", "cost":25, "weapon":"wand", "color": Color("f7c545")},
		{"name": "SHOTGUN", "description": "Wait until they are close", "cost":50, "weapon":"shotgun", "color": Color("f0913a")},
		{"name": "SWORD", "description": "Get close, stay close", "cost":70, "weapon":"blade", "color": Color("d9e2f2")},
		{"name": "STORM JAR", "description": "Lightning that hops about", "cost":110, "weapon":"tesla", "color": Color("8fd3ee")},
		{"name": "FIREWORKS", "description": "Slow, loud, enormous", "cost":160, "weapon":"launcher", "color": Color("5a9fd8")},
	]

static func get_gun(index: int) -> Dictionary:
	return all()[clampi(index, 0, all().size() - 1)]
