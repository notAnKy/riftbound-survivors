extends SceneTree

# Every creature in the game, drawn as layered SVG and rasterised to PNG.
#
#   godot --headless --path . --script res://tests/draw_actors.gd
#
# An actor is TWO textures, not one: the body, and the face that rides on it.
# ActorRig slides the face toward whatever the actor is looking at and squeezes
# it shut to blink, which buys a head that appears to turn without a single
# animation frame. Feet are a third, shared texture tinted per actor.
#
# The style: a heavy violet-black outline, a three stop gradient lit from the
# upper left, a cel shadow and a rim light cut out of the body's own outline,
# and one big feature that changes the SILHOUETTE. In a crowd of sixty the
# outline is all the eye gets, so nothing here is told apart by colour alone.
#
# Origin is the middle of the canvas; the ground is y = +86. SVG attributes are
# single-quoted, which is valid XML and keeps the strings free of escapes.

const SIZE := 256
const VIEW := "-128 -128 256 256"
const INK := "#1b1029"
const GROUND := 84.0

# --- shape helpers -----------------------------------------------------------

# A pear: `wt` pushes the shoulders out, `wb` the hips.
static func blob(wt: float, wb: float, top: float, base: float = GROUND) -> String:
	var h := base - top
	var wide := maxf(wt, wb) * 1.03
	return ("M0,%.1f C%.1f,%.1f %.1f,%.1f %.1f,%.1f C%.1f,%.1f %.1f,%.1f 0,%.1f"
		+ " C%.1f,%.1f %.1f,%.1f %.1f,%.1f C%.1f,%.1f %.1f,%.1f 0,%.1f Z") % [
		top, wt * 1.05, top, wide, top + h * 0.34, wb, base - h * 0.27,
		wb * 1.05, base - h * 0.06, wb * 0.70, base, base,
		-wb * 0.70, base, -wb * 1.05, base - h * 0.06, -wb, base - h * 0.27,
		-wide, top + h * 0.34, -wt * 1.05, top, top]

static func p(d: String, fill: String, w: float = 7.0, extra: String = "") -> String:
	return "<path d='%s' fill='%s' stroke='%s' stroke-width='%.1f' stroke-linejoin='round' stroke-linecap='round' %s/>" % [d, fill, INK, w, extra]

static func flat(d: String, fill: String, opacity: float = 1.0) -> String:
	return "<path d='%s' fill='%s' opacity='%.2f'/>" % [d, fill, opacity]

static func line(d: String, colour: String, w: float, opacity: float = 1.0) -> String:
	return "<path d='%s' fill='none' stroke='%s' stroke-width='%.1f' stroke-linecap='round' stroke-linejoin='round' opacity='%.2f'/>" % [d, colour, w, opacity]

static func dot(x: float, y: float, rx: float, ry: float, fill: String, w: float = 0.0, opacity: float = 1.0) -> String:
	var s := "<ellipse cx='%.1f' cy='%.1f' rx='%.1f' ry='%.1f' fill='%s' opacity='%.2f'" % [x, y, rx, ry, fill, opacity]
	if w > 0.0: s += " stroke='%s' stroke-width='%.1f'" % [INK, w]
	return s + "/>"

static func mirror(s: String) -> String:
	return s + "<g transform='scale(-1,1)'>" + s + "</g>"

static func grad(id: String, light: String, mid: String, dark: String) -> String:
	return ("<radialGradient id='%s' cx='-34' cy='-46' r='168' gradientUnits='userSpaceOnUse'>"
		+ "<stop offset='0' stop-color='%s'/><stop offset='0.42' stop-color='%s'/>"
		+ "<stop offset='1' stop-color='%s'/></radialGradient>") % [id, light, mid, dark]

static func glow(id: String, x: float, y: float, r: float, inner: String, outer: String) -> String:
	return ("<radialGradient id='%s' cx='%.1f' cy='%.1f' r='%.1f' gradientUnits='userSpaceOnUse'>"
		+ "<stop offset='0' stop-color='%s'/><stop offset='1' stop-color='%s'/></radialGradient>") % [id, x, y, r, inner, outer]

static func svg_doc(content: String) -> String:
	return "<svg xmlns='http://www.w3.org/2000/svg' viewBox='%s' width='256' height='256'>%s</svg>" % [VIEW, content]

# The body. `inside` is clipped to the outline (stripes, bellies, spots), `under`
# goes behind it (horns, cloaks, tails) and `over` in front (hats, plates).
static func body(shape: String, c: Array, under: String = "", inside: String = "", over: String = "", defs: String = "") -> String:
	var hole := "M-300,-300 H300 V300 H-300 Z " + shape
	return svg_doc("<defs>" + grad("g", c[0], c[1], c[2])
		+ "<clipPath id='c'><path d='" + shape + "'/></clipPath>" + defs + "</defs>"
		+ under
		+ "<path d='" + shape + "' fill='url(#g)' stroke='" + INK + "' stroke-width='11' stroke-linejoin='round'/>"
		+ "<g clip-path='url(#c)'>" + inside
		+ "<path d='" + hole + "' transform='translate(-13,-17)' fill='" + c[2] + "' fill-rule='evenodd' opacity='0.62'/>"
		+ "<path d='" + hole + "' transform='translate(7,9)' fill='#ffffff' fill-rule='evenodd' opacity='0.36'/>"
		+ "</g>"
		+ "<path d='" + shape + "' fill='none' stroke='" + INK + "' stroke-width='7' stroke-linejoin='round'/>"
		+ over)

