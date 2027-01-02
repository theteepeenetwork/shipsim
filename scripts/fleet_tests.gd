extends "res://scripts/furniture_tests.gd"
# Cruise Shipulator - the self-test for the fleet (scripts/fleet.gd): buying a ship, changing command, captains, and the save.
#
# Run with the others by `--autotest --savetest` (scripts/selftests.gd calls run()). One line for each subject, ending in PASS or FAIL.

const Fleet = preload("res://scripts/fleet.gd")
const ShoreLeave = preload("res://scripts/shore_leave.gd")


func run(game) -> void:
	g = game
	g.phase = g.PH_PORT
	g.save_game(96)
	var was: Array = [g.life.on, g.advice.on]
	buying()
	command()
	hulls()
	captains()
	advised()
	g.life.on = was[0]
	g.advice.on = was[1]
	g.load_game(96)
	SaveGame.remove(96)


func ship() -> void:
	# A small ship fit to sail, and nobody else in the company.
	empty_ship(3, 0)
	g.fleet.load_state({})
	g.charters.taken = false
	g.money = 1e6
	g.reputation = 70.0
	g.demand = 0.9
	g.stops = ["flipflop_cay"]
	g.place_room("checkin", Vector2i(15, 4), 1)
	g.place_room("buffet", Vector2i(18, 3), 0)
	g.place_room("toilet", Vector2i(23, 4), 0)
	g.place_room("bar", Vector2i(26, 4), 0)
	for x in [13, 16, 19, 22, 25, 28]:
		g.place_room("cabins", Vector2i(x, 0), 0, true)
	for job in ["steward", "steward", "steward", "cleaner"]:
		g.hire(job)
	g.refit.set_level("lifeboats", 1)
	g.apply_refit()


func papers() -> String:
	# Everything that is the ship's own, as a save would put it.
	var d: Dictionary = JSON.parse_string(JSON.stringify(g.save_data()))
	for k in Fleet.COMPANY:
		d.erase(k)
	return JSON.stringify(d)


func buying() -> void:
	ship()
	for hull in 3:
		g.money = Fleet.PRICES[hull] - 1.0
		note(g.fleet.buy(g, hull) == -1 and g.fleet.ships.size() == hull + 1, "class %d is not given away" % hull)
		g.money = Fleet.PRICES[hull]
		note(g.fleet.buy(g, hull) == hull + 1 and g.money == 0.0, "class %d at the yard's price" % hull)
	note(g.fleet.at == 0 and g.rooms.size() == 10, "and this ship is as she was")
	g.money = 1e6
	while not g.fleet.full():
		g.fleet.buy(g, 0)
	note(g.fleet.buy(g, 0) == -1 and g.money == 1e6 - 2 * Fleet.PRICES[0], "six berths")
	var names := {}
	for s in g.fleet.ships:
		names[s["name"]] = true
	note(names.size() == 6, str(names.keys()))
	g.fleet_panel.show_fleet()
	var sz: Vector2 = g.fleet_panel.card.get_combined_minimum_size()
	note(sz.x <= 1240.0 and sz.y <= 750.0, "six ships fit on the desk: %s" % str(sz))
	note(g.fleet_panel.commands[0].disabled and not g.fleet_panel.commands[1].disabled and g.fleet_panel.buys.all(func(b): return b.disabled), "the buttons know")
	g.fleet_panel.close()
	verdict("FLEET BUYING", "three classes, %d berths" % Fleet.MOST)


