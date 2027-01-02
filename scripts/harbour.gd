extends RefCounted
# Where the ship is, as far as anybody looking at her can tell: how far off the quay, how fast she is going, and what the
# place looks like. One harbour serves every port. It has the same quay, pier and terminal everywhere, and one of three
# towns behind it, by the port's region. Nothing here touches the rules: they only know "in port" and "at sea".

const Kit = preload("res://scripts/kit3d.gd")
const Ports = preload("res://scripts/ports.gd")
const Pieces = preload("res://scripts/pieces3d.gd")
const Liner = preload("res://scripts/liner3d.gd")

const KEEL := -3.3
const TOP := -0.14            # the quay is level with the lowest deck
const EDGE := -1.9            # the quay across her stern ends here,
const PIER := -2.2            # the pier along her far side here,
static var HEAD: float:       # and the pier itself at her shoulder, however long she is,
	get: return roundf(Liner.shoulder())
const BEACH := 38.0           # with the town a little short of that
const CRUISE := 6.0           # squares a second at full speed, on the game's clock
const PICK_UP := 10.0         # seconds to get there
static var GONE: float:       # by which time the land is out of sight
	get: return HEAD + 54.0
const CAY := Vector3(19, -36, 10.5)      # where the tenders run there is no quay, but a landing on an island: where, and how far across
const JETTY := Vector3(6.4, KEEL, -21.0)
const SEA := {      # by region: deep and light water, in harbour
	"": ["0d4c86", "11558f"], "tropics": ["178bab", "1f99b4"], "ruins": ["136b9d", "1975a5"], "fjords": ["205d75", "26677d"]}
const ROUGH := [["0d4c86", "11558f"], ["18496f", "1d547b"], ["183852", "1e425c"]]


# ---------------------------------------------------------------- where she is
static func sailed(s: float) -> float:
	# How far she has gone, s seconds after casting off: gathering way, and then steadily.
	return CRUISE * s * s / (2.0 * PICK_UP) if s < PICK_UP else CRUISE * (s - PICK_UP * 0.5)


static func away() -> float:
	# How many seconds that takes until the land is out of sight.
	return GONE / CRUISE + PICK_UP * 0.5


static func now(g) -> Dictionary:
	# off: squares from her berth. way: 0 stopped to 1 full speed. port: which port that is, or "" out at sea.
	var here := {"off": 0.0, "way": 0.0, "port": Ports.HOME, "anchored": false, "coming": false}
	if g.phase != g.PH_SEA:
		return here
	if not g.port_today.is_empty():
		here["port"] = str(g.port_today["id"])
		here["anchored"] = g.exc.tender.has(here["port"])
		return here
	var before: float = g.day_t                                 # since she left the last place, if that was this morning
	var left: float = g.DAY_LEN + g.day_extra - g.day_t         # until she reaches the next, if that is tonight
	var last: String = berth_on(g, g.day - 1)
	var next: String = berth_on(g, g.day + 1)
	if last != "" and before < away() and (next == "" or before <= left):
		return {"off": sailed(before), "way": minf(1.0, before / PICK_UP), "port": last, "anchored": g.exc.tender.has(last) and last != Ports.HOME, "coming": false}
	if next != "" and left < away():
		return {"off": sailed(left), "way": minf(1.0, left / PICK_UP), "port": next, "anchored": g.exc.tender.has(next) and next != Ports.HOME, "coming": true}
	return {"off": GONE, "way": 1.0, "port": "", "anchored": false, "coming": false}


static func berth_on(g, day: int) -> String:
	# The port she is in on that day of the cruise, or "" at sea. She is at home the day before and the day after.
	if day < 1 or day > g.schedule.size():
		return Ports.HOME
	var d: Dictionary = g.schedule[day - 1]
	return str(d["port"]) if d["type"] == "port" else ""


static func region(port: String) -> String:
	return str(Ports.get_port(port).get("region", "")) if port != "" else ""


