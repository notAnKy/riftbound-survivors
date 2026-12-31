class_name WeaponCatalog
extends RefCounted

# Weapons are defined once at tier 1; higher tiers are the same weapon scaled.
# That keeps the catalog small and makes combining three of a kind meaningful
# without hand-authoring four stat blocks per weapon.
#
# `kind` is the verb, and it is what stops every weapon being the same thing
# with different numbers:
#   ranged  - fires a projectile at the nearest target in reach
#   homing  - same, but the shot steers after its target
#   melee   - no projectile; sweeps an arc and knocks back what it hits
#   orbital - a shard circling the player, grinding whatever it passes over
#   chain   - lightning: no shot, jumps from body to body
#
# On top of that a shot can carry a `blast`, a `burn`, or `returns`. `look` is
# its silhouette (see Projectile._draw) and `punch` how hard firing it feels.
const MAX_TIER := 4
const TIER_DAMAGE := 1.75
const TIER_COOLDOWN := 0.91
const TIER_PRICE := 2.4
const TIER_NAMES := ["I", "II", "III", "IV"]
const KINDS := ["ranged", "homing", "melee", "orbital", "chain"]

# Weapon classes. Every weapon belongs to one or two, and holding several of a
# class pays an escalating bonus -- one step per weapon past the first, so two
# is one step and six is five. Most carry a cost, so stacking a class is a real
# decision rather than free value.
const CLASS_STEP_CAP := 5
const CLASSES := {
	"kinetic": {"name":"GUNNER", "color":Color("f0913a"),
		"per_step":{"attack_range":9.0}, "text":"+9% Range"},
	"arcane": {"name":"MAGIC", "color":Color("a272d8"),
		"per_step":{"damage":6.0}, "text":"+6% Damage"},
	"brutal": {"name":"HEAVY", "color":Color("e0503f"),
		"per_step":{"damage":8.5, "speed":-3.0}, "text":"+8.5% Damage, -3% Speed"},
	"swift": {"name":"QUICK", "color":Color("7fb84e"),
		"per_step":{"attack_speed":8.0, "damage":-2.5}, "text":"+8% Attack Speed, -2.5% Damage"},
	"void": {"name":"BLOODY", "color":Color("d8455a"),
		"per_step":{"lifesteal":1.1, "armor":-1.5}, "text":"+1.1% Lifesteal, -1.5 Armor"},
}

static func class_name_of(id: String) -> String:
	var list: Array = get_weapon(id).get("classes", [])
	return String(list[0]) if not list.is_empty() else ""

static func classes_of(id: String) -> Array:
	return get_weapon(id).get("classes", [])

# Every catalog below is rebuilt once and then handed out.
#
# These used to reconstruct the whole list -- Color constructors and all -- on
# every single call, and the lookups linear-searched the result. Weapon.def()
# goes through that on every draw and every shot: one pass over a six-weapon
# rack measured 0.72ms, which is a real slice of a frame spent rebuilding
# constants. Measured per call before caching: get_weapon 21us, get_item 26us,
# get_enemy 15us.
#
# The entries are shared from here on, so nothing may write into what these
# hand back. Nothing did when this was introduced -- every caller reads.
static var _cache: Array[Dictionary] = []
static var _by_id: Dictionary = {}

static func all() -> Array[Dictionary]:
	if _cache.is_empty(): _build()
	return _cache

static func _build() -> void:
	_cache = _definitions()
	_by_id = {}
	for def in _cache: _by_id[String(def.id)] = def