static func shine(x: float, y: float, s: float = 1.0) -> String:
	return ("<g transform='translate(%.1f %.1f) rotate(-32) scale(%.2f)'>" % [x, y, s]
		+ "<ellipse cx='0' cy='0' rx='15' ry='8' fill='#ffffff' opacity='0.85'/>"
		+ "<ellipse cx='-20' cy='5' rx='4.5' ry='3.6' fill='#ffffff' opacity='0.7'/></g>")

# --- faces -------------------------------------------------------------------

# Heroes get big white eyes with a pupil: the only actors on screen that do, so
# the player can always find themselves.
static func hero_face(y: float = 8.0, spread: float = 21.0, iris: String = "#1b1029", mouth: String = "smile", s: float = 1.0) -> String:
	var out := ""
	for side in [-1.0, 1.0]:
		var x: float = side * spread + 5.0
		out += dot(x, y, 13.5 * s, 17.0 * s, "#ffffff", 5.0)
		out += dot(x + 3.0, y + 2.0, 7.6 * s, 10.5 * s, iris)
		out += dot(x + 0.4, y - 3.4, 3.3 * s, 4.0 * s, "#ffffff")
	match mouth:
		"smile": out += line("M-4,%.1f Q5,%.1f 14,%.1f" % [y + 25.0, y + 33.0, y + 25.0], INK, 5.0)
		"grin": out += p("M-9,%.1f H19 Q17,%.1f 5,%.1f Q-7,%.1f -9,%.1f Z" % [y + 24.0, y + 40.0, y + 40.0, y + 40.0, y + 24.0], "#ffffff", 4.5)
		"flat": out += line("M-3,%.1f H13" % (y + 27.0), INK, 5.0)
	out += dot(-spread - 13.0, y + 20.0, 7.0, 4.4, "#ff6b8a", 0.0, 0.45) + dot(spread + 23.0, y + 20.0, 7.0, 4.4, "#ff6b8a", 0.0, 0.45)
	return svg_doc(out)

# A burning slit. `tilt` pushes the inner corner down, which is all anger is.
static func slit(x: float, y: float, w: float, h: float, tilt: float, side: float, colour: String, core: String) -> String:
	var d := "M%.1f,%.1f Q%.1f,%.1f %.1f,%.1f Q%.1f,%.1f %.1f,%.1f Z" % [
		x - side * w, y + tilt, x, y - h * 0.7, x + side * w, y - tilt, x + side * w * 0.3, y + h * 1.3, x - side * w, y + tilt]
	return p(d, colour, 5.0) + dot(x + side * 1.5, y + 1.5, w * 0.34, h * 0.42, core)

static func evil_face(y: float, spread: float, w: float, h: float, tilt: float, colour: String, core: String, mouth: String = "") -> String:
	return svg_doc(slit(5.0 - spread, y, w, h, tilt, -1.0, colour, core)
		+ slit(5.0 + spread, y, w, h, tilt, 1.0, colour, core) + mouth)

static func teeth(x0: float, x1: float, y: float, count: int, up: float, w: float = 4.0) -> String:
	var d := "M%.1f,%.1f" % [x0, y]
	var gap := (x1 - x0) / float(count)
	for i in range(count):
		d += " L%.1f,%.1f L%.1f,%.1f" % [x0 + gap * (float(i) + 0.5), y + up, x0 + gap * float(i + 1), y]
	return p(d + " Z", "#fff6e0", w)

static func maw(x0: float, x1: float, y: float, depth: float, count: int) -> String:
	var mid := (x0 + x1) * 0.5
	return (p("M%.1f,%.1f Q%.1f,%.1f %.1f,%.1f Q%.1f,%.1f %.1f,%.1f Z" % [x0, y, mid, y - 5.0, x1, y, mid, y + depth * 2.0, x0, y], "#4a0f2e", 5.0)
		+ teeth(x0 + 3.0, x1 - 3.0, y, count, depth * 0.55, 3.0))

# --- the cast ----------------------------------------------------------------

