extends Control
# Cruise Shipulator - the Fleet on the desk: every ship you own, what the captains made, a button to take command of one, and
# the yard's price for another of each class. Built in code. The rules are in scripts/fleet.gd.

const Ships = preload("res://scripts/ships.gd")
const Ports = preload("res://scripts/ports.gd")
const UITheme = preload("res://scripts/ui_theme.gd")

const SCREEN := Vector2(1280, 764)
const CARD_W := 940.0
const TEXT_W := CARD_W - 48.0
const SLIP_W := (TEXT_W - 28.0) / 3.0

var g = null
var card: PanelContainer
var lbl_title: Label
var lbl_intro: Label
var col_ships: VBoxContainer
var row_yard: HBoxContainer
var btn_close: Button
var commands: Array = []        # the Take command buttons, in the order of the fleet
var buys: Array = []            # and the Buy buttons, small to large
var asking := -1                # the class whose Buy has been pressed once


func _init() -> void:
	size = SCREEN
	mouse_filter = Control.MOUSE_FILTER_STOP
	theme = UITheme.build()
	visible = false
	_build()


func show_fleet() -> void:
	asking = -1
	visible = true
	refresh()


func close() -> void:
	visible = false


func refresh() -> void:
	var f = g.fleet
	for box in [col_ships, row_yard]:
		for child in box.get_children():
			box.remove_child(child)
			child.queue_free()
	commands = []
	buys = []
	lbl_title.text = "The Fleet"
	lbl_intro.text = "You sail one ship. The others sail the same days under a captain, with the rooms, crew, prices and route you left them, and he keeps a tenth. Funds: %s." % g.cash(g.money)
	for i in f.ships.size():
		_ship(i)
	for hull in Ships.SHIPS.size():
		_offer(hull)
	card.reset_size()


static func route_words(stops: Array) -> String:
	return "to nowhere in particular" if stops.is_empty() else "to " + ", ".join(PackedStringArray(stops.map(func(s): return str(Ports.get_port(str(s)).get("name", s)))))


func _ship(i: int) -> void:
	var f = g.fleet
	var she: Dictionary = f.ships[i]
	var here: bool = i == f.at
	var blob: Dictionary = she["blob"]
	var facts: Dictionary = f.facts(g) if here else blob.get("facts", {"beds": 0, "crew": 0})
	var slip := PanelContainer.new()
	slip.add_theme_stylebox_override("panel", UITheme.paper())
	slip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col_ships.add_child(slip)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	slip.add_child(row)
	var words := VBoxContainer.new()
	words.add_theme_constant_override("separation", 1)
	row.add_child(words)
	var w: float = TEXT_W - 210.0
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 0)
	words.add_child(top)
	_label(top, 17, UITheme.INK, w * 0.56).text = "%s, %s" % [she["name"], str(Ships.get_ship(int(she["class"]))["size"]) + (", old hull" if facts.get("old", false) else "")]
	var figures := _label(top, 13, UITheme.INK.lightened(0.25), w * 0.44)
	figures.text = "%d beds, %d crew, reputation %d%%" % [int(facts["beds"]), int(facts["crew"]), int(g.reputation if here else float(blob["reputation"]))]
	figures.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	figures.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var line := _label(words, 13, UITheme.SEA, w)
	line.autowrap_mode = TextServer.AUTOWRAP_OFF      # a long route runs out of room, not the desk
	line.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var route: String = route_words(g.stops if here else blob["stops"])
	var last: Dictionary = she["last"]
	var next: Dictionary = {} if here else f.expect(she)
	var sailed: bool = not last.is_empty() and str(last["why"]) == "" and int(last["pax"]) > 0
	var took := ""
	if sailed:
		took = "Last cruise: %s, %d aboard, rated %d%%. %s" % [g.cash(float(last["made"])), int(last["pax"]), int(last["rating"]), str(last["note"]) if str(last["note"]) != "" else "%s in all." % g.cash(float(she["earned"]))]
	if here:
		line.text = "You are aboard, bound %s. %s" % [route, took]
	elif str(next["why"]) != "":
		line.text = "In port: %s." % str(next["why"])
		line.add_theme_color_override("font_color", UITheme.RED)
	elif not sailed:
		line.text = "Ready to sail %s: about %s a day." % [route, g.cash(float(next["net"]) * (1.0 - f.CUT) / float(next["days"]))]
	else:
		line.text = "%s Sails %s." % [took, route]
	var lock: String = f.command_lock(g, i)
	var b := _button(row, "Take command" if lock == "" else lock, 180.0, _command.bind(i))
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.disabled = lock != ""
	commands.append(b)