static func h(i: int, k: int) -> int:
	return absi((i * 73856093) ^ (k * 19349663)) % 1000


static func odd(i: int, k: int) -> float:
	# A fixed number between 0 and 1 for the i-th thing: never the game's dice.
	return h(i, k) / 1000.0


# ---------------------------------------------------------------- the place
const LOOK := {      # ground, second ground, wall colours, roof, terminal roof, terminal trim
	"tropics": {"land": "ecd9a8", "green": "8dbb6a", "walls": ["f6c9b4", "bfe3dc", "fbe7a6", "f3b5c0", "cfe0f2"], "roofs": ["c98d52", "d9a765"], "top": "2e9c97", "trim": "ff8a6a"},
	"ruins": {"land": "e2d1ad", "green": "a9ab72", "walls": ["f7f1e4", "f2e6d2", "fbf6ea", "ecd9bf"], "roofs": ["cf7650", "bd6544"], "top": "cf7650", "trim": "3a72a8"},
	"fjords": {"land": "8d998f", "green": "6c8f6c", "walls": ["b8483c", "e0ad4a", "e9e4d8", "5d7f8c", "b8483c"], "roofs": ["4a5560", "5a4a48"], "top": "4a5560", "trim": "b8483c"}}


static func mesh(where: String) -> Mesh:
	var k := Kit.new()
	var look: Dictionary = LOOK.get(where, LOOK["tropics"])
	quay(k)
	terminal(k, look)
	town(k, where if LOOK.has(where) else "tropics", look)
	k.base = Transform3D.IDENTITY
	return k.mesh()


static func quay(k: Kit) -> void:
	var stone := "d8cfbf"
	var kerb := "f1ebde"
	var deep: float = -KEEL + TOP + 1.0
	k.box(Vector3(EDGE - 16.0, KEEL - 1.0, 14.0), Vector3(32, deep, 68), stone, 0.1)      # across her stern
	k.box(Vector3((EDGE + HEAD) * 0.5 - 0.2, KEEL - 1.0, PIER - 8.0), Vector3(HEAD - EDGE + 0.4, deep, 16), stone, 0.1)      # and along her far side
	k.box(Vector3(EDGE - 0.25, TOP - 0.05, 22.9), Vector3(0.5, 0.12, 50.2), kerb, 0.03)
	k.box(Vector3((EDGE + HEAD) * 0.5, TOP - 0.05, PIER - 0.25), Vector3(HEAD - EDGE, 0.12, 0.5), kerb, 0.03)
	k.box(Vector3(HEAD - 0.25, TOP - 0.05, PIER - 8.0), Vector3(0.5, 0.12, 16), kerb, 0.03)
	k.box(Vector3(EDGE - 1.15, TOP - 0.02, 22.0), Vector3(0.1, 0.03, 49), "e5b93f", 0.005)      # stand behind the yellow line
	k.box(Vector3((EDGE + HEAD) * 0.5, TOP - 0.02, PIER - 1.15), Vector3(HEAD - EDGE - 1.0, 0.03, 0.1), "e5b93f", 0.005)
	for i in 8:      # the joints in the paving
		k.box(Vector3(EDGE - 16.0, TOP - 0.02, -1.0 + i * 5.0), Vector3(31, 0.028, 0.06), "c5bba9", 0.005)
	for i in int(HEAD / 5.0):
		k.box(Vector3(2.0 + i * 5.0, TOP - 0.02, PIER - 8.0), Vector3(0.06, 0.028, 15), "c5bba9", 0.005)
	for i in 7:
		bollard(k, Vector3(EDGE - 0.6, TOP, 0.5 + i * 5.0))
		k.box(Vector3(EDGE + 0.12, -1.0, 2.0 + i * 5.0), Vector3(0.3, 0.8, 0.5), "3a2f3a", 0.1)      # tyres, for the paintwork
	for i in int(HEAD / 5.5):
		bollard(k, Vector3(3.0 + i * 5.5, TOP, PIER - 0.6))
	for z in [-0.6, 13.6, 21.0, 28.0]:
		lamp(k, Vector3(EDGE - 1.8, TOP, z))
	for i in int(HEAD / 9.0):
		lamp(k, Vector3(5.0 + i * 9.0, TOP, PIER - 1.9))
	for spot in [[-4.8, 14.6, 0.0], [-6.4, 15.6, 90.0], [-5.6, 23.4, 0.0], [31.5, -6.0, 90.0], [34.0, -7.2, 0.0], [37.0, -5.6, 90.0]]:
		supplies(k, Vector3(spot[0], TOP, spot[1]), spot[2])
	k.base = Transform3D(Kit.turn(Vector3(0, 90, 0)), Vector3(35.0, TOP, -10.4))
	truck(k, "3f78a8")
	k.base = Transform3D(Kit.turn(Vector3(0, 180, 0)), Vector3(-9.0, TOP, 17.6))
	truck(k, "c8573f")
	k.base = Transform3D(Kit.turn(Vector3(0, 90, 0)), Vector3(-9.6, TOP, 6.0))
	coach(k)
	for at in [Vector3(-3.6, TOP, 3.2), Vector3(-3.6, TOP, 11.6)]:      # either side of the gangway
		k.base = Transform3D(Basis.from_scale(Vector3.ONE * 1.7), at)
		Pieces.plant(k)
	k.base = Transform3D.IDENTITY


