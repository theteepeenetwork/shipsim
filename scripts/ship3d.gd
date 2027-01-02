extends Node3D
# The ship in three dimensions: sea, quay, hull, decks, walls, furniture and everybody aboard, seen by one fixed camera.
# It only looks at the game's state. scripts/ship_view.gd says what to show and draws the flat things on top.
#
# Everything is drawn in batches: one for each piece of furniture, each shape of room, each kind of person. What stands
# still goes into `still` and is laid out again only when the layout changes; what moves goes into `live` every frame.

const Iso = preload("res://scripts/iso.gd")
const Cabins = preload("res://scripts/cabins.gd")
const Kit = preload("res://scripts/kit3d.gd")
const Folk = preload("res://scripts/people3d.gd")
const Pieces = preload("res://scripts/pieces3d.gd")
const Furniture = preload("res://scripts/furniture.gd")
const Roster = preload("res://scripts/roster.gd")
const Ships = preload("res://scripts/ships.gd")
const Liner = preload("res://scripts/liner3d.gd")
const Harbour = preload("res://scripts/harbour.gd")

const FULL := 1.34          # a far wall. Whoever is in the passage behind it shows over the top from the chest up
const CUT := 0.44           # one with another room behind it, or any while something is being built: cut down to see over
const LOW := 0.2            # the near walls, cut down to see in
const THICK := 0.12
const PANEL := "efe6d4"      # the passage side of every wall, and the skirting along it
const SKIRT := "b58a5c"
const CAP := "fbf9f6"
const LILAC := "a893c4"
const GOLD := "e0a64e"
const DUST := "b9b8b2"       # a closed deck, and the covers on it
const TEAK := "ecc592"
const HALL := "dccdb4"      # the carpet indoors
const RUNNER := "bfae95"    # and along the passages
const L_NAME := 0.7257        # how far along her side her name is
static var BEAM: float:
	get: return Ships.BEAM
const KEEL := -3.3          # the water, below the lowest deck
const KINDS := ["regular", "pensioner", "family", "party", "roller", "culture", "pincher", "steward", "cleaner", "engineer", "officer", "swell"]


class Batch:
	# Many of one thing, drawn at one go.
	var mm := MultiMesh.new()
	var node := MultiMeshInstance3D.new()
	var n := 0

	func _init(mesh: Mesh, paint: Material, shadow: bool) -> void:
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.use_custom_data = true
		mm.mesh = mesh
		mm.custom_aabb = AABB(Vector3(-30, -8, -30), Vector3(110, 30, 90))
		node.multimesh = mm
		node.material_override = paint
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	func add(xf: Transform3D, col: Color, how: Color) -> void:
		if n >= mm.instance_count:      # room for more: growing one forgets what was in it, so put it back
			var keep: Array = []
			for i in n:
				keep.append([mm.get_instance_transform(i), mm.get_instance_color(i), mm.get_instance_custom_data(i)])
			mm.instance_count = maxi(8, n * 2)
			for i in n:
				mm.set_instance_transform(i, keep[i][0])
				mm.set_instance_color(i, keep[i][1])
				mm.set_instance_custom_data(i, keep[i][2])
		mm.set_instance_transform(n, xf)
		mm.set_instance_color(n, col)
		mm.set_instance_custom_data(n, how)
		n += 1

	func done() -> void:
		mm.visible_instance_count = n
		node.visible = n > 0


var g
var iso := Iso.new()
var toy := ShaderMaterial.new()
var ink := ShaderMaterial.new()
var ghost_paint := ShaderMaterial.new()
var ground := ShaderMaterial.new()
var film := ShaderMaterial.new()
var water := ShaderMaterial.new()
var shade := ShaderMaterial.new()      # people behind a full wall
var sun := DirectionalLight3D.new()
var cam := Camera3D.new()
var stage: Node = self       # where the batches go: the ship, or the studio a room is photographed in
var still := {}
var live := {}
var plan := {}              # the room being designed
var soft := {}              # the sun loungers: laid out again when somebody has to walk through one
var trod := {}              # the ones being walked through
var meshes := {}
var hull_node := MeshInstance3D.new()
var hull_key := ""
var quay := MeshInstance3D.new()      # the harbour: scripts/harbour.gd
var welcome := Label3D.new()           # the port's name, over its terminal
var berth := "?"                       # which port is on show, and which of the towns
var ashore := ""
var shown := ""
var alongside := false
var settle := 0.0                      # 1 to 0 while she comes in with no day at sea before it
var sailed := 0.0                      # how far, for the water going by
var was_off := 0.0
var was_at := 0.0
var ghost := Node3D.new()
var ghost_key := ""
var gait := {}              # who -> [where they were, which way they face, how far through a step, how hard they are walking]
var marks: Array = []       # for the flat layer: [where in the world, what, whose number]
var low := false
var building := false         # something is in the hand: the walls come down and the squares show
var lit := -1
var tile := PlaneMesh.new()
var plate := Label3D.new()  # her name, on the stern
var side := Label3D.new()   # and down her side, towards the bow


func setup(game) -> void:
	g = game
	toy.shader = load("res://scripts/toy.gdshader")
	ink.shader = load("res://scripts/ink.gdshader")
	ghost_paint.shader = load("res://scripts/ghost.gdshader")
	ground.shader = load("res://scripts/deck.gdshader")
	film.shader = load("res://scripts/spot.gdshader")
	film.render_priority = 1
	shade.shader = load("res://scripts/behind.gdshader")
	water.shader = load("res://scripts/sea.gdshader")
	tile.size = Vector2.ONE
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("1668a8")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("d3d3f0")
	e.ambient_light_energy = 0.36
	e.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	var w := WorldEnvironment.new()
	w.environment = e
	add_child(w)
	sun.rotation_degrees = Vector3(-52, -72, 0)
	sun.light_color = Color("fff1d6")
	sun.light_energy = 0.33
	sun.shadow_opacity = 0.8
	sun.shadow_blur = 1.4
	sun.shadow_bias = 0.05
	sun.shadow_normal_bias = 1.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 220.0
	add_child(sun)
	var sea := MeshInstance3D.new()
	var p := PlaneMesh.new()
	p.size = Vector2(900, 900)
	sea.mesh = p
	sea.material_override = water
	sea.position.y = KEEL
	sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sea)
	hull_node.material_override = toy
	add_child(hull_node)
	for sign in [plate, side]:
		sign.font = Roster.typewriter()
		sign.font_size = 64
		sign.outline_size = 0
		sign.shaded = false
		add_child(sign)
	plate.modulate = Color("fbf6e6")
	plate.position = Vector3(-0.44, -1.32, BEAM * 0.5)
	plate.rotation_degrees.y = -90
	side.pixel_size = 0.0096
	side.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	quay.visible = false
	quay.material_override = toy
	welcome.font = Roster.typewriter()
	welcome.font_size = 64
	welcome.outline_size = 14
	welcome.outline_modulate = Color("243e55")
	welcome.shaded = false
	welcome.modulate = Color("fbf6e6")
	quay.add_child(welcome)
	add_child(quay)
	add_child(ghost)
	add_child(cam)
	cam.current = true
	simple(false)


func simple(on: bool) -> void:
	# Simple detail (scripts/detail.gd): no outlines, shadows or smoothing.
	if int(on) == lit:
		return
	lit = int(on)
	low = on
	toy.next_pass = null if on else ink
	sun.shadow_enabled = not on
	sun.light_energy = 1.15 if on else 0.33      # a light with shadows is added on in a pass of its own, and comes out brighter
	get_viewport().msaa_3d = Viewport.MSAA_DISABLED if on else Viewport.MSAA_4X


func aim(window: Vector2) -> void:
	iso.aim(cam, window)
	ink.set_shader_parameter("wide", clampf(iso.zoom / 30.0, 0.7, 1.25) / iso.zoom)


# ---------------------------------------------------------------- batches
func batch(pile: Dictionary, key: String) -> Batch:
	if not pile.has(key):
		var b: Batch
		if key == "floor":
			b = Batch.new(tile, ground, false)
			b.node.sorting_offset = -1.0
		elif key == "film":
			b = Batch.new(tile, film, false)
		elif key.begins_with("behind:"):
			b = Batch.new(mesh_for(key.replace("behind:", "who:")), shade, false)
		else:
			b = Batch.new(mesh_for(key), toy, true)
		stage.add_child(b.node)
		pile[key] = b
	return pile[key]


func mesh_for(key: String) -> Mesh:
	if key.begins_with("who:"):
		var who: PackedStringArray = key.split(":")
		return Folk.make(who[1], who[2]).mesh()
	if key.begins_with("shell:") or key.begins_with("prop:"):
		if not meshes.has(key):
			meshes[key] = shell(key) if key.begins_with("shell:") else prop(key.trim_prefix("prop:"))
		return meshes[key]
	return Pieces.mesh(key)


func lay(pile: Dictionary, key: String, at: Vector3, turned: float = 0.0, col: Color = Color.WHITE, how: Color = Color(0, 0, 0, 0), size: Vector3 = Vector3.ONE) -> void:
	batch(pile, key).add(Transform3D(Basis(Vector3.UP, deg_to_rad(turned)) * Basis.from_scale(size), at), col, how)


func ground_at(r: Rect2, y: float, kind: int, col: Color, pile: Dictionary = still) -> void:
	# A stretch of floor in squares, on whatever deck y is on.
	var c: Vector2 = r.get_center()
	lay(pile, "floor", Vector3(c.x, y, c.y), 0.0, col, Color(kind, 0, 0, 0), Vector3(r.size.x, 1, r.size.y))


func film_at(pile: Dictionary, at: Vector3, size: Vector2, kind: int, col: Color) -> void:
	lay(pile, "film", at, 0.0, col.srgb_to_linear(), Color(kind, 0, 0, 0), Vector3(size.x, 1, size.y))


static func clear(pile: Dictionary) -> void:
	for k in pile:
		pile[k].n = 0


static func finish(pile: Dictionary) -> void:
	for k in pile:
		pile[k].done()


