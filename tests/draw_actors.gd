extends SceneTree

# Every slime in the game.
#
#   godot --headless --path . --script res://tests/draw_actors.gd
#
# An actor is a body and a face. ActorRig slides the face toward whatever the
# slime is looking at, squeezes it to blink, and swaps it for a wince when it is
# hit, so one drawing of each is all the animation needs.
#
# In a crowd of sixty the outline is all the eye gets, so what tells two slimes
# apart is always something that changes the silhouette: a hat, a horn, a
# barrel, a tail. Colour comes second.
#
# Everything faces right. The ground is y = +84, on a canvas big enough for the
# hats: see ActorRig.GROUND, which has to agree with FRAME.

const Pen := preload("res://tests/art/pen.gd")
const INK := Pen.INK
const W := 13.0
# x, y and size of the canvas.
const FRAME := Vector3(-150, -176, 300)

static func doc(content: String) -> String:
	return Pen.framed(content, FRAME.x, FRAME.y, FRAME.z, FRAME.z)

# The body of every slime: a dome sat on the floor, slightly off centre because
# nobody draws a perfect one.
static func dome(w: float = 88.0, top: float = -46.0, lean: float = 3.0, base: float = 84.0) -> String:
	var h := base - top
	return "M%.1f,%.1f C%.1f,%.1f %.1f,%.1f %.1f,%.1f C%.1f,%.1f %.1f,%.1f %.1f,%.1f C%.1f,%.1f %.1f,%.1f %.1f,%.1f C%.1f,%.1f %.1f,%.1f %.1f,%.1f Q%.1f,%.1f %.1f,%.1f Z" % [
		-w * 0.74, base,
		-w * 1.06, base - h * 0.01, -w * 1.10, base - h * 0.27, -w * 0.95, base - h * 0.50,
		-w * 0.78, top + h * 0.20, -w * 0.44 + lean, top, lean, top,
		w * 0.48 + lean, top, w * 0.80, top + h * 0.22, w * 0.96, base - h * 0.47,
		w * 1.10, base - h * 0.24, w * 1.05, base - h * 0.01, w * 0.76, base,
		0.0, base + 5.0, -w * 0.74, base]

static func shine(x: float = -44.0, y: float = -4.0, s: float = 1.0) -> String:
	return Pen.group(Pen.dot(0, 0, 13, 7, "#ffffff") + Pen.dot(-17, 13, 4.5, 4.0, "#ffffff"), Vector2(x, y), -48.0, s)

# colours: [flat, shadow]
static func slime(c: Array, under: String = "", inside: String = "", over: String = "", shape: String = "", gloss: bool = true) -> String:
	if shape == "": shape = dome()
	return doc(under + Pen.solid(shape, c[0], c[1], (shine() if gloss else "") + inside, W, Vector2(-9, -14)) + over)

# --- faces -------------------------------------------------------------------

# Two ovals. `anger` tips a brow over them, which is all an expression takes.
static func eyes(anger: float = 0.0, colour: String = INK, x: float = 12.0, y: float = 32.0, spread: float = 22.0, s: float = 1.0) -> String:
	var out := ""
	for side in [-1.0, 1.0]:
		var ex: float = x + side * spread
		out += Pen.dot(ex, y, 8.2 * s, 13.0 * s, colour)
		if colour == INK: out += Pen.dot(ex + 2.4 * s, y - 5.0 * s, 2.6 * s, 3.4 * s, "#ffffff")
		if anger > 0.0:
			var inner := y - 13.0 * s + 9.0 * anger
			var outer := y - 17.0 * s - 5.0 * anger
			out += Pen.line("M%.1f,%.1f L%.1f,%.1f" % [ex - side * 12.0 * s, inner, ex + side * 14.0 * s, outer], 7.5 * s)
	return out