static func bollard(k: Kit, at: Vector3) -> void:
	k.post(at, 0.13, 0.16, 0.26, "3b4560")
	k.post(at + Vector3(0, 0.24, 0), 0.21, 0.19, 0.12, "3b4560", 0.04)


static func lamp(k: Kit, at: Vector3) -> void:
	k.post(at, 0.07, 0.13, 0.25, "3b4560")
	k.tube(at, at + Vector3(0, 2.1, 0), 0.05, "3b4560")
	k.ball(at + Vector3(0, 2.25, 0), Vector3.ONE * 0.2, "ffeeb0")


static func supplies(k: Kit, at: Vector3, turned: float) -> void:
	# A pallet of the ship's necessities: crates, sacks and a barrel.
	k.base = Transform3D(Kit.turn(Vector3(0, turned, 0)), at)
	k.box(Vector3.ZERO, Vector3(1.5, 0.12, 1.2), "a97c4e", 0.02)
	var i: int = absi(roundi(at.x * 7.0 + at.z * 3.0))
	k.box(Vector3(-0.35, 0.12, -0.2), Vector3(0.7, 0.55, 0.65), ["c99a5f", "d3a86d"][i % 2], 0.03)
	k.box(Vector3(-0.35, 0.67, -0.2), Vector3(0.6, 0.42, 0.55), ["4f9a7a", "c8573f", "3f78a8"][i % 3], 0.03)
	k.post(Vector3(0.42, 0.12, -0.22), 0.24, 0.24, 0.62, "8a5a3a", 0.05)
	k.box(Vector3(0.3, 0.12, 0.34), Vector3(0.55, 0.26, 0.34), "efe3c8", 0.1)
	k.box(Vector3(0.24, 0.36, 0.34), Vector3(0.5, 0.22, 0.32), "e6d7b6", 0.1)
	k.base = Transform3D.IDENTITY


static func wheels(k: Kit, xs: Array, half: float, r: float) -> void:
	for x in xs:
		for s in [-1.0, 1.0]:
			k.post(Vector3(x, r, s * half - 0.09), r, r, 0.18, "2b2f3a", 0.03, Vector3(90, 0, 0))


