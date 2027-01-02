extends RefCounted
# Cruise Shipulator - the self-test for decks: what goes indoors and what goes outside, building upwards, and finding the way.
#
# Run with the others by `--autotest --savetest` (scripts/selftests.gd calls run()), on the real test ship. One line for each
# subject, ending in PASS or FAIL.

const Berths = preload("res://scripts/berths.gd")
const Cabins = preload("res://scripts/cabins.gd")
const Furniture = preload("res://scripts/furniture.gd")
const Ship3D = preload("res://scripts/ship3d.gd")
const PaxScript = preload("res://scripts/passenger.gd")
const PaxTypes = preload("res://scripts/passenger_types.gd")
const SaveGame = preload("res://scripts/savegame.gd")
const Ships = preload("res://scripts/ships.gd")

var g
var why := ""


func note(ok: bool, what: String) -> void:
	if not ok:
		why += " [" + what + "]"


func verdict(name: String, detail: String) -> void:
	print("%s TEST: %s  %s%s" % [name, "PASS" if why == "" else "FAIL", detail, why])
	why = ""


func empty_ship(decks: int, hull: int) -> void:
	g.phase = g.PH_PORT
	g.pax.clear()
	g.crew.clear()
	for r in g.rooms.duplicate():
		g.demolish(r)
	g.stairs.clear()
	g.lifts.clear()
	g.walls.clear()
	g.carpets.clear()
	g.levels.openings.clear()
	g.refit.set_level("hull", hull)
	g.apply_refit()
	g.decks = decks
	g.view_deck = 0
	g.money = 1e6
	g.rebuild_nav()


func run(game) -> void:
	g = game
	g.phase = g.PH_PORT
	g.save_game(96)
	places()
	wells()
	upwards()
	opening()
	next_ship()
	walk("stairs")
	walk("lift")
	clicks()
	partitions()
	cabins()
	g.load_game(96)
	SaveGame.remove(96)


func places() -> void:
	empty_ship(3, 2)
	var tried := 0
	for d in g.decks:
		var row: int = d * g.DECK_OFF
		var w: int = Ships.wall_at(d)
		for type in g.DEFS:
			var size: Vector2i = g.DEFS[type]["size"]
			var out := Vector2i(Ships.starts(d) + 1, row + 8)
			var inside := Vector2i(w + (6 if d == 0 else 2), row + 8)      # clear of the stairwells
			var across := Vector2i(w - 1, row + 8)
			var may_out: bool = type in ["pool", "bar", "buffet"]
			if size.x <= Ships.wall_at(d) - out.x - 1:      # the terraces are narrow: a Theatre would not fit on one anyway
				note(g.can_place(type, out, 2) == may_out, "%s outside on deck %d" % [type, d + 1])
				if not may_out:
					note(g.levels.refusal(type, out, 2) == "Needs a roof: build it indoors", "%s: the reason outside" % type)
			if type in ["cabins", "balcony", "suite"]:      # sold by the view: with their back to the sea, or not at all
				note(not g.can_place(type, inside, 2) and g.levels.refusal(type, inside, 2).begins_with("Needs the ship's side"), "%s away from the side on deck %d" % [type, d + 1])
				note(not g.can_place(type, Vector2i(w + 2, row), 1) and g.levels.refusal(type, Vector2i(w + 2, row), 1) == "Its door goes on the passage side: R turns it", "%s with its door the wrong way" % type)
				note(g.can_place(type, Vector2i(w + 2, row), 0) and g.can_place(type, Vector2i(w + 2, row + g.GH - size.y), 2), "%s along either side on deck %d" % [type, d + 1])
			else:
				note(g.can_place(type, inside, 2) == (type != "pool"), "%s inside on deck %d" % [type, d + 1])
			note(not g.can_place(type, across, 2), "%s across the wall" % type)
			tried += 3
		note(g.levels.refusal("pool", Vector2i(w + 2, row + 8), 2) == "Pools need open sky", "the Pool's reason")
		note(g.levels.refusal("bar", Vector2i(w - 1, row + 8), 2) == "The wall is in the way", "the wall's reason")
		note(not g.can_place("toilet", Vector2i(w + 1, row + 6), 2) and g.levels.refusal("toilet", Vector2i(w + 1, row + 6), 2) == "Leave the doorway clear", "the doorways stay clear")
		# Nobody walks through the wall, and everybody can get through the doors.
		for y in g.GH:
			var c := Vector2i(w, row + y)
			if g.is_deck(c):
				note(g.walkable(c) == Ships.DOORWAYS.has(y), "the wall on deck %d, row %d" % [d + 1, y])
		var path: Array = g.find_path(Vector2i(w - 2, row + 5), Vector2i(w + 3, row + 5))
		note(path.size() > 5 and path.all(func(c): return not g.levels.is_wall(c)), "round by the door on deck %d" % (d + 1))
	# The furniture outside costs nothing, blocks nobody and goes when something is built.
	var c0 := Vector2i(3, 9)
	note(g.levels.scenery.size() > 30 and g.levels.scenery.keys().all(func(c): return g.levels.outdoors(c) and g.walkable(c)), "loungers in the open only, and nobody blocked")
	var money: float = g.money
	var pool = g.place_room("pool", Vector2i(2, 9), 2)
	note(pool != null and g.money == money - float(g.DEFS["pool"]["cost"]) and not g.levels.scenery.has(c0), "a Pool in their place, at its own price")
	verdict("PLACES", "%d places tried on 3 decks" % tried)


