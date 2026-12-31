extends SceneTree

# Every weapon and item icon, plus the particle atlas, in the same lit and
# heavily outlined style the actors use.
#
#   godot --headless --path . --script res://tests/draw_icons.gd
#
# Weapons POINT +X. The rack turns each one to weapon.aim, so an icon drawn any
# other way fires backwards. Items never rotate.

const SIZE := 192
const INK := "#1b1029"

# Every material is a vertical gradient: name -> [light, dark].
const MATERIALS := {
	"steel": ["#dfe7f7", "#6b7694"], "dark": ["#6d7899", "#2f3452"], "gold": ["#fff0a0", "#f2a01f"],
	"wood": ["#d99a5e", "#7a4326"], "red": ["#ff9a8a", "#d11f45"], "cyan": ["#c4fbff", "#1fa6e8"],
	"violet": ["#ead6ff", "#7038e0"], "mint": ["#d8fff0", "#1fb889"], "orange": ["#ffd9a0", "#f0621f"],
	"pink": ["#ffdcec", "#e8397f"], "white": ["#ffffff", "#c3cde4"], "lime": ["#efffb0", "#6fc21f"],
	"void": ["#8a5cf5", "#2a0f6b"], "bone": ["#fffaf0", "#d9c49a"],
}

static func defs() -> String:
	var out := "<defs>"
	for id in MATERIALS:
		out += "<linearGradient id='%s' x1='0' y1='0' x2='0' y2='1'><stop offset='0' stop-color='%s'/><stop offset='1' stop-color='%s'/></linearGradient>" % [id, MATERIALS[id][0], MATERIALS[id][1]]
	return out + "</defs>"

static func icon(content: String, turn: float = 0.0, scale: float = 1.0) -> String:
	return ("<svg xmlns='http://www.w3.org/2000/svg' viewBox='-128 -128 256 256' width='256' height='256'>" + defs()
		+ "<g transform='rotate(%.1f) scale(%.2f)'>%s</g></svg>" % [turn, scale, content])

static func p(d: String, mat: String, w: float = 9.0) -> String:
	var fill := "url(#%s)" % mat if MATERIALS.has(mat) else mat
	return "<path d='%s' fill='%s' stroke='%s' stroke-width='%.1f' stroke-linejoin='round' stroke-linecap='round'/>" % [d, fill, INK, w]

static func r(x: float, y: float, w: float, h: float, mat: String, rx: float = 8.0, stroke: float = 9.0) -> String:
	var fill := "url(#%s)" % mat if MATERIALS.has(mat) else mat
	return "<rect x='%.1f' y='%.1f' width='%.1f' height='%.1f' rx='%.1f' fill='%s' stroke='%s' stroke-width='%.1f' stroke-linejoin='round'/>" % [x, y, w, h, rx, fill, INK, stroke]

static func c(x: float, y: float, rad: float, mat: String, stroke: float = 9.0) -> String:
	var fill := "url(#%s)" % mat if MATERIALS.has(mat) else mat
	return "<circle cx='%.1f' cy='%.1f' r='%.1f' fill='%s' stroke='%s' stroke-width='%.1f'/>" % [x, y, rad, fill, INK, stroke]

static func l(d: String, colour: String, w: float, opacity: float = 1.0) -> String:
	return "<path d='%s' fill='none' stroke='%s' stroke-width='%.1f' stroke-linecap='round' stroke-linejoin='round' opacity='%.2f'/>" % [d, colour, w, opacity]

# Outline then core: for springs, cables, anything that is itself a line.
static func tube(d: String, colour: String, w: float) -> String:
	return l(d, INK, w + 14.0) + l(d, colour, w)

static func lit(d: String, opacity: float = 0.7) -> String:
	return "<path d='%s' fill='#ffffff' opacity='%.2f'/>" % [d, opacity]

static func star(cx: float, cy: float, outer: float, inner: float, points: int, turn: float = 0.0) -> String:
	var d := ""
	for i in range(points * 2):
		var a := turn - PI * 0.5 + PI * float(i) / float(points)
		var rad := outer if i % 2 == 0 else inner
		d += "%s%.1f,%.1f " % ["M" if i == 0 else "L", cx + cos(a) * rad, cy + sin(a) * rad]
	return d + "Z"

# --- weapons -----------------------------------------------------------------

