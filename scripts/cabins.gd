extends RefCounted
# Cruise Shipulator - the kinds of cabin, and who sleeps where.
#
# An Inside Cabin has no window, so it goes anywhere indoors, and is cheap to build, to run and to sail in. An Ocean View
# has windows, a Balcony Cabin a balcony, and a Suite (scripts/suites.gd) both and more: those three stand against the ship's
# side with their door on the side away from it, so what a room is sold as is what it has.
#
# Reputation decides how many people come (game.gd's fill()). They take the best cabins first, so a dearer cabin is sold
# before a cheaper one and the ones left empty are the plain ones. The kind of cabin changes the fare and the mood they
# start in and nothing else. A ship with only Ocean Views plays as every ship did before there was a choice.

const KINDS := ["balcony", "cabins", "inside"]            # the best first. "cabins" is the Ocean View, from when there was one kind
const SEASIDE := ["cabins", "balcony", "suite"]           # against the ship's side
const TERRACE := ["balcony", "suite"]                     # and with a balcony along it
const SLEEPS := {"inside": 4, "cabins": 4, "balcony": 2, "suite": 2}      # at the most, however big: a cabin is not a dormitory
const SIZE := {"inside": Vector2i(2, 3), "cabins": Vector2i(3, 2), "balcony": Vector2i(4, 2), "suite": Vector2i(6, 2)}
const FARE := {"inside": 0.8, "cabins": 1.0, "balcony": 2.0}
const CROWDS := ["family", "party"]                        # who travels by the cabinful; everybody else comes as couples
const CROWD_BALCONY := 1.6                                # a balcony is for two: a couple pays double for one, a parent and child less
const CHEER := {"inside": -3.0, "cabins": 0.0, "balcony": 5.0}
const ABOUT := {
	"inside": "No window, so it goes anywhere indoors. Cheap to build and run; its guests pay less and start a little glum.",
	"cabins": "A double bed, a bunk and a washroom, with windows on the sea. It stands against the ship's side.",
	"balcony": "What couples ask for first, and pay double for. They start cheerful. It stands against the ship's side, balcony outwards.",
}


static func fits(g, type: String, rect: Rect2i, door: int) -> bool:
	# Nothing but sea on the far side from the door, for a room that is sold by its view.
	if not SEASIDE.has(type):
		return true
	if door != 0 and door != 2:
		return false
	var row: int = rect.position.y - 1 if door == 0 else rect.end.y
	for x in range(rect.position.x, rect.end.x):
		if g.is_deck(Vector2i(x, row)):
			return false
	return true


static func refusal(g, type: String, rect: Rect2i, door: int) -> String:
	# Why it may not stand there, or "".
	if door >= 0 and fits(g, type, rect, door):
		return ""
	if fits(g, type, rect, 0) or fits(g, type, rect, 2):
		return "Its door goes on the passage side: R turns it" if door >= 0 else ""
	return "Needs the ship's side, for its %s" % ("balcony" if TERRACE.has(type) else "windows")


static func size_of(type: String) -> Vector2i:
	return SIZE[type]


static func fare(type: String, who: String = "") -> float:
	return CROWD_BALCONY if type == "balcony" and CROWDS.has(who) else float(FARE.get(type, 1.0))


static func cheer(type: String) -> float:
	return float(CHEER.get(type, 0.0))


static func beds(g, type: String) -> int:
	var n := 0
	for r in g.rooms:
		if r.type == type:
			n += int(r.cap)
	return n


static func sold(g, guests: int) -> Array:
	# The kind of cabin each of this many guests has booked, the best first. Suite guests are not counted among them.
	var out: Array = []
	for kind in KINDS:
		for i in mini(beds(g, kind), guests - out.size()):
			out.append(kind)
	return out


static func extra(kinds: Array, couples: float = INF) -> float:
	# How many ordinary fares these bring in over one each, with this many guests who come as couples to have the balconies.
	var n := 0.0
	for kind in kinds:
		n += fare(kind) - 1.0
	return n - maxf(0.0, kinds.count("balcony") - couples) * (fare("balcony") - CROWD_BALCONY)


static func find_pair(rooms: Array, width: int) -> Array:
	# Two Ocean Views side by side with room between them for a Suite where they stand: the last such pair to be built, or [].
	for i in range(rooms.size() - 1, 0, -1):
		for j in range(i - 1, -1, -1):
			var a = rooms[i]
			var b = rooms[j]
			if a.type == "cabins" and b.type == "cabins" and a.door == b.door and a.rect.position.y == b.rect.position.y and a.rect.size.y == b.rect.size.y:
				var both: Rect2i = a.rect.merge(b.rect)
				if both.size.x == a.rect.size.x + b.rect.size.x and both.size.x >= width:
					return [a, b]
	return []
