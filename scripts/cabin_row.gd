extends RefCounted
# A row of cabins in one drag: hold Shift, press where the first one goes and pull along the passage.
#
# It lays the standard cabin of whichever kind is in the hand, side by side along the wall their doors are in, closing up
# to whatever is in the way and carrying on past it. Until the button is let go it is only a drawing: `cells` is where they
# would stand, and scripts/ship_view.gd and scripts/ship3d.gd show it with the bill. Then each is built by game.gd's own
# place_room(), so a row costs and does exactly what the same cabins do one at a time.

const ShelfButton = preload("res://scripts/shelf_button.gd")

var g
var type := ""               # the kind being laid, or "" when no row is being drawn
var from := Vector2i()       # the square the drag began on
var to := Vector2i()         # and the one it has reached
var cells: Array = []        # the top-left corner of each cabin that fits


func setup(game) -> void:
	g = game


func on() -> bool:
	return type != ""


func takes(tool: String) -> bool:
	return g.BERTHS.has(tool)


func begin(tool: String, cell: Vector2i) -> void:
	type = tool
	from = cell
	to = cell
	measure()


func cancel() -> void:
	type = ""
	cells = []


func stretch(cell: Vector2i) -> void:
	if g.is_deck(cell) and g.deck_of(cell) == g.deck_of(from) and cell != to:
		to = cell
		measure()


func measure() -> void:
	# As many as fit between the first square and the pointer, the first one starting where the drag did.
	cells = []
	var along: int = 0 if g.door % 2 == 0 else 1
	var wide: int = g.DEFS[type]["size"][along]
	var at: Vector2i = from
	var back: bool = to[along] < from[along]
	while (at[along] + wide - 1 >= to[along]) if back else (at[along] <= to[along]):
		var fits: bool = g.can_place(type, at, g.door)
		if fits:
			cells.append(at)
		at[along] += (wide if fits else 1) * (-1 if back else 1)


func cost() -> float:
	return cells.size() * float(g.DEFS[type]["cost"])


func bill() -> String:
	return "$" + ShelfButton.commas(roundi(cost()))


func title() -> String:
	return "%d %s%s" % [cells.size(), g.DEFS[type]["name"], "" if cells.size() == 1 else "s"]


func problem() -> String:
	# Why it cannot be built as it is drawn, or "".
	if not g.lux.may_build(g, type):
		return g.lux.refusal(g, type)
	if cells.is_empty():
		return g.levels.refusal(type, from, g.door)
	if cost() > g.money:
		return "%s: %s, and you are %s short" % [title(), bill(), "$" + ShelfButton.commas(ceili(cost() - g.money))]
	return ""


func lay() -> bool:
	# The button is let go: pay, and there they are.
	var no: String = problem()
	if no != "":
		g.announce_text(no + ".")
		g.sfx("error")
		cancel()
		return false
	var heard: String = g.lbl_tannoy.text
	var said: String = "%s built for %s." % [title(), bill()]
	g.undo.open_step()
	for c in cells:
		g.place_room(type, c, g.door)
	g.undo.close_step()
	if g.lbl_tannoy.text == heard:      # a goal met, or too few lifeboats, is the bigger news
		g.announce_text(said)
	cancel()
	return true


func tick() -> void:
	# Once a frame: the row is forgotten if something else is picked up or the deck is changed.
	if on() and (g.tool != type or g.view_deck != g.deck_of(from)):
		cancel()