static func weapons() -> Dictionary:
	return {
		"pistol": icon(p("M-62,8 L-30,8 L-44,72 L-82,72 Z", "dark") + p("M-86,-38 H46 L62,-26 V6 L46,16 H-78 L-92,4 Z", "steel")
			+ r(-34, -24, 66, 24, "cyan", 11) + lit("M-24,-19 H22 V-14 H-24 Z") + r(56, -26, 32, 30, "dark", 5) + r(84, -32, 16, 42, "cyan", 6)
			+ l("M-70,-24 V2 M-56,-24 V2", INK, 5.0) + l("M-26,18 Q-22,38 -40,38", INK, 7.0)),
		"wand": icon(tube("M-108,0 H36", "#a0643c", 14) + l("M-96,-3 H24", "#e0a878", 4.0) + r(-60, -13, 14, 26, "gold", 4, 7) + r(-100, -13, 14, 26, "gold", 4, 7)
			+ p("M30,-10 C46,-46 90,-52 112,-30 C92,-32 84,-24 82,-14 Z M30,10 C46,46 90,52 112,30 C92,32 84,24 82,14 Z", "gold")
			+ p("M44,0 L72,-24 L106,0 L72,24 Z", "violet") + lit("M54,-2 L72,-17 L78,-4 Z")),
		"shotgun": icon(p("M-116,2 L-60,-26 L-34,-22 V16 L-66,24 L-104,52 Z", "wood") + r(-44, -34, 58, 54, "dark", 8) + r(6, -36, 104, 24, "steel", 7) + r(6, -8, 104, 24, "steel", 7)
			+ r(24, 10, 52, 22, "wood", 8) + r(96, -42, 16, 64, "gold", 5) + lit("M14,-30 H90 V-26 H14 Z") + c(-16, -8, 10, "red", 6) + l("M-30,22 Q-26,42 -46,40", INK, 7.0)),
		"smg": icon(p("M-30,12 L2,12 L-4,78 L-36,78 Z", "dark") + p("M28,8 H52 L48,56 H30 Z", "gold") + tube("M-114,-14 H-76 M-112,-14 V26", "#6d7899", 8)
			+ p("M-80,-36 H52 L64,-20 V8 L52,18 H-72 L-84,6 Z", "mint") + r(58, -20, 46, 20, "dark", 5) + l("M68,-10 H92", "#d8fff0", 5.0)
			+ lit("M-68,-30 H42 V-23 H-68 Z", 0.8) + l("M-58,0 H-10", INK, 6.0) + c(22, -4, 8, "red", 5) + r(-50, -50, 44, 14, "dark", 5, 7)),
		"rifle": icon(p("M-120,-2 L-70,-18 L-40,-16 V16 L-72,20 L-108,40 Z", "dark") + r(-52, -26, 82, 44, "steel", 9) + r(24, -16, 96, 20, "dark", 5)
			+ r(38, -22, 12, 32, "cyan", 4, 7) + r(62, -22, 12, 32, "cyan", 4, 7) + r(86, -22, 12, 32, "cyan", 4, 7)
			+ r(-40, -56, 66, 24, "dark", 10) + c(20, -44, 11, "cyan", 7) + p("M-40,18 H-14 L-24,60 H-50 Z", "dark") + lit("M-44,-20 H22 V-14 H-44 Z") + l("M-30,2 H12", "#1fa6e8", 7.0)),
		"lance": icon(tube("M-118,0 H20", "#8a3a4a", 13) + l("M-108,-3 H10", "#d9808a", 4.0) + p("M-6,0 L12,-48 L34,-14 Z M-6,0 L12,48 L34,14 Z", "dark")
			+ p("M14,-22 L74,-20 L122,0 L74,20 L14,22 L28,0 Z", "orange") + lit("M34,-14 L72,-13 L104,-2 H40 Z") + r(-4, -15, 18, 30, "gold", 5, 7) + r(-86, -12, 14, 24, "gold", 4, 7)),
		"scatter": icon(p("M-112,-30 H-44 V34 H-112 Z", "dark") + p("M-50,-28 H18 L74,-54 L98,-46 V46 L74,54 L18,28 H-50 Z", "gold") + "<ellipse cx='88' cy='0' rx='17' ry='44' fill='#3a1424' stroke='%s' stroke-width='9'/>" % INK
			+ l("M-30,-28 V28 M-8,-28 V28", INK, 6.0) + lit("M-38,-20 H16 L66,-42 V-34 L18,-12 H-38 Z") + r(-104, -48, 40, 18, "red", 5) + p("M-78,34 H-46 L-56,76 H-88 Z", "wood") + c(88, -16, 7, "orange", 4) + c(88, 14, 8, "orange", 4)),
		"blade": icon(c(-108, 0, 12, "red", 7) + tube("M-94,0 H-56", "#7a4326", 14) + p("M-58,-38 C-38,-30 -38,30 -58,38 C-32,40 -24,22 -24,0 C-24,-22 -32,-40 -58,-38 Z", "gold")
			+ p("M-30,-18 C20,-32 72,-34 120,-2 C80,6 40,20 -30,18 Z", "pink") + lit("M-20,-11 C22,-24 66,-25 102,-5 C60,-12 20,-10 -20,-2 Z", 0.85) + l("M-14,6 C20,6 40,4 62,0", "#b01858", 5.0)),
		"hammer": icon(tube("M-118,0 H36", "#a0643c", 16) + l("M-108,-4 H20", "#e0a878", 4.0) + r(-116, -14, 26, 28, "dark", 6, 7) + p("M18,-62 H86 L102,-48 V48 L86,62 H18 L30,34 V-34 Z", "steel")
			+ p("M84,-62 H100 L118,-44 V44 L100,62 H84 Z", "orange") + lit("M34,-52 H78 V-42 H36 Z") + c(58, 0, 16, "orange", 7) + lit("M50,-6 a10,10 0 0 1 12,-6 l-2,8 Z")),
		"seeker": icon(p("M-60,-18 L-112,-52 L-92,0 L-112,52 L-60,18 Z", "red") + p("M-20,-22 L-50,-62 L-64,-20 Z M-20,22 L-50,62 L-64,20 Z", "mint") + p("M-70,-24 H34 C70,-22 98,-10 118,0 C98,10 70,22 34,24 H-70 Z", "white")
			+ p("M46,-23 C76,-19 100,-9 118,0 C100,9 76,19 46,23 Z", "mint") + c(8, 0, 13, "cyan", 7) + lit("M-60,-16 H30 V-10 H-60 Z") + r(-80, -18, 16, 36, "dark", 5, 7)),
		"orb": icon("<ellipse cx='0' cy='0' rx='108' ry='34' fill='none' stroke='%s' stroke-width='20' transform='rotate(-24)'/>" % INK + "<ellipse cx='0' cy='0' rx='108' ry='34' fill='none' stroke='#c9a2ff' stroke-width='8' transform='rotate(-24)'/>"
			+ c(0, 0, 58, "void", 10) + "<path d='M-34,20 C-20,-10 10,4 18,-24 C40,-4 22,34 -8,34 C-22,34 -30,28 -34,20 Z' fill='#d9b8ff' opacity='0.55'/>" + lit("M-34,-24 a40,40 0 0 1 30,-20 l2,12 a34,34 0 0 0 -22,16 Z", 0.9)
			+ "<path d='M-98.6,43.9 A108,34 -24 0 0 98.6,-43.9' fill='none' stroke='%s' stroke-width='20'/><path d='M-98.6,43.9 A108,34 -24 0 0 98.6,-43.9' fill='none' stroke='#ead6ff' stroke-width='8'/>" % INK + c(98, -44, 13, "gold", 7)),
		"tesla": icon(tube("M-114,0 H-60", "#7a4326", 20) + r(-66, -30, 46, 60, "dark", 9) + r(-20, -10, 96, 20, "steel", 6) + r(-10, -30, 14, 60, "gold", 6, 7) + r(16, -26, 14, 52, "gold", 6, 7) + r(42, -22, 14, 44, "gold", 6, 7)
			+ c(92, 0, 25, "cyan", 9) + lit("M78,-8 a16,16 0 0 1 14,-10 l1,8 a10,10 0 0 0 -8,6 Z", 0.95) + p("M-50,-18 L-34,-18 L-42,-4 H-30 L-52,22 L-46,4 H-56 Z", "gold", 5.0)),
		"launcher": icon(p("M-116,-34 L-84,-26 V26 L-116,34 Z", "dark") + r(-88, -26, 150, 52, "lime", 10) + r(56, -36, 26, 72, "dark", 7) + p("M80,-24 C104,-20 118,-10 122,0 C118,10 104,20 80,24 Z", "red")
			+ r(-46, -54, 50, 26, "dark", 7) + c(-2, -42, 8, "red", 5) + p("M-40,26 H-10 L-18,72 H-48 Z", "wood") + lit("M-78,-18 H50 V-10 H-78 Z") + r(14, -26, 14, 52, "gold", 3, 7)),
		"flamer": icon(c(-66, 26, 38, "red", 9) + lit("M-92,16 a28,28 0 0 1 20,-16 l2,9 a22,22 0 0 0 -14,11 Z", 0.8) + r(-98, -34, 112, 38, "steel", 9) + r(8, -24, 76, 22, "dark", 6) + p("M78,-38 H98 L112,-28 V2 L98,12 H78 Z", "orange")
			+ tube("M-34,40 C0,48 16,24 22,2", "#f2a01f", 7) + lit("M-88,-27 H4 V-20 H-88 Z") + p("M96,-13 C110,-34 116,-24 126,-14 C116,-2 106,0 96,-13 Z", "gold", 5.0) + l("M-60,-14 H-14", INK, 6.0)),
		"disc": icon(p(star(0, 0, 112, 66, 8, 0.2), "steel") + c(0, 0, 62, "pink", 9) + lit("M-44,-20 a48,48 0 0 1 36,-28 l2,12 a36,36 0 0 0 -26,22 Z", 0.85) + c(0, 0, 25, "dark", 9) + c(0, 0, 8, "pink", 5)),
	}

