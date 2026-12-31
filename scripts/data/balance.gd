class_name Balance
extends RefCounted

# Every tuning number the difficulty curve depends on, in one place so a
# balance pass is an edit here rather than a hunt through the spawner.

# World pixels per pace. Speeds and engagement ranges are written in paces; the
# world is drawn at one scale and this is it.
const PACE := 1.28

# Enemy health at round N is (BASE + PER_ROUND * N) * type multiplier * curve.
#
# Tuned by playing whole runs, start to finish. The first few waves are gentle;
# from wave 5 the crowd toughens faster than a build does by itself, so the shop
# has to be answered rather than emptied.
const ENEMY_HP_BASE := 8.0
const ENEMY_HP_PER_ROUND := 6.0
const ROUND_INTENSITY := 1.08
# From here a build has its shape and grows more slowly, so the crowd does too.
# At one rate throughout, nobody saw wave 14.
const EASE_FROM := 10
const LATE_INTENSITY := 1.018
const ENEMY_DAMAGE_LATE := 0.6

# Faster and harder-hitting, for the same reason. A wave should be threatening
# because the things in it are dangerous, not because there are hundreds.
const ENEMY_SPEED_MIN := 82.0
const ENEMY_SPEED_MAX := 120.0
const ENEMY_SPEED_PER_ROUND := 5.7
const ENEMY_DAMAGE_PER_ROUND := 1.6

# A boss is priced as a very fat enemy rather than on its own curve, so it can
# never fall behind the crowd it stands in. The figure is what makes a good build
# need the better part of a minute: at 68 the first one was dead in three seconds
# and nobody ever saw it attack.
# One each, because a build does not grow evenly: it is still being put together
# at wave 10 and has snowballed by wave 20.
const BOSS_HP_TYPES := [205.0, 175.0, 300.0, 380.0]
# How much of the usual crowd keeps coming while a boss is standing. A fight this
# long has to be about the boss: with everybody else at full strength nobody could
# tell what had hit them.
const BOSS_CROWD := 0.55
# Bandages it knocks loose each time it loses its temper. Something to go and get,
# in the middle of the worst of it.
const BOSS_RAGE_BANDAGES := 3
# And it hits harder than the thing it is standing in a crowd of.
const BOSS_DAMAGE := 1.35
const BOSS_SPEED_BASE := 92.0
const BOSS_SPEED_PER_ROUND := 3.2

# A boss that only walks at you is a health bar with legs. Every few seconds it
# does one of the things on its list.
const BOSS_VOLLEY_SECONDS := 2.7
# It gets angry twice, at these shares of its health. Each time the list grows,
# the gaps between attacks shrink and it walks faster.
const BOSS_RAGE_AT := [0.66, 0.33]
const BOSS_RAGE_PACE := [1.0, 0.8, 0.64]
const BOSS_RAGE_SPEED := 0.12
# A rush covers about five hundred pixels: further than a walk gets you, not
# further than a sidestep.
const BOSS_RUSH_SPEED := 900.0
const BOSS_RUSH_TIME := 0.45
const BOSS_LEAP_TIME := 0.8
const BOSS_LEAP_REACH := 200.0
const BOSS_VOLLEY_SPOKES := 8
const BOSS_VOLLEY_DAMAGE := 0.46
const BOSS_VOLLEY_SPEED := 250.0

# Levelling. XP needed for the next level is previous * GROWTH + FLAT.
const XP_FIRST_LEVEL := 10
const XP_GROWTH := 1.24
const XP_FLAT := 3
# Past this price a level climbs gently. At the steep rate the whole way, a build
# all but stopped growing at wave 10 while everything coming at it did not.
const XP_STEEP_UNTIL := 170
const XP_LATE_GROWTH := 1.06