# ---------------------------------------------------------------- the layout: only when it changes
func rebuild() -> void:
	building = g.tool != "" or g.draft.on()
	ground.set_shader_parameter("grid", 1.0 if building else 0.0)
	clear(still)
	var d: int = g.top_in_view()
	hull(d)
	for e in d + 1:      # the planks you can build on, out as far as the wall and, on this deck, the floor beyond it
		var y: float = e * Iso.STOREY
		var w: int = Ships.wall_at(e)
		for row in g.GH:
			var a := -1
			var b := -1
			for x in range(Ships.starts(e), g.hull_w):
				if g.on_ship(Vector2i(x, row + e * g.DECK_OFF)):
					a = x if a < 0 else a
					b = x + 1
			if a >= 0:
				ground_at(Rect2(a, row, mini(b, w) - a, 1), y + 0.006, 0, Color(TEAK) if e < g.decks else Color(TEAK).lerp(Color(DUST), 0.45))
				if e == d and b > w and not g.outside:
					ground_at(Rect2(w, row, b - w, 1), y + 0.006, 5, hall(e, HALL))
	if not g.outside:
		for lane in [[Ships.RAILS[0], 1], [Ships.SPINE[0], Ships.SPINE.size()], [Ships.RAILS[1], 1]]:      # the passages: along both sides and up the middle
			var x: float = Ships.wall_at(d) + 0.5
			var end: float = x
			while g.on_ship(Vector2i(int(end + 0.5), lane[0] + d * g.DECK_OFF)) and end < g.hull_w - 0.5:
				end += 1.0
			var y: float = d * Iso.STOREY
			ground_at(Rect2(x, lane[0] + 0.1, end - x, lane[1] - 0.2), y + 0.009, 3, hall(d, "8c9ea8"))
			ground_at(Rect2(x, lane[0] + 0.16, end - x, lane[1] - 0.32), y + 0.012, 5, hall(d, RUNNER))
		partition(d)
	for c in g.carpets:
		if g.seen(c):
			carpet(c)
	for c in g.walls:
		if g.seen(c):
			var mask := 0
			for i in 4:
				if g.walls.has(c + [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT][i]):
					mask |= 1 << i
			lay(still, "prop:hedge%d" % mask, middle(c))
	for c in g.stairs:
		if g.seen(c) and not g.is_lift(c):
			lay(still, "prop:%s" % ("steps" if g.levels.linked(c, c + Vector2i(0, g.DECK_OFF)) else "hatch"), middle(c))
	for e in g.most_decks():      # stairwells with nothing in them yet
		for x in Ships.WELLS:
			for row in Ships.WELL_ROWS:
				var w := Vector2i(x, row + e * g.DECK_OFF)
				if g.levels.is_well(w) and g.seen(w) and not g.stairs.has(w) and not g.grid_room.has(w):
					lay(still, "prop:well", middle(w))
	for r in g.rooms:
		if g.seen(r.rect.position) and r != g.draft.room:      # the one being rearranged is drawn as it will be
			room(r)
	finish(still)
	loungers()


func hall(d: int, col: String) -> Color:
	# A colour of the floor indoors, with the dust of a closed deck on it.
	return Color(col) if d < g.decks else Color(col).lerp(Color(DUST), 0.7)


func partition(d: int) -> void:
	# The wall between the open air and indoors on the deck being worked on, cut low, with a gold arch at every doorway.
	var w: int = Ships.wall_at(d)
	for row in g.GH:
		var c := Vector2i(w, row + d * g.DECK_OFF)
		if not g.on_ship(c) or g.grid_room.has(c):
			continue
		if g.levels.is_wall(c):
			lay(still, "prop:divide", middle(c))
		else:
			for side in [-1, 1]:
				var next: Vector2i = c + Vector2i(0, side)
				if g.levels.is_wall(next) or not g.on_ship(next) or g.grid_room.has(next):
					lay(still, "prop:jamb", middle(c) + Vector3(0, 0, side * 0.47))


func loungers() -> void:
	clear(soft)
	for c in g.levels.scenery:
		if g.seen(c) and not trod.has(c):
			var what: String = g.levels.scenery[c]
			lay(soft, what, middle(c), {"lounger": 90.0}.get(what, 0.0))
	finish(soft)


func make_way() -> void:
	# Nobody is ever drawn wading through a sun lounger: it is folded up until they have gone by.
	var now := {}
	for lot in [g.pax, g.crew]:
		for p in lot:
			if p.state != g.ST_GONE and p.state != g.ST_ASHORE and p.state != g.ST_INSIDE:
				var c: Vector2i = g.tile_of(p.pos)
				if g.levels.scenery.has(c):
					now[c] = true
	if now.size() != trod.size() or not now.has_all(trod.keys()):
		trod = now
		loungers()


static func middle(c: Vector2i) -> Vector3:
	return Iso.place(Iso.ORIGIN + (Vector2(c) + Vector2(0.5, 0.5)) * Iso.TILE)


static func corner(c: Vector2i) -> Vector3:
	return Iso.place(Iso.ORIGIN + (Vector2(c) + Vector2(0.001, 0.001)) * Iso.TILE)


func carpet(c: Vector2i) -> void:
	var o: Vector3 = corner(c)
	ground_at(Rect2(o.x, o.z, 1, 1), o.y + 0.014, 2, Color("b8323f"))
	for d in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
		if not g.carpets.has(c + d):
			var m := Vector2(o.x + 0.5, o.z + 0.5) + Vector2(d) * 0.45
			var s := Vector2(0.07 if d.x != 0 else 1.0, 0.07 if d.y != 0 else 1.0)
			ground_at(Rect2(m - s * 0.5, s), o.y + 0.018, 3, Color(GOLD))


func shell_key(type: String, rect: Rect2i, door: int, gap: int = -1, kit: Array = [], cut_down: bool = false, alone: bool = false) -> String:
	# A letter for each square of each side, saying what stands there. Far sides: w the ship's own side, with windows in it,
	# f a full wall, s the partition shared with the room behind it, c a wall cut down. Near sides: l a low one, n nothing,
	# because the room next door's partition is there already. b and r are the open side of a balcony, far and near.
	var sides: Array = ["", "", "", ""]
	for side in 4:
		var out: Vector2i = [Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP, Vector2i.RIGHT][side]
		for i in (rect.size.x if side % 2 == 0 else rect.size.y):
			var c: Vector2i = rect.position + [Vector2i(i, rect.size.y - 1), Vector2i(0, i), Vector2i(i, 0), Vector2i(rect.size.x - 1, i)][side] + out
			var next: bool = not alone and walled(c) and type != "pool"
			if side < 2:
				sides[side] += "n" if next else "l"
			elif not alone and not g.is_deck(c):
				sides[side] += "w" if side == 2 else "f"
			else:
				sides[side] += "s" if next else ("c" if cut_down else "f")
	if gap < 0:
		gap = int((rect.size.x if door % 2 == 0 else rect.size.y) / 2.0)
	if Cabins.TERRACE.has(type) and door % 2 == 0:
		sides[2 - door] = ("b" if door == 0 else "r").repeat(rect.size.x)
	var sign := -9.0
	for it in kit:
		if it[0].begins_with("sign_"):
			sign = it[1]
	return "shell:%s:%d:%d:%d:%d:%s:%s:%s:%s:%.2f" % [type, rect.size.x, rect.size.y, door, gap, sides[0], sides[1], sides[2], sides[3], sign if sides[2].contains("w") else -9.0]


func walled(c: Vector2i) -> bool:
	# Whether a room with walls is drawn there. A pool has none, and the one being rearranged is drawn on its own.
	var r = g.grid_room.get(c)
	return r != null and r.type != "pool" and r != g.draft.room


static func standard(type: String, size: Vector2i, door: int) -> Array:
	# A room bought off the shelf. Cabins are turned about to suit their door.
	if not Cabins.SLEEPS.has(type):
		return Pieces.ROOMS[type]
	return Pieces.with_sign(type, Furniture.standard(type, size, door), size, door, int((size.x if door % 2 == 0 else size.y) / 2.0))


static func furniture(r) -> Array:
	return standard(r.type, r.rect.size, r.door) if r.kit.is_empty() else Pieces.with_sign(r.type, r.kit, r.rect.size, r.door, r.gap)


func inside(pile: Dictionary, type: String, rect: Rect2i, door: int, kit: Array) -> void:
	# A room's floor and everything standing on it.
	var o: Vector3 = corner(rect.position)
	var look: Array = Pieces.LOOK[type]
	ground_at(Rect2(o.x, o.z, rect.size.x, rect.size.y), o.y + 0.022, look[2], Color(look[3]), pile)
	var out: Rect2 = Furniture.terrace(type, rect.size, door)
	if out.has_area():
		ground_at(Rect2(o.x + out.position.x, o.z + out.position.y, out.size.x, out.size.y), o.y + 0.026, 0, Color(TEAK), pile)
	for it in kit:
		if it[0] == "pool" or it[0] == "plunge":
			var wet: Vector2 = Vector2(3.16, 2.44) if it[0] == "pool" else Vector2(1.36, 1.36)
			wet = wet if posmod(roundi(it[3]), 180) == 0 else Vector2(wet.y, wet.x)
			ground_at(Rect2(Vector2(o.x + it[1], o.z + it[2]) - wet * 0.5, wet), o.y + 0.09, 4, Color("35b6ec"), pile)
		lay(pile, it[0], o + Vector3(it[1], 0.022, it[2]), it[3])


func pose(studio: Node, r) -> void:
	# One room and nothing else, for its photograph (scripts/room_photo.gd).
	var pile := {}
	stage = studio
	inside(pile, r.type, r.rect, r.door, furniture(r))
	lay(pile, shell_key(r.type, r.rect, r.door, r.gap, [], false, true), corner(r.rect.position))
	finish(pile)
	stage = self