static func _definitions() -> Array[Dictionary]:
	return [
		{"id":"pistol", "look":"bolt", "punch":0.9, "classes":["kinetic"], "name":"PISTOL", "kind":"ranged", "sound":"light", "price":8,
			"damage":14.0, "cooldown":0.5, "range":330.0, "bullet_speed":700.0,
			"pierce":0, "shots":1, "spread":0.0, "color":Color("e0a765"),
			"text":"Old, loud, never jams"},
		{"id":"wand", "look":"star", "punch":0.9, "classes":["arcane"], "name":"HEX STAFF", "kind":"ranged", "sound":"medium", "price":14,
			"damage":24.0, "cooldown":0.85, "range":380.0, "bullet_speed":540.0,
			"pierce":2, "shots":1, "spread":0.0, "color":Color("8ff07a"),
			"text":"Curses pass through three of them"},
		{"id":"shotgun", "look":"pellet", "punch":1.5, "casing":true, "classes":["kinetic", "void"], "name":"SHOTGUN", "kind":"ranged", "sound":"heavy", "price":16,
			"damage":9.0, "cooldown":0.95, "range":230.0, "bullet_speed":590.0,
			"pierce":0, "shots":5, "spread":0.26, "color":Color("f0913a"),
			"text":"Five pellets, ugly up close"},
		{"id":"smg", "look":"needle", "punch":0.6, "casing":true, "classes":["kinetic", "swift"], "name":"TOMMY GUN", "kind":"ranged", "sound":"light", "price":12,
			"damage":6.5, "cooldown":0.16, "range":260.0, "bullet_speed":760.0,
			"pierce":0, "shots":1, "spread":0.09, "color":Color("f7c545"),
			"text":"Very fast, very light hits"},
		{"id":"rifle", "look":"tracer", "punch":1.6, "casing":true, "classes":["kinetic"], "name":"LONG RIFLE", "kind":"ranged", "sound":"heavy", "price":20,
			"damage":43.0, "cooldown":1.25, "range":520.0, "bullet_speed":950.0,
			"pierce":1, "shots":1, "spread":0.0, "color":Color("7fb84e"),
			"text":"Long reach, one heavy shot"},
		{"id":"lance", "look":"spear", "punch":1.8, "classes":["brutal", "void"], "name":"CROSSBOW", "kind":"ranged", "sound":"heavy", "price":26,
			"damage":73.0, "cooldown":1.9, "range":300.0, "bullet_speed":620.0,
			"pierce":4, "shots":1, "spread":0.0, "color":Color("d19a5e"),
			"text":"Skewers a whole line of them"},
		{"id":"scatter", "look":"slug", "punch":1.4, "classes":["kinetic", "brutal"], "name":"NAIL GUN", "kind":"ranged", "sound":"medium", "price":18,
			"damage":15.0, "cooldown":1.05, "range":290.0, "bullet_speed":560.0,
			"pierce":1, "shots":3, "spread":0.16, "color":Color("a9a7b5"),
			"text":"Three big nails at a time"},

		{"id":"blade", "classes":["brutal", "swift"], "name":"SWORD", "kind":"melee", "sound":"medium", "price":13,
			"damage":26.0, "cooldown":0.62, "range":150.0, "bullet_speed":0.0,
			"pierce":0, "shots":1, "spread":0.0, "arc":2.0, "knockback":300.0,
			"color":Color("d9e2f2"), "text":"Sweeps everything in front of you"},
		{"id":"hammer", "classes":["brutal"], "name":"WAR HAMMER", "kind":"melee", "sound":"heavy", "price":24,
			"damage":78.0, "cooldown":1.55, "range":185.0, "bullet_speed":0.0,
			"pierce":0, "shots":1, "spread":0.0, "arc":2.7, "knockback":720.0,
			"color":Color("c3c9d8"), "text":"Slow, huge, sends them flying"},
		{"id":"seeker", "look":"dart", "punch":0.7, "classes":["arcane", "swift"], "name":"WASP NEST", "kind":"homing", "sound":"light", "price":19,
			"damage":13.0, "cooldown":0.55, "range":420.0, "bullet_speed":330.0,
			"pierce":0, "shots":2, "spread":0.5, "homing":7.0,
			"color":Color("f7c545"), "text":"Wasps that hunt their target"},
		{"id":"orb", "classes":["arcane", "void"], "name":"SPIKE BALL", "kind":"orbital", "sound":"medium", "price":21,
			"damage":17.0, "cooldown":0.35, "range":300.0, "bullet_speed":0.0,
			"pierce":0, "shots":1, "spread":0.0, "orbit_radius":110.0,
			"orbit_speed":2.4, "orbit_hit":34.0,
			"color":Color("a9a7b5"), "text":"Swings round you on a chain"},
		{"id":"tesla", "classes":["arcane", "swift"], "name":"STORM JAR", "kind":"chain", "sound":"medium", "price":20,
			"damage":15.0, "cooldown":0.95, "range":310.0, "bullet_speed":0.0,
			"pierce":0, "shots":1, "spread":0.0, "jumps":3, "jump_reach":210.0,
			"color":Color("8fd3ee"), "text":"Lightning that jumps through a crowd"},
		{"id":"launcher", "classes":["kinetic", "brutal"], "name":"BAZOOKA", "kind":"ranged", "sound":"heavy", "price":25,
			"look":"rocket", "punch":1.7, "blast":100.0,
			"damage":32.0, "cooldown":1.7, "range":430.0, "bullet_speed":560.0,
			"pierce":0, "shots":1, "spread":0.0, "color":Color("66743f"),
			"text":"Rockets that go off in the crowd"},
		{"id":"flamer", "classes":["brutal", "void"], "name":"FLAMETHROWER", "kind":"ranged", "sound":"light", "price":19,
			"look":"flame", "punch":0.6, "burn":0.8,
			"damage":4.0, "cooldown":0.1, "range":230.0, "bullet_speed":620.0,
			"pierce":2, "shots":1, "spread":0.17, "color":Color("e8604f"),
			"text":"Short range. Sets things on fire"},
		{"id":"disc", "classes":["kinetic", "void"], "name":"BOOMERANG", "kind":"ranged", "sound":"medium", "price":22,
			"look":"disc", "punch":1.0, "returns":true,
			"damage":19.0, "cooldown":1.35, "range":330.0, "bullet_speed":640.0,
			"pierce":99, "shots":1, "spread":0.0, "color":Color("f0913a"),
			"text":"Hits on the way out and the way back"},
	]

static func get_weapon(id: String) -> Dictionary:
	if _by_id.is_empty(): _build()
	return _by_id.get(id, _cache[0])

# Characters can restrict which verbs they are allowed to carry; an empty list
# means no restriction.
static func of_kinds(kinds: Array) -> Array[Dictionary]:
	if kinds.is_empty(): return all()
	return all().filter(func(def: Dictionary) -> bool: return String(def.kind) in kinds)

static func allows(id: String, kinds: Array) -> bool:
	return kinds.is_empty() or String(get_weapon(id).kind) in kinds

static func tier_label(tier: int) -> String:
	return TIER_NAMES[clampi(tier - 1, 0, MAX_TIER - 1)]

static func display_name(id: String, tier: int) -> String:
	return "%s %s" % [get_weapon(id).name, tier_label(tier)]

static func damage_at(id: String, tier: int) -> float:
	return float(get_weapon(id).damage) * pow(TIER_DAMAGE, tier - 1)

static func cooldown_at(id: String, tier: int) -> float:
	return float(get_weapon(id).cooldown) * pow(TIER_COOLDOWN, tier - 1)

static func price_at(id: String, tier: int) -> int:
	return int(round(float(get_weapon(id).price) * pow(TIER_PRICE, tier - 1)))
