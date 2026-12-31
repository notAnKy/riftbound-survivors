extends SceneTree

# Everything the four worlds are furnished with.
#
#   godot --headless --path . --script res://tests/draw_world.gd
#
# A prop stands on y = 0 and grows upward, so the game can place it by its foot
# and sort it against the slimes by where it is stood. FRAME is the canvas;
# Arena.PROP_FOOT has to agree with it.

const Pen := preload("res://tests/art/pen.gd")
const FRAME := Vector3(-130, -230, 260)
const PIXELS := 320
const W := 11.0

static func s(d: String, a: String, b: String, inside: String = "", shift: Vector2 = Vector2(-9, -14), w: float = W) -> String:
	return Pen.solid(d, a, b, inside, w, shift)

static func cloud(x: float, y: float, w: float, h: float) -> String:
	# Seven lobes, none of them the same.
	return "M%.1f,%.1f c%.1f,%.1f %.1f,%.1f %.1f,%.1f c%.1f,%.1f %.1f,%.1f %.1f,%.1f c%.1f,%.1f %.1f,%.1f %.1f,%.1f c%.1f,%.1f %.1f,%.1f %.1f,%.1f c%.1f,%.1f %.1f,%.1f %.1f,%.1f c%.1f,%.1f %.1f,%.1f %.1f,%.1f c%.1f,%.1f %.1f,%.1f %.1f,%.1f Z" % [
		x - w * 0.70, y + h * 0.72,
		-w * 0.42, h * 0.02, -w * 0.46, -h * 0.62, -w * 0.12, -h * 0.70,
		-w * 0.10, -h * 0.56, w * 0.24, -h * 0.80, w * 0.42, -h * 0.58,
		w * 0.10, -h * 0.52, w * 0.68, -h * 0.58, w * 0.76, -h * 0.02,
		w * 0.42, -h * 0.10, w * 0.64, h * 0.48, w * 0.34, h * 0.66,
		w * 0.36, h * 0.26, w * 0.16, h * 0.80, -w * 0.24, h * 0.66,
		-w * 0.12, h * 0.34, -w * 0.52, h * 0.34, -w * 0.62, h * 0.06,
		-w * 0.12, h * 0.16, -w * 0.30, h * 0.10, -w * 0.42, -h * 0.08]

static func leaves(points: Array, colour: String, w: float = 7.0) -> String:
	var out := ""
	for p in points: out += Pen.line("M%.1f,%.1f l-5,13" % [p.x, p.y], w, colour)
	return out

static func trunk(w: float, top: float, a: String = "#9c6a42", b: String = "#74492c") -> String:
	return s("M%.1f,%.1f C%.1f,-40 %.1f,-18 %.1f,2 Q0,10 %.1f,2 C%.1f,-18 %.1f,-40 %.1f,%.1f Z" % [-w, top, -w, -w * 1.2, -w * 1.9, w * 1.9, w * 1.2, w, w, top], a, b, Pen.line("M%.1f,%.1f v34 M%.1f,%.1f v20" % [-w * 0.2, top + 40, w * 0.4, top + 62], 5.0, b), Vector2(-7, 0))

static func rock(a: String, b: String, crack: String = "", cap: String = "") -> String:
	var shape := "M-58,2 C-72,-10 -64,-36 -50,-48 L-22,-68 L18,-66 L48,-46 C64,-30 70,-8 56,2 Q0,9 -58,2 Z"
	return s(shape, a, b, (Pen.flat("M-90,-90 H90 V-44 C60,-32 44,-50 26,-40 C6,-28 -10,-48 -30,-38 C-46,-30 -60,-36 -90,-26 Z", cap) if cap != "" else "") + Pen.line("M-20,-44 l14,12 l-6,16 M30,-30 l10,10", 6.0, crack if crack != "" else b))

static func pebble(a: String, b: String) -> String:
	return s("M-28,2 C-38,-8 -26,-28 -4,-30 C20,-32 34,-14 28,0 Q0,7 -28,2 Z", a, b, "", Vector2(-5, -8), 9.0) + s("M22,6 C18,-4 28,-14 40,-12 C52,-8 50,6 44,8 Z", a, b, "", Vector2(-3, -5), 8.0)

