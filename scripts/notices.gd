extends Control
# The list down the left: what wants seeing to, and the goals nearest done. A click on a line goes to whatever settles it, and
# one on its heading folds the list away. It only reads the game's state, and steps aside while anything is being built.

const ShelfButton = preload("res://scripts/shelf_button.gd")
const Engineering = preload("res://scripts/engineering.gd")
const Seats = preload("res://scripts/seats.gd")

const AT := Vector2(12, 106)      # under the tannoy's banner
const W := 216.0
const HEAD := 26.0
const ROW := 24.0
const GOAL := 34.0
const MOST := 4             # notices at once: the most pressing ones

var g
var folded := false
var rows: Array = []        # {text, goal, share, go, y, h}
var pressing := 0
var wait := 0.0
var over := -1


func setup(game) -> void:
	g = game
	name = "Notices"
	position = AT
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_exited.connect(func(): point(-1))


func _process(delta: float) -> void:
	if g == null or g.menu == null:
		return
	visible = not (g.autotest or g.modal_open() or g.open_panel_name() != "" or g.office.visible or g.report_panel.visible
		or g.tool != "" or g.draft.on() or (g.guide != null and g.guide.active) or (g.details.visible and g.details.dodge))
	wait -= delta
	if visible and wait <= 0.0:
		wait = 0.5
		refresh()


func refresh() -> void:
	var before: int = rows.map(func(r): return [r["text"], r["note"], r["share"]]).hash()
	rows = notices().slice(0, MOST)
	pressing = rows.size()
	var seen: Dictionary = g.career._seen      # looking must not change what the Goals page was last shown
	for goal in g.career.next_goals(g.career_stats(false), 2):
		rows.append({"text": str(goal["title"]), "note": str(goal["progress"]), "share": float(goal["fraction"]), "go": g.open_career})
	g.career._seen = seen
	var y := HEAD + 2.0
	for r in rows:
		r["y"] = y
		r["h"] = GOAL if r["share"] >= 0.0 else ROW
		y += float(r["h"])
	size = Vector2(W, HEAD if folded else y + 6.0)
	if before != rows.map(func(r): return [r["text"], r["note"], r["share"]]).hash():
		queue_redraw()


func notices() -> Array:
	var out: Array = []
	var office := func():
		g.menu.set_open("")
		g.office.toggle()
	var shut := 0
	var broken := 0
	for r in g.rooms:
		if Engineering.broken(r):
			broken += 1
		elif g.phase == g.PH_SEA and g.STAFFED.has(r.type) and r.worker == null and float(g.closed_until.get(r.type, 0.0)) <= 0.0:
			shut += 1
	if broken > 0:
		out.append(line("%d room%s out of order" % [broken, "" if broken == 1 else "s"], office))
	if shut > 0:
		out.append(line("%d room%s without a steward" % [shut, "" if shut == 1 else "s"], office))
	if g.phase == g.PH_PORT:
		if Seats.route_note(g) != "":
			out.append(line("A port is too small for her", g.open_planner))
		if g.boats_tip() != "" and not g.refit.is_maxed("lifeboats"):
			out.append(line("More beds than lifeboat seats", g.open_refit))
	var asks: int = g.rises_asked()
	if asks > 0:
		out.append(line("%d of the crew want%s a rise" % [asks, "s" if asks == 1 else ""], office))
	if g.charters.note(g) != "":
		out.append(line("A commission to answer", func(): g.charter_panel.show_offer()))
	if g.season.note(g) != "":
		out.append(line("The Gazette has sent cards", func(): g.season_panel.show_season()))
	return out


func line(text: String, go: Callable) -> Dictionary:
	return {"text": text, "note": "", "share": -1.0, "go": go}


func point(i: int) -> void:
	if i != over:
		over = i
		mouse_default_cursor_shape = Control.CURSOR_ARROW if i < 0 else Control.CURSOR_POINTING_HAND
		queue_redraw()


func row_at(p: Vector2) -> int:
	# 0 is the heading, 1 the first line under it.
	if p.y < HEAD:
		return 0
	for i in rows.size():
		if p.y >= rows[i]["y"] and p.y < rows[i]["y"] + rows[i]["h"]:
			return i + 1
	return -1


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion:
		point(row_at(e.position))
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		var i: int = row_at(e.position)
		accept_event()
		if i < 0:
			return
		g.sfx("click")
		if i == 0:
			folded = not folded
			refresh()
			queue_redraw()
		else:
			(rows[i - 1]["go"] as Callable).call()


func _draw() -> void:
	var font: Font = ThemeDB.fallback_font
	draw_style_box(ShelfButton.box(Color(ShelfButton.PANEL, 0.94), ShelfButton.GOLD, 1, 8), Rect2(Vector2.ZERO, size))
	if over == 0:
		draw_style_box(ShelfButton.box(ShelfButton.HOVER_FILL, ShelfButton.HOVER_FILL, 0, 6), Rect2(2, 2, W - 4.0, HEAD - 4.0))
	ShelfButton.triangle(self, Vector2(15, HEAD * 0.5), 4.5, folded, ShelfButton.GOLD)
	draw_string(ShelfButton.heavy(), Vector2(27, 18), "Ship's log", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, ShelfButton.CREAM)
	if pressing > 0:
		draw_style_box(ShelfButton.box(ShelfButton.CORAL, ShelfButton.CORAL, 0, 8), Rect2(W - 32.0, 5, 22, 16))
		draw_string(ShelfButton.heavy(), Vector2(W - 32.0, 17), str(pressing), HORIZONTAL_ALIGNMENT_CENTER, 22, 11, ShelfButton.PANEL)
	if folded:
		return
	for i in rows.size():
		var r: Dictionary = rows[i]
		var y: float = r["y"]
		if over == i + 1:
			draw_style_box(ShelfButton.box(ShelfButton.HOVER_FILL, ShelfButton.HOVER_FILL, 0, 4), Rect2(4, y, W - 8.0, r["h"]))
		if r["share"] < 0.0:
			draw_circle(Vector2(15, y + 12.0), 3.5, ShelfButton.CORAL)
			draw_string(font, Vector2(27, y + 16.0), r["text"], HORIZONTAL_ALIGNMENT_LEFT, W - 34.0, 12, ShelfButton.CREAM)
		else:
			var w: float = font.get_string_size(r["note"], HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
			draw_string(font, Vector2(12, y + 15.0), r["text"], HORIZONTAL_ALIGNMENT_LEFT, W - 32.0 - w, 12, ShelfButton.CREAM)
			draw_string(font, Vector2(W - 12.0 - w, y + 15.0), r["note"], HORIZONTAL_ALIGNMENT_LEFT, -1, 11, ShelfButton.OFF_TEXT)
			draw_rect(Rect2(12, y + 22.0, W - 24.0, 4), ShelfButton.FILL)
			draw_rect(Rect2(12, y + 22.0, (W - 24.0) * clampf(r["share"], 0.0, 1.0), 4), ShelfButton.MINT)
