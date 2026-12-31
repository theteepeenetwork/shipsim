extends RefCounted
# Taking back what was just built, for all of the money: Ctrl+Z (Cmd+Z on a Mac), or the button over the Build shelf.
#
# Only while she is tied up at home, and only what was built since she got there: once she has sailed it has been used, and
# the bulldozer and its half of the money are all there is. A row laid in one drag comes back in one go. What was
# rearranged, bulldozed or exchanged since is left alone, and so is anything a goal has already been paid for.

const ShelfButton = preload("res://scripts/shelf_button.gd")
const KEPT := 30

var g
var steps: Array = []        # each {"rooms": [[room, price, kit, door, gap]], "carpet": [squares it was laid over], "goal": bool}
var laying := false          # a row is going down: every room is part of the same step


func setup(game) -> void:
	g = game


func open_step() -> void:
	laying = true
	steps.append({"rooms": [], "carpet": [], "goal": false})


func close_step() -> void:
	laying = false


func built(r, price: float, carpet: Array, goal: bool) -> void:
	# place_room() has sold a room.
	if g.phase != g.PH_PORT:
		return
	if not laying:
		steps.append({"rooms": [], "carpet": [], "goal": false})
	var s: Dictionary = steps[-1]
	s["rooms"].append([r, price, r.kit.duplicate(true), r.door, r.gap])
	s["carpet"].append_array(carpet)
	s["goal"] = s["goal"] or goal
	if steps.size() > KEPT:
		steps.pop_front()


func forget() -> void:
	steps.clear()


func last() -> Dictionary:
	# The step that would be taken back, or {}. Any that no longer stand as they were built are dropped on the way.
	if g.phase != g.PH_PORT:
		return {}
	while not steps.is_empty():
		var s: Dictionary = steps[-1]
		if not s["rooms"].is_empty() and s["rooms"].all(func(e): return g.rooms.has(e[0]) and e[0].kit == e[2] and e[0].door == e[3] and e[0].gap == e[4]):
			return s
		steps.pop_back()
	return {}


static func price(s: Dictionary) -> float:
	var sum := 0.0
	for e in s["rooms"]:
		sum += float(e[1])
	return sum


static func bill(s: Dictionary) -> String:
	return "$" + ShelfButton.commas(roundi(price(s)))


func title(s: Dictionary) -> String:
	var n: int = s["rooms"].size()
	var name: String = g.DEFS[s["rooms"][0][0].type]["name"]
	return name if n == 1 else "%d %ss" % [n, name]


func refusal() -> String:
	# Why nothing can be taken back, or "".
	if g.phase != g.PH_PORT:
		return "It has put to sea now. The bulldozer pays half, once we are home"
	var s: Dictionary = last()
	if s.is_empty():
		return "There is nothing to undo"
	return "Head office has paid you a bonus for that one, so it stays built" if s["goal"] else ""


func go() -> bool:
	var no: String = refusal()
	if no != "":
		g.announce_text(no + ".")
		g.sfx("error")
		return false
	var s: Dictionary = last()
	var said: String = "Undone: %s. %s back." % [title(s), bill(s)]
	steps.pop_back()
	for e in s["rooms"]:
		var before: float = g.money
		g.demolish(e[0])      # pays half
		g.money = before + float(e[1])
	for c in s["carpet"]:
		if g.walkable(c):
			g.carpets[c] = true
	g.rebuild_nav()
	g.announce_text(said)
	return true