func room(r) -> void:
	var o: Vector3 = corner(r.rect.position)
	var s := Vector2(r.rect.size)
	inside(still, r.type, r.rect, r.door, furniture(r))
	lay(still, shell_key(r.type, r.rect, r.door, r.gap, furniture(r), building), o)
	if r.type in ["inside", "cabins", "balcony", "bar", "buffet", "suite", "spa", "table", "casino", "theatre"] and not low:      # lamplight
		film_at(still, o + Vector3(s.x * 0.5, 0.05, s.y * 0.45), s * 1.05, 2, Color(1.0, 0.75, 0.35, 0.34))
	# the mat outside the door: queues grow away from it
	var e: Array = g.entry_for(r.rect, r.door, r.gap)
	var m: Vector3 = middle(e[0]) - Vector3(e[1].x, 0, e[1].y) * 0.26
	lay(still, "prop:mat", m + Vector3(0, 0.024, 0), rad_to_deg(atan2(float(e[1].x), float(e[1].y))))


# ---------------------------------------------------------------- walls
static func wall(k: Kit, a: Vector2, b: Vector2, h: float, inner: String, trim: String = "", thick: float = THICK) -> void:
	# `inner` is all you see of a far wall, and `trim` the panelling along the bottom of it. No lip along the top: a wall
	# is part of the ship, not the edge of a tray.
	var mid := Vector3((a.x + b.x) * 0.5, 0, (a.y + b.y) * 0.5)
	var size := Vector3(absf(b.x - a.x) + thick, h, absf(b.y - a.y) + thick)
	k.box(mid, size, inner, 0.0)
	k.box(mid + Vector3(0, h - 0.01, 0), Vector3(size.x + 0.012, 0.035, size.z + 0.012), CAP, 0.0)
	if trim != "":
		var up: float = 0.36 if h > 1.0 else (0.2 if h > 0.3 else 0.06)
		k.box(mid, Vector3(size.x + 0.02, up, size.z + 0.02), trim, 0.0)
		if h > 1.0:
			k.box(mid + Vector3(0, up, 0), Vector3(size.x + 0.05, 0.035, size.z + 0.05), CAP, 0.01)


func shell(key: String) -> Mesh:
	var p: PackedStringArray = key.split(":")
	var k := Kit.new()
	var type: String = p[1]
	var w := int(p[2])
	var h := int(p[3])
	var door := int(p[4])
	var gap := int(p[5])
	var look: Array = Pieces.LOOK[type]
	for side in 4:      # 0 bottom, 1 left, 2 top, 3 right, as the doors are numbered
		var what: String = p[6 + side]
		var i := 0
		while i < what.length():
			var kind: String = what[i]
			if side == door and i == gap:
				if type != "pool":
					doorway(k, side, i, w, h, FULL if kind == "f" or kind == "w" else (CUT if side >= 2 else LOW), look)
				i += 1
				continue
			var j: int = i + 1
			while j < what.length() and what[j] == kind and not (side == door and j == gap):
				j += 1
			var a: Vector2 = [Vector2(i, h), Vector2(0, i), Vector2(i, 0), Vector2(w, i)][side]
			var b: Vector2 = [Vector2(j, h), Vector2(0, j), Vector2(j, 0), Vector2(w, j)][side]
			if type == "pool":      # a kerb, not walls
				wall(k, inset(a, w, h), inset(b, w, h), 0.09, "ffffff")
			else:
				match kind:
					"l":
						wall(k, inset(a, w, h), inset(b, w, h), LOW, PANEL, SKIRT)
					"s":      # on the line between the two rooms, half in each
						wall(k, a, b, CUT, look[0], look[1])
					"c":
						wall(k, inset(a, w, h), inset(b, w, h), CUT, look[0], look[1])
					"f":
						wall(k, inset(a, w, h), inset(b, w, h), FULL, look[0], look[1])
					"b":
						terrace(k, a.x, b.x, 0.05, Pieces.TERRACE, true)
					"r":
						terrace(k, a.x, b.x, h - 0.05, h - Pieces.TERRACE, false)
					"w":      # against the ship's side, and as thick as it
						wall(k, Vector2(a.x + 0.13, 0), Vector2(b.x - 0.13, 0), FULL, look[0], look[1], 0.26)
						if not type in ["theatre", "casino", "toilet"]:
							for x in range(i, j):
								if absf(x + 0.5 - float(p[10])) > 0.65:
									pane(k, Vector3(x + 0.5, 0.62, 0.13))
			i = j
	return k.mesh()


static func terrace(k: Kit, a: float, b: float, edge: float, glass: float, far: bool) -> void:
	# A balcony: a glass rail along the edge, and the sliding doors on to it. They are frames with nothing in them on the far
	# side, so as to see the chairs, and cut down to a sill on the near one, so as to see the cabin.
	var mid: float = (a + b) * 0.5
	var ln: float = b - a - 0.14
	k.box(Vector3(mid, 0, edge), Vector3(ln, 0.34, 0.03), "a9dbe6", 0.0)
	k.box(Vector3(mid, 0.36, edge), Vector3(ln + 0.1, 0.05, 0.07), GOLD, 0.01)
	var high: float = 1.12 if far else 0.12
	k.box(Vector3(mid, 0, glass), Vector3(ln, 0.05, 0.08), CAP, 0.0)
	if far:
		k.box(Vector3(mid, high, glass), Vector3(ln, 0.09, 0.09), CAP, 0.0)
		k.box(Vector3(mid, high + 0.08, glass), Vector3(ln + 0.02, 0.03, 0.11), SKIRT, 0.0)
	for i in int(b - a) + 1:
		k.box(Vector3(clampf(a + i, a + 0.1, b - 0.1), 0, edge), Vector3(0.05, 0.38, 0.05), CAP, 0.0)
		k.box(Vector3(clampf(a + i, a + 0.1, b - 0.1), 0, glass), Vector3(0.06, high, 0.07), CAP, 0.0)


static func inset(p: Vector2, w: int, h: int) -> Vector2:
	# A wall with a passage outside it stands just inside the room's own squares.
	return Vector2(clampf(p.x, 0.07, w - 0.07), clampf(p.y, 0.07, h - 0.07))


static func doorway(k: Kit, side: int, i: int, w: int, h: int, high: float, look: Array) -> void:
	# A gap in the wall with a wooden frame let into it, and a brass strip across the floor. A full wall carries on over the top.
	var a: Vector2 = inset([Vector2(i, h), Vector2(0, i), Vector2(i, 0), Vector2(w, i)][side], w, h)
	var b: Vector2 = inset([Vector2(i + 1, h), Vector2(0, i + 1), Vector2(i + 1, 0), Vector2(w, i + 1)][side], w, h)
	var along: Vector2 = (b - a).normalized()
	var deep := Vector3(0.17, 0, 0.17)
	for p in [a + along * 0.05, b - along * 0.05]:
		k.box(Vector3(p.x, 0, p.y), Vector3(lerpf(deep.x, 0.1, absf(along.x)), high + 0.05 if high < FULL else 1.12, lerpf(deep.z, 0.1, absf(along.y))), GOLD, 0.01)
	var mid := Vector3((a.x + b.x) * 0.5, 0, (a.y + b.y) * 0.5)
	var ln: float = a.distance_to(b)
	k.box(mid + Vector3(0, 0.005, 0), Vector3(lerpf(0.14, ln - 0.1, absf(along.x)), 0.03, lerpf(0.14, ln - 0.1, absf(along.y))), GOLD, 0.0)
	if high >= FULL:
		k.box(mid + Vector3(0, 1.12, 0), Vector3(lerpf(0.17, ln + 0.1, absf(along.x)), 0.08, lerpf(0.17, ln + 0.1, absf(along.y))), GOLD, 0.01)
		k.base = Transform3D(Basis.IDENTITY, Vector3(0, 1.2, 0))
		wall(k, a, b, FULL - 1.2, look[0])
		k.base = Transform3D.IDENTITY


static func pane(k: Kit, at: Vector3) -> void:
	# A window on the sea, in the far side of the ship.
	k.box(at, Vector3(0.62, 0.5, 0.04), CAP, 0.015)
	k.box(at + Vector3(0, 0.05, 0.015), Vector3(0.52, 0.4, 0.03), "3f86ad", 0.0)
	k.box(at + Vector3(0, 0.27, 0.02), Vector3(0.52, 0.18, 0.03), "9fd3e6", 0.0)


