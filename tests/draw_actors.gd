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
# None of them are cute. Eyes are cut off flat by the lid, mouths have teeth in,
# and the shaded side is scratched in with the pen.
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

# The shaded side, hatched in by hand.
static func hatch(x: float = 70.0, y: float = 60.0, s: float = 1.0) -> String:
	return Pen.group(Pen.line("M-46,18 l16,-20 M-30,20 l24,-32 M-12,18 l26,-38 M8,6 l16,-24", 4.2), Vector2(x, y), 0.0, s)

static func scar(x: float, y: float, turn: float = 0.0, s: float = 1.0) -> String:
	return Pen.group(Pen.line("M-20,0 C-8,-4 8,4 20,0 M-12,-8 V7 M0,-8 V8 M12,-6 V9", 4.6), Vector2(x, y), turn, s)

# colours: [flat, shadow]
static func slime(c: Array, under: String = "", inside: String = "", over: String = "", shape: String = "", rough: bool = true) -> String:
	if shape == "": shape = dome()
	return doc(under + Pen.solid(shape, c[0], c[1], (hatch() if rough else "") + inside, W, Vector2(-11, -15)) + over)

# --- faces -------------------------------------------------------------------

const SICK := "#ffe27a"
const BONE := "#f4ead0"

# An eye with a lid pulled down across it. `anger` is how steep the lid is.
static func eye(ex: float, y: float, side: float, anger: float, white: String, s: float = 1.0, pupil: float = 1.0) -> String:
	var inner := y - 7.0 * s + 7.0 * anger * s
	var outer := y - 9.0 * s - 5.0 * anger * s
	var a := ex - side * 14.0 * s
	var b := ex + side * 14.0 * s
	return (Pen.p("M%.1f,%.1f L%.1f,%.1f C%.1f,%.1f %.1f,%.1f %.1f,%.1f C%.1f,%.1f %.1f,%.1f %.1f,%.1f Z" % [
			a, inner, b, outer, b + side * 3.0 * s, y + 9.0 * s, ex + side * 8.0 * s, y + 14.0 * s, ex, y + 14.0 * s, ex - side * 8.0 * s, y + 14.0 * s, a, y + 9.0 * s, a, inner], white, 5.0 * s)
		+ Pen.dot(ex + 2.0 * s, y + 4.5 * s, 4.4 * s * pupil, 5.6 * s * pupil, INK)
		+ Pen.line("M%.1f,%.1f L%.1f,%.1f" % [a - side * 3.0 * s, inner + 1.5 * s, b + side * 3.0 * s, outer - 1.0 * s], 8.5 * s))

static func eyes(anger: float = 0.0, white: String = SICK, x: float = 12.0, y: float = 32.0, spread: float = 21.0, s: float = 1.0, pupil: float = 1.0) -> String:
	return eye(x - spread, y, -1.0, anger, white, s, pupil) + eye(x + spread, y, 1.0, anger, white, s, pupil)

static func mouth(kind: String, x: float = 12.0, y: float = 60.0, s: float = 1.0) -> String:
	var d := ""
	match kind:
		"flat": d = Pen.line("M-11,1 L11,-2", 6.0)
		"sneer": d = Pen.line("M-13,4 C-6,-3 4,-4 14,-6", 6.0) + Pen.p("M4,-4 l4,9 l4,-10 z", BONE, 3.6)
		# Clenched. Heroes do this.
		"grit": d = Pen.p("M-19,-7 C-8,-10 10,-10 20,-8 L18,9 C8,11 -8,11 -18,8 Z", BONE, 5.6) + Pen.line("M-18,1 H18 M-9,-8 V9 M0,-9 V10 M9,-9 V9", 3.4)
		"fangs": d = Pen.p("M-24,-8 C-8,-3 12,-3 26,-9 C24,8 14,17 1,17 C-14,17 -22,8 -24,-8 Z", "#4a1418", 5.6) + Pen.flat("M-20,-6 l5,11 l6,-9 l5,10 l6,-10 l6,10 l6,-10 l5,9 l4,-12 C12,-3 -8,-3 -20,-6 Z", BONE) + Pen.flat("M-12,14 l5,-7 l5,8 l5,-8 l5,8 l5,-7 C10,16 -6,17 -12,14 Z", BONE)
		"scream": d = Pen.p("M-12,-9 C-4,-13 8,-13 14,-9 C18,4 14,17 2,18 C-12,18 -16,4 -12,-9 Z", "#4a1418", 5.6) + Pen.flat("M-10,-8 l4,8 l5,-8 l5,8 l6,-9 C6,-11 -4,-11 -10,-8 Z", BONE)
		"stitch": d = Pen.line("M-20,0 C-8,4 10,4 22,-2", 5.0) + Pen.line("M-12,-6 V9 M0,-5 V11 M12,-7 V9", 4.0)
	return Pen.group(d, Vector2(x, y), 0.0, s)

