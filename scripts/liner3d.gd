extends RefCounted
# PROTOTYPE - the rest of the liner. The squares you can build on (x from 0 to `aft`) are her after decks; everything
# here is what makes a ship of them: the hull all the way to a raked bow, the superstructure, the bridge, the funnel.
# Shown with `-- --liner=5` (or 6, or 7): how many times longer than she is wide. Nothing here touches the game's rules.

const Kit = preload("res://scripts/kit3d.gd")

const B := 20.0            # her beam, the twenty rows of the grid
const STOREY := 1.5
const KEEL := -3.3         # the water
const WHITE := "f3f0e8"
const CREASE := "d9d8d6"
const NAVY := "243e55"
const DARK := "1c3044"
const TEAK := "c5a477"
const STEEL := "8c9ea8"
const GLASS := "2d5570"
const SKY := "7fb0bf"
const ACCENT := "d98049"
const RAKE := 9.0          # how far the stem leans out over the water
const LEDGE := 0.95        # how deep the boat deck is let into her side

static var ratio := -1.0


static func on() -> bool:
	if ratio < 0.0:
		ratio = 0.0
		for a in OS.get_cmdline_user_args():
			if a.begins_with("--liner="):
				ratio = clampf(float(a.get_slice("=", 1)), 4.0, 8.0)
	return ratio > 0.0


static func length() -> float:
	return B * ratio


static func shoulder() -> float:
	# Where she begins to narrow.
	return length() * 0.66


static func sheer(x: float) -> float:
	# How high the hull's edge is: level along the playable decks, rising to the bow.
	return 2.0 * smoothstep(length() * 0.74, length(), x)


static func edge(s: float, y: float) -> Vector2:
	# A point on her side: s from 0 at the stern to 1 at the stem, at a height. Returns how far along and how far out.
	var deep: float = clampf((y - KEEL) / (2.0 - KEEL), -0.1, 1.0)      # 0 at the water, 1 at the bow rail
	var from: float = shoulder()
	var turn: float = from / length()
	if s <= turn:
		var x: float = s * length()
		var r := 2.6
		var half: float = B * 0.5 - r + sqrt(maxf(0.0, r * r - pow(maxf(0.0, r - x), 2.0)))
		var under: float = 0.22 * (1.0 - deep) * (1.0 - deep)      # the turn of the bilge
		return Vector2(x + (1.0 - deep) * 1.3 * maxf(0.0, 1.0 - x / 6.0), half + 0.3 - under)
	var v: float = (s - turn) / (1.0 - turn)
	var tip: float = length() - RAKE * pow(1.0 - deep, 1.25)
	var fine: float = lerpf(1.55, 2.7, deep)      # sharp at the water, full at the rail: that is the flare
	return Vector2(lerpf(from, tip, v), (B * 0.5 + 0.3 - 0.22 * (1.0 - deep) * (1.0 - deep)) * (1.0 - pow(v, fine)))


static func half_at(x: float, y: float) -> float:
	# Half her width at x.
	var a := 0.0
	var b := 1.0
	for i in 18:
		var m: float = (a + b) * 0.5
		if edge(m, y).x < x:
			a = m
		else:
			b = m
	return edge(a, y).y


static func stations() -> Array:
	var out: Array = []
	for i in 9:
		out.append(2.6 * i / 8.0 / length())
	var turn: float = shoulder() / length()
	for i in range(1, 13):
		out.append(lerpf(2.6 / length(), turn, i / 12.0))
	for i in range(1, 25):
		out.append(lerpf(turn, 1.0, i / 24.0))
	return out


