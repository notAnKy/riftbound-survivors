extends RefCounted

# The pen every texture in the game is drawn with: flat colour, one hard shadow,
# one thick warm outline that is a touch heavier underneath. No gradients and no
# transparency tricks anywhere, so nothing can look lit from a different world.
#
# SVG attributes are single-quoted, which is valid and keeps strings readable.

const INK := "#2b1b22"
const HEAD := "<svg xmlns='http://www.w3.org/2000/svg' viewBox='-128 -128 256 256' width='256' height='256'>"

static func doc(content: String) -> String:
	return HEAD + content + "</svg>"

# Any other canvas: x, y, width, height.
static func framed(content: String, x: float, y: float, w: float, h: float) -> String:
	return "<svg xmlns='http://www.w3.org/2000/svg' viewBox='%.1f %.1f %.1f %.1f' width='%.1f' height='%.1f'>%s</svg>" % [x, y, w, h, w, h, content]

# A closed shape with the outline. `w` is the outline.
static func p(d: String, fill: String, w: float = 12.0) -> String:
	return "<path d='%s' fill='%s' stroke='%s' stroke-width='%.1f' stroke-linejoin='round' stroke-linecap='round'/>" % [d, fill, INK, w]

static func flat(d: String, fill: String, opacity: float = 1.0) -> String:
	return "<path d='%s' fill='%s' opacity='%.2f'/>" % [d, fill, opacity]

static func line(d: String, w: float = 8.0, colour: String = INK) -> String:
	return "<path d='%s' fill='none' stroke='%s' stroke-width='%.1f' stroke-linecap='round' stroke-linejoin='round'/>" % [d, colour, w]

# Ink, then colour on top: rope, cable, vine, anything that is itself a line.
static func tube(d: String, colour: String, w: float, ink: float = 12.0) -> String:
	return line(d, w + ink * 2.0) + line(d, w, colour)

static func dot(x: float, y: float, rx: float, ry: float, fill: String, w: float = 0.0, turn: float = 0.0) -> String:
	var s := "<ellipse cx='%.1f' cy='%.1f' rx='%.1f' ry='%.1f' fill='%s' transform='rotate(%.1f %.1f %.1f)'" % [x, y, rx, ry, fill, turn, x, y]
	if w > 0.0: s += " stroke='%s' stroke-width='%.1f'" % [INK, w]
	return s + "/>"

static func group(content: String, move: Vector2 = Vector2.ZERO, turn: float = 0.0, scale: float = 1.0) -> String:
	return "<g transform='translate(%.1f %.1f) rotate(%.1f) scale(%.3f)'>%s</g>" % [move.x, move.y, turn, scale, content]

static func mirror(s: String) -> String:
	return s + "<g transform='scale(-1,1)'>" + s + "</g>"

static func star(cx: float, cy: float, outer: float, inner: float, points: int, turn: float = 0.0) -> String:
	var d := ""
	for i in range(points * 2):
		var a := turn - PI * 0.5 + PI * float(i) / float(points)
		var r := outer if i % 2 == 0 else inner
		d += "%s%.1f,%.1f " % ["M" if i == 0 else "L", cx + cos(a) * r, cy + sin(a) * r]
	return d + "Z"

# A shape cut out of card and shaded: the flat colour, whatever is painted on
# it, one crescent of shadow made from its own outline, then the ink. `under`
# goes behind and `over` in front. The clip id has to be unique in a document.
static var _clips := 0

static func solid(shape: String, fill: String, shade: String, inside: String = "", w: float = 12.0, shift: Vector2 = Vector2(-9, -13), rule: String = "") -> String:
	_clips += 1
	var id := "k%d" % _clips
	var hole := "M-400,-400 H400 V400 H-400 Z " + shape
	return ("<clipPath id='%s'><path d='%s'/></clipPath>" % [id, shape]
		# The heavier underside: the same outline, slipped down a little.
		+ "<path d='%s' fill='%s' stroke='%s' stroke-width='%.1f' stroke-linejoin='round' transform='translate(1.2 2.6)'/>" % [shape, INK, INK, w]
		+ "<path d='%s' fill='%s'/>" % [shape, fill]
		+ "<g clip-path='url(#%s)'>" % id
		+ "<path d='%s' transform='translate(%.1f %.1f)' fill='%s' fill-rule='evenodd'/>" % [hole, shift.x, shift.y, shade]
		+ inside + "</g>"
		+ "<path d='%s' fill='none' stroke='%s' stroke-width='%.1f' stroke-linejoin='round'/>" % [shape, INK, w])

# --- saving ------------------------------------------------------------------

# `across` is how wide the drawing says it is, `pixels` how wide it should be.
static func raster(svg: String, pixels: int, across: float = 256.0) -> Image:
	var img := Image.new()
	if img.load_svg_from_string(svg, float(pixels) / across) != OK:
		push_error("bad svg")
		return Image.create(pixels, pixels, false, Image.FORMAT_RGBA8)
	img.convert(Image.FORMAT_RGBA8)
	# Bleeds colour into the transparent border, or mipmaps darken the edges.
	img.fix_alpha_edges()
	return img

static func save(path: String, svg: String, pixels: int, across: float = 256.0) -> void:
	raster(svg, pixels, across).save_png(ProjectSettings.globalize_path("res://assets/%s.png" % path))
