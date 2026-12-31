class_name Stats
extends RefCounted

# The character sheet. Percent-style stats are stored as whole points, so
# damage = 25 means +25%, and everything that reads them goes through the
# multiplier helpers below rather than doing the /100 by hand.

const BASE := {
	"max_hp": 100.0,
	"hp_regen": 0.0,
	"lifesteal": 0.0,
	"damage": 0.0,
	"attack_speed": 0.0,
	"crit_chance": 5.0,
	"crit_damage": 100.0,
	"armor": 0.0,
	"dodge": 0.0,
	"speed": 0.0,
	"luck": 0.0,
	"harvesting": 0.0,
	"attack_range": 0.0,
	"pickup_radius": 0.0,
	"cooldowns": 0.0,
	"multishot": 0.0,
	"burn": 0.0,
	"thorns": 0.0,
}

const LABELS := {
	"max_hp": "Max HP",
	"hp_regen": "HP Regen",
	"lifesteal": "Lifesteal",
	"damage": "Damage",
	"attack_speed": "Attack Speed",
	"crit_chance": "Crit Chance",
	"crit_damage": "Crit Damage",
	"armor": "Armor",
	"dodge": "Dodge",
	"speed": "Speed",
	"luck": "Luck",
	"harvesting": "Harvesting",
	"attack_range": "Range",
	"pickup_radius": "Pickup Range",
	"knockback": "Knockback",
	"slow": "Slow",
	"cooldowns": "Dash & Stomp Rate",
	"multishot": "Extra Shot",
	"burn": "Burn",
	"thorns": "Thorns",
}

# Stats shown with a % sign in the UI.
const PERCENT := ["lifesteal", "damage", "attack_speed", "crit_chance",
	"crit_damage", "dodge", "speed", "luck", "attack_range", "slow",
	"cooldowns", "multishot"]

var values: Dictionary = {}

func _init() -> void:
	reset()

func reset() -> void:
	values = BASE.duplicate()

func get_stat(stat: String) -> float:
	return float(values.get(stat, 0.0))

func set_stat(stat: String, amount: float) -> void:
	values[stat] = amount

func add(stat: String, amount: float) -> void:
	values[stat] = get_stat(stat) + amount

func apply_dict(mods: Dictionary) -> void:
	for key in mods:
		add(String(key), float(mods[key]))

func format(stat: String) -> String:
	var amount := get_stat(stat)
	var suffix := "%" if stat in PERCENT else ""
	return "%s%d%s" % ["+" if amount > 0.0 else "", int(round(amount)), suffix]

# Diminishing returns, so stacking armor approaches but never reaches immunity.
# 30 armor halves incoming damage; doubling it again only gets to two thirds.
func damage_taken(amount: float) -> float:
	var armor := get_stat("armor")
	# Below nothing it works backwards, or an item that costs armor would be free
	# to anybody who had none.
	if armor < 0.0: return amount * (1.0 - armor / Balance.ARMOR_SOFTNESS)
	var taken := 1.0 - armor / (armor + Balance.ARMOR_SOFTNESS)
	# Floored, so armor can never be the whole answer on its own. It used to
	# stack multiplicatively with dodge and regen into total immunity.
	return amount * maxf(taken, Balance.ARMOR_MIN_TAKEN)

# Capped, for the same reason the armor curve is floored: every source of
# survivability multiplies with every other one.
func regen_per_second() -> float:
	return minf(maxf(get_stat("hp_regen"), 0.0), Balance.REGEN_CAP)

# How hard a hit shoves an enemy. 0 with no investment, so nothing changes for
# a build that never buys into it.
func knockback_force() -> float:
	return maxf(get_stat("knockback"), 0.0) * Balance.KNOCKBACK_PER_POINT

# The factor an enemy's speed is multiplied by on being hit, so 1.0 is no slow.
func slow_factor() -> float:
	var pct := minf(maxf(get_stat("slow"), 0.0) * Balance.SLOW_PER_POINT, Balance.SLOW_MAX)
	return 1.0 - pct / 100.0

# Capped, or enough dodge would make a run unloseable.
func dodges(rng: RandomNumberGenerator) -> bool:
	return rng.randf() * 100.0 < minf(get_stat("dodge"), Balance.DODGE_CAP)

func damage_multiplier() -> float:
	return maxf(0.1, 1.0 + get_stat("damage") / 100.0)

func attack_speed_multiplier() -> float:
	return maxf(0.2, 1.0 + get_stat("attack_speed") / 100.0)

func range_multiplier() -> float:
	return maxf(0.4, 1.0 + get_stat("attack_range") / 100.0)

func speed_multiplier() -> float:
	return maxf(0.3, 1.0 + get_stat("speed") / 100.0)

# What dash and nova cooldowns are multiplied by.
func cooldown_multiplier() -> float:
	return 1.0 / maxf(0.4, 1.0 + get_stat("cooldowns") / 100.0)

# Damage per second set alight by any hit, after the damage stat.
func burn_per_second() -> float:
	return maxf(get_stat("burn"), 0.0) * damage_multiplier()

# Whole shots for every full hundred, and a roll for the rest.
func extra_shots(rng: RandomNumberGenerator) -> int:
	var chance := maxf(get_stat("multishot"), 0.0)
	return int(chance / 100.0) + (1 if rng.randf() * 100.0 < fmod(chance, 100.0) else 0)

# Returns the damage multiplier for this shot: 1.0, or the crit multiplier.
func roll_crit(rng: RandomNumberGenerator) -> float:
	if rng.randf() * 100.0 < get_stat("crit_chance"):
		return 1.0 + get_stat("crit_damage") / 100.0
	return 1.0