static func tuft(colour: String, dark: String) -> String:
	return Pen.p("M-24,2 C-30,-14 -38,-24 -48,-30 C-32,-34 -18,-24 -12,-12 C-14,-32 -8,-48 2,-60 C10,-46 12,-28 8,-12 C16,-26 28,-36 44,-38 C34,-26 26,-12 24,2 Z", colour, 8.0) + Pen.line("M-4,-6 C-4,-20 -2,-32 2,-42", 5.0, dark)

static func props() -> Dictionary:
	var out := {}
	# --- the rotwood: nothing here has been alive for a while
	var bark := ["#5c4a43", "#3d302d", "#77625a"]
	var thorn := ["#46523a", "#2f3828", "#65754f"]
	out["tree"] = s("M-22,2 C-14,-30 -20,-58 -26,-84 C-34,-104 -58,-104 -84,-128 L-100,-160 L-90,-166 L-72,-140 L-62,-134 L-66,-176 L-54,-178 L-46,-128 C-34,-120 -24,-116 -18,-120 C-14,-150 -26,-176 -34,-206 L-22,-212 L-6,-176 L4,-214 L16,-212 L8,-164 C6,-146 8,-130 12,-120 C26,-122 38,-136 46,-150 L50,-194 L62,-194 L62,-156 L92,-176 L100,-166 L66,-132 C48,-108 30,-98 24,-76 C20,-46 24,-20 34,2 Q0,12 -22,2 Z", bark[0], bark[1],
		Pen.line("M-8,-20 C-2,-50 -8,-76 -12,-96 M10,-30 C8,-56 10,-80 18,-96", 5.0, bark[1]) + Pen.dot(2, -58, 7, 11, Pen.INK), Vector2(-8, 0)) + Pen.line("M-22,2 l-16,6 M34,2 l18,5", 9.0)
	out["tree_b"] = trunk(12, -64, bark[0], bark[1]) + s("M-70,-62 C-104,-72 -98,-112 -70,-118 C-84,-160 -44,-186 -18,-172 C-10,-212 44,-208 50,-170 C86,-172 100,-126 72,-110 C98,-92 78,-56 46,-66 C28,-46 -8,-50 -20,-64 C-36,-48 -60,-48 -70,-62 Z", "#96342f", "#672226",
		leaves([Vector2(-50, -132), Vector2(-14, -152), Vector2(28, -160), Vector2(-36, -98), Vector2(8, -112), Vector2(46, -122), Vector2(20, -84)], "#bd4a3c"), Vector2(-10, -20))
	out["bush"] = s(cloud(0, -36, 74, 46), thorn[0], thorn[1], leaves([Vector2(-36, -50), Vector2(-4, -62), Vector2(26, -44), Vector2(-14, -30)], thorn[2]), Vector2(-7, -13)) + Pen.line("M-62,-34 l-16,-12 M-30,-70 l-8,-18 M12,-74 l6,-18 M54,-58 l16,-12 M66,-22 l18,-2", 9.0) + Pen.dot(-22, -22, 6, 6, "#c23a34", 5.0) + Pen.dot(30, -26, 6, 6, "#c23a34", 5.0)
	out["bush_b"] = s(cloud(0, -32, 68, 40), "#525a3c", "#383e2a", leaves([Vector2(-30, -44), Vector2(4, -52), Vector2(24, -30)], "#707a52"), Vector2(-7, -12)) + Pen.line("M-56,-32 l-16,-10 M-18,-62 l-6,-16 M30,-58 l10,-16 M62,-26 l16,-6", 9.0)
	out["rock"] = rock("#77747c", "#54515b")
	out["pebble"] = pebble("#77736e", "#57544f")
	out["grave"] = s("M-40,2 L-44,-84 C-42,-122 34,-126 40,-88 L42,2 Q0,9 -40,2 Z", "#8b8890", "#5f5c66", Pen.line("M-16,-88 H16 M0,-100 V-62", 8.0, "#54515b") + Pen.line("M40,-60 L22,-46 L28,-30 L12,-18", 5.0, "#54515b") + Pen.flat("M-60,-14 C-30,-24 -10,-8 20,-18 C36,-22 50,-14 60,-12 V20 H-60 Z", "#465037"), Vector2(-9, -8))
	out["stump"] = s("M-44,-44 C-44,-20 -50,-8 -58,2 Q0,12 58,2 C48,-8 44,-20 44,-44 Z", bark[0], bark[1], Pen.line("M-16,-22 V-6 M20,-26 V-10", 5.0, bark[1])) + Pen.dot(0, -46, 45, 18, "#94745a", W) + Pen.dot(2, -46, 24, 9, "#94745a", 5.0) + Pen.flat("M-34,-48 C-20,-60 14,-58 20,-48 C30,-44 12,-36 2,-40 L0,-22 L-8,-40 C-22,-36 -36,-40 -34,-48 Z", "#8c2726")
	out["pike"] = Pen.group(Pen.tube("M0,4 L3,-128", "#6b5044", 9.0, 9.0) + s("M-34,-120 C-38,-156 -14,-170 6,-168 C32,-166 44,-146 40,-122 C40,-112 34,-108 28,-106 V-96 H-14 V-108 C-26,-108 -32,-112 -34,-120 Z", "#e6dcc0", "#ab9f84", "", Vector2(-6, -7), 9.0) + Pen.dot(-9, -130, 9, 11, Pen.INK) + Pen.dot(20, -130, 9, 11, Pen.INK) + Pen.line("M0,-104 V-96 M14,-104 V-96", 5.0) + Pen.flat("M-6,-94 L-2,-60 L4,-78 L8,-48 L12,-94 Z", "#8c2726"), Vector2.ZERO, 0.0, 0.82)
	out["shroom"] = s("M-12,2 V-30 H12 V2 Z", "#b9ad90", "#8b8069", "", Vector2(-4, 0), 8.0) + s("M-34,-26 C-34,-60 34,-60 34,-26 C18,-18 -18,-18 -34,-26 Z", "#7d5a8c", "#583f66", Pen.dot(-12, -40, 6, 5, "#b9ad90") + Pen.dot(12, -36, 5, 4, "#b9ad90"), Vector2(-4, -6), 8.0) + s("M30,4 V-14 H42 V4 Z", "#b9ad90", "#8b8069", "", Vector2(-3, 0), 7.0) + s("M18,-10 C18,-32 54,-32 54,-10 C44,-6 28,-6 18,-10 Z", "#7d5a8c", "#583f66", "", Vector2(-3, -5), 7.0)
	out["bones_w"] = Pen.tube("M-40,-4 L22,-26", "#cfc4a6", 8.0, 7.0) + Pen.dot(-42, -9, 6, 6, "#cfc4a6", 7.0) + Pen.dot(-38, 2, 6, 6, "#cfc4a6", 7.0) + Pen.dot(20, -33, 6, 6, "#cfc4a6", 7.0) + Pen.dot(26, -22, 6, 6, "#cfc4a6", 7.0) + Pen.tube("M-40,-4 L22,-26", "#cfc4a6", 8.0, 0.0)
	out["tuft"] = tuft("#6b7048", "#8b9060")
	# --- the sands
	var cliff := ["#8a4a3a", "#5f302a", "#a8614a"]
	out["cliff"] = s("M-104,4 L-112,-84 L-92,-134 L-46,-150 L-20,-138 L34,-156 L84,-136 L108,-92 L104,4 Q0,14 -104,4 Z", cliff[0], cliff[1], Pen.flat("M-130,-96 L-88,-104 L-40,-94 L10,-108 L70,-96 L130,-104 V-190 H-130 Z", cliff[2]) + Pen.line("M-110,-84 L-88,-92 L-40,-82 L10,-96 L70,-84 L112,-92", 6.0, cliff[1]) + Pen.line("M-44,-80 V-30 L-60,-8 M30,-92 L36,-46 L22,-26 M76,-82 V-40", 7.0, cliff[1]), Vector2(-12, 0))
	out["cliff_b"] = s("M-76,4 L-84,-54 L-62,-92 L-10,-104 L44,-94 L78,-58 L74,4 Q0,12 -76,4 Z", cliff[0], cliff[1], Pen.flat("M-100,-62 L-50,-70 L6,-62 L54,-72 L100,-60 V-130 H-100 Z", cliff[2]) + Pen.line("M-82,-52 L-50,-60 L6,-52 L54,-62 L80,-54", 6.0, cliff[1]) + Pen.line("M-20,-50 L-26,-18 M38,-58 V-22", 7.0, cliff[1]), Vector2(-10, 0))
	out["cactus"] = s("M-22,2 V-56 C-60,-52 -80,-78 -78,-116 C-76,-134 -50,-134 -50,-116 C-50,-96 -42,-86 -22,-88 V-160 C-22,-196 24,-196 24,-160 V-66 C44,-66 50,-78 50,-98 C52,-116 78,-116 80,-98 C82,-58 60,-34 24,-36 V2 Q0,8 -22,2 Z", "#5f7a48", "#3f5533", Pen.line("M-6,-158 V-140 M8,-118 V-100 M-6,-78 V-60 M8,-40 V-22 M-64,-108 V-92 M64,-94 V-78", 6.0, "#cfc4a0"), Vector2(-9, -2)) + Pen.dot(2, -186, 13, 10, "#c23a34", 8.0)
	out["cactus_b"] = s("M-46,2 C-62,-20 -58,-66 0,-70 C58,-66 62,-20 46,2 Q0,10 -46,2 Z", "#5f7a48", "#3f5533", Pen.line("M-26,-54 C-34,-34 -32,-14 -26,0 M0,-66 V4 M26,-54 C34,-34 32,-14 26,0", 6.0, "#3f5533") + Pen.line("M-13,-44 v8 M13,-34 v8 M-13,-20 v8 M40,-30 v8 M-42,-28 v8", 5.0, "#cfc4a0")) + Pen.p(Pen.star(4, -72, 22, 11, 6), "#c23a34", 7.0) + Pen.dot(4, -72, 6, 6, "#e09a35")
	out["rock_d"] = rock("#8f6450", "#654338")
	out["pebble_d"] = pebble("#94694f", "#6b4839")
	out["skull"] = s("M-46,-24 C-50,-62 -22,-78 6,-76 C38,-74 56,-52 52,-24 C52,-12 44,-6 36,-4 V6 H-20 V-6 C-36,-6 -44,-12 -46,-24 Z", "#ddd0b2", "#a5977b", "", Vector2(-7, -8), 9.0) + Pen.dot(-14, -34, 11, 13, Pen.INK) + Pen.dot(24, -34, 11, 13, Pen.INK) + Pen.line("M-4,-4 V6 M14,-4 V6", 6.0) + Pen.flat("M5,-22 l-6,10 h12 z", Pen.INK) + Pen.tube("M66,0 L104,-18", "#ddd0b2", 7.0, 8.0)
	out["bones"] = Pen.tube("M-50,0 C-58,-30 -46,-54 -26,-62 M-14,2 C-22,-34 -8,-60 12,-66 M22,0 C18,-30 30,-48 50,-52", "#ddd0b2", 9.0, 8.5)
	out["scrub"] = Pen.line("M0,2 L-6,-24 L-34,-44 M-6,-24 L-2,-56 M0,-6 L26,-34 L48,-38 M26,-34 L22,-60 M-20,-34 L-44,-30", 13.0) + Pen.line("M0,2 L-6,-24 L-34,-44 M-6,-24 L-2,-56 M0,-6 L26,-34 L48,-38 M26,-34 L22,-60 M-20,-34 L-44,-30", 5.0, "#6e4a38")
	out["tuft_d"] = tuft("#94683f", "#b98a55")
	# --- the snow
	var pine := func(cap: bool) -> String:
		var a := "#33494d"
		var b := "#223338"
		var tier := func(y: float, w: float, h: float) -> String:
			var d := "M0,%.1f L%.1f,%.1f C%.1f,%.1f %.1f,%.1f %.1f,%.1f C%.1f,%.1f %.1f,%.1f %.1f,%.1f C%.1f,%.1f %.1f,%.1f %.1f,%.1f Z" % [y - h, w, y - 8, w * 0.8, y + 8, w * 0.5, y + 6, w * 0.36, y - 2, w * 0.2, y + 12, -w * 0.2, y + 12, -w * 0.36, y - 2, -w * 0.5, y + 6, -w * 0.8, y + 8, -w, y - 8]
			return s(d, a, b, Pen.flat("M0,%.1f L%.1f,%.1f C%.1f,%.1f %.1f,%.1f %.1f,%.1f C%.1f,%.1f %.1f,%.1f %.1f,%.1f Z" % [y - h - 8, w * 0.72, y - h * 0.30, w * 0.4, y - h * 0.10, w * 0.2, y - h * 0.56, 0, y - h * 0.30, -w * 0.2, y - h * 0.08, -w * 0.4, y - h * 0.50, -w * 0.72, y - h * 0.24], "#c3cedd") if cap else "", Vector2(-9, -8))
		return trunk(11, -30) + tier.call(-28.0, 78.0, 84.0) + tier.call(-82.0, 62.0, 74.0) + tier.call(-134.0, 44.0, 78.0)
	out["pine"] = pine.call(true)
	out["pine_b"] = Pen.group(pine.call(true), Vector2(0, 0), 0.0, 0.78)
	out["mound"] = s("M-104,4 C-116,-24 -92,-52 -62,-50 C-50,-84 6,-92 28,-62 C62,-74 88,-52 84,-34 C108,-30 114,-8 102,4 Q0,14 -104,4 Z", "#c3cedd", "#8896ae", Pen.line("M-60,-46 C-46,-42 -40,-34 -38,-26 M30,-58 C40,-52 44,-44 44,-38", 6.0, "#8896ae"), Vector2(-9, -15))
	out["mound_b"] = s("M-62,4 C-72,-18 -48,-42 -24,-38 C-8,-58 36,-50 40,-28 C62,-28 70,-8 60,4 Q0,11 -62,4 Z", "#c3cedd", "#8896ae", "", Vector2(-7, -12))
	out["ice"] = s("M-52,2 L-66,-52 L-40,-70 L-22,-30 L-18,-112 L14,-140 L34,-104 L30,-40 L50,-76 L72,-54 L54,2 Q0,10 -52,2 Z", "#8fc3da", "#5a8ba8", Pen.flat("M-14,-108 L10,-130 L6,-20 L-8,0 Z M-60,-50 L-44,-62 L-34,-10 Z", "#c8e6ee") + Pen.line("M14,-132 L10,-10 M52,-68 L42,-8", 5.0, "#5a8ba8"), Vector2(-9, 0))
	out["rock_s"] = rock("#5d667a", "#424a5e", "", "#c3cedd")
	out["pebble_s"] = pebble("#59647a", "#444e63")
	# Somebody fought here once, and this is all that is left of them.
	out["relic"] = s("M-9,4 V-118 H9 V4 Z", "#9aa3b2", "#646c7e", "", Vector2(-4, 0), 9.0) + s("M-40,-128 H40 V-114 H-40 Z", "#7a5c3c", "#543d28", "", Vector2(-3, -4), 9.0) + s("M-7,-168 H7 V-126 H-7 Z", "#6b3330", "#4a2224", "", Vector2(-3, 0), 9.0) + Pen.group(s("M-38,0 C-44,-50 -22,-72 4,-70 C34,-68 46,-44 40,0 L22,4 L18,-24 H-14 L-18,4 Z", "#7d8595", "#535a6b", Pen.line("M2,-70 V-26", 6.0, "#535a6b") + Pen.line("M-30,-24 H34", 7.0), Vector2(-7, -8), 10.0), Vector2(4, -140), 14.0, 0.9) + s("M-52,6 C-58,-14 -36,-26 -14,-22 C4,-34 34,-30 38,-16 C56,-14 60,0 50,6 Q0,12 -52,6 Z", "#c3cedd", "#8896ae", "", Vector2(-6, -8))
	out["tuft_s"] = tuft("#8a98b0", "#b4c0d2")
	# --- the mountain
	var dark := ["#40343b", "#281f26", "#5a4a53"]
	out["spire"] = s("M-72,4 L-86,-48 L-58,-104 L-44,-96 L-30,-170 L2,-198 L26,-160 L30,-104 L56,-128 L78,-84 L74,4 Q0,14 -72,4 Z", dark[0], dark[1], Pen.flat("M-28,-166 L2,-196 L2,-120 L-18,-96 Z M-80,-48 L-58,-100 L-50,-52 L-66,-30 Z", dark[2]) + Pen.line("M2,-190 V-110 L-14,-70 M52,-118 L46,-60 M-50,-84 L-46,-40", 6.0, dark[1]), Vector2(-11, 0))
	out["spire_b"] = s("M-62,4 L-72,-40 L-44,-84 L-8,-100 L30,-80 L62,-48 L60,4 Q0,12 -62,4 Z", dark[0], dark[1], Pen.flat("M-66,-40 L-42,-80 L-8,-96 L-18,-56 L-44,-34 Z", dark[2]) + Pen.line("M-8,-92 L-18,-52 L-2,-24 M34,-72 L30,-40", 6.0, dark[1]), Vector2(-10, 0))
	out["vent"] = s("M-66,4 C-62,-30 -44,-46 -34,-66 H32 C42,-46 60,-28 66,4 Q0,12 -66,4 Z", dark[0], dark[1], Pen.line("M-20,-60 L-28,-34 L-14,-20 L-22,4 M24,-56 L30,-26 L20,-4", 10.0, "#f2632a") + Pen.line("M-20,-60 L-28,-34 L-14,-20 L-22,4 M24,-56 L30,-26 L20,-4", 4.0, "#ffb545")) + Pen.dot(0, -67, 34, 13, "#f2632a", W) + Pen.dot(0, -66, 20, 6, "#ffb545")
	out["rock_v"] = rock(dark[0], dark[1], "#f2632a")
	out["pebble_v"] = pebble(dark[0], dark[1])
	out["snag"] = s("M-16,2 C-10,-40 -16,-70 -18,-94 L-56,-128 L-50,-138 L-16,-116 L-20,-176 L-6,-178 L4,-116 L40,-150 L48,-140 L14,-88 C12,-60 14,-30 24,2 Q0,8 -16,2 Z", "#362a2f", "#231a1f", "", Vector2(-7, 0))
	out["tuft_v"] = tuft("#6b3d3a", "#94504a")
	return out