static func heroes() -> Dictionary:
	var out := {}
	# Runner: flight goggles and a wind-blown crest.
	out["char_runner"] = [body(blob(60, 66, -58), ["#b6fff2", "#35dcc6", "#0f7f92"],
		p("M-8,-52 C-30,-74 -62,-78 -88,-66 C-74,-62 -66,-56 -62,-48 C-76,-50 -86,-46 -94,-38 C-66,-40 -40,-34 -14,-30 Z", "#ff8a3d"),
		flat("M-90,-38 H90 V-19 H-90 Z", "#4a2b52") + dot(6, 74, 40, 22, "#d9fff7", 0.0, 0.55),
		dot(-19, -29, 20, 17, "#ffb03b", 6.5) + dot(27, -29, 20, 17, "#ffb03b", 6.5)
		+ flat("M-31,-33 Q-24,-43 -13,-41 L-27,-20 Z", "#ffffff", 0.75) + flat("M15,-33 Q22,-43 33,-41 L19,-20 Z", "#ffffff", 0.75)),
		hero_face(14, 21, "#0b4a5e", "smile")]
	# Warden: a hat far too large for it.
	out["char_warden"] = [body(blob(56, 62, -46), ["#e9d5ff", "#a873f5", "#4f2aa8"],
		"", dot(6, 76, 38, 20, "#f3e8ff", 0.0, 0.5),
		p("M-88,-28 C-60,-44 60,-44 92,-28 C96,-14 60,-8 0,-8 C-60,-8 -94,-14 -88,-28 Z", "#4527a0")
		+ p("M-54,-30 C-42,-66 -26,-92 -2,-110 C18,-124 44,-118 60,-100 C44,-102 34,-96 32,-84 C38,-66 48,-50 56,-30 C24,-22 -24,-22 -54,-30 Z", "#5e35c9")
		+ flat("M-50,-39 C-24,-31 26,-31 53,-39 L57,-27 C26,-18 -26,-18 -55,-27 Z", "#ffc93c")
		+ flat("M-40,-52 C-32,-74 -18,-92 0,-104 C-10,-84 -16,-66 -18,-46 Z", "#9b78f0", 0.6)
		+ p("M6,-84 l5.6,11 12,1.8 -8.7,8.6 2,12 -10.9,-5.7 -10.8,5.7 2,-12 -8.7,-8.6 12,-1.8 Z", "#ffe066", 4.5)),
		hero_face(20, 20, "#4a1a8a", "smile")]
	# Revenant: a knight whose helmet no longer fits.
	out["char_revenant"] = [body(blob(63, 68, -52), ["#ffd9b8", "#ff8f57", "#a93a35"],
		p("M-2,-74 C-12,-104 -44,-116 -76,-100 C-64,-92 -60,-84 -62,-72 C-74,-72 -82,-66 -86,-54 C-60,-60 -34,-60 -6,-52 Z", "#e03156"),
		dot(6, 78, 40, 20, "#ffe9d6", 0.0, 0.45),
		p("M-71,14 C-76,-36 -50,-74 2,-74 C54,-74 78,-36 73,14 L56,18 C58,2 50,-8 36,-9 L-26,-9 C-42,-8 -50,2 -50,18 Z", "#8d99b5")
		+ flat("M-60,4 C-62,-32 -42,-62 -4,-66 C-26,-48 -38,-24 -40,-4 Z", "#dfe7f7", 0.75)
		+ p("M-7,-78 H13 V-8 H-7 Z", "#5d6886", 5.5)
		+ dot(-56, 0, 4.5, 4.5, "#39415c") + dot(59, 0, 4.5, 4.5, "#39415c")),
		hero_face(16, 20, "#7a1f1f", "flat")]
	# Dancer: ribbon headband and a topknot.
	out["char_dancer"] = [body(blob(56, 58, -56), ["#ffe0ec", "#ff7fa8", "#b32a6b"],
		dot(-6, -72, 20, 17, "#5b1a4d", 7.0)
		+ p("M-54,-24 C-78,-30 -98,-22 -118,-34 C-114,-18 -106,-10 -96,-8 C-106,-4 -112,4 -114,14 C-94,8 -74,4 -52,-8 Z", "#e8213f"),
		flat("M-90,-32 H90 V-13 H-90 Z", "#e8213f") + flat("M-90,-32 H90 V-27 H-90 Z", "#ff7a85", 0.8) + dot(6, 76, 34, 18, "#fff0f6", 0.0, 0.5),
		p("M-8,-36 H20 V-9 H-8 Z", "#ffd34d", 5.0) + shine(-28, -44, 0.6)),
		hero_face(17, 20, "#6d1040", "grin")]
	# Siege: a mortar with feet.
	out["char_siege"] = [body(blob(78, 82, -34), ["#fff1b8", "#ffc93c", "#b3660f"],
		p("M-24,-36 L-32,-104 H36 L28,-36 Z", "#5d6886") + p("M-42,-118 H46 V-96 H-42 Z", "#8d99b5")
		+ flat("M-20,-92 L-14,-44 H-4 L-8,-92 Z", "#c9d4ec", 0.7) + dot(2, -108, 24, 5, "#1b1029"),
		flat("M-100,42 H100 V96 H-100 Z", "#8d99b5") + flat("M-100,42 H100 V49 H-100 Z", "#dfe7f7", 0.8),
		line("M-80,42 C-40,50 40,50 82,42", INK, 6.0)
		+ dot(-52, 62, 5, 5, INK) + dot(-18, 66, 5, 5, INK) + dot(20, 66, 5, 5, INK) + dot(55, 62, 5, 5, INK)),
		hero_face(4, 26, "#6b3a08", "flat")]
	# Scavenger: battered topper, bulging pack.
	out["char_scav"] = [body(blob(56, 61, -46), ["#e2ffe4", "#7fe08a", "#22805a"],
		p("M-44,-20 C-84,-34 -110,-4 -104,32 C-100,62 -70,70 -40,62 Z", "#9a5b34") + line("M-90,-2 C-76,-10 -60,-10 -48,-4", INK, 6.0)
		+ p("M-98,16 H-62 V40 H-98 Z", "#c98448", 5.0),
		dot(6, 76, 36, 18, "#f0fff2", 0.0, 0.5),
		p("M-42,-32 L-48,-92 C-20,-104 26,-104 52,-90 L46,-32 Z", "#6b3f2a")
		+ flat("M-34,-40 L-39,-86 C-32,-90 -24,-92 -16,-93 L-14,-40 Z", "#a96f49", 0.7)
		+ flat("M-44,-52 C-16,-46 24,-46 48,-52 L47,-36 C20,-32 -20,-32 -43,-36 Z", "#ff7a3d")
		+ p("M-70,-34 C-36,-24 40,-24 76,-34 C74,-20 40,-13 2,-13 C-36,-13 -68,-20 -70,-34 Z", "#8a5236")),
		hero_face(17, 20, "#174f38", "grin").replace("</svg>",
			"<circle cx='25' cy='17' r='21' fill='none' stroke='#1b1029' stroke-width='9'/><circle cx='25' cy='17' r='21' fill='none' stroke='#ffd34d' stroke-width='4.5'/></svg>")]
	return out

static func horn_r(d: String, fill: String = "#fff1d0") -> String:
	return p(d, fill, 7.0)