static func strake(k: Kit, top: Callable, bottom: Callable, col: String, sides: Array = [-1, 1], from: float = 0.0, to: float = 1.0) -> void:
	# A strip of plating from one height to another, all the way along one side or both.
	var st: Array = [from]
	for s in stations():
		if s > from and s < to:
			st.append(s)
	st.append(to)
	for side in sides:
		var a := PackedVector3Array()
		var b := PackedVector3Array()
		for s in st:
			var x: float = s * length()
			var hi: Vector2 = edge(s, top.call(x))
			var lo: Vector2 = edge(s, bottom.call(x))
			a.append(Vector3(hi.x, top.call(x), B * 0.5 + side * hi.y))
			b.append(Vector3(lo.x, bottom.call(x), B * 0.5 + side * lo.y))
		loft(k, a, b, col, Vector3(0, 0, side))


static func loft(k: Kit, a: PackedVector3Array, b: PackedVector3Array, col: String, out: Vector3) -> void:
	# The skin between two lines of the same number of points, facing `out`, smoothed along its length.
	var p := PackedVector3Array()
	var q := PackedVector3Array()
	var t := PackedInt32Array()
	for i in a.size():
		var along: Vector3 = a[mini(i + 1, a.size() - 1)] - a[maxi(i - 1, 0)]
		var n: Vector3 = along.cross(a[i] - b[i]).normalized()
		if n.length() < 0.5:
			n = out
		if n.dot(out) < 0.0:
			n = -n
		p.append_array([a[i], b[i]])
		q.append_array([n, n])
		if i > 0:
			var c: int = i * 2
			t.append_array([c - 2, c - 1, c, c, c - 1, c + 1])
	k.put([p, q, Kit.facing(p, q, t)], Transform3D.IDENTITY, col)


static func fixed(y: float) -> Callable:
	return func(_x): return y


static func build(k: Kit, aft: float, paint: Array, boats: int) -> void:
	hull(k, aft, paint, boats)
	house(k, aft, paint)
	foredeck(k, paint)