# Scenery is shown bigger than the slimes are, so its lines are drawn finer: on
# screen every outline in the game is the same width.
const LINE := 0.66

static func thin(svg: String) -> String:
	var find := RegEx.create_from_string("stroke-width='([0-9.]+)'")
	var out := ""
	var from := 0
	for hit in find.search_all(svg):
		out += svg.substr(from, hit.get_start() - from) + "stroke-width='%.2f'" % (hit.get_string(1).to_float() * LINE)
		from = hit.get_end()
	return out + svg.substr(from)

# Ink is for things that matter. Grass and pebbles are outlined in a darker shade
# of the ground they grow in, so a field of them stays a floor.
const SOFT := {
	"2f321f": ["tuft", "pebble", "shroom", "bones_w"], "42291f": ["tuft_d", "pebble_d", "scrub", "skull", "bones"],
	"343e54": ["tuft_s", "pebble_s"], "21171b": ["tuft_v", "pebble_v"],
}

static func soften(id: String, svg: String) -> String:
	for tone in SOFT:
		if id in SOFT[tone]: return svg.replacen(Pen.INK, "#" + tone)
	return svg

func _init() -> void:
	var all := props()
	for id in all: Pen.save("props/" + id, Pen.framed(soften(id, thin(all[id])), FRAME.x, FRAME.y, FRAME.z, FRAME.z), PIXELS, FRAME.z)
	print("drew %d props" % all.size())
	quit()
