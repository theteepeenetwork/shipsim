extends RefCounted
# Cruise Shipulator - the fleet: every ship the company owns, and the captains who sail the ones you are not aboard.
#
# The rest of the game knows one ship, the one in your hands. The others are kept here as the saves they would make: a ship's
# decks, rooms, crew, stores, prices, route and good name are her own, and the money, the goals, the berthing rights, the
# quay and whoever is on shore leave belong to the company (COMPANY, below). Taking command of another ship puts this one
# away and gets that one out, in port.
#
# While you sail one, the others sail the same days under a captain, with the rooms, crew, prices and route you left them.
# What that comes to is the forecast's own sum, taken as you hand her over (assess) for every reputation she might come to
# have, since her name goes on rising and falling without you. He will not sail at a loss, or without a crew.

const Ships = preload("res://scripts/ships.gd")
const Ports = preload("res://scripts/ports.gd")
const Seats = preload("res://scripts/seats.gd")
const PortLife = preload("res://scripts/port_life.gd")
const SaveGame = preload("res://scripts/savegame.gd")

const PRICES := [15000.0, 30000.0, 120000.0]      # what the yard asks for each class, bare
const FIT_OUT := 15000.0          # and about what it takes to make her fit to sail
const MOST := 6                   # ships in one company
const CUT := 0.1                  # a captain's share of what she makes
const HEAD_A_DAY := 19.0          # what one passenger more or less is worth aboard: spending less his keep
const LUCK := 0.1
const MISHAP := 0.15              # the chance of something going wrong, and what it costs of the cruise
const MISHAP_COST := 0.3
const COMPANY := ["money", "voyage", "unlocked", "career", "ashore", "applicants", "newcomer_serial", "pay", "fleet"]
const NAMES := [      # the first of each class is the ship of that name in ships.gd
	["Plucky Duckling", "Damp Sparrow", "Soggy Biscuit", "Little Gwendoline", "Bobbing Apple", "Hopeful Puffin"],
	["Duchess of Bilge", "Countess of Ballast", "Marchioness of Mildew", "Baroness Barnacle", "Lady Listing", "Dame Draughty"],
	["Queen Mildred the Second", "King Kevin the Unready", "Empress of Elbows", "Sultan of Scones", "Tsarina Tremendous", "Emperor Nigel"],
]
const MISHAPS := ["The chef resigned at sea.", "Somebody let the pool out.", "The pianist was seasick, on the piano.", "The anchor was left behind and sent for.", "A wedding party fell out with itself."]

var ships: Array = []          # {name, class, blob, table, why, last, earned}: blob and table are empty for the one in hand
var at := 0                    # which one that is


func _init() -> void:
	ships = [entry(NAMES[0][0], 0)]


static func entry(name: String, hull: int) -> Dictionary:
	return {"name": name, "class": hull, "blob": {}, "table": [], "why": "", "last": {}, "earned": 0.0}


func title() -> String:
	return str(ships[at]["name"])


func sync(g) -> void:
	# The ship in hand may have been given another hull by a test or an old save: her class follows, and so does a name she was not christened with.
	var she: Dictionary = ships[at]
	var hull: int = g.refit.level("hull")
	if int(she["class"]) != hull:
		she["class"] = hull
		she["name"] = new_name(hull)


func new_name(hull: int) -> String:
	for n in NAMES[hull]:
		if not ships.any(func(s): return s["name"] == n):
			return n
	return "%s the Other" % NAMES[hull][0]


func full() -> bool:
	return ships.size() >= MOST


# ---------------------------------------------------------------- buying, and changing command
func why_not(g, hull: int) -> String:
	if g.phase != g.PH_PORT:
		return "In port only"
	if full():
		return "No more berths"
	return "" if g.money >= PRICES[hull] else "Can't afford"


func buy(g, hull: int) -> int:
	# A bare ship, moored beside the others: no rooms, no crew, one deck open. Her place in the fleet, or -1.
	if why_not(g, hull) != "":
		return -1
	g.money -= PRICES[hull]
	var she: Dictionary = entry(new_name(hull), hull)
	she["blob"] = {"rooms": [], "decks": 1, "refit": {"levels": {"hull": hull}}, "engineers": 0, "officers": 0, "stops": ["flipflop_cay"], "demand": 0.8, "reputation": 60.0, "rating": -1.0, "wide": g.new_hulls, "facts": {"beds": 0, "crew": 0}, "new": true}
	she["why"] = "she has no cabins yet"
	ships.append(she)
	return ships.size() - 1


func command_lock(g, i: int) -> String:
	if g.phase != g.PH_PORT:
		return "In port only"
	return "You are aboard" if i == at else ""