func wells() -> void:
	# The stairwells: one above another on every ship, kept clear, and the only places for stairs and lifts.
	var seen := 0
	for hull in 3:
		empty_ship(3, hull)
		for x in Ships.WELLS:
			for y in Ships.WELL_ROWS:
				var at := Vector2i(x, y)
				if not g.levels.is_well(at):
					continue
				seen += 1
				for d in g.decks:
					var c: Vector2i = at + Vector2i(0, d * g.DECK_OFF)
					var inside: bool = x > Ships.wall_at(d)      # the terraces above are shorter than the deck below
					note(not inside or g.levels.is_well(c), "ship %d: the well at %s carries on to deck %d" % [hull, at, d + 1])
					if inside:
						note(not g.can_place("toilet", c + Vector2i.LEFT, 2) and g.levels.refusal("toilet", c + Vector2i.LEFT, 2) in ["This square is a stairwell", "The wall is in the way"], "nothing is built over %s" % c)
						note(g.walkable(c), "but %s can be walked over" % c)
	empty_ship(3, 2)
	g.money = 5000.0
	g.tool = "stairs"
	g.paint(Vector2i(37, 6))
	note(g.stairs.is_empty() and g.money == 5000.0, "no stairs a long way from a well")
	g.paint(Vector2i(34, 5))
	note(g.levels.linked(Vector2i(33, 4), Vector2i(33, 4 + g.DECK_OFF)) and g.money == 5000.0 - g.STAIR_COST, "a click beside a well means the well")
	g.tool = "lift"
	g.paint(Vector2i(33, 9))
	note(g.levels.lift_stops(Vector2i(33, 9)) == [0, 1, 2], "a lift in the other one, to every open deck")
	g.tool = "wall"
	g.paint(Vector2i(41, 4))
	note(not g.walls.has(Vector2i(41, 4)), "no wall across a well")
	g.tool = ""
	verdict("WELLS", "%d stairwells on 3 ships" % seen)


func upwards() -> void:
	empty_ship(1, 2)
	var made := 0
	for d in Ships.get_ship(2)["decks"]:
		# Fill the open-air part of this deck, then open the one above it.
		for type in ["pool", "bar", "buffet", "bar"]:
			for x in range(Ships.starts(d), Ships.wall_at(d)):
				for y in [1, 8]:
					if g.can_place(type, Vector2i(x, y + d * g.DECK_OFF), 2) and g.place_room(type, Vector2i(x, y + d * g.DECK_OFF), 2) != null:
						made += 1
		var had: int = g.rooms.size()
		if g.decks < g.most_decks():
			g.deck_button()
			g.deck_button()
			note(g.decks == d + 2 and g.view_deck == d + 1, "deck %d is open, and on the screen" % (d + 2))
		note(g.rooms.size() == had, "nothing lost under deck %d" % (d + 2))
		for r in g.rooms:
			for y in range(r.rect.position.y, r.rect.end.y):
				for x in range(r.rect.position.x, r.rect.end.x):
					var above: int = y - g.deck_of(Vector2i(x, y)) * g.DECK_OFF
					for up in range(g.deck_of(Vector2i(x, y)) + 1, g.decks):
						note(not g.is_deck(Vector2i(x, above + up * g.DECK_OFF)), "%s on deck %d is under deck %d" % [r.type, g.deck_of(Vector2i(x, y)) + 1, up + 1])
	var money: float = g.money
	g.deck_button()
	g.deck_button()
	note(g.decks == 5 and g.money == money, "and no sixth")
	verdict("UPWARDS", "%d rooms in the open on 5 decks, and nothing over any of them" % made)


