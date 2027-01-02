extends "res://scripts/furniture_tests.gd"
# Cruise Shipulator - the self-test for who shares a cabin (scripts/parties.gd): one party to each, and never a stranger.
#
# Run with the others by `--autotest --savetest` (scripts/selftests.gd calls run()). One line for each subject, ending in PASS or FAIL.

const Parties = preload("res://scripts/parties.gd")


func run(game) -> void:
	g = game
	g.phase = g.PH_PORT
	g.save_game(96)
	sizes()
	booking()
	sailing()
	g.load_game(96)
	SaveGame.remove(96)


func sizes() -> void:
	# Everybody has a bed, whatever the cabins and however many come.
	note(Parties.sizes([4, 4, 4, 4], 8, 0) == [2, 2, 2, 2], "couples, with room to spare")
	note(Parties.sizes([4, 4, 4, 4], 10, 1) == [4, 2, 2, 2], "a family and three couples")
	note(Parties.sizes([4, 4, 4, 4], 16, 0) == [4, 4, 4, 4], "a full ship")
	note(Parties.sizes([4, 4], 3, 0) == [3, 0], "three are a family, not a couple and one over")
	note(Parties.sizes([2, 2], 3, 5) == [2, 1], "but not where there are two beds")
	var tried := 0
	for caps in [[4, 4, 4], [4, 4, 2, 2, 2], [4, 3, 2, 1], [2, 2, 2], [1, 1], [4]]:
		var beds: int = caps.reduce(func(a, b): return a + b, 0)
		for heads in beds + 1:
			for crowds in 4:
				var got: Array = Parties.sizes(caps, heads, crowds)
				var sum: int = got.reduce(func(a, b): return a + b, 0)
				var fit := true
				for i in caps.size():
					fit = fit and got[i] >= 0 and got[i] <= caps[i]
				tried += 1
				if sum != heads or not fit:
					note(false, "%d into %s went %s" % [heads, str(caps), str(got)])
	verdict("PARTY SIZES", "%d ways of filling six rows of cabins" % tried)


func fleet() -> void:
	# Five four-berth cabins and three balconies: 26 beds.
	empty_ship(3, 1)
	for x in [17, 20, 23, 26]:
		g.place_room("cabins", Vector2i(x, 0), 0, true)
	g.place_room("inside", Vector2i(20, 3), 0, true)
	for x in [17, 21, 25]:
		g.place_room("balcony", Vector2i(x, 12), 2, true)
	note(g.cabin_beds() == 26, "26 beds, not %d" % g.cabin_beds())


func booking() -> void:
	fleet()
	var mix: Array = []
	for id in PaxTypes.ids():
		for i in 4:
			mix.append(id)
	var alone := 0
	for heads in range(1, 27):
		var kinds: Array = Cabins.sold(g, heads)
		var all: Array = Parties.book(g.rooms, kinds, mix.slice(0, heads))
		var rooms := {}
		var paid := {}
		for one in all:
			note(not rooms.has(one["room"]) and int(one["size"]) <= one["room"].cap and str(one["type"]) != "", "one party to a cabin, and beds for them")
			rooms[one["room"]] = true
			paid[one["room"].type] = int(paid.get(one["room"].type, 0)) + int(one["size"])
			alone += 1 if int(one["size"]) == 1 else 0
		for kind in Cabins.KINDS:
			note(int(paid.get(kind, 0)) == kinds.count(kind), "%d aboard: %d pay for %s, not %d" % [heads, int(paid.get(kind, 0)), kind, kinds.count(kind)])
	# Families have the four-berths while there are any to have, and couples the balconies.
	var crowd: Array = []
	for i in 8:
		crowd.append("family")
	for i in 6:
		crowd.append("culture")
	for one in Parties.book(g.rooms, Cabins.sold(g, 14), crowd):
		note((str(one["type"]) == "family") == (one["room"].cap > 2), "%d %s in a cabin for %d" % [int(one["size"]), one["type"], one["room"].cap])
	# And nobody comes more often than they booked: over many cruises on a small ship, each type's share is what it was.
	empty_ship(1, 0)
	for x in [17, 20, 23]:
		g.place_room("cabins", Vector2i(x, 0), 0, true)
	g.place_room("inside", Vector2i(20, 3), 0, true)
	var booked := {}
	var came := {}
	var weights := {"pensioner": 0.2, "family": 0.25, "party": 0.15, "roller": 0.1, "culture": 0.1, "pincher": 0.2}
	for i in 3000:
		var heads: int = 11 + i % 6
		var rolled: Array = PaxTypes.roll_mix(weights, heads)
		for id in rolled:
			booked[id] = int(booked.get(id, 0)) + 1
		for one in Parties.book(g.rooms, Cabins.sold(g, heads), rolled):
			came[one["type"]] = int(came.get(one["type"], 0)) + int(one["size"])
	for id in weights:
		note(absf(int(came.get(id, 0)) - int(booked[id])) / 40500.0 < 0.025, "%s: %d booked and %d came" % [id, int(booked[id]), int(came.get(id, 0))])
	print("PARTY SHARES booked %s, came %s" % [str(booked), str(came)])
	verdict("PARTY BOOKING", "1 to 26 aboard, %d travelling alone" % alone)


func sailing() -> void:
	fleet()
	g.place_room("checkin", Vector2i(15, 4), 1, true)
	for flag in ["crew_warned", "stairs_warned", "loss_warned", "prov_warned", "wear_warned"]:
		g.set(flag, true)
	g.reputation = 70.0
	g.demand = 0.7
	g.hire("steward")
	var due: int = g.bookings()
	g.start_voyage()
	note(g.phase == g.PH_BOARDING and g.v_n == due, "as many come as ever did: %d" % due)
	while g.to_spawn > 0:
		g.to_spawn -= 1
		g.spawn_passenger()
	var paid := 0.0
	var turns: Array = []
	for p in g.pax:
		note(p.cabin != null and p.cabin.residents.has(p) and p.cabin.residents.all(func(q): return q.type == p.type), "nobody shares with a stranger")
		paid += g.ticket_price * float(p.T["fare"]) * Cabins.fare(p.berth, p.type)
		if turns.is_empty() or turns[-1] != p.cabin:
			turns.append(p.cabin)
	note(is_equal_approx(paid, g.v_tickets), "$%d in fares, and $%d taken" % [int(paid), int(g.v_tickets)])
	for i in turns.size():
		note(turns.find(turns[i]) == i, "a party comes up the gangway together")
	var said: Array = turns.map(func(r): return Parties.cabin_words(r))
	note(said.size() > 5 and not said.has("Nobody this cruise"), str(said))
	g.pax.clear()
	for r in g.rooms:
		r.residents.clear()
	g.phase = g.PH_PORT
	verdict("PARTIES", ", ".join(PackedStringArray(said)))
