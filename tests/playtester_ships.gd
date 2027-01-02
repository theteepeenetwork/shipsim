extends "res://tests/playtester_advice.gd"
# Cruise Shipulator - decks and ships, bought and used with real clicks.
#
# Run in a real window:   godot --path . -- --playtest=ships --career --silent
#
# It starts on the small ship of a new career with a full purse. It is refused a Pool indoors and builds one in the open,
# is offered no ship in Dry Dock and three in the Fleet, adds the decks from View and joins them with Stairs, goes up and down
# by the numbers down the side and by the keys, zooms in and still hits the right room, buys the medium ship, takes command of
# her, and comes back to find the first as she was left.
# Screenshots go to ships_NN_name.png in the project folder (git ignores them).

const Ships = preload("res://scripts/ships.gd")
const Berths = preload("res://scripts/berths.gd")

const SHIP_STEPS := {
	1: "The Pool goes outside only, and the ghost says so",
	2: "Dry Dock sells no ship, and the Fleet three",
	3: "Two more decks, and Stairs to each",
	4: "Up and down: the numbers, the keys, and a click on every deck",
	5: "A second ship, command of her, and back again",
}


func _ready() -> void:
	steps = SHIP_STEPS
	tag = "SHIPS"
	stem = "ships"
	run()


func run() -> void:
	Input.warp_mouse(Vector2(640.0, 400.0))
	await sleep(1.5)
	step = 1
	if not check(g.phase == g.PH_PORT and g.decks == 1 and g.refit.level("hull") == 0, "started in port on the small ship, %d deck" % g.decks):
		finish()
		return
	g.money = 90000.0
	faked("the purse holds $90,000 (g.money)")
	await frames(4)
	await pool()
	await refused()
	await two_decks()
	await up_and_down()
	await next_ship()
	finish()


func view_buttons():
	return g.menu.get_parent().get_node("ViewButtons")


func in_hand(tile: String) -> void:
	if g.menu.open != "build":
		await click_ctrl(g.menu.btn["build"], "Build on the bottom bar")
		await sleep(0.3)
	await click_ctrl(g.menu.tiles[tile], "the %s tile" % tile)
	await sleep(0.3)
	check(g.tool == tile, "the %s is in hand" % tile)


func pool() -> void:
	begin(1)
	await in_hand("pool")
	var inside := far_spot("theatre", -1.0)
	await point_at(tile_px(inside))
	await sleep(0.3)
	check(g.levels.refusal("pool", g.hover, g.door) == "Pools need open sky", "indoors the ghost says \"%s\"" % g.levels.refusal("pool", g.hover, g.door))
	await shot("pool_refused")
	var n: int = g.count_rooms("pool")
	await click_at(tile_px(inside), "the deck indoors, to try")
	await sleep(0.3)
	check(g.count_rooms("pool") == n, "no Pool stands indoors")
	await place("the Pool", far_spot("pool", 1.0))
	check(g.count_rooms("pool") == n + 1, "a Pool stands in the open")
	await shot("pool")
	await drop_tool()
	await shut_shelf()


func open_dock() -> void:
	await open_shelf()
	await click_ctrl(g.menu.cruise["dock"], "Dry Dock")
	await sleep(0.4)
	check(g.refit_panel.visible, "the Dry Dock opens")


func refused() -> void:
	begin(2)
	await open_dock()
	check(not g.refit_panel.rows.has("hull"), "no ship among the refits")
	await shot("dock")
	await shut_dock()
	await open_fleet()
	check(g.fleet_panel.buys.size() == 3 and g.fleet_panel.commands[0].disabled, "three on offer, and you are aboard the only one")
	await shot("fleet")
	await click_ctrl(g.fleet_panel.btn_close, "Close")
	await sleep(0.3)
	check(not g.fleet_panel.visible, "the Fleet closes")
	await shut_shelf()


func open_fleet() -> void:
	await open_shelf()
	await click_ctrl(g.menu.cruise["fleet"], "Fleet")
	await sleep(0.4)
	check(g.fleet_panel.visible, "the Fleet opens")