func plating() -> Array:
	# Her outside, as drawn with nothing cut away: how far she reaches each way, and the squares there is deck on.
	g.outside = true
	var model = Ship3D.new()      # one of our own: a run without a window has none on show
	model.g = g
	model.hull(g.top_in_view())
	var mesh: Mesh = model.hull_node.mesh
	var box: AABB = mesh.get_aabb()
	var lit := 0      # its colours, boiled down to a number
	for i in mesh.get_surface_count():
		lit = hash([lit, mesh.surface_get_arrays(i)[Mesh.ARRAY_COLOR]])
	for n in [model.hull_node, model.plate, model.side, model]:
		n.free()
	g.outside = false
	var squares := 0
	for x in g.GW:
		for y in g.GT:
			squares += int(g.on_ship(Vector2i(x, y)))
	return [box, squares, lit]


func opening() -> void:
	# Every deck is there from the start, closed or open. Opening one changes what may be done on it, and nothing about her shape.
	for hull in 3:
		empty_ship(1, hull)
		var she: Array = plating()
		note(she[0].size.y > g.most_decks() * 1.5 and she[0].end.x > 60.0, "%s is drawn whole" % Ships.get_ship(hull)["name"])
		for d in range(1, g.most_decks()):
			var c := Vector2i(Ships.wall_at(d) + 3, 5 + d * g.DECK_OFF)
			note(g.on_ship(c) and not g.is_deck(c) and not g.can_place("bar", c, 2), "deck %d is there, and closed" % (d + 1))
			g.show_deck(d)
			note(g.view_deck == d and g.decks == d, "a closed deck can be looked at, and is still closed")
			note(g.mouse_tile(g.view.iso.to_view(g.centre(c))) == c or not g.is_deck(g.mouse_tile(g.view.iso.to_view(g.centre(c)))), "no click goes through deck %d" % (d + 1))
			var had: Array = [g.rooms.size(), g.stairs.size(), g.hull_w]
			var money: float = g.money
			var price: float = g.deck_price()
			g.phase = g.PH_SEA
			g.deck_button()
			g.deck_button()
			note(g.decks == d and g.money == money, "not at sea")
			g.phase = g.PH_PORT
			g.deck_button()
			g.deck_button()
			note(g.decks == d + 1 and g.money == money - price and g.is_deck(c), "deck %d opens for %d" % [d + 1, int(price)])
			note(had == [g.rooms.size(), g.stairs.size(), g.hull_w], "and nothing else moves")
			var now: Array = plating()
			note(now[0].is_equal_approx(she[0]) and now[1] == she[1], "she is the same shape with deck %d open" % (d + 1))
			note(now[2] != she[2], "but it can be seen that it is")
			she = now
	g.view_deck = 0
	verdict("OPENING", "3 ships whole from the start, and the same shape with every deck open")


func aboard() -> Dictionary:
	# Everything that has to come across when she is replaced by a bigger ship.
	return {"rooms": g.rooms.map(func(r): return "%s %s %d %s %.1f %.1f" % [r.type, r.rect, r.door, r.entry, r.wear, r.dirt]),
		"crew": g.crew.map(func(c): return "%s %s %d %s" % [c.name, c.role, c.wage, c.pos]), "stairs": str(g.stairs), "lifts": g.lifts.keys(),
		"walls": g.walls.keys(), "carpets": g.carpets.keys(), "decks": g.decks,
		"refits": g.refit.ids().filter(func(id): return id != "hull").map(func(id): return "%s %d" % [id, g.refit.level(id)]),
		"seats": g.pax_limit(), "beds": g.total_beds(), "money": g.money}


