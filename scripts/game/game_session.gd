class_name GameSession
extends Node2D

signal level_up_requested
signal run_ended
signal wave_cleared
signal run_won

const PLAYER_SCENE := preload("res://scenes/actors/Player.tscn")
const ENEMY_SCENE := preload("res://scenes/actors/Enemy.tscn")
const SHOT_SCENE := preload("res://scenes/actors/Projectile.tscn")
const PICKUP_SCENE := preload("res://scenes/actors/Pickup.tscn")
const NOVA_SCENE := preload("res://scenes/actors/Nova.tscn")
const NUMBER_SCENE := preload("res://scenes/actors/DamageNumber.tscn")
const SWING_SCENE := preload("res://scenes/actors/MeleeSwing.tscn")
# Grass under a slime that has just come down on it.
const TRAIL := 46.0
# A fast weapon can land dozens of hits a second; past this many live numbers
# the screen is unreadable anyway, so stop adding to it.
const MAX_NUMBERS := 60
# Overridden from the quality preset. Damage numbers are the single thing that
# multiplies fastest with the crowd, so they are the first thing a low preset
# takes away.
const MAX_WEAPONS := 6
# How close the camera sits. Two players share one view, so it backs off to keep
# both in frame.
const ZOOM := 1.32
const ZOOM_BOSS := 1.12
const ZOOM_COOP_MIN := 0.80
# How far past the walls the camera may look.
const OVERSCAN := 170.0

@onready var actors: Node2D = $Actors
@onready var shots: Node2D = $Shots
@onready var pickups: Node2D = $Pickups
@onready var numbers: Node2D = $Numbers
@onready var arena: Arena = $Arena
@onready var fx: Fx = $Fx
@onready var camera: Camera2D = $Camera
@onready var marks: FieldMarks = $Marks
@onready var air: FieldMarks = $Air

# One entry in solo, two in co-op. Everything that used to be "the player" is a
# field on one of these; the block of forwarding properties further down keeps
# the old singular names pointing at seat 0, so the HUD, the tests and every
# solo path never learn there is a list.
var survivors: Array[Survivor] = []
var coop := false
# What each seat takes into the run, chosen in the co-op lobby. Solo leaves
# these empty and both fall back to the single armory selection.
var seat_characters: Array[int] = []
var seat_guns: Array[int] = []
var run_time := 0.0
var spawn_timer := 0.0
var kills := 0
# Bosses actually put down this run, which is a thing an achievement asks for
# and nothing else was counting.
var bosses_killed := 0
# The boss currently on the field, for the HUD's bar. Read through boss_alive().
var boss: Enemy = null
# Set from the quality preset at boot and whenever it changes.
var number_cap := MAX_NUMBERS
var shake_scale := 1.0
# Directions the crowd is currently arriving from, and the clock that moves
# them. See Balance.SPAWN_GATE_SECONDS for why this is not just a random edge.
var spawn_gates: Array[float] = []
var gate_timer := 0.0
# Blasts whose fuse is still burning: {at, spec, timer}. A bloater's explosion
# is deliberately not instant, so the damage has to outlive the enemy that
# caused it and cannot simply ride the death signal any more.
var pending_blasts: Array[Dictionary] = []
# Enemies that have been rolled but are still a mark on the ground.
var pending_spawns: Array[Dictionary] = []
# Swords and hammers part way round.
var swings: Array[MeleeSwing] = []
# The signs at the fork ahead, while somebody is reading them, and the road that
# was taken. See RoadCatalog.
var roads: Array[Dictionary] = []
var road: Dictionary = {}
# The beat after the last kill. Zero skips it, which is what the suite does.
var outro_length := Balance.WAVE_OUTRO
var outro_left := 0.0
# How long the wave has been over with things still standing.
var cleanup_time := 0.0
var collapse_tick := 0.0
# What the HUD is announcing, and since when.
var banner := ""
var banner_note := ""
var banner_age := 99.0
# Pickups collected in quick succession climb a scale.
var pickup_streak := 0
var pickup_clock := 0.0
var round_number := 1
var round_duration := 40.0
var round_length := 40.0
var round_time_left := 40.0
var round_phase := "combat"
var selected_gun := 0
var selected_character := 0
var danger := 0
var shake := 0.0
# A shove in one direction on top of the shake, for things with a direction.
var kick := Vector2.ZERO
var zoom_now := ZOOM
var post: PostFx = null
var hitstop_until := 0
var rng := RandomNumberGenerator.new()
var audio: AudioSfx

# The settings toggle for people who want a calmer screen: no camera shake and
# no recoil. The game itself is untouched.
var rift_effects_enabled := true

# --- seat 0, under its old name ----------------------------------------------
#
# Co-op turned one set of run state into a list of them. Rather than rewrite
# every caller, seat 0 keeps answering to the singular names it always had: the
# HUD, the shop screen and the whole test suite are solo-shaped and stay that
# way, and only the paths that genuinely handle two players take a seat.
# Null before a run exists. The co-op lobby is reachable straight from the title
# on a cold boot, and it draws before reset_run has built anybody, so every
# caller that can be on screen without a run has to cope with that.
func seat(index: int) -> Survivor:
	if survivors.is_empty(): return null
	return survivors[clampi(index, 0, survivors.size() - 1)]

func seats() -> int:
	return survivors.size()

var me: Survivor:
	get: return survivors[0] if not survivors.is_empty() else null

var player: Player:
	get: return me.player if me != null else null
	set(value):
		if me != null: me.player = value
var stats: Stats:
	get: return me.stats if me != null else null
	set(value):
		if me != null: me.stats = value
var weapons: Array[Weapon]:
	get: return me.weapons if me != null else ([] as Array[Weapon])
	set(value):
		if me != null: me.weapons = value
var items: Array[String]:
	get: return me.items if me != null else ([] as Array[String])
	set(value):
		if me != null: me.items = value
var shop: Shop:
	get: return me.shop if me != null else null
	set(value):
		if me != null: me.shop = value
var upgrades: Array[Dictionary]:
	get: return me.upgrades if me != null else ([] as Array[Dictionary])
	set(value):
		if me != null: me.upgrades = value
var upgrade_totals: Dictionary:
	get: return me.upgrade_totals if me != null else {}
	set(value):
		if me != null: me.upgrade_totals = value
var materials: int:
	get: return me.materials if me != null else 0
	set(value):
		if me != null: me.materials = value
var level: int:
	get: return me.level if me != null else 1
	set(value):
		if me != null: me.level = value
var xp: int:
	get: return me.xp if me != null else 0
	set(value):
		if me != null: me.xp = value
var xp_to_next: int:
	get: return me.xp_to_next if me != null else Balance.XP_FIRST_LEVEL
	set(value):
		if me != null: me.xp_to_next = value
var weapon_slots: int:
	get: return me.weapon_slots if me != null else MAX_WEAPONS
	set(value):
		if me != null: me.weapon_slots = value
var allowed_kinds: Array:
	get: return me.allowed_kinds if me != null else []
	set(value):
		if me != null: me.allowed_kinds = value
var nova_cooldown: float:
	get: return me.nova_cooldown if me != null else 0.0
	set(value):
		if me != null: me.nova_cooldown = value

# The UI reads the player vitals through the session, but they live on the
# player node now, so these forward instead of being mirrored and going stale.
var player_hp: float:
	get: return player.hp if is_instance_valid(player) else 0.0
var player_max_hp: float:
	get: return player.max_hp if is_instance_valid(player) else 1.0
var dash_cooldown: float:
	get: return player.dash_cooldown if is_instance_valid(player) else 0.0

# Everyone still standing. The run ends when this comes back empty, which is
# the whole of the co-op loss condition.
func living() -> Array[Survivor]:
	var live: Array[Survivor] = []
	for who in survivors:
		if who.alive(): live.append(who)
	return live

# The player nodes, for enemies to pick a target out of.
func player_nodes() -> Array:
	var nodes: Array = []
	for who in survivors:
		if is_instance_valid(who.player): nodes.append(who.player)
	return nodes

func _ready() -> void:
	rng.randomize()
	audio = get_node("../AudioSfx") as AudioSfx
	post = get_node("../PostFx") as PostFx
	marks.session = self
	air.session = self
	fx.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	arena.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	snap_camera()

func add_shake(amount: float) -> void:
	if not rift_effects_enabled: return
	shake = minf(shake + amount * shake_scale, Balance.SHAKE_MAX)

func shove_camera(direction: Vector2, amount: float) -> void:
	if not rift_effects_enabled: return
	kick = (kick + direction * amount * shake_scale).limit_length(16.0)

func hit_stop(seconds: float) -> void:
	hitstop_until = Time.get_ticks_msec() + int(seconds * 1000.0)
	Engine.time_scale = Balance.HITSTOP_SCALE

# A world point in the design resolution the UI and the post pass speak.
func on_screen(at: Vector2) -> Vector2:
	return get_viewport().get_canvas_transform() * at