static func face(content: String) -> String:
	return doc(content)

# --- heroes ------------------------------------------------------------------

static func heroes() -> Dictionary:
	var white := ["#efe8d8", "#aaa7b0"]
	var out := {}
	# A red headband, tied at the back, and a bad day.
	out["char_runner"] = [slime(white,
		Pen.p("M-74,2 C-98,-20 -120,-14 -122,-26 C-104,-40 -84,-26 -68,-12 Z", "#8c2223", 11.0)
			+ Pen.p("M-76,8 C-100,10 -108,34 -124,34 C-120,8 -98,-8 -70,-4 Z", "#c5302c", 11.0),
		Pen.p("M-110,14 C-70,-14 60,-24 110,2 L112,-30 C60,-52 -70,-44 -112,-16 Z", "#c5302c", 9.0)
			+ Pen.flat("M-104,8 C-70,-14 60,-22 104,0 L104,-10 C60,-30 -70,-24 -104,-2 Z", "#8c2223")
			+ Pen.line("M-110,14 C-70,-14 60,-24 110,2", 9.0) + scar(-58, 50, 62.0, 0.8)),
		face(eyes(0.9, "#ffffff", 14, 34) + mouth("grit", 15, 64, 0.9))]
	# The hat came off the last one.
	out["char_warden"] = [slime(["#9a6fd0", "#694894"], "", "",
		Pen.solid("M-62,-22 C-52,-62 -44,-84 -30,-108 C-22,-122 4,-126 24,-116 C36,-110 46,-100 44,-90 C36,-98 22,-98 16,-90 C28,-70 44,-46 62,-26 Z", "#352b52", "#231c38", Pen.line("M-34,-70 l14,6 M10,-96 l-10,12 M28,-52 l-12,4", 4.6, "#5c4e85"), W)
		+ Pen.solid("M-108,-4 C-90,-34 72,-46 108,-18 C116,-6 98,10 74,6 L62,14 L52,2 C20,-8 -30,-4 -78,16 C-104,20 -116,8 -108,-4 Z", "#413563", "#2b2344", "", W, Vector2(-4, -10))
		+ Pen.line("M-66,-24 C-30,-36 26,-38 64,-28", 10.0, "#c5302c") + Pen.dot(2, -36, 15, 14, BONE, 7.0) + Pen.dot(-4, -36, 3.6, 4.6, INK) + Pen.dot(8, -36, 3.6, 4.6, INK) + Pen.line("M-2,-26 v6 M5,-26 v6", 3.6)),
		face(eyes(0.8, "#8ff0a0", 12, 38, 21.0, 1.0, 0.7) + mouth("sneer", 14, 66))]
	# Horned helm, big beard, no hurry.
	var horn := Pen.solid("M58,-22 C92,-22 104,-52 92,-88 C120,-66 128,-18 98,4 C84,14 64,12 56,4 Z", "#e6d8b4", "#a8946a", Pen.flat("M84,-60 L130,-50 V-100 H80 Z", "#8c2223"), W)
	out["char_revenant"] = [slime(["#d99a6c", "#a16843"], Pen.mirror(horn),
		Pen.p("M-110,96 C-108,52 -66,48 -40,60 C-14,46 34,46 58,60 C84,48 108,56 110,96 Z", "#a8451f", 9.0)
			+ Pen.line("M-52,66 q2,12 -2,22 M-18,62 q2,14 -1,26 M22,62 q-1,14 2,26 M58,66 q-2,12 1,20 M-76,64 v14 M80,64 v16", 5.0, "#6e2a14"),
		Pen.solid("M-88,18 C-92,-36 -50,-64 3,-64 C58,-64 94,-36 90,16 C50,2 -48,2 -88,18 Z", "#7a8293", "#535a6a", Pen.line("M34,-50 l12,18 l-8,12 M-60,-34 l16,10", 5.0) + hatch(74, -4, 0.8), W)
		+ Pen.p("M-94,24 C-50,4 50,4 95,22 L93,0 C50,-16 -50,-16 -92,2 Z", "#a97a34", 11.0)
		+ Pen.p("M-8,-64 C-12,-40 -12,-20 -10,-8 H14 C16,-24 16,-46 12,-64 Z", "#a97a34", 10.0)
		+ Pen.dot(-58, 6, 5, 5, INK) + Pen.dot(60, 6, 5, 5, INK), "", false),
		face(eyes(0.85, "#ffffff", 10, 38, 23))]
	# All mask.
	out["char_dancer"] = [slime(["#3d4560", "#272d42"],
		Pen.p("M-70,-6 C-96,-34 -112,-26 -120,-40 C-104,-54 -82,-40 -62,-22 Z", "#7c1f22", 11.0) + Pen.p("M-74,0 C-100,-4 -112,14 -126,8 C-118,-14 -92,-22 -66,-12 Z", "#c5302c", 11.0),
		Pen.p("M-70,34 C-66,14 -30,10 10,14 C50,10 84,16 86,34 C86,54 50,56 12,52 C-30,56 -68,52 -70,34 Z", "#14121c", 9.0)
			+ Pen.line("M-104,6 C-60,-16 50,-22 104,-4", 13.0, "#c5302c") + Pen.line("M-40,66 C-10,72 40,72 70,64 M-20,78 C0,82 30,82 46,78", 4.6)),
		face(eyes(1.15, "#ff5a48", 12, 34, 24, 1.0, 0.6))]
	# Three guns, one helmet, one cigar.
	out["char_siege"] = [slime(["#cf5647", "#8f3430"], "", scar(-60, 52, 70.0, 0.8),
		Pen.solid("M-90,10 C-94,-46 -48,-74 4,-74 C58,-74 96,-46 92,8 C40,-8 -40,-8 -90,10 Z", "#5f7040", "#414e2b",
			Pen.flat("M-60,-34 C-46,-56 -24,-52 -20,-38 C-26,-22 -52,-18 -60,-34 Z", "#414e2b") + Pen.flat("M28,-52 C48,-62 66,-46 60,-32 C44,-22 26,-34 28,-52 Z", "#414e2b") + Pen.dot(-2, -40, 6, 6, INK) + Pen.line("M-2,-40 l-14,-8 M-2,-40 l10,-14 M-2,-40 l14,8", 4.0) + hatch(72, -6, 0.8), W)
		+ Pen.p("M-102,14 C-60,-10 60,-12 104,10 C110,18 104,28 94,26 C50,10 -50,10 -92,30 C-104,32 -108,22 -102,14 Z", "#7a8d4f", W)
		+ Pen.line("M-78,28 C-80,52 -70,72 -52,84", 8.0)),
		face(eyes(0.95, "#ffffff", 12, 41) + mouth("flat", 14, 66) + Pen.line("M24,64 l28,-7", 13.0) + Pen.line("M26,63.5 l22,-5.5", 6.5, "#8a5a34") + Pen.dot(55, 56, 5.5, 5.5, "#ff7a2e", 4.0))]
	# Lamp on, pockets open.
	out["char_scav"] = [slime(["#d9a441", "#99692a"], "", Pen.p("M-112,100 C-90,62 -30,60 0,70 C40,60 90,62 114,100 Z", "#6b4a3a", 8.0),
		Pen.solid("M-84,6 C-86,-42 -44,-66 4,-66 C54,-66 90,-42 86,4 C40,-10 -40,-10 -84,6 Z", "#b9622a", "#7e3f1b", Pen.line("M-30,-64 C-38,-40 -38,-20 -36,0 M34,-64 C42,-40 42,-20 40,-4", 6.0, "#7e3f1b") + hatch(72, -8, 0.8), W)
		+ Pen.p("M-98,14 C-56,-8 56,-10 100,10 C106,18 98,26 88,24 C46,8 -46,8 -86,28 C-100,30 -106,22 -98,14 Z", "#cf7d3e", W)
		+ Pen.p("M0,-58 h40 v36 h-40 z", "#4b4753", 10.0) + Pen.dot(24, -40, 21, 21, "#ffe9a0", 10.0) + Pen.line("M12,-50 l10,8 l-4,10", 4.0), "", false),
		face(eyes(0.55, "#ffffff", 12, 38, 21.0, 1.0, 1.1) + mouth("grit", 13, 66, 0.8))]
	return out