static func truck(k: Kit, col: String) -> void:
	k.box(Vector3(-0.55, 0.45, 0), Vector3(2.9, 1.5, 1.45), "f4f1e8", 0.06)
	k.box(Vector3(-0.55, 0.85, 0), Vector3(2.92, 0.3, 1.47), col, 0.02)
	k.box(Vector3(1.45, 0.35, 0), Vector3(1.05, 1.15, 1.35), col, 0.12)
	k.box(Vector3(1.6, 0.9, 0), Vector3(0.8, 0.42, 1.38), "2d5570", 0.04)
	k.box(Vector3(0.1, 0.28, 0), Vector3(3.9, 0.18, 1.2), "3b4560", 0.03)
	wheels(k, [-1.3, 1.4], 0.62, 0.3)


static func coach(k: Kit) -> void:
	k.box(Vector3(0, 0.3, 0), Vector3(5.0, 1.55, 1.5), "f4f1e8", 0.14)
	k.box(Vector3(0, 0.45, 0), Vector3(5.02, 0.3, 1.52), "2e9c97", 0.02)
	for i in 6:
		k.box(Vector3(-2.0 + i * 0.78, 1.0, 0), Vector3(0.62, 0.52, 1.54), "2d5570", 0.03)
	k.box(Vector3(2.42, 0.95, 0), Vector3(0.2, 0.65, 1.3), "2d5570", 0.04)
	wheels(k, [-1.6, 1.6], 0.66, 0.32)


static func terminal(k: Kit, look: Dictionary) -> void:
	# Long and low on the pier, glass towards the ship, with a covered way round to the gangway.
	var z := -12.6
	k.box(Vector3(14, TOP, z), Vector3(24, 2.5, 6.4), "f4efe3", 0.1)
	k.box(Vector3(14, TOP + 2.5, z), Vector3(25.2, 0.3, 7.6), look["top"], 0.08)
	k.box(Vector3(14, TOP + 2.8, z), Vector3(17, 0.7, 3.4), "f4efe3", 0.08)
	k.box(Vector3(14, TOP + 3.5, z), Vector3(18, 0.25, 4.2), look["top"], 0.08)
	k.box(Vector3(14, TOP + 2.05, z + 3.24), Vector3(24, 0.22, 0.1), look["trim"], 0.02)
	for i in 11:
		if i == 5:
			continue
		k.box(Vector3(3.2 + i * 2.16, TOP + 0.45, z + 3.2), Vector3(1.8, 1.4, 0.1), "2d5570", 0.03)
		k.box(Vector3(2.8 + i * 2.16, TOP + 0.55, z + 3.24), Vector3(0.35, 1.15, 0.06), "5f93ac", 0.02)
	k.box(Vector3(14, TOP, z + 3.2), Vector3(1.9, 1.9, 0.14), look["trim"], 0.05)      # the doors
	k.box(Vector3(14, TOP, z + 3.26), Vector3(1.5, 1.7, 0.1), "22384a", 0.02)
	for i in 3:
		k.box(Vector3(1.94, TOP + 0.6, z - 1.9 + i * 1.9), Vector3(0.1, 1.2, 1.3), "2d5570", 0.03)
	for i in 6:      # the awning, striped
		k.box(Vector3(11.7 + i * 0.92, TOP + 2.0, z + 3.9), Vector3(0.92, 0.08, 1.5), [look["trim"], "fbf6ea"][i % 2], 0.01, Vector3(12, 0, 0))
	for x in [9.0, 19.0]:
		k.box(Vector3(x, TOP, z + 4.0), Vector3(1.6, 0.4, 0.5), "a97c4e", 0.04)      # somewhere to wait
	for i in 7:      # the covered way
		for zz in [-6.9, -5.5]:
			k.tube(Vector3(-0.6 + i * 2.1, TOP, zz), Vector3(-0.6 + i * 2.1, TOP + 1.7, zz), 0.05, "f4efe3")
	k.box(Vector3(5.7, TOP + 1.7, -6.2), Vector3(13.6, 0.12, 1.9), look["trim"], 0.04)
	k.box(Vector3(5.7, TOP + 1.8, -6.2), Vector3(13.6, 0.06, 0.6), "fbf6ea", 0.02)