func announce(text: String, note: String = "") -> void:
	banner = text
	banner_note = note
	banner_age = 0.0

func _process(delta: float) -> void:
	shake = maxf(0.0, shake - Balance.SHAKE_DECAY * delta)
	kick = kick.lerp(Vector2.ZERO, 1.0 - exp(-delta * 13.0))
	camera.offset = kick + Vector2(randf_range(-shake, shake), randf_range(-shake, shake))
	banner_age += delta
	arena.track(living().map(func(who: Survivor) -> Vector2: return who.player.position), delta)
	if post != null:
		var weakest := 1.0
		for who in living(): weakest = minf(weakest, who.player.hp / who.player.max_hp)
		post.low = move_toward(post.low, clampf((0.34 - weakest) / 0.34, 0.0, 1.0) if round_phase != "won" else 0.0, delta * 2.0)
	# Something always drifting through the air near the camera.
	if randf() < delta * 9.0 * fx.amount:
		var view := Vector2(1920, 1080) / zoom_now * 0.6
		fx.mote(camera.position + Vector2(randf_range(-view.x, view.x), randf_range(-view.y, view.y)), arena.look().air, arena.look().mote)

func _physics_process(delta: float) -> void:
	follow(1.0 - exp(-delta * 7.5), 1.0 - exp(-delta * 3.0))

# Where the camera wants to be: on the player, leaning the way they are moving,
# or between two of them and far enough back to hold both.
func follow(pull: float, zoom_pull: float) -> void:
	var live := living()
	if live.is_empty(): return
	var box := Rect2(live[0].player.position, Vector2.ZERO)
	var lead := Vector2.ZERO
	for who in live:
		box = box.expand(who.player.position)
		lead += who.player.velocity * 0.16
	var wanted := ZOOM_BOSS if boss_alive() else ZOOM
	if live.size() > 1:
		wanted = clampf(minf(1920.0 / (box.size.x + 760.0), 1080.0 / (box.size.y + 520.0)), ZOOM_COOP_MIN, 1.15)
	zoom_now = lerpf(zoom_now, wanted, zoom_pull)
	camera.zoom = Vector2.ONE * zoom_now
	var goal := box.get_center() + lead / float(live.size())
	var half := Vector2(1920, 1080) * 0.5 / zoom_now
	var limits := Arena.BOUNDS.grow(OVERSCAN)
	goal.x = clampf(goal.x, limits.position.x + half.x, limits.end.x - half.x) if limits.size.x > half.x * 2.0 else limits.get_center().x
	goal.y = clampf(goal.y, limits.position.y + half.y, limits.end.y - half.y) if limits.size.y > half.y * 2.0 else limits.get_center().y
	camera.position = camera.position.lerp(goal, pull)

func snap_camera() -> void:
	shake = 0.0
	kick = Vector2.ZERO
	if living().is_empty(): camera.position = Arena.BOUNDS.get_center()
	else: follow(1.0, 1.0)
	camera.offset = Vector2.ZERO
	camera.reset_physics_interpolation()

# Devices the lobby assigned, in seat order. Empty for solo, which reads them
# all anyway.
var seat_devices: Array = []

func reset_run() -> void:
	for group in [actors, shots, pickups, numbers]:
		for child in group.get_children():
			group.remove_child(child)
			child.queue_free()
	for old in survivors:
		if is_instance_valid(old.player):
			old.player.get_parent().remove_child(old.player)
			old.player.queue_free()
	var fresh: Array[Survivor] = []
	survivors = fresh
	var count := 2 if coop else 1
	for i in range(count):
		survivors.append(build_survivor(i, count))
	run_time = 0.0
	spawn_timer = 0.0
	kills = 0
	bosses_killed = 0
	boss = null
	pending_blasts.clear()
	pending_spawns.clear()
	clear_swings()
	roads.clear()
	road = {}
	fx.clear()
	if post != null: post.clear()
	round_number = 1
	round_length = round_duration
	round_time_left = round_length
	round_phase = "combat"
	outro_left = 0.0
	arena.set_biome(0)
	announce("WAVE 1", String(arena.look().name))
	snap_camera()

# One seat's body and starting kit. Both seats take the armory's character and
# weapon: picking one each would need a second armory screen, and that is not
# what was asked for.
func build_survivor(index: int, count: int) -> Survivor:
	var who := Survivor.new()
	who.seat = index
	# Solo reads every device at once. Co-op takes whatever the lobby handed
	# this seat, which is a concrete device -- kb, pad0 or pad1. A co-op run
	# started without a lobby (the suite, and start_run from code) still has to
	# get two *different* devices, or both bodies read the shared actions and
	# each player drags the other -- the bug Controls exists to prevent.
	var assigned := String(seat_devices[index]) if index < seat_devices.size() else ""
	if assigned == "": assigned = "kb" if index == 0 else "pad0"
	who.device = "any" if count == 1 else assigned
	var chosen: int = int(seat_characters[index]) if index < seat_characters.size() else selected_character
	var character := CharacterCatalog.get_character(chosen)
	who.character = chosen
	who.weapon_slots = int(character.get("slots", MAX_WEAPONS))
	who.allowed_kinds = character.get("kinds", [])
	who.shop.allowed_kinds = who.allowed_kinds
	# The armory pick only sticks if this character is allowed to hold it;
	# otherwise the character's own weapon is the fallback.
	var starter: int = int(seat_guns[index]) if index < seat_guns.size() else selected_gun
	var opening := String(GunCatalog.get_gun(starter).weapon)
	if not WeaponCatalog.allows(opening, who.allowed_kinds):
		opening = String(character.weapon)
	var rack: Array[Weapon] = [Weapon.new(opening, 1)]
	who.weapons = rack
	who.player = PLAYER_SCENE.instantiate()
	who.player.stats = who.stats
	who.player.input_source = who.device
	# Started apart in co-op, so the opening crowd does not land on both at once.
	var apart := Vector2(140.0 * (float(index) * 2.0 - float(count - 1)), 0.0)
	who.player.position = Arena.BOUNDS.get_center() + apart
	add_child(who.player)
	who.player.died.connect(on_survivor_died.bind(who))
	who.player.was_hit.connect(on_player_hit.bind(who))
	who.player.evaded.connect(func() -> void: float_text(who.player.position, "MISS", Paint.WHITE))
	who.player.healed.connect(on_player_healed.bind(who))
	who.player.dashing.connect(func(at: Vector2) -> void: fx.dash_trail(at, who.player.last_move.angle() + PI, CharacterCatalog.get_character(who.character).color))
	who.player.footstep.connect(on_player_stepped.bind(who))
	who.player.landed.connect(stomp_lands.bind(who))
	(who.player.get_node("Magnet") as Area2D).area_entered.connect(on_magnet_touched.bind(who))
	who.player.hp = who.player.max_hp
	who.player.weapons = who.weapons
	who.player.refresh_pickup_radius()
	return who

func on_player_stepped(at: Vector2, _who: Survivor) -> void:
	fx.dust(at)
	fx.track_mark(at, TRAIL)

# Down, not out. A downed survivor is gone for the rest of the round and comes
# back at the start of the next one -- so the run only ends when nobody is left
# standing, and holding out alone to the end of a wave is worth playing for.
func on_survivor_died(who: Survivor) -> void:
	who.downed = true
	var rig: ActorRig = who.player.rig
	var colour: Color = CharacterCatalog.get_character(who.character).color
	fx.death(who.player.position, PI * 0.5, colour, 34.0, rig.body, rig.size, rig.facing < 0.0)
	fx.explosion(who.player.position, colour, 90.0)
	add_shake(20.0)
	who.player.set_downed(true)
	if living().is_empty(): run_ended.emit()

func revive(who: Survivor) -> void:
	who.downed = false
	who.player.set_downed(false)
	# Half health, because going down has to cost something. Otherwise the safest
	# play is to throw yourself at the crowd and wait for the round to tick over.
	who.player.hp = who.player.max_hp * Balance.REVIVE_HP
	who.player.position = Arena.BOUNDS.get_center()
	who.player.reset_physics_interpolation()
	fx.level_up(who.player.position)
	audio.play("heal", 2.0)

func on_player_hit(who: Survivor = null) -> void:
	add_shake(Balance.SHAKE_PLAYER_HIT)
	hit_stop(Balance.HITSTOP_PLAYER_HIT)
	audio.play("player_hurt")
	if post != null: post.hurt = 1.0
	if who != null and is_instance_valid(who.player):
		fx.impact(who.player.position, randf() * TAU, Paint.RED, true)
		fx.bleed(who.player.position)
		bristle(who)

const THORNS_REACH := 150.0

