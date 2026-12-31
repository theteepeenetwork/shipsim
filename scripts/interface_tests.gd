extends RefCounted
# Cruise Shipulator - the self-test for the interface's layout and the ship's log (scripts/notices.gd).
#
# Run with the others by `--autotest --savetest` (scripts/selftests.gd calls run()). Every tile on the Build shelf is one size
# and on the screen; nothing that keeps a place of its own overlaps anything else that does; and the log says what is wrong,
# folds, and leaves the game exactly as it found it. One line, ending in PASS or FAIL.

const ShelfMenu = preload("res://scripts/menu_bar.gd")

var why := ""


func note(ok: bool, what: String) -> bool:
	if not ok:
		why += " [" + what + "]"
	return ok


func click(log, y: float) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = true
	e.position = Vector2(20, y)
	log._gui_input(e)


func run(g) -> void:
	var tiles := true
	var last := 0.0
	for id in g.menu.tiles:
		var b = g.menu.tiles[id]
		tiles = note(b.size == ShelfMenu.TILE and b.position.x >= last and b.position.x + b.size.x <= 1280.0, "the %s tile" % id) and tiles
		last = b.position.x + b.size.x

	var column := Rect2(1228, 0, 46, 716)
	var card := Rect2(g.details.AT, Vector2(g.details.W, 600))
	var log := Rect2(g.notices.AT, Vector2(g.notices.W, 220))
	var apart: bool = note(not card.intersects(column) and not card.intersects(log) and not log.intersects(column) and g.draft_panel.LEFT == g.details.AT.x, "cards, column and log")
	apart = note(g.guide.BOTTOM_HUD == g.menu.BAR_Y and g.menu.BAR_Y + g.menu.BAR_H == 764.0 and g.view.window_area().end.y <= g.menu.BAR_Y, "the bottom bar") and apart

	var before: String = JSON.stringify(g.save_data())
	var room = null
	g.notices.refresh()
	var quiet: int = g.notices.pressing
	var goals: int = g.notices.rows.filter(func(r): return r["share"] >= 0.0).size()
	for r in g.rooms:
		if g.Engineering.wears(r.type):
			room = r
			break
	var was: float = room.wear
	room.wear = 100.0
	g.notices.refresh()
	var says: bool = note(goals == 2 and g.notices.pressing == quiet + 1 and str(g.notices.rows[0]["text"]) == "1 room out of order", "it says %s" % str(g.notices.rows.map(func(r): return r["text"])))
	room.wear = was
	var tall: float = g.notices.size.y
	click(g.notices, 10.0)
	var folds: bool = note(g.notices.folded and g.notices.size.y == g.notices.HEAD, "folded")
	click(g.notices, 10.0)
	folds = note(not g.notices.folded and g.notices.size.y < tall, "and open again, without the room that is mended") and folds
	var still: bool = note(JSON.stringify(g.save_data()) == before, "looking changed the game")
	print("INTERFACE TEST: %s  tiles %s, apart %s, says %s, folds %s, changes nothing %s%s" % ["PASS" if tiles and apart and says and folds and still else "FAIL", tiles, apart, says, folds, still, why])
