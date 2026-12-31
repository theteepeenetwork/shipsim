extends Control
# The little brass column down the left of the sea: closer, further off, and the whole ship. Above it, once she has more
# than one deck, a button for each, closed ones dimmed, laid out like the ones in a lift: the top deck at the top.

const Ships = preload("res://scripts/ships.gd")
const UITheme = preload("res://scripts/ui_theme.gd")
const SIDE := 34.0
const GAP := 4.0

var g
var at_x := 12.0
var btns := {}


func setup(game) -> void:
	g = game
	name = "ViewButtons"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add("in", "+", "Closer (the wheel, or +)", func(): g.view.zoom_by(1.25, g.view.window_area().get_center()))
	add("out", "-", "Further off (the wheel, or -)", func(): g.view.zoom_by(0.8, g.view.window_area().get_center()))
	add("fit", "Ship", "The whole ship from outside, and back again (F). Drag with the middle button, or use the arrow keys, to look about.", func(): g.view.step_back())
	btns["fit"].toggle_mode = true
	light(btns["fit"])


func deck_buttons() -> void:
	for d in 5:
		if not btns.has("deck%d" % d):
			add("deck%d" % d, str(d + 1), "%s (Page Up, Page Down)" % g.deck_name(d), func(): g.show_deck(d))
			btns["deck%d" % d].toggle_mode = true
			light(btns["deck%d" % d])
		var b: Button = btns["deck%d" % d]
		b.visible = d < g.most_decks()
		b.set_pressed_no_signal(d == g.view_deck and not g.outside)
		b.modulate = Color.WHITE if d < g.decks else Color(0.62, 0.68, 0.76)      # dimmed, not faded: they have to read over a bright quay
		b.tooltip_text = "%s%s (Page Up, Page Down)" % [g.deck_name(d), "" if d < g.decks else ", closed: %s to open" % g.cash(Ships.deck_cost(d))]


func light(b: Button) -> void:
	# Brass while it is the one pressed in.
	var lit: StyleBoxFlat = b.get_theme_stylebox("normal").duplicate()
	lit.bg_color = UITheme.BRASS
	for st in ["pressed", "hover_pressed"]:
		b.add_theme_stylebox_override(st, lit)
		b.add_theme_color_override("font_%s_color" % st, UITheme.INK)


func add(id: String, text: String, tip: String, cb: Callable) -> void:
	var b := Button.new()
	b.text = text
	b.tooltip_text = tip
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 11 if text.length() > 2 else 20)
	b.theme = UITheme.build()
	for st in ["normal", "hover", "pressed", "disabled"]:
		var box: StyleBox = b.get_theme_stylebox(st).duplicate()
		for m in ["left", "right", "top", "bottom"]:
			box.set("content_margin_" + m, 0.0)
		if box is StyleBoxFlat:
			box.bg_color = Color("1d3a55") if st != "hover" else Color("2c5478")
		b.add_theme_stylebox_override(st, box)
	b.pressed.connect(cb)
	add_child(b)
	btns[id] = b


func _process(_d: float) -> void:
	if g == null or g.menu == null:
		return
	visible = not g.modal_open() and g.open_panel_name() == ""
	btns["fit"].set_pressed_no_signal(g.outside)
	btns["out"].disabled = g.view.whole
	var x: float = 12.0
	if g.details.visible and g.details.position.x < 640.0:      # the card has hopped over to this side
		x += g.details.position.x + g.details.size.x
	var y: float = g.view.window_area().end.y - (SIDE + GAP) * 3
	deck_buttons()
	for d in g.most_decks():
		btns["deck%d" % d].position = Vector2(x, y - 12.0 - (SIDE + GAP) * (d + 1))
		btns["deck%d" % d].size = Vector2(SIDE, SIDE)
	for id in ["in", "out", "fit"]:
		btns[id].position = Vector2(x, y)
		btns[id].size = Vector2(SIDE, SIDE)
		y += SIDE + GAP