# Whatever just hurt the player is standing close enough to regret it.
func bristle(who: Survivor) -> void:
	var spikes := maxf(who.stats.get_stat("thorns"), 0.0) * who.stats.damage_multiplier()
	if spikes <= 0.0: return
	fx.ring(who.player.position, Paint.GREEN, 20.0, THORNS_REACH, 0.25)
	for node in actors.get_children():
		var enemy := node as Enemy
		if enemy == null or not enemy.alive: continue
		var offset := enemy.position - who.player.position
		if offset.length() > THORNS_REACH + enemy.radius: continue
		enemy.push(offset, 180.0)
		enemy.take_damage(spikes)

# What every hit leaves behind besides the hole.
func linger(enemy: Enemy, stats: Stats) -> void:
	enemy.chill(stats.slow_factor(), Balance.SLOW_TIME)
	var heat := stats.burn_per_second()
	if heat > 0.0: enemy.ignite(heat, 2.0)

# Regen and lifesteal arrive in slivers. Saved up until they are a number worth
# reading, or the player wears a permanent column of +0s.
func on_player_healed(amount: float, who: Survivor) -> void:
	who.heal_tally += amount
	if who.heal_tally < 2.0: return
	float_text(who.player.position, "+%d" % int(who.heal_tally), Color("a5e86a"))
	who.heal_tally = 0.0

func float_text(at: Vector2, text: String, colour: Color, pixels: int = 28) -> void:
	if numbers.get_child_count() >= number_cap: return
	var number: DamageNumber = NUMBER_SCENE.instantiate()
	number.announce(at, text, colour, pixels)
	numbers.add_child(number)

# With no argument every survivor keeps the character it was built with, which
# is what co-op needs -- the two seats picked separately. Solo passes the one
# armory selection and it lands on everybody.
func apply_character(index: int = -1) -> void:
	if survivors.is_empty(): return
	if index >= 0:
		selected_character = index
		for who in survivors: who.character = index
	for who in survivors:
		if not is_instance_valid(who.player): continue
		var character := CharacterCatalog.get_character(who.character)
		rebuild_stats(false, who)
		who.player.base_speed = float(character.speed)
		who.player.wear(String(character.texture))
		# Each character now carries its own colour in its own art, so seat 0 is
		# left alone -- tinting a purple slime purple only muddies it. Seat 1 is
		# still pushed warm, which is the one case where two players holding the
		# same character have to be able to tell themselves apart in a crowd.
		if who.seat == 0: who.player.tint = Color.WHITE
		else: who.player.tint = Color.WHITE.lerp(character.color.lerp(Paint.YELLOW, 0.6), 0.35)
		who.player.hp = who.player.max_hp
		who.player.refresh_pickup_radius()

# Wave clock and spawning only. Movement, collision and pickup drift all run in
# the actor _physics_process callbacks, which the tree pauses with the game.
func tick(delta: float) -> void:
	run_time += delta
	for who in survivors:
		who.nova_cooldown = maxf(0.0, who.nova_cooldown - delta)
		who.leech_wait = maxf(0.0, who.leech_wait - delta)
	pickup_clock = maxf(0.0, pickup_clock - delta)
	if pickup_clock <= 0.0: pickup_streak = 0
	aim_players()
	if round_phase == "shop" or round_phase == "won": return
	tick_swings(delta)
	if boss_alive(): make_way(boss)
	if round_phase == "outro":
		outro_left -= delta
		fire_weapons(delta)
		if outro_left <= 0.0: close_wave()
		return
	tick_blasts(delta)
	tick_arrivals(delta)
	if round_phase == "combat":
		var before := int(ceil(round_time_left))
		round_time_left = maxf(0.0, round_time_left - delta)
		# The last five seconds are counted out loud, climbing.
		if int(ceil(round_time_left)) < before and round_time_left <= 5.0 and audio != null:
			audio.play("ui_move", 7.0, 0.0, 1.5 - round_time_left * 0.1)
		spawn_enemies(delta)
		if round_time_left <= 0.0: round_phase = "cleanup"
	fire_weapons(delta)
	if round_phase == "cleanup": collapse(delta)
	else: cleanup_time = 0.0
	# A fuse still burning holds the wave open. Otherwise killing the last
	# bloater opens the shop and the blast lands on a player who is buying
	# things, which is both unfair and impossible to understand.
	if round_phase == "cleanup" and actors.get_child_count() == 0 and pending_blasts.is_empty() and pending_spawns.is_empty():
		if outro_length <= 0.0: close_wave()
		else: begin_outro()

func collapse(delta: float) -> void:
	cleanup_time += delta
	if cleanup_time < Balance.COLLAPSE_AFTER: return
	collapse_tick -= delta
	if collapse_tick > 0.0: return
	collapse_tick = Balance.COLLAPSE_TICK
	for node in actors.get_children():
		var enemy := node as Enemy
		if enemy == null or not enemy.alive or enemy.is_boss: continue
		fx.ember(enemy.position)
		enemy.wound = -PI * 0.5
		enemy.take_damage(enemy.max_hp * Balance.COLLAPSE_BITE)

# The wave is won and nothing is left to fight. Everything still lying around
# comes to the player, because walking back for it was a chore and leaving it
# behind was a punishment for fighting well.
func begin_outro() -> void:
	round_phase = "outro"
	outro_left = outro_length
	for shot in shots.get_children():
		if (shot as Projectile).hostile: shot.queue_free()
	sweep_pickups()
	audio.play("wave_clear")
	announce("WAVE CLEARED" if round_number < Balance.FINAL_WAVE else "NOTHING LEFT TO KILL")
	for who in living(): fx.sparkle(who.player.position, Paint.YELLOW, 14, 420.0)

func sweep_pickups() -> void:
	for node in pickups.get_children(): on_magnet_touched(node as Area2D, closest_survivor((node as Node2D).position))

func closest_survivor(at: Vector2) -> Survivor:
	var best: Survivor = null
	for who in living():
		if best == null or who.player.position.distance_squared_to(at) < best.player.position.distance_squared_to(at): best = who
	return best

func close_wave() -> void:
	clear_swings()
	# Anything that was still in flight is banked, not lost.
	if outro_length > 0.0:
		for node in pickups.get_children():
			var pickup := node as Pickup
			if pickup.target != null and not pickup.is_queued_for_deletion():
				pickup.collected.emit(pickup.value, pickup.kind)
				pickup.queue_free()
	if round_number >= Balance.FINAL_WAVE:
		round_phase = "won"
		audio.play("victory")
		run_won.emit()
	else:
		finish_wave()

# The wave ends into the shop rather than a timer, which is where a run
# actually gets built. begin_round is only reached when the player leaves it.
func finish_wave() -> void:
	round_phase = "shop"
	heal_between_waves()
	pay_road()
	# A board each, so the two players are not fighting over the same offers.
	for who in survivors:
		var harvest := int(who.stats.get_stat("harvesting"))
		if harvest > 0: who.materials += harvest
		who.ready = false
		who.shop.allowed_kinds = who.allowed_kinds
		who.shop.owned_classes = class_counts(who).keys()
		who.shop.owned_weapons = who.weapons.map(func(weapon: Weapon) -> Array: return [weapon.id, weapon.tier])
		who.shop.owned_items = who.items.size()
		who.shop.open(rng, round_number, who.stats.get_stat("luck"))
	if outro_length <= 0.0: audio.play("wave_clear")
	wave_cleared.emit()

# Both seats have to press NEXT WAVE. Returns whether everyone is now waiting,
# which is what actually starts the round.
func mark_ready(at_seat: int = 0) -> bool:
	seat(at_seat).ready = true
	return all_ready()

func all_ready() -> bool:
	for who in survivors:
		if not who.ready: return false
	return true

# Whether the next wave has more than one way to it.
func fork_ahead() -> bool:
	if not (round_number + 1) in Balance.FORKS: return false
	if roads.is_empty(): roads = RoadCatalog.roll(rng)
	return true

func take_road(index: int) -> void:
	if index >= 0 and index < roads.size(): road = roads[index]
	roads.clear()

func road_factor(key: String) -> float:
	return float(road.get(key, 1.0))

# What was promised on the sign.
func pay_road() -> void:
	for who in survivors:
		who.shop.discount = Balance.ROAD_SALE if String(road.get("prize", "")) == "sale" else 0.0
		if String(road.get("prize", "")) != "item": continue
		var prizes := ItemCatalog.all().filter(func(def: Dictionary) -> bool: return ItemCatalog.rarity(def) == "RARE")
		add_item(String(prizes[rng.randi_range(0, prizes.size() - 1)].id), who)
	road = {}

