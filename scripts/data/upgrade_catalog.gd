class_name UpgradeCatalog
extends RefCounted

const CHOICES := 4

# Level-up rewards are pure stat grants now, so they read from the same sheet
# the shop items feed. Rarity decides how big the grant is, not what it does.
static var _cache: Array[Dictionary] = []

static func pool() -> Array[Dictionary]:
	if _cache.is_empty(): _cache = _definitions()
	return _cache

static func _definitions() -> Array[Dictionary]:
	return [
		{"title":"HEAVY HANDS", "stats":{"damage":5.0}, "rarity":"COMMON"},
		{"title":"QUICK HANDS", "stats":{"attack_speed":5.0}, "rarity":"COMMON"},
		{"title":"SECOND HELPING", "stats":{"max_hp":8.0}, "rarity":"COMMON"},
		{"title":"THICK SKIN", "stats":{"armor":1.0}, "rarity":"COMMON"},
		{"title":"ELBOWS OUT", "stats":{"knockback":3.0}, "rarity":"COMMON"},
		{"title":"COLD SHOULDER", "stats":{"slow":5.0}, "rarity":"RARE"},
		{"title":"LONG ARMS", "stats":{"pickup_radius":28.0}, "rarity":"COMMON"},
		{"title":"SLOW CLOT", "stats":{"hp_regen":0.1}, "rarity":"COMMON"},
		{"title":"RUN OR DIE", "stats":{"speed":6.0}, "rarity":"RARE"},
		{"title":"WEAK SPOTS", "stats":{"crit_chance":4.0}, "rarity":"RARE"},
		{"title":"DEAD EYE", "stats":{"attack_range":12.0}, "rarity":"RARE"},
		{"title":"BLOODTHIRST", "stats":{"lifesteal":1.0}, "rarity":"RARE"},
		{"title":"GRAVE ROBBER", "stats":{"harvesting":3.0}, "rarity":"RARE"},
		{"title":"STITCHES", "stats":{"hp_regen":0.2}, "rarity":"RARE"},
		{"title":"LAST ONE STANDING", "stats":{"damage":12.0, "max_hp":8.0}, "rarity":"LEGENDARY"},
		{"title":"RED MIST", "stats":{"attack_speed":12.0, "crit_chance":4.0}, "rarity":"LEGENDARY"},
		{"title":"HARD TO KILL", "stats":{"armor":3.0, "dodge":3.0}, "rarity":"LEGENDARY"},
		{"title":"SECOND WIND", "stats":{"hp_regen":0.3, "max_hp":10.0}, "rarity":"LEGENDARY"},
	]

static func roll_choices(rng: RandomNumberGenerator, round_number: int, luck: float = 0.0) -> Array[Dictionary]:
	var everything := pool()
	var choices: Array[Dictionary] = []
	var guard := 0
	while choices.size() < CHOICES and guard < 200:
		guard += 1
		var roll := rng.randf()
		var legendary_odds: float = 0.04 + round_number * 0.004 + luck / 900.0
		var rare_odds: float = 0.28 + luck / 500.0
		var wanted := "LEGENDARY" if roll < legendary_odds else ("RARE" if roll < rare_odds else "COMMON")
		var candidates := everything.filter(func(item: Dictionary) -> bool: return item.rarity == wanted)
		var candidate: Dictionary = candidates[rng.randi_range(0, candidates.size() - 1)]
		if not choices.any(func(item: Dictionary) -> bool: return item.title == candidate.title):
			choices.append(candidate)
	return choices

static func describe(choice: Dictionary) -> String:
	return ItemCatalog.describe(choice)