func command() -> void:
	ship()
	g.ashore.clear()
	g.hire("engineer")
	g.ashore.append(g.crew.pop_back())
	var big: int = g.fleet.buy(g, 1)
	var mine: String = papers()
	var purse: float = g.money
	g.fleet_panel.show_fleet()
	g.fleet_panel.commands[big].pressed.emit()
	note(not g.fleet_panel.visible and g.fleet.at == big and g.fleet.title() == "Duchess of Bilge", "in command of %s" % g.fleet.title())
	note(g.rooms.is_empty() and g.crew.is_empty() and g.hull_w == 50 and g.most_decks() == 4 and g.decks == 1 and g.money == purse, "bare, and nothing to pay")
	note(g.ashore.size() == 1, "whoever was on shore leave is there to be called back")
	note(g.refit.max_level("lifeboats") == 4 and g.refit.level("lifeboats") == 0, "lifeboats for her class")
	ShoreLeave.recall_all(g)
	note(g.crew.size() == 1 and g.ashore.is_empty(), "to this ship")
	g.place_room("checkin", Vector2i(15, 4), 1)
	g.place_room("cabins", Vector2i(44, 0), 0)
	var hers: String = papers()
	g.money -= 500.0
	note(g.fleet.command(g, 0) and papers() == mine, "the first ship is exactly as she was left")
	note(g.fleet.command(g, big) and papers() == hers, "and so is the second")
	note(g.rooms.all(func(r): return r.rect.end.x <= g.hull_w), "every room is on deck")
	# An accepted commission waits aboard the ship that took it: no captain sails it, and it is there when you come back.
	var post: bool = g.charters.on      # off under --autotest
	g.charters.on = true
	g.charters.offer = str(g.charters.CHARTERS[0]["id"])
	g.charters.accept(g)
	var letter: String = JSON.stringify(g.charters.save_state())
	note(g.charters.taken and g.fleet.command(g, 0) and not g.charters.taken, "a commission does not hold you aboard, and does not follow you")
	g.schedule = [0, 0, 0]
	var till: float = g.money
	note(g.fleet.ships[big]["why"].contains("charter") and g.fleet.home(g).contains("stayed in port") and g.money == till, "she waits in port with it")
	g.schedule = []
	note(g.fleet.command(g, big) and g.charters.taken and JSON.stringify(g.charters.save_state()) == letter, "and it is there when you come back")
	g.charters.taken = false
	g.charters.offer = ""
	g.charters.larder(g)
	g.charters.on = post
	hers = papers()
	g.phase = g.PH_SEA
	note(not g.fleet.command(g, 0) and g.fleet.buy(g, 0) == -1, "nor at sea")
	g.phase = g.PH_PORT
	var all: String = JSON.stringify(g.fleet.save_state())
	g.save_game(95)
	g.fleet.load_state({})
	g.load_game(95)
	SaveGame.remove(95)
	note(JSON.stringify(JSON.parse_string(JSON.stringify(g.fleet.save_state()))) == JSON.stringify(JSON.parse_string(all)), "the save has them all")
	note(papers() == hers, "and the one in hand")
	g.fleet.load_state({"at": 3, "ships": ["rubbish", {"blob": 7}, {"name": 5, "blob": {}}]})
	note(g.fleet.ships.size() == 1 and g.fleet.at == 0, "junk in a save is one ship")
	verdict("FLEET COMMAND", "there and back, and through a save")


func hulls() -> void:
	# Each class has a hull of her own (scripts/ships.gd): the deck, the ways through it and the save must all agree on it.
	ship()
	var size := Vector2i(g.GH, g.hull_w)
	g.new_hulls = true
	for hull in 3:
		g.money = 1e6
		var i: int = g.fleet.buy(g, hull)
		note(g.fleet.command(g, i), "class %d takes her captain" % hull)
		var want: Array = Ships.get_ship(hull)["hull"]
		note(g.GH == want[0] and g.hull_w == want[2] and g.wide, "class %d is %d by %d" % [hull, g.GH, g.hull_w])
		note(g.astar.region.size == Vector2i(g.GW, g.GT) and g.GW >= g.hull_w, "class %d: the grid covers her" % hull)
		g.charters.taken = false
		g.money = 1e6
		while g.decks < g.most_decks():
			g.open_deck()
			note(Berths.climb(g, "stairs", g.decks - 2), "class %d: stairs to deck %d" % [hull, g.decks])
		for d in g.decks:      # both ends of both passages and of the middle can be walked to
			for y in [Ships.RAILS[0], Ships.SPINE[0], Ships.SPINE[1], Ships.RAILS[1]]:
				var c := Vector2i(g.hull_w - 1, y + d * g.DECK_OFF)
				while not g.is_deck(c):
					c.x -= 1
				note(not g.find_path(g.GANGWAY, c).is_empty(), "class %d: no way to %s" % [hull, str(c)])
		for side in [[0, 0], [g.GH - 2, 2]]:      # a cabin against either rail, and one of everything that is not a cabin
			note(g.place_room("cabins", Vector2i(20, side[0]), side[1], true) != null, "class %d: a cabin at row %d" % [hull, side[0]])
		for type in ["checkin", "buffet", "toilet", "bar", "pool"]:
			var at: Array = Berths.slot(g, type)
			note(not at.is_empty() and g.place_room(type, at[0], at[1], true) != null, "class %d: a berth for the %s" % [hull, type])
		g.refit.set_level("gangway", g.refit.max_level("gangway"))
		note(g.gangs.gates(g).size() == 4, "class %d: four gangways" % hull)
		var before: String = papers()
		var home: int = g.fleet.at
		note(g.fleet.command(g, 0) and Vector2i(g.GH, g.hull_w) == size, "class %d: back to the first ship, as she was" % hull)
		note(g.fleet.command(g, home) and papers() == before, "class %d: and there again, with nothing moved" % hull)
		g.fleet.command(g, 0)
	var blob: Dictionary = g.fleet.ships[3]["blob"]      # a ship from before this keeps the hull she was built on
	blob.erase("wide")
	blob["rooms"] = []
	note(g.fleet.command(g, 3) and g.GH == 14 and g.hull_w == 60 and not g.wide, "an old large ship is still 14 by 60")
	g.fleet.command(g, 0)
	g.new_hulls = false
	verdict("FLEET HULLS", "14 by 40, 18 by 60, 22 by 76, and the old ones as they were")