func begin_round() -> void:
	# Anyone who went down last wave comes back now, because somebody was still
	# standing when it ended -- had nobody been, the run would already be over.
	for who in survivors:
		if who.downed: revive(who)
		who.ready = false
	round_number += 1
	round_length = round_duration + minf(20.0, float(round_number - 1) * 2.0)
	round_time_left = round_length
	round_phase = "combat"
	spawn_timer = 0.15
	pending_spawns.clear()
	arena.set_biome(Arena.biome_for(round_number))
	announce("WAVE %d" % round_number, String(arena.look().name) if round_number % 5 == 1 else "")
	# A fresh set each wave, so a wave never inherits the last one's pressure.
	pick_gates()
	if round_number % 5 == 0:
		# Near enough to be seen arriving, on whichever side has room for it.
		var at := living()[0].player.position if not living().is_empty() else Arena.BOUNDS.get_center()
		var side := -1.0 if at.y > Arena.BOUNDS.get_center().y else 1.0
		var spot := Vector2(clampf(at.x, Arena.BOUNDS.position.x + 200.0, Arena.BOUNDS.end.x - 200.0), at.y + side * 430.0)
		boss = spawn_enemy(EnemyCatalog.boss(round_number), spot, true)
		announce(String(boss.definition.name), String(boss.definition.get("title", "")))
		fx.stomp(spot, 260.0)
		add_shake(18.0)
		audio.play("boom")

# Surviving a wave pays back part of the bar. Once per wave and capped at max
# HP, so unlike the per-kill heal it cannot be farmed -- and it is what stops a
# run being a one-way ratchet where wave 6 is fought on wave 1's leftovers.
# The missing-health share means a wave survived at a sliver recovers more than
# a wave walked through untouched, without ever exceeding the cap.
func heal_between_waves() -> void:
	for who in living():
		var flat := who.player.max_hp * Balance.WAVE_CLEAR_HEAL
		var missing := maxf(0.0, who.player.max_hp - who.player.hp) * Balance.WAVE_CLEAR_HEAL_MISSING
		who.player.heal(flat + missing)

# A boss frees itself the frame it dies, so validity is the only safe test.
func boss_alive() -> bool:
	return boss != null and is_instance_valid(boss) and boss.alive

# What the run was, for AchievementCatalog to read. Every value is a high-water
# mark across both seats, so a co-op run is judged on what the pair managed.
func run_summary() -> Dictionary:
	var best_weapons := 0
	var best_tier := 0
	for who in survivors:
		best_weapons = maxi(best_weapons, who.weapons.size())
		for weapon in who.weapons: best_tier = maxi(best_tier, weapon.tier)
	return {
		"wave": round_number,
		"kills": kills,
		"bosses": bosses_killed,
		"weapons": best_weapons,
		"tier": best_tier,
		"danger": danger,
		"coop": 1 if coop else 0,
		"won": 1 if round_phase == "won" else 0,
	}

# --- shop transactions -------------------------------------------------------

func toggle_lock(index: int, at_seat: int = 0) -> bool:
	if not seat(at_seat).shop.toggle_lock(index): return false
	audio.play("ui_click")
	return true

func offer_affordable(index: int, at_seat: int = 0) -> bool:
	var who := seat(at_seat)
	if index < 0 or index >= who.shop.offers.size(): return false
	var offer: Dictionary = who.shop.offers[index]
	return not offer.is_empty() and who.materials >= int(offer.price)

func buy(index: int, at_seat: int = 0) -> bool:
	if not offer_affordable(index, at_seat): return false
	var who := seat(at_seat)
	var offer: Dictionary = who.shop.offers[index]
	if offer.kind == "weapon":
		if not WeaponCatalog.allows(String(offer.id), who.allowed_kinds): return false
		# A full rack is a hard block now that merging is deliberate. It is not a
		# dead end: two of a kind can be combined right there in the shop, which
		# frees the slot the purchase needs.
		if who.weapons.size() >= who.weapon_slots: return false
	who.materials -= int(offer.price)
	who.shop.take(index)
	if offer.kind == "weapon": add_weapon(String(offer.id), int(offer.tier), who)
	else: add_item(String(offer.id), who)
	audio.play("buy")
	return true

func reroll_shop(at_seat: int = 0) -> bool:
	var who := seat(at_seat)
	var cost := who.shop.reroll_cost()
	if who.materials < cost: return false
	# Paying to respin a board that is entirely pinned changes nothing.
	if not who.shop.has_unlocked_offer(): return false
	who.materials -= cost
	who.shop.owned_classes = class_counts(who).keys()
	who.shop.owned_weapons = who.weapons.map(func(weapon: Weapon) -> Array: return [weapon.id, weapon.tier])
	who.shop.owned_items = who.items.size()
	who.shop.reroll(rng, round_number, who.stats.get_stat("luck"))
	audio.play("reroll")
	return true

func sell_weapon(index: int, at_seat: int = 0) -> bool:
	var who := seat(at_seat)
	if index < 0 or index >= who.weapons.size() or who.weapons.size() <= 1: return false
	who.materials += who.weapons[index].sell_value()
	who.weapons.remove_at(index)
	rebuild_stats(false, who)
	audio.play("sell")
	return true

func add_weapon(id: String, tier: int, who: Survivor = null) -> void:
	var owner := who if who != null else me
	owner.weapons.append(Weapon.new(id, tier))
	rebuild_stats(false, owner)

# Two of the same weapon at the same tier merge into one a tier higher.
#
# This is a shop action the player takes, not something that happens to them.
# It used to fire on its own at three of a kind, which meant the interesting
# decision -- a second barrel firing now, or one weapon that hits far harder --
# was made for you the moment you bought the third. An automatic rule and a
# button would also be two sources of truth for the same merge, and the
# automatic one would always win before the button could be pressed.
func combine_partner(index: int, at_seat: int = 0) -> int:
	var who := seat(at_seat)
	if index < 0 or index >= who.weapons.size(): return -1
	var weapon: Weapon = who.weapons[index]
	if weapon.tier >= WeaponCatalog.MAX_TIER: return -1
	for i in range(who.weapons.size()):
		if i == index: continue
		if who.weapons[i].id == weapon.id and who.weapons[i].tier == weapon.tier: return i
	return -1

func can_combine(index: int, at_seat: int = 0) -> bool:
	return combine_partner(index, at_seat) >= 0

func combine_weapon(index: int, at_seat: int = 0) -> bool:
	var partner := combine_partner(index, at_seat)
	if partner < 0: return false
	var who := seat(at_seat)
	var weapons: Array[Weapon] = who.weapons
	var weapon: Weapon = weapons[index]
	var id := weapon.id
	var tier := weapon.tier
	# The rack is mutated in place, never reassigned: the player node holds the
	# same array to draw the weapons orbiting it, and a fresh one would leave it
	# drawing the old rack. Higher index first, or the second erase shifts under
	# itself and takes the wrong weapon.
	weapons.remove_at(maxi(index, partner))
	weapons.remove_at(mini(index, partner))
	weapons.append(Weapon.new(id, tier + 1))
	# Weapon count feeds the class bonuses and every per-weapon item, and it just
	# went down by one, so the whole sheet has to be recomputed.
	rebuild_stats(false, who)
	audio.play("merge")
	return true

func add_item(id: String, who: Survivor = null) -> void:
	var owner := who if who != null else me
	owner.items.append(id)
	rebuild_stats(true, owner)

# What a `per` item counts. Anything added here becomes available to every
# synergy item at once.
func synergy_count(of: String, who: Survivor = null) -> int:
	var owner := who if who != null else me
	match of:
		"weapons": return owner.weapons.size()
		# Capped: this is the count that reaches 40 in a finished run, and the
		# three items reading it were the whole immortality problem. The other
		# counts below top out at six on their own.
		"items": return mini(owner.items.size(), Balance.SYNERGY_ITEM_CAP)
		"empty_slots": return maxi(0, owner.weapon_slots - owner.weapons.size())
		"melee":
			var melee := 0
			for weapon in owner.weapons:
				if weapon.kind() == "melee": melee += 1
			return melee
	return 0

# Items can scale off the rest of the build, so the sheet cannot be added to
# once and forgotten -- selling a weapon has to take an Arsenal Link bonus with
# it. Everything is recomputed from the character, the level-ups and the items.
# How many of each weapon class are equipped. A weapon in two classes counts
# for both, which is what makes those weapons worth more than their numbers.
func class_counts(who: Survivor = null) -> Dictionary:
	var owner := who if who != null else me
	var counts := {}
	if owner == null: return counts
	for weapon in owner.weapons:
		for id in WeaponCatalog.classes_of(weapon.id):
			counts[id] = int(counts.get(id, 0)) + 1
	return counts

# The bonus for a class at a given count: one step per weapon past the first.
func class_steps(count: int) -> int:
	return clampi(count - 1, 0, WeaponCatalog.CLASS_STEP_CAP)

