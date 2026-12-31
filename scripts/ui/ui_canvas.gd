class_name UiCanvas
extends Node2D

# The drawing kit. Everything on screen is made of what is in here: ink, a few
# rounded slabs, two typefaces and one idea of what "selected" looks like. No
# game knowledge, so a screen can only ever look like the other screens.

const SCREEN := Vector2(1920, 1080)

const INK := Color("0f0a1e")
const PANEL := Color("1d1533")
const RAISED := Color("2d2149")
const EDGE := Color("47366f")
const WHITE := Color("f6f2ff")
const SOFT := Color("c4b9e2")
const MUTED := Color("9385b8")
const DIM := Color("5d5180")
const TEAL := Color("5eead4")
const GOLD := Color("ffd166")
const PINK := Color("ff5d8f")
const BLUE := Color("7ab8ff")
const VIOLET := Color("b98cff")
const GOOD := Color("8df0a0")
const BAD := Color("ff7a86")

const RARITY := {"COMMON": Color("a9b8d8"), "RARE": Color("6fb1ff"), "LEGENDARY": Color("ffc861")}
const TIERS := [Color("a9b8d8"), Color("6fb1ff"), Color("c98bff"), Color("ff7a5c")]

var font: Font
var display: Font
# How lit each action is, 0..1, eased. Focus is a boolean everywhere else; this
# is what makes it move instead of flick.
var heat: Dictionary = {}
# Seconds since the current screen opened, which every entrance keys off.
var age := 0.0

static var _boxes: Dictionary = {}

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

# --- text --------------------------------------------------------------------

func text_width(text: String, size: int) -> float:
	return font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x

# Orbitron slashes its zeroes, and at any size a slashed zero in a heavy face is
# an eight. Its capital O is the same shape without the slash.
static func lettering(text: String) -> String:
	return text.replace("0", "O")

func display_width(text: String, size: int) -> float:
	return display.get_string_size(lettering(text), HORIZONTAL_ALIGNMENT_LEFT, -1, size).x

func text_at(at: Vector2, text: String, size: int, color: Color) -> void:
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)

func text_centered(centre_x: float, y: float, text: String, size: int, color: Color) -> void:
	text_at(Vector2(centre_x - text_width(text, size) * 0.5, y), text, size, color)

func text_right(right_x: float, y: float, text: String, size: int, color: Color) -> void:
	text_at(Vector2(right_x - text_width(text, size), y), text, size, color)

# Body text over the live game, where there is no panel behind it.
func inked(at: Vector2, text: String, size: int, color: Color, width: int = 8) -> void:
	draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, width, INK)
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)

func title_at(at: Vector2, text: String, size: int, color: Color, ink: int = 0) -> void:
	text = lettering(text)
	if ink > 0:
		draw_string_outline(display, at + Vector2(0, float(ink) * 0.35), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, ink, INK)
	draw_string(display, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)

func heading(centre_x: float, y: float, text: String, size: int, color: Color, ink: int = 14) -> void:
	title_at(Vector2(centre_x - display_width(text, size) * 0.5, y), text, size, color, ink)

func heading_right(right_x: float, y: float, text: String, size: int, color: Color, ink: int = 14) -> void:
	title_at(Vector2(right_x - display_width(text, size), y), text, size, color, ink)

# The largest size up to `size` at which `text` fits, for names in fixed boxes.
func fit_title(text: String, size: int, width: float) -> int:
	var wide := display_width(text, size)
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
			y += size + 5
			line = words[i]
		else: line = candidate
	return y

# --- slabs -------------------------------------------------------------------

# Cached by look. A screen draws a hundred of these and there are perhaps thirty
# distinct ones, plus whatever is mid-fade, so the cache is emptied when it
# gets silly rather than tracked.
func box(rect: Rect2, fill: Color, edge: Color, width: float = 3.0, radius: float = 14.0) -> void:
	var key := [fill.to_rgba32(), edge.to_rgba32(), int(width * 2.0), int(radius)]
	if not _boxes.has(key):
		if _boxes.size() > 600: _boxes.clear()
		var made := StyleBoxFlat.new()
		made.bg_color = fill
		made.border_color = edge
		made.set_border_width_all(int(round(width)))
		made.set_corner_radius_all(int(radius))
		made.corner_detail = 6
		_boxes[key] = made
	draw_style_box(_boxes[key], rect)

# A plain container: ink rim, fill, and a hairline of light along the inside.
func draw_panel(rect: Rect2, fill: Color = PANEL, edge: Color = EDGE, width: float = 3.0, radius: float = 18.0) -> void:
	box(rect.grow(4.0), INK, INK, 0.0, radius + 4.0)
	box(rect, fill, edge, width, radius)

