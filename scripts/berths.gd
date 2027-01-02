extends RefCounted
# Where a sensible captain puts things: the layout the test ships (scripts/test_ship.gd) and the career captain
# (scripts/career_captain.gd) share. Not used in ordinary play.
#
# Every deck is laid out alike. Cabins line both rails, a corridor runs in front of them, and another two squares wide runs
# down the middle. The two strips between are for everything else, doors on to a corridor, and so are the rails once the cabins
# are in. Every so often a way across is
# left open from rail to rail, always in the same column on every deck, and that is where the stairs and lifts go.

const Ships = preload("res://scripts/ships.gd")
const Cabins = preload("res://scripts/cabins.gd")


static func open_decks(g) -> Array:
	# The decks somebody can get to.
	var out: Array = [0]
	for d in range(1, g.decks):
		if g.levels.reached(d):
			out.append(d)
	return out


static func hungriest(g, type: String, decks: Array) -> int:
	# The deck with the most beds to each of these: a hundred people upstairs should not come down for the Toilets.
	var best: int = decks[0]
	var most := -1.0
	for d in decks:
		var beds := 0.0
		var have := 0.0
		for r in g.rooms:
			if g.deck_of(r.rect.position) == d:
				if g.BERTHS.has(r.type):
					beds += float(r.cap)
				elif r.type == type:
					have += 1.0
		var need: float = (beds + (12.0 if d == 0 else 0.0)) / (1.0 + have)
		if need > most:
			most = need
			best = d
	return best


static func slot(g, type: String, bad: Dictionary = {}, first: int = -1) -> Array:
	# [cell, door] of the next free place for one of these, or []. Deck `first` is looked at before the others; without one,
	# cabins fill the ship from the bottom and everything else goes where it is most wanted, away from the last one built.
	var decks: Array = open_decks(g)
	if first < 0 and not g.BERTHS.has(type):
		first = hungriest(g, type, decks)
	if decks.has(first):
		decks.erase(first)
		decks.push_front(first)
	var size: Vector2i = g.DEFS[type]["size"]
	var spine: Array = Ships.SPINE
	var rail: int = Ships.RAILS[1]
	for d in decks:
		var tries: Array = []
		var last: Array = []
		var spread := false
		if Ships.OUTDOORS.has(type):
			for x in range(Ships.starts(d) + 1, Ships.wall_at(d)):
				tries.append_array([[x, g.GH - 5, 2], [x, 1, 0]])
		else:
			if Cabins.SEASIDE.has(type):
				for inset in 4:
					for x in range(Ships.wall_at(d) + 1, g.hull_w):
						tries.append_array([[x, inset, 0], [x, g.GH - size.y - inset, 2]])
			else:
				spread = not g.BERTHS.has(type)
			for x in range(Ships.wall_at(d) + 1, g.hull_w):
				var blocks := false
				for q in Ships.WELLS:
					blocks = blocks or (q >= x and q < x + size.x)
				if not blocks:
					tries.append_array([[x, spine[0] - size.y, 0], [x, spine[1] + 1, 2], [x, 3, 2], [x, rail - size.y, 0]] if size.y <= spine[0] - 3 else [[x, 3, 2], [x, rail - size.y, 0]])
			if spread and size.y == 2:      # the rails, when the middle is full
				last = range(Ships.wall_at(d) + 1, g.hull_w).map(func(x): return [x, 0, 0]) + range(Ships.wall_at(d) + 1, g.hull_w).map(func(x): return [x, g.GH - 2, 2])
		var alike: Array = g.rooms.filter(func(r): return r.type == type and g.deck_of(r.rect.position) == d) if spread else []
		var best: Array = []
		var apart := -1.0
		if spread and Ships.BEAM > 14:      # on a long deck, as far apart as the cabins go and no further: nobody walks to the bow for the Toilets
			var reach := 0
			for r in g.rooms:
				if g.BERTHS.has(r.type) and g.deck_of(r.rect.position) == d:
					reach = maxi(reach, r.rect.end.x + 4)
			var close: Array = tries.filter(func(t): return t[0] <= reach)
			var far: Array = tries.filter(func(t): return t[0] > reach)
			tries = close if close.any(func(t): return g.can_place(type, Vector2i(t[0], t[1] + d * g.DECK_OFF), t[2])) else far
		for t in tries:
			var c := Vector2i(t[0], t[1] + d * g.DECK_OFF)
			if bad.has(c) or not g.can_place(type, c, t[2]) or g.find_path(g.GANGWAY + Vector2i(1, 0), g.entry_for(Rect2i(c, size), t[2])[0]).is_empty():
				continue
			if alike.is_empty():
				return [c, int(t[2])]
			var near := INF
			for r in alike:
				near = minf(near, Vector2(r.rect.position - c).length())
			if near > apart:
				apart = near
				best = [c, int(t[2])]
		if not best.is_empty():
			return best
		for t in last:
			var c := Vector2i(t[0], t[1] + d * g.DECK_OFF)
			if not bad.has(c) and g.can_place(type, c, t[2]) and not g.find_path(g.GANGWAY + Vector2i(1, 0), g.entry_for(Rect2i(c, size), t[2])[0]).is_empty():
				return [c, int(t[2])]
	return []


static func stair_spot(g, tool: String, from: int) -> Vector2i:
	# A stairwell for stairs up from deck `from`, or for a lift. (-1, -1) if they are all taken.
	var best := Vector2i(-1, -1)
	var most := 0
	for row in Ships.WELL_ROWS:
		for x in Ships.WELLS:
			var c := Vector2i(x, row + from * g.DECK_OFF)
			if not g.is_deck(c):
				continue
			if tool == "lift":
				var s: Array = g.levels.shaft(c)
				if not s.is_empty() and s[1] - s[0] > most:
					most = s[1] - s[0]
					best = c
			elif g.levels.flight(c) == [c, c + Vector2i(0, g.DECK_OFF)]:
				return c
	return best


static func climb(g, tool: String, from: int) -> bool:
	# Builds it there, with the game's own tool.
	var c: Vector2i = stair_spot(g, tool, from)
	if c.x < 0:
		return false
	var n: int = g.stairs.size()
	var links: int = flights(g)
	g.tool = tool
	g.paint(c)
	g.tool = ""
	return g.stairs.size() > n or flights(g) > links


static func flights(g) -> int:
	# Ways up, all told: each flight of stairs, and each deck a lift climbs.
	var n := 0
	for s in g.stairs:
		if g.stairs[s].has(s + Vector2i(0, g.DECK_OFF)):
			n += 1
	return n
