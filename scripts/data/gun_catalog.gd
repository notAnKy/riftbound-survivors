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
		{"name": "PLASMA BLASTER", "description": "Fast energy bolts", "cost":0, "weapon":"pistol", "color": Color("62e8ff")},
		{"name": "RUNE WAND", "description": "Piercing arcane bolts", "cost":25, "weapon":"wand", "color": Color("bf8cff")},
		{"name": "VOID SHOTGUN", "description": "Wide close-range blast", "cost":50, "weapon":"shotgun", "color": Color("ffcc70")},
		{"name": "RIFT BLADE", "description": "Get close, stay close", "cost":70, "weapon":"blade", "color": Color("ff6d8d")},
		{"name": "TESLA COIL", "description": "Lightning that leaps", "cost":110, "weapon":"tesla", "color": Color("8fd0ff")},
		{"name": "RIFT LAUNCHER", "description": "Slow, loud, enormous", "cost":160, "weapon":"launcher", "color": Color("ff9d5c")},
	]

static func get_gun(index: int) -> Dictionary:
	return all()[clampi(index, 0, all().size() - 1)]