func prop(what: String) -> Mesh:
	var k := Kit.new()
	if Harbour.prop(k, what):
		return k.mesh()
	if what.begins_with("hedge"):      # the player's own walls: white planters, joined to their neighbours
		var mask := int(what.trim_prefix("hedge"))
		var parts: Array = [[Vector3.ZERO, Vector3(0.52, 0.36, 0.52)]]
		for i in 4:
			if mask & (1 << i):
				var d: Vector3 = [Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(-1, 0, 0)][i]
				parts.append([d * 0.38, Vector3(0.24 if d.x != 0.0 else 0.52, 0.36, 0.24 if d.z != 0.0 else 0.52)])
		for q in parts:
			k.box(q[0], q[1], CAP, 0.02)
			k.box(q[0] + Vector3(0, 0.33, 0), q[1] * Vector3(1, 0, 1) + Vector3(0.05, 0.06, 0.05), GOLD, 0.02)
			for i in 5:
				var o := Vector3(((i * 7) % 5 - 2) * 0.2 * q[1].x, 0.5 + (i % 2) * 0.05, ((i * 3) % 5 - 2) * 0.2 * q[1].z)
				k.ball(q[0] + o, Vector3(0.17, 0.15, 0.17), ["3f9a46", "5cb74f", "2f8040"][i % 3])
			k.ball(q[0] + Vector3(0.05, 0.66, 0.06), Vector3.ONE * 0.05, "ff7aa8")
		return k.mesh()
	match what:
		"divide":
			k.box(Vector3.ZERO, Vector3(0.16, 0.34, 1.0), PANEL, 0.0)
			k.box(Vector3.ZERO, Vector3(0.18, 0.08, 1.0), SKIRT, 0.0)
			k.box(Vector3(0, 0.33, 0), Vector3(0.18, 0.035, 1.0), CAP, 0.0)
		"jamb":
			k.box(Vector3.ZERO, Vector3(0.22, 0.4, 0.1), GOLD, 0.01)
		"mat":
			k.box(Vector3.ZERO, Vector3(0.66, 0.02, 0.34), "243e55", 0.0)
			k.box(Vector3(0, 0.006, 0), Vector3(0.56, 0.02, 0.24), "4a6a86", 0.0)
		"steps":
			for i in 6:
				k.box(Vector3(-0.38 + i * 0.152, 0, 0), Vector3(0.156, 0.16 + i * 0.18, 0.84), "f2e2c0" if i % 2 else "e6cfa0", 0.01)
				k.box(Vector3(-0.38 + i * 0.152, 0.15 + i * 0.18, 0), Vector3(0.16, 0.03, 0.5), "b8323f", 0.008)
			for z in [-0.44, 0.44]:
				k.tube(Vector3(-0.46, 0.55, z), Vector3(0.42, 1.55, z), 0.035, GOLD)
				for i in 3:
					k.tube(Vector3(-0.44 + i * 0.42, 0, z), Vector3(-0.44 + i * 0.42, 0.56 + i * 0.48, z), 0.025, "ffffff")
		"well":      # a plate over the shaft, framed in brass
			k.box(Vector3.ZERO, Vector3(0.96, 0.035, 0.96), GOLD, 0.01)
			k.box(Vector3(0, 0.012, 0), Vector3(0.8, 0.035, 0.8), "6d7f95", 0.01)
			for i in 4:
				k.box(Vector3(-0.27 + i * 0.18, 0.03, 0), Vector3(0.05, 0.025, 0.66), "8fa1b5", 0.0)
		"hatch":
			k.box(Vector3.ZERO, Vector3(0.96, 0.05, 0.96), CAP, 0.02)
			for i in 5:
				k.box(Vector3(-0.34 + i * 0.17, 0.035, 0), Vector3(0.165, 0.025, 0.8), ["2a2636", "4d4252", "7f6a64", "b39a7c", "e6cfa0"][i], 0.004)
			for z in [-0.44, 0.44]:
				k.tube(Vector3(-0.44, 0.5, z), Vector3(0.44, 0.5, z), 0.035, GOLD)
				for x in [-0.44, 0.0, 0.44]:
					k.tube(Vector3(x, 0, z), Vector3(x, 0.5, z), 0.024, "ffffff")
			k.tube(Vector3(-0.44, 0.5, -0.44), Vector3(-0.44, 0.5, 0.44), 0.035, GOLD)
		"lift_open", "lift_shut":
			k.box(Vector3.ZERO, Vector3(0.98, 0.05, 0.98), "59616f", 0.02)
			k.box(Vector3(0, 0, -0.43), Vector3(0.92, 1.3, 0.08), "ffe9a8" if what == "lift_open" else "8b93a5", 0.02)
			k.box(Vector3(0.43, 0, 0), Vector3(0.08, 1.3, 0.92), "ffe2a0" if what == "lift_open" else "8b93a5", 0.02)
			for p in [Vector3(-0.43, 0, -0.43), Vector3(-0.43, 0, 0.43), Vector3(0.43, 0, 0.43)]:
				k.box(p, Vector3(0.09, 1.34, 0.09), GOLD, 0.02)
			for s in [[Vector3(0, 1.3, -0.43), Vector3(0.96, 0.09, 0.1)], [Vector3(0, 1.3, 0.43), Vector3(0.96, 0.09, 0.1)], [Vector3(-0.43, 1.3, 0), Vector3(0.1, 0.09, 0.96)], [Vector3(0.43, 1.3, 0), Vector3(0.1, 0.09, 0.96)]]:
				k.box(s[0], s[1], GOLD, 0.02)
			if what == "lift_shut":
				for z in [-0.2, 0.2]:
					k.box(Vector3(-0.43, 0.04, z), Vector3(0.05, 1.26, 0.38), "c4cbd8", 0.02)
				k.box(Vector3(0, 0.04, 0.43), Vector3(0.8, 1.26, 0.05), "aeb6c6", 0.02)
		"mop":
			k.tube(Vector3(0, 0.05, 0), Vector3(0, 0.85, -0.12), 0.02, "a8683a")
			k.box(Vector3(0, 0, 0.02), Vector3(0.3, 0.06, 0.14), "f4f1e6", 0.03)
		"spanner":
			k.tube(Vector3.ZERO, Vector3(0, 0.26, 0), 0.028, "c9ccd8")
			k.ring(Vector3(0, 0.31, 0), 0.055, 0.022, "c9ccd8", Vector3(90, 0, 0))
		"case":
			k.box(Vector3.ZERO, Vector3(0.12, 0.26, 0.3), "b5622b", 0.03)
			k.tube(Vector3(0, 0.3, -0.06), Vector3(0, 0.3, 0.06), 0.014, "3a2f3a")
		"bottle":
			k.post(Vector3.ZERO, 0.045, 0.05, 0.17, "3fae5a", 0.01)
			k.post(Vector3(0, 0.16, 0), 0.018, 0.03, 0.1, "3fae5a", 0.005)
		"horn":
			k.tube(Vector3(0, 0.5, 0.2), Vector3(0, 0.58, 0.46), 0.025, "f0b93a")
			k.post(Vector3(0, 0.55, 0.42), 0.11, 0.03, 0.12, "f0b93a", 0.01, Vector3(72, 0, 0))
		"goldtap":
			k.tube(Vector3(0, 0.55, 0), Vector3(0, 0.66, 0.08), 0.035, "ffc83a")
			k.ball(Vector3(0, 0.68, 0), Vector3(0.08, 0.05, 0.05), "ffc83a")
			k.ring(Vector3(0, 0.3, 0.24), 0.17, 0.025, "ffc83a")
		"funnel":
			k.box(Vector3.ZERO, Vector3(1.2, 0.3, 1.2), "9aa3b8", 0.06)
			k.post(Vector3(0, 0.28, 0), 0.46, 0.52, 1.95, "ffc83a", 0.04, Vector3(0, 0, -7))
			for y in [0.95, 1.4]:
				k.post(Vector3(0.13 * y, y, 0), 0.51, 0.52, 0.16, "c98a1e", 0.02, Vector3(0, 0, -7))
			k.post(Vector3(0.26, 2.16, 0), 0.52, 0.5, 0.12, "ffe28a", 0.03, Vector3(0, 0, -7))
			k.post(Vector3(0.28, 2.24, 0), 0.4, 0.4, 0.06, "3a2a1a", 0.01, Vector3(0, 0, -7))
		"pad":
			k.post(Vector3(0, 0, 0), 1.25, 1.2, 0.16, "5d6677", 0.03)
			k.ring(Vector3(0, 0.17, 0), 0.95, 0.03, "ffd83d")
			for s in [-0.27, 0.27]:
				k.box(Vector3(s, 0.15, 0), Vector3(0.14, 0.03, 0.8), "ffffff", 0.01)
			k.box(Vector3(0, 0.15, 0), Vector3(0.5, 0.03, 0.14), "ffffff", 0.01)
			for i in 6:
				k.ball(Vector3(cos(i * TAU / 6) * 1.12, 0.19, sin(i * TAU / 6) * 1.12), Vector3.ONE * 0.05, "7be0a0")
		"chopper":
			k.ball(Vector3(-0.1, 0.55, 0), Vector3(0.5, 0.36, 0.34), "7638a0")
			k.ball(Vector3(-0.34, 0.58, 0), Vector3(0.3, 0.26, 0.29), "8ed3f0")
			k.tube(Vector3(0.3, 0.62, 0), Vector3(1.15, 0.74, 0), 0.07, "7638a0")
			k.box(Vector3(1.12, 0.66, 0), Vector3(0.18, 0.38, 0.05), "f0b93a", 0.02)
			for z in [-0.24, 0.24]:
				k.tube(Vector3(-0.45, 0.16, z), Vector3(0.35, 0.16, z), 0.03, "3a2f3a")
				k.tube(Vector3(-0.1, 0.16, z), Vector3(-0.1, 0.36, z * 0.7), 0.025, "3a2f3a")
			k.tube(Vector3(-0.1, 0.85, 0), Vector3(-0.1, 1.0, 0), 0.04, "3a2f3a")
		"rotor":
			k.box(Vector3.ZERO, Vector3(2.2, 0.03, 0.09), "3a2f3a", 0.01)
			k.box(Vector3.ZERO, Vector3(0.09, 0.03, 2.2), "3a2f3a", 0.01)
		"barge":
			k.box(Vector3(0, -0.3, 0), Vector3(2.7, 0.6, 1.2), "8a3a30", 0.12)
			k.box(Vector3(0, 0.26, 0), Vector3(2.5, 0.07, 1.04), "d9a56a", 0.02)
			for i in 10:
				var at := Vector3(-0.95 + (i % 5) * 0.38, 0.32, -0.24 + int(i / 5.0) * 0.46)
				k.post(at, 0.09, 0.09, 0.34, ["ff7266", "ffd84d", "7ff0cc", "ff99d9", "8cccff"][i % 5], 0.01)
				k.post(at + Vector3(0, 0.34, 0), 0.005, 0.11, 0.14, "ffffff", 0.002)
		"gangway":      # a sloping bridge to the quay, brass-railed, with treads
			k.box(Vector3(-1.0, -0.06, 0), Vector3(2.2, 0.08, 0.86), "8a93a8", 0.02)
			for i in 6:
				k.box(Vector3(-1.9 + i * 0.36, 0.0, 0), Vector3(0.14, 0.05, 0.8), "ffd23f", 0.01)
			for z in [-0.45, 0.45]:
				k.tube(Vector3(-2.05, 0.52, z), Vector3(0.05, 0.52, z), 0.035, GOLD)
				for i in 4:
					k.tube(Vector3(-2.0 + i * 0.67, 0, z), Vector3(-2.0 + i * 0.67, 0.52, z), 0.025, "ffffff")
		"spark":
			k.ball(Vector3.ZERO, Vector3.ONE * 0.05, "ffe28a")
	return k.mesh()


