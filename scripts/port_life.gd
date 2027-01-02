extends RefCounted
# Cruise Shipulator - what a port does to the people aboard, and to who books.
#
# Every kind of passenger has ports they love and ports they would rather not see. It lifts or lowers their mood on the morning
# she calls, and more or fewer of them book a cruise that goes there (passenger_types.gd). Each port also leaves its mark on the ship, on the day of
# the call and the day after: they come back hungry, footsore, merry or covered in sand. And the same port every cruise goes
# stale, while one she has never called at is news. Off under --autotest unless --ports is given.

const Ports = preload("res://scripts/ports.gd")
const PaxTypes = preload("res://scripts/passenger_types.gd")

const LOVED := 5.0            # points of mood on arrival, for a type that loves it
const DREADED := -6.0
const DAYS := 2               # how long its mark lasts: the day of the call and the next
const NEWS := 0.1             # more bookings for a route of ports never called at
const STALE := 0.05           # fewer for each cruise past the second that has called at the same one
const STALEST := 4

# needs: how much faster (or slower) each need comes on. drink: how far a drink goes. dirt: how fast rooms get dirty.
const PORTS := {
	"flipflop_cay": {"loves": ["family", "pincher"], "dreads": ["roller", "culture"], "dirt": 1.5,
		"short": "Sand everywhere: rooms get dirty faster", "said": "They come back with half the beach. Rooms will need the cleaners."},
	"sangria_sands": {"loves": ["party", "pincher"], "dreads": ["pensioner", "culture"], "needs": {"fun": 1.25}, "drink": 1.5,
		"short": "Merry: busy Bars, and more singing", "said": "They come back merry and want more of it. Good for the Bar, hard on the Master-at-Arms."},
	"lilo_lagoon": {"loves": ["roller", "pensioner"], "dreads": ["party"], "needs": {"rest": 0.5, "fun": 0.8},
		"short": "Calm: they need less rest and less amusing", "said": "They come back rested. A quiet day for everybody."},
	"scaffoldia": {"loves": ["culture", "pensioner"], "dreads": ["family", "party"], "needs": {"fun": 1.3},
		"short": "Nothing to see: they want amusing aboard", "said": "They have seen the scaffolding. Now they want a show."},
	"crumblios": {"loves": ["culture", "pincher"], "dreads": ["party"], "needs": {"rest": 1.6},
		"short": "Footsore: busy Cabins", "said": "They come back footsore and make straight for their cabins."},
	"toga_major": {"loves": ["party", "culture"], "dreads": ["pensioner"], "needs": {"fun": 1.2}, "drink": 1.3,
		"short": "Still in their togas: busy Bars, some singing", "said": "Nobody has taken the toga off. Expect a busy Bar."},
	"columnopolis": {"loves": ["culture", "roller"], "dreads": ["family"], "needs": {"shop": 1.8},
		"short": "The shopping bug: busy shops", "said": "Three hundred gift shops, and they want yours as well."},
	"longjohn_inlet": {"loves": ["pensioner"], "dreads": ["family", "party"], "needs": {"food": 1.5},
		"short": "Sea air: busy Buffets", "said": "The air has given them an appetite. The Buffet will know about it."},
	"nippy_haven": {"loves": ["pensioner", "family"], "dreads": ["roller"], "needs": {"food": 1.25, "loo": 1.25},
		"short": "Cold: busy Buffets and Toilets", "said": "They come back cold, hungry and in need of the Toilets."},
	"shiverdal": {"loves": ["culture", "roller", "pensioner"], "dreads": ["pincher"], "needs": {"fun": 0.7},
		"short": "Awestruck: they need less amusing", "said": "Nobody can talk about anything else. They will not need amusing."},
	"knitwear_sound": {"loves": ["pensioner", "roller"], "dreads": ["party", "pincher"], "needs": {"shop": 0.5, "food": 1.25},
		"short": "Jumpers bought: quiet shops, busy Buffets", "said": "They have spent it all on jumpers. Quiet shops, busy Buffet."},
}

var on := true
var rested := false           # for a sum that leaves news and staleness out of it (scripts/fleet.gd)
var here := ""                # the port whose mark is on the ship
var left := 0                 # and how many days of it there are to go
var tired := {}               # port -> how many cruises lately have called at it
var seen: Array = []          # every port she has ever called at
var last_route: Array = []    # the route before the one being planned
var called: Array = []        # the ports called at on this cruise
var v_up := 0                 # passengers pleased to be somewhere this cruise
var v_down := 0               # and the other kind


func setup(args: PackedStringArray, autotest: bool) -> void:
	on = not autotest or args.has("--ports")


