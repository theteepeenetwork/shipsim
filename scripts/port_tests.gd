extends "res://scripts/furniture_tests.gd"
# Cruise Shipulator - the self-test for what ports do (scripts/port_life.gd): moods, marks, bookings and the chart.
#
# Run with the others by `--autotest --savetest` (scripts/selftests.gd calls run()). One line for each subject, ending in PASS or FAIL.

const PortLife = preload("res://scripts/port_life.gd")
const Ports = preload("res://scripts/ports.gd")


func run(game) -> void:
	g = game
	g.phase = g.PH_PORT
	g.save_game(96)
	var was: bool = g.life.on
	table()
	moods()
	routes()
	g.life.on = was
	g.load_game(96)
	SaveGame.remove(96)


func table() -> void:
	for id in Ports.ids():
		note(PortLife.PORTS.has(id) == (id != Ports.HOME), "%s is in the table" % id)
	for type in PaxTypes.ids():
		note(PortLife.PORTS.keys().any(func(p): return PortLife.taste(type, p) > 0) and PortLife.PORTS.keys().any(func(p): return PortLife.taste(type, p) < 0), "%s loves somewhere and dreads somewhere" % type)
	for id in PortLife.PORTS:
		var p: Dictionary = PortLife.PORTS[id]
		note(not p["loves"].any(func(t): return p["dreads"].has(t)) and (p.has("needs") or p.has("drink") or p.has("dirt")), "%s leaves a mark" % id)
	verdict("PORT TABLE", "%d ports" % PortLife.PORTS.size())


func moods() -> void:
	empty_ship(3, 1)
	g.life.on = true
	g.life.load_state({})
	g.pax.clear()
	for type in ["party", "pensioner", "roller"]:
		var p = g.PaxScript.new()
		p.type = type
		p.T = PaxTypes.get_type(type)
		p.happy = 60.0
		p.pos = g.centre(Vector2i(16, 6))
		g.pax.append(p)
	g.port_today = Ports.get_port("sangria_sands")
	g.life.day_begins(g)
	note(is_equal_approx(g.pax[0].happy, 65.0) and is_equal_approx(g.pax[1].happy, 54.0) and g.pax[2].happy == 60.0, "%s" % str(g.pax.map(func(p): return p.happy)))
	note(g.life.v_up == 1 and g.life.v_down == 1 and g.life.report_line() != "", g.life.report_line())
	note(g.life.need("fun") == 1.25 and g.life.drink() == 1.5 and g.life.dirt() == 1.0, "the mark is on her")
	g.port_today = {}
	g.life.day_begins(g)
	note(g.life.need("fun") == 1.25, "the next day too")
	g.life.day_begins(g)
	note(g.life.need("fun") == 1.0 and g.life.here == "", "and then it is gone")
	g.life.on = false
	g.port_today = Ports.get_port("sangria_sands")
	g.life.day_begins(g)
	note(is_equal_approx(g.pax[0].happy, 65.0) and g.life.draw(["sangria_sands"]) == 1.0 and g.life.calls(["sangria_sands"]).is_empty(), "switched off, a port is only a port")
	g.life.on = true
	g.port_today = {}
	g.pax.clear()
	verdict("PORT MOODS", "the day of the call and the day after")


func routes() -> void:
	# News, then nothing either way, then stale, and a rest cures it. The bookings, the mix, the save and the chart all agree.
	empty_ship(3, 1)
	for x in [17, 20, 23, 26]:
		g.place_room("cabins", Vector2i(x, 0), 0, true)
	g.life.on = true
	g.life.load_state({})
	g.demand = 0.8
	g.reputation = 60.0
	var route: Array = ["flipflop_cay"]
	var got: Array = []
	for i in 7:
		got.append(roundi(g.life.draw(route) * 100.0))
		g.life.sail()
		g.port_today = Ports.get_port("flipflop_cay")
		g.life.day_begins(g)
		g.life.home(route)
	g.port_today = {}
	note(got == [110, 100, 95, 90, 85, 80, 80], str(got))
	g.stops = route
	var low: float = g.fill()
	g.stops = ["sangria_sands"]
	note(is_equal_approx(low, 0.8 * 0.8) and is_equal_approx(g.fill(), 0.8 * 1.1), "%.2f and %.2f of the beds" % [low, g.fill()])
	note(g.life.draw_words(route).begins_with("Bookings down 20%") and g.life.draw_words(g.stops).begins_with("Bookings up 10%"), g.life.draw_words(route))
	var kept: Dictionary = JSON.parse_string(JSON.stringify(g.life.save_state()))
	g.life.load_state(kept)
	note(is_equal_approx(g.life.draw(route), 0.8) and g.life.seen == route and g.life.last_route == route, "and it is in the save")
	# The Purser: no less custom for beds because the route is tired, and somewhere else to go.
	g.stops = route
	g.demand = 1.0
	note(g.fill() < 0.9 and is_equal_approx(g.advice.rested_fill(g), 1.0), "the beds are judged by a rested route")
	var tip: Dictionary = g.advice.fresh(g)
	note(not tip.is_empty() and str(tip["do"][1]) == "sangria_sands", str(tip))
	g.stops = ["sangria_sands"]
	note(g.advice.fresh(g).is_empty(), "and nothing to say of a fresh one")
	g.demand = 0.8
	for i in 5:
		g.life.sail()
		g.life.home([])
	note(g.life.draw(route) == 1.0, "a rest cures it")
	var there: Dictionary = PaxTypes.mix_weights(g.mix_ctx())
	g.life.on = false
	var plain: Dictionary = PaxTypes.mix_weights(g.mix_ctx())
	g.life.on = true
	note(float(there["party"]) > float(plain["party"]) and float(there["pensioner"]) < float(plain["pensioner"]), "stags for Sangria Sands, and not pensioners")
	g.life.last_route = ["flipflop_cay"]
	var before: float = float(g.forecast()["net"])
	g.open_planner()
	var t: String = g.planner.lbl_totals.text
	note(t.contains("would book") and t.contains("Profit about") and t.contains("than the last route"), t)
	note(g.planner.lbl_taste.text.contains("Love it: Party, Pinchers") and g.planner.lbl_days.text.contains("New!"), g.planner.lbl_taste.text + g.planner.lbl_days.text)
	note(g.stops == ["sangria_sands"] and float(g.forecast()["net"]) == before, "and asking changed nothing")
	# Nothing on the chart's panel runs out of its box: every port, on a stale route, by a big ship and with every port open.
	g.life.tired = {}
	g.life.seen = PortLife.PORTS.keys()
	for id in PortLife.PORTS:
		g.life.tired[id] = 6
	g.unlocked = Ports.ids()
	for id in PortLife.PORTS:
		g.stops = [id]
		g.open_planner()
		for l in [g.planner.lbl_port_desc, g.planner.lbl_port_stats, g.planner.lbl_taste, g.planner.lbl_mark, g.planner.lbl_excursions, g.planner.lbl_days, g.planner.lbl_totals, g.planner.lbl_problem]:
			note(l.get_line_count() * l.get_line_height() <= l.size.y + 1.0, "%s: %d lines in %d pixels: %s" % [id, l.get_line_count(), int(l.size.y), l.text])
	g.planner.close()
	verdict("PORT ROUTES", str(got))