# --- enemies -----------------------------------------------------------------

static func rock(d: String, c: String = "#6d6873", s: String = "#474350") -> String:
	return Pen.solid(d, c, s, "", 11.0, Vector2(-6, -8))

static func skull(x: float, y: float, s: float, bone: String = "#e6dcc0", turn: float = 0.0) -> String:
	return Pen.group(Pen.p("M-22,4 C-26,-24 -10,-32 2,-32 C18,-32 28,-20 24,4 C22,10 18,12 14,12 V22 H-12 V12 C-18,12 -21,10 -22,4 Z", bone, 6.0) + Pen.dot(-8, -4, 6.5, 8, INK) + Pen.dot(11, -4, 6.5, 8, INK) + Pen.line("M-4,13 V21 M5,13 V21", 4.0), Vector2(x, y), turn, s)

static func enemies() -> Dictionary:
	var out := {}
	# White, and tinted by whichever world it lives in.
	out["e_husk"] = [slime(["#ffffff", "#b4adb6"], "", scar(-46, 2, -34.0, 0.9)), face(eyes(0.95) + mouth("fangs", 14, 60, 0.85))]
	# All forward, all teeth.
	var swept := "M-62,84 C-86,82 -92,70 -84,60 C-98,62 -116,58 -126,48 C-108,46 -96,40 -88,32 C-102,30 -112,22 -118,10 C-98,12 -84,6 -70,-8 C-46,-34 -20,-46 12,-44 C58,-42 92,-8 100,32 C106,64 98,82 74,84 Q6,90 -62,84 Z"
	out["e_runner"] = [slime(["#f0a92e", "#ab6a1c"], "", Pen.line("M-58,6 l22,8 M-64,26 l24,4 M-56,48 l20,-2", 5.5), "", swept), face(eyes(1.1, "#ffffff", 40, 22, 20, 1.0, 0.6) + mouth("fangs", 44, 56, 1.15))]
	# A cannon with a slime round it.
	out["e_gunner"] = [slime(["#8595b3", "#566380"], "",
		Pen.line("M-108,-6 C-60,-24 10,-26 40,-18", 9.0, "#414c66") + Pen.dot(-80, 4, 4, 4, INK) + Pen.dot(-46, -8, 4, 4, INK) + Pen.line("M-70,50 l16,10 l-6,14", 5.0),
		Pen.solid("M44,24 L104,14 L104,62 L44,56 C32,48 32,32 44,24 Z", "#48444f", "#2f2c36", "", W, Vector2(-4, -12))
		+ Pen.solid("M96,6 H118 C124,20 124,56 118,70 H96 C90,56 90,20 96,6 Z", "#5f5a68", "#413d49", "", W, Vector2(-4, -10)) + Pen.dot(116, 38, 4, 15, INK)),
		face(eye(-34, 28, -1.0, 0.9, "#ff6a4a", 0.95, 0.7) + eye(10, 26, 1.0, 0.9, "#ff6a4a", 1.15, 0.7) + mouth("stitch", -14, 60, 0.9))]
	# Moss on the shoulders, stones on the back.
	out["e_brute"] = [slime(["#a8794f", "#724c30"], "", scar(-30, 64, 0.0, 0.9),
		rock("M-98,16 L-104,-22 L-74,-52 L-40,-42 L-36,-6 L-64,18 Z") + rock("M-48,-38 L-34,-86 L14,-80 L34,-56 L24,-26 L-18,-18 Z", "#7c7683", "#524d5b") + rock("M28,-60 L74,-76 L92,-34 L88,2 L58,-2 L30,-24 Z")
		+ rock("M-104,70 L-108,40 L-86,26 L-66,44 L-68,76 L-86,86 Z", "#7c7683", "#524d5b") + Pen.line("M-10,-66 l10,14 M60,-50 l-6,14 M-82,-20 l14,8", 6.0),
		dome(92, -48)), face(eyes(1.0, "#ff6a4a", 18, 26, 23, 1.0, 0.7) + mouth("fangs", 20, 58, 1.1))]
	# Already coming apart, and it has eaten.
	var bubble := func(x: float, y: float, r: float) -> String: return Pen.solid("M%.1f,%.1f a%.1f,%.1f 0 1,0 %.1f,0 a%.1f,%.1f 0 1,0 %.1f,0 Z" % [x - r, y, r, r, r * 2, r, r, -r * 2], "#4fb8a8", "#2f7d78", Pen.dot(x - r * 0.35, y - r * 0.35, r * 0.2, r * 0.17, "#c9f5e8"), 11.0, Vector2(-5, -7))
	out["e_splitter"] = [slime(["#4fb8a8", "#2f7d78"], bubble.call(-62.0, -46.0, 24.0) + bubble.call(4.0, -74.0, 28.0) + bubble.call(66.0, -44.0, 22.0),
		skull(-54, 42, 0.95, "#a9d6bd", -22.0) + Pen.tube("M-40,-10 L-14,-20", "#a9d6bd", 5.0, 5.0),
		bubble.call(-92.0, 6.0, 19.0) + bubble.call(98.0, 14.0, 16.0)), face(eyes(0.7, SICK, 26, 26, 20) + mouth("scream", 28, 58))]
	# Two eyes and a bad idea.
	out["e_marauder"] = [slime(["#6a549e", "#42336a"], Pen.p("M-76,24 C-104,14 -112,34 -126,28 C-122,6 -98,-4 -72,8 Z", "#7c1f22", 11.0) + Pen.p("M-76,34 C-98,40 -100,60 -116,64 C-120,42 -100,22 -72,20 Z", "#c5302c", 11.0),
		Pen.p("M-112,46 C-60,34 60,34 112,46 V6 C60,-8 -60,-8 -112,8 Z", "#c5302c", 9.0), Pen.p("M-14,-42 C-30,-70 -18,-92 4,-104 C4,-86 22,-80 30,-94 C44,-74 38,-54 24,-42 Z", "#2f2350", 11.0), "", false),
		face(eyes(1.0, "#ffffff", 13, 24, 23, 1.05, 0.7) + mouth("sneer", 4, 62)
			+ Pen.group(Pen.p("M-6,8 L52,-2 L70,6 L52,14 L-6,14 Z", "#b9c0d0", 7.0) + Pen.p("M-26,4 h22 v14 h-22 z", "#6b4a3a", 7.0), Vector2(50, 64), -14.0, 1.15))]
	# The cap is where it keeps them.
	out["e_spitter"] = [slime(["#cbbd9c", "#8c7f64"], "", "",
		Pen.solid("M-112,2 C-112,-58 -58,-92 4,-92 C70,-92 114,-56 112,0 C108,18 84,18 60,10 C20,0 -20,0 -62,12 C-88,20 -110,18 -112,2 Z", "#8d3f98", "#5a2866",
			Pen.dot(-54, -34, 20, 16, "#c6e06a", 6.0) + Pen.dot(12, -60, 22, 16, "#c6e06a", 6.0) + Pen.dot(72, -26, 17, 15, "#c6e06a", 6.0) + Pen.dot(12, -14, 10, 7, "#c6e06a", 5.0) + Pen.dot(-54, -34, 6, 5, INK) + Pen.dot(12, -60, 7, 5, INK) + Pen.dot(72, -26, 5, 5, INK), W)
			+ Pen.p("M-70,10 C-72,28 -66,36 -62,36 C-56,36 -54,24 -56,8 Z M54,8 C54,22 58,28 62,28 C68,26 68,18 68,12 Z", "#8d3f98", 7.0), dome(74, -30)),
		face(eyes(0.85, "#c6e06a", 10, 36, 20) + mouth("scream", 10, 66))]
	# Do not.
	out["e_bloater"] = [slime(["#d9402f", "#8f2323"], Pen.tube("M16,-52 C18,-78 40,-84 52,-98", "#a07a48", 8.0, 9.0), Pen.line("M-84,30 C-70,20 -66,34 -52,24 M-70,56 C-58,50 -54,62 -40,58 M-20,-30 C-14,-18 -26,-14 -18,-2 M74,-8 C62,0 70,10 60,16", 5.0, "#6e1719") + Pen.flat("M-70,64 C-40,78 40,80 72,62 L80,100 H-80 Z", "#8f2323"),
		Pen.p("M-16,-48 L-10,-66 H38 L44,-46 C24,-52 4,-54 -16,-48 Z", "#48444f", 11.0) + Pen.p(Pen.star(56, -104, 24, 10, 7, 0.3), "#ffb02e", 8.0), dome(92, -52)), face(eyes(1.0, "#ffffff", 12, 22, 24, 1.1, 0.5) + mouth("fangs", 14, 58, 1.2))]
	# Mostly horn.
	var bull := Pen.solid("M46,-18 C78,-14 96,-34 92,-70 C120,-46 118,2 88,18 C70,26 50,18 44,6 Z", "#e6d8b4", "#a8946a", Pen.flat("M80,-42 L98,-30 L104,-38 L130,-30 V-90 H78 Z", "#a3231f"), W)
	out["e_charger"] = [slime(["#a85a30", "#6e351c"], Pen.mirror(bull), Pen.flat("M-40,-60 C-22,-28 34,-28 50,-60 Z", "#54270f") + scar(-54, 52, 54.0, 0.9), "", dome(90, -42)),
		face(eyes(1.25, "#ff5a48", 12, 20, 25, 1.05, 0.6) + Pen.dot(12, 60, 26, 15, "#c98a68", 7.0) + Pen.dot(2, 58, 4.4, 5.4, INK) + Pen.dot(22, 58, 4.4, 5.4, INK) + "<path d='M4,69 a10,10 0 1,0 16,0' fill='none' stroke='%s' stroke-width='11'/><path d='M4,69 a10,10 0 1,0 16,0' fill='none' stroke='#b9c0d0' stroke-width='5'/>" % INK)]
	# A sheet with someone in it. Or not.
	out["e_warden"] = [slime(["#d3d6e8", "#8d90ae"], "", Pen.line("M-62,20 l12,20 M-50,8 l8,14 M64,28 l-8,22", 5.0, "#8d90ae"), "", "M-78,72 C-88,30 -76,-62 4,-64 C84,-62 92,26 84,70 L72,94 L60,66 L44,98 L28,70 L10,100 L-6,70 L-24,98 L-38,68 L-58,94 Z", false),
		face(Pen.dot(-10, 6, 14, 20, INK) + Pen.dot(36, 6, 14, 20, INK) + Pen.line("M-10,24 V46 M36,24 V40 M-16,20 V34 M42,20 V32", 5.0) + Pen.dot(-8, 8, 4, 5, "#ff5a48") + Pen.dot(38, 8, 4, 5, "#ff5a48") + Pen.dot(14, 50, 12, 17, INK))]
	# Sews the others back together. See to it first.
	out["e_mender"] = [slime(["#c98a93", "#8a545f"], "", scar(-56, 44, 60.0, 0.9) + scar(68, 6, -50.0, 0.7),
		Pen.solid("M-50,-30 L-58,-82 C-20,-96 34,-96 68,-82 L58,-30 C20,-42 -14,-42 -50,-30 Z", "#e2dccb", "#a49f94", Pen.flat("M30,-100 C22,-80 40,-70 34,-56 C48,-50 54,-64 72,-60 V-100 Z", "#a3231f"), W) + Pen.flat("M-8,-84 h18 v14 h14 v17 h-14 v14 h-18 v-14 h-14 v-17 h14 z", "#a3231f")),
		face(eyes(0.4, "#ffffff", 12, 28, 21, 1.0, 0.55) + Pen.p("M-22,48 C0,42 28,42 48,48 L42,74 C24,80 2,80 -16,74 Z", "#e2dccb", 6.0) + Pen.line("M-2,56 h30 M0,66 h26", 4.0, "#a49f94") + Pen.flat("M20,58 l12,2 l-4,12 l-10,-2 z", "#a3231f"))]
	return out