# ---------------------------------------------------------------- the towns
const PEAKS := [[31.0, -45.0, 5.5, 10.0], [22.0, -56.0, 8.0, 17.0], [6.0, -66.0, 11.0, 22.0]]      # x, z, how wide, how high


static func town(k: Kit, where: String, look: Dictionary) -> void:
	var deep: float = -KEEL + TOP + 0.9
	k.box(Vector3(-14, KEEL - 1.0, -56), Vector3(104, deep, 76), look["land"], 0.3)
	k.box(Vector3(-46, KEEL - 1.0, 14.0), Vector3(30, deep, 68), look["land"], 0.3)
	k.box(Vector3(-14, TOP - 0.1, -21.2), Vector3(100, 0.05, 2.6), "b9b2a4", 0.02)      # the harbour road
	for i in 17:
		k.box(Vector3(-60 + i * 5.8, TOP - 0.06, -21.2), Vector3(1.6, 0.03, 0.12), "f1ebde", 0.005)
	for i in 14:      # patches of whatever grows here
		var at := Vector3(-56 + odd(i, 3) * 84.0, TOP - 0.18, -30 - odd(i, 5) * 50.0)
		if at.x + at.z < -56.0:
			continue
		k.post(at, 3.0 + odd(i, 7) * 3.5, 3.4 + odd(i, 7) * 3.5, 0.14, look["green"], 0.05)
	for i in 9:      # rocks where the land stops
		k.ball(Vector3(37.6 + odd(i, 11) * 1.4, -2.6 + odd(i, 2), -24 - i * 6.0), Vector3(1.6 + odd(i, 13), 1.4, 1.8), "a59c8c" if where != "fjords" else "6b7672")
	var n := 0
	for row in 4:
		for i in 13:
			n += 1
			var plot := Vector2(-58 + i * 7.2, -26 - row * 9.5)
			if plot.x + plot.y < -52.0:      # off the left of the picture, however far out she is seen from
				continue
			if where == "fjords" and PEAKS.any(func(m): return plot.distance_to(Vector2(m[0], m[1])) < m[2] + 4.0):
				continue
			if odd(n, 17) < 0.2 + 0.08 * row:
				green(k, where, Vector3(-58 + i * 7.2 + odd(n, 19) * 3.0, TOP - 0.1, -26 - row * 9.5 - odd(n, 23) * 3.0), n)
				continue
			k.base = Transform3D(Kit.turn(Vector3(0, [0, 90][n % 2], 0)), Vector3(-58 + i * 7.2 + odd(n, 19) * 2.0, TOP - 0.1, -26 - row * 9.5 - odd(n, 23) * 2.0))
			house(k, where, look, n)
			k.base = Transform3D.IDENTITY
			green(k, where, Vector3(-54.6 + i * 7.2, TOP - 0.1, -23.6 - row * 9.5), n + 60)
	match where:
		"ruins":
			temple(k, Vector3(24, TOP - 0.1, -34))
		"fjords":
			for m in PEAKS:
				mountain(k, Vector3(m[0], TOP - 0.6, m[1]), m[2], m[3])
		_:
			for p in [[-3, -27.5, "ff7266"], [2, -28.6, "ffd84d"], [27, -26.8, "7fd0c0"]]:
				k.base = Transform3D(Basis.from_scale(Vector3.ONE * 1.6), Vector3(p[0], TOP, p[1]))
				Pieces.parasol(k, p[2])
			k.base = Transform3D.IDENTITY


static func mountain(k: Kit, at: Vector3, r: float, h: float) -> void:
	k.post(at, 0.7, r, h, "7d8a8a", 0.3)
	k.post(at + Vector3(r * 0.55, 0, r * 0.3), 0.6, r * 0.62, h * 0.55, "72807f", 0.3)
	k.post(at + Vector3(0, h * 0.62, 0), 0.72, r * 0.38 + 0.36, h * 0.39, "f2f5f6", 0.3)      # snow, where it is always on somebody's hat