# ---------------------------------------------------------------- the hull
static func hull(k: Kit, aft: float, paint: Array, boats: int) -> void:
	var L: float = length()
	var rail := func(x): return sheer(x)
	var a: float = 5.0 / L      # the boat deck: a long slot let into her side
	var b: float = (shoulder() + 1.0) / L
	var hi := -0.34
	var lo := -1.6
	strake(k, rail, fixed(hi), WHITE)
	strake(k, fixed(hi), fixed(lo), WHITE, [-1])
	strake(k, fixed(hi), fixed(lo), WHITE, [1], 0.0, a)
	strake(k, fixed(hi), fixed(lo), WHITE, [1], b, 1.0)
	strake(k, fixed(lo), fixed(-2.72), WHITE)
	strake(k, fixed(-2.72), fixed(-2.86), paint[0])
	strake(k, fixed(-2.86), fixed(-3.75), NAVY)
	# the transom, rounded into the sides
	for seg in [[0.0, hi, WHITE], [hi, lo, WHITE], [lo, -2.72, WHITE], [-2.72, -2.86, paint[0]], [-2.86, -3.75, NAVY]]:
		var e: Vector2 = edge(0.0, seg[0])
		var f: Vector2 = edge(0.0, seg[1])
		loft(k, PackedVector3Array([Vector3(e.x, seg[0], 10 - e.y), Vector3(e.x, seg[0], 10 + e.y)]),
			PackedVector3Array([Vector3(f.x, seg[1], 10 - f.y), Vector3(f.x, seg[1], 10 + f.y)]), seg[2], Vector3.LEFT)
	# inside the slot: a back wall with doors and windows, a teak walkway, posts, and the boats on their davits
	var x0: float = a * L
	var x1: float = b * L
	var mid: float = (x0 + x1) * 0.5
	k.box(Vector3(mid, lo, B + 0.3 - LEDGE), Vector3(x1 - x0, hi - lo, 0.06), "b9c2c7", 0.0)
	k.box(Vector3(mid, lo - 0.06, B + 0.3 - LEDGE * 0.5), Vector3(x1 - x0, 0.08, LEDGE), TEAK, 0.0)
	k.box(Vector3(mid, hi - 0.02, B + 0.3 - LEDGE * 0.5), Vector3(x1 - x0, 0.06, LEDGE), CREASE, 0.0)
	k.tube(Vector3(x0, lo + 0.36, B + 0.24), Vector3(x1, lo + 0.36, B + 0.24), 0.022, WHITE)
	var bay: float = (x1 - x0) / roundf((x1 - x0) / 5.2)
	var n: int = roundi((x1 - x0) / bay)
	var hung: Array = []
	for i in boats:      # the ones she has, spread along her from where you are looking
		hung.append(clampi(int((i + 0.5) * n / boats), 0, n - 1))
	for i in n + 1:
		k.box(Vector3(x0 + i * bay, lo, B + 0.16), Vector3(0.22, hi - lo, 0.2), WHITE, 0.03)
		if i < n:
			var c: float = x0 + (i + 0.5) * bay
			for w in [-1.6, 0.0, 1.6]:
				k.box(Vector3(c + w, lo + 0.42, B + 0.34 - LEDGE), Vector3(0.95, 0.5, 0.05), GLASS, 0.02)
			davits(k, c, lo + 0.5, B + 0.42)      # every bay has them, waiting for the boats you buy
			if hung.has(i):
				lifeboat(k, c, lo + 0.5, B + 0.42)
	# two rows of portholes let into the plating
	for row in 2:
		var y: float = -2.02 - row * 0.42
		var x: float = 3.4
		while x < L * 0.86:
			if row == 0 or int(x / 1.05) % 4 != 0:
				var z: float = B * 0.5 + half_at(x, y)
				k.ball(Vector3(x, y, z - 0.03), Vector3(0.15, 0.15, 0.06), CREASE)
				k.ball(Vector3(x, y, z), Vector3(0.105, 0.105, 0.05), DARK)
			x += 1.05
	# the embarkation doors
	for x in [aft * 0.5, shoulder() - 6.0]:
		var z: float = B * 0.5 + half_at(x, -2.2)
		k.box(Vector3(x, -2.66, z - 0.02), Vector3(1.3, 0.86, 0.1), CREASE, 0.03)
		k.box(Vector3(x, -2.62, z + 0.02), Vector3(1.1, 0.76, 0.09), STEEL, 0.02)
	# windows across the stern, either side of the gangway
	for z in [2.9, 4.2, 5.5, 14.5, 15.8, 17.1]:
		k.box(Vector3(edge(0.0, -1.0).x - 0.02, -1.32, z), Vector3(0.14, 0.62, 0.98), CREASE, 0.05)
		k.box(Vector3(edge(0.0, -1.0).x - 0.05, -1.25, z), Vector3(0.14, 0.48, 0.82), GLASS, 0.03)


static func lifeboat(k: Kit, x: float, y: float, z: float) -> void:
	k.ball(Vector3(x, y, z), Vector3(1.55, 0.3, 0.42), "e0702f")
	k.ball(Vector3(x, y + 0.13, z), Vector3(1.48, 0.3, 0.38), "f3f0e8")
	k.box(Vector3(x, y + 0.24, z), Vector3(1.7, 0.2, 0.5), "f3f0e8", 0.08)
	for i in 5:
		k.box(Vector3(x - 0.64 + i * 0.32, y + 0.28, z + 0.24), Vector3(0.2, 0.09, 0.04), GLASS, 0.01)


static func davits(k: Kit, x: float, y: float, z: float) -> void:
	for s in [-1.0, 1.0]:
		k.tube(Vector3(x + s, y - 0.45, z - 0.55), Vector3(x + s, y + 0.62, z - 0.35), 0.06, STEEL)
		k.tube(Vector3(x + s, y + 0.62, z - 0.35), Vector3(x + s, y + 0.62, z), 0.05, STEEL)
		k.tube(Vector3(x + s, y + 0.62, z), Vector3(x + s, y + 0.3, z), 0.02, DARK)


