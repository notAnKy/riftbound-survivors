class_name ParticleField
extends MultiMeshInstance2D

# A flat pool of particles drawn as one MultiMesh, so a thousand sparks is a
# single draw call. Plain arrays instead of nodes: a death throws thirty
# particles and thirty nodes per kill is what made the crowd stutter.
#
# When the pool is full a new particle is dropped rather than an old one
# recycled: the caller asked for decoration, and nobody misses it at that point.

# Cells of assets/sprites/particles.png, in order.
enum { SPOT, DISC, GOO, STREAK, PUFF, CHIP, RING, STAR, LEAF, FLAKE, BURST, PLUS, BUBBLE, CASING, HEART, FLAME }

const STRIDE := 16

var cap := 0
var count := 0
var pos := PackedVector2Array()
var vel := PackedVector2Array()
var left := PackedFloat32Array()
var span := PackedFloat32Array()
var size_from := PackedFloat32Array()
var size_to := PackedFloat32Array()
var rot := PackedFloat32Array()
var spin := PackedFloat32Array()
var drag := PackedFloat32Array()
var fall := PackedFloat32Array()
var cell := PackedFloat32Array()
var tint := PackedColorArray()
var buffer := PackedFloat32Array()
# Fraction of the life spent fading out. Decals hold, sparks go straight away.
var fade := 0.7

func setup(limit: int, sheet: Texture2D, shader: Shader, cells: Vector2 = Vector2(4, 4)) -> void:
	cap = limit
	for list in [pos, vel, left, span, size_from, size_to, rot, spin, drag, fall, cell, tint]: list.resize(cap)
	buffer.resize(cap * STRIDE)
	texture = sheet
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mat.set_shader_parameter("cells", cells)
	material = mat
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_2D
	multimesh.use_colors = true
	multimesh.use_custom_data = true
	multimesh.mesh = quad
	multimesh.instance_count = cap
	multimesh.visible_instance_count = 0
	# The engine cannot know the particles moved, and would cull the lot.
	RenderingServer.canvas_item_set_custom_rect(get_canvas_item(), true, Rect2(-4000, -4000, 12000, 12000))

func clear() -> void:
	count = 0
	if multimesh != null: multimesh.visible_instance_count = 0

func emit(which: int, at: Vector2, velocity: Vector2, life: float, from: float, to: float, colour: Color,
		damping: float = 0.0, gravity: float = 0.0, angle: float = 0.0, turn: float = 0.0) -> void:
	if count >= cap: return
	var i := count
	count += 1
	pos[i] = at
	vel[i] = velocity
	left[i] = life
	span[i] = life
	size_from[i] = from
	size_to[i] = to
	rot[i] = angle
	spin[i] = turn
	drag[i] = damping
	fall[i] = gravity
	cell[i] = float(which)
	tint[i] = colour

func _process(delta: float) -> void:
	if count == 0:
		if multimesh != null and multimesh.visible_instance_count != 0: multimesh.visible_instance_count = 0
		return
	var i := 0
	var o := 0
	while i < count:
		var l := left[i] - delta
		if l <= 0.0:
			count -= 1
			if i < count: move(count, i)
			continue
		left[i] = l
		var v := vel[i]
		if drag[i] > 0.0: v *= maxf(0.0, 1.0 - drag[i] * delta)
		v.y += fall[i] * delta
		vel[i] = v
		var p := pos[i] + v * delta
		pos[i] = p
		var t := l / span[i]
		var s := lerpf(size_to[i], size_from[i], t)
		var a := rot[i] + spin[i] * delta
		var sx := s
		var sy := s
		if cell[i] == 3.0:
			# Streaks point where they are going and stretch with speed.
			var speed := v.length()
			a = v.angle()
			sx = s * (1.0 + speed * 0.0045)
			sy = s * 0.55
		elif cell[i] == 2.0:
			# A drop of goo flies fat end first.
			a = v.angle()
		rot[i] = a
		var c := cos(a)
		var n := sin(a)
		buffer[o] = c * sx
		buffer[o + 1] = n * sy
		buffer[o + 3] = p.x
		buffer[o + 4] = n * sx
		buffer[o + 5] = -c * sy
		buffer[o + 7] = p.y
		var col := tint[i]
		buffer[o + 8] = col.r
		buffer[o + 9] = col.g
		buffer[o + 10] = col.b
		buffer[o + 11] = col.a * minf(1.0, t / fade)
		buffer[o + 12] = cell[i]
		i += 1
		o += STRIDE
	multimesh.visible_instance_count = count
	if count > 0: multimesh.buffer = buffer

func move(from: int, to: int) -> void:
	pos[to] = pos[from]
	vel[to] = vel[from]
	left[to] = left[from]
	span[to] = span[from]
	size_from[to] = size_from[from]
	size_to[to] = size_to[from]
	rot[to] = rot[from]
	spin[to] = spin[from]
	drag[to] = drag[from]
	fall[to] = fall[from]
	cell[to] = cell[from]
	tint[to] = tint[from]
