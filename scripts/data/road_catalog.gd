class_name RoadCatalog
extends RefCounted

# Every few waves the path forks. The main road is an ordinary wave. The others
# are worse in one particular way and pay for it in another, so which one is the
# good idea depends on what you have built: a crowd is a gift to a hammer and a
# funeral for a crossbow.
#
#   count   how many arrive          speed  how fast they are
#   hp      how much they take       hurt   how hard they hit
#   elite   added chance of a big one
#   coins   what their coins are worth
#   prize   what is waiting at the other end: an item, or a cheaper market
const MAIN := {"id": "main", "name": "MAIN ROAD", "icon": "arrow", "color": Color("7fb84e"),
	"bad": "Nothing special", "good": "Nothing extra"}

const ALL := [
	{"id": "party", "name": "SLIME PARTY", "icon": "skull", "color": Color("f0913a"),
		"bad": "A third more slimes", "good": "Coins worth 40% more", "count": 1.35, "coins": 1.4},
	{"id": "rush", "name": "RUSH HOUR", "icon": "dash", "color": Color("5a9fd8"),
		"bad": "Everything is 20% faster", "good": "The next market is 30% off", "speed": 1.2, "prize": "sale"},
	{"id": "rough", "name": "BAD PART OF TOWN", "icon": "trophy", "color": Color("9a6bc9"),
		"bad": "Many more big ones", "good": "A rare item at the end", "elite": 0.16, "prize": "item"},
	{"id": "thorns", "name": "THORNY PATH", "icon": "heart", "color": Color("e0503f"),
		"bad": "Everything hits 35% harder", "good": "A rare item at the end", "hurt": 1.35, "prize": "item"},
	{"id": "uphill", "name": "UPHILL ALL THE WAY", "icon": "lock", "color": Color("b97a45"),
		"bad": "Everything is 30% tougher", "good": "Coins worth 45% more", "hp": 1.3, "coins": 1.45},
]

# The main road is always there, and always first.
static func roll(rng: RandomNumberGenerator) -> Array[Dictionary]:
	var bag := ALL.duplicate()
	var out: Array[Dictionary] = [MAIN]
	for i in range(2): out.append(bag.pop_at(rng.randi_range(0, bag.size() - 1)))
	return out