# Seconds between arrivals, how fast that shortens, and where it stops. After
# that the crowd grows by how many come at once, never by how often: difficulty
# that arrives as a headcount is noise past a point.
const SPAWN_INTERVAL := 0.54
const SPAWN_GROWTH := 1.025
const SPAWN_INTERVAL_MIN := 0.42
# How many arrive at once. A fraction is a chance of one more, so the crowd
# thickens a little every wave. It used to be a whole number that doubled on
# wave 6, and wave 6 is where every run ended.
const SPAWN_CROWD_FROM := 2
const SPAWN_CROWD_PER_ROUND := 0.115
const SPAWN_CROWD_MAX := 2.6
# A hard ceiling on live bodies. The spawner simply waits above it: the frame
# cost is real, and a crowd already too big to fight is not made more
# interesting by being bigger.
const MAX_LIVE_ENEMIES := 90
# --- where the crowd comes from ----------------------------------------------
#
# Enemies used to pick a uniformly random edge on *every single spawn*, which
# averages out to "surrounded, always" and gives the player nothing to read.
# Instead a few gates are open at a time and they move: pressure with a
# direction is pressure you can run from, and running from it is the play.
# --- crowd control -----------------------------------------------------------
#
# Capping defence left the player with only one answer to a crowd: walk away
# from it. These are the other two -- push it back, or slow it down -- and they
# are what the defensive nerfs are balanced against.
const KNOCKBACK_PER_POINT := 11.0
const SLOW_PER_POINT := 1.1
# Capped, and deliberately short of a freeze. An enemy that cannot reach you is
# the same immortality problem wearing a different hat.
const SLOW_MAX := 55.0
const SLOW_TIME := 0.9

# How long a mark sits on the ground before something climbs out of it.
const SPAWN_TELEGRAPH := 0.75
# The beat between the last kill of a wave and the shop, while everything still
# on the ground flies in.
const WAVE_OUTRO := 1.5
# Once the clock is out, stragglers get this long before the closing rift starts
# taking them apart: a share of their full health on every tick. Bosses are
# exempt. Without it a late wave ended in minutes of hunting leftovers.
const COLLAPSE_AFTER := 4.0
const COLLAPSE_TICK := 0.5
const COLLAPSE_BITE := 0.12

const SPAWN_GATE_SECONDS := 7.0
# How far either side of a gate an enemy can arrive, in radians.
const SPAWN_GATE_SPREAD := 0.34

# The spawner's shape, in one place: the report models a wave from these too,
# and a second copy of the formula would drift from the real one.
static func spawn_crowd(round_number: int) -> float:
	return minf(1.0 + maxf(0.0, float(round_number - SPAWN_CROWD_FROM)) * SPAWN_CROWD_PER_ROUND, SPAWN_CROWD_MAX)

static func spawn_interval(round_number: int, danger: int) -> float:
	return maxf(SPAWN_INTERVAL_MIN, SPAWN_INTERVAL / pow(SPAWN_GROWTH, round_number - 1) * danger_spawn(danger))

# Healing, in two halves that must not be confused.
#
# In-wave healing has to stay scarce. It used to scale with the kill count, and
# the kill count explodes with your damage: by round 7 the passive drip
# out-paced a whole crowd hitting you, so standing still was the strongest play.
# The bandage roll, the per-kill trickle and lifesteal are all deliberately thin.
const HEALTH_DROP_CHANCE := 0.015
const HEALTH_DROP_AMOUNT := 8
const HEAL_EVERY_KILLS := 65
const HEAL_ON_KILLS := 2.0
# --- survivability -----------------------------------------------------------
#
# Play-tested to round 14 standing still and never dying. Three unbounded stacks
# were multiplying: hp_regen reached ~20/s, armor ~70% reduction and dodge its
# 60% cap, so incoming damage arrived at 12% of face value against a pool that
# refilled faster than it drained.
#
# The root cause was `of:"items"`. A synergy scaling per item owned is fine when
# a run holds six; runs hold 29-43 after the economy rebalance, so FIELD MEDIC
# alone was worth 13.5 HP/s. The count these read is capped now -- naturally
# capped counts (weapons, empty slots, melee) top out at 6 on their own and are
# left alone.
const SYNERGY_ITEM_CAP := 12
# A hard ceiling on regen, so no combination of sources can outrun a crowd.
# Halved again, twice, on play feedback: "I take damage and heal immediately".
# Regen is the stat that quietly decides whether damage matters at all.
const REGEN_CAP := 1.5
# Armor is amount * (1 - armor / (armor + ARMOR_SOFTNESS)), then floored at
# ARMOR_MIN_TAKEN. Softness was 30, which is why 70 armor read as 70% off.
const ARMOR_SOFTNESS := 55.0
const ARMOR_MIN_TAKEN := 0.45
# Dodge was capped at 60%, which stacks multiplicatively with armor and regen
# and was doing more than either.
const DODGE_CAP := 30.0
# After a hit nothing else lands for this long. Being surrounded used to be seven
# bites on one frame, and a full bar gone before anybody could press a button.
const MERCY := 0.26
# Lifesteal is a chance on each hit to win back a single point, and then nothing
# for a moment. It used to be a share of the damage paid on every hit, and a rack
# of fast guns lands thirty a second: two percent of it healed twenty a second
# and nothing in the game could kill you.
const LIFESTEAL_HEAL := 1.0
const LIFESTEAL_WAIT := 0.4

