class_name Paint
extends RefCounted

# The paint box. Every colour the game is drawn with comes from here, and there
# is one ink: characters, trees, weapons, menus and lettering are all outlined
# with the same near-black, which is most of what makes them one drawing.
#
# The rule: ground, wood and menus are dark and dull, so that blood, muzzle
# flashes, coins and slimes are the brightest things on the screen.

const INK := Color("171012")
const PAPER := Color("382c30")
const PAPER_SHADE := Color("55454a")
const WOOD := Color("573d2d")
const WOOD_LIGHT := Color("735037")
const WOOD_DARK := Color("3c2820")
const WHITE := Color("f6ecd8")
const RED := Color("d43a2f")
const ORANGE := Color("ea7f2c")
const YELLOW := Color("f4b833")
const GREEN := Color("7ba63a")
const TEAL := Color("3f9c90")
const BLUE := Color("4a88c0")
const PURPLE := Color("8a58bd")
const PINK := Color("d8657c")
const GREY := Color("8f8c99")