func _offer(hull: int) -> void:
	var f = g.fleet
	var she: Dictionary = Ships.get_ship(hull)
	var slip := PanelContainer.new()
	var box: StyleBoxFlat = UITheme.row().duplicate()
	box.content_margin_left = 12
	box.content_margin_right = 12
	box.content_margin_top = 8
	box.content_margin_bottom = 10
	slip.add_theme_stylebox_override("panel", box)
	slip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row_yard.add_child(slip)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 3)
	slip.add_child(col)
	_label(col, 17, UITheme.BRASS, SLIP_W - 24.0).text = "A %s ship, %s" % [she["size"], g.cash(f.PRICES[hull])]
	_label(col, 13, UITheme.CREAM, SLIP_W - 24.0).text = "%d decks, %d squares by %d to build on, lifeboats for up to %d. She comes bare: allow about %s to fit her out." % [she["decks"], Ships.cols(hull, g.new_hulls), she["hull"][0] if g.new_hulls else 14, int(g.refit.value_at("lifeboats", int(she["boats"]))), g.cash(f.FIT_OUT)]
	var lock: String = f.why_not(g, hull)
	var b := _button(col, lock if lock != "" else ("Really buy her?" if asking == hull else "Buy"), SLIP_W - 24.0, _buy.bind(hull))
	b.disabled = lock != ""
	buys.append(b)


func _buy(hull: int) -> void:
	if asking != hull:
		asking = hull
		refresh()
		return
	asking = -1
	var i: int = g.fleet.buy(g, hull)
	if i >= 0:
		g.sfx("spend")
		g.announce_text("%s is yours, and lies empty at the quay. Take command from the Fleet to fit her out." % g.fleet.ships[i]["name"])
		g.career_check()
	refresh()


func _command(i: int) -> void:
	if g.fleet.command(g, i):
		visible = false


func _label(parent: Control, fs: int, colour: Color, w: float = TEXT_W) -> Label:
	var l := Label.new()
	l.custom_minimum_size = Vector2(w, 0)
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", colour)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l


func _button(parent: Control, text: String, w: float, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(w, 32)
	b.add_theme_font_size_override("font_size", 15)
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(cb)
	parent.add_child(b)
	return b


func _build() -> void:
	var dim := ColorRect.new()
	dim.color = Color(UITheme.INK, 0.72)
	dim.size = SCREEN
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	var centre := CenterContainer.new()
	centre.size = SCREEN
	centre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(centre)
	card = PanelContainer.new()
	card.custom_minimum_size = Vector2(CARD_W, 0)
	var sb := UITheme.panel_box()
	sb.shadow_size = 14
	sb.content_margin_left = 24
	sb.content_margin_right = 24
	sb.content_margin_top = 14
	sb.content_margin_bottom = 14
	card.add_theme_stylebox_override("panel", sb)
	centre.add_child(card)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	card.add_child(col)
	lbl_title = _label(col, 26, UITheme.BRASS)
	UITheme.heading(lbl_title, 26)
	lbl_intro = _label(col, 14, UITheme.CREAM)
	col_ships = VBoxContainer.new()
	col_ships.add_theme_constant_override("separation", 5)
	col.add_child(col_ships)
	row_yard = HBoxContainer.new()
	row_yard.add_theme_constant_override("separation", 14)
	col.add_child(row_yard)
	btn_close = _button(col, "Close", 160.0, close)
	btn_close.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	UITheme.quiet(btn_close)
