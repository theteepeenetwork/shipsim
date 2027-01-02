extends "res://scripts/furniture_tests.gd"
# Cruise Shipulator - the self-test for shore leave (scripts/shore_leave.gd), the quay that refills, and couples on their balconies.
#
# Run with the others by `--autotest --savetest` (scripts/selftests.gd calls run()). One line for each subject, ending in PASS or FAIL.

const ShoreLeave = preload("res://scripts/shore_leave.gd")
const Roster = preload("res://scripts/roster.gd")
const Parties = preload("res://scripts/parties.gd")


func run(game) -> void:
	g = game
	g.phase = g.PH_PORT
	g.save_game(96)
	leave()
	season()
	quay()
	couples()
	g.load_game(96)
	SaveGame.remove(96)


func paper(c) -> String:
	return "%s %s %d %d %d %s" % [c.name, c.role, c.trips, int(c.wage), int(c.ask), c.trait_id]


func leave() -> void:
	# They go, cost a quarter, are in the save, and come back as the people they were.
	empty_ship(3, 1)
	g.ashore.clear()
	for role in ["steward", "steward", "cleaner", "engineer"]:
		g.hire(role)
	var one = g.crew[0]
	one.trips = 7
	one.wage = 72.0
	one.ask = 6.0
	var was: String = paper(one)
	var bill: float = g.wage_bill()
	note(ShoreLeave.send(g, one) and g.crew.size() == 3 and g.count_crew("steward") == 1 and is_equal_approx(g.wage_bill(), bill - 54.0), "ashore for a quarter of $72: $%d to $%d" % [int(bill), int(g.wage_bill())])
	note(not ShoreLeave.send(g, one), "nobody goes twice")
	for i in 4:
		g.crew_homecoming()
	note(g.ashore.size() == 1 and paper(one) == was, "nobody walks out while on leave, or earns a stripe: %s" % paper(one))
	note(g.save_game(95) and g.load_game(95) and g.ashore.size() == 1 and g.crew.size() == 3 and paper(g.ashore[0]) == was, "and they are in the save")
	SaveGame.remove(95)
	one = g.ashore[0]
	g.phase = g.PH_SEA
	note(not ShoreLeave.recall(g, one) and not ShoreLeave.send(g, g.crew[0]), "only in port")
	g.phase = g.PH_PORT
	note(ShoreLeave.recall_all(g) == 1 and g.ashore.is_empty() and g.crew.size() == 4 and paper(g.crew[-1]) == was, "back as they were")
	ShoreLeave.send(g, g.crew[-1])
	g.dismiss(g.ashore[0])
	note(g.ashore.is_empty() and g.crew.size() == 3, "and can be let go from there")
	verdict("SHORE LEAVE", was)


func season() -> void:
	# The Skeleton Crew card: one press, and no more hands than it allows, with somebody left in every job.
	empty_ship(3, 1)
	g.ashore.clear()
	g.refit.set_level("lifeboats", g.refit.max_level("lifeboats"))
	g.reputation = 100.0
	g.demand = 1.0
	for side in [[0, 0], [12, 2]]:
		for i in 8:
			g.place_room("cabins", Vector2i(17 + i * 3, side[0]), side[1], true)
	for x in [20, 22, 27, 29, 35, 37]:
		g.place_room("inside", Vector2i(x, 3), 0, true)
	for job in [["steward", 22], ["cleaner", 8], ["engineer", 5], ["officer", 3]]:
		for i in job[1]:
			g.hire(job[0])
			g.crew[-1].trips = i
	var was: Array = [g.season.on, g.season.card]
	note(ShoreLeave.target(g) == -1, "no card, no limit")
	g.season.on = true
	g.season.card = "skeleton"
	var most: int = ShoreLeave.target(g)
	note(most == g.season.hands_allowed(g.bookings()) and most > 8 and most < 38, "%d hands for %d" % [most, g.bookings()])
	var went: int = ShoreLeave.cut_to(g, most)
	note(g.crew.size() == most and went == 38 - most and g.ashore.size() == went, "%d went, %d stayed" % [went, g.crew.size()])
	for job in ["steward", "cleaner", "engineer", "officer"]:
		note(g.count_crew(job) > 0, "no %s left" % job)
	note(g.crew.any(func(c): return c.role == "steward" and c.trips == 21) and g.ashore.any(func(c): return c.role == "steward" and c.trips == 0), "the old hands stay")
	note(ShoreLeave.reminder(g) == "", "nothing to remind anybody of while the card lasts")
	var kept: String = "%d stewards, %d cleaners, %d engineers, %d officers" % [g.count_crew("steward"), g.count_crew("cleaner"), g.count_crew("engineer"), g.count_crew("officer")]
	g.season.card = ""
	note(ShoreLeave.reminder(g).begins_with("%d of the crew" % went), ShoreLeave.reminder(g))
	note(ShoreLeave.recall_all(g) == went and g.crew.size() == 38, "and all 38 are back")
	for n in range(1, 39):
		ShoreLeave.cut_to(g, n)
		note(g.crew.size() == n and g.count_crew("steward") > 0, "cut to %d: %d left" % [n, g.crew.size()])
		ShoreLeave.recall_all(g)
	g.season.on = was[0]
	g.season.card = was[1]
	verdict("SKELETON CREW", "%d for %d aboard: %s" % [most, g.bookings(), kept])