static func enemies() -> Dictionary:
	var out := {}
	# Husk: a cracked skull cap on something that should be dead.
	out["e_husk"] = [body(blob(60, 62, -52), ["#d6ff9e", "#79d14c", "#23713f"],
		"", dot(-34, 46, 13, 9, "#2f8a45", 0.0, 0.7) + dot(38, 58, 10, 7, "#2f8a45", 0.0, 0.7) + dot(44, 2, 7, 5, "#2f8a45", 0.0, 0.6),
		p("M-58,-12 C-62,-52 -34,-74 2,-74 C40,-74 62,-52 60,-12 L42,-24 L28,-8 L10,-24 L-10,-7 L-26,-24 L-42,-9 Z", "#f3ead2")
		+ flat("M-48,-28 C-46,-50 -28,-64 -4,-66 C-22,-52 -30,-40 -31,-24 L-41,-16 Z", "#ffffff", 0.8)
		+ line("M22,-72 L14,-54 L27,-46 L20,-32", INK, 4.5)),
		svg_doc(dot(-17, 17, 15, 16, INK) + dot(27, 15, 11, 12, INK) + dot(-15, 18, 7, 8, "#ffe14d") + dot(28, 16, 5, 6, "#ffe14d")
			+ maw(-16, 30, 40, 9, 4))]
	# Runner: low, lean, all fins.
	var dart := "M70,10 C66,-26 34,-42 -4,-38 C-46,-34 -76,-8 -84,34 C-88,62 -66,84 -10,84 C46,84 74,60 70,10 Z"
	out["e_runner"] = [body(dart, ["#c9f4ff", "#3fb4ff", "#1c4bb0"],
		p("M-8,-30 C-24,-66 -58,-84 -96,-84 C-78,-66 -68,-48 -64,-22 Z", "#2a6fe0")
		+ p("M-58,-10 C-84,-26 -106,-26 -124,-16 C-104,-6 -92,8 -84,28 Z", "#2a6fe0")
		+ p("M-70,34 C-92,30 -108,36 -120,50 C-100,50 -88,58 -76,70 Z", "#2a6fe0"),
		flat("M80,46 C40,66 -30,70 -90,52 V100 H80 Z", "#e4fbff", 0.75)
		+ line("M-36,-20 C-44,0 -46,22 -42,42", "#1c4bb0", 6.0, 0.6) + line("M-58,-4 C-64,14 -64,30 -60,44", "#1c4bb0", 6.0, 0.6),
		shine(8, -20, 0.8)),
		evil_face(10, 18, 14, 11, 6, "#fff36b", "#ff5a1f", maw(-14, 42, 34, 8, 6))]
	# Gunner: a walking turret.
	out["e_gunner"] = [body(blob(68, 60, -44), ["#eef3ff", "#9aa7c7", "#47507a"],
		line("M-30,-40 L-44,-84", INK, 11.0) + line("M-30,-40 L-44,-84", "#8d99b5", 4.0) + dot(-45, -88, 10, 10, "#ff4d5e", 6.0),
		flat("M-90,48 H90 V96 H-90 Z", "#5d6886") + line("M-90,48 H90", INK, 6.0)
		+ flat("M-70,60 l14,-12 h14 l-28,28 Z M-30,74 l26,-26 h14 l-34,34 Z M10,82 l34,-34 h14 l-40,40 Z", "#ffc93c", 0.9),
		p("M-62,-12 C-34,-26 40,-26 66,-12 L64,14 C38,24 -34,24 -60,14 Z", "#241636", 6.0)
		+ dot(-50, 32, 4, 4, INK) + dot(54, 32, 4, 4, INK) + shine(-26, -32, 0.7)),
		svg_doc(dot(6, 0, 19, 13, "#ff2f4f", 4.0) + dot(6, 0, 9, 7, "#ffd9a0")
			+ p("M-6,26 H58 V48 H-6 Z", "#39415c", 6.0) + p("M54,20 H72 V54 H54 Z", "#5d6886", 6.0) + dot(63, 37, 4, 9, "#1b1029"))]
	# Brute: horns wider than most things are tall.
	out["e_brute"] = [body(blob(86, 90, -46), ["#ffe0a3", "#ff9838", "#a63c1c"],
		mirror(horn_r("M58,-26 C86,-32 104,-54 104,-92 C124,-60 120,-10 76,12 Z") + line("M100,-54 L111,-50 M90,-34 L104,-24", "#d3a878", 5.0)),
		dot(4, 72, 56, 30, "#ffd9a8", 0.0, 0.8) + line("M-72,-6 L-50,4 M-78,12 L-56,18", "#a63c1c", 7.0, 0.7) + line("M74,-6 L52,4 M80,12 L58,18", "#a63c1c", 7.0, 0.7),
		p("M-56,-30 C-24,-50 28,-50 58,-30 L44,-14 C24,-22 -20,-22 -42,-14 Z", "#7a2a1c", 6.0)
		+ mirror(flat("M20,-34 l8,-14 8,14 Z", "#ffe9c9"))),
		evil_face(8, 26, 17, 11, 8, "#ffffff", "#e0242f",
			p("M-34,38 C-10,28 22,28 46,38 C40,60 -26,60 -34,38 Z", "#4a0f2e", 5.0)
			+ p("M-28,42 L-22,16 L-12,40 Z", "#fff6e0", 4.5) + p("M40,42 L34,16 L24,40 Z", "#fff6e0", 4.5) + teeth(-10, 22, 39, 4, 8, 3.0))]
	# Marauder: iron bucket, a slit, and spikes.
	out["e_marauder"] = [body(blob(60, 66, -48), ["#e3c9ff", "#8f5bd0", "#3e2179"],
		mirror(p("M46,-16 L92,-34 L62,14 Z", "#c3cde4")) + p("M-14,-62 L2,-108 L18,-62 Z", "#c3cde4"),
		flat("M-90,56 H90 V70 H-90 Z", "#3a2230") + p("M-14,52 H20 V76 H-14 Z", "#ffc93c", 5.0),
		p("M-66,24 C-72,-38 -46,-72 2,-72 C50,-72 76,-38 70,24 C36,36 -32,36 -66,24 Z", "#6b7694")
		+ flat("M-54,12 C-56,-28 -38,-56 -6,-62 C-24,-42 -32,-18 -32,14 Z", "#c9d4ec", 0.75)
		+ p("M-48,-12 C-22,-22 28,-22 54,-12 L50,8 C28,0 -22,0 -46,8 Z", "#1b1029", 4.0)
		+ line("M2,8 V30 M-14,10 V29 M18,10 V29", INK, 5.0) + dot(-52, 18, 4, 4, INK) + dot(57, 18, 4, 4, INK)),
		svg_doc(p("M-28,-9 L-6,-3 L-10,2 L-30,-1 Z", "#ff3b57", 0.1) + p("M40,-9 L18,-3 L22,2 L42,-1 Z", "#ff3b57", 0.1))]
	# Warden: an empty hood that floats.
	var cloak := "M2,-78 C52,-78 74,-34 76,8 C78,42 84,64 92,82 C76,72 68,78 60,90 C48,76 38,78 28,92 C16,78 4,78 -8,92 C-18,78 -30,76 -42,90 C-50,78 -60,72 -88,82 C-76,62 -72,42 -72,8 C-70,-34 -48,-78 2,-78 Z"
	out["e_warden"] = [body(cloak, ["#a8fff0", "#23b59b", "#0a4d5c"],
		p("M-10,-70 C-24,-92 -44,-104 -70,-100 C-54,-88 -46,-76 -42,-60 Z", "#1c9484"),
		line("M-50,30 C-54,50 -58,62 -66,80 M-22,46 C-22,62 -26,74 -28,86 M22,46 C24,62 24,74 26,86 M54,30 C58,50 60,62 70,80", "#0a4d5c", 6.0, 0.7),
		p("M4,-52 C40,-52 54,-22 50,4 C46,28 28,36 4,36 C-20,36 -40,28 -42,4 C-46,-22 -32,-52 4,-52 Z", "#140a24", 6.0)
		+ p("M-14,40 L4,34 L22,40 L4,60 Z", "#ffd34d", 5.0) + dot(4, 47, 5, 5, "#ff4d5e")),
		svg_doc(dot(-13, -8, 9, 14, "#8affe8") + dot(23, -8, 9, 14, "#8affe8") + dot(-13, -8, 4, 7, "#ffffff") + dot(23, -8, 4, 7, "#ffffff"))]
	# Splitter: two things that have not finished becoming two things.
	var twin := "M0,-22 C-10,-54 -38,-66 -60,-54 C-90,-40 -98,6 -88,44 C-82,72 -56,84 -26,82 C-14,81 -6,76 0,70 C6,76 14,81 26,82 C56,84 82,72 88,44 C98,6 90,-40 60,-54 C38,-66 10,-54 0,-22 Z"
	out["e_splitter"] = [body(twin, ["#f2ffb3", "#b5e12e", "#4c8a1c"],
		"", line("M0,-22 C-9,0 9,20 -4,44 C-6,56 2,62 0,72", "#2f5f16", 9.0) + line("M0,-22 C-9,0 9,20 -4,44 C-6,56 2,62 0,72", "#eaff7a", 3.0)
		+ dot(-64, 52, 10, 7, "#6fa81e", 0.0, 0.7) + dot(66, 54, 12, 8, "#6fa81e", 0.0, 0.7) + dot(-70, -14, 7, 6, "#6fa81e", 0.0, 0.6),
		shine(-58, -32, 0.9) + shine(44, -34, 0.6)),
		svg_doc(dot(-46, 4, 13, 15, "#ffffff", 5.0) + dot(-42, 6, 5.5, 7, INK) + dot(44, 0, 17, 19, "#ffffff", 5.0) + dot(49, 3, 7, 9, INK)
			+ line("M-60,34 Q-46,26 -32,34", INK, 5.5) + maw(26, 64, 32, 8, 4))]
	# Bloater: overfull, and it knows it.
	out["e_bloater"] = [body(blob(84, 84, -58), ["#ffd0c2", "#ff5f5f", "#96183f"],
		line("M10,-56 C10,-82 34,-78 32,-102", INK, 14.0) + line("M10,-56 C10,-82 34,-78 32,-102", "#c98448", 6.0),
		dot(-48, 20, 19, 17, "url(#a)", 5.0) + dot(56, -6, 15, 14, "url(#b)", 5.0) + dot(50, 54, 21, 17, "url(#d)", 5.0) + dot(-34, 66, 13, 11, "url(#e)", 4.5)
		+ line("M-70,-20 C-58,-14 -54,-6 -52,2 M34,34 C26,30 20,34 14,42", "#96183f", 5.0, 0.7),
		p("M32,-122 L38,-108 L54,-112 L44,-99 L56,-88 L40,-89 L34,-75 L27,-89 L11,-88 L22,-100 L12,-112 L27,-108 Z", "#ffd34d", 5.0) + dot(33, -99, 7, 7, "#fffbe0") + shine(-34, -36, 1.0),
		glow("a", -52, 14, 24, "#fff7a8", "#ff9a1f") + glow("b", 52, -10, 20, "#fff7a8", "#ff9a1f") + glow("d", 46, 48, 26, "#fff7a8", "#ff9a1f") + glow("e", -38, 62, 17, "#fff7a8", "#ff9a1f")),
		svg_doc(line("M-28,-14 L-8,-2 L-28,8 M38,-14 L18,-2 L38,8", INK, 7.5) + p("M-12,24 Q5,16 22,24 Q24,38 5,40 Q-14,38 -12,24 Z", "#4a0f2e", 5.0) + p("M-2,33 Q5,29 13,33 Q14,50 5,50 Q-3,50 -2,33 Z", "#ff8fa8", 4.0))]
	# Charger: a battering ram that grew legs.
	var ram := "M78,20 C80,-24 48,-48 4,-48 C-46,-48 -86,-22 -90,28 C-92,64 -64,84 -8,84 C48,84 76,66 78,20 Z"
	out["e_charger"] = [body(ram, ["#fff5b0", "#f2b81f", "#9c5410"],
		p("M-40,-40 L-52,-76 L-20,-46 Z M-68,-18 L-96,-42 L-56,-34 Z M-86,14 L-122,4 L-84,-10 Z", "#c97a1a"),
		flat("M-100,58 C-40,72 50,70 90,48 V100 H-100 Z", "#ffe9b0", 0.7)
		+ line("M-30,-44 C-44,-14 -46,20 -38,52 M-60,-34 C-72,-6 -74,22 -66,46", "#9c5410", 7.0, 0.55),
		p("M18,-48 C46,-52 74,-34 80,-6 C66,-14 40,-18 14,-14 Z", "#8d99b5", 6.0)
		+ p("M50,-34 C78,-46 104,-74 112,-108 C126,-66 116,-22 78,-2 Z", "#fff6e0", 7.0) + line("M96,-66 L108,-60 M84,-46 L98,-36", "#d3a878", 5.0)),
		evil_face(12, 20, 13, 10, 7, "#ffffff", "#e0242f", line("M56,38 q12,-2 18,-10 M56,48 q14,2 22,-2", INK, 5.0) + line("M4,46 Q20,38 38,46", INK, 6.0))]
	# Spitter: a throat with an animal around it.
	out["e_spitter"] = [body(blob(56, 74, -50), ["#ffd6ff", "#e05bd6", "#7a1c8f"],
		mirror(p("M34,-34 C48,-66 70,-78 92,-74 C80,-60 74,-40 66,-18 Z", "#b53bb8")),
		dot(4, 58, 50, 32, "#c8ff5a", 0.0, 0.9) + dot(-14, 58, 8, 7, "#f2ffc2") + dot(18, 68, 6, 5, "#f2ffc2") + dot(24, 48, 5, 4, "#f2ffc2"),
		line("M-46,50 C-30,32 38,32 54,50", INK, 5.0, 0.5) + shine(-24, -30, 0.8)),
		svg_doc(dot(-14, -10, 9, 11, "#f7ff8a", 5.0) + dot(24, -10, 9, 11, "#f7ff8a", 5.0) + dot(-13, -9, 3, 8, INK) + dot(25, -9, 3, 8, INK)
			+ dot(8, 24, 20, 16, "#3a0a40", 6.0) + dot(8, 30, 12, 7, "#c8ff5a"))]
	# Mender: a lantern that keeps the others standing.
	out["e_mender"] = [body(blob(50, 46, -62, 70), ["#ffffff", "#ffe08a", "#c07a1c"],
		mirror(p("M34,-10 C66,-46 98,-48 116,-34 C104,-22 96,4 62,20 Z", "#fff6d8") + line("M56,2 C74,-14 90,-24 104,-28", "#e0b050", 5.0))
		+ "<circle cx='2' cy='-84' r='24' fill='none' stroke='#1b1029' stroke-width='14'/><circle cx='2' cy='-84' r='24' fill='none' stroke='#ffd34d' stroke-width='6'/>",
		dot(4, 40, 30, 26, "url(#a)"), p("M-8,26 H16 V36 H26 V54 H16 V64 H-8 V54 H-18 V36 H-8 Z", "#ff5f7a", 5.0) + shine(-20, -42, 0.7),
		glow("a", 4, 42, 32, "#ffffff", "#ffd34d")),
		svg_doc(line("M-24,-8 Q-15,-18 -6,-8 M16,-8 Q25,-18 34,-8", INK, 6.0))]
	return out

