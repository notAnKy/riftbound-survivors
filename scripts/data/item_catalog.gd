class_name ItemCatalog
extends RefCounted

# Passive items. `stats` is a flat additive modifier.
#
# The plain ones are small and honest. Anything that would shape a build takes
# something back, and what it takes is never the thing it gives, so the same item
# is a bargain for one rack and a mistake for another.
#
# `per` makes an item scale off the rest of the build:
#   {"stat": "damage", "amount": 4.0, "of": "weapons"}  = +4% damage per
#   weapon held. `of` is counted by GameSession.synergy_count, and because
#   the count changes whenever the inventory does, the whole stat sheet is
#   rebuilt from scratch rather than added to once.
#
# `min_round` gates the stronger items out of the first shop.
static var _cache: Array[Dictionary] = []
static var _by_id: Dictionary = {}

# How special something is, read off its price tag.
static func rarity(def: Dictionary) -> String:
	var price := int(def.price)
	return "LEGENDARY" if price >= 40 else ("RARE" if price >= 26 else "COMMON")

static func all() -> Array[Dictionary]:
	if _cache.is_empty(): _build()
	return _cache

static func _build() -> void:
	_cache = _definitions()
	_by_id = {}
	for def in _cache: _by_id[String(def.id)] = def

static func _definitions() -> Array[Dictionary]:
	return [
		{"id":"scrap_plate", "name":"POT LID", "price":18, "min_round":1,
			"stats":{"armor":2.0}, "color":Color("b6c6e8")},
		{"id":"focus_lens", "name":"DUMBBELL", "price":16, "min_round":1,
			"stats":{"damage":6.0}, "color":Color("ff8d6d")},
		{"id":"coil_spring", "name":"ARMY BOOTS", "price":13, "min_round":1,
			"stats":{"speed":6.0}, "color":Color("8cffd1")},
		{"id":"hair_trigger", "name":"COFFEE", "price":18, "min_round":1,
			"stats":{"attack_speed":9.0, "max_hp":-3.0}, "color":Color("ffd166")},
		{"id":"ration_pack", "name":"RAW MEAT", "price":16, "min_round":1,
			"stats":{"max_hp":10.0}, "color":Color("69f4d4")},
		{"id":"magnet_core", "name":"MAGNET", "price":11, "min_round":1,
			"stats":{"pickup_radius":30.0}, "color":Color("8cffd1")},
		{"id":"honed_edge", "name":"BULLSEYE", "price":20, "min_round":2,
			"stats":{"crit_chance":5.0}, "color":Color("ffcf77")},
		{"id":"long_barrel", "name":"SPYGLASS", "price":17, "min_round":2,
			"stats":{"attack_range":16.0, "attack_speed":-3.0}, "color":Color("82b7ff")},
		{"id":"ghost_step", "name":"CROW FEATHER", "price":30, "min_round":3,
			"stats":{"dodge":5.0, "max_hp":-5.0}, "color":Color("bf8cff")},
		{"id":"leech_rune", "name":"FANGS", "price":32, "min_round":3,
			"stats":{"lifesteal":2.0, "armor":-1.0}, "color":Color("ff718b")},
		{"id":"salvage_rig", "name":"PIGGY BANK", "price":19, "min_round":3,
			"stats":{"harvesting":5.0, "damage":-3.0}, "color":Color("ffd166")},
		{"id":"repair_field", "name":"BANDAGE", "price":30, "min_round":4,
			"stats":{"hp_regen":0.2}, "color":Color("69f4d4")},
		{"id":"vital_spring", "name":"BLOOD BAG", "price":38, "min_round":3,
			"stats":{"hp_regen":0.4, "speed":-5.0}, "color":Color("8cffd1")},
		{"id":"impact_core", "name":"BOXING GLOVE", "price":26, "min_round":2,
			"stats":{"knockback":6.0, "attack_speed":-3.0}, "color":Color("ffcc70")},
		{"id":"cryo_round", "name":"ICE CUBE", "price":30, "min_round":3,
			"stats":{"slow":9.0, "damage":-4.0}, "color":Color("82b7ff")},
		{"id":"lucky_coin", "name":"CLOVER", "price":15, "min_round":4,
			"stats":{"luck":12.0}, "color":Color("ffe09b")},
		{"id":"war_drum", "name":"WAR DRUM", "price":34, "min_round":5,
			"stats":{"damage":12.0, "attack_speed":6.0, "max_hp":-12.0},
			"color":Color("ff6d8d")},
		{"id":"bulwark", "name":"RIOT SHIELD", "price":44, "min_round":5,
			"stats":{"armor":5.0, "max_hp":12.0, "speed":-8.0},
			"color":Color("b6c6e8")},
		{"id":"overclock", "name":"ADRENALINE", "price":36, "min_round":6,
			"stats":{"attack_speed":18.0, "crit_chance":4.0, "armor":-4.0},
			"color":Color("ffcc70")},

		{"id":"spike_shell", "name":"BARBED WIRE", "price":24, "min_round":2,
			"stats":{"thorns":14.0, "speed":-3.0}, "color":Color("9fe07a")},
		{"id":"jet_boots", "name":"ROCKET BOOTS", "price":22, "min_round":2,
			"stats":{"cooldowns":14.0, "speed":5.0, "armor":-1.0}, "color":Color("ff9d5c")},
		{"id":"ember_heart", "name":"MOLOTOV", "price":32, "min_round":3,
			"stats":{"burn":4.0, "attack_range":-5.0}, "color":Color("ff8a4c")},
		{"id":"rift_battery", "name":"ALARM CLOCK", "price":34, "min_round":4,
			"stats":{"cooldowns":30.0, "max_hp":-6.0}, "color":Color("c98bff")},
		{"id":"glass_heart", "name":"BROKEN HEART", "price":36, "min_round":4,
			"stats":{"damage":18.0, "max_hp":-18.0}, "color":Color("ff9fc4")},
		{"id":"twin_chamber", "name":"SECOND BARREL", "price":46, "min_round":5,
			"stats":{"multishot":20.0, "damage":-7.0}, "color":Color("6fd3ff")},

		{"id":"arsenal_link", "name":"TOOLBOX", "price":26, "min_round":2,
			"stats":{"speed":-4.0}, "per":{"stat":"damage", "amount":3.0, "of":"weapons"},
			"color":Color("62e8ff")},
		{"id":"lone_wolf", "name":"DOG TAGS", "price":28, "min_round":2,
			"stats":{"armor":-2.0}, "per":{"stat":"damage", "amount":10.0, "of":"empty_slots"},
			"color":Color("ff8d6d")},
		{"id":"hoarder", "name":"BACKPACK", "price":34, "min_round":3,
			"stats":{"speed":-6.0}, "per":{"stat":"armor", "amount":0.4, "of":"items"},
			"color":Color("b6c6e8")},
		{"id":"duelist", "name":"WHETSTONE", "price":30, "min_round":3,
			"stats":{"attack_range":-6.0}, "per":{"stat":"attack_speed", "amount":6.0, "of":"melee"},
			"color":Color("ff6d8d")},
		{"id":"quartermaster", "name":"AMMO BOX", "price":34, "min_round":4,
			"stats":{"damage":-4.0}, "per":{"stat":"max_hp", "amount":1.5, "of":"items"},
			"color":Color("69f4d4")},
		{"id":"field_medic", "name":"FIRST AID KIT", "price":40, "min_round":4,
			"stats":{"attack_speed":-5.0}, "per":{"stat":"hp_regen", "amount":0.04, "of":"items"},
			"color":Color("69f4d4")},
	]