static func mouth(kind: String, x: float = 12.0, y: float = 58.0) -> String:
	match kind:
		"smile": return Pen.line("M%.1f,%.1f q8,8 16,0" % [x - 8.0, y - 3.0], 5.5)
		"frown": return Pen.line("M%.1f,%.1f q8,-8 16,0" % [x - 8.0, y + 2.0], 5.5)
		"flat": return Pen.line("M%.1f,%.1f h14" % [x - 7.0, y], 5.5)
		"grin": return Pen.p("M%.1f,%.1f h34 q-2,17 -17,17 q-15,0 -17,-17 z" % [x - 17.0, y - 6.0], "#ffffff", 5.5)
		"teeth": return Pen.p("M%.1f,%.1f h40 l-5,15 l-7,-8 l-8,9 l-8,-9 l-7,8 z" % [x - 20.0, y - 6.0], "#ffffff", 5.0)
		"open": return Pen.dot(x, y + 1.0, 8, 9, INK)
	return ""

static func face(content: String) -> String:
	return doc(content)

# --- heroes ------------------------------------------------------------------

static func heroes() -> Dictionary:
	var white := ["#fbf6ea", "#cfd3e6"]
	var out := {}
	# The mascot. A red headband, tied at the back, and nothing else to prove.
	out["char_runner"] = [slime(white,
		Pen.p("M-74,2 C-98,-20 -120,-14 -122,-26 C-104,-40 -84,-26 -68,-12 Z", "#c23a34", 11.0)
			+ Pen.p("M-76,8 C-100,10 -108,34 -124,34 C-120,8 -98,-8 -70,-4 Z", "#e0503f", 11.0),
		Pen.p("M-110,14 C-70,-14 60,-24 110,2 L112,-30 C60,-52 -70,-44 -112,-16 Z", "#e0503f", 9.0)
			+ Pen.flat("M-104,8 C-70,-14 60,-22 104,0 L104,-10 C60,-30 -70,-24 -104,-2 Z", "#b93733")
			+ Pen.line("M-110,14 C-70,-14 60,-24 110,2", 9.0),
		"", "", false).replace("</svg>", shine(-54, 38, 0.85) + "</svg>"),
		face(eyes(0.75, INK, 14, 36) + mouth("smile", 14, 60))]
	# A hat much too big.
	out["char_warden"] = [slime(["#b58be6", "#8a5fc4"], "", "",
		Pen.solid("M-62,-22 C-52,-62 -44,-84 -30,-108 C-22,-122 4,-126 24,-116 C36,-110 46,-100 44,-90 C36,-98 22,-98 16,-90 C28,-70 44,-46 62,-26 Z", "#4d3f8f", "#392c70", Pen.flat(Pen.star(-6, -62, 17, 7.5, 5, 0.2), "#f7c545"), W)
		+ Pen.solid("M-108,-4 C-90,-34 72,-46 108,-18 C116,-6 98,10 74,6 C20,-8 -30,-4 -78,16 C-104,20 -116,8 -108,-4 Z", "#5d4da8", "#433684", "", W, Vector2(-4, -10))
		+ Pen.line("M-66,-24 C-30,-36 26,-38 64,-28", 9.0, "#f7c545"), "", false).replace("</svg>", shine(-60, 42, 0.8) + "</svg>"),
		face(eyes(0.45, INK, 12, 38) + mouth("flat", 12, 62))]
	# Horned helm, big beard, no hurry.
	var horn := Pen.solid("M58,-22 C92,-22 104,-52 92,-88 C120,-66 128,-18 98,4 C84,14 64,12 56,4 Z", "#f6e6c4", "#d8bf90", "", W)
	out["char_revenant"] = [slime(["#f0b98a", "#cf8f63"], Pen.mirror(horn),
		Pen.p("M-110,96 C-108,52 -66,48 -40,60 C-14,46 34,46 58,60 C84,48 108,56 110,96 Z", "#c8612e", 9.0)
			+ Pen.line("M-52,66 q2,12 -2,22 M-18,62 q2,14 -1,26 M22,62 q-1,14 2,26 M58,66 q-2,12 1,20", 5.0, "#99441f"),
		Pen.solid("M-88,18 C-92,-36 -50,-64 3,-64 C58,-64 94,-36 90,16 C50,2 -48,2 -88,18 Z", "#9aa3b8", "#747c95", "", W)
		+ Pen.p("M-94,24 C-50,4 50,4 95,22 L93,0 C50,-16 -50,-16 -92,2 Z", "#d2a04a", 11.0)
		+ Pen.p("M-8,-64 C-12,-40 -12,-20 -10,-8 H14 C16,-24 16,-46 12,-64 Z", "#d2a04a", 10.0)
		+ Pen.dot(-58, 6, 5, 5, INK) + Pen.dot(60, 6, 5, 5, INK), "", false),
		face(eyes(0.5, INK, 10, 40, 24))]
	# All mask.
	out["char_dancer"] = [slime(["#48506b", "#343a52"],
		Pen.p("M-70,-6 C-96,-34 -112,-26 -120,-40 C-104,-54 -82,-40 -62,-22 Z", "#343a52", 11.0) + Pen.p("M-74,0 C-100,-4 -112,14 -126,8 C-118,-14 -92,-22 -66,-12 Z", "#48506b", 11.0),
		Pen.p("M-70,34 C-66,14 -30,10 10,14 C50,10 84,16 86,34 C86,56 50,58 12,54 C-30,58 -68,54 -70,34 Z", "#f3c9a2", 9.0)
			+ Pen.line("M-104,6 C-60,-16 50,-22 104,-4", 13.0, "#e0503f") , "", "", false).replace("</svg>", shine(-34, -26, 0.7) + "</svg>"),
		face(eyes(0.95, INK, 12, 36, 24))]
	# Three guns, one helmet.
	out["char_siege"] = [slime(["#e8685a", "#bd463f"], "", "",
		Pen.solid("M-90,10 C-94,-46 -48,-74 4,-74 C58,-74 96,-46 92,8 C40,-8 -40,-8 -90,10 Z", "#8aa055", "#66793b",
			Pen.flat("M-60,-34 C-46,-56 -24,-52 -20,-38 C-26,-22 -52,-18 -60,-34 Z", "#66793b") + Pen.flat("M28,-52 C48,-62 66,-46 60,-32 C44,-22 26,-34 28,-52 Z", "#66793b"), W)
		+ Pen.p("M-102,14 C-60,-10 60,-12 104,10 C110,18 104,28 94,26 C50,10 -50,10 -92,30 C-104,32 -108,22 -102,14 Z", "#a3ba68", W)
		+ Pen.line("M-78,28 C-80,52 -70,72 -52,84", 8.0), "", false),
		face(eyes(0.85, INK, 12, 42) + Pen.line("M26,64 l26,-6", 9.0) + Pen.dot(55, 57, 5, 5, "#f0913a", 4.0))]
	# Lamp on, pockets open.
	out["char_scav"] = [slime(["#ffd166", "#dfa53c"], "", "",
		Pen.solid("M-84,6 C-86,-42 -44,-66 4,-66 C54,-66 90,-42 86,4 C40,-10 -40,-10 -84,6 Z", "#f0913a", "#c96f24", Pen.line("M-30,-64 C-38,-40 -38,-20 -36,0 M34,-64 C42,-40 42,-20 40,-4", 6.0, "#c96f24"), W)
		+ Pen.p("M-98,14 C-56,-8 56,-10 100,10 C106,18 98,26 88,24 C46,8 -46,8 -86,28 C-100,30 -106,22 -98,14 Z", "#f7b05a", W)
		+ Pen.p("M0,-58 h40 v36 h-40 z", "#6b6675", 10.0) + Pen.dot(24, -40, 21, 21, "#fff3b8", 10.0) + Pen.dot(18, -46, 7, 6, "#ffffff"), "", false).replace("</svg>", shine(-58, 48, 0.7) + "</svg>"),
		face(eyes(0.0, INK, 12, 40) + mouth("grin", 12, 62))]
	return out

