extends "res://scripts/furniture_tests.gd"
# Cruise Shipulator - the self-test for laying a row of cabins in one drag (scripts/cabin_row.gd), for taking back what was
# just built (scripts/undo.gd), and for what the forecast sets aside when the cabins are not all of one kind.
#
# Run with the others by `--autotest --savetest` (scripts/selftests.gd calls run()). One line for each subject, ending in PASS or FAIL.

const Forecast = preload("res://scripts/forecast.gd")


func run(game) -> void:
	g = game
	g.phase = g.PH_PORT
	g.save_game(96)
	rows()
	taking_back()
	refunds()
	g.load_game(96)
	SaveGame.remove(96)


func pull(from: Vector2i, to: Vector2i, late: bool = false, let_go: bool = true) -> void:
	# A drag with Shift held, or with Shift coming down after the button.
	g.view.look(0.1)
	for i in 7:
		var e: InputEventMouse = InputEventMouseButton.new() if i == 0 or i == 6 else InputEventMouseMotion.new()
		e.shift_pressed = i > 0 or not late
		e.button_mask = MOUSE_BUTTON_MASK_LEFT if i < 6 else 0
		e.position = g.view.iso.to_view(g.centre(from).lerp(g.centre(to), clampf((i - 1) / 4.0, 0.0, 1.0)))
		if e is InputEventMouseButton:
			e.button_index = MOUSE_BUTTON_LEFT
			e.pressed = i == 0
		if i < 6 or let_go:
			g._unhandled_input(e)


func key(code: int, ctrl: bool = false) -> void:
	var e := InputEventKey.new()
	e.keycode = code
	e.pressed = true
	e.ctrl_pressed = ctrl and OS.get_name() != "macOS"
	e.meta_pressed = ctrl and OS.get_name() == "macOS"
	g._unhandled_input(e)


func lefts() -> Array:
	return g.rooms.map(func(r): return r.rect.position.x)


func rows() -> void:
	empty_ship(1, 0)
	g.door = 0
	g.tool = "cabins"
	var cash: float = g.money
	var each: float = g.DEFS["cabins"]["cost"]
	pull(Vector2i(17, 0), Vector2i(27, 0), false, false)
	note(g.cabin_row.cells.size() == 4 and g.cabin_row.cost() == 4 * each and g.rooms.is_empty() and g.money == cash, "four drawn, and nothing paid")
	key(KEY_ESCAPE)
	note(not g.cabin_row.on() and g.tool == "cabins" and g.rooms.is_empty(), "Escape forgets it and keeps the tool")
	pull(Vector2i(17, 0), Vector2i(27, 0))
	note(lefts() == [17, 20, 23, 26] and g.money <= cash - 4 * each + 5000.0 and not g.cabin_row.on() and not g.draft.on() and g.tool == "cabins", "four built, side by side: %s" % str(lefts()))
	for r in g.rooms:
		note(r.kit.is_empty() and r.cap == 4 and not g.find_path(g.GANGWAY + Vector2i(1, 0), r.entry).is_empty(), "each a standard one with a way to its door")
	empty_ship(1, 0)
	g.place_room("cabins", Vector2i(21, 0), 0, true)
	pull(Vector2i(28, 0), Vector2i(17, 0), true)      # leftwards, Shift after the button, and a cabin already in the way
	note(lefts() == [21, 28, 25, 18] or lefts() == [21, 28, 25, 18, 15], "it closes up to what is in the way: %s" % str(lefts()))
	empty_ship(1, 0)
	g.money = each * 2.5
	pull(Vector2i(17, 0), Vector2i(27, 0))
	note(g.rooms.is_empty() and g.money == each * 2.5 and g.lbl_tannoy.text.contains("short"), "a row she cannot pay for is not begun: %s" % g.lbl_tannoy.text)
	g.money = 1e6
	g.door = 2
	pull(Vector2i(17, 0), Vector2i(27, 0))
	note(g.rooms.is_empty() and g.lbl_tannoy.text.contains("passage side"), "nor one with its back to the passage: %s" % g.lbl_tannoy.text)
	g.door = 1
	g.tool = "inside"
	pull(Vector2i(20, 3), Vector2i(20, 8))      # with the door in an end wall the row runs the other way
	note(g.rooms.size() == 2 and g.rooms[0].rect.position == Vector2i(20, 3) and g.rooms[1].rect.position == Vector2i(20, 6), "Inside Cabins, one behind the other")
	empty_ship(1, 0)
	g.door = 0
	g.tool = "buffet"
	pull(Vector2i(18, 5), Vector2i(23, 9))
	note(not g.cabin_row.on() and g.draft.stage == "door", "Shift means nothing with any other room in the hand (%s %s: %s)" % [g.draft.stage, g.draft.rect, g.lbl_tannoy.text])
	g.draft.cancel()
	empty_ship(1, 0)
	g.tool = "cabins"
	drag(Vector2i(17, 0), Vector2i(21, 1))
	note(g.draft.stage == "door" and g.rooms.is_empty(), "and without it a cabin is still the player's own shape")
	g.draft.cancel()
	g.tool = "cabins"
	pull(Vector2i(17, 0), Vector2i(17, 0))
	note(lefts() == [17], "a click with Shift is one cabin")
	verdict("ROWS", "by the mouse, both ways")