static func island(where: String) -> Mesh:
	# A landing for the tenders: a jetty, a sign and a handful of houses.
	var k := Kit.new()
	var look: Dictionary = LOOK.get(where, LOOK["tropics"])
	var mid := Vector3(CAY.x, KEEL, CAY.y)
	k.post(mid + Vector3(0, -1.0, 0), CAY.z - 1.2, CAY.z + 0.6, 1.7, look["land"], 0.4)
	k.post(mid + Vector3(1.0, 0.55, -1.0), CAY.z - 4.4, CAY.z - 3.2, 0.5, look["green"], 0.2)
	for i in 9:
		var a: float = i * TAU / 9 + 0.3
		k.ball(mid + Vector3(cos(a) * CAY.z, 0.05, sin(a) * CAY.z), Vector3(0.9 + odd(i, 5), 0.7, 0.8), "a59c8c" if where != "fjords" else "6b7672")
	var spots := [[-4.6, 1.2], [0.4, 3.4], [4.6, -0.6], [-0.8, -3.6]]
	for i in spots.size():
		k.base = Transform3D(Kit.turn(Vector3(0, [0, 90][i % 2], 0)), mid + Vector3(spots[i][0], 0.72, spots[i][1]))
		house(k, where, look, i + 3)
	k.base = Transform3D.IDENTITY
	for p in [[-7.0, -2.4], [2.6, 6.4], [-3.0, 6.6], [6.6, 3.4], [3.0, -6.0], [-5.0, -5.8]]:
		green(k, where, mid + Vector3(p[0], 0.6, p[1]), int(p[0] * 3.0) + 40)
	if where == "fjords":
		mountain(k, mid + Vector3(4.0, 0.3, -5.4), 5.0, 10.0)
	var shore := Vector3(CAY.x - 5.2, KEEL + 0.75, CAY.y + 7.6)
	var end := JETTY + Vector3(0, 0.75, 0)
	var turned: float = rad_to_deg(atan2(-(end.z - shore.z), end.x - shore.x))
	k.box((shore + end) * 0.5, Vector3(shore.distance_to(end), 0.16, 1.5), "b98a58", 0.02, Vector3(0, turned, 0))
	for i in 5:
		var on: Vector3 = shore.lerp(end, i / 4.0)
		for s in [-0.7, 0.7]:
			k.post(on + Vector3(s * 0.7, -1.6, s * 0.7), 0.1, 0.1, 2.0, "8a5a3a", 0.02)
	return k.mesh()


static func gable(k: Kit, w: float, d: float, up: float, col: String, flat: float = 0.7) -> void:
	# A pitched roof on a house w wide and d deep: a square bar on its edge, squashed, with its lower half inside the walls.
	var side: float = d * 0.78
	var keep: Transform3D = k.base
	k.base = keep * Transform3D(Basis.from_scale(Vector3(1, flat, 1)), Vector3(0, up, 0))
	k.box(Vector3(0, -side * 0.5, 0), Vector3(w + 0.4, side, side), col, 0.05, Vector3(45, 0, 0))
	k.base = keep