# --- enemies -----------------------------------------------------------------

static func rock(d: String, c: String = "#8d8791", s: String = "#6a6472") -> String:
	return Pen.solid(d, c, s, "", 11.0, Vector2(-6, -8))

static func enemies() -> Dictionary:
	var out := {}
	# White, and tinted by whichever world it lives in.
	out["e_husk"] = [slime(["#ffffff", "#c9c4cc"]), face(eyes(0.7))]
	# All forward.
	var swept := "M-62,84 C-86,82 -92,70 -84,60 C-98,62 -116,58 -126,48 C-108,46 -96,40 -88,32 C-102,30 -112,22 -118,10 C-98,12 -84,6 -70,-8 C-46,-34 -20,-46 12,-44 C58,-42 92,-8 100,32 C106,64 98,82 74,84 Q6,90 -62,84 Z"
	out["e_runner"] = [slime(["#ffc24a", "#dc9428"], "", "", "", swept), face(eyes(0.9, INK, 40, 30, 20) + mouth("open", 44, 58))]
	# A cannon with a slime round it.
	out["e_gunner"] = [slime(["#a9b7cf", "#7f8dab"], "",
		Pen.line("M-108,-6 C-60,-24 10,-26 40,-18", 9.0, "#66738f"),
		Pen.solid("M44,24 L104,14 L104,62 L44,56 C32,48 32,32 44,24 Z", "#5b5866", "#423f4d", "", W, Vector2(-4, -12))
		+ Pen.solid("M96,6 H118 C124,20 124,56 118,70 H96 C90,56 90,20 96,6 Z", "#75717f", "#55515f", "", W, Vector2(-4, -10)) + Pen.dot(116, 38, 4, 15, INK)),
		face(eyes(0.7, INK, -14, 28, 21))]
	# Moss on the shoulders, stones on the back.
	out["e_brute"] = [slime(["#c79a6b", "#9d7349"], "", "",
		rock("M-98,16 L-104,-22 L-74,-52 L-40,-42 L-36,-6 L-64,18 Z") + rock("M-48,-38 L-30,-74 L14,-80 L34,-56 L24,-26 L-18,-18 Z", "#9a949e", "#756f7d") + rock("M28,-60 L62,-62 L92,-34 L88,2 L58,-2 L30,-24 Z")
		+ rock("M-104,70 L-108,40 L-86,26 L-66,44 L-68,76 L-86,86 Z", "#9a949e", "#756f7d") + Pen.line("M-10,-66 l10,14 M60,-44 l-6,14 M-82,-20 l14,8", 6.0),
		dome(92, -48), false), face(eyes(0.8, INK, 18, 32, 23) + mouth("frown", 18, 60))]
	# Already coming apart.
	var bubble := func(x: float, y: float, r: float) -> String: return Pen.solid("M%.1f,%.1f a%.1f,%.1f 0 1,0 %.1f,0 a%.1f,%.1f 0 1,0 %.1f,0 Z" % [x - r, y, r, r, r * 2, r, r, -r * 2], "#8fe0e6", "#5cb6c4", Pen.dot(x - r * 0.35, y - r * 0.35, r * 0.24, r * 0.2, "#ffffff"), 11.0, Vector2(-5, -7))
	out["e_splitter"] = [slime(["#8fe0e6", "#5cb6c4"], bubble.call(-62.0, -46.0, 24.0) + bubble.call(4.0, -74.0, 28.0) + bubble.call(66.0, -44.0, 22.0), "",
		bubble.call(-92.0, 6.0, 19.0) + bubble.call(98.0, 14.0, 16.0)), face(eyes(0.4) + mouth("open", 12, 58))]
	# Two eyes and a bad idea.
	out["e_marauder"] = [slime(["#8d74c4", "#67509a"], Pen.p("M-76,24 C-104,14 -112,34 -126,28 C-122,6 -98,-4 -72,8 Z", "#b93733", 11.0) + Pen.p("M-76,34 C-98,40 -100,60 -116,64 C-120,42 -100,22 -72,20 Z", "#e0503f", 11.0),
		Pen.p("M-112,46 C-60,34 60,34 112,46 V6 C60,-8 -60,-8 -112,8 Z", "#e0503f", 9.0), Pen.p("M-14,-42 C-30,-70 -18,-92 4,-104 C4,-86 22,-80 30,-94 C44,-74 38,-54 24,-42 Z", "#4b3a73", 11.0)),
		face(Pen.dot(-10, 24, 15, 13, "#ffffff", 5.0) + Pen.dot(36, 24, 15, 13, "#ffffff", 5.0) + Pen.dot(-5, 26, 5.5, 7, INK) + Pen.dot(41, 26, 5.5, 7, INK) + Pen.line("M-28,8 L6,18 M54,8 L20,18", 8.0) + mouth("frown", 14, 64))]
	# The cap is where it keeps them.
	out["e_spitter"] = [slime(["#f3e3c8", "#d3ba92"], "", "",
		Pen.solid("M-112,2 C-112,-58 -58,-92 4,-92 C70,-92 114,-56 112,0 C108,18 84,18 60,10 C20,0 -20,0 -62,12 C-88,20 -110,18 -112,2 Z", "#b565c0", "#8c4699",
			Pen.dot(-54, -34, 20, 16, "#fbe9f5") + Pen.dot(12, -60, 22, 16, "#fbe9f5") + Pen.dot(72, -26, 17, 15, "#fbe9f5") + Pen.dot(12, -14, 11, 8, "#fbe9f5"), W), dome(74, -30), false),
		face(eyes(0.35, INK, 10, 42, 20) + mouth("open", 10, 66))]
	# Do not.
	out["e_bloater"] = [slime(["#f0604d", "#c23f38"], Pen.tube("M16,-52 C18,-78 40,-84 52,-98", "#c9a06a", 8.0, 9.0), Pen.flat("M-70,60 C-40,74 40,76 72,58 L80,100 H-80 Z", "#c23f38"),
		Pen.p("M-16,-48 L-10,-66 H38 L44,-46 C24,-52 4,-54 -16,-48 Z", "#5b5866", 11.0) + Pen.p(Pen.star(56, -104, 24, 10, 7, 0.3), "#f7c545", 8.0), dome(92, -52)), face(eyes(0.8) + mouth("teeth", 12, 58))]
	# Mostly horn.
	var bull := Pen.solid("M46,-18 C78,-14 96,-34 92,-70 C120,-46 118,2 88,18 C70,26 50,18 44,6 Z", "#fbeecb", "#d9bd85", "", W)
	out["e_charger"] = [slime(["#d9854a", "#ad6030"], Pen.mirror(bull), Pen.flat("M-40,-60 C-22,-28 34,-28 50,-60 Z", "#8a4a25"), "", dome(90, -42)),
		face(eyes(1.1, INK, 12, 26, 24) + Pen.dot(12, 60, 25, 14, "#f3c9a2", 7.0) + Pen.dot(3, 59, 3.4, 4.4, INK) + Pen.dot(21, 59, 3.4, 4.4, INK) + "<path d='M6,68 a9,9 0 1,0 12,0' fill='none' stroke='#f7c545' stroke-width='6'/>")]
	# A sheet with someone in it. Or not.
	out["e_warden"] = [slime(["#f4f1ff", "#c3bfe2"], "", "", "", "M-78,76 C-86,30 -76,-62 4,-64 C84,-62 92,26 82,76 C76,90 62,88 54,74 C46,62 34,64 28,78 C20,92 0,92 -8,78 C-14,64 -26,64 -34,78 C-44,92 -70,92 -78,76 Z"),
		face(Pen.dot(-8, 10, 11, 17, INK) + Pen.dot(34, 10, 11, 17, INK) + Pen.dot(14, 44, 10, 13, INK))]
	# Fixes the others. See to it first.
	out["e_mender"] = [slime(["#f7a8bd", "#d67a95"], "", "",
		Pen.solid("M-50,-30 L-58,-82 C-20,-96 34,-96 68,-82 L58,-30 C20,-42 -14,-42 -50,-30 Z", "#ffffff", "#cfd3e6", "", W) + Pen.flat("M-4,-84 h18 v14 h14 v17 h-14 v14 h-18 v-14 h-14 v-17 h14 z", "#e0503f")),
		face(eyes(0.0) + mouth("smile"))]
	return out