func rebuild_stats(heal_gain: bool = false, who: Survivor = null) -> void:
	var owner := who if who != null else me
	if owner == null: return
	var before := owner.stats.get_stat("max_hp")
	var fresh := Stats.new()
	var character := CharacterCatalog.get_character(owner.character)
	fresh.set_stat("max_hp", float(character.hp))
	fresh.apply_dict(character.get("stats", {}))
	fresh.apply_dict(owner.upgrade_totals)
	for id in owner.items:
		var def := ItemCatalog.get_item(id)
		fresh.apply_dict(def.stats)
		if def.has("per"):
			var per: Dictionary = def.per
			fresh.add(String(per.stat), float(per.amount) * float(synergy_count(String(per.of), owner)))
	# Weapon class set bonuses, applied after the items so a class bonus and a
	# per-item bonus can both land on the same stat.
	var counts := class_counts(owner)
	for id in counts:
		var steps := class_steps(int(counts[id]))
		if steps <= 0: continue
		var spec: Dictionary = WeaponCatalog.CLASSES[id]
		for stat in spec.per_step:
			fresh.add(String(stat), float(spec.per_step[stat]) * float(steps))
	owner.stats = fresh
	if not is_instance_valid(owner.player): return
	owner.player.stats = owner.stats
	var gained := owner.stats.get_stat("max_hp") - before
	if heal_gain and gained > 0.0: owner.player.hp += gained
	owner.player.hp = clampf(owner.player.hp, 0.0, owner.player.max_hp)
	owner.player.refresh_pickup_radius()

# --- combat ------------------------------------------------------------------

func spawn_enemies(delta: float) -> void:
	gate_timer -= delta
	if gate_timer <= 0.0 or spawn_gates.is_empty(): pick_gates()
	# Above the ceiling the spawner simply waits. The clock is not decremented
	# either, so clearing bodies does not immediately dump a backlog on you.
	if actors.get_child_count() + pending_spawns.size() >= Balance.MAX_LIVE_ENEMIES: return
	spawn_timer -= delta
	if spawn_timer > 0.0: return
	# Two players kill far faster than one, so the crowd arrives faster too.
	var crowd := 1.0 + Balance.COOP_SPAWN * float(maxi(0, survivors.size() - 1))
	if boss_alive(): crowd *= Balance.BOSS_CROWD
	spawn_timer = Balance.spawn_interval(round_number, danger) / crowd / road_factor("count")
	var options := EnemyCatalog.available(round_number)
	var elite_odds := Balance.elite_chance(round_number) + float(road.get("elite", 0.0))
	var crowd_size := Balance.spawn_crowd(round_number)
	for count in range(int(crowd_size) + (1 if rng.randf() < fmod(crowd_size, 1.0) else 0)):
		var def := EnemyCatalog.pick(rng, options)
		pending_spawns.append({"def": def, "at": spawn_point(), "elite": rng.randf() < elite_odds,
			"timer": Balance.SPAWN_TELEGRAPH, "total": Balance.SPAWN_TELEGRAPH})

func tick_arrivals(delta: float) -> void:
	if pending_spawns.is_empty(): return
	var waiting: Array[Dictionary] = []
	for mark in pending_spawns:
		mark.timer -= delta
		if mark.timer > 0.0:
			waiting.append(mark)
			continue
		spawn_enemy(mark.def, mark.at, false, mark.elite)
		fx.arrive(mark.at, mark.def.goo, float(mark.def.radius))
	pending_spawns = waiting

# Which way the crowd comes from for the next few seconds. Shapes rather than
# random directions: one side leans on you, opposite sides pincer you, and a
# corner pair pushes you diagonally. Every one of them leaves somewhere to go,
# which a uniformly random edge does not.
func pick_gates() -> void:
	gate_timer = Balance.SPAWN_GATE_SECONDS
	var base := float(rng.randi_range(0, 7)) * TAU / 8.0
	var fresh: Array[float] = []
	match rng.randi_range(0, 3):
		0: fresh.append(base)
		1:
			fresh.append(base)
			fresh.append(base + PI)
		2:
			fresh.append(base)
			fresh.append(base + TAU / 8.0)
		_:
			# A fan across one side rather than three points around the circle.
			# Three spread gates put something in six of eight directions, which
			# is the "surrounded" this exists to stop.
			fresh.append(base - TAU / 8.0)
			fresh.append(base)
			fresh.append(base + TAU / 8.0)
	spawn_gates = fresh

# Where a ray leaving the centre at `angle` meets the band. The arena is a
# rectangle, so whichever axis the ray reaches first is the edge it lands on.
static func border_point(band: Rect2, angle: float) -> Vector2:
	var dir := Vector2.RIGHT.rotated(angle)
	var half := band.size * 0.5
	var tx: float = INF if absf(dir.x) < 0.0001 else half.x / absf(dir.x)
	var ty: float = INF if absf(dir.y) < 0.0001 else half.y / absf(dir.y)
	return band.get_center() + dir * minf(tx, ty)

# Along the edge of what the player can see, on the side the pressure is coming
# from: close enough to matter within a second or two, far enough to react to.
func spawn_point() -> Vector2:
	var band := Arena.BOUNDS.grow(-34.0)
	if spawn_gates.is_empty(): pick_gates()
	var live := living()
	for attempt in range(8):
		var gate: float = spawn_gates[rng.randi_range(0, spawn_gates.size() - 1)]
		var angle := gate + rng.randf_range(-Balance.SPAWN_GATE_SPREAD, Balance.SPAWN_GATE_SPREAD)
		var p := border_point(band, angle)
		if not live.is_empty():
			var near := live[rng.randi_range(0, live.size() - 1)].player.position
			var ring := near + Vector2(cos(angle) * 660.0, sin(angle) * 460.0) * rng.randf_range(0.8, 1.05)
			# Against a wall there is no room on that side, so it comes from
			# wherever along the wall it can.
			p = Vector2(clampf(ring.x, band.position.x, band.end.x), clampf(ring.y, band.position.y, band.end.y))
		# Clear of everybody, not just seat 0: in co-op an enemy dropped on the
		# other player's head is exactly as unfair.
		var crowded := false
		for who in live:
			if p.distance_to(who.player.position) <= 230.0: crowded = true
		if not crowded: return arena.clear_of_solids(p, 34.0)
	return arena.clear_of_solids(border_point(band, rng.randf() * TAU), 34.0)

# A boss walks through the scenery rather than round it.
func make_way(big: Enemy) -> void:
	for solid in arena.trample(big.position, big.radius):
		for i in range(4): fx.puff(solid.at + fx.around(0, 40), fx.around(60, 160), 40.0)
		for i in range(7): fx.chunks.emit(ParticleField.CHIP, solid.at, fx.around(120, 340) + Vector2(0, -240), 0.6, 18.0, 9.0, arena.look().ink, 0.4, 900.0, randf() * TAU, randf_range(-14, 14))
		add_shake(6.0)
		audio.play("boom", -12.0, 0.1, 1.5)

func spawn_enemy(def: Dictionary, at: Vector2, is_boss: bool, is_elite: bool = false) -> Enemy:
	var enemy: Enemy = ENEMY_SCENE.instantiate()
	enemy.position = at
	actors.add_child(enemy)
	enemy.configure(def, round_number, player_nodes(), is_boss, is_elite)
	enemy.apply_danger(danger)
	# The plain slime is the colour of wherever it lives.
	if String(def.get("id", "")) == "husk": enemy.dye(arena.look().slime)
	# Two racks put out well over twice one player's damage -- most of the sheet
	# is per-weapon -- so the crowd needs more than twice the health to match.
	if survivors.size() > 1:
		enemy.max_hp *= 1.0 + Balance.COOP_ENEMY_HP * float(survivors.size() - 1)
		enemy.hp = enemy.max_hp
	enemy.toughen(road_factor("hp"), road_factor("speed"), road_factor("hurt"))
	enemy.died.connect(on_enemy_died)
	enemy.damaged.connect(on_enemy_damaged)
	enemy.wants_shot.connect(on_enemy_shot)
	enemy.wants_blast.connect(on_enemy_blast)
	enemy.wants_heal.connect(on_enemy_heal)
	enemy.wants_spawn.connect(on_enemy_spawn.bind(enemy))
	enemy.popped.connect(on_enemy_popped)
	enemy.landed.connect(on_enemy_landed)
	enemy.burning.connect(func(where: Vector2) -> void: fx.ember(where))
	enemy.raged.connect(on_boss_raged)
	enemy.telegraphed.connect(func(_where: Vector2, big: bool) -> void: audio.play("dash", -2.0 if big else -8.0, 0.05, 0.6))
	return enemy

# It has had enough. Said out loud, because everything it does from here is worse.
func on_boss_raged(big: Enemy) -> void:
	announce("ENRAGED" if big.phase == 1 else "FURIOUS", String(big.definition.name))
	for i in range(Balance.BOSS_RAGE_BANDAGES):
		var spot := big.position + Vector2.from_angle(TAU * float(i) / float(Balance.BOSS_RAGE_BANDAGES) + big.age) * 190.0
		drop_pickup(spot.clamp(Arena.BOUNDS.position + Vector2(60, 60), Arena.BOUNDS.end - Vector2(60, 60)), int(Balance.HEALTH_DROP_AMOUNT), Pickup.KIND_HEALTH)
	fx.stomp(big.position, 300.0)
	add_shake(20.0)
	hit_stop(0.12)
	audio.play("boom", 0.0, 0.0, 0.8)