# ---------------------------------------------------------------- the hull
static func outline(long: float, grow: float, from: float = 0.0) -> PackedVector2Array:
	# Round the edge of the squares that can be built on: from the middle of the forward end down the far side, round the
	# stern and back up the near side. A deck that starts further forward than the one below has a squarer end.
	var end: float = long + 0.75
	var p := PackedVector2Array([Vector2(end, BEAM * 0.5)])
	for i in 14:
		var x: float = lerpf(end, minf(end - 9.0, Liner.shoulder()), i / 13.0)
		p.append(Vector2(x, BEAM * 0.5 - minf(BEAM * 0.5, Ships.half_at_rail(x)) - grow))
	var r: float = 2.6 if from == 0.0 else 0.4
	for i in 9:
		var a: float = -PI / 2 - PI / 2 * i / 8.0
		p.append(Vector2(from + r + cos(a) * (r + grow), r + sin(a) * (r + grow)))
	for i in range(p.size() - 1, -1, -1):
		p.append(Vector2(p[i].x, BEAM - p[i].y))
	return p


func boats() -> int:
	# How many lifeboats hang down each side: one to begin with, and one more for each time Dry Dock sells some.
	return 1 + int(g.refit.level("lifeboats"))


func hull(d: int) -> void:
	var gates: Array = g.gangs.gates(g) if g.view.at_quay() else []
	var key := "%s|%s|%s|%d|%d|%d|%d|%s|%s" % ["%s %d" % [g.fleet.title(), Ships.BEAM] + str(balconies()), g.follies.has("funnel"), g.outside, g.decks, g.hull_w, d, boats(), str(gates), str(g.levels.openings.keys())]
	if key == hull_key:
		return
	hull_key = key
	var k := Kit.new()
	var L: float = g.hull_w
	var B: float = BEAM
	var she: Dictionary = Ships.get_ship(g.refit.level("hull"))
	var paint: Array = she["paint"]
	plate.text = g.fleet.title()
	side.text = plate.text
	side.modulate = Color(paint[0])
	plate.pixel_size = minf(0.0068, 0.145 / plate.text.length())
	side.pixel_size = minf(0.0096, 0.15 / side.text.length())
	var along: float = L_NAME * Liner.L
	plate.position.z = BEAM * 0.5
	var at := Vector2(along, Liner.half_at(along, -0.9))      # on her side, turned to lie along it
	var lean: float = at.y - Liner.half_at(along + 1.0, -0.9)
	side.position = Vector3(at.x, -0.9, Liner.C + at.y + 0.2)
	side.rotation.y = atan(lean)
	if g.follies.has("funnel"):      # and the real one is gilded to match
		paint = [paint[0], paint[1], "ffc83a"]
	Liner.build(k, L, paint, boats(), int(she["decks"]), -1 if g.outside else d)
	k.flat(outline(L, 0.34), -0.004, "e9d3b0")
	upper_works(k, d, L, B, paint, gates)
	hull_node.mesh = k.mesh()


func balconies() -> Array:
	# Every balcony on her: [deck, 0 for the far side or 2 for the near one, from, to].
	var out: Array = []
	for r in g.rooms:
		if Cabins.TERRACE.has(r.type) and r.door % 2 == 0 and r != g.draft.room:
			out.append([g.deck_of(r.rect.position), r.door, r.rect.position.x, r.rect.end.x])
	return out


static func balcony(k: Kit, a: float, b: float, y: float, z: float) -> void:
	# One seen from outside, let into her side where the windows would be: dark glass, a white ledge and a rail.
	var mid: float = (a + b) * 0.5
	k.box(Vector3(mid, y + 0.08, z), Vector3(b - a - 0.1, 1.08, 0.12), CAP, 0.0)
	for x in range(int(a), int(b)):
		k.box(Vector3(x + 0.5, y + 0.14, z + 0.04), Vector3(0.84, 0.94, 0.1), "23588c", 0.0)
		k.box(Vector3(x + 0.34, y + 0.7, z + 0.05), Vector3(0.36, 0.3, 0.1), "7fc4e6", 0.0)
	k.box(Vector3(mid, y + 0.02, z + 0.2), Vector3(b - a - 0.06, 0.09, 0.4), CAP, 0.01)
	k.box(Vector3(mid, y + 0.1, z + 0.37), Vector3(b - a - 0.12, 0.3, 0.03), "a9dbe6", 0.0)
	k.box(Vector3(mid, y + 0.4, z + 0.37), Vector3(b - a - 0.06, 0.05, 0.06), GOLD, 0.01)
	for x in [a + 0.05, b - 0.05]:
		k.box(Vector3(x, y + 0.08, z + 0.2), Vector3(0.05, 1.08, 0.38), CAP, 0.0)


func upper_works(k: Kit, d: int, L: float, B: float, _paint: Array, gates: Array) -> void:
	# the decks between here and there: a storey of windows each
	var ours: Array = balconies()
	for up in range(1, d + (2 if g.outside else 1)):
		var y: float = up * Iso.STOREY
		var from: float = Ships.starts(up)
		k.band(outline(L, 0.12, from), y, y - 0.24, CAP)
		k.band(outline(L, 0.02, from), y - 0.24, y - Iso.STOREY, "f6f7fb")
		tubes(k, outline(L, 0.14, from), y - 0.26, 0.045, "c4c9dc")
		var x2: float = from + 1.4
		while x2 < maxf(L - 8.6, minf(L - 0.6, Liner.shoulder() - 0.5)):
			if not ours.any(func(b): return b[0] == up - 1 and b[1] == 2 and x2 > b[2] - 0.5 and x2 < b[3] + 0.5):
				window(k, Vector3(x2, y - 1.12, B), 0.0, up > g.decks)
			x2 += 1.3
		for b in ours:      # and a balcony wherever somebody inside has paid for one
			if b[0] == up - 1 and b[1] == 2:
				balcony(k, b[2], b[3], y - Iso.STOREY, B)
		for row in g.GH:      # its front, on to the terrace below: doors where there are doorways, and windows between
			var c := Vector2i(int(from), row + (up - 1) * g.DECK_OFF)
			if not g.levels.is_wall(c):
				k.box(Vector3(from, y - Iso.STOREY, row + 0.5), Vector3(0.12, 1.2, 1.0), GOLD, 0.03)
				k.box(Vector3(from - 0.03, y - Iso.STOREY, row + 0.5), Vector3(0.12, 1.1, 0.84), "4a3a4a", 0.02)
			elif row % 2 == 0 and row > 0 and row < g.GH - 2 and g.levels.is_wall(c + Vector2i(0, 1)):
				window(k, Vector3(from, y - 1.12, row + 1.0), -90.0, up > g.decks)
		k.flat(outline(L, 0.12, from), y - 0.004, "e9d3b0")
	for e in range(g.decks, d + 1):
		dust_sheets(k, e, e == d and not g.outside)
	for e in d + 1:
		var at: float = e * Iso.STOREY
		var from: float = Ships.starts(e)
		var edge: PackedVector2Array = outline(L, 0.18 if e == 0 else 0.0, from)
		var wall_x: float = Ships.wall_at(e)
		var open := PackedVector2Array()      # out as far as the wall there is a rail
		var near := PackedVector2Array()
		var far := PackedVector2Array()
		for i in edge.size():
			if edge[i].x <= wall_x:
				open.append(edge[i])
			elif open.is_empty():
				far.append(edge[i])
			else:
				near.append(edge[i])
		open.insert(0, Vector2(wall_x, edge[14].y))
		open.append(Vector2(wall_x, B - edge[14].y))
		rail(k, open, at, gates if e == 0 else [])
		if e == d and not g.outside:      # and beyond it the ship's own side, cut down so as to see in
			far.append(Vector2(wall_x, edge[14].y))
			near.insert(0, Vector2(wall_x, B - edge[14].y))
			far.insert(0, near[-2])      # with the whole of the bulkhead across the forward end
			near.remove_at(near.size() - 1)
			var indoors: PackedVector2Array = far.duplicate()
			indoors.append_array(near)
			k.flat(indoors, at + 0.002, HALL if e < g.decks else DUST)
			far.reverse()
			var run := 0.0
			for i in far.size() - 1:      # the far side full height, with windows in it; the near one cut low
				bulwark(k, far[i], far[i + 1], at, run, ours.filter(func(b): return b[0] == e and b[1] == 0))
				run += far[i].distance_to(far[i + 1])
			k.band(near, at + LOW, at, "f6f7fb")
			var inner := PackedVector2Array()
			for q in near:
				inner.append(q + Vector2(0, -0.12))
			inner.reverse()
			k.band(inner, at + LOW, at, PANEL)
			tubes(k, near, at + LOW, 0.07, CAP)


static func bulwark(k: Kit, a: Vector2, b: Vector2, y: float, run: float, gaps: Array = []) -> void:
	for gap in gaps:      # nothing where there is a balcony: the stretch before it and the stretch after
		var from: float = minf(a.x, b.x)
		var to: float = maxf(a.x, b.x)
		if absf(b.y - a.y) < 0.5 and gap[2] < to and gap[3] > from:
			var way: float = signf(b.x - a.x)
			var one: float = gap[2] if way > 0.0 else gap[3]
			var two: float = gap[3] if way > 0.0 else gap[2]
			if (one - a.x) * way > 0.02:
				bulwark(k, a, a.lerp(b, (one - a.x) / (b.x - a.x)), y, run, gaps)
			if (b.x - two) * way > 0.02:
				var on: float = (two - a.x) / (b.x - a.x)
				bulwark(k, a.lerp(b, on), b, y, run + a.distance_to(b) * on, gaps)
			return
	# A length of the ship's far side as you see it from indoors, `run` along from where it starts: the windows are evenly spaced.
	var d: Vector2 = b - a
	var was: Transform3D = k.base
	k.base = was * Transform3D(Basis(Vector3.UP, -d.angle()), Vector3(a.x, y, a.y))
	var ln: float = d.length()
	k.box(Vector3(ln * 0.5, 0, 0.08), Vector3(ln + 0.02, FULL - 0.012, 0.2), PANEL, 0.0)
	k.box(Vector3(ln * 0.5, 0, 0.085), Vector3(ln + 0.02, 0.36, 0.22), SKIRT, 0.0)
	k.box(Vector3(ln * 0.5, FULL - 0.02, 0.08), Vector3(ln + 0.02, 0.035, 0.22), CAP, 0.0)
	if absf(d.y) > absf(d.x):      # the bulkhead forward: a door to the crew's quarters, and no windows
		if a.y < BEAM * 0.5 and b.y >= BEAM * 0.5 - 0.01:
			var mid: float = ln if b.y < BEAM * 0.5 + 0.01 else ln * 0.5
			k.box(Vector3(mid, 0, 0.17), Vector3(1.9, 1.16, 0.08), GOLD, 0.01)
			k.box(Vector3(mid, 0, 0.19), Vector3(1.7, 1.08, 0.08), "243e55", 0.01)
			k.box(Vector3(mid, 0, 0.2), Vector3(0.05, 1.08, 0.08), GOLD, 0.0)
	else:
		for i in range(ceili(run / 1.5 - 0.5), ceili((run + ln) / 1.5 - 0.5)):
			pane(k, Vector3((i + 0.5) * 1.5 - run, 0.62, 0.19))
	k.base = was