# --- bosses ------------------------------------------------------------------

static func bosses() -> Dictionary:
	var out := {}
	# King of the forest, by weight.
	out["e_riftlord"] = [slime(["#8fcf52", "#659e38"], "",
		Pen.dot(-66, 48, 11, 8, "#659e38") + Pen.dot(74, 2, 9, 7, "#659e38") + Pen.dot(-34, 66, 7, 5, "#659e38"),
		Pen.solid("M-48,-36 L-60,-98 L-30,-74 L4,-110 L36,-74 L68,-98 L56,-34 C20,-46 -14,-46 -48,-36 Z", "#f7c545", "#d29a28", "", 10.0) + Pen.dot(4, -58, 9, 10, "#e0503f", 6.0) + Pen.dot(-30, -54, 6, 7, "#5a9fd8", 5.0) + Pen.dot(38, -54, 6, 7, "#5a9fd8", 5.0),
		dome(102, -42)), face(eyes(1.0, INK, 14, 20, 27, 1.05) + mouth("teeth", 14, 54))]
	# She brought lunch.
	out["e_voidcaller"] = [slime(["#e9b872", "#c08a48"], "",
		Pen.flat("M-110,66 C-60,54 40,78 112,60 V100 H-110 Z", "#c08a48") + Pen.dot(-60, 40, 5, 4, "#a5713a") + Pen.dot(78, 34, 6, 5, "#a5713a"),
		Pen.solid("M-60,-26 C-54,-60 -46,-84 -22,-112 C-4,-126 24,-122 40,-104 C28,-106 20,-98 24,-86 C34,-64 48,-44 60,-28 Z", "#7a4a86", "#5b3366", "", 10.0)
		+ Pen.line("M-58,-32 C-28,-44 28,-46 58,-34", 13.0, "#f0913a") + Pen.p("M-14,-54 h28 v24 h-28 z", "#f7c545", 7.0)
		+ Pen.solid("M-116,-6 C-92,-38 88,-44 118,-14 C122,0 100,10 76,4 C24,-10 -28,-8 -80,12 C-108,18 -122,6 -116,-6 Z", "#8f5a9c", "#6b3f78", "", 10.0, Vector2(-4, -9)), dome(98, -34), false),
		face(eyes(0.9, INK, 12, 32, 26, 1.05) + Pen.p("M8,48 C22,44 40,56 46,66 C32,70 14,66 8,60 Z", "#d99a50", 5.5) + mouth("grin", -14, 66))]
	# Has been standing here since the last ice age.
	var ice := func(d: String) -> String: return Pen.solid(d, "#d5f2ff", "#92cdf0", "", 9.0, Vector2(-7, -4))
	out["e_hollowking"] = [slime(["#86bfe8", "#5b93c4"],
		ice.call("M-84,4 L-112,-52 L-60,-30 Z") + ice.call("M-60,-22 L-62,-100 L-18,-46 Z") + ice.call("M86,2 L116,-48 L64,-30 Z") + ice.call("M66,-22 L74,-94 L26,-46 Z") + ice.call("M-26,-38 L6,-122 L36,-38 Z"),
		Pen.p("M-124,110 C-110,30 -66,26 -34,44 C-10,56 36,56 60,44 C92,26 116,34 126,110 Z", "#ffffff", 8.0) + Pen.flat("M-94,100 C-88,72 -62,60 -42,72 C-10,82 40,82 62,70 C84,60 100,74 104,100 Z", "#d5e2f3"), "", dome(102, -42)),
		face(Pen.dot(-14, 22, 9, 11, INK) + Pen.dot(38, 22, 9, 11, INK) + Pen.p("M-42,8 C-30,-6 -8,0 4,12 C-10,14 -28,18 -42,8 Z", "#ffffff", 6.0) + Pen.p("M68,8 C56,-6 32,0 20,12 C34,14 54,18 68,8 Z", "#ffffff", 6.0) + Pen.dot(13, 48, 14, 9, "#5b93c4", 6.0))]
	# Everything that came out of the mountain came out of her.
	out["e_riftmother"] = [slime(["#6b4b55", "#4d343e"],
		Pen.solid("M-70,-14 C-96,-54 -72,-78 -78,-104 C-54,-92 -44,-74 -42,-58 C-34,-82 -20,-100 -2,-122 C4,-96 24,-86 28,-62 C40,-72 46,-86 46,-104 C78,-82 92,-46 72,-10 Z", "#ff8a35", "#e4582c", Pen.flat("M-44,-20 C-56,-44 -40,-54 -34,-34 C-24,-54 -10,-70 0,-84 C8,-62 18,-56 22,-38 C36,-48 50,-40 42,-14 Z", "#ffd35c"), 10.0),
		Pen.line("M-104,26 L-70,18 L-58,42 L-34,50 L-40,84 M104,10 L84,24 L88,50 L66,62 L70,88 M-40,-44 L-24,-22 L-44,-2 M40,-42 L50,-16", 9.0, "#ff8a35")
		+ Pen.line("M-104,26 L-70,18 L-58,42 L-34,50 L-40,84 M104,10 L84,24 L88,50 L66,62 L70,88 M-40,-44 L-24,-22 L-44,-2 M40,-42 L50,-16", 3.5, "#ffd35c"), "", dome(104, -40), false),
		face(eyes(1.0, "#ffd35c", 14, 22, 27, 1.1) + Pen.p("M-14,54 h56 l-7,18 l-10,-9 l-11,10 l-11,-10 l-10,9 z", "#ffd35c", 6.0))]
	return out