func captains() -> void:
	ship()
	g.life.on = true
	g.life.load_state({"seen": ["flipflop_cay"]})
	var fc: float = float(g.forecast()["net"])
	note(fc > 0.0, "she pays her way: %d" % int(fc))
	var other: int = g.fleet.buy(g, 1)
	g.fleet.command(g, other)
	var she: Dictionary = g.fleet.ships[0]
	note(she["table"].size() == 11 and she["why"] == "", str(she["why"]))
	var e: Dictionary = g.fleet.expect(she)
	note(absf(float(e["net"]) - fc) < maxf(500.0, fc * 0.3), "%d expected, %d forecast" % [int(e["net"]), int(fc)])
	g.schedule = [0, 0, 0]
	g.voyage = 3
	var was: float = g.money
	var line: String = g.fleet.home(g)
	var made: int = int(she["last"]["made"])
	note(made > 0 and g.money == was + made and line.begins_with("Fleet: Plucky Duckling $"), line)
	note(float(she["blob"]["rating"]) > 0.0 and g.fleet.ships.size() == 2, "rated %s" % str(she["blob"]["rating"]))
	# Twice as many days, twice the money, and the same dice fall the same way.
	var a: Dictionary = she.duplicate(true)
	var b: Dictionary = she.duplicate(true)
	note(absi(int(g.fleet.sail(a, 6, 9)["made"]) - 2 * int(g.fleet.sail(b, 3, 9)["made"])) <= 1, "by the day")
	# The same route without a rest goes stale for a captain too, and he stops when it no longer pays.
	var first: float = float(g.fleet.expect(she)["net"])
	for i in 6:
		g.fleet.sail(she, 3, i)
	note(float(g.fleet.expect(she)["net"]) < first, "stale: %d from %d" % [int(g.fleet.expect(she)["net"]), int(first)])
	for row in she["table"]:
		row[0] = -50.0
	was = g.money
	note(g.fleet.home(g).contains("stayed in port") and g.money == was, "no captain sails at a loss")
	g.fleet_panel.show_fleet()
	g.fleet_panel.close()
	# The ship in hand, with nobody at the desk, does not sail either.
	g.fleet.command(g, 0)
	note(g.fleet.ships[1]["why"] == "she has no cabins yet" and g.fleet.expect(g.fleet.ships[1])["why"] == "she has no cabins yet", "nor one with no cabins")
	g.schedule = []
	verdict("FLEET CAPTAINS", line.strip_edges())


func advised() -> void:
	# The Purser names a second ship once this one is full to her last lifeboat, and not before.
	ship()
	g.demand = 1.0
	note(g.advice.another_ship(g).is_empty(), "not while there is room")
	g.refit.set_level("lifeboats", 5)
	g.refit.boats_most = 2
	g.refit.set_level("lifeboats", 2)
	note(g.pax_limit() == 80 and g.refit.is_maxed("lifeboats"), "80 seats and no more on a small ship")
	for d in 2:
		for x in range(13, 37, 3):
			if g.total_beds() < 80:
				g.place_room("cabins", Vector2i(x, 12 + d * g.DECK_OFF), 2, true)
	for x in range(20, 37, 3):
		if g.total_beds() < 80:
			g.place_room("cabins", Vector2i(x, g.DECK_OFF), 0, true)
	var a: Dictionary = g.advice.another_ship(g)
	note(g.total_beds() >= 77 and not a.is_empty() and a["do"] == ["ship", 1] and a["price"] == Fleet.PRICES[1] + Fleet.FIT_OUT, "%d beds: %s" % [g.total_beds(), str(a)])
	g.fleet.buy(g, 1)
	note(int(g.advice.another_ship(g).get("price", 0)) == int(Fleet.PRICES[2] + Fleet.FIT_OUT), "then a large one")
	g.fleet.buy(g, 2)
	note(g.advice.another_ship(g).is_empty(), "and then no more")
	verdict("FLEET ADVICE", "")