# Something with weight: it stands on a darker lip of itself.
func slab(rect: Rect2, fill: Color, edge: Color, lip: Color, depth: float = 7.0, radius: float = 14.0, width: float = 3.0) -> void:
	box(Rect2(rect.position - Vector2(4, 4), rect.size + Vector2(8, 8 + depth)), INK, INK, 0.0, radius + 4.0)
	box(Rect2(rect.position + Vector2(0, depth), rect.size), lip, lip, 0.0, radius)
	box(rect, fill, edge, width, radius)

# What "this one is selected" looks like everywhere. Outside the shape and
# bright, so it reads from across a room and not only from the colour.
func draw_focus_ring(rect: Rect2, strength: float = 1.0, radius: float = 20.0) -> void:
	if strength <= 0.02: return
	var out := 7.0 + pulse(6.0) * 3.0
	box(rect.grow(out), Color(1, 1, 1, 0.0), Color(1.0, 0.95, 0.75, strength), 4.0, radius + out * 0.5)

func fill_screen(color: Color) -> void:
	draw_rect(Rect2(Vector2.ZERO, SCREEN), color)

# `ghost` is where the value recently was: the bite just taken out of the bar.
func meter(rect: Rect2, ratio: float, color: Color, ghost: float = 0.0, radius: float = 9.0) -> void:
	box(rect.grow(5.0), INK, INK, 0.0, radius + 5.0)
	box(rect, Color("271b3f"), Color("271b3f"), 0.0, radius)
	if ghost > ratio: fill_bar(rect, ghost, Color("fff0d8"), radius)
	if ratio > 0.0:
		fill_bar(rect, ratio, color, radius)
		# A strip of light along the top third, which is all that separates a
		# bar of something from a rectangle.
		var wide := rect.size.x * clampf(ratio, 0.0, 1.0) - radius
		if wide > 4.0:
			draw_rect(Rect2(rect.position + Vector2(radius * 0.5, rect.size.y * 0.18), Vector2(wide, rect.size.y * 0.20)), Color(1, 1, 1, 0.28))

func fill_bar(rect: Rect2, ratio: float, color: Color, radius: float) -> void:
	var wide := maxf(rect.size.x * clampf(ratio, 0.0, 1.0), minf(radius * 2.0, rect.size.x))
	box(Rect2(rect.position, Vector2(wide, rect.size.y)), color, color, 0.0, radius)

func chip(at: Vector2, label: String, color: Color, size: int = 14, lit: bool = true) -> float:
	var wide := text_width(label, size) + 18.0
	box(Rect2(at, Vector2(wide, size + 10.0)), Color(color, 0.24 if lit else 0.08), Color(color, 1.0 if lit else 0.35), 2.0, 8.0)
	text_at(at + Vector2(9.0, size + 3.0), label, size, color if lit else MUTED)
	return wide

# A soft disc of colour, for putting an icon on.
func glow(centre: Vector2, radius: float, color: Color) -> void:
	for i in range(4):
		draw_circle(centre, radius * (1.0 - float(i) * 0.2), Color(color, color.a * 0.28), true, -1.0, true)

# Turning wedges of light behind anything worth celebrating.
func rays(centre: Vector2, radius: float, color: Color, count: int = 14, speed: float = 0.12) -> void:
	var turn := Time.get_ticks_msec() * 0.001 * speed
	for i in range(count):
		var a := turn + TAU * float(i) / float(count)
		var half := TAU / float(count) * 0.22
		draw_polygon(PackedVector2Array([centre, centre + Vector2.from_angle(a - half) * radius, centre + Vector2.from_angle(a + half) * radius]),
			PackedColorArray([color, Color(color, 0.0), Color(color, 0.0)]))

# A cooldown dial: dark until ready, filling clockwise.
func dial(centre: Vector2, radius: float, ready: float, icon: String, color: Color, flare: float) -> void:
	draw_circle(centre, radius + 5.0, INK, true, -1.0, true)
	draw_circle(centre, radius, Color("271b3f"), true, -1.0, true)
	if ready >= 1.0:
		draw_circle(centre, radius, color.darkened(0.45), true, -1.0, true)
		draw_arc(centre, radius - 2.5, 0.0, TAU, 48, color, 5.0, true)
	else:
		draw_arc(centre, radius - 2.5, -PI * 0.5, -PI * 0.5 + TAU * ready, 48, color.darkened(0.25), 5.0, true)
	if flare > 0.0:
		draw_arc(centre, radius + (1.0 - flare) * 26.0, 0.0, TAU, 48, Color(color, flare), 6.0 * flare, true)
	var tint := Color.WHITE if ready >= 1.0 else Color(0.55, 0.5, 0.7, 0.75)
	var tex := Icons.texture(Icons.HUD_PATH % icon)
	var half := radius * 0.72
	if tex != null: draw_texture_rect(tex, Rect2(centre - Vector2(half, half), Vector2(half, half) * 2.0), false, tint)