# ---------------------------------------------------------------- the superstructure
static func plan(x0: float, x1: float, inset: float, round_by: float, y: float) -> PackedVector2Array:
	# Round one storey, in the order Kit.band wants: the middle of the front, down the far side, across the back, up the near side.
	var near: Array = []
	for i in 9:
		var a: float = PI / 2 * i / 8.0
		near.append([x1 - round_by + sin(a) * round_by, cos(a)])
	var side: Array = []
	for e in near:
		var w: float = minf(B * 0.5, half_at(minf(e[0], length() - 1.0), minf(y, 2.0)) - 0.3) - inset
		side.append(Vector2(e[0], w * sqrt(maxf(0.0, float(e[1])))))
	var steps := 10
	for i in range(1, steps + 1):
		var x: float = lerpf(x1 - round_by, x0, float(i) / steps)
		side.push_front(Vector2(x, minf(B * 0.5, half_at(x, minf(y, 2.0)) - 0.3) - inset))
	var p := PackedVector2Array()
	for i in range(side.size() - 1, -1, -1):
		p.append(Vector2(side[i].x, B * 0.5 - side[i].y))
	for i in side.size():
		p.append(Vector2(side[i].x, B * 0.5 + side[i].y))
	return p


static func house(k: Kit, aft: float, paint: Array) -> void:
	var L: float = length()
	var x0: float = aft + 0.75
	var x1: float = L * 0.86
	var floors := 6
	for i in floors:
		var y: float = i * STOREY
		var a: float = x0 + maxf(0.0, i - 2) * 1.8                       # stepping up from the stern
		var b: float = x1 - i * 1.7                                       # and back from the bow
		var inset: float = 0.0 if i < 5 else 1.4
		var r: float = 6.5
		var base: PackedVector2Array = plan(a, b, inset + (0.9 if i in [1, 2, 3, 4] else 0.12), r, y)
		var slab: PackedVector2Array = plan(a - 0.25, b + 0.35, inset, r, y)
		k.band(base, y + STOREY, y, "dfe3e2" if i in [1, 2, 3, 4] else WHITE)
		wall_across(k, base, y, WHITE)
		k.band(slab, y + STOREY + 0.05, y + STOREY - 0.13, WHITE)
		k.flat(slab, y + STOREY + 0.05, TEAK if i >= 2 else WHITE)
		across(k, slab, y + STOREY + 0.05, y + STOREY - 0.13, WHITE)
		stern_front(k, a, y, inset, i)
		if i in [1, 2, 3, 4]:
			balconies(k, a + 0.3, minf(b - r, shoulder()), y, inset)
			ribbon(k, base, y + 0.3, 0.85, minf(b - r, shoulder()) + 0.2)
		elif i == 0:
			var x: float = a + 1.0
			while x < shoulder() - 1.0:
				k.box(Vector3(x, y + 0.42, B - 0.2), Vector3(1.0, 0.74, 0.2), CREASE, 0.04)
				k.box(Vector3(x, y + 0.48, B - 0.16), Vector3(0.84, 0.6, 0.18), GLASS, 0.03)
				x += 1.45
			ribbon(k, base, y + 0.42, 0.66, shoulder() - 0.5)
		else:
			ribbon(k, base, y + 0.32, 0.8, a)
	bridge(k, x1 - 4 * 1.7 + 0.4, 4 * STOREY)
	var top: float = floors * STOREY + 0.05
	sun_deck(k, x0 + 5.4, x1 - 5 * 1.7, top, paint)


static func wall_across(k: Kit, p: PackedVector2Array, y: float, col: String) -> void:
	across(k, p, y + STOREY, y, col)


static func across(k: Kit, p: PackedVector2Array, hi: float, lo: float, col: String) -> void:
	# The after end of a storey: Kit.band runs along the points as given, and the two halves meet here with a flat wall.
	var m: int = int(p.size() / 2.0)
	loft(k, PackedVector3Array([Vector3(p[m - 1].x, hi, p[m - 1].y), Vector3(p[m].x, hi, p[m].y)]),
		PackedVector3Array([Vector3(p[m - 1].x, lo, p[m - 1].y), Vector3(p[m].x, lo, p[m].y)]), col, Vector3.LEFT)