# Between-wave healing is the opposite case. Each wave ought to be its own
# question, so most of what a bad one cost comes back: a flat share of the bar,
# and then a share of whatever is still missing.
const WAVE_CLEAR_HEAL := 0.20
const WAVE_CLEAR_HEAL_MISSING := 0.50

# Co-op. A downed survivor is revived at the start of the next round, at this
# fraction of max HP -- going down has to cost something, or throwing yourself at
# the crowd and waiting for the round to tick over is the safest play.
const REVIVE_HP := 0.5
# What a downed survivor is still paid of every coin their partner picks up. It
# is on top of the partner's own, never out of it. With nothing at all, a wave
# spent down earned under a fifth of what the partner made, in coins and in
# levels both, and the gap never closed.
const DOWNED_SHARE := 0.75
# Enemy health per extra survivor. Two players put out far more than twice one
# player's damage, because most of the sheet is per-weapon and they carry two
# racks, so the crowd has to be tougher than a straight doubling of numbers.
# How long a bloater's blast hangs as a warning ring before it lands. The
# explosion used to fire on the same frame the enemy died -- and the player's own
# gun is what kills it, so 26 damage arrived from a corpse nobody was looking at
# with no visible cause at all. A fuse turns it into something to step out of
# without making it free: standing on one still costs you.
const BLOAT_FUSE := 0.55
const COOP_ENEMY_HP := 0.45
const COOP_SPAWN := 0.35

# What a coin drop is worth, as a share of its face value. Kills per wave grow far
# faster than prices do, so at full value a good wave 9 paid for seven things at
# once and choosing between them meant nothing. Coins are the level track too, so
# this is also what keeps a build from having everything by the middle of a run.
const COIN_FULL_UNTIL := 2
const COIN_FADE := 0.055
const COIN_MIN := 0.68

static func coin_rate(round_number: int) -> float:
	return maxf(COIN_MIN, 1.0 - maxf(0.0, float(round_number - COIN_FULL_UNTIL)) * COIN_FADE)

# Shop prices climb per wave, and they compound.
#
# This used to be linear -- 1 + round * rate -- which reached only 4.6x by wave
# 20 while material income, which tracks the enemy count, grows about fiftyfold
# across a run. The balance report showed every simulated run ending with over a
# hundred items bought and twenty thousand materials still unspent: the shop had
# no scarcity left at all, and a stat sheet with a hundred items on it makes
# every other number meaningless. Compounding at the same rate reaches ~38x.
const SHOP_INFLATION_PER_WAVE := 0.13
# The same from EASE_FROM on, for the same reason.
const SHOP_INFLATION_LATE := 0.06

static func shop_inflation(round_number: int) -> float:
	return pow(1.0 + SHOP_INFLATION_PER_WAVE, float(mini(round_number, EASE_FROM))) * pow(1.0 + SHOP_INFLATION_LATE, float(maxi(0, round_number - EASE_FROM)))
# Each item already held makes the next one dearer. Wave inflation alone kept
# prices level with income, so the count purchased per wave never fell and a run
# still finished holding ninety of them. This is what makes an item a decision
# rather than something you pick up because you happen to have the materials.
const ITEM_PRICE_PER_OWNED := 0.055

# Rift Nova: a real area attack rather than a quiet damage tick.
const NOVA_RADIUS := 300.0
const NOVA_DAMAGE := 46.0
const NOVA_KNOCKBACK := 620.0
const NOVA_COOLDOWN := 8.0

