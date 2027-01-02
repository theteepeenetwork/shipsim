extends RefCounted
# Cruise Shipulator - shore leave: crew sent ashore in port on part of their pay, who stay hired and come back when called.
#
# For a cruise that wants fewer hands (the Gazette's Skeleton Crew above all) without losing the good ones. Those ashore are
# game.gd's `ashore`, not its `crew`, so nothing at sea counts them: not the posts, not the Season, not the Mess. They keep
# their stripes, their wage and any rise they have asked for, earn no more service, and nobody walks out while on leave.

const Roster = preload("res://scripts/roster.gd")

const SHARE := 0.25                                                  # of their wage, for waiting
const KEEP := {"engineer": 35.0, "cleaner": 26.0, "officer": 80.0}   # when cutting down: one of these for so many aboard, and the rest are stewards


static func send(g, c) -> bool:
	if g.phase != g.PH_PORT or not g.crew.has(c):
		return false
	g.crew_release(c)
	g.crew.erase(c)
	g.ashore.append(c)
	if g.sel_crew == c:
		g.sel_crew = null
	return true


static func recall(g, c) -> bool:
	if g.phase != g.PH_PORT or not g.ashore.has(c):
		return false
	g.ashore.erase(c)
	c.energy = 100.0      # a rest is a rest
	g.crew.append(c)
	return true


static func recall_all(g) -> int:
	var n := 0
	for c in g.ashore.duplicate():
		n += 1 if recall(g, c) else 0
	return n


static func bill(g) -> float:
	# What those ashore cost a day.
	var w := 0.0
	for c in g.ashore:
		w += c.wage * SHARE
	return w


static func target(g) -> int:
	# The most hands the Season's card allows on the next cruise, or -1 when no card cares.
	return maxi(1, g.season.hands_allowed(g.bookings())) if g.season.on and g.season.card == "skeleton" and g.total_beds() > 0 else -1


static func wanted(g, n: int) -> Dictionary:
	# How many of each job to keep among n hands: engineers, cleaners and Masters-at-Arms for the size she is, never more than
	# there are, and stewards with the rest. She cannot sail without a steward.
	var size: float = g.ship_size()
	var out := {}
	var used := 0
	for role in KEEP:
		out[role] = mini(g.count_crew(role), ceili(size / float(KEEP[role])) if role == "officer" else roundi(size / float(KEEP[role])))
		used += int(out[role])
	out["steward"] = mini(g.count_crew("steward"), maxi(1, n - used))
	for role in ["officer", "cleaner", "engineer"]:
		while out.values().reduce(func(a, b): return a + b, 0) > n and int(out[role]) > 0:
			out[role] -= 1
	for role in ["cleaner", "engineer", "officer"]:      # fewer stewards than places for them: somebody else may as well stay
		while out.values().reduce(func(a, b): return a + b, 0) < n and int(out[role]) < g.count_crew(role):
			out[role] += 1
	return out


static func cut_to(g, n: int) -> int:
	# Ashore until no more than n are left aboard, the shortest-serving of each job first. How many went.
	if g.phase != g.PH_PORT or g.crew.size() <= n:
		return 0
	var keep: Dictionary = wanted(g, n)
	var went := 0
	for role in keep:
		var mine: Array = g.crew.filter(func(c): return c.role == role)
		mine.sort_custom(func(a, b): return a.trips < b.trips if a.trips != b.trips else g.crew.find(a) > g.crew.find(b))
		for c in mine.slice(0, maxi(0, mine.size() - int(keep[role]))):
			went += 1 if send(g, c) else 0
	return went


static func reminder(g) -> String:
	# Read out when she comes home with people still ashore and no reason to leave them there.
	if g.ashore.is_empty() or target(g) >= 0:
		return ""
	return "%s still on shore leave. Call them back in the Purser's Office. " % ("One of the crew is" if g.ashore.size() == 1 else "%d of the crew are" % g.ashore.size())