# --- items -------------------------------------------------------------------

static func items() -> Dictionary:
	var shield := "M0,-104 C28,-84 60,-78 90,-78 C94,-8 72,62 0,106 C-72,62 -94,-8 -90,-78 C-60,-78 -28,-84 0,-104 Z"
	var heart := "M0,96 C-60,54 -106,16 -106,-32 C-106,-70 -78,-92 -48,-92 C-26,-92 -8,-80 0,-62 C8,-80 26,-92 48,-92 C78,-92 106,-70 106,-32 C106,16 60,54 0,96 Z"
	return {
		"scrap_plate": icon(p(shield, "steel") + p("M0,-82 C22,-68 46,-62 70,-60 C70,-6 52,48 0,82 Z", "dark", 6) + c(-52, -44, 7, "gold", 5) + c(-46, 22, 7, "gold", 5) + l("M-64,-14 L-30,2 L-42,20", INK, 7) + lit("M-74,-62 C-54,-64 -34,-68 -16,-76 V-62 C-34,-56 -52,-52 -72,-50 Z")),
		"focus_lens": icon(tube("M34,34 L92,92", "#a0643c", 24) + c(-16, -16, 76, "gold", 10) + c(-16, -16, 56, "red", 8) + lit("M-58,-26 a46,46 0 0 1 36,-32 l4,16 a34,34 0 0 0 -24,20 Z", 0.85) + l("M-16,-42 V10 M-42,-16 H10", "#ffffff", 8)),
		"coil_spring": icon(r(-70, 74, 140, 28, "dark", 9) + tube("M-48,62 L48,42 L-48,20 L48,0 L-48,-22 L48,-42 L-48,-62", "#6df2b8", 15) + r(-70, -102, 140, 28, "red", 9) + lit("M-58,-95 H52 V-88 H-58 Z")),
		"hair_trigger": icon(tube("M-60,-60 C-110,20 -40,104 40,84 C96,68 100,0 74,-40", "#dfe7f7", 14) + p("M-34,-104 H40 V-66 C22,-20 26,14 44,42 L18,56 C-16,20 -26,-24 -20,-66 H-34 Z", "gold") + lit("M-22,-94 H8 V-84 H-22 Z")),
		"ration_pack": icon(r(-96, -52, 192, 136, "red", 18) + r(-96, -52, 192, 46, "orange", 16) + tube("M-38,-60 V-84 H38 V-60", "#7a4326", 12) + c(0, 26, 42, "white", 8) + p("M-10,-4 H10 V16 H30 V36 H10 V56 H-10 V36 H-30 V16 H-10 Z", "red", 5) + lit("M-82,-40 H70 V-30 H-82 Z", 0.6)),
		"magnet_core": icon("<g transform='rotate(-20)'>" + p("M-92,86 V-6 C-92,-126 92,-126 92,-6 V86 H38 V-6 C38,-52 -38,-52 -38,-6 V86 Z", "red") + p("M-92,86 V46 H-38 V86 Z M92,86 V46 H38 V86 Z", "white") + lit("M-76,30 V-8 C-74,-50 -50,-72 -20,-80 L-16,-68 C-42,-58 -60,-40 -62,-6 V30 Z", 0.6) + "</g>" + p("M88,-94 L64,-58 H84 L70,-24 L112,-72 H92 L108,-94 Z", "gold", 6)),
		"honed_edge": icon("<g transform='rotate(-45)'>" + tube("M-104,0 H-58", "#7a4326", 18) + r(-60, -36, 20, 72, "gold", 7) + p("M-40,-24 H70 L116,0 L70,24 H-40 Z", "white") + "<path d='M-34,2 H104 L68,18 H-34 Z' fill='#8d99b5' opacity='0.7'/>" + "</g>" + p(star(66, -78, 34, 9, 4), "gold", 6)),
		"long_barrel": icon("<g transform='rotate(-35)'>" + r(-112, -24, 188, 48, "dark", 10) + r(66, -36, 44, 72, "cyan", 10) + l("M-84,0 H-50 M-28,0 H6 M28,0 H50", INK, 13) + lit("M-102,-15 H60 V-7 H-102 Z", 0.6) + "</g>"),
		"ghost_step": icon(p("M-74,104 V-20 C-74,-124 78,-124 78,-20 V104 L52,80 L28,104 L2,80 L-24,104 L-50,80 Z", "violet") + c(-24, -22, 15, INK, 0) + c(32, -22, 15, INK, 0) + c(-20, -28, 5, "#ffffff", 0) + c(36, -28, 5, "#ffffff", 0) + "<ellipse cx='4' cy='18' rx='10' ry='14' fill='%s'/>" % INK + lit("M-58,-24 C-56,-62 -36,-82 -8,-86 C-32,-68 -42,-50 -42,-20 Z", 0.8)),
		"leech_rune": icon(p("M0,-110 C36,-54 78,-14 78,34 C78,80 42,108 0,108 C-42,108 -78,80 -78,34 C-78,-14 -36,-54 0,-110 Z", "red") + lit("M-54,34 C-54,6 -40,-18 -20,-42 C-28,-10 -34,10 -32,40 Z", 0.75) + p("M-26,30 L0,-10 L26,30 L10,30 V70 H-10 V30 Z", "pink", 6)),
		"salvage_rig": icon(p("M-104,-20 L0,-60 L104,-20 V70 L0,108 L-104,70 Z", "wood") + p("M-104,-20 L0,18 L104,-20 L0,-60 Z", "dark", 7) + l("M0,18 V106", INK, 8) + p("M-46,-34 L-20,-86 L8,-34 Z", "mint", 7) + p("M0,-24 L30,-104 L62,-26 L30,-10 Z", "mint", 7) + lit("M14,-34 L30,-82 L34,-30 Z") + p("M-70,20 L-34,34 V60 L-70,46 Z", "gold", 6)),
		"repair_field": icon(p(heart, "pink") + lit("M-86,-34 C-86,-58 -68,-74 -46,-74 C-62,-60 -70,-46 -68,-22 Z", 0.85) + p("M-16,-44 H16 V-14 H46 V18 H16 V48 H-16 V18 H-46 V-14 H-16 Z", "white", 7)),
		"vital_spring": icon(p(heart, "mint") + lit("M-86,-34 C-86,-58 -68,-74 -46,-74 C-62,-60 -70,-46 -68,-22 Z", 0.85) + l("M-78,4 H-34 L-18,-36 L6,42 L24,4 H78", INK, 18) + l("M-78,4 H-34 L-18,-36 L6,42 L24,4 H78", "#ffffff", 7)),
		"impact_core": icon(p(star(0, 0, 116, 60, 8), "orange") + c(0, 0, 48, "gold", 9) + p("M-24,-20 H10 L30,0 L10,20 H-24 Z", "red", 7)),
		"cryo_round": icon(tube("M0,-98 V98 M-85,-49 L85,49 M-85,49 L85,-49", "#c4fbff", 13) + tube("M-24,-86 L0,-62 L24,-86 M-24,86 L0,62 L24,86", "#c4fbff", 9) + c(0, 0, 32, "cyan", 9) + lit("M-18,-8 a20,20 0 0 1 14,-12 l2,9 a12,12 0 0 0 -8,7 Z", 0.95)),
		"lucky_coin": icon(c(0, 0, 102, "gold", 11) + c(0, 0, 76, "#f7b92e", 6) + p(star(0, 4, 58, 26, 5), "#fff6c4", 7) + lit("M-84,-26 a88,88 0 0 1 50,-56 l6,14 a74,74 0 0 0 -42,46 Z", 0.8)),
		"war_drum": icon("<g>" + tube("M-96,-100 L-30,-44 M96,-100 L30,-44", "#d99a5e", 13) + c(-98, -102, 14, "red", 8) + c(98, -102, 14, "red", 8) + "</g>" + p("M-92,-32 V54 C-92,112 92,112 92,54 V-32 Z", "red") + l("M-92,10 L-56,82 L-20,18 L20,92 L56,14 L92,78", "#fff0a0", 8) + "<ellipse cx='0' cy='-32' rx='92' ry='34' fill='url(#bone)' stroke='%s' stroke-width='9'/>" % INK),
		"bulwark": icon(p(shield, "cyan") + p("M-14,-62 H14 V-24 H50 V4 H14 V66 H-14 V4 H-50 V-24 H-14 Z", "gold", 7) + lit("M-74,-62 C-54,-64 -34,-68 -16,-76 V-62 C-34,-56 -52,-52 -72,-50 Z", 0.85)),
		"overclock": icon(c(0, 10, 92, "dark", 10) + l("M-62,38 A68,68 0 0 1 -34,-48", "#6df2b8", 14) + l("M-14,-56 A68,68 0 0 1 34,-48", "#ffd34d", 14) + l("M48,-38 A68,68 0 0 1 62,38", "#ff4d5e", 14) + p("M-10,18 L56,-34 L12,30 Z", "red", 6) + c(0, 20, 14, "white", 6) + r(-24, -116, 48, 24, "steel", 7)),
		"arsenal_link": icon("<g transform='rotate(-35)'>" + tube("M-10,-34 H-60 C-104,-34 -104,34 -60,34 H-10", "#c4fbff", 20) + tube("M10,-34 H60 C104,-34 104,34 60,34 H10", "#ffd34d", 20) + tube("M-34,0 H34", "#dfe7f7", 14) + "</g>"),
		"lone_wolf": icon(p("M-96,-104 L-46,-64 C-20,-76 20,-76 46,-64 L96,-104 C104,-50 96,10 62,48 L0,106 L-62,48 C-96,10 -104,-50 -96,-104 Z", "steel") + p("M-40,34 L0,8 L40,34 L0,96 Z", "white", 7) + p("M-62,-12 L-20,4 L-30,16 L-58,8 Z M62,-12 L20,4 L30,16 L58,8 Z", "gold", 5) + p("M-15,48 H15 L0,66 Z", INK, 3) + lit("M-80,-78 L-52,-54 L-70,-34 Z", 0.7)),
		"hoarder": icon(p("M-40,-60 C-116,-10 -124,104 -60,106 H60 C124,104 116,-10 40,-60 Z", "wood") + p("M-54,-104 C-30,-92 30,-92 54,-104 L38,-60 H-38 Z", "wood") + r(-48, -70, 96, 20, "gold", 9) + c(0, 34, 36, "gold", 8) + l("M0,14 V54 M-12,24 H8 M-8,44 H12", INK, 7) + lit("M-78,30 C-76,4 -62,-20 -44,-34 C-54,-6 -58,14 -56,44 Z", 0.4)),
		"duelist": icon("<g transform='rotate(45)'>" + tube("M60,0 H104", "#7a4326", 15) + r(46, -30, 17, 60, "gold", 6, 7) + p("M46,-15 H-84 L-116,0 L-84,15 H46 Z", "white", 8) + "</g><g transform='rotate(135)'>" + tube("M60,0 H104", "#7a4326", 15) + r(46, -30, 17, 60, "gold", 6, 7) + p("M46,-15 H-84 L-116,0 L-84,15 H46 Z", "pink", 8) + "</g>"),
		"quartermaster": icon(r(-98, -40, 196, 130, "wood", 12) + p("M-98,-28 C-98,-110 98,-110 98,-28 Z", "wood") + r(-98, -34, 196, 22, "gold", 5) + r(-24, -46, 48, 56, "gold", 9) + c(0, -22, 8, INK, 0) + l("M0,-20 V-4", INK, 7) + l("M-64,-10 V86 M64,-10 V86", INK, 6) + lit("M-78,-46 C-66,-70 -34,-80 -4,-80 V-70 C-32,-70 -54,-62 -64,-46 Z", 0.5)),
		"field_medic": icon(p("M-58,-104 H58 V-60 L88,-28 V102 H-88 V-28 L-58,-60 Z", "white") + r(-88, -10, 176, 78, "mint", 4, 7) + p("M-13,-2 H13 V16 H31 V42 H13 V60 H-13 V42 H-31 V16 H-13 Z", "red", 6) + r(-64, -118, 128, 26, "red", 7)),
		"ember_heart": icon(p("M0,-116 C24,-70 92,-40 88,32 C84,84 44,108 0,108 C-44,108 -84,84 -88,32 C-90,-4 -66,-24 -52,-58 C-40,-46 -34,-38 -32,-20 C-10,-44 -4,-80 0,-116 Z", "orange") + p("M4,-20 C22,8 48,22 46,54 C44,84 24,96 0,96 C-24,96 -44,82 -44,54 C-44,34 -30,24 -24,8 C-14,14 -10,20 -8,30 C2,16 6,0 4,-20 Z", "gold", 6)),
		"glass_heart": icon(p(heart, "white") + l("M12,-66 L-14,-26 L22,2 L-10,38 L6,80", "#e8397f", 9) + lit("M-86,-34 C-86,-58 -68,-74 -46,-74 C-62,-60 -70,-46 -68,-22 Z", 0.95) + l("M22,2 L56,-10 M-14,-26 L-50,-18", "#e8397f", 6)),
		"rift_battery": icon(r(-32, -116, 64, 26, "steel", 7) + r(-66, -94, 132, 196, "dark", 18) + r(-46, -4, 92, 88, "violet", 9, 7) + p("M14,-74 L-34,14 H-4 L-18,78 L38,-14 H6 L24,-74 Z", "gold", 7) + lit("M-54,-78 H-40 V84 H-54 Z", 0.35)),
		"spike_shell": icon(p(star(0, 6, 116, 74, 10), "bone") + c(0, 6, 66, "lime", 9) + l("M-34,-12 L0,8 L34,-12 M0,8 V48", INK, 8) + lit("M-46,-6 a48,48 0 0 1 30,-32 l4,12 a36,36 0 0 0 -22,24 Z", 0.7)),
		"twin_chamber": icon(c(0, 0, 100, "steel", 11) + c(0, -56, 23, INK, 0) + c(48, -28, 23, INK, 0) + c(48, 28, 23, "gold", 6) + c(0, 56, 23, INK, 0) + c(-48, 28, 23, "gold", 6) + c(-48, -28, 23, INK, 0) + c(0, 0, 17, "red", 7)),
		"jet_boots": icon(p("M-40,-104 H34 V-4 C70,4 100,20 100,56 H-52 C-60,10 -54,-40 -40,-104 Z", "red") + r(-58, 50, 164, 24, "steel", 8) + r(-50, -110, 94, 26, "white", 9) + p("M-52,20 L-116,-4 L-96,24 L-122,42 L-54,50 Z", "white", 7) + p("M-36,76 L-22,118 L-6,76 Z M36,76 L52,118 L68,76 Z", "gold", 6) + lit("M-28,-76 H-10 V0 H-34 Z", 0.5)),
	}