# The heavy ones are felt.
func on_enemy_landed(enemy: Enemy) -> void:
	if enemy.radius < 27.0: return
	fx.dust(enemy.position + Vector2(0, enemy.radius * 0.9), enemy.radius * 0.6)
	if enemy.is_boss:
		fx.track_mark(enemy.position + Vector2(0, enemy.radius * 0.9), enemy.radius * 2.6)
		add_shake(2.2)

# --- what enemies ask for ----------------------------------------------------

func on_enemy_blast(at: Vector2, reach: float, damage: float, delay: float, from: Vector2) -> void:
	var band := Arena.BOUNDS
	var spot := Vector2(clampf(at.x, band.position.x, band.end.x), clampf(at.y, band.position.y, band.end.y))
	pending_blasts.append({"at": spot, "spec": {"radius": reach, "damage": damage}, "timer": delay, "total": delay,
		"from": from, "colour": Color("a8cc4a")})

func on_enemy_heal(at: Vector2, reach: float, share: float) -> void:
	fx.ring(at, Paint.PINK, 20.0, reach, 0.4)
	for node in actors.get_children():
		var enemy := node as Enemy
		if enemy == null or not enemy.alive or enemy.is_boss or enemy.hp >= enemy.max_hp: continue
		if enemy.position.distance_to(at) > reach: continue
		enemy.hp = minf(enemy.max_hp, enemy.hp + enemy.max_hp * share)
		fx.heal(enemy.position)

func on_enemy_spawn(id: String, count: int, mother: Enemy) -> void:
	for i in range(count):
		var at := mother.position + Vector2.from_angle(TAU * float(i) / float(count)) * (mother.radius + 90.0)
		var band := Arena.BOUNDS.grow(-34.0)
		at = Vector2(clampf(at.x, band.position.x, band.end.x), clampf(at.y, band.position.y, band.end.y))
		pending_spawns.append({"def": EnemyCatalog.get_enemy(id), "at": at, "elite": false, "timer": 0.5 + 0.08 * i, "total": 0.5 + 0.08 * i})

func on_enemy_popped(enemy: Enemy) -> void:
	var rig := enemy.rig
	var goo: Color = enemy.goo()
	fx.death(enemy.position, enemy.wound, goo, enemy.radius, rig.body, rig.size, rig.facing < 0.0, enemy.tint)
	if enemy.is_boss:
		for i in range(5): fx.explosion(enemy.position + Vector2.from_angle(TAU * i / 5.0) * 70.0, goo, 150.0)
		fx.stomp(enemy.position, 420.0)
	elif enemy.is_elite:
		fx.explosion(enemy.position, Paint.YELLOW, 80.0)

func on_enemy_damaged(at: Vector2, amount: float, crit: bool) -> void:
	audio.play("crit" if crit else "hit")
	if numbers.get_child_count() >= number_cap: return
	var number: DamageNumber = NUMBER_SCENE.instantiate()
	number.setup(at, amount, crit)
	# Added straight away, not deferred: a DamageNumber carries no collision
	# shape, so the physics server has no objection, and deferring would make
	# the cap above read a stale count and let every hit through.
	numbers.add_child(number)

# Distances are measured from a point rather than from "the player", because in
# co-op each survivor's weapons pick their own targets from where they stand.
func nearest_enemy_to(origin: Vector2, within: float = INF) -> Enemy:
	var best: Enemy = null
	var best_distance := within
	for node in actors.get_children():
		var enemy := node as Enemy
		if enemy == null or not enemy.alive: continue
		# To its edge, not its middle: the near side of a boss is what a sword
		# can reach.
		var distance: float = origin.distance_to(enemy.position) - enemy.radius
		if distance < best_distance:
			best = enemy
			best_distance = distance
	return best

func nearest_enemy(within: float = INF) -> Enemy:
	if not is_instance_valid(player): return null
	return nearest_enemy_to(player.position, within)

func aim_players() -> void:
	for who in survivors:
		if not is_instance_valid(who.player) or who.downed: continue
		var target := nearest_enemy_to(who.player.position)
		if target != null and target.position.distance_to(who.player.position) < 640.0: who.player.aim_at(target.global_position)
		else: who.player.face_travel()

# Each weapon runs its own cooldown and picks its own target inside its own
# reach, so a short shotgun and a long rifle behave differently on the same
# frame instead of sharing one timer.
func fire_weapons(delta: float) -> void:
	for who in living(): fire_for(who, delta)

func fire_for(who: Survivor, delta: float) -> void:
	var player: Player = who.player
	var stats: Stats = who.stats
	# The rack drawn around the player reads straight off this list.
	player.weapons = who.weapons
	for i in range(who.weapons.size()):
		var weapon: Weapon = who.weapons[i]
		weapon.settle(delta)
		# An orbital is always out there grinding, so it never waits for a
		# target to come into reach the way the others do.
		if weapon.kind() == "orbital":
			tick_orbital(who, weapon, delta)
			continue
		weapon.timer -= delta
		if weapon.timer > 0.0: continue
		var reach := weapon.attack_range(stats)
		var target := nearest_enemy_to(player.position, reach)
		if target == null:
			# Nothing in range: settle in behind the way the player is facing.
			weapon.aim = lerp_angle(weapon.aim, player.last_move.angle(), 0.15)
			continue
		# Fired from where the weapon is actually floating, not from the navel.
		var hand := WeaponRack.slot_offset(i, who.weapons.size())
		weapon.aim = (target.position - player.position - hand).angle()
		weapon.timer = weapon.cooldown(stats)
		weapon.flash = 0.09
		weapon.recoil = 1.0
		fire(who, weapon, target, reach, hand)

func fire(who: Survivor, weapon: Weapon, target: Enemy, reach: float, hand: Vector2 = Vector2.ZERO) -> void:
	match weapon.kind():
		"melee": swing_melee(who, weapon, target, reach)
		"chain": arc_lightning(who, weapon, target, hand)
		_: fire_shots(who, weapon, target, reach, hand)

# Straight to the first target and then body to body, a little weaker each jump.
# There is no shot to dodge and no way to miss, so the numbers are what pay.
func arc_lightning(who: Survivor, weapon: Weapon, target: Enemy, hand: Vector2) -> void:
	var stats: Stats = who.stats
	var def := weapon.def()
	var points := PackedVector2Array([who.player.position + hand + Vector2.from_angle(weapon.aim) * 24.0])
	var hit: Array[Enemy] = []
	var next: Enemy = target
	var damage := weapon.damage(stats)
	while next != null and hit.size() < int(def.get("jumps", 3)) + weapon.tier:
		hit.append(next)
		points.append(next.position)
		var best: Enemy = null
		var best_distance := float(def.get("jump_reach", 210.0))
		for node in actors.get_children():
			var enemy := node as Enemy
			if enemy == null or not enemy.alive or enemy in hit: continue
			var distance := enemy.position.distance_to(next.position)
			if distance < best_distance:
				best = enemy
				best_distance = distance
		next = best
	fx.lightning(points, def.color)
	audio.play("shoot_%s" % def.get("sound", "medium"), 0.0, 0.1, 1.35)
	for enemy in hit:
		var crit := stats.roll_crit(rng)
		linger(enemy, stats)
		enemy.chill(minf(stats.slow_factor(), 0.75), 0.35)
		enemy.wound = weapon.aim
		enemy.take_damage(damage * crit, crit > 1.0)
		on_damage_dealt(damage * crit, who)
		damage *= 0.86

# A sweep in front of the player. Nothing is hurt here: the swing goes round and
# hits things as it gets to them. See MeleeSwing.
func swing_melee(who: Survivor, weapon: Weapon, target: Enemy, reach: float) -> void:
	if is_instance_valid(weapon.swinging): return
	var def := weapon.def()
	var facing: Vector2 = (target.position - who.player.position).normalized()
	var heavy := float(def.get("knockback", 260.0)) > 500.0
	weapon.way = -weapon.way
	var span := minf(float(def.get("swing", 0.24)), weapon.cooldown(who.stats) * 0.92)
	var swing: MeleeSwing = SWING_SCENE.instantiate()
	swing.setup(who, weapon, facing.angle(), float(def.get("arc", 1.8)), reach, span, def.color, weapon.way)
	swing.position = who.player.position
	swing.z_index = 5
	add_child(swing)
	swing.reset_physics_interpolation()
	weapon.swinging = swing
	swings.append(swing)
	who.player.rig.jab = facing * (16.0 if heavy else 10.0)
	audio.play("shoot_%s" % def.get("sound", "medium"))

func tick_swings(delta: float) -> void:
	for swing in swings.duplicate():
		var who: Survivor = swing.owner_seat
		if swing.done() or not who.alive():
			swings.erase(swing)
			swing.queue_free()
			continue
		for enemy in swing.turn_to(delta, actors.get_children(), who.player.position): cut(swing, enemy)