func command(g, i: int) -> bool:
	# This ship is put away and that one is got out. Everything the company owns stays with you.
	if i < 0 or i >= ships.size() or command_lock(g, i) != "":
		return false
	g.draft.cancel()
	var old: Dictionary = ships[at]
	var table: Dictionary = assess(g)
	var now: Dictionary = JSON.parse_string(JSON.stringify(g.save_data()))      # exactly what a save would hold
	var company := {}
	for k in COMPANY:
		company[k] = now[k]
		now.erase(k)
	company.erase("fleet")
	now["facts"] = facts(g)
	old["blob"] = now
	old["why"] = str(table["why"])
	old["table"] = table["rows"]
	var she: Dictionary = ships[i]
	var d: Dictionary = (she["blob"] as Dictionary).duplicate(true)
	var christen: bool = bool(d.get("new", false))
	d["pay"] = 2
	d.merge(company, true)
	# The pennants and the tally of commissions are the company's; a card under way, and a commission accepted, are the ship's, and wait for you to come back.
	d["season"] = (d.get("season", {}) as Dictionary).merged({"pennants": now["season"]["pennants"], "begun": now["season"]["begun"]}, true)
	d["charters"] = (d.get("charters", {}) as Dictionary).merged({"won": now["charters"]["won"], "lost": now["charters"]["lost"], "earned": now["charters"]["earned"]}, true)
	she["blob"] = {}
	she["table"] = []
	she["why"] = ""
	at = i
	g.apply_save(d)
	if christen:
		g.view.launch()
		g.sfx("fanfare")
		g.announce_text("I name this ship %s. She is bare to the plating: start with a Check-in, some cabins and a steward." % title())
	else:
		g.announce_text("You have command of %s. %s %s." % [title(), old["name"], "sails under a captain" if old["why"] == "" else "stays in port: " + str(old["why"])])
	return true


# ---------------------------------------------------------------- what she would do without you
static func unfit(g) -> String:
	# Why no captain would take her out, or "".
	if g.charters.taken:
		return "her charter is waiting for you"
	if g.cabin_beds() == 0:
		return "she has no cabins yet"
	if g.count_rooms("checkin") == 0:
		return "she has no Check-in"
	if g.count_crew("steward") == 0:
		return "she has no steward"
	return "her route will not have her" if Ports.validate(g.stops, g.unlocked, g.ship_size(), Seats.reach(g)) != "" else ""


static func assess(g) -> Dictionary:
	# The forecast for the ship in hand at every reputation from 0 to 100, in calm water and on a route neither new nor stale.
	var why: String = unfit(g)
	if why != "":
		return {"why": why, "rows": []}
	var was: Array = [g.reputation, g.demand, g.weather.on, g.life.rested]
	g.weather.on = false
	g.life.rested = true
	var rows: Array = []
	for r in 11:
		g.reputation = r * 10.0
		g.demand = clampf(0.2 + r * 0.1, 0.2, 1.0)
		var fc: Dictionary = g.forecast()
		rows.append([float(fc["net"]), float(fc["pax"]), float(fc["furious"]) / maxf(1.0, float(fc["pax"])), g.quote_ticket()])
	g.reputation = was[0]
	g.demand = was[1]
	g.weather.on = was[2]
	g.life.rested = was[3]
	return {"why": "", "rows": rows}


static func facts(g) -> Dictionary:
	# What the Fleet says of a ship besides her name.
	return {"beds": g.total_beds(), "crew": g.crew.size(), "old": not g.wide and g.refit.level("hull") > 0}


static func read(rows: Array, rep: float) -> Array:
	var k: int = clampi(int(rep / 10.0), 0, 9)
	var out: Array = []
	for i in 4:
		out.append(lerpf(float(rows[k][i]), float(rows[k + 1][i]), clampf(rep / 10.0 - k, 0.0, 1.0)))
	return out


static func expect(she: Dictionary) -> Dictionary:
	# What her next whole cruise should make, before the captain's share and his luck.
	var blob: Dictionary = she["blob"]
	if (she["table"] as Array).is_empty():
		return {"net": 0.0, "pax": 0, "fury": 0.0, "days": 0, "why": str(she["why"])}
	var life := PortLife.new()
	life.load_state(blob.get("life", {}))
	var stops: Array = blob["stops"]
	var days: int = Ports.plan_days(stops).size()
	var row: Array = read(she["table"], float(blob["reputation"]))
	var draw: float = life.draw(stops)
	var net: float = row[0] + (draw - 1.0) * row[1] * (row[3] + days * HEAD_A_DAY)
	return {"net": net, "pax": roundi(row[1] * minf(draw, 1.0)), "fury": row[2], "days": days, "why": "" if net > 0.0 else "she would lose money"}