func next_ship() -> void:
	empty_ship(1, 0)
	g.refit.set_level("lifeboats", 2)
	g.refit.set_level("engines", 1)
	g.apply_refit()
	var names: Array = []
	for hull in 3:
		var she: Dictionary = Ships.get_ship(hull)
		note(g.hull_w == int(she["cols"]) and g.most_decks() == int(she["decks"]), "%s is her own length" % she["name"])
		names.append(she["name"])
		while g.decks < g.most_decks():
			g.money = 1e6
			g._on_refit_buy("hull")
			note(g.refit.level("hull") == hull and g.money == 1e6, "no new ship before deck %d" % (g.decks + 1))
			g.deck_button()
			g.deck_button()
			if g.decks == 2:
				Berths.climb(g, "lift", 0)
		for d in g.decks - 1:
			Berths.climb(g, "stairs", d)
		for type in ["cabins", "toilet", "pool", "bar", "cabins", "suite"]:
			for d in g.decks:
				var s: Array = Berths.slot(g, type, {}, d)
				if not s.is_empty():
					g.place_room(type, s[0], s[1])
		g.hire(["steward", "cleaner", "engineer"][hull])
		for r in g.rooms:
			r.wear = float(r.rect.position.x)
		g.tool = "carpet"
		for x in range(3, 9):
			g.paint(Vector2i(x, 7))
		g.tool = ""
		if hull == 2:
			note(g.refit.is_maxed("hull"), "and no bigger one")
			break
		g.money = 1e6
		var was: Dictionary = aboard()
		var cost: float = g.refit.next_cost("hull")
		g._on_refit_buy("hull")
		var now: Dictionary = aboard()
		note(g.refit.level("hull") == hull + 1 and now["money"] == 1e6 - cost, "bought, at the yard's price")
		now["money"] = was["money"]
		for k in was:
			note(str(was[k]) == str(now[k]), "%s come across to %s" % [k, Ships.get_ship(hull + 1)["name"]])
		note(g.rooms.all(func(r): return not g.find_path(g.GANGWAY + Vector2i(1, 0), r.entry).is_empty()), "every door can still be reached")
	note(names[0] != names[1] and names[1] != names[2], "three names")
	var most: int = g.rooms.size()
	g.refit.set_level("lifeboats", 0)
	verdict("NEW SHIP", "%d rooms aboard by the last" % most)


func walk(tool: String) -> void:
	# On foot from the gangway to the bow of deck 5, and back, by the game's own steps.
	empty_ship(5, 2)
	if tool == "lift":
		note(Berths.climb(g, "lift", 0) and g.lifts.size() == 1 and g.levels.lift_stops(g.lifts.keys()[0]) == [0, 1, 2, 3, 4], "one lift serves all five")
	else:
		for d in 4:
			note(Berths.climb(g, "stairs", d), "stairs from deck %d" % (d + 1))
	g.phase = g.PH_SEA
	var top := Vector2i(45, 6 + 4 * g.DECK_OFF)
	var p = PaxScript.new()
	p.type = PaxTypes.default_type()
	p.T = PaxTypes.get_type(p.type)
	p.checked_in = true
	p.pos = g.centre(g.GANGWAY + Vector2i(1, 0))
	for k in p.needs:
		p.needs[k] = 100.0
	g.pax.append(p)
	var took := 0.0
	var decks_seen := {}
	for goal in [top, g.GANGWAY + Vector2i(2, 0)]:
		note(g.start_walk(p, goal, "wander"), "a way to %s" % goal)
		var last: Vector2i = g.tile_of(p.pos)
		var there := false
		for i in 6000:
			g.rebuild_occ()
			g.clock += 0.05
			g.update_lifts(0.05)
			g.step_pax(p, 0.05)
			took += 0.05
			var c: Vector2i = g.tile_of(p.pos)
			if g.levels.is_wall(c):
				note(false, "through the wall at %s" % c)
				break
			if g.deck_of(c) != g.deck_of(last) and not g.levels.linked(last, c):
				note(false, "from %s to %s with no stairs" % [last, c])
				break
			if not p.riding:
				last = c
			decks_seen[g.deck_of(c)] = true
			if c == goal:
				there = true
				break
		note(there, "arrives at %s" % goal)
		p.state = g.ST_IDLE
	note(decks_seen.has(4) and decks_seen.has(0) and (tool == "lift" or decks_seen.size() == 5), "every deck on the way")
	g.pax.clear()
	verdict("%s 1 TO 5" % tool.to_upper(), "there and back in %d seconds" % int(took))


func clicks() -> void:
	# From every deck, at every zoom: each square that can be seen, on that deck or a terrace below it, is the one a click finds.
	empty_ship(5, 2)
	var view = g.view
	var tried := 0
	var wrong := 0
	for d in g.decks:
		g.view_deck = d
		view.whole = true
		view.look(1.0)
		while true:
			for e in d + 1:
				for x in range(Ships.starts(e), g.hull_w):
					for y in g.GH:
						var c := Vector2i(x, y + e * g.DECK_OFF)
						if g.is_deck(c) and g.seen(c):
							for off in [Vector2(-13, -13), Vector2(13, 13), Vector2(13, -13), Vector2(-13, 13)]:
								tried += 1
								wrong += int(g.mouse_tile(view.iso.to_view(g.centre(c) + off)) != c)
			var z: float = view.iso.zoom
			view.zoom_by(1.5, Vector2(640, 380))
			if is_equal_approx(z, view.iso.zoom):
				break
	view.whole = true
	g.view_deck = 0
	view.look(1.0)
	note(wrong == 0, "%d wrong" % wrong)
	verdict("CLICKS", "%d places on 5 decks" % tried)