# Shared by everyone: the wince and the last face a slime makes.
static func shared() -> Dictionary:
	return {
		"face_hurt": face(Pen.line("M-22,20 L-2,32 L-22,44 M46,20 L26,32 L46,44", 8.5) + Pen.dot(12, 60, 9, 7, INK)),
		"face_dead": face(Pen.line("M-22,22 L-2,42 M-2,22 L-22,42 M26,22 L46,42 M46,22 L26,42", 8.5) + mouth("frown", 12, 62)),
		"face_sleep": face(Pen.line("M-22,34 q10,9 20,0 M26,34 q10,9 20,0", 7.5)),
		# Flat colour and a hard edge: it is a shadow someone painted.
		"shadow": Pen.doc("<circle cx='0' cy='0' r='118' fill='#ffffff'/>"),
	}

func _init() -> void:
	var made := 0
	for set in [[heroes(), 512], [enemies(), 256], [bosses(), 512]]:
		for id in set[0]:
			Pen.save("sprites/" + id, set[0][id][0], set[1], FRAME.z)
			Pen.save("sprites/" + id + "_face", set[0][id][1], set[1], FRAME.z)
			made += 2
	var extra := shared()
	for id in extra:
		Pen.save("sprites/" + id, extra[id], 256, 256.0 if id == "shadow" else FRAME.z)
		made += 1
	print("drew %d textures" % made)
	quit()