# --- hud glyphs --------------------------------------------------------------

static func glyphs() -> Dictionary:
	return {
		"g_shard": icon(p("M0,-104 L62,-24 L34,96 H-34 L-62,-24 Z", "mint", 12) + lit("M-8,-84 L-46,-20 L-24,76 L-6,-16 Z", 0.75) + l("M-58,-22 L0,-10 L58,-22 M0,-10 V88", INK, 6, 0.5)),
		"g_heart": icon(p("M0,96 C-60,54 -106,16 -106,-32 C-106,-70 -78,-92 -48,-92 C-26,-92 -8,-80 0,-62 C8,-80 26,-92 48,-92 C78,-92 106,-70 106,-32 C106,16 60,54 0,96 Z", "red", 13) + lit("M-86,-34 C-86,-58 -68,-74 -46,-74 C-62,-60 -70,-46 -68,-22 Z", 0.9)),
		"g_coin": icon(c(0, 0, 100, "gold", 13) + c(0, 0, 70, "#f7b92e", 7) + p("M0,-46 L34,0 L0,46 L-34,0 Z", "#fff6c4", 8)),
		"g_skull": icon(p("M-88,-14 C-88,-124 88,-124 88,-14 C88,20 70,36 50,46 V92 H-50 V46 C-70,36 -88,20 -88,-14 Z", "white", 12) + c(-36, -8, 22, INK, 0) + c(36, -8, 22, INK, 0) + p("M0,16 L-12,38 H12 Z", INK, 3) + l("M-18,64 V90 M18,64 V90", INK, 9)),
		"g_dash": icon(p("M-20,-84 L64,0 L-20,84 L-20,34 H-46 V-34 H-20 Z", "cyan", 12) + tube("M-78,-34 H-104 M-78,0 H-112 M-78,34 H-104", "#c4fbff", 9)),
		"g_nova": icon(p(star(0, 0, 112, 50, 8), "violet", 12) + c(0, 0, 38, "white", 10)),
		"g_lock": icon(tube("M-42,-8 V-42 C-42,-98 42,-98 42,-42 V-8", "#dfe7f7", 17) + r(-72, -14, 144, 108, "gold", 18, 12) + c(0, 30, 15, INK, 0) + l("M0,34 V60", INK, 13)),
	}