func partitions() -> void:
	# What each wall of a room is drawn as: one partition between two rooms, never two and never none, and nothing full height
	# with a room behind it.
	empty_ship(3, 2)
	var built: Array = [g.place_room("cabins", Vector2i(18, 0), 0), g.place_room("cabins", Vector2i(21, 0), 0),      # side by side against the ship's side
		g.place_room("checkin", Vector2i(28, 6), 0), g.place_room("toilet", Vector2i(28, 4), 2),      # back to back
		g.place_room("bar", Vector2i(3, 5), 0), g.place_room("pool", Vector2i(2, 9), 2)]
	note(not built.has(null), "all six fit")
	if built.has(null):
		verdict("PARTITIONS", "")
		return
	var ship := Ship3D.new()
	ship.g = g
	var shared := 0
	for cut_down in [false, true]:
		for r in built:
			var said: PackedStringArray = ship.shell_key(r.type, r.rect, r.door, r.gap, [], cut_down).split(":")
			for side in 4:
				var way: Vector2i = [Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP, Vector2i.RIGHT][side]
				var long: int = r.rect.size.x if side % 2 == 0 else r.rect.size.y
				note(said[6 + side].length() == long, "%s: a letter for each square of side %d" % [r.type, side])
				for i in long:
					var c: Vector2i = r.rect.position + [Vector2i(i, r.rect.size.y - 1), Vector2i(0, i), Vector2i(i, 0), Vector2i(r.rect.size.x - 1, i)][side]
					var other = g.grid_room.get(c + way)
					var want := "l" if side < 2 else ("c" if cut_down else "f")
					if other != null and r.type != "pool" and other.type != "pool":
						want = "n" if side < 2 else "s"
						shared += int(side >= 2 and not cut_down)
					elif side >= 2 and not g.is_deck(c + way):
						want = "w" if side == 2 else "f"
					note(said[6 + side][i] == want, "%s side %d square %d is %s, not %s" % [r.type, side, i, said[6 + side][i], want])
	ship.free()
	note(shared == 4, "two squares of partition between the cabins and two behind the desk")
	verdict("PARTITIONS", "%d rooms, %d squares of shared wall" % [built.size(), shared])