static func bosses() -> Dictionary:
	var out := {}
	# Riftlord: crown, four eyes, and a mouth it could walk into.
	out["e_riftlord"] = [body(blob(92, 96, -58), ["#ffc2e0", "#f0357e", "#6d0f52"],
		mirror(horn_r("M62,-40 C94,-44 112,-66 108,-104 C130,-74 130,-20 84,8 Z", "#ffe0f0") + p("M84,34 L122,28 L92,58 Z", "#ffe0f0")),
		dot(4, 80, 66, 26, "#ff9cc8", 0.0, 0.6) + line("M-86,-4 L-64,6 M-90,16 L-68,22 M90,-4 L68,6 M94,16 L72,22", "#6d0f52", 8.0, 0.8),
		p("M-56,-42 L-66,-104 L-34,-74 L-16,-118 L4,-78 L24,-118 L42,-74 L74,-104 L62,-42 C30,-30 -26,-30 -56,-42 Z", "#ffc93c")
		+ flat("M-50,-46 L-58,-88 L-34,-66 L-32,-42 Z", "#fff1b8", 0.8) + dot(4, -56, 9, 11, "#38e8ff", 5.0) + dot(-34, -54, 6, 7, "#ff4d5e", 4.5) + dot(42, -54, 6, 7, "#ff4d5e", 4.5)),
		svg_doc(slit(-26, -10, 17, 13, 8, -1.0, "#fff36b", "#ff3b1f") + slit(36, -10, 17, 13, 8, 1.0, "#fff36b", "#ff3b1f")
			+ dot(-52, 10, 7, 7, "#fff36b", 4.5) + dot(62, 10, 7, 7, "#fff36b", 4.5)
			+ p("M-54,24 C-24,14 34,14 64,24 C62,66 34,76 5,76 C-24,76 -52,66 -54,24 Z", "#3a0628", 7.0)
			+ teeth(-48, 58, 24, 7, 17, 4.0) + teeth(-34, 44, 70, 5, -13, 4.0))]
	# Voidcaller: one eye, too many arms.
	out["e_voidcaller"] = [body(blob(80, 66, -70, 58), ["#d9ccff", "#7b4dff", "#24107a"],
		mirror(p("M44,30 C70,44 74,66 60,88 C82,96 104,72 94,40 C88,22 70,12 52,10 Z", "#5a2fe0") + p("M14,44 C22,64 18,84 6,102 C30,106 46,84 42,52 Z", "#5a2fe0"))
		+ p("M-14,44 C-10,70 -12,92 -2,114 C14,96 20,70 18,44 Z", "#6d3cf5"),
		dot(-52, -34, 10, 8, "#b69cff", 0.0, 0.7) + dot(56, -28, 8, 7, "#b69cff", 0.0, 0.7) + dot(-58, -4, 6, 6, "#b69cff", 0.0, 0.6) + dot(-20, -54, 7, 5, "#b69cff", 0.0, 0.7),
		mirror(p("M30,-62 C38,-88 56,-100 78,-98 C68,-84 66,-68 60,-46 Z", "#4a22c0"))),
		svg_doc(dot(6, 0, 40, 34, "#ffffff", 7.0) + dot(12, 2, 21, 25, "#38e8ff", 4.0) + dot(13, 2, 9, 19, INK) + dot(4, -10, 6, 7, "#ffffff")
			+ p("M-38,-18 C-18,-44 32,-44 52,-18 C28,-28 -16,-28 -38,-18 Z", "#5a2fe0", 6.0))]
	# Hollow King: a furnace inside a suit of armour.
	out["e_hollowking"] = [body(blob(94, 84, -50), ["#c9d4ec", "#59658a", "#1d2140"],
		mirror(p("M60,-30 L118,-62 L104,-22 L126,-6 L92,18 Z", "#39415c")) + p("M-20,-60 C-34,-96 -10,-126 6,-126 C-2,-110 22,-104 26,-60 Z", "#ff6a1f") + p("M-6,-60 C-10,-84 4,-96 6,-104 C10,-92 18,-82 14,-60 Z", "#ffe14d", 0.1),
		flat("M-100,40 H100 V56 H-100 Z", "#2a2f4c") + line("M-60,-6 L-44,34 M64,-6 L48,34", "#ff7a2f", 5.0),
		p("M-72,-22 C-46,-66 50,-66 78,-22 L66,-2 C40,-16 -34,-16 -60,-2 Z", "#8d99b5") + flat("M-58,-20 C-40,-46 -14,-54 4,-54 C-18,-42 -34,-30 -44,-14 Z", "#e6edfb", 0.8)
		+ dot(4, 58, 24, 20, "url(#a)", 7.0) + line("M-14,58 H22 M4,44 V74", INK, 4.5), glow("a", 4, 58, 24, "#fffbe0", "#ff6a1f")),
		evil_face(6, 25, 19, 13, 9, "#ffb01f", "#fffbe0", maw(-24, 34, 28, 6, 6))]
	# Rift Mother: the last thing through the door.
	var queen := "M4,-84 C50,-84 76,-52 78,-12 C80,16 98,34 96,60 C92,84 46,88 2,88 C-44,88 -90,84 -94,60 C-96,34 -74,16 -72,-12 C-70,-52 -44,-84 4,-84 Z"
	out["e_riftmother"] = [body(queen, ["#ffffff", "#c9b8ff", "#4a2a9c"],
		mirror(p("M56,-46 C86,-84 112,-84 124,-108 C128,-60 116,-20 74,0 Z", "#8a5cf5") + p("M70,14 C104,2 120,14 126,-8 C128,34 112,56 84,52 Z", "#6d3cf5"))
		+ p("M-34,-74 L-40,-120 L-12,-88 L4,-128 L20,-88 L48,-120 L42,-74 Z", "#ff4fa3"),
		dot(4, 62, 56, 34, "url(#a)") + dot(-26, 58, 14, 13, "#ffd6f0", 4.0) + dot(10, 68, 16, 14, "#ffd6f0", 4.0) + dot(40, 52, 12, 11, "#ffd6f0", 4.0)
		+ dot(-24, 59, 5, 6, INK) + dot(12, 69, 6, 7, INK) + dot(41, 53, 4, 5, INK), shine(-34, -52, 1.0),
		glow("a", 4, 60, 58, "#ff8fd0", "#8a1f9c")),
		svg_doc(dot(-24, -28, 13, 18, INK) + dot(34, -28, 13, 18, INK) + dot(-24, -26, 6, 10, "#ff4fa3") + dot(34, -26, 6, 10, "#ff4fa3")
			+ dot(5, -52, 9, 13, INK) + dot(5, -51, 4, 7, "#38e8ff") + maw(-20, 30, 2, 9, 5))]
	return out