# A run is a fixed twenty waves. Clearing the last one wins it, which is what
# gives the shop decisions somewhere to build toward.
const FINAL_WAVE := 20
# The first market that can stock each weapon tier. Before this a lucky roll could
# hand out a tier IV on wave 1.
const TIER_FROM := [1, 2, 5, 9]

# Danger levels are the replay ladder: beating one opens the next. Enemies get
# tougher, and materials rise to part-compensate so the shop keeps pace.
# Enemy health and spawn rate both multiply pressure, and materials were the
# only thing paying for it: at 0.24 and 0.09 against 0.16, danger 5 was 3.2x the
# pressure for 1.8x the income, and the report walled it at wave 5. These are
# set so the extra income roughly covers the extra pressure and the ladder is
# harder to play rather than arithmetically out of reach.
const DANGER_LEVELS := 6
const DANGER_HP := 0.18
const DANGER_SPEED := 0.05
const DANGER_SPAWN := 0.06
const DANGER_MATERIALS := 0.26

static func danger_hp(danger: int) -> float:
	return 1.0 + float(danger) * DANGER_HP

static func danger_speed(danger: int) -> float:
	return 1.0 + float(danger) * DANGER_SPEED

static func danger_spawn(danger: int) -> float:
	return 1.0 / (1.0 + float(danger) * DANGER_SPAWN)

static func danger_materials(danger: int) -> float:
	return 1.0 + float(danger) * DANGER_MATERIALS

# Elites: a rare, much tougher version of any enemy, worth far more materials.
const ELITE_FIRST_ROUND := 3
const ELITE_CHANCE_BASE := 0.02
const ELITE_CHANCE_PER_ROUND := 0.012
const ELITE_CHANCE_MAX := 0.16
const ELITE_HP := 3.2
const ELITE_SCALE := 1.35
const ELITE_SPEED := 0.9
const ELITE_MATERIALS := 4

# Screen shake, in world pixels of offset, and how fast it bleeds off.
const SHAKE_MAX := 26.0
const SHAKE_DECAY := 46.0
const SHAKE_PLAYER_HIT := 9.0
const SHAKE_KILL := 1.4
const SHAKE_NOVA := 16.0
const SHAKE_BOSS_DEATH := 26.0

# Hit stop, in seconds of real time.
const HITSTOP_SCALE := 0.06
const HITSTOP_NOVA := 0.05
const HITSTOP_BOSS_DEATH := 0.35
const HITSTOP_PLAYER_HIT := 0.045

static func elite_chance(round_number: int) -> float:
	if round_number < ELITE_FIRST_ROUND: return 0.0
	return minf(ELITE_CHANCE_BASE + float(round_number) * ELITE_CHANCE_PER_ROUND, ELITE_CHANCE_MAX)

static func intensity(round_number: int) -> float:
	return pow(ROUND_INTENSITY, mini(round_number, EASE_FROM) - 1) * pow(LATE_INTENSITY, maxi(0, round_number - EASE_FROM))

static func enemy_hp(round_number: int, type_multiplier: float) -> float:
	var base := ENEMY_HP_BASE + ENEMY_HP_PER_ROUND * float(round_number)
	return base * type_multiplier * intensity(round_number)

# What one enemy of `base` contact damage hits for at this round. Was inline in
# enemy.gd; it is here so the balance model and the suite read the same figure
# the game does rather than a second copy that can drift.
static func enemy_damage(round_number: int, base: float) -> float:
	return base + float(mini(round_number, EASE_FROM)) * ENEMY_DAMAGE_PER_ROUND + float(maxi(0, round_number - EASE_FROM)) * ENEMY_DAMAGE_LATE

static func boss_hp(round_number: int) -> float:
	return enemy_hp(round_number, BOSS_HP_TYPES[clampi(int(round_number / 5.0) - 1, 0, BOSS_HP_TYPES.size() - 1)])

static func next_level_xp(current: int) -> int:
	return int(ceil(float(current) * (XP_GROWTH if current < XP_STEEP_UNTIL else XP_LATE_GROWTH))) + XP_FLAT

# The waves that have a fork in the road in front of them, and what a "market
# sale" road takes off the prices. Never a boss wave: that road is not optional.
const FORKS := [3, 7, 9, 12, 14, 17, 19]
const ROAD_SALE := 0.30
