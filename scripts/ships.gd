extends RefCounted
# Cruise Shipulator - the ships the yard sells, and the shape of each. Facts only: no nodes, no state.
#
# A ship is a stack of decks. Each has an open part at the stern, where the gangway is, and an inside part forward of a
# wall with doorways in it. The next deck up stands on the inside part of the one below, so it starts further forward and
# never covers anything built in the open.
#
# All her decks are there from the day she is launched. The lowest is open; the rest are closed up until they are paid for,
# and opening one changes nothing about her shape. How many are open is game.gd's `decks`.
#
# Which ship she is is the level of the dock's "hull" (scripts/refit.gd): 0 small, 1 medium, 2 large. It is settled when she
# is bought: a bigger ship is another ship, beside this one (scripts/fleet.gd).

# Each class has a hull of its own. take() sets the sizes below to the ship in hand, and everything that builds, walks or
# draws reads them from here. A ship from before this (and most test ships) keeps the hull all three used to share.

static var BEAM := 14                  # rows of deck across her
static var LENGTH := 70                # and how long she is, stern to stem: five times her beam
static var STRIDE := 16                # every deck is the same grid this many rows further down than the one below it
static var RAILS := [2, 11]            # the corridors in front of the cabins
static var SPINE := [6, 7]             # and the one down the middle
static var DOORWAYS := [2, 6, 7, 11]   # rows with a way through the wall: along both corridors by the rails, and two abreast in the middle
static var WELL_ROWS := [4, 9]         # stairwells are in the middle of the strips between
const SHOULDER := 0.66   # how far along she begins to narrow
const FLARE := 2.7       # and how full she is after that: more is fuller
const OPEN := 12         # columns of open deck on the lowest deck
const STEP := 6          # and how much further forward the wall stands on each deck above. All the ships agree
const MOST := 5          # decks on the biggest ship
const WELLS := [17, 25, 33, 41, 49, 56, 64, 72]      # columns with stairwells in them: the only places for stairs and lifts, one above another on every deck, and never built over

const SHIPS := [      # hull: her beam, her length and how far forward she can be built on; cols is the last of those on the old shared hull. boats: how many times her lifeboats can be added to, which is 80, 150 or 200 seats. paint: the band round the hull, and below the water
	{"id": "small", "name": "Plucky Duckling", "size": "small", "hull": [14, 70, 40], "cols": 40, "decks": 3, "boats": 2, "paint": ["2f6fd0", "24477f"]},
	{"id": "medium", "name": "Duchess of Bilge", "size": "medium", "hull": [18, 90, 60], "cols": 50, "decks": 4, "boats": 4, "paint": ["1f9a86", "14594f"]},
	{"id": "large", "name": "Queen Mildred the Second", "size": "large", "hull": [22, 110, 76], "cols": 60, "decks": 5, "boats": 5, "paint": ["b8323f", "6e1f2b"]},
]
const DECK_COST := [0.0, 4000.0, 12000.0, 15000.0, 20000.0]      # to open the second deck, the third and so on

const OUTDOORS := ["pool"]               # open sky only
const EITHER := ["bar", "buffet"]        # everything else belongs indoors


static func take(i: int, wide: bool) -> bool:
	# This is the ship in hand from here on. True if her shape is not the last one's, and the grid wants laying out again.
	var hull: Array = get_ship(i)["hull"] if wide else [14, 70]
	if hull[0] == BEAM and hull[1] == LENGTH:
		return false
	BEAM = hull[0]
	LENGTH = hull[1]
	STRIDE = BEAM + 2
	var mid: int = BEAM / 2
	RAILS = [2, BEAM - 3]
	SPINE = [mid - 1, mid]
	DOORWAYS = [2, mid - 1, mid, BEAM - 3]
	WELL_ROWS = [(mid + 1) / 2, BEAM - 1 - (mid + 1) / 2]
	insets = []
	return true


static func cols(i: int, wide: bool) -> int:
	return int(get_ship(i)["hull"][2] if wide else get_ship(i)["cols"])


static var insets: Array = []      # for each column, how many rows are lost at either side where she narrows


static func half_at_rail(x: float) -> float:
	# Half her width at the edge of the deck.
	var from: float = LENGTH * SHOULDER
	return (BEAM * 0.5 + 0.3) * (1.0 - pow(clampf((x - from) / (LENGTH - from), 0.0, 1.0), FLARE))


static func inset(x: int) -> int:
	if insets.is_empty():
		for i in LENGTH:
			insets.append(maxi(0, ceili(BEAM * 0.5 - half_at_rail(i + 1.0) - 0.15)))
	return insets[clampi(x, 0, LENGTH - 1)]


static func wall_at(d: int) -> int:
	# The column the wall between outside and inside stands in, on deck d (0 is the lowest).
	return OPEN + STEP * d


static func starts(d: int) -> int:
	# The first column there is any deck at all: the wall of the deck below.
	return 0 if d == 0 else wall_at(d - 1)


static func deck_cost(d: int) -> float:
	return DECK_COST[clampi(d, 0, DECK_COST.size() - 1)]


static func get_ship(i: int) -> Dictionary:
	return SHIPS[clampi(i, 0, SHIPS.size() - 1)]


static func zone(rect: Rect2i, d: int) -> int:
	# 0 all in the open, 1 all indoors, 2 across the wall.
	var w: int = wall_at(d)
	if rect.end.x <= w:
		return 0
	return 1 if rect.position.x > w else 2


static func welcome(type: String, rect: Rect2i, d: int) -> bool:
	var z: int = zone(rect, d)
	return z != 2 and (EITHER.has(type) or z == (0 if OUTDOORS.has(type) else 1))