# --- the ground --------------------------------------------------------------

static func props() -> Dictionary:
	var out := {}
	var rock := "M-62,82 C-86,52 -66,6 -26,-6 C2,-30 54,-14 66,20 C92,40 88,78 58,84 C20,92 -36,92 -62,82 Z"
	out["prop_rock"] = body(rock, ["#8d84ad", "#5b5280", "#2c2448"], "", line("M-20,0 L-6,26 L-26,46 M34,2 L26,30", "#2c2448", 6.0, 0.8), shine(-30, 14, 0.8))
	var out_crystal := (p("M-66,84 L-80,28 L-58,2 L-38,30 L-34,84 Z", "url(#b)") + p("M34,84 L40,20 L62,-6 L82,26 L70,84 Z", "url(#b)")
		+ p("M-34,86 L-42,-46 L-4,-98 L38,-44 L30,86 Z", "url(#a)")
		+ flat("M-28,78 L-34,-42 L-6,-84 L-8,78 Z", "#ffffff", 0.42) + line("M-4,-92 V78 M-40,-44 L-4,-30 L36,-42", INK, 4.0, 0.55)
		+ flat("M-60,78 L-72,28 L-58,14 L-54,78 Z", "#ffffff", 0.4))
	for spec in [["prop_shard", "#8affff", "#7b4dff"], ["prop_ember", "#ffe08a", "#ff3d5a"], ["prop_ice", "#ffffff", "#3fb4ff"]]:
		out[spec[0]] = svg_doc("<defs><linearGradient id='a' x1='0' y1='-98' x2='0' y2='86' gradientUnits='userSpaceOnUse'><stop offset='0' stop-color='%s'/><stop offset='1' stop-color='%s'/></linearGradient><linearGradient id='b' x1='0' y1='-6' x2='0' y2='100' gradientUnits='userSpaceOnUse'><stop offset='0' stop-color='%s'/><stop offset='1' stop-color='%s'/></linearGradient></defs>" % [spec[1], spec[2], spec[1], spec[2]] + out_crystal)
	out["prop_shroom"] = svg_doc("<defs>" + grad("g", "#ffd6ff", "#c44dff", "#4a1c9c") + "</defs>"
		+ p("M-14,86 C-10,50 -18,20 -12,-4 H20 C16,24 26,54 22,86 Z", "#e6dcff")
		+ p("M-74,4 C-74,-52 -36,-78 6,-78 C50,-78 84,-50 82,4 C48,18 -40,18 -74,4 Z", "url(#g)")
		+ dot(-34, -30, 13, 10, "#ffe6ff") + dot(14, -52, 10, 7, "#ffe6ff") + dot(46, -20, 15, 11, "#ffe6ff")
		+ p("M40,86 C42,70 40,58 42,46 H58 C58,60 62,72 60,86 Z", "#e6dcff", 6.0) + p("M24,50 C26,24 40,16 52,16 C66,16 78,26 78,50 C62,58 40,58 24,50 Z", "url(#g)", 6.0))
	out["prop_bones"] = svg_doc(line("M-60,84 C-70,30 -50,4 -26,-8 M-18,86 C-28,26 -8,-10 18,-20 M24,86 C18,34 36,6 60,0", INK, 21.0)
		+ line("M-60,84 C-70,30 -50,4 -26,-8 M-18,86 C-28,26 -8,-10 18,-20 M24,86 C18,34 36,6 60,0", "#e8dcc6", 10.0)
		+ line("M-64,60 C-66,34 -52,14 -34,4 M-22,60 C-26,30 -10,4 10,-8", "#ffffff", 3.0, 0.8))
	out["prop_grass"] = svg_doc(p("M-44,86 C-56,54 -70,40 -84,30 C-58,30 -36,46 -26,66 C-28,32 -20,8 -4,-14 C6,14 8,40 4,64 C16,40 34,26 58,20 C42,38 34,58 32,86 Z", "#2fb8a0", 6.0)
		+ line("M-20,80 C-18,50 -14,26 -6,4 M14,78 C22,58 32,42 44,32", "#a8fff0", 4.0, 0.7))
	return out