static func house(k: Kit, where: String, look: Dictionary, n: int) -> void:
	var w: float = 3.2 + odd(n, 29) * 1.6
	var d: float = 3.0 + odd(n, 31) * 0.8
	var h: float = 2.0 + odd(n, 37) * 1.3
	var wall: String = look["walls"][n % look["walls"].size()]
	var roof: String = look["roofs"][n % look["roofs"].size()]
	var shutter: String = {"tropics": "2e9c97", "ruins": "3a72a8", "fjords": "f4f1e8"}[where]
	k.box(Vector3.ZERO, Vector3(w, h, d), wall, 0.05)
	if where == "ruins" and n % 3 != 0:      # flat-topped, with a parapet; now and then a dome
		k.box(Vector3(0, h, 0), Vector3(w + 0.16, 0.22, d + 0.16), "fffaf0", 0.05)
		if n % 5 == 1:
			k.ball(Vector3(0, h + 0.1, 0), Vector3(1.15, 1.2, 1.15), "3a72a8")
		elif n % 5 == 2:
			k.box(Vector3(w * 0.2, h, 0), Vector3(w * 0.5, 1.3, d * 0.7), wall, 0.05)
	else:
		gable(k, w, d, h, roof, 0.55 if where != "fjords" else 0.95)
	if where == "fjords":
		k.box(Vector3(w * 0.25, h + d * 0.2, 0), Vector3(0.4, 1.1, 0.4), "6b5a52", 0.04)
	for s in [-1.0, 1.0]:      # a door and windows on every side anybody sees
		for i in 2:
			k.box(Vector3((i - 0.5) * w * 0.55, h * 0.42, s * d * 0.5), Vector3(0.78, 0.8, 0.08), shutter, 0.02)
			k.box(Vector3((i - 0.5) * w * 0.55, h * 0.42 + 0.05, s * d * 0.5), Vector3(0.46, 0.7, 0.12), "35566a", 0.02)
		k.box(Vector3(0, 0, s * d * 0.5), Vector3(0.62, 1.15, 0.1), "7a5238", 0.03)
		k.box(Vector3(s * w * 0.5, h * 0.42, 0), Vector3(0.1, 0.8, 0.6), "35566a", 0.02)


static func green(k: Kit, where: String, at: Vector3, n: int) -> void:
	var big: float = 0.85 + odd(n, 41) * 0.5
	match where:
		"tropics":
			var lean := Vector3((odd(n, 43) - 0.5) * 1.2, 3.4 * big, (odd(n, 47) - 0.5) * 1.2)
			k.tube(at, at + lean, 0.13, "a57a4c")
			for i in 7:
				var a: float = i * TAU / 7 + n
				var dir := Vector3(sin(a), 0, cos(a))
				k.put(Kit.turned(0.2), Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, 1.85) * Basis.from_scale(Vector3(0.3, 1.0 * big, 0.08)), at + lean + dir * 0.9 * big + Vector3(0, -0.12, 0)), ["3f9a46", "5cb74f"][i % 2])
		"ruins":      # cypresses, and olives between
			if n % 2 == 0:
				k.ball(at + Vector3(0, 1.9 * big, 0), Vector3(0.5, 1.9, 0.5) * big, "3f6e48")
			else:
				k.tube(at, at + Vector3(0, 0.9, 0), 0.12, "8a6a48")
				k.ball(at + Vector3(0, 1.5, 0), Vector3(1.0, 0.8, 1.0) * big, "8fa066")
		_:
			k.tube(at, at + Vector3(0, 0.7, 0), 0.13, "6b4a34")
			for i in 3:
				k.post(at + Vector3(0, 0.5 + i * 0.85 * big, 0), 0.05, (1.05 - i * 0.25) * big, 1.3 * big, ["2f5f48", "37704f", "2f5f48"][i], 0.03)


static func temple(k: Kit, at: Vector3) -> void:
	# The attraction, and the scaffolding that is always on it.
	k.box(at, Vector3(11, 0.35, 6.6), "eadfc8", 0.04)
	k.box(at + Vector3(0, 0.35, 0), Vector3(10.2, 0.35, 5.8), "f2e9d6", 0.04)
	for i in 6:
		for s in [-1.0, 1.0]:
			if i == 4 and s > 0.0:      # this one fell over
				continue
			k.post(at + Vector3(-4.4 + i * 1.76, 0.7, s * 2.3), 0.3, 0.36, 3.2, "f7f1e2", 0.04)
	k.box(at + Vector3(-1.75, 3.9, 0), Vector3(6.6, 0.5, 5.4), "f2e9d6", 0.05)
	k.post(at + Vector3(3.2, 0.3, 4.4), 0.3, 0.36, 3.0, "f7f1e2", 0.04, Vector3(90, 60, 0))
	for x in [2.6, 4.2, 5.8]:
		for z in [-3.4, 3.2]:
			k.tube(at + Vector3(x, 0, z), at + Vector3(x, 5.2, z), 0.05, "b0793f")
	for y in [1.8, 3.4, 5.0]:
		k.box(at + Vector3(4.2, y, 3.2), Vector3(3.6, 0.08, 0.7), "d9a765", 0.01)
		k.tube(at + Vector3(2.4, y + 0.5, 3.5), at + Vector3(6.0, y + 0.5, 3.5), 0.04, "b0793f")