func two_decks() -> void:
	begin(3)
	for d in [1, 2]:
		await click_ctrl(g.menu.btn["view"], "View")
		await sleep(0.3)
		var money: float = g.money
		var price: float = g.deck_price()
		await click_ctrl(g.menu.viewb["deck"], "Open deck")
		await sleep(0.3)
		await click_ctrl(g.menu.viewb["deck"], "Open deck again, as the tannoy asks")
		await sleep(0.5)
		check(g.decks == d + 1 and g.view_deck == d and is_equal_approx(g.money, money - price), "%d decks, looking at the new one, for $%d" % [g.decks, int(price)])
		await shut_shelf()
		await shot("deck_%d" % (d + 1))
		g.show_deck(d - 1)
		faked("the deck below is brought back into view (show_deck)")
		await in_hand("stairs")
		await place("the Stairs", Berths.stair_spot(g, "stairs", d - 1))
		await drop_tool()
		await shut_shelf()
		check(g.levels.reached(d), "there is a way up")


func up_and_down() -> void:
	begin(4)
	for d in [2, 0, 1]:
		await click_ctrl(view_buttons().btns["deck%d" % d], "%d in the column of decks" % (d + 1))
		await sleep(0.4)
		check(g.view_deck == d, "that shows deck %d" % (d + 1))
		if d > 0:
			await in_hand("cabins")
			var n: int = g.total_beds()
			await place("an Ocean View Cabin", open_spot("cabins"))
			check(g.total_beds() == n + 4 and g.deck_of(g.rooms[-1].rect.position) == d, "an Ocean View Cabin stands on deck %d" % (d + 1))
			await drop_tool()
			await shut_shelf()
			await click_room(g.rooms[-1], "the Ocean View Cabin on deck %d" % (d + 1))
			await close_details()
	for k in [[KEY_PAGEUP, 2], [KEY_PAGEDOWN, 1], [KEY_PAGEDOWN, 0]]:
		for down in [true, false]:
			var e := InputEventKey.new()
			e.keycode = k[0]
			e.pressed = down
			Input.parse_input_event(e)
		await sleep(0.3)
		check(g.view_deck == k[1], "%s shows deck %d" % [OS.get_keycode_string(k[0]), int(k[1]) + 1])
	var at: Vector2 = tile_px(Vector2i(16, 10))
	for i in 5:
		var w := InputEventMouseButton.new()
		w.button_index = MOUSE_BUTTON_WHEEL_UP
		w.pressed = true
		w.position = at
		w.global_position = at
		Input.parse_input_event(w)
		await frames(3)
	await sleep(0.6)
	await shot("zoomed_in")
	var hit := 0
	for r in g.rooms:
		var p: Vector2 = quiet_spot(r)
		if g.deck_of(r.rect.position) == 0 and p.x > 120.0 and p.x < 900.0 and p.y > 140.0 and p.y < 640.0 and hit < 3:
			hit += 1
			await click_room(r, "the %s, zoomed in" % r.type)
			await close_details()
	check(hit > 0, "%d rooms clicked while zoomed in" % hit)


func next_ship() -> void:
	begin(5)
	var rooms: int = g.rooms.size()
	var crew: int = g.crew.size()
	var money: float = g.money
	await open_fleet()
	await click_ctrl(g.fleet_panel.buys[1], "Buy, on the medium ship")
	await sleep(0.3)
	check(g.fleet.ships.size() == 1, "once only asks")
	await click_ctrl(g.fleet_panel.buys[1], "Really buy her?")
	await sleep(0.4)
	check(g.fleet.ships.size() == 2 and is_equal_approx(g.money, money - g.fleet.PRICES[1]), "two ships, for $%d" % int(money - g.money))
	await shot("bought")
	await click_ctrl(g.fleet_panel.commands[1], "Take command")
	await sleep(1.0)
	await shot("launch")
	check(g.hull_w == int(Ships.get_ship(1)["cols"]) and g.rooms.is_empty() and g.crew.is_empty() and g.decks == 1 and not g.fleet_panel.visible, "she is the %s, %d squares long and bare" % [g.fleet.title(), g.hull_w])
	check(g.tannoy.text.begins_with("I name this ship"), "the tannoy says \"%s\"" % g.tannoy.text)
	await sleep(5.0)
	await shot("medium_ship")
	await shut_shelf()
	await in_hand("cabins")
	await place("an Ocean View Cabin", open_spot("cabins"))
	check(g.total_beds() == 4, "her first cabin")
	await drop_tool()
	await shut_shelf()
	await open_fleet()
	await click_ctrl(g.fleet_panel.commands[0], "Take command, of the first")
	await sleep(0.6)
	check(g.rooms.size() == rooms and g.crew.size() == crew and g.decks == 3, "%d rooms, %d crew and 3 decks, as she was left" % [g.rooms.size(), g.crew.size()])
	await shot("back_again")
