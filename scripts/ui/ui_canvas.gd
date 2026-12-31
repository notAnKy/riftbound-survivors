class_name UiCanvas
extends Node2D

# The drawing kit. Everything on screen is made of what is in here: old leather,
# burnt planks, ink, one handwriting and one idea of what "selected" looks like. No
# game knowledge, so a screen can only ever look like the other screens.

const SCREEN := Vector2(1920, 1080)

const INK := Paint.INK
const PANEL := Paint.PAPER
const RAISED := Color("4b3c41")
const EDGE := Paint.PAPER_SHADE
# Bone, and then the same bone further from the fire. INK is only ever a line,
# or lettering on something bright.
const WHITE := Paint.WHITE
const TEXT := Color("efe2c8")
const SOFT := Color("cdbba4")
const MUTED := Color("a39083")
const DIM := Color("7a6864")
# What a scrap is tinted when it is good news, bad news, or the one you picked.
const GOOD_PATCH := Color("44532a")
const BAD_PATCH := Color("642a28")
const PICKED := Color("5f4a26")
const TEAL := Paint.TEAL
const GOLD := Paint.YELLOW
const PINK := Paint.RED
const BLUE := Paint.BLUE
const VIOLET := Paint.PURPLE
const GOOD := Color("a6d15c")
const BAD := Color("ff6f57")

const RARITY := {"COMMON": Color("8f95a3"), "RARE": Color("4f97d6"), "LEGENDARY": Color("f0a42c")}
const TIERS := [Color("98939f"), Color("5a9fdc"), Color("a272d8"), Color("ee8330")]

var font: Font
var display: Font
# How lit each action is, 0..1, eased. Focus is a boolean everywhere else; this
# is what makes it move instead of flick.
var heat: Dictionary = {}
# Seconds since the current screen opened, which every entrance keys off.
var age := 0.0

# --- easing ------------------------------------------------------------------

static func out_cubic(t: float) -> float:
	return 1.0 - pow(1.0 - clampf(t, 0.0, 1.0), 3.0)

static func out_back(t: float) -> float:
	var x := clampf(t, 0.0, 1.0) - 1.0
	return 1.0 + 2.4 * x * x * x + 1.4 * x * x

# How far into its entrance the `index`th thing on this screen is.
func arrived(index: int, step: float = 0.045, length: float = 0.30) -> float:
	return clampf((age - float(index) * step) / length, 0.0, 1.0)

# Scales whatever is drawn next about the middle of `rect`. Pair with flat().
func pop(rect: Rect2, scale_by: float) -> void:
	draw_set_transform(rect.get_center() * (1.0 - scale_by), 0.0, Vector2(scale_by, scale_by))

func slide(by: Vector2) -> void:
	draw_set_transform(by)

func flat() -> void:
	draw_set_transform(Vector2.ZERO)

func pulse(rate: float = 5.0) -> float:
	return (sin(Time.get_ticks_msec() * 0.001 * rate) + 1.0) * 0.5

# Which drawing of itself a boiling line is on.
func boil() -> int:
	return int(Time.get_ticks_msec() / 130) % 4

# --- text --------------------------------------------------------------------

func text_width(text: String, size: int) -> float:
	return font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x

func display_width(text: String, size: int) -> float:
	return display.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x

func text_at(at: Vector2, text: String, size: int, color: Color) -> void:
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)

func text_centered(centre_x: float, y: float, text: String, size: int, color: Color) -> void:
	text_at(Vector2(centre_x - text_width(text, size) * 0.5, y), text, size, color)

func text_right(right_x: float, y: float, text: String, size: int, color: Color) -> void:
	text_at(Vector2(right_x - text_width(text, size), y), text, size, color)

# Text over the live game or the scenery, where there is no paper behind it.
func inked(at: Vector2, text: String, size: int, color: Color, width: int = 9) -> void:
	draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, width, INK)
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)

func title_at(at: Vector2, text: String, size: int, color: Color, ink: int = 0) -> void:
	if ink > 0:
		draw_string_outline(display, at + Vector2(0, float(ink) * 0.30), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, ink, INK)
		draw_string_outline(display, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, ink, INK)
	draw_string(display, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)

func heading(centre_x: float, y: float, text: String, size: int, color: Color, ink: int = 14) -> void:
	title_at(Vector2(centre_x - display_width(text, size) * 0.5, y), text, size, color, ink)

func heading_right(right_x: float, y: float, text: String, size: int, color: Color, ink: int = 14) -> void:
	title_at(Vector2(right_x - display_width(text, size), y), text, size, color, ink)

# The largest size up to `size` at which `text` fits, for names in fixed boxes.
func fit_title(text: String, size: int, width: float) -> int:
	var wide := display_width(text, size)
	return size if wide <= width else maxi(9, int(floor(float(size) * width / wide)))

func fit_text(text: String, size: int, width: float) -> int:
	var wide := text_width(text, size)
	return size if wide <= width else maxi(9, int(floor(float(size) * width / wide)))

# Wraps on spaces against a pixel width. Returns the y under the last line.
func draw_wrapped(at: Vector2, text: String, size: int, color: Color, width: float, centred: bool = false) -> float:
	var line := ""
	var y := at.y
	var words := text.split(" ")
	words.append("")
	for i in range(words.size()):
		var last := i == words.size() - 1
		var candidate: String = words[i] if line == "" else line + " " + words[i]
		if last or (text_width(candidate, size) > width and line != ""):
			if centred: text_centered(at.x + width * 0.5, y, line, size, color)
			else: text_at(Vector2(at.x, y), line, size, color)
			y += size + 6
			line = words[i]
		else: line = candidate
	return y