static func stern_front(k: Kit, x: float, y: float, inset: float, i: int) -> void:
	# What you see from your own decks: her after end, all glass, with doors in the middle and a rail along the step.
	var z: float = 1.6 + inset
	while z < B - 1.4 - inset:
		if absf(z - 10.0) > 1.4 or i > 0:
			k.box(Vector3(x - 0.02, y + 0.34, z), Vector3(0.12, 0.86, 1.12), CREASE, 0.03)
			k.box(Vector3(x - 0.05, y + 0.4, z), Vector3(0.12, 0.74, 0.96), GLASS, 0.02)
		z += 1.4
	if i == 0:
		k.box(Vector3(x - 0.04, y, 10), Vector3(0.14, 1.2, 2.3), TEAK, 0.03)
		k.box(Vector3(x - 0.08, y, 10), Vector3(0.14, 1.08, 2.0), GLASS, 0.02)
	if i >= 2:
		rail(k, Vector3(x + 0.1 if i > 2 else x - 0.15, y + STOREY + 0.05, 0.4 + inset), Vector3(x + 0.1 if i > 2 else x - 0.15, y + STOREY + 0.05, B - 0.4 - inset))


static func balconies(k: Kit, a: float, b: float, y: float, inset: float) -> void:
	# A row of cabins down the near side, each with its own balcony let into the ship.
	var n: int = maxi(1, roundi((b - a) / 1.62))
	var w: float = (b - a) / n
	var back: float = B - 0.9 - inset
	for i in n + 1:
		k.box(Vector3(a + i * w, y, back + 0.4), Vector3(0.09, STOREY - 0.1, 0.86), WHITE, 0.0)
		if i < n:
			var c: float = a + (i + 0.5) * w
			k.box(Vector3(c, y + 0.06, back + 0.03), Vector3(w * 0.72, 1.08, 0.07), GLASS, 0.0)
			k.box(Vector3(c + w * 0.17, y + 0.06, back + 0.05), Vector3(w * 0.3, 1.04, 0.07), SKY if (i * 7 + int(y)) % 5 == 0 else "3b6a83", 0.0)
	k.box(Vector3((a + b) * 0.5, y + 0.04, B - 0.06 - inset), Vector3(b - a, 0.46, 0.035), "a9c6cc", 0.0)
	k.tube(Vector3(a, y + 0.54, B - 0.05 - inset), Vector3(b, y + 0.54, B - 0.05 - inset), 0.035, TEAK)


static func ribbon(k: Kit, p: PackedVector2Array, y: float, h: float, from: float) -> void:
	# A strip of glass round the near side of the front, a pane at a time.
	var m: int = int(p.size() / 2.0)
	for i in range(m, p.size() - 1):
		if p[i].x < from:
			continue
		var d: Vector2 = p[i + 1] - p[i]
		var n: int = maxi(1, roundi(d.length() / 1.3))
		for j in n:
			var c: Vector2 = p[i].lerp(p[i + 1], (j + 0.5) / n)
			k.box(Vector3(c.x, y, c.y), Vector3(d.length() / n * 0.86, h, 0.12), GLASS, 0.02, Vector3(0, -rad_to_deg(d.angle()), 0))


static func bridge(k: Kit, x: float, y: float) -> void:
	# The bridge, right across her and out over the side at both ends.
	k.box(Vector3(x - 1.3, y + 0.05, 10), Vector3(2.7, 1.35, B + 2.2), WHITE, 0.25)
	k.box(Vector3(x - 1.3, y + 0.55, 10), Vector3(2.82, 0.55, B + 2.32), DARK, 0.2)
	k.box(Vector3(x - 1.3, y + 1.36, 10), Vector3(3.1, 0.14, B + 2.6), WHITE, 0.05)
	for z in range(0, 12):
		k.box(Vector3(x - 1.3, y + 0.53, -0.6 + z * 1.93), Vector3(2.88, 0.6, 0.07), WHITE, 0.0)