static func tubes(k: Kit, p: PackedVector2Array, y: float, r: float, col: String) -> void:
	for i in p.size() - 1:
		k.tube(Vector3(p[i].x, y, p[i].y), Vector3(p[i + 1].x, y, p[i + 1].y), r, col)


func dust_sheets(k: Kit, d: int, indoors: bool) -> void:
	# A closed deck: what is stored on it stands under covers, in the open and, if you are looking in, inside. A rope keeps people off.
	var y: float = d * Iso.STOREY
	var w: int = Ships.wall_at(d)
	for x in range(Ships.starts(d) + 1, int(g.hull_w) - 1 if indoors else w - 1):
		for row in range(1, g.GH - 1):
			var c := Vector2i(x, row + d * g.DECK_OFF)
			var roll: int = absi((x * 73856093) ^ (c.y * 19349663)) % 100
			if absi(x - w) < 2 or Ships.SPINE.has(row) or not g.on_ship(c) or roll > (34 if x < w else 9):
				continue
			var tall: float = 0.28 + (roll % 4) * 0.09 + (0.2 if x > w else 0.0)
			k.box(Vector3(x + 0.5, y, row + 0.5), Vector3(0.94 if roll % 3 == 0 else 1.64, 0.05, 0.86), DUST, 0.02)
			k.box(Vector3(x + 0.5, y, row + 0.5), Vector3(0.8 if roll % 3 == 0 else 1.5, tall, 0.7), "f2efe6", 0.12)
	for row in Ships.DOORWAYS:
		k.tube(Vector3(w + 0.1, y + 0.55, row + 0.02), Vector3(w + 0.1, y + 0.55, row + 0.98), 0.045, "b8323f")


static func window(k: Kit, at: Vector3, turned: float, shut: bool = false) -> void:
	var was: Transform3D = k.base
	k.base = was * Transform3D(Basis(Vector3.UP, deg_to_rad(turned)), at)
	k.box(Vector3.ZERO, Vector3(0.94, 0.54, 0.1), "ffffff", 0.09)
	if shut:      # the blind is down
		k.box(Vector3(0, 0.055, 0.04), Vector3(0.8, 0.43, 0.08), "b9b4a6", 0.08)
		for i in 3:
			k.box(Vector3(0, 0.13 + i * 0.11, 0.08), Vector3(0.74, 0.02, 0.03), "8f8a7d", 0.0)
	else:
		k.box(Vector3(0, 0.055, 0.04), Vector3(0.8, 0.43, 0.08), "23588c", 0.08)
		k.box(Vector3(-0.18, 0.3, 0.06), Vector3(0.32, 0.11, 0.07), "7fc4e6", 0.03)
	k.base = was


func rail(k: Kit, r: PackedVector2Array, y: float, gates: Array) -> void:
	# Even posts along the whole run, left open where a gangway comes aboard.
	var run := 0.0
	var next := 0.4
	var up := Vector3.UP
	for i in r.size() - 1:
		var cuts := PackedVector2Array([r[i], r[i + 1]])
		if absf(r[i].x - r[i + 1].x) < 0.01 and not gates.is_empty():
			cuts = PackedVector2Array([r[i]])
			var rows: Array = gates.map(func(c): return c.y)
			rows.sort()
			for row in rows:
				cuts.append(Vector2(r[i].x, row))
				cuts.append(Vector2(r[i].x, row + 1))
			cuts.append(r[i + 1])
		for j in range(0, cuts.size(), 2):
			var a := Vector3(cuts[j].x, y, cuts[j].y)
			var b := Vector3(cuts[j + 1].x, y, cuts[j + 1].y)
			var ln: float = a.distance_to(b)
			if ln < 0.01:
				continue
			k.tube(a + up * 0.5, b + up * 0.5, 0.042, GOLD)
			k.tube(a + up * 0.33, b + up * 0.33, 0.017, "ffffff")
			k.tube(a + up * 0.17, b + up * 0.17, 0.017, "ffffff")
			while next < run + ln:
				k.tube(a.lerp(b, clampf((next - run) / ln, 0, 1)), a.lerp(b, clampf((next - run) / ln, 0, 1)) + up * 0.48, 0.026, "ffffff")
				next += 0.9
			run += ln
	var x: float = r[0].x - 2.5
	while y == 0.0 and x > 3.0:
		ring_buoy(k, Vector3(x, y + 0.26, BEAM + 0.27), Vector3(90, 0, 0))
		x -= 3.0


static func ring_buoy(k: Kit, at: Vector3, rot: Vector3) -> void:
	k.ring(at, 0.16, 0.06, "ffffff", rot)
	for i in 4:
		var a: float = PI / 4 + i * PI / 2
		k.ball(at + Kit.turn(rot) * Vector3(cos(a) * 0.16, 0, sin(a) * 0.16), Vector3.ONE * 0.072, "f0542d")


func harbour(at: float) -> void:
	# The land, and how far off it is; the sea, and how fast she is going through it.
	var here: Dictionary = Harbour.now(g)
	var port: String = here["port"]
	var off: float = here["off"]
	if port != "" and port != berth and off == 0.0:      # one port straight after another, with no day at sea to show it: she comes in now
		settle = 1.0 if berth != "?" and berth != "" and not g.shot_mode else 0.0
	settle = maxf(0.0, settle - (at - was_at) / 3.0)
	off += 26.0 * settle * settle
	var way: float = maxf(float(here["way"]), settle)
	berth = port
	if port != "":
		ashore = Harbour.region(port)
		var place: String = "island:" + ashore if here["anchored"] else "harbour:%d:%s" % [int(Harbour.HEAD), ashore]
		if place != shown:
			shown = place
			if not meshes.has(place):
				meshes[place] = Harbour.island(ashore) if here["anchored"] else Harbour.mesh(ashore)
			quay.mesh = meshes[place]
			welcome.pixel_size = 0.03 if here["anchored"] else 0.024
			welcome.position = Vector3(Harbour.CAY.x - 0.6, KEEL + 1.7, Harbour.CAY.y + 9.6) if here["anchored"] else Vector3(14, Harbour.TOP + 3.65, -8.95)      # tall letters along the front of the roof, or the beach
		welcome.text = str(Harbour.Ports.get_port(port)["name"]).to_upper()
	quay.visible = port != "" and off < Harbour.GONE
	quay.position = Vector3(-off, 0, 0)
	# The water goes by as fast as the land does, or at a steady rate with no land to compare it with.
	sailed += (off - was_off) if quay.visible and absf(off - was_off) < 30.0 else (at - was_at) * Harbour.CRUISE * 0.6 * way
	was_off = off
	was_at = at
	alongside = quay.visible and off < 0.05
	var rough: int = g.view.sea_state()
	var near: float = 1.0 - smoothstep(20.0, 70.0, off) if quay.visible else 0.0
	var blue: Array = Harbour.SEA[ashore if quay.visible else ""]
	water.set_shader_parameter("rough", float(rough))
	water.set_shader_parameter("run", fposmod(sailed, 2890.0))
	water.set_shader_parameter("way", way * way if here["coming"] else way)      # going astern into a berth, she drags less behind her
	water.set_shader_parameter("a", Color(Harbour.ROUGH[rough][0]).lerp(Color(blue[0]), near))
	water.set_shader_parameter("b", Color(Harbour.ROUGH[rough][1]).lerp(Color(blue[1]), near))
	water.set_shader_parameter("land", Vector4(Harbour.EDGE + quay.position.x, Harbour.HEAD + quay.position.x, Harbour.PIER + quay.position.z, Harbour.BEACH + quay.position.x) if quay.visible and not here["anchored"] else Vector4(-1000, 0, -1000, -1000))
	water.set_shader_parameter("cay", Vector3(Harbour.CAY.x - off, Harbour.CAY.y, Harbour.CAY.z) if quay.visible and here["anchored"] else Vector3(-1000, 0, 1))
	if not quay.visible:
		return
	var from: Vector3 = quay.position
	var round: float = at * 1.1
	if alongside:
		for c in g.gangs.gates(g):
			lay(live, "prop:ladder" if here["anchored"] else "prop:gangway", corner(c) + Vector3(0, 0.03, 0.5))
	if here["anchored"]:      # two tenders, one going each way
		if alongside:
			for i in 2:
				var leg: float = smoothstep(0.08, 0.92, pingpong(at * 0.05 + i, 1.0))
				var out: bool = fposmod(at * 0.05 + i, 2.0) < 1.0
				var from_her := Vector3(-5.6, KEEL + 0.12, 9.0)
				var land := Harbour.JETTY + Vector3(-1.2, 0.12, 0.6)
				var round_by := Vector3(-6.0, KEEL + 0.12, -4.0 - i * 3.0)      # wide of her stern
				var spot: Vector3 = from_her.bezier_interpolate(round_by, round_by, land, leg)
				var way_on: Vector3 = from_her.bezier_derivative(round_by, round_by, land, leg)
				lay(live, "prop:tender", spot + Vector3(0, sin(at * 2.0 + i) * 0.04, 0), rad_to_deg(atan2(-way_on.z, way_on.x)) + (0.0 if out else 180.0))
		return
	if alongside:
		lay(live, "prop:ropes%d" % Ships.BEAM, Vector3.ZERO)
	# A luggage train up and down the pier, and whoever is waiting to come aboard.
	var x: float = pingpong(round, 34.0)
	lay(live, "prop:trolley", from + Vector3(1.0 + x, Harbour.TOP, -4.6), 0.0 if fposmod(round, 68.0) < 34.0 else 180.0)
	var queue := 0
	if port == Harbour.Ports.HOME and g.phase == g.PH_PORT:
		queue = clampi(int(g.total_beds() / 3.0), 0, 18)
	elif g.phase == g.PH_BOARDING:
		queue = clampi(int(g.to_spawn / 2.0), 0, 18)
	for i in queue:
		var spot := Vector3(-3.6 - (i % 2) * 0.7, Harbour.TOP, 6.2 - i * 0.55) if i < 16 else Vector3(-2.0 + (i - 16) * 0.9, Harbour.TOP, -3.6)
		lay(live, "who:%s:stand" % KINDS[Harbour.h(i, 7) % 7], from + spot, 90.0 * float(Harbour.h(i, 3) % 3) / 2.0, Color.WHITE, Color(0, 0, 0.7, 0))
	for i in 2:      # and two of the dockers, for whom nothing is ever urgent
		lay(live, "who:engineer:stand", from + Vector3([33.0, -5.8][i], Harbour.TOP, [-5.0, 13.4][i]), [20.0, 200.0][i], Color.WHITE, Color(0, 0, -1, 0))


