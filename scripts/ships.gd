extends RefCounted
# Cruise Shipulator - the ships the yard sells, and the shape they share. Facts only: no nodes, no state.
#
# A ship is a stack of decks. Each has an open part at the stern, where the gangway is, and an inside part forward of a
# wall with doorways in it. The next deck up stands on the inside part of the one below, so it starts further forward and
# never covers anything built in the open. All three share one hull, BEAM across and LENGTH long: a bigger ship opens more of
# it, further forward, so moving to one leaves every square where it was.
#
# All her decks are there from the day she is launched. The lowest is open; the rest are closed up until they are paid for,
# and opening one changes nothing about her shape. How many are open is game.gd's `decks`.
#
# Which ship she is is the level of the dock's "hull" (scripts/refit.gd): 0 small, 1 medium, 2 large. It is settled when she
# is bought: a bigger ship is another ship, beside this one (scripts/fleet.gd).

const BEAM := 14         # rows of deck across her
const LENGTH := 70       # and how long she is, stern to stem, whichever ship she is: five times her beam
const SHOULDER := 0.66   # how far along she begins to narrow
const FLARE := 2.7       # and how full she is after that: more is fuller
const RAILS := [2, 11]   # the corridors in front of the cabins
const SPINE := [6, 7]    # and the one down the middle
const OPEN := 12         # columns of open deck on the lowest deck
const STEP := 6          # and how much further forward the wall stands on each deck above. All three ships must agree, or rooms could not come across
const MOST := 5          # decks on the biggest ship
const DOORWAYS := [2, 6, 7, 11]      # rows with a way through the wall: along both corridors by the rails, and two abreast in the middle
const WELLS := [17, 25, 33, 41, 49, 56]      # columns with stairwells in them, and the rows those are in: the only places for stairs
const WELL_ROWS := [4, 9]                   # and lifts, one above another on every deck, and never built over

const SHIPS := [      # boats: how many times her lifeboats can be added to, which is 80, 150 or 200 seats. cols: how far forward she can be built on. paint: the band round the hull, and below the water
	{"id": "small", "name": "Plucky Duckling", "size": "small", "cols": 40, "decks": 3, "boats": 2, "paint": ["2f6fd0", "24477f"]},
	{"id": "medium", "name": "Duchess of Bilge", "size": "medium", "cols": 50, "decks": 4, "boats": 4, "paint": ["1f9a86", "14594f"]},
	{"id": "large", "name": "Queen Mildred the Second", "size": "large", "cols": 60, "decks": 5, "boats": 5, "paint": ["b8323f", "6e1f2b"]},
]
const DECK_COST := [0.0, 4000.0, 12000.0, 15000.0, 20000.0]      # to open the second deck, the third and so on

const OUTDOORS := ["pool"]               # open sky only
const EITHER := ["bar", "buffet"]        # everything else belongs indoors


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