func sail(she: Dictionary, days: int, salt: int) -> Dictionary:
	# One ship, for as many days as you were away. Her name, her route and her crew's service move on; the money is returned.
	var e: Dictionary = expect(she)
	var blob: Dictionary = she["blob"]
	var life := PortLife.new()
	life.load_state(blob.get("life", {}))
	if str(e["why"]) != "":
		life.home([])      # the route has a rest, at least
		blob["life"] = life.save_state()
		she["last"] = {"made": 0, "why": e["why"]}
		return she["last"]
	var dice := RandomNumberGenerator.new()      # the captain's own, so that yours fall as they would have
	dice.seed = hash([str(she["name"]), salt, int(float(blob["reputation"]) * 100.0)])
	var net: float = float(e["net"]) * dice.randf_range(1.0 - LUCK, 1.0 + LUCK)
	var note := ""
	if dice.randf() < MISHAP:
		note = MISHAPS[dice.randi_range(0, MISHAPS.size() - 1)]
		net *= 1.0 - MISHAP_COST
	var made: int = roundi(net * days / float(e["days"]) * (1.0 - CUT))
	var old: float = float(blob.get("rating", -1.0))
	var rated: float = clampf(76.0 - 170.0 * float(e["fury"]) + dice.randf_range(-5.0, 5.0), 5.0, 98.0)
	if old >= 0.0:
		rated = (rated + old) / 2.0
	blob["rating"] = rated
	blob["reputation"] = clampf(0.6 * rated + 0.4 * float(blob["reputation"]), 0.0, 100.0)
	blob["demand"] = clampf(0.2 + float(blob["reputation"]) / 100.0, 0.2, 1.0)
	for s in blob["stops"]:
		if not life.called.has(s):
			life.called.append(s)
	life.home(blob["stops"])
	blob["life"] = life.save_state()
	for c in blob.get("crew", []):
		c["trips"] = int(c.get("trips", 0)) + 1
	she["last"] = {"made": made, "pax": int(e["pax"]), "rating": roundi(rated), "note": note, "why": ""}
	she["earned"] = float(she["earned"]) + made
	return she["last"]


func home(g) -> String:
	# You are back, and so are they. The line for the report; the money goes in the till.
	var out: Array = []
	var idle: Array = []
	var sum := 0
	ships[at]["last"] = {"made": roundi(g.v_profit), "pax": g.v_n, "rating": roundi(g.rating), "note": "", "why": ""}
	ships[at]["earned"] = float(ships[at]["earned"]) + g.v_profit
	for i in ships.size():
		if i == at:
			continue
		var last: Dictionary = sail(ships[i], g.schedule.size(), g.voyage)
		if str(last["why"]) != "":
			idle.append(ships[i]["name"])
			continue
		sum += int(last["made"])
		out.append("%s %s (%d%%)" % [ships[i]["name"], g.cash(float(last["made"])), int(last["rating"])])
	g.money += sum
	if out.is_empty() and idle.is_empty():
		return ""
	var t := "Fleet: "
	if out.size() > 2:
		t += "%d other ships made %s." % [out.size(), g.cash(float(sum))]
	elif not out.is_empty():
		t += ", ".join(PackedStringArray(out)) + "."
	if not idle.is_empty():
		t += "%s%s stayed in port." % [" " if not out.is_empty() else "", str(idle[0]) if idle.size() == 1 else "%d ships" % idle.size()]
	return t + "\n"


# ---------------------------------------------------------------- save and load
func save_state() -> Dictionary:
	return {"at": at, "ships": ships.duplicate(true)}


func load_state(d: Dictionary) -> void:
	# A save from before there was a fleet has one ship in it, and she is this one.
	at = 0
	ships = []
	var saved = d.get("ships")
	var mine = d.get("at")
	var hand: int = int(mine) if mine is float or mine is int else 0
	for i in ((saved as Array).size() if saved is Array else 0):
		var s = saved[i]
		if not (s is Dictionary) or not (s.get("blob") is Dictionary) or ships.size() >= MOST:
			continue
		if i != hand and not (s["blob"].get("rooms") is Array and s["blob"].get("stops") is Array):
			continue
		var c = s.get("class")
		var she: Dictionary = entry(str(s.get("name", "")), clampi(int(c) if c is float or c is int else 0, 0, 2))
		if she["name"] == "":
			she["name"] = new_name(int(she["class"]))
		if i == hand:
			at = ships.size()
		else:
			she["blob"] = (s["blob"] as Dictionary).duplicate(true)
			var rows = s.get("table")
			she["table"] = rows if rows is Array and rows.size() == 11 and rows.all(func(r): return r is Array and r.size() == 4) else []
			she["why"] = str(s.get("why", "")) if not (she["table"] as Array).is_empty() or str(s.get("why", "")) != "" else "nobody has her papers"
		if s.get("last") is Dictionary and s["last"].has("made") and s["last"].has("why"):
			she["last"] = s["last"]
		var e = s.get("earned")
		she["earned"] = float(e) if e is float or e is int else 0.0
		ships.append(she)
	if ships.is_empty():
		ships = [entry(NAMES[0][0], 0)]