func clear_swings() -> void:
	for swing in swings: swing.queue_free()
	swings.clear()

# The blade has just reached this one.
func cut(swing: MeleeSwing, enemy: Enemy) -> void:
	var who := swing.owner_seat
	var stats := who.stats
	var offset: Vector2 = enemy.position - who.player.position
	var knock := float(swing.weapon.def().get("knockback", 260.0))
	var crit := stats.roll_crit(rng)
	var damage := swing.weapon.damage(stats) * crit
	# The weapon's own shove plus whatever the sheet adds to it.
	enemy.push(offset, knock + stats.knockback_force())
	linger(enemy, stats)
	# Knocked the way the blade is travelling, not straight back.
	enemy.wound = offset.angle() + 0.7 * swing.side
	fx.impact(enemy.position - offset.normalized() * enemy.radius * 0.7, enemy.wound, swing.tint, crit > 1.0)
	if swing.struck.size() == 1:
		if knock > 500.0:
			add_shake(5.0)
			hit_stop(0.035)
		shove_camera(Vector2.from_angle(enemy.wound), 6.0 if knock > 500.0 else 2.5)
	enemy.take_damage(damage, crit > 1.0)
	on_damage_dealt(damage, who)

# Circles the player and damages whatever it passes over, on its own cooldown
# so it grinds rather than deleting a crowd on contact.
func tick_orbital(who: Survivor, weapon: Weapon, delta: float) -> void:
	var player: Player = who.player
	var stats: Stats = who.stats
	var def := weapon.def()
	weapon.orbit += delta * float(def.get("orbit_speed", 2.2))
	weapon.aim = weapon.orbit + PI * 0.5
	weapon.orbit_radius = float(def.get("orbit_radius", 110.0)) * stats.range_multiplier()
	weapon.timer -= delta
	if weapon.timer > 0.0: return
	var spot: Vector2 = player.position + Vector2.RIGHT.rotated(weapon.orbit) * weapon.orbit_radius
	var hit := float(def.get("orbit_hit", 34.0))
	var struck := false
	for node in actors.get_children():
		var enemy := node as Enemy
		if enemy == null or not enemy.alive: continue
		if enemy.position.distance_to(spot) > hit + enemy.radius: continue
		var crit := stats.roll_crit(rng)
		linger(enemy, stats)
		enemy.wound = (enemy.position - player.position).angle()
		fx.impact(enemy.position, enemy.wound, def.color, crit > 1.0)
		enemy.take_damage(weapon.damage(stats) * crit, crit > 1.0)
		struck = true
	if struck:
		weapon.timer = weapon.cooldown(stats)
		weapon.flash = 0.09
		weapon.recoil = 1.0
		audio.play("hit")

func fire_shots(who: Survivor, weapon: Weapon, target: Enemy, reach: float, hand: Vector2 = Vector2.ZERO) -> void:
	var player: Player = who.player
	var stats: Stats = who.stats
	var def := weapon.def()
	var damage := weapon.damage(stats)
	var direction: Vector2 = (target.position - player.position - hand).normalized()
	var muzzle: Vector2 = player.position + hand + direction * 26.0
	var shots_fired := maxi(1, int(def.shots)) + stats.extra_shots(rng)
	var spread := float(def.spread)
	if shots_fired > 1: spread = maxf(spread, 0.07)
	var bullet_speed := float(def.bullet_speed)
	# Lifetime comes from reach, so the range shown in the shop is the range
	# actually fired, including any Range stat stacked on top.
	var life: float = maxf(0.08, reach / maxf(bullet_speed, 1.0))
	for i in range(shots_fired):
		var offset := 0.0
		if shots_fired > 1: offset = lerpf(-spread, spread, float(i) / float(shots_fired - 1))
		elif spread > 0.0: offset = rng.randf_range(-spread, spread)
		var crit := stats.roll_crit(rng)
		var shot := add_shot(who, direction.rotated(offset), bullet_speed, life, damage * crit, def.color, int(def.pierce), crit > 1.0)
		shot.position = muzzle if player.position.distance_to(target.position) > 74.0 else player.position + hand * 0.4
		shot.reset_physics_interpolation()
		shot.dress(def, player)
		shot.heat = stats.burn_per_second()
		shot.struck.connect(on_shot_struck)
		if shot.blast > 0.0: shot.burst.connect(on_shot_burst.bind(shot, who))
		var homing := float(def.get("homing", 0.0))
		if homing > 0.0: shot.chase(target, homing)
	var punch := float(def.get("punch", 1.0))
	if String(def.get("look", "")) != "flame":
		fx.muzzle(muzzle, direction.angle(), def.color, clampf(punch, 0.6, 1.8))
		if def.get("casing", false): fx.casing(player.position + hand, direction.angle())
	# Only the heavy ones move the camera, and only backwards.
	if punch >= 1.4: shove_camera(-direction, punch * 3.2)
	audio.play("shoot_%s" % def.get("sound", "light"), -5.0 if weapon.cooldown(stats) < 0.25 else 0.0)

func on_shot_struck(at: Vector2, heading: float, colour: Color, crit: bool) -> void:
	fx.impact(at, heading, colour, crit)

# A rocket pays its damage out again to everything standing near where it landed.
func on_shot_burst(at: Vector2, shot: Projectile, who: Survivor) -> void:
	fx.explosion(at, shot.color, shot.blast)
	audio.play("boom", -9.0, 0.12, 1.25)
	add_shake(4.0)
	for node in actors.get_children():
		var enemy := node as Enemy
		if enemy == null or not enemy.alive: continue
		var offset := enemy.position - at
		if offset.length() > shot.blast + enemy.radius: continue
		enemy.wound = offset.angle()
		enemy.push(offset, 260.0)
		enemy.take_damage(shot.damage * 0.8, shot.crit)
		on_damage_dealt(shot.damage * 0.8, who)

func add_shot(who: Survivor, direction: Vector2, speed: float, life: float, damage: float, color: Color, pierce: int, is_crit: bool = false) -> Projectile:
	var shot: Projectile = SHOT_SCENE.instantiate()
	shots.add_child(shot)
	shot.launch(who.player.position, direction, speed, damage, life, color, pierce, false, is_crit)
	shot.controls(who.stats.knockback_force(), who.stats.slow_factor())
	# Bound to the seat that fired it, so lifesteal pays the player who shot
	# rather than whoever happens to be seat 0.
	shot.dealt_damage.connect(on_damage_dealt.bind(who))
	return shot

# Called for every hit, however small: what matters to lifesteal is that it landed.
func on_damage_dealt(_amount: float, who: Survivor = null) -> void:
	var owner := who if who != null else me
	if owner == null: return
	var leech := owner.stats.get_stat("lifesteal")
	if leech <= 0.0 or not is_instance_valid(owner.player): return
	if owner.leech_wait > 0.0 or rng.randf() * 100.0 >= leech: return
	owner.leech_wait = Balance.LIFESTEAL_WAIT
	owner.player.heal(Balance.LIFESTEAL_HEAL)

func on_enemy_shot(from: Vector2, direction: Vector2, damage: float, shot_speed: float) -> void:
	var shot: Projectile = SHOT_SCENE.instantiate()
	shots.add_child(shot)
	shot.launch(from, direction, shot_speed, damage, 3.0, Paint.RED, 0, true)
	shot.struck.connect(on_shot_struck)

func on_enemy_died(at: Vector2, material_value: int, was_boss: bool, definition: Dictionary = {}) -> void:
	kills += 1
	if was_boss: bosses_killed += 1
	if definition.has("explodes"): explode(at, definition.explodes)
	if definition.has("splits"): split(at, definition.splits)
	audio.play("kill")
	if was_boss:
		add_shake(Balance.SHAKE_BOSS_DEATH)
		hit_stop(Balance.HITSTOP_BOSS_DEATH)
	else:
		add_shake(Balance.SHAKE_KILL)
	var coins := coins_for(material_value)
	if coins > 0: drop_pickup(at, coins, Pickup.KIND_MATERIAL)
	# Luck nudges the bandage roll, so the stat is worth something outside the
	# shop as well.
	if rng.randf() < bandage_odds():
		drop_pickup(at, Balance.HEALTH_DROP_AMOUNT, Pickup.KIND_HEALTH)
	# A steady trickle as well, so a long clean wave still repays the player
	# when no bandage happens to roll.
	if kills % Balance.HEAL_EVERY_KILLS == 0:
		for who in living(): who.player.heal(Balance.HEAL_ON_KILLS)

# Everybody's luck counts: a drop on the ground is there for either player.
func bandage_odds() -> float:
	var luck := 0.0
	for who in survivors: luck += who.stats.get_stat("luck")
	return Balance.HEALTH_DROP_CHANCE * (1.0 + luck / 200.0)