static func get_item(id: String) -> Dictionary:
	if _by_id.is_empty(): _build()
	return _by_id.get(id, _cache[0])

static func available(round_number: int) -> Array[Dictionary]:
	return all().filter(func(def: Dictionary) -> bool:
		return round_number >= int(def.min_round))

const PER_LABEL := {
	"weapons": "weapon held", "items": "item held",
	"melee": "melee weapon", "empty_slots": "empty slot",
}

# "+8% Damage, -10 Max HP" for the shop card and the item list.
static func describe(def: Dictionary) -> String:
	var parts: Array[String] = []
	if def.has("per"):
		var per: Dictionary = def.per
		var name := String(per.stat)
		var suffix := "%" if name in Stats.PERCENT else ""
		parts.append("+%s%s %s per %s" % [_trim(float(per.amount)), suffix,
			Stats.LABELS.get(name, name), PER_LABEL.get(String(per.of), String(per.of))])
	for key in def.stats:
		var name := String(key)
		var amount := float(def.stats[key])
		var suffix := "%" if name in Stats.PERCENT else ""
		var label: String = Stats.LABELS.get(name, name)
		parts.append("%s%s%s %s" % ["+" if amount > 0.0 else "", _trim(amount), suffix, label])
	return ", ".join(parts)

static func _trim(amount: float) -> String:
	if is_equal_approx(amount, round(amount)): return str(int(round(amount)))
	return "%.1f" % amount if is_equal_approx(amount * 10.0, round(amount * 10.0)) else "%.2f" % amount