# --- particles ---------------------------------------------------------------
# A 4x2 atlas. The order is ParticleField's enum; keep the two together.

static func atlas_cells() -> Array[String]:
	var soft := "<defs><radialGradient id='s' cx='0' cy='0' r='124' gradientUnits='userSpaceOnUse'><stop offset='0' stop-color='#fff' stop-opacity='1'/><stop offset='0.25' stop-color='#fff' stop-opacity='0.55'/><stop offset='0.6' stop-color='#fff' stop-opacity='0.14'/><stop offset='1' stop-color='#fff' stop-opacity='0'/></radialGradient><linearGradient id='k' x1='-120' y1='0' x2='120' y2='0' gradientUnits='userSpaceOnUse'><stop offset='0' stop-color='#fff' stop-opacity='0'/><stop offset='0.8' stop-color='#fff' stop-opacity='1'/><stop offset='1' stop-color='#fff' stop-opacity='1'/></linearGradient></defs>"
	var smoke := ""
	for puff in [[-30, 10, 62], [34, 18, 56], [4, -32, 60], [0, 14, 70]]:
		smoke += "<circle cx='%d' cy='%d' r='%d' fill='#ffffff'/>" % puff
	return [
		soft + "<circle cx='0' cy='0' r='124' fill='url(#s)'/>",
		"<circle cx='0' cy='0' r='100' fill='#ffffff'/>",
		"<circle cx='0' cy='0' r='92' fill='#ffffff' stroke='%s' stroke-width='26'/>" % INK + "<circle cx='-30' cy='-32' r='18' fill='#ffffff'/>",
		soft + "<path d='M-120,0 L70,-26 C112,-24 112,24 70,26 Z' fill='url(#k)'/>",
		"<g opacity='0.9'>" + smoke + "</g>",
		"<path d='M-84,56 L-20,-92 L88,40 Z' fill='#ffffff' stroke='%s' stroke-width='22' stroke-linejoin='round'/>" % INK,
		"<circle cx='0' cy='0' r='104' fill='none' stroke='#ffffff' stroke-width='18'/>",
		"<path d='%s' fill='#ffffff'/>" % star(0, 0, 122, 20, 4),
	]

