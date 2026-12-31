extends SceneTree
# Where the ship appears to be (scripts/harbour.gd): still in port, away smoothly, back smoothly, and never a jump between
# one moment and the next except straight from one port to another.
#   godot --headless --path . -s tests/test_harbour.gd

const Harbour = preload("res://scripts/harbour.gd")
const Ports = preload("res://scripts/ports.gd")

var bad := 0


class Fake:
	const PH_SEA := 2
	const DAY_LEN := 80.0
	class Trips:
		var tender := {}
	var phase := 2
	var day := 1
	var day_t := 0.0
	var day_extra := 0.0
	var schedule: Array = []
	var port_today := {}
	var exc := Trips.new()


func check(ok: bool, what: String) -> void:
	if not ok:
		bad += 1
		print("  FAIL  ", what)


func _init() -> void:
	var g := Fake.new()
	g.phase = 0
	var here: Dictionary = Harbour.now(g)
	check(here["off"] == 0.0 and here["way"] == 0.0 and here["port"] == Ports.HOME, "tied up at home")
	g.phase = 2
	g.schedule = [{"type": "sea"}, {"type": "sea"}, {"type": "port", "port": "crumblios"}, {"type": "sea"}, {"type": "sea"}]
	var last := 0.0
	var moments := 0
	var seen := {}
	for extra in [0.0, 20.0]:      # a detour round the weather makes a day longer, and the arrival later
		g.day_extra = extra
		last = 0.0
		for d in g.schedule.size():
			g.day = d + 1
			g.port_today = Ports.get_port(g.schedule[d]["port"]) if g.schedule[d]["type"] == "port" else {}
			for i in int((80.0 + extra) * 10.0):
				g.day_t = i * 0.1
				here = Harbour.now(g)
				moments += 1
				seen[here["port"]] = true
				check(here["off"] >= 0.0 and here["off"] <= Harbour.GONE + 0.01 and here["way"] >= 0.0 and here["way"] <= 1.0, "day %d at %.1f: %s" % [d + 1, g.day_t, here])
				check(absf(here["off"] - last) <= Harbour.CRUISE * 0.1 + 0.02, "day %d at %.1f: a jump from %.2f to %.2f" % [d + 1, g.day_t, last, here["off"]])
				check((here["way"] == 0.0) == (here["off"] == 0.0), "moving when she is off the quay, and not on it: day %d at %.1f" % [d + 1, g.day_t])
				last = here["off"]
		check(last < 0.01, "home at the end of the last day: %.2f off" % last)
	check(seen.keys().size() == 3 and seen.has("") and seen.has("crumblios"), "home, the open sea and Crumblios: %s" % str(seen.keys()))
	# One day at sea between two ports: away from one, then up to the other.
	g.day_extra = 0.0
	g.schedule = [{"type": "port", "port": "toga_major"}, {"type": "sea"}, {"type": "port", "port": "flipflop_cay"}]
	g.exc.tender = {"flipflop_cay": 40}
	g.port_today = {}
	g.day = 2
	g.day_t = 3.0
	here = Harbour.now(g)
	check(here["port"] == "toga_major" and not here["coming"] and not here["anchored"], "leaving Toga Major")
	g.day_t = 77.0
	here = Harbour.now(g)
	check(here["port"] == "flipflop_cay" and here["coming"] and here["anchored"], "coming up to the anchorage")
	for port in [Ports.HOME, "crumblios", "nippy_haven"]:      # every town, and its island, can be built
		check(Harbour.LOOK.has(Harbour.region(port)), "%s has a look" % port)
		check(Harbour.mesh(Harbour.region(port)).get_surface_count() == 1 and Harbour.island(Harbour.region(port)).get_surface_count() == 1, "%s is built" % port)
	print("HARBOUR TEST: ", "PASS" if bad == 0 else "FAIL", "  %d moments" % moments)
	quit(1 if bad > 0 else 0)