# ---------------------------------------------------------------- everybody, and everything that moves
func animate(at: float, t: float) -> void:
	clear(live)
	marks.clear()
	harbour(at)
	follies(t)
	if g.show_heat and not g.heat.is_empty():
		var mx := 1.0
		for c in g.heat:
			mx = maxf(mx, g.heat[c])
		for c in g.heat:
			if g.seen(c):
				film_at(live, middle(c) + Vector3(0, 0.05, 0), Vector2.ONE, 0, Color(1, 0.05, 0.0, 0.85 * sqrt(float(g.heat[c]) / mx)))
	var sailing: bool = g.phase != g.PH_PORT and g.phase != g.PH_REPORT
	for r in g.rooms:
		if g.seen(r.rect.position):
			room_live(r, sailing, at)
	for c in g.stairs:
		if g.seen(c) and g.is_lift(c):
			lift(c)
	crew(at)
	passengers(at)
	make_way()
	finish(live)


func who(kind: String, pose: String, at: Vector3, turned: float, how: Color, up_by: float = 0.0) -> void:
	lay(live, "who:%s:%s" % [kind if KINDS.has(kind) else "regular", pose], at + Vector3(0, up_by, 0), turned, Color.WHITE, how)
	if hidden(at):
		lay(live, "behind:%s:%s" % [kind if KINDS.has(kind) else "regular", pose], at + Vector3(0, up_by, 0), turned, Color.WHITE, how)
	if low and pose == "walk":
		film_at(live, at + Vector3(0, 0.03, 0), Vector2(0.55, 0.55), 1, Color(0, 0, 0, 0.28))


func hidden(at: Vector3) -> bool:
	# Whether there is a full wall between here and the player: the far side of a room in one of the nearest squares.
	if building or g.outside:
		return false
	var d: int = roundi(at.y / Iso.STOREY - 0.1)
	var c := Vector2i(floori(at.x), floori(at.z) + d * g.DECK_OFF)
	if g.grid_room.has(c):
		return false
	return walled(c + Vector2i.LEFT) or walled(c + Vector2i.DOWN) or walled(c + Vector2i(-1, 1))


func step(o, at: Vector3, walking: bool) -> Array:
	# Which way they face and how far through a step they are, from where they were last time.
	var id: int = o.get_instance_id()
	if not gait.has(id):
		gait[id] = [at, -45.0, float(id % 7), 0.0]
	var s: Array = gait[id]
	var d: Vector3 = at - s[0]
	var far: float = Vector2(d.x, d.z).length()
	if far > 1.5:
		far = 0.0
	if far > 0.004 and walking:
		s[1] = rad_to_deg(lerp_angle(deg_to_rad(s[1]), atan2(d.x, d.z), 0.35))
		s[2] = fmod(float(s[2]) + far * 8.0, TAU)
	s[3] = move_toward(float(s[3]), 1.0 if walking and far > 0.0005 else 0.0, 0.12)
	s[0] = at
	return s


func forget(everyone: Dictionary) -> void:
	for id in gait.keys():
		if not everyone.has(id):
			gait.erase(id)


func crew(at: float) -> void:
	var mess := {}
	for c in g.crew:
		if c.riding:
			continue
		var n: int = g.view.vid(c)
		var how := Color(0, 0, -1, 2 if c.energy < g.TIRED else 0)
		if c.state == g.ST_INSIDE and c.room != null:
			var r = c.room
			if not g.seen(r.rect.position):
				continue
			var o: Vector3 = corner(r.rect.position) + Vector3(0, 0.022, 0)
			var w: float = r.rect.size.x
			var h: float = r.rect.size.y
			var spot := Vector3.ZERO
			if c.goal == "work":
				var p: Array = Pieces.post(furniture(r))
				if p.is_empty():
					p = [w - 0.35, 0.66, 0.0]
				spot = o + Vector3(p[0], 0, p[1])
				who("steward" if r.type != "buffet" else "steward", "walk", spot, p[2], how)
			elif c.goal == "clean":
				spot = o + Vector3(w * 0.5 + sin(at * 2.2 + n) * (w * 0.5 - 0.4), 0, h - 0.4)
				who(c.role, "walk", spot, 90.0 if cos(at * 2.2 + n) > 0.0 else -90.0, Color(at * 7.0, 0.5, how.b, how.a))
				lay(live, "prop:mop", spot + Vector3(0.1 + sin(at * 9.0 + n) * 0.1, 0, 0.3), sin(at * 9.0 + n) * 25.0)
				marks.append([spot + Vector3(-0.3, 0.2, 0.2), "shine", n])
			elif c.goal == "mend":
				spot = o + Vector3(minf(w * 0.5 + 0.6, w - 0.35), 0, h - 0.4)
				who(c.role, "walk", spot, -120.0, how)
				lay(live, "prop:spanner", spot + Vector3(-0.32, 0.5, 0.05), sin(at * 8.0 + n) * 50.0)
				if fmod(at * 3.0 + n, 1.0) < 0.45:
					marks.append([spot + Vector3(-0.42, 0.85, 0.1), "spark", n])
			else:
				var k: int = mess.get(r, 0)
				mess[r] = k + 1
				spot = seat(r, k, c.role, how, n, at)
			if c == g.sel_crew:
				ring(spot, at)
			continue
		if not g.seen(g.tile_of(c.pos)):
			continue
		var here: Vector3 = Iso.place(c.pos, 0.02)
		var s: Array = step(c, here, c.state == g.ST_WALK)
		who(c.role, "walk", here, s[1], Color(s[2], s[3], how.b, how.a))
		if c == g.sel_crew:
			ring(here, at)
		if c.goal == "collar" and c.state == g.ST_WALK:      # on the way to have a word
			marks.append([here + Vector3(0, 1.35, 0), "alert", n])
		if c.goal == "skulk" and c.state == g.ST_QUEUE:
			marks.append([here + Vector3(0, 1.2, 0), "zed", n])
	var known := {}
	for c in g.crew:
		known[c.get_instance_id()] = true
	for p in g.pax:
		known[p.get_instance_id()] = true
	if gait.size() > known.size() + 40:
		forget(known)


func seat(r, i: int, kind: String, how: Color, n: int, at: float) -> Vector3:
	# Somebody at the furniture. Anyone beyond the last seat squeezes in along the near wall.
	var o: Vector3 = corner(r.rect.position) + Vector3(0, 0.022, 0)
	var seats: Array = seats_of(r)
	if i >= seats.size():
		var spot := o + Vector3(0.4 + (i - seats.size()) % maxi(1, int(r.rect.size.x * 2.4 - 1)) * 0.4, 0, r.rect.size.y - 0.34)
		who(kind, "walk", spot, 180.0, how)
		return spot
	var s: Array = seats[i]
	var where: Vector3 = o + Vector3(s[0], 0, s[2])
	match s[4]:
		"hide":
			return where
		"swim":
			where += Vector3(sin(at * 0.9 + n) * 0.12, 0.05 + sin(at * 1.7 + n) * 0.03, cos(at * 0.7 + n) * 0.1)
			who(kind, "swim", where, s[3] + sin(at * 0.5 + n) * 40.0, how)
		"stand":
			who(kind, "walk", where, s[3], how, s[1])
		_:
			who(kind, s[4], where, s[3], how, s[1])
	return where


var seat_book := {}


func seats_of(r) -> Array:
	var key: Variant = "%s%d" % [r.type, r.door] if r.kit.is_empty() else r.kit
	if not seat_book.has(key):
		if seat_book.size() > 200:
			seat_book.clear()
		seat_book[key] = Pieces.seats(furniture(r))
	return seat_book[key]


func ring(at: Vector3, t: float) -> void:
	var s: float = 0.95 + sin(t * 6.0) * 0.08
	film_at(live, Vector3(at.x, at.y + 0.035, at.z), Vector2(s, s), 3, Color.WHITE)


static func feeling(p) -> float:
	return 1.0 if p.ill else (3.0 if p.rowdy else 0.0)