# --- bosses ------------------------------------------------------------------

static func bosses() -> Dictionary:
	var out := {}
	# He took the crown off whoever had it before.
	out["e_riftlord"] = [slime(["#6f9e34", "#456720"], "",
		Pen.dot(-70, 44, 12, 9, "#456720", 4.0) + Pen.dot(-70, 44, 4, 3, "#c6e06a") + Pen.dot(80, 0, 10, 8, "#456720", 4.0) + Pen.dot(80, 0, 4, 3, "#c6e06a") + Pen.dot(-46, 68, 7, 5, "#456720", 4.0) + skull(80, 60, 0.6, "#b9c98a", 18.0) + scar(-36, 0, 62.0, 1.1),
		Pen.solid("M-48,-36 L-60,-98 L-30,-74 L4,-110 L36,-74 L68,-98 L56,-34 C20,-46 -14,-46 -48,-36 Z", "#c98f2a", "#875a17", Pen.flat("M30,-120 L28,-74 L36,-58 L42,-72 L48,-50 L56,-70 L80,-60 V-120 Z", "#8c2223") + Pen.line("M-36,-60 l10,8 M-4,-88 l6,12", 4.0), 10.0) + skull(4, -52, 0.6),
		dome(102, -42)), face(eye(-14, 14, -1.0, 1.2, SICK, 1.25, 0.6) + eye(44, 14, 1.0, 1.2, SICK, 1.25, 0.6) + mouth("fangs", 15, 54, 1.7))]
	# She keeps the skulls. Nobody asks.
	out["e_voidcaller"] = [slime(["#b9824e", "#7a4f2c"], "",
		Pen.flat("M-110,66 C-60,54 40,78 112,60 V100 H-110 Z", "#7a4f2c") + skull(-62, 50, 0.7, "#ddd0b2", -14.0) + skull(80, 54, 0.6, "#ddd0b2", 16.0),
		Pen.solid("M-60,-26 C-54,-60 -46,-84 -22,-112 C-4,-126 24,-122 40,-104 C28,-106 20,-98 24,-86 C34,-64 48,-44 60,-28 Z", "#4a2b55", "#2f1a38", Pen.line("M-30,-80 l14,4 M18,-70 l-12,6 M-40,-56 l10,2", 4.6, "#7a4a86"), 10.0)
		+ Pen.line("M-58,-32 C-28,-44 28,-46 58,-34", 13.0, "#a3231f") + skull(2, -44, 0.7)
		+ Pen.solid("M-116,-6 C-92,-38 88,-44 118,-14 C122,0 100,10 76,4 L66,14 L56,0 C24,-10 -28,-8 -56,2 L-66,16 L-80,12 C-108,18 -122,6 -116,-6 Z", "#5c3668", "#3b2145", "", 10.0, Vector2(-4, -9)), dome(98, -34)),
		face(eyes(1.15, "#c6e06a", 12, 30, 27, 1.15, 0.55) + Pen.p("M8,42 C22,38 42,54 48,64 C32,70 14,64 6,56 Z", "#8f5c30", 5.5) + mouth("fangs", -14, 66, 1.0))]
	# Dead a thousand years. It has not improved his temper.
	var ice := func(d: String) -> String: return Pen.solid(d, "#a9dbee", "#5b93b8", "", 9.0, Vector2(-7, -4))
	out["e_hollowking"] = [slime(["#4f7fae", "#2f5179"],
		ice.call("M-84,4 L-120,-62 L-60,-30 Z") + ice.call("M-60,-22 L-66,-110 L-18,-46 Z") + ice.call("M86,2 L124,-58 L64,-30 Z") + ice.call("M66,-22 L78,-104 L26,-46 Z") + ice.call("M-26,-38 L6,-134 L36,-38 Z"),
		Pen.p("M-124,110 L-104,48 L-84,64 L-66,36 L-44,62 L-20,44 L4,66 L28,44 L52,62 L74,36 L92,62 L110,46 L126,110 Z", "#c3d2e2", 8.0) + Pen.flat("M-94,100 L-84,78 L-62,84 L-40,76 L-10,86 L30,78 L62,84 L88,76 L104,100 Z", "#8297b2"), "", dome(102, -42)),
		face(eyes(1.2, "#bff2ff", 13, 18, 28, 1.25, 0.0) + mouth("fangs", 14, 56, 1.35))]
	# Everything that came out of the pit came out of her.
	var cracks := "M-104,26 L-70,18 L-58,42 L-34,50 L-40,84 M104,10 L84,24 L88,50 L66,62 L70,88 M-40,-44 L-24,-22 L-44,-2 M40,-42 L50,-16"
	out["e_riftmother"] = [slime(["#3f2b33", "#241820"],
		Pen.solid("M-70,-14 C-96,-54 -72,-78 -78,-104 C-54,-92 -44,-74 -42,-58 C-34,-82 -20,-100 -2,-122 C4,-96 24,-86 28,-62 C40,-72 46,-86 46,-104 C78,-82 92,-46 72,-10 Z", "#ee5a22", "#a82c17", Pen.flat("M-44,-20 C-56,-44 -40,-54 -34,-34 C-24,-54 -10,-70 0,-84 C8,-62 18,-56 22,-38 C36,-48 50,-40 42,-14 Z", "#ffb02e"), 10.0),
		Pen.line(cracks, 9.0, "#ee5a22") + Pen.line(cracks, 3.5, "#ffb02e"),
		Pen.mirror(Pen.solid("M58,-24 C92,-30 104,-62 92,-104 C126,-78 132,-22 98,2 C82,12 64,6 56,-2 Z", "#2a1c23", "#150d12", "", 10.0)), dome(104, -40), false),
		face(eyes(1.25, "#ffb02e", 14, 18, 27, 1.25, 0.5) + eye(-46, 2, -1.0, 1.0, "#ffb02e", 0.6, 0.6) + eye(74, 2, 1.0, 1.0, "#ffb02e", 0.6, 0.6) + mouth("fangs", 15, 58, 1.7))]
	return out

# Shared by everyone: the wince and the last face a slime makes.
static func shared() -> Dictionary:
	return {
		"face_hurt": face(Pen.line("M-24,18 L0,32 L-24,44 M48,18 L24,32 L48,44", 9.5) + mouth("grit", 13, 64, 0.9)),
		"face_dead": face(Pen.line("M-22,22 L-2,42 M-2,22 L-22,42 M26,22 L46,42 M46,22 L26,42", 8.5) + mouth("scream", 12, 64)),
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
