class_name Player
extends CharacterBody2D

signal died
signal was_hit
# For show only. The session turns these into effects.
signal evaded
signal healed(amount: float)
signal dashing(at: Vector2)
signal footstep(at: Vector2)
# The stomp has come down.
signal landed

const DASH_SPEED := 3.1
const DASH_TIME := 0.16
# Up, and down again.
const STOMP_TIME := 0.24
const STOMP_HEIGHT := 78.0
const DASH_COOLDOWN := 4.0
const BODY_RADIUS := 16.0
const BASE_PICKUP_RADIUS := 120.0
const SIZE := 104.0

# Everything derived lives on the sheet. The session hands one in at the start
# of a run and then only ever adds to it, so an item bought in the shop changes
# health, movement, weapons and survivability from a single place.
var stats: Stats = Stats.new()
var base_speed := 290.0
var hp := 100.0
var dash_cooldown := 0.0
var dash_time := 0.0
# Counts down through a stomp. It lands at zero.
var stomp_time := 0.0
var mercy := 0.0
var last_move := Vector2.RIGHT
var hit_flash := 0.0
var alive := true
var heal_flash := 0.0
# Which device steers this body. "any" in solo; in co-op each seat is pinned
# to one device so the two players cannot drag each other around.
var input_source := "any"
# Down, not dead: the body stays in the tree so the survivor's rack and stats
# are untouched, but it stops moving, colliding, magnetising and drawing until
# the next round brings it back.
var downed := false
var tint := Color.WHITE
var rng := RandomNumberGenerator.new()
# Set by the session so the equipped weapons can be drawn round the character,
# each turned toward its own target.
var weapons: Array = []

@onready var rig: ActorRig = $Rig

var max_hp: float:
	get: return maxf(1.0, stats.get_stat("max_hp"))
var speed: float:
	get: return base_speed * stats.speed_multiplier()

func _ready() -> void:
	rng.randomize()
	# A .tscn sub-resource is shared by every instance of that scene, so the
	# radius has to be changed on a copy or it would leak to any other Player.
	var shape: CollisionShape2D = $Magnet/Shape
	shape.shape = shape.shape.duplicate()
	refresh_pickup_radius()
	rig.rate = 3.3
	rig.bounce = 0.11
	rig.stepped.connect(func(_at: Vector2) -> void: footstep.emit(position + Vector2(0, SIZE * ActorRig.GROUND)))
	wear("char_runner")

func wear(id: String) -> void:
	rig.setup(id, SIZE)

func refresh_pickup_radius() -> void:
	($Magnet/Shape as CollisionShape2D).shape.radius = BASE_PICKUP_RADIUS + stats.get_stat("pickup_radius")

func _physics_process(delta: float) -> void:
	if downed: return
	dash_cooldown = maxf(0.0, dash_cooldown - delta)
	hit_flash = maxf(0.0, hit_flash - delta)
	mercy = maxf(0.0, mercy - delta)
	if alive:
		var regen := stats.regen_per_second()
		if regen > 0.0: hp = minf(max_hp, hp + regen * delta)
	heal_flash = maxf(0.0, heal_flash - delta)
	if stomp_time > 0.0:
		stomp_time -= delta
		if stomp_time <= 0.0:
			rig.lift = 0.0
			rig.punch = 1.4
			landed.emit()
	var direction := Controls.vector_for(input_source)
	if direction != Vector2.ZERO: last_move = direction
	if dash_time > 0.0:
		dash_time -= delta
		# A dash that moves through the physics engine slides along a wall
		# instead of teleporting into it.
		velocity = last_move.normalized() * speed * DASH_SPEED * Balance.PACE
		dashing.emit(position)
	else:
		velocity = direction * speed * Balance.PACE
	move_and_slide()
	var yard := Arena.BOUNDS.grow(-BODY_RADIUS)
	if not yard.has_point(position): position = position.clamp(yard.position, yard.end)

func _process(delta: float) -> void:
	if downed: return
	if hit_flash > 0.0: rig.tint = Color(1.0, 0.62, 0.58)
	elif heal_flash > 0.0: rig.tint = Color(0.80, 1.0, 0.72)
	else: rig.tint = tint
	rig.stance = 0.9 if dash_time > 0.0 else 0.0
	if stomp_time > 0.0:
		# Quick up, a moment at the top, and down like a dropped brick.
		var t := 1.0 - stomp_time / STOMP_TIME
		rig.lift = STOMP_HEIGHT * (1.0 - pow(absf(t * 2.0 - 1.0), 2.4))
		rig.stance = 0.7 if t < 0.35 else (0.0 if t < 0.65 else 0.9)
	else: rig.lift = 0.0
	rig.tick(delta, velocity, speed * Balance.PACE)

# The eyes follow whatever is being shot at, even when the legs do not.
func aim_at(target: Vector2) -> void:
	var toward := target - global_position
	rig.look = toward.normalized()
	if absf(toward.x) > 6.0: rig.face_toward(toward.x)

func face_travel() -> void:
	rig.look = velocity.normalized()
	rig.face_toward(last_move.x)

func dash() -> bool:
	if dash_cooldown > 0.0 or not alive: return false
	dash_time = DASH_TIME
	dash_cooldown = DASH_COOLDOWN * stats.cooldown_multiplier()
	return true

func stomp() -> void:
	stomp_time = STOMP_TIME

# Toggling the collision layer is what actually takes a downed player out of
# the fight: enemies mask PLAYER to find a target, so clearing the layer makes
# the body invisible to them without removing it from the tree.
func set_downed(value: bool) -> void:
	downed = value
	visible = not value
	# Deferred: this is reached from hurt(), inside a physics callback, and the
	# server will not take a collision change while it is flushing queries.
	set_deferred("collision_layer", 0 if value else Layers.PLAYER)
	($Magnet as Area2D).set_deferred("monitoring", not value)
	if not value:
		alive = true
		hit_flash = 0.0

func heal(amount: float) -> void:
	if not alive or amount <= 0.0: return
	var before := hp
	hp = minf(max_hp, hp + amount)
	# Only flash on a heal that actually did something, or lifesteal at full
	# health would leave the player permanently green.
	if hp > before + 0.01:
		heal_flash = 0.22
		healed.emit(hp - before)

func hurt(amount: float) -> void:
	if not alive: return
	# A dash passes through trouble, and a stomp is over its head. It is the one move on a cooldown, and it
	# used to be possible to dash into a hit that killed you.
	if mercy > 0.0: return
	if dash_time > 0.0 or stomp_time > 0.0 or stats.dodges(rng):
		evaded.emit()
		return
	mercy = Balance.MERCY
	hp = maxf(0.0, hp - stats.damage_taken(amount))
	hit_flash = 0.12
	rig.hit(1.0)
	was_hit.emit()
	# `alive` is the latch: every damage source funnels through here, so the
	# run can only end once no matter how many enemies land a blow this frame.
	if hp <= 0.0:
		alive = false
		died.emit()