# ---------------------------------------------------------------- on top
static func sun_deck(k: Kit, a: float, b: float, y: float, paint: Array) -> void:
	var L: float = length()
	var near: float = B - 1.6
	rail(k, Vector3(a, y, near), Vector3(minf(b - 7.0, shoulder()), y, near))
	rail(k, Vector3(a, y, 1.6), Vector3(minf(b - 7.0, shoulder()), y, 1.6))
	var f: float = lerpf(a, b, 0.3)      # the funnel, raked, with the line's stripes on it
	k.box(Vector3(f, y, 10), Vector3(9.0, 1.1, 8.0), WHITE, 0.3)
	for i in 4:
		k.box(Vector3(f - 3.0 + i * 2.0, y + 0.25, 14.02), Vector3(1.4, 0.55, 0.08), STEEL, 0.02)
	funnel(k, Vector3(f, y + 1.05, 10), paint)
	var p: float = lerpf(a, b, 0.62)      # a pool, with people's towels round it
	k.box(Vector3(p, y, 10), Vector3(8.4, 0.16, 6.4), WHITE, 0.06)
	k.box(Vector3(p, y + 0.1, 10), Vector3(7.6, 0.09, 5.6), "3fa9c4", 0.02)
	for i in 6:
		for z in [4.6, 15.6]:
			k.box(Vector3(p - 5.0 + i * 2.0, y + 0.08, z), Vector3(0.6, 0.14, 1.6), "f3f0e8" if i % 2 else ACCENT, 0.05)
	var m: float = lerpf(a, b, 0.9)      # the mast and its domes
	k.box(Vector3(m, y, 10), Vector3(4.0, 1.0, 6.0), WHITE, 0.25)
	k.tube(Vector3(m, y + 1.0, 10), Vector3(m - 1.0, y + 5.2, 10), 0.2, WHITE)
	k.tube(Vector3(m - 0.6, y + 3.4, 8.2), Vector3(m - 0.6, y + 3.4, 11.8), 0.09, WHITE)
	k.box(Vector3(m - 0.3, y + 2.4, 10), Vector3(0.25, 0.2, 2.6), STEEL, 0.03)
	for z in [7.8, 12.2]:
		k.post(Vector3(m + 0.4, y + 1.0, z), 0.3, 0.4, 0.5, WHITE)
		k.ball(Vector3(m + 0.4, y + 1.95, z), Vector3.ONE * 0.72, "ffffff")
	for x in [f + 6.6, p - 7.0]:      # cowls and vents
		for z in [6.0, 14.0]:
			k.box(Vector3(x, y, z), Vector3(1.1, 0.7, 1.1), STEEL, 0.08)
			k.post(Vector3(x, y + 0.7, z), 0.32, 0.26, 0.4, WHITE)


static func funnel(k: Kit, at: Vector3, paint: Array) -> void:
	# Four rings, each a little further aft than the one below: `paint` is the ship's own colour.
	var rows := [[0.0, 1.7, NAVY], [1.7, 0.5, ACCENT], [2.2, 1.5, paint[0]], [3.7, 0.7, DARK]]
	for e in rows:
		var ring_a := PackedVector3Array()
		var ring_b := PackedVector3Array()
		var y0: float = e[0]
		var y1: float = e[0] + e[1]
		var pts := 28
		var p := PackedVector3Array()
		var q := PackedVector3Array()
		var t := PackedInt32Array()
		for i in pts + 1:
			var a: float = TAU * i / pts
			for y in [y1, y0]:
				var g: float = 1.0 - y * 0.06
				p.append(at + Vector3(cos(a) * 3.0 * g - y * 0.5, y, sin(a) * 1.9 * g))
				q.append(Vector3(cos(a) / 3.0, 0.12, sin(a) / 1.9).normalized())
			if i > 0:
				var c: int = i * 2
				t.append_array([c - 2, c - 1, c, c, c - 1, c + 1])
		k.put([p, q, Kit.facing(p, q, t)], Transform3D.IDENTITY, e[2])
	var lid := PackedVector2Array()
	for i in 28:
		var a: float = TAU * i / 28
		lid.append(Vector2(at.x + cos(a) * 3.0 * 0.736 - 2.2, at.z + sin(a) * 1.9 * 0.736))
	k.flat(lid, at.y + 4.38, "14202c")
	for x in [-1.1, 0.0, 1.1]:
		k.post(at + Vector3(x - 2.2, 4.3, 0), 0.3, 0.3, 0.6, STEEL)