# Ink on anything bright, bone on anything dark.
static func lettering(on: Color) -> Color:
	return INK if on.get_luminance() > 0.40 else TEXT

# --- paper and wood ----------------------------------------------------------

func draw_paper(rect: Rect2, fill: Color = PANEL, depth: float = 8.0, tilt: float = 0.0) -> void:
	Cut.paper(self, rect, fill, -1, depth, tilt)

# A scrap laid flat on the sheet it is part of: thin line, no shadow.
func scrap(rect: Rect2, fill: Color, edge: Color = INK, width: float = 3.0) -> void:
	var points := Cut.shape(rect, Cut.seed_of(rect), 2.0)
	draw_colored_polygon(points, fill)
	if width > 0.0: Cut.outline(self, points, width, edge)

# What "this one is selected" looks like everywhere: somebody going round it
# with a yellow marker, again and again.
func draw_focus_ring(rect: Rect2, strength: float = 1.0) -> void:
	if strength <= 0.05: return
	var points := Cut.shape(rect.grow(9.0), 11 + boil(), 5.0)
	Cut.outline(self, points, 15.0 * strength)
	Cut.outline(self, points, 7.0 * strength, Paint.YELLOW)

func fill_screen(color: Color) -> void:
	draw_rect(Rect2(Vector2.ZERO, SCREEN), color)

# `ghost` is where the value recently was: the bite just taken out of the bar.
func meter(rect: Rect2, ratio: float, color: Color, ghost: float = 0.0) -> void:
	var seed := Cut.seed_of(rect)
	Cut.lay(self, Cut.shape(rect.grow(3.0), seed, 2.0), Color("2a1f23"), 3.0, 6.0)
	if ghost > ratio: draw_rect(Rect2(rect.position, Vector2(rect.size.x * clampf(ghost, 0.0, 1.0), rect.size.y)), WHITE)
	if ratio > 0.0:
		var wide := rect.size.x * clampf(ratio, 0.0, 1.0)
		draw_rect(Rect2(rect.position, Vector2(wide, rect.size.y)), color)
		draw_rect(Rect2(rect.position + Vector2(0, rect.size.y * 0.68), Vector2(wide, rect.size.y * 0.32)), color.darkened(0.16))
	Cut.outline(self, Cut.shape(rect.grow(3.0), seed, 2.0), 6.0)

# A tag tied to something. Pale when it is not paying out.
func chip(at: Vector2, label: String, color: Color, size: int = 14, lit: bool = true) -> float:
	var wide := text_width(label, size) + 20.0
	scrap(Rect2(at, Vector2(wide, size + 11.0)), color if lit else RAISED, INK if lit else DIM, 3.0 if lit else 2.0)
	text_at(at + Vector2(10.0, size + 3.0), label, size, lettering(color) if lit else MUTED)
	return wide

# A dab of flat colour to stand an icon on.
func blot(centre: Vector2, radius: float, color: Color) -> void:
	var points := PackedVector2Array()
	for i in range(26):
		var a := TAU * float(i) / 26.0
		points.append(centre + Vector2.from_angle(a) * radius * (1.0 + 0.055 * sin(a * 5.0 + radius) + 0.035 * sin(a * 9.0)))
	draw_colored_polygon(points, color)

# Turning wedges behind anything worth celebrating. Flat, like a circus poster.
func rays(centre: Vector2, radius: float, color: Color, count: int = 14, speed: float = 0.12) -> void:
	var turn := Time.get_ticks_msec() * 0.001 * speed
	for i in range(count):
		var a := turn + TAU * float(i) / float(count)
		var half := TAU / float(count) * 0.25
		draw_colored_polygon(PackedVector2Array([centre, centre + Vector2.from_angle(a - half) * radius, centre + Vector2.from_angle(a + half) * radius]), color)

# A cooldown: a round of paper with the wait shaded out of it.
func dial(centre: Vector2, radius: float, ready: float, icon: String, color: Color, flare: float) -> void:
	var grow := 1.0 + flare * 0.22
	var r := radius * grow
	draw_circle(centre + Vector2(0, 5), r + 5.0, INK, true, -1.0, true)
	draw_circle(centre, r + 5.0, INK, true, -1.0, true)
	draw_circle(centre, r, color if ready >= 1.0 else Color("574a49"), true, -1.0, true)
	var half := r * 0.72
	var tex := Icons.texture(Icons.HUD_PATH % icon)
	if tex != null: draw_texture_rect(tex, Rect2(centre - Vector2(half, half), Vector2(half, half) * 2.0), false, Color.WHITE if ready >= 1.0 else Color(0.62, 0.56, 0.58))
	if ready >= 1.0: return
	var wedge := PackedVector2Array([centre])
	var span := TAU * (1.0 - clampf(ready, 0.0, 0.999))
	for i in range(25): wedge.append(centre + Vector2.from_angle(-PI * 0.5 - span * float(i) / 24.0) * r)
	if span > 0.05: draw_colored_polygon(wedge, Color(INK, 0.55))