# Fractions are rolled for rather than rounded, so 1.4 coins is worth 1.4 coins.
func coins_for(value: int) -> int:
	var exact := float(value) * road_factor("coins") * Balance.coin_rate(round_number)
	return int(exact) + (1 if rng.randf() < exact - floorf(exact) else 0)

# A bloater hurts the player on death, so killing one at your feet is a real
# mistake rather than free materials.
func explode(at: Vector2, spec: Dictionary) -> void:
	# Warn first, hurt after. The player's own gun is what kills a bloater, so
	# an explosion on the death frame arrives with no cause the player can see:
	# 26 damage out of a corpse they had already stopped looking at.
	pending_blasts.append({"at": at, "spec": spec, "timer": Balance.BLOAT_FUSE, "total": Balance.BLOAT_FUSE,
		"colour": Paint.RED})

func tick_blasts(delta: float) -> void:
	if pending_blasts.is_empty(): return
	var burning: Array[Dictionary] = []
	for blast in pending_blasts:
		blast.timer -= delta
		if blast.timer <= 0.0: detonate(blast.at, blast.spec, blast.get("colour", Paint.RED))
		else: burning.append(blast)
	pending_blasts = burning

# The blast itself, once the fuse has burned down. Standing in the ring still
# costs the full damage -- the warning buys a reaction, not an exemption.
func detonate(at: Vector2, spec: Dictionary, colour: Color = Paint.RED) -> void:
	var radius := float(spec.get("radius", 150.0))
	add_shake(Balance.SHAKE_NOVA * (0.35 if radius < 120.0 else 0.6))
	audio.play("boom", -9.0 if radius < 120.0 else -5.0, 0.1, 1.2 if radius < 120.0 else 1.0)
	fx.explosion(at, colour, radius)
	for who in living():
		if who.player.position.distance_to(at) <= radius:
			who.player.hurt(float(spec.get("damage", 25.0)))

# Splits are spawned deferred: this runs inside the projectile collision
# callback, and the physics server will not take a new body mid-query.
func split(at: Vector2, spec: Dictionary) -> void:
	for i in range(int(spec.get("count", 2))):
		var offset := Vector2.RIGHT.rotated(rng.randf() * TAU) * rng.randf_range(24.0, 48.0)
		spawn_split.call_deferred(String(spec.get("into", "husk")), at + offset)

func spawn_split(id: String, at: Vector2) -> void:
	if round_phase in ["shop", "won", "outro"]: return
	# A parent killed against the wall would otherwise drop its children inside
	# it, where the walls hold them out of reach.
	var band := Arena.BOUNDS.grow(-24.0)
	var spot := arena.clear_of_solids(Vector2(clampf(at.x, band.position.x, band.end.x), clampf(at.y, band.position.y, band.end.y)), 26.0)
	spawn_enemy(EnemyCatalog.get_enemy(id), spot, false)

func drop_pickup(at: Vector2, amount: int, kind: String) -> void:
	var pickup: Pickup = PICKUP_SCENE.instantiate()
	# Never inside a tree, where nobody could get at it.
	pickup.setup(arena.clear_of_solids(at, 14.0), amount, kind)
	pickup.collected.connect(on_pickup_collected)
	# This runs inside the projectile collision callback, and the physics
	# server refuses to have an Area2D added while it is flushing queries.
	pickups.add_child.call_deferred(pickup)
	if round_phase == "outro": sweep_pickups.call_deferred()

# Whichever magnet touched it claims it, which is what makes spreading out to
# collect worth doing rather than both standing on the same pile.
func on_magnet_touched(area: Area2D, who: Survivor = null) -> void:
	var owner := who if who != null else me
	if not (area is Pickup) or owner == null or not owner.alive(): return
	var pickup := area as Pickup
	# First magnet to reach it wins, so two players cannot both claim one drop.
	if pickup.target != null: return
	pickup.attract(owner.player)
	# Rebound to the seat that caught it: the drop was connected before anyone
	# had touched it, and the materials and XP belong to whoever did.
	if pickup.collected.is_connected(on_pickup_collected):
		pickup.collected.disconnect(on_pickup_collected)
	pickup.collected.connect(on_pickup_collected.bind(owner))

# Materials are both the shop currency and the level track, as in Brotato:
# one pickup pays into each, and both belong to whoever walked over it.
func on_pickup_collected(value: int, kind: String = Pickup.KIND_MATERIAL, who: Survivor = null) -> void:
	var owner := who if who != null else me
	if owner == null: return
	if kind == Pickup.KIND_HEALTH:
		if is_instance_valid(owner.player):
			owner.player.heal(float(value))
			fx.heal(owner.player.position)
		audio.play("heal")
		return
	pay(owner, value)
	# Anybody lying down still gets a cut, so one bad wave does not decide the
	# next. Fractions are carried rather than lost: most drops are worth 1.
	for partner in survivors:
		if partner == owner or not partner.downed: continue
		partner.share_owed += float(value) * Balance.DOWNED_SHARE
		var whole := int(partner.share_owed)
		partner.share_owed -= float(whole)
		if whole > 0: pay(partner, whole)
	# Each one in a run of pickups is a semitone up on the last.
	pickup_streak = mini(pickup_streak + 1, 14)
	pickup_clock = 0.7
	audio.play("pickup", 0.0, 0.0, pow(2.0, float(pickup_streak - 1) / 12.0))
	if is_instance_valid(owner.player): fx.pickup(owner.player.position + Vector2(0, -10), Paint.YELLOW)

# Coins and the XP that comes with them, into one survivor's pocket.
func pay(owner: Survivor, value: int) -> void:
	owner.materials += value
	owner.xp += value
	owner.pocket_flash = 1.0
	if owner.xp >= owner.xp_to_next:
		owner.xp -= owner.xp_to_next
		owner.level += 1
		owner.xp_to_next = Balance.next_level_xp(owner.xp_to_next)
		audio.play("level_up")
		if owner.alive(): fx.level_up(owner.player.position)
		owner.upgrades = UpgradeCatalog.roll_choices(rng, round_number, owner.stats.get_stat("luck"))
		level_up_requested.emit()

func choose_upgrade(index: int, at_seat: int = 0) -> void:
	var who := seat(at_seat)
	if index < 0 or index >= who.upgrades.size(): return
	for key in who.upgrades[index].stats:
		who.upgrade_totals[key] = float(who.upgrade_totals.get(key, 0.0)) + float(who.upgrades[index].stats[key])
	# Cleared so the overlay knows this seat is done; it stays up while anybody
	# still has a choice in front of them.
	var empty: Array[Dictionary] = []
	who.upgrades = empty
	rebuild_stats(true, who)

# Anybody still owed a level-up choice. The overlay is up while this is true.
func anyone_choosing() -> bool:
	for who in survivors:
		if who.choosing(): return true
	return false

func dash(at_seat: int = 0) -> void:
	var who := seat(at_seat)
	if who.alive() and who.player.dash(): audio.play("dash")

# The stomp: straight up, straight down, and everything around goes flying. The
# player is over everybody's head on the way, so it is an escape as much as an
# attack. It hurts when it lands, not when the button goes down.
func rift_nova(at_seat: int = 0) -> void:
	var who := seat(at_seat)
	if who.nova_cooldown > 0.0 or not who.alive(): return
	who.nova_cooldown = Balance.NOVA_COOLDOWN * who.stats.cooldown_multiplier()
	who.player.stomp()
	fx.dust(who.player.position + Vector2(0, 20), 24.0)
	audio.play("dash", 0.0, 0.0, 0.7)

func stomp_lands(who: Survivor) -> void:
	if not who.alive(): return
	var player: Player = who.player
	var punch := Balance.NOVA_DAMAGE * who.stats.damage_multiplier()
	var reach := Balance.NOVA_RADIUS
	var blast: NovaBlast = NOVA_SCENE.instantiate()
	blast.position = player.position
	blast.radius = reach
	blast.z_index = -6
	add_child(blast)
	fx.stomp(player.position + Vector2(0, 16), reach)
	# It clears the air as well as the ground.
	for node in shots.get_children():
		var shot := node as Projectile
		if shot.hostile and shot.position.distance_to(player.position) < reach:
			fx.impact(shot.position, 0.0, shot.color, false)
			shot.queue_free()
	for node in actors.get_children():
		var enemy := node as Enemy
		if enemy == null: continue
		var offset: Vector2 = enemy.position - player.position
		if offset.length() > reach + enemy.radius: continue
		# Closer enemies take the full hit and are thrown hardest.
		var falloff: float = 1.0 - clampf(offset.length() / reach, 0.0, 1.0) * 0.55
		enemy.push(offset, Balance.NOVA_KNOCKBACK * falloff)
		enemy.wound = offset.angle()
		enemy.take_damage(punch * falloff)
	add_shake(Balance.SHAKE_NOVA)
	hit_stop(Balance.HITSTOP_NOVA)
	audio.play("nova")