static func rail(k: Kit, a: Vector3, b: Vector3) -> void:
	var up := Vector3.UP
	k.tube(a + up * 0.5, b + up * 0.5, 0.032, TEAK)
	k.tube(a + up * 0.27, b + up * 0.27, 0.014, WHITE)
	var n: int = maxi(1, int(a.distance_to(b) / 1.3))
	for i in n + 1:
		var c: Vector3 = a.lerp(b, float(i) / n)
		k.tube(c, c + up * 0.48, 0.02, WHITE)


# ---------------------------------------------------------------- the bow
static func foredeck(k: Kit, paint: Array) -> void:
	var L: float = length()
	var from: float = shoulder() - 1.0
	var near := PackedVector3Array()
	var far := PackedVector3Array()
	var inn := PackedVector3Array()
	var low := PackedVector3Array()
	for i in 31:
		var x: float = lerpf(from, L - 0.3, i / 30.0)
		var y: float = sheer(x)
		var w: float = half_at(x, y)
		near.append(Vector3(x, y - 0.5, 10 + w))
		far.append(Vector3(x, y - 0.5, 10 - w))
		inn.append(Vector3(x, y, 10 - maxf(0.0, w - 0.16)))
		low.append(Vector3(x, y - 0.5, 10 - maxf(0.0, w - 0.16)))
		if i > 0:
			for side in [-1.0, 1.0]:
				var px: float = lerpf(from, L - 0.3, (i - 1) / 30.0)
				k.tube(Vector3(px, sheer(px), 10 + side * half_at(px, sheer(px))), Vector3(x, y, 10 + side * w), 0.075, WHITE)
	loft(k, near, far, TEAK, Vector3.UP)
	loft(k, inn, low, CREASE, Vector3(0, 0, 1))      # the inside of the far bulwark
	var y: float = sheer(L * 0.9) - 0.5
	k.post(Vector3(L * 0.905, y - 0.2, 10), 1.9, 1.9, 0.5, STEEL)      # somewhere for a helicopter
	k.ring(Vector3(L * 0.905, y + 0.31, 10), 1.5, 0.05, "f3f0e8")
	var f: float = L * 0.955
	var fy: float = sheer(f) - 0.5
	for z in [9.0, 11.0]:
		k.post(Vector3(f, fy, z), 0.36, 0.42, 0.5, STEEL)
		k.tube(Vector3(f + 0.3, fy + 0.2, z), Vector3(f + 1.9, fy + 0.25, 10 + (z - 10) * 0.6), 0.06, DARK)
	k.tube(Vector3(L - 0.8, sheer(L) - 0.4, 10), Vector3(L - 0.6, sheer(L) + 1.9, 10), 0.05, WHITE)
	k.box(Vector3(L - 1.25, sheer(L) + 1.35, 10), Vector3(1.1, 0.55, 0.03), paint[0], 0.0)
	var ax: float = L * 0.925      # the anchor in its pocket
	var az: float = 10 + half_at(ax, -0.9)
	k.ball(Vector3(ax, -0.9, az), Vector3(0.5, 0.5, 0.14), DARK)
	k.tube(Vector3(ax, -0.6, az + 0.12), Vector3(ax, -1.25, az + 0.02), 0.07, STEEL)
	k.tube(Vector3(ax - 0.35, -1.1, az + 0.05), Vector3(ax + 0.35, -1.1, az + 0.05), 0.07, STEEL)