func cabins() -> void:
	# The kinds of cabin: which way round they stand, what they charge, who gets which, and what their open side is drawn as.
	empty_ship(3, 1)
	var ways := 0
	for type in Cabins.SLEEPS:
		var size: Vector2i = g.DEFS[type]["size"]
		for door in [0, 2]:
			var gap: int = int(size.x / 2.0)
			var kit: Array = Furniture.standard(type, size, door)
			note(Furniture.serves(type, kit, int(g.DEFS[type]["cap"]), false) == int(Cabins.SLEEPS[type]) and int(g.DEFS[type]["cap"]) == int(Cabins.SLEEPS[type]), "%s sleeps %d" % [type, Furniture.seats(kit)])
			for i in kit.size():
				var others: Array = kit.slice(0, i) + kit.slice(i + 1)
				var no: String = Furniture.refusal(type, size, door, gap, others, kit[i])
				note(no == "", "%s door %d, %s: %s" % [type, door, kit[i][0], no])      # by the rules a player furnishes one by
			ways += 1
	var chair := ["deckchair", 0.6, 0.36, 0.0]      # clear of either doorway
	note(Furniture.refusal("balcony", Vector2i(4, 2), 0, 2, [], chair) == "" and Furniture.refusal("balcony", Vector2i(4, 2), 2, 2, [], chair) == "Balcony chairs go on the balcony", "the balcony is on the side away from the door")
	note(Furniture.refusal("balcony", Vector2i(4, 2), 0, 2, [], ["sofa", 2.0, 0.4, 0.0]) == "Only chairs on the balcony", "a sofa stays in")
	note(Furniture.refusal("cabins", Vector2i(8, 2), 0, 4, [["bunk", 0.5, 0.8, 0.0], ["bunk", 1.5, 0.8, 0.0]], ["bunk", 7.0, 0.8, 0.0]) == "It sleeps four at the most", "no dormitories")
	# One of each along the side, and an Inside Cabin where there is none.
	g.refit.set_level("lifeboats", 3)
	g.apply_refit()
	var built: Array = [g.place_room("cabins", Vector2i(14, 0), 0), g.place_room("balcony", Vector2i(17, 0), 0), g.place_room("balcony", Vector2i(14, 12), 2), g.place_room("inside", Vector2i(20, 3), 0), g.place_room("checkin", Vector2i(15, 4), 1)]
	note(not built.has(null), "one of each fits")
	if built.has(null):
		verdict("CABINS", "")
		return
	var ship := Ship3D.new()
	ship.g = g
	note(ship.shell_key("balcony", built[1].rect, 0).split(":")[8] == "bbbb" and ship.shell_key("balcony", built[2].rect, 2).split(":")[6] == "rrrr" and ship.shell_key("cabins", built[0].rect, 0).split(":")[8] == "www", "balconies are open to the sea on either side, and an Ocean View has windows")
	note(ship.balconies() == [[0, 0, 17, 21], [0, 2, 14, 18]], "and show on her outside where they are inside: %s" % str(ship.balconies()))
	ship.free()
	note(g.cabin_beds() == 12 and Cabins.sold(g, 6) == ["balcony", "balcony", "balcony", "balcony", "cabins", "cabins"] and Cabins.sold(g, 12).count("inside") == 4 and Cabins.sold(g, 99).size() == 12, "the best go first")
	note(is_equal_approx(Cabins.extra(Cabins.sold(g, 12)), 4 * 1.0 - 4 * 0.2), "four dearer fares and four cheaper")
	for flag in ["crew_warned", "stairs_warned", "loss_warned", "prov_warned", "wear_warned"]:
		g.set(flag, true)
	g.reputation = 100.0
	g.demand = 1.0
	g.hire("steward")
	var guess: float = float(g.forecast()["income"])
	g.start_voyage()
	var due := 0.0
	for i in g.v_n:
		g.spawn_passenger()
	for p in g.pax:
		note(p.cabin != null and p.cabin.type == p.berth, "everybody sleeps in what they paid for")
		due += g.ticket_price * float(p.T["fare"]) * Cabins.fare(p.berth, p.type)
	note(g.phase == g.PH_BOARDING and g.pax.size() == g.v_n and g.v_n > 4 and is_equal_approx(due, g.v_tickets), "tickets for %d come to $%d, and $%d was taken (%s)" % [g.pax.size(), int(due), int(g.v_tickets), g.lbl_tannoy.text])
	note(guess > g.v_n * g.quote_ticket(), "and the forecast knew")
	g.pax.clear()
	g.phase = g.PH_PORT
	# Two Ocean Views side by side make room for a Suite; a Balcony Cabin between them does not.
	note(Cabins.find_pair(g.rooms, 6).is_empty(), "no pair yet")
	var pair: Array = [g.place_room("cabins", Vector2i(26, 0), 0), g.place_room("cabins", Vector2i(29, 0), 0)]
	note(not pair.has(null) and Cabins.find_pair(g.rooms, 6).size() == 2, "a pair")
	for r in Cabins.find_pair(g.rooms, 6):
		g.demolish(r)
	note(g.place_room("suite", Vector2i(26, 0), 0) != null, "and a Suite where they stood")
	# The brief's own check: four cabins in a row and a restaurant, every door reached, one partition between neighbours.
	empty_ship(3, 2)
	var row: Array = [18, 21, 24, 27].map(func(x): return g.place_room("cabins", Vector2i(x, 0), 0))
	row.append(g.place_room("buffet", Vector2i(20, 3), 2))
	note(not row.has(null), "four cabins and a Buffet across the passage")
	if not row.has(null):
		var ship2 := Ship3D.new()
		ship2.g = g
		for i in row.size():
			note(not g.find_path(g.GANGWAY + Vector2i(1, 0), row[i].entry).is_empty(), "the way to %s %d" % [row[i].type, i])
			var said: PackedStringArray = ship2.shell_key(row[i].type, row[i].rect, row[i].door, row[i].gap).split(":")
			if i < 4:
				note(said[7] == ("nn" if i > 0 else "ll") and said[9] == ("ss" if i < 3 else "ff"), "one partition either side of cabin %d: %s, %s" % [i, said[7], said[9]])
		ship2.free()
	verdict("CABINS", "4 kinds, %d ways round" % ways)