# Four splats. Seeded, so the art is the same every time it is generated.
static func splat(index: int) -> String:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4400 + index
	var out := ""
	var d := ""
	var count := 26
	var pts: Array[Vector2] = []
	for i in range(count):
		var a := TAU * float(i) / float(count)
		var rad := rng.randf_range(44, 62) if i % 2 == 0 else rng.randf_range(58, 102)
		pts.append(Vector2.from_angle(a) * rad)
	for i in range(count):
		var here := pts[i]
		var mid := (here + pts[(i + 1) % count]) * 0.5
		d += ("M%.1f,%.1f " % [((pts[count - 1] + here) * 0.5).x, ((pts[count - 1] + here) * 0.5).y] if i == 0 else "") + "Q%.1f,%.1f %.1f,%.1f " % [here.x, here.y, mid.x, mid.y]
	out += "<path d='%sZ' fill='#ffffff'/>" % d
	for i in range(9):
		var at := Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(84, 112)
		out += "<circle cx='%.1f' cy='%.1f' r='%.1f' fill='#ffffff'/>" % [at.x, at.y, rng.randf_range(4, 12)]
	return out

func raster(svg: String, pixels: int) -> Image:
	var img := Image.new()
	if img.load_svg_from_string(svg, float(pixels) / 256.0) != OK:
		push_error("bad svg")
		return Image.create(pixels, pixels, false, Image.FORMAT_RGBA8)
	img.convert(Image.FORMAT_RGBA8)
	return img