func quay() -> void:
	# More turn up for a bigger ship, no job runs dry, and a full quay still changes.
	note(Roster.newcomers(24) == 4 and Roster.newcomers(200) == 10, "%d and %d" % [Roster.newcomers(24), Roster.newcomers(200)])
	g.applicants = g.applicants.filter(func(a): return a["job"] == "steward")
	for i in 6:
		g.quay_refill()
	for job in g.WAGE:
		note(g.applicants.filter(func(a): return a["job"] == job).size() >= Roster.at_least(g.count_crew(job)), "%s: %d waiting" % [job, g.applicants.filter(func(a): return a["job"] == job).size()])
	for i in 30:
		g.quay_refill()
	# A crew for a second ship can be hired in one visit, and a quay that was found empty fills as the office opens.
	var crew: int = g.crew.size()
	g.applicants = []
	g.quay_keep()
	for i in 30:
		g.hire_applicant(g.applicants.filter(func(a): return a["job"] == "steward")[0])
	note(g.crew.size() == crew + 30 and g.WAGE.keys().all(func(job): return g.applicants.filter(func(a): return a["job"] == job).size() == 3), "thirty stewards in a row, and %d still waiting" % g.applicants.size())
	for i in 30:
		g.quay_refill()
	var names: Array = g.applicants.map(func(a): return a["name"])
	note(names.size() == Roster.QUAY_ROOM, "%d on a full quay" % names.size())
	g.quay_refill()
	var fresh: int = g.applicants.filter(func(a): return not names.has(a["name"])).size()
	note(g.applicants.size() == Roster.QUAY_ROOM and fresh == Roster.newcomers(g.ship_size()), "%d new faces on a full quay" % fresh)
	verdict("QUAY", "%d new on a full one" % fresh)


func couples() -> void:
	# Couples have the balconies while there are any, and pay double; a family that ends up on one pays less than that.
	empty_ship(3, 1)
	for x in [17, 20, 23, 26]:
		g.place_room("cabins", Vector2i(x, 0), 0, true)
	for x in [17, 21, 25]:
		g.place_room("balcony", Vector2i(x, 12), 2, true)
	for heads in range(6, 23):
		var mix: Array = []
		for i in heads:
			mix.append("pensioner" if i < 6 else "family")
		for one in Parties.book(g.rooms, Cabins.sold(g, heads), mix):
			note(one["room"].type != "balcony" or one["type"] == "pensioner", "%d aboard: %s on a balcony" % [heads, one["type"]])
	note(Cabins.fare("balcony", "pensioner") == 2.0 and Cabins.fare("balcony", "family") == 1.6 and Cabins.fare("cabins", "family") == 1.0, "double for a couple")
	note(is_equal_approx(Cabins.extra(["balcony", "balcony", "balcony", "balcony"], 2.0), 2 * 1.0 + 2 * 0.6), "and the forecast can tell them apart")
	verdict("COUPLES", "$%d each for a balcony, $%d for an Ocean View" % [int(g.quote_ticket() * 2.0), int(g.quote_ticket())])