# One foot, white, tinted by the rig.
static func parts() -> Dictionary:
	return {
		"foot": svg_doc(p("M-52,30 C-58,-6 -30,-34 6,-32 C46,-30 70,0 66,32 C50,46 -36,46 -52,30 Z", "#ffffff", 15.0) + flat("M-34,14 C-34,-6 -16,-20 6,-20 C-8,-10 -14,2 -16,18 Z", "#ffffff")),
		"shadow": svg_doc("<defs>" + glow("s", 0, 0, 120, "#000000", "#00000000") + "<radialGradient id='t' cx='0' cy='0' r='120' gradientUnits='userSpaceOnUse'><stop offset='0' stop-color='#000' stop-opacity='0.75'/><stop offset='0.6' stop-color='#000' stop-opacity='0.5'/><stop offset='1' stop-color='#000' stop-opacity='0'/></radialGradient></defs><circle cx='0' cy='0' r='120' fill='url(#t)'/>"),
	}

func save(name: String, svg: String) -> void:
	var img := Image.new()
	if img.load_svg_from_string(svg, float(SIZE) / 256.0) != OK:
		push_error("FAILED %s" % name)
		return
	# Bleeds colour into the transparent border, or mipmaps darken the edges.
	img.fix_alpha_edges()
	img.save_png(ProjectSettings.globalize_path("res://assets/sprites/%s.png" % name))
	made += 1

var made := 0

func _init() -> void:
	for group in [heroes(), enemies(), bosses()]:
		for name in group:
			save(name, group[name][0])
			save(name + "_face", group[name][1])
	for group in [props(), parts()]:
		for name in group: save(name, group[name])
	print("drew %d textures at %dpx" % [made, SIZE])
	quit()