func save(folder: String, name: String, svg: String, pixels: int = SIZE) -> void:
	var img := raster(svg, pixels)
	img.fix_alpha_edges()
	img.save_png(ProjectSettings.globalize_path("res://assets/%s/%s.png" % [folder, name]))

func sheet(cells: Array[String], columns: int, cell: int, path: String) -> void:
	var out := Image.create(columns * cell, int(ceil(float(cells.size()) / columns)) * cell, false, Image.FORMAT_RGBA8)
	for i in range(cells.size()):
		var img := raster("<svg xmlns='http://www.w3.org/2000/svg' viewBox='-128 -128 256 256' width='256' height='256'>" + cells[i] + "</svg>", cell)
		out.blit_rect(img, Rect2i(0, 0, cell, cell), Vector2i((i % columns) * cell, (i / columns) * cell))
	out.fix_alpha_edges()
	out.save_png(ProjectSettings.globalize_path(path))

func _init() -> void:
	for id in weapons(): save("icons", "w_" + id, weapons()[id])
	for id in items(): save("icons", "i_" + id, items()[id])
	for id in glyphs(): save("icons", id, glyphs()[id], 96)
	sheet(atlas_cells(), 4, 128, "res://assets/sprites/particles.png")
	var splats: Array[String] = []
	for i in range(4): splats.append(splat(i))
	sheet(splats, 4, 128, "res://assets/sprites/splats.png")
	print("drew %d weapons, %d items" % [weapons().size(), items().size()])
	quit()