func passengers(at: float) -> void:
	for p in g.pax:
		if p.state == g.ST_GONE or p.state == g.ST_ASHORE or p.state == g.ST_INSIDE or p.riding or not g.seen(g.tile_of(p.pos)):
			continue
		var held: bool = p.escort != null and g.in_hand(p)
		if held and p.escort.riding:
			continue
		var n: int = g.view.vid(p)
		var here: Vector3 = Iso.place(p.pos, 0.02)
		var walking: bool = p.state == g.ST_WALK and p.climb <= 0.0 and p.lift_t <= 0.0
		var s: Array = step(p, here, walking or held)
		if p.rowdy and not held:      # three sheets to the wind: they sway
			here.x += sin(at * 4.0 + n) * 0.09
		who(p.type, "walk", here, s[1], Color(s[2], s[3], p.happy / 100.0, feeling(p)))
		film_at(live, here + Vector3(0, 0.03, 0), Vector2(0.74, 0.74), 3, Color(g.mood_colour(p.happy), 0.95))
		if p == g.sel_pax:
			ring(here, at)
		var head: Vector3 = here + Vector3(0, 1.3, 0)
		var side := Vector3(cos(deg_to_rad(s[1])), 0, -sin(deg_to_rad(s[1]))) * 0.32
		if p.rowdy:
			lay(live, "prop:bottle", here + side + Vector3(0, 0.45, 0))
			if not held:
				marks.append([head, "sing", n])
		elif p.ill:
			marks.append([head, "lurgy", n])
		elif p.queasy:
			marks.append([head, "queasy", n])
		if not p.checked_in:
			lay(live, "prop:case", here + side, s[1])
		if p.thought_t > 0.0:
			marks.append([head, "thought", n, p])
		elif p.state == g.ST_QUEUE and p.wait > 12.0:
			marks.append([head, "late", n])


func room_live(r, sailing: bool, at: float) -> void:
	var o: Vector3 = corner(r.rect.position) + Vector3(0, 0.022, 0)
	var open: bool = sailing and g.room_open(r)
	for i in r.inside.size():
		var p = r.inside[i]
		var n: int = g.view.vid(p)
		var where: Vector3 = seat(r, i, p.type, Color(0, 0, p.happy / 100.0, feeling(p)), n, at)
		if g.BERTHS.has(r.type):
			marks.append([where + Vector3(0, 0.75, -0.3), "zed", n])
		elif p.ill:
			marks.append([where + Vector3(0, 1.0, 0), "lurgy", n])
	if r.type == "theatre" and open and g.phase == g.PH_SEA and g.show_begun():
		var turn: Vector3 = o + Vector3(2.5 + sin(at * 1.3) * 0.8, 0.27 + absf(sin(at * 5.0)) * 0.12, 1.1)
		who("party", "walk", turn, sin(at * 2.6) * 60.0, Color(at * 6.0, 0.8, 0.95, 0))
		film_at(live, Vector3(turn.x, o.y + 0.29, turn.z), Vector2(1.3, 1.3), 1, Color(1, 0.95, 0.6, 0.5))
		marks.append([turn + Vector3(0, 1.3, 0), "tune", 3])
	if r.type == "casino" and open:
		lay(live, "prop:spark", o + Vector3(0.56 + cos(at * 5.0) * 0.21, 0.5, 0.95 + sin(at * 5.0) * 0.21))
	if r.dirt > 5.0:      # grime builds up
		for i in mini(9, int(r.dirt / 11.0) + 1):
			var h: int = g.view.h2(g.view.vid(r) + i * 7, i * 13 + 3)
			var size: float = 0.22 + (h % 5) * 0.05
			film_at(live, o + Vector3(0.25 + float(h % 97) / 97.0 * (r.rect.size.x - 0.5), 0.012 + i * 0.001, 0.4 + float(h % 61) / 61.0 * (r.rect.size.y - 0.65)), Vector2(size, size * 0.8), 1, Color(0.3, 0.2, 0.08, 0.72))


func lift(c: Vector2i) -> void:
	var L: Dictionary = g.lifts[g.lift_foot(c)]
	var here: bool = not L["moving"] and int(L["deck"]) == g.deck_of(c)
	var at: Vector3 = middle(c)
	lay(live, "prop:lift_open" if here else "prop:lift_shut", at)
	if here:
		var riders: Array = L["riders"]
		for i in mini(riders.size(), 4):
			var p = riders[i]
			who(p.type if "type" in p else p.role, "walk", at + Vector3(-0.17 + (i % 2) * 0.36, 0.05, -0.17 + int(i / 2.0) * 0.36), -90.0, Color(0, 0, p.happy / 100.0 if "happy" in p else -1.0, 0))


# ---------------------------------------------------------------- the follies
func pad_at() -> Vector3:
	return Vector3(Liner.L * 0.955, Liner.sheer(Liner.L * 0.955) + 0.25, Liner.C)      # on the foredeck


func barge_at() -> Vector3:
	return Vector3(g.hull_w - 3.0, KEEL + 0.1, BEAM + 3.6)


func follies(t: float) -> void:
	var f = g.follies
	if f.count() == 0:
		return
	if f.has("funnel"):
		lay(live, "prop:funnel", Vector3(1.25, 0, 1.25))      # inside the curve of the stern
	if f.has("helipad"):
		lay(live, "prop:pad", pad_at())
		if g.count_rooms("suite") > 0 and g.phase != g.PH_SEA:      # it waits in port for the Suites, and goes home when she sails
			lay(live, "prop:chopper", pad_at() + Vector3(0, 0.16, 0), 20.0)
			lay(live, "prop:rotor", pad_at() + Vector3(-0.1, 1.16, 0), t * 1300.0 if g.phase == g.PH_BOARDING or g.phase == g.PH_DISEMBARK else 25.0)
	if f.has("barge"):
		lay(live, "prop:barge", barge_at() + Vector3(0, sin(t * 1.4) * 0.05, 0))
	for r in g.rooms:
		if not g.seen(r.rect.position):
			continue
		var o: Vector3 = corner(r.rect.position)
		if r.type == "toilet" and f.has("taps"):
			lay(live, "prop:goldtap", o + Vector3(0.52, 0.02, 0.18))
			lay(live, "prop:goldtap", o + Vector3(1.46, 0.02, 0.18))
		elif r.type == "theatre" and f.has("orchestra"):
			var playing: bool = g.phase == g.PH_SEA and g.room_open(r)
			for i in 4:
				var at := o + Vector3([0.75, 1.35, 3.65, 4.25][i], 0.27, 1.35)
				who("roller", "walk", at, 20.0 if i < 2 else -20.0, Color(t * 4.0 + i, 0.25 if playing else 0.0, -1, 0))
				lay(live, "prop:horn", at, 20.0 if i < 2 else -20.0)


# ---------------------------------------------------------------- the room in the hand
func show_ghost(type: String, cell: Vector2i, door: int, good: bool) -> void:
	if type == "":
		ghost.visible = false
		return
	var rect := Rect2i(cell, g.DEFS[type]["size"])
	haunt(shell_key(type, rect, door), corner(cell) + Vector3(0, 0.03, 0), good, standard(type, rect.size, door))


func show_row(row) -> void:
	# A row of cabins being dragged out, each with its furniture in it.
	var good: bool = row.problem() == ""
	var key := "row:%s:%d:%s" % [row.type, g.door, str(row.cells)]
	if row.cells.is_empty():
		show_ghost(row.type, row.from, g.door, false)
		return
	haunt(key, corner(row.cells[0]) + Vector3(0, 0.03, 0), good, [])
	if ghost.get_meta("row", "") == key:
		return
	ghost.set_meta("row", key)
	var size: Vector2i = g.DEFS[row.type]["size"]
	for c in row.cells:
		var o := Vector3(c.x - row.cells[0].x, 0, c.y - row.cells[0].y)
		ghost_part(mesh_for(shell_key(row.type, Rect2i(c, size), g.door)), o, 0.0)
		for it in standard(row.type, size, g.door):
			ghost_part(Pieces.mesh(it[0]), o + Vector3(it[1], 0, it[2]), it[3])


func haunt(key: String, at: Vector3, good: bool, kit: Array) -> void:
	# See-through walls with some furniture in them, or one piece on its own.
	ghost.visible = true
	ghost.position = at
	ghost_paint.set_shader_parameter("tint", Color("6fe0c4") if good else Color("ee6a52"))
	if key == ghost_key:
		return
	ghost_key = key
	ghost.set_meta("row", "")
	for n in ghost.get_children():
		n.queue_free()
	if key.begins_with("shell:"):
		ghost_part(mesh_for(key), Vector3.ZERO, 0.0)
	for it in kit:
		ghost_part(Pieces.mesh(it[0]), Vector3(it[1], 0, it[2]), it[3])


var plan_rev := -1


func show_draft(d) -> void:
	# The room being designed: a ghost while it is only a shape, then real walls and furniture with the piece in the hand a ghost.
	var here: bool = d.on() and g.view_deck == d.deck()
	if not here or d.stage == "shape" and not d.dragged():
		if plan_rev != -1:
			plan_rev = -1
			clear(plan)
			finish(plan)
		return
	var o: Vector3 = corner(d.rect.position) + Vector3(0, 0.03, 0)
	var walls: String = shell_key(d.type, d.rect, d.door, d.gap if d.stage != "shape" else -1)
	if d.stage == "shape":
		haunt(walls, o, d.shape_refusal() == "", [])
		return
	if d.stage == "door":
		haunt(walls, o, d.door_fits(d.door, d.gap), [])
	elif d.hand != "" and not d.spot.is_empty():
		haunt("%s:%s" % [d.spot[0], d.spot[3]], o + Vector3(d.spot[1], 0, d.spot[2]), d.why == "", [[d.spot[0], 0.0, 0.0, d.spot[3]]])
	else:
		ghost.visible = false
	if plan_rev == d.rev:
		return
	plan_rev = d.rev
	clear(plan)
	inside(plan, d.type, d.rect, d.door, Pieces.with_sign(d.type, d.kit, d.rect.size, d.door, d.gap) if d.stage == "kit" else d.kit)
	if d.stage == "kit":
		lay(plan, walls, corner(d.rect.position))
	finish(plan)


func ghost_part(m: Mesh, at: Vector3, turned: float) -> void:
	var n := MeshInstance3D.new()
	n.mesh = m
	n.material_override = ghost_paint
	n.position = at
	n.rotation_degrees.y = turned
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ghost.add_child(n)