func taking_back() -> void:
	empty_ship(1, 0)
	g.undo.forget()
	g.door = 0
	g.tool = "cabins"
	pull(Vector2i(17, 0), Vector2i(27, 0))      # whatever goals these meet are met now
	empty_ship(1, 0)
	for x in range(17, 26):
		g.carpets[Vector2i(x, 1)] = true
	var before: String = JSON.stringify(g.save_data())
	g.tool = "cabins"
	pull(Vector2i(17, 0), Vector2i(27, 0))
	note(g.rooms.size() == 4 and g.carpets.is_empty() and g.undo.refusal() == "" and g.undo.title(g.undo.last()) == "4 Ocean View Cabins", "a row, over some corridor")
	key(KEY_Z, true)
	note(JSON.stringify(g.save_data()) == before, "all of it comes back, to the dollar, corridor and all")
	note(not g.undo.go() and g.lbl_tannoy.text.contains("There is nothing to undo."), "and only once: %s" % g.lbl_tannoy.text)
	var one = g.place_room("cabins", Vector2i(17, 0), 0)
	g.place_room("toilet", Vector2i(20, 4), 0)
	g.demolish(one)
	note(g.undo.go() and g.rooms.is_empty() and not g.undo.go(), "what was bulldozed is not paid for twice")
	one = g.place_room("cabins", Vector2i(17, 0), 0)
	g.refurnish(one, Furniture.recipe("cabins"), 0, 1)
	note(not g.undo.go() and g.rooms.size() == 1, "nor what was rearranged")
	g.place_room("cabins", Vector2i(20, 0), 0)
	g.undo.steps[-1]["goal"] = true
	note(not g.undo.go() and g.rooms.size() == 2 and g.lbl_tannoy.text.contains("Head office has paid"), "nor what won a bonus: %s" % g.lbl_tannoy.text)
	g.undo.forget()
	g.phase = g.PH_SEA
	g.place_room("toilet", Vector2i(20, 4), 0)
	note(not g.undo.go() and g.rooms.size() == 3, "nor anything at sea")
	g.phase = g.PH_PORT
	note(g.undo.last().is_empty(), "nor when she is home again")
	verdict("UNDO", "all the money, and the corridor under it")


func refunds() -> void:
	# What the forecast sets aside for the furious is a share of what these passengers will have paid, whatever cabins they are in.
	var got: Array = []
	for mix in [["cabins"], ["balcony"], ["inside"], ["cabins", "balcony", "inside"]]:
		empty_ship(3, 1)
		g.reputation = 100.0
		g.demand = 1.0
		for i in mix.size():
			g.place_room(mix[i], Vector2i(20 + i * 4, 3 if mix[i] == "inside" else 0), 0, true)
		var fc: Dictionary = g.forecast()
		var paid: float = (int(fc["pax"]) + Cabins.extra(Cabins.sold(g, int(fc["pax"])), Forecast.couples(g, int(fc["pax"])))) * g.quote_ticket()      # couples pay more for a balcony than a family does
		note(int(fc["pax"]) > 0 and is_equal_approx(float(fc["refunds"]), float(fc["furious"]) / float(fc["pax"]) * paid * 0.5), "%s: $%.2f set aside for fares of $%.2f" % [str(mix), float(fc["refunds"]), paid])
		got.append(roundi(float(fc["refunds"])))
	verdict("REFUNDS", str(got))