# ---------------------------------------------------------------- the things that move
static func prop(k: Kit, what: String) -> bool:
	match what:
		"trolley":      # a tug and two barrows of other people's luggage, going +x
			k.box(Vector3(1.6, 0.18, 0), Vector3(1.1, 0.42, 0.7), "e5b93f", 0.08)
			k.box(Vector3(1.3, 0.55, 0), Vector3(0.3, 0.4, 0.6), "3b4560", 0.05)
			k.tube(Vector3(1.75, 0.55, 0), Vector3(1.6, 0.9, 0), 0.04, "3b4560")
			wheels(k, [1.25, 1.95], 0.34, 0.15)
			for c in 2:
				var x: float = 0.15 - c * 1.6
				k.box(Vector3(x, 0.22, 0), Vector3(1.3, 0.1, 0.8), "8c9ea8", 0.02)
				k.tube(Vector3(x + 0.6, 0.27, 0), Vector3(x + 1.0, 0.27, 0), 0.03, "3b4560")
				k.box(Vector3(x - 0.33, 0.32, -0.1), Vector3(0.5, 0.42, 0.55), ["c8423a", "4fae7c"][c], 0.05)
				k.box(Vector3(x + 0.25, 0.32, 0.08), Vector3(0.45, 0.55, 0.5), ["3f78d8", "b5733c"][c], 0.05)
				k.box(Vector3(x - 0.3, 0.74, -0.05), Vector3(0.55, 0.28, 0.4), ["f0ad3a", "8a5ab0"][c], 0.05)
				wheels(k, [x - 0.4, x + 0.4], 0.38, 0.13)
		"tender":
			Liner.lifeboat(k, 0, 0.22, 0)
		"ropes14", "ropes18", "ropes22":      # from her quarters to the bollards
			var wide := float(what.trim_prefix("ropes"))
			for z in [[0.6, 0.5], [wide - 0.6, wide + 1.5], [2.4, 5.5], [wide - 2.4, wide - 3.5]]:
				var a := Vector3(0.4, -0.75, z[0])
				var b := Vector3(EDGE - 0.6, TOP + 0.22, z[1])
				var mid: Vector3 = (a + b) * 0.5 + Vector3(0, -0.3, 0)
				k.tube(a, mid, 0.05, "e9dcc0")
				k.tube(mid, b, 0.05, "e9dcc0")
		"ladder":      # down to the tenders, where there is no quay to step on to
			for i in 9:
				k.box(Vector3(-0.3 - i * 0.42, -0.12 - i * 0.33, 0), Vector3(0.4, 0.07, 0.8), "8a93a8", 0.01)
			for z in [-0.42, 0.42]:
				k.tube(Vector3(0, 0.45, z), Vector3(-3.7, -2.35, z), 0.035, "d9a441")
				for i in 4:
					k.tube(Vector3(-0.3 - i * 1.1, -0.1 - i * 0.86, z), Vector3(-0.3 - i * 1.1, 0.24 - i * 0.84, z), 0.025, "ffffff")
			k.box(Vector3(-4.4, KEEL + 0.05, 0), Vector3(1.5, 0.3, 1.6), "a97c4e", 0.05)
		_:
			return false
	return true