static func taste(type: String, port: String) -> int:
	# 1 if they love it, -1 if they would rather not, 0 if they have no opinion. Suite guests think as the high rollers do.
	var p: Dictionary = PORTS.get(port, {})
	var who: String = "roller" if type == "swell" else type
	return 1 if p.get("loves", []).has(who) else (-1 if p.get("dreads", []).has(who) else 0)


static func crowds(ids: Array) -> String:
	return ", ".join(PackedStringArray(ids.map(func(id): return str(PaxTypes.get_type(id)["short"]))))


# ---------------------------------------------------------------- at sea
func sail() -> void:
	here = ""
	left = 0
	called = []
	v_up = 0
	v_down = 0


func day_begins(g) -> void:
	# After game.gd has settled which port it is today, if any.
	if not on:
		return
	if g.port_today.is_empty():
		left -= 1
		if left <= 0:
			here = ""
		return
	here = str(g.port_today["id"])
	left = DAYS
	if not called.has(here):
		called.append(here)
	for p in g.pax:
		if p.state == g.ST_GONE:
			continue
		var t: int = taste(p.type, here)
		if t > 0:
			v_up += 1
			p.happy = minf(100.0, p.happy + LOVED)
		elif t < 0:
			v_down += 1
			g.complain(p, "Not %s!" % str(g.port_today["name"]), -DREADED / float(p.T.get("fuss", 1.0)))


func need(k: String) -> float:
	return float(PORTS[here].get("needs", {}).get(k, 1.0)) if here != "" else 1.0


func drink() -> float:
	return float(PORTS[here].get("drink", 1.0)) if here != "" else 1.0


func dirt() -> float:
	return float(PORTS[here].get("dirt", 1.0)) if here != "" else 1.0


func said(port: String) -> String:
	return " " + str(PORTS[port]["said"]) if on and PORTS.has(port) else ""


func home(stops: Array) -> void:
	# The cruise is over: what she called at is a little staler, and everywhere else a little fresher.
	here = ""
	if not on:
		return
	for id in PORTS:
		tired[id] = clampi(int(tired.get(id, 0)) + (1 if called.has(id) else -1), 0, STALEST + 1)
	for id in called:
		if not seen.has(id):
			seen.append(id)
	last_route = stops.duplicate()


# ---------------------------------------------------------------- bookings
func stale(port: String) -> int:
	# How many cruises too many have called there.
	return maxi(0, int(tired.get(port, 0)) - 1) if on else 0


func draw(stops: Array) -> float:
	# What this route does to bookings: under 1 when the regulars have seen it all, over 1 when it is news.
	if not on or rested or stops.is_empty():
		return 1.0
	var sum := 0.0
	for s in stops:
		sum += NEWS if PORTS.has(s) and not seen.has(s) else -STALE * stale(s)
	return 1.0 + sum / stops.size()


func draw_words(stops: Array) -> String:
	# The same in a sentence, or "".
	var by: int = roundi((draw(stops) - 1.0) * 100.0)
	if by == 0:
		return ""
	if by > 0:
		return "Bookings up %d%%: somewhere new." % by
	var worst: String = str(stops[0])
	for s in stops:
		if stale(s) > stale(worst):
			worst = str(s)
	return "Bookings down %d%%: %d cruises running to %s." % [-by, int(tired[worst]), str(Ports.get_port(worst)["name"])]


func calls(stops: Array) -> Array:
	# For passenger_types.gd's mix: each call, as {type: taste}, or nothing at all when this is switched off.
	return stops.map(func(s): return {"name": str(Ports.get_port(str(s)).get("name", "")), "loves": PORTS.get(s, {}).get("loves", []), "dreads": PORTS.get(s, {}).get("dreads", [])}) if on else []


func report_line() -> String:
	if not on or called.is_empty() or v_up + v_down == 0:
		return ""
	return "Ports: %d passengers were delighted to be there and %d were not.\n" % [v_up, v_down]


# ---------------------------------------------------------------- save and load
func save_state() -> Dictionary:
	return {"tired": tired, "seen": seen, "last_route": last_route}


func load_state(d: Dictionary) -> void:
	sail()
	tired = {}
	var t = d.get("tired")
	if t is Dictionary:
		for id in t:
			if PORTS.has(id) and (t[id] is float or t[id] is int):
				tired[id] = clampi(int(t[id]), 0, STALEST + 1)
	seen = ports_in(d.get("seen"))
	last_route = ports_in(d.get("last_route"))


static func ports_in(v) -> Array:
	return (v as Array).filter(func(id): return PORTS.has(id)) if v is Array else []
