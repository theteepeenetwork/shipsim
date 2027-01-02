extends RefCounted
# Cruise Shipulator - who travels with whom: a cabin is booked by one party, and nobody shares with a stranger.
#
# How many people come, and which kinds of cabin they pay for, are settled before this (game.gd's bookings() and
# cabins.gd's sold()). This puts them into the cabins: families, and stags and hens, by the cabinful where there are more
# than two beds, everyone else as couples. A couple with a four-berth cabin has it to themselves. When she is too full for
# that, couples who are friends book one between them, so nobody is turned away for want of a cabin.

const PaxTypes = preload("res://scripts/passenger_types.gd")

const Cabins = preload("res://scripts/cabins.gd")
const CROWDS := Cabins.CROWDS
const CABINFUL := 4


static func sizes(caps: Array, heads: int, crowds: int) -> Array:
	# How many sleep in each of these cabins, biggest cabin first: `crowds` cabinfuls, then twos, then cabinfuls again if
	# there would otherwise not be room for all.
	var out: Array = []
	var left: int = heads
	var after := 0      # the beds in the cabins still to come
	for cap in caps:
		after += int(cap)
	for cap in caps:
		after -= int(cap)
		var must: int = left - after
		var n: int = mini(2, cap)
		if crowds > 0 and cap > 2:
			crowds -= 1
			n = cap
		elif must > n or (left == 3 and cap > 2):
			n = cap      # and a couple and one over are a family of three
		if left == n + 1 and n > 2 and must < n:
			n -= 1      # nobody is left to travel alone if it can be helped
		n = mini(n, left)
		out.append(n)
		left -= n
	return out


static func draw(left: Dictionary, among: Array) -> String:
	# One type, by how many of each are still to be found a cabin, or "" with none of these left.
	var total := 0
	for id in among:
		total += maxi(0, int(left.get(id, 0)))
	if total == 0:
		return ""
	var x: int = randi() % total
	for id in among:
		x -= maxi(0, int(left.get(id, 0)))
		if x < 0:
			return id
	return ""


static func book(rooms: Array, kinds: Array, mix: Array) -> Array:
	# The parties for a cruise: [{room, type, size}], in the order they board. `kinds` is the kind of cabin each guest pays for,
	# `mix` the type of each, and both are only counted: a party is all of one type.
	var left := {}
	for id in mix:
		left[id] = int(left.get(id, 0)) + 1
	var crowds: Array = []      # the cabinfuls: five of a family type are one party, and now and then two, so none comes more often than it books
	for id in CROWDS:
		if left.has(id):
			for i in floori(int(left[id]) / float(CABINFUL) + randf()):
				crowds.append(id)
	crowds.shuffle()
	var out: Array = []
	var done := {}
	for kind in kinds:
		if done.has(kind):
			continue
		done[kind] = true
		var mine: Array = rooms.filter(func(r): return r.type == kind and r.cap > 0)
		mine.sort_custom(func(a, b): return a.cap > b.cap if a.cap != b.cap else rooms.find(a) < rooms.find(b))
		var all: Array = sizes(mine.map(func(r): return r.cap), kinds.count(kind), crowds.size())
		for i in all.size():
			if all[i] > 0:
				var id: String = crowds.pop_back() if all[i] > 2 and not crowds.is_empty() else ""
				out.append({"room": mine[i], "type": id, "size": all[i]})
				if id != "":
					left[id] -= int(all[i])
	# The rest are drawn from everybody else. Couples have the balconies before anything, and then friends who fill a cabin between them.
	var rest: Array = left.keys().filter(func(id): return not CROWDS.has(id))
	for turn in 3:
		for one in out:
			if one["type"] == "" and (0 if one["room"].type == "balcony" else (1 if int(one["size"]) > 2 else 2)) == turn:
				var id: String = draw(left, rest)
				if id == "":
					id = draw(left, left.keys())
				one["type"] = id if id != "" else PaxTypes.default_type()
				left[one["type"]] = int(left.get(one["type"], 0)) - int(one["size"])
	out.shuffle()
	return out


static func words(type: String, size: int) -> String:
	# What a party is, for a card.
	if size <= 0:
		return "Nobody"
	if size == 1:
		return "One, travelling alone"
	if type == "family":
		return "A parent and child" if size == 2 else "A family of %s" % ["three", "four"][mini(size, 4) - 3]
	if type == "party":
		return "%s old friends" % ["Two", "Three", "Four"][mini(size, 4) - 2]
	return ["A couple", "Three friends", "Two couples, friends"][mini(size, 4) - 2]


static func cabin_words(r) -> String:
	# Who has booked this cabin, and the beds they have over.
	var n: int = r.residents.size()
	if n == 0:
		return "Nobody this cruise"
	var spare: int = r.cap - n
	return words(r.residents[0].type, n) + ("" if spare <= 0 else ", %d %s to spare" % [spare, "bed" if spare == 1 else "beds"])
