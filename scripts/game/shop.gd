class_name Shop
extends RefCounted

# The between-wave shop. Holds four offers and the reroll price; it does not
# own the purse or the inventory, GameSession does, so this stays testable
# without a scene tree.

const SLOTS := 4
const REROLL_BASE := 3
const REROLL_STEP := 2
const WEAPON_CHANCE := 0.45
# How often a weapon offer is steered toward a class you already hold. Too
# low and a build never coalesces; too high and the shop stops surprising.
const CLASS_MATCH_CHANCE := 0.4
# And how often it is simply another of something already in your hands. Merging
# is the heart of a build, and it cannot be the heart of anything if a second
# copy turns up once in fifteen.
const SAME_WEAPON_CHANCE := 0.32

var offers: Array[Dictionary] = []
var rerolls := 0
# Set from the character. Empty means every weapon is on the table.
var allowed_kinds: Array = []
# Weapon classes the player already owns, for the bias above.
var owned_classes: Array = []
# The weapons themselves, as [id, tier], for the same reason.
var owned_weapons: Array = []
# The wave the current board was rolled for, so the reroll price can climb too.
var round_number := 1
# How many items the buyer already holds, which makes the next one dearer.
var owned_items := 0
# A share off everything, for one visit. Some roads end in one.
var discount := 0.0
# Offers the player has pinned. A locked offer survives a reroll, which is what
# turns rerolling from a gamble into a decision: keep the one thing worth having
# and spin the rest. Untyped, because it is reassigned from a plain literal and
# a typed Array[bool] refuses one at runtime.
var locked: Array = [false, false, false, false]

# Compounding, so prices keep pace with an income that grows with the enemy
# count rather than with the wave number.
static func price_scale(round_number: int) -> float:
	return Balance.shop_inflation(round_number)

# The reroll has to climb with everything else, or it is free by the midgame and
# the board can simply be spun until it says yes.
func reroll_cost() -> int:
	return int(round(float(REROLL_BASE + rerolls * REROLL_STEP) * price_scale(round_number)))

func open(rng: RandomNumberGenerator, wave: int, luck: float) -> void:
	rerolls = 0
	round_number = wave
	# Pins survive into the next wave's board, not just the next reroll. Pinning
	# something you cannot afford yet and saving up for it is the whole point,
	# and clearing them here made that impossible. roll() carries them across;
	# the price they were pinned at comes with them, paid for by the slot they
	# go on occupying.
	roll(rng, wave, luck)

func is_locked(index: int) -> bool:
	if index < 0 or index >= SLOTS: return false
	if index >= offers.size() or offers[index].is_empty(): return false
	return bool(locked[index])

func toggle_lock(index: int) -> bool:
	if index < 0 or index >= SLOTS: return false
	if index >= offers.size() or offers[index].is_empty(): return false
	locked[index] = not bool(locked[index])
	return true

# Whether a reroll would change anything. Pinning the whole board and then
# paying to respin it is a trap, so the caller refuses instead.
func has_unlocked_offer() -> bool:
	for i in range(SLOTS):
		if not is_locked(i): return true
	return false

func reroll(rng: RandomNumberGenerator, wave: int, luck: float) -> void:
	rerolls += 1
	round_number = wave
	roll(rng, wave, luck)

func roll(rng: RandomNumberGenerator, wave: int, luck: float) -> void:
	round_number = wave
	# Pinned offers are carried across untouched; everything else is replaced.
	var kept: Array[Dictionary] = []
	for i in range(SLOTS):
		kept.append(offers[i] if is_locked(i) else {})
	offers.clear()
	for i in range(SLOTS):
		if not kept[i].is_empty():
			offers.append(kept[i])
			continue
		var offer := make_offer(rng, round_number, luck)
		# The same item twice on one board reads as a bug. Retry a few times
		# rather than looping, since the pool is small in the early rounds and
		# a strict no-duplicates rule could not always be satisfied.
		for attempt in range(6):
			if not offers.any(func(other: Dictionary) -> bool:
				return other.get("kind") == offer.kind and other.get("id") == offer.id):
				break
			offer = make_offer(rng, round_number, luck)
		offers.append(offer)

func take(index: int) -> Dictionary:
	if index < 0 or index >= offers.size(): return {}
	var offer: Dictionary = offers[index]
	if offer.is_empty(): return {}
	offers[index] = {}
	# A bought offer cannot stay pinned, or the empty slot would survive rerolls.
	locked[index] = false
	return offer

func make_offer(rng: RandomNumberGenerator, round_number: int, luck: float) -> Dictionary:
	# Prices drift up with the round so the shop keeps mattering once a run
	# is producing far more materials per wave than it did at the start.
	var inflation := price_scale(round_number) * (1.0 - discount)
	if rng.randf() < WEAPON_CHANCE:
		if not owned_weapons.is_empty() and rng.randf() < SAME_WEAPON_CHANCE:
			var twin: Array = owned_weapons[rng.randi_range(0, owned_weapons.size() - 1)]
			if int(twin[1]) < WeaponCatalog.MAX_TIER: return weapon_offer(WeaponCatalog.get_weapon(String(twin[0])), int(twin[1]), inflation)
		var defs := WeaponCatalog.of_kinds(allowed_kinds)
		# Bias toward what is already being built, so a run converges on a
		# strategy instead of handing out unrelated weapons for twenty waves.
		if not owned_classes.is_empty() and rng.randf() < CLASS_MATCH_CHANCE:
			var matching := defs.filter(func(candidate: Dictionary) -> bool:
				for id in candidate.get("classes", []):
					if id in owned_classes: return true
				return false)
			if not matching.is_empty(): defs = matching
		var def: Dictionary = defs[rng.randi_range(0, defs.size() - 1)]
		return weapon_offer(def, roll_tier(rng, round_number, luck), inflation)
	var items := ItemCatalog.available(round_number)
	var item: Dictionary = items[rng.randi_range(0, items.size() - 1)]
	var hoard := 1.0 + float(owned_items) * Balance.ITEM_PRICE_PER_OWNED
	return {
		"kind": "item", "id": item.id, "tier": 1, "name": item.name,
		"text": ItemCatalog.describe(item), "color": item.color,
		"price": int(round(float(item.price) * inflation * hoard)),
	}

func weapon_offer(def: Dictionary, tier: int, inflation: float) -> Dictionary:
	return {
		"kind": "weapon", "id": def.id, "tier": tier,
		"name": WeaponCatalog.display_name(def.id, tier),
		"text": def.text, "color": def.color,
		"price": int(round(float(WeaponCatalog.price_at(def.id, tier)) * inflation)),
	}

# Each extra tier is a second roll against the same chance, so tier IV stays
# rare early and becomes plausible late or with luck stacked.
func roll_tier(rng: RandomNumberGenerator, round_number: int, luck: float) -> int:
	var chance: float = 0.05 + float(round_number) * 0.035 + luck / 400.0
	var tier := 1
	while tier < WeaponCatalog.MAX_TIER and round_number >= int(Balance.TIER_FROM[tier]) and rng.randf() < chance:
		tier += 1
	return tier
