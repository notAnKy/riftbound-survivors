class_name TitleStage
extends Node2D

# What is behind the menus: the void, the rift, and whoever you are about to
# play standing in front of it while the things you are about to fight fall out.

const PORTAL := Vector2(1370, 470)
const PORTAL_SIZE := 1060.0
const HERO := Vector2(1370, 812)
const FALLERS := ["e_husk", "e_runner", "e_gunner", "e_brute", "e_splitter", "e_marauder", "e_bloater", "e_mender", "e_spitter"]
const FALL_TIME := 7.5

var sky := ColorRect.new()
var portal := ColorRect.new()
var veil := ColorRect.new()
var fallers: Array[ActorRig] = []
var hero := ActorRig.new()
var hero_id := ""
var weapon_id := ""
var weapon := Sprite2D.new()
var clock := 0.0
# 1 on the title itself, 0 on the screens where it is only wallpaper.
var focus := 1.0
var focus_goal := 1.0

func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var noise := Arena.noise_texture()
	sky.size = UiCanvas.SCREEN
	sky.material = shaded("sky", noise)
	portal.size = Vector2(PORTAL_SIZE, PORTAL_SIZE)
	portal.pivot_offset = portal.size * 0.5
	portal.position = PORTAL - portal.size * 0.5
	portal.material = shaded("portal", noise)
	for node in [sky, portal]:
		node.mouse_filter = Control.MOUSE_FILTER_IGNORE
		node.show_behind_parent = true
		add_child(node)
	for i in range(FALLERS.size()):
		var rig := make_rig()
		rig.setup(FALLERS[i], 150.0, Color("2b2140"))
		rig.shadow_node.visible = false
		rig.show_behind_parent = true
		fallers.append(rig)
	hero = make_rig()
	weapon.scale = Vector2(0.62, 0.62)
	add_child(weapon)
	veil.size = UiCanvas.SCREEN
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(veil)

func shaded(id: String, noise: Texture2D) -> ShaderMaterial:
	var made := ShaderMaterial.new()
	made.shader = load("res://shaders/%s.gdshader" % id)
	made.set_shader_parameter("noise_tex", noise)
	return made

func make_rig() -> ActorRig:
	var rig := ActorRig.new()
	add_child(rig)
	# The world stacks shadows on their own layer; here there is only this one.
	rig.shadow_node.z_index = 0
	rig.shadow_node.show_behind_parent = true
	return rig

func dress(character: Dictionary, gun: String) -> void:
	var id := String(character.texture)
	if id != hero_id:
		hero_id = id
		hero.setup(id, 330.0, character.foot, true)
	if gun != weapon_id:
		weapon_id = gun
		weapon.texture = Icons.texture(Icons.WEAPON_PATH % gun)

func _process(delta: float) -> void:
	if not visible: return
	clock += delta
	focus = lerpf(focus, focus_goal, 1.0 - exp(-delta * 9.0))
	veil.color = Color(0.045, 0.028, 0.09, lerpf(0.80, 0.0, focus))
	portal.scale = Vector2.ONE * (1.0 + sin(clock * 0.8) * 0.012)
	# Only the title has room for somebody to stand in it.
	hero.visible = focus > 0.5
	weapon.visible = hero.visible
	for i in range(fallers.size()):
		# Each one spirals out of the middle, growing as it comes, and is gone
		# before it would cross the menu.
		var t := fposmod(clock / FALL_TIME + float(i) / float(fallers.size()), 1.0)
		var a := float(i) * 2.4 + clock * 0.10 + t * 1.6
		var rig := fallers[i]
		rig.position = PORTAL + Vector2(cos(a), sin(a) * 0.86) * (30.0 + pow(t, 1.5) * 470.0)
		rig.rotation = sin(clock * 0.9 + float(i)) * 0.5 + t * 1.8 * (1.0 if i % 2 == 0 else -1.0)
		rig.scale = Vector2.ONE * (0.10 + t * 0.95)
		rig.modulate = Color(1, 1, 1, clampf(minf(t * 6.0, (1.0 - t) * 5.0), 0.0, 1.0))
		rig.look = (HERO - rig.position).normalized()
		rig.tick(delta, Vector2(60, 0), 100.0)
	hero.position = HERO + Vector2(0, sin(clock * 1.1) * 7.0)
	var mouse := get_viewport().get_mouse_position()
	hero.look = ((mouse - hero.position) / 500.0).limit_length(1.0)
	hero.face_toward(mouse.x - hero.position.x if absf(mouse.x - hero.position.x) > 90.0 else 0.0)
	hero.tick(delta, Vector2.ZERO, 100.0)
	var side := hero.turn
	weapon.position = hero.position + Vector2(178.0 * side, 26.0 + sin(clock * 2.2) * 8.0)
	weapon.rotation = sin(clock * 1.7) * 0.07
	weapon.flip_h = side < 0.0
	queue_redraw()

func _draw() -> void:
	if hero.visible: island(HERO + Vector2(0, 104.0 + sin(clock * 1.1) * 7.0))

# A slab of the arena, broken off.
func island(at: Vector2) -> void:
	var under := PackedVector2Array([at + Vector2(-330, 6), at + Vector2(-240, 74), at + Vector2(-190, 66),
		at + Vector2(-120, 148), at + Vector2(-60, 126), at + Vector2(6, 214), at + Vector2(70, 132), at + Vector2(150, 150),
		at + Vector2(214, 72), at + Vector2(268, 78), at + Vector2(330, 6)])
	draw_colored_polygon(under, Color("1a1130"))
	draw_colored_polygon(PackedVector2Array([at + Vector2(-330, 6), at + Vector2(-240, 74), at + Vector2(-190, 66),
		at + Vector2(-120, 148), at + Vector2(-90, 10)]), Color("251945"))
	draw_polyline(under, UiCanvas.INK, 9.0, true)
	draw_set_transform(at, 0.0, Vector2(1.0, 0.22))
	draw_circle(Vector2.ZERO, 340.0, UiCanvas.INK, true, -1.0, true)
	draw_circle(Vector2.ZERO, 330.0, Color("3a2a63"), true, -1.0, true)
	draw_circle(Vector2(-40, -20), 250.0, Color("463375"), true, -1.0, true)
	draw_circle(Vector2(80, 40), 120.0, Color("2f6170"), true, -1.0, true)
	draw_set_transform(Vector2.ZERO)
	for prop in [["shard", Vector2(-236, -62), 150.0], ["grass", Vector2(-150, -2), 84.0], ["shroom", Vector2(238, -44), 120.0],
			["grass", Vector2(176, 12), 76.0], ["rock", Vector2(-286, 2), 78.0]]:
		var size: float = prop[2]
		var tex := load("res://assets/sprites/prop_%s.png" % prop[0]) as Texture2D
		draw_texture_rect(tex, Rect2(at + prop[1] - Vector2(size, size) * 0.5, Vector2(size, size)), false)
