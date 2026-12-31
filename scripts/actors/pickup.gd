class_name Pickup
extends Area2D

signal collected(value: int, kind: String)

const KIND_MATERIAL := "material"
const KIND_HEALTH := "health"

const SCATTER_MIN := 90.0
const SCATTER_MAX := 230.0
const SCATTER_DRAG := 460.0
const PULL_ACCEL := 3600.0
const PULL_SPEED := 1150.0
const REACHED := 24.0
const HOP_TIME := 0.42

var value := 1
var kind := KIND_MATERIAL
var target: Node2D = null
var velocity := Vector2.ZERO
var age := 0.0
var spin := 0.0
var gem := Sprite2D.new()

func setup(at: Vector2, amount: int, pickup_kind: String = KIND_MATERIAL) -> void:
	# Set before the node enters the tree, so use the local transform.
	position = at
	value = amount
	kind = pickup_kind
	spin = randf() * TAU
	# A short outward scatter, so several kills in one spot do not pile every
	# drop onto a single pixel.
	velocity = Vector2.RIGHT.rotated(randf() * TAU) * randf_range(SCATTER_MIN, SCATTER_MAX)
	gem.texture = Icons.texture(Icons.HUD_PATH % ("heart" if kind == KIND_HEALTH else "coin"))
	queue_redraw()

func _ready() -> void:
	gem.texture = Icons.texture(Icons.HUD_PATH % ("heart" if kind == KIND_HEALTH else "coin"))
	add_child(gem)

func size() -> float:
	return 0.22 if kind == KIND_HEALTH else 0.115 + minf(0.12, sqrt(float(value)) * 0.020)

func attract(to: Node2D) -> void:
	target = to
	z_index = 9

func _physics_process(delta: float) -> void:
	age += delta
	if target != null and is_instance_valid(target):
		var to_target := target.global_position - global_position
		if to_target.length() < REACHED:
			collected.emit(value, kind)
			queue_free()
			return
		# Accelerating rather than moving at a fixed speed is what makes a
		# pickup visibly snap to the player once it enters the magnet.
		velocity = velocity.move_toward(to_target.normalized() * PULL_SPEED, PULL_ACCEL * delta)
	else:
		velocity = velocity.move_toward(Vector2.ZERO, SCATTER_DRAG * delta)
	position += velocity * delta

func _process(_delta: float) -> void:
	# Tossed out of the slime, two bounces, then turning on the spot.
	var hop := 0.0
	if age < HOP_TIME: hop = sin(age / HOP_TIME * PI) * 40.0
	elif age < HOP_TIME * 1.6: hop = sin((age - HOP_TIME) / (HOP_TIME * 0.6) * PI) * 12.0
	var s := size()
	gem.position = Vector2(0, -reach() - hop)
	if kind == KIND_HEALTH: gem.scale = Vector2.ONE * s * (1.0 + 0.08 * absf(sin(age * 4.5)))
	else: gem.scale = Vector2(s * (0.35 + 0.65 * absf(cos(age * 3.0 + spin))), s)
	if target != null:
		var fast := clampf(velocity.length() / PULL_SPEED, 0.0, 1.0)
		gem.position = Vector2(0, -8)
		gem.rotation = velocity.angle() + PI * 0.5
		gem.scale = Vector2(s * (1.0 - fast * 0.25), s * (1.0 + fast * 0.5))

func reach() -> float:
	return 96.0 * size() * 0.8

func _draw() -> void:
	draw_set_transform(Vector2(1, 2), 0.0, Vector2(1.0, 0.36))
	draw_circle(Vector2.ZERO, reach() * 1.05, ActorRig.shade)
	draw_set_transform(Vector2.ZERO)
