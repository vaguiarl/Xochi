extends Control
## The race reads the clock and the current order from the course. Opening a
## menu or losing a boat never advances either one from the interface.
const BODY := preload("res://assets/body.ttf")
const TITLE := preload("res://assets/title.ttf")
const INK := Color("103638f2")
const IVORY := Color("fff4df")
const SAGE := Color("c1d1c1")
const MARIGOLD := Color("ffcf76")
const ROSE := Color("ffacbc")

class FlowerMark extends Control:
	var petals := MARIGOLD

	func _draw() -> void:
		var center := Vector2(size.x * .5, size.y * .5 - 2)
		for i in 7:
			var tip := Vector2.UP.rotated(TAU * i / 7.0) * 9.0
			draw_circle(center + tip, 6.5, petals, true, -1, true)
		draw_circle(center, 5.0, Color("76512c"), true, -1, true)
		draw_circle(center - Vector2(1,1), 2.5, Color("fff2b1"), true, -1, true)

var level
var strip := PanelContainer.new()
var guide := PanelContainer.new()
var mark := FlowerMark.new()
var remaining: Label
var delivered: Label
var instruction: Label
var order: Label
var last_leg := -1
var last_tenth := -1
var last_passed := false
var last_ferry_cue: StringName
var body_font := FontVariation.new()
var title_font := FontVariation.new()

func _init() -> void:
	var weight := TextServerManager.get_primary_interface().name_to_tag("wght")
	body_font.base_font = BODY
	body_font.variation_opentype = {weight: 570}
	title_font.base_font = TITLE
	title_font.variation_opentype = {weight: 560}

func _panel(parent: Control, border: Color, margin_x: float, margin_y: float) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = INK
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(16)
	style.content_margin_left = margin_x
	style.content_margin_right = margin_x
	style.content_margin_top = margin_y
	style.content_margin_bottom = margin_y
	parent.add_theme_stylebox_override("panel", style)
	parent.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(parent)

func _label(parent: Control, caption: String, px: int, tint: Color) -> Label:
	var label := Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.text = caption
	label.add_theme_font_override("font", body_font)
	label.add_theme_font_size_override("font_size", px)
	label.add_theme_color_override("font_color", tint)
	parent.add_child(label)
	return label

func _column(row: Control, width: float) -> VBoxContainer:
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.custom_minimum_size.x = width
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", -5)
	row.add_child(column)
	return column

func _divider(row: Control) -> void:
	var line := ColorRect.new()
	line.color = Color("c6bb895b")
	line.custom_minimum_size = Vector2(1, 42)
	line.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(line)

func build(game) -> void:
	level = game
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_panel(strip, Color("dcc28aaf"), 20, 9)
	strip.name = "RaceStrip"
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 16)
	strip.add_child(row)
	var clock_column := _column(row, 96)
	_label(clock_column, level.words("TIME LEFT", "QUEDAN"), 18, SAGE)
	remaining = _label(clock_column, "", 34, IVORY)
	remaining.name = "TimeRemaining"
	_divider(row)
	var count_column := _column(row, 112)
	_label(count_column, level.words("DELIVERIES", "ENTREGAS"), 18, SAGE)
	delivered = _label(count_column, "", 34, IVORY)
	delivered.name = "Deliveries"
	_divider(row)
	mark.custom_minimum_size.x = 32
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(mark)
	var target := _column(row, 300)
	order = _label(target, "", 18, MARIGOLD)
	instruction = _label(target, "", 30, IVORY)
	instruction.name = "RaceObjective"

	_panel(guide, Color("aec4a68c"), 18, 8)
	guide.name = "StartGuide"
	var tips := [
		level.words("Push up to start the clock. Steer toward a boat.\nTap Salta again in the air for a double jump.",
				"Empuja hacia arriba para iniciar el reloj. Apunta al barco.\nToca Salta en el aire para dar un doble salto."),
		level.words("Mercado flotante\nRide La Fiesta to the flower buoy before you jump.",
				"Mercado flotante\nEspera en La Fiesta hasta la boya de flores para saltar."),
		level.words("Noche de faroles\nFind the dahlias on Amor’s roof. Jump again near the top of your arc.",
				"Noche de faroles\nBusca las dalias en el techo de Amor. Salta de nuevo en el punto más alto.")
	]
	var help := _label(guide, tips[level.delivery_index], 23, IVORY)
	help.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	refresh()

func place(start: Vector2, safe: Rect2) -> void:
	strip.position = start
	guide.size = guide.get_combined_minimum_size()
	guide.position = Vector2(safe.get_center().x - guide.size.x * .5, safe.end.y - 24 - guide.size.y)

func _passed_target(leg: int) -> bool:
	var x: float = level.player.position.x
	match leg:
		0, 2:
			var boat = level.boats[level.delivery_boat_ids[leg >> 1]]
			return x > boat.position.x + boat.width * .5
		1: return x > level.delivery_counters[0].end.x
		3: return x > level.delivery_counters[1].end.x
	return false

func refresh() -> void:
	var tenths := maxi(0, ceili((level.delivery_limit - level.delivery_elapsed) * 10.0 - 0.00001))
	if tenths != last_tenth:
		last_tenth = tenths
		remaining.text = "%.1f s" % (tenths * .1)
		remaining.add_theme_color_override("font_color", ROSE if tenths <= 50 else IVORY)
	guide.visible = not level.delivery_started or (level.delivery_elapsed < 2.0 and level.delivery_leg == 0)
	var leg: int = level.delivery_leg
	var passed := _passed_target(leg)
	var cue: StringName = level.ferry_cue()
	if leg == last_leg and passed == last_passed and cue == last_ferry_cue: return
	last_ferry_cue = cue
	last_leg = leg
	last_passed = passed
	delivered.text = "%d / 2" % (mini(leg, 4) >> 1)
	var hue := MARIGOLD if leg < 2 else ROSE
	order.add_theme_color_override("font_color", hue)
	mark.petals = hue
	mark.queue_redraw()
	match leg:
		0, 2:
			var id: String = level.delivery_boat_ids[leg >> 1]
			var boat_name: String = level.boats[id].display_name
			order.text = level.words("PICK UP  ·  MARIGOLDS", "RECOGE  ·  CEMPASÚCHIL") if leg == 0 else level.words("PICK UP  ·  DAHLIAS", "RECOGE  ·  DALIAS")
			instruction.text = level.words("Board %s", "Sube a %s") % boat_name
			if id in level.roof_pickups:
				instruction.text = level.words("Land on %s’s roof", "Sube al techo de %s") % boat_name
		1:
			order.text = level.words("MARIGOLDS  ·  MIDDLE QUAY", "CEMPASÚCHIL  ·  MUELLE CENTRAL")
			instruction.text = level.words("Fill the florist’s basket", "Llena la canasta de la florista")
		3:
			order.text = level.words("DAHLIAS  ·  FAR QUAY", "DALIAS  ·  ÚLTIMO MUELLE")
			instruction.text = level.words("Fill the fiesta basket", "Llena la canasta de la fiesta")
			if level.delivery_index == 1:
				instruction.text = level.words("Find the market dancers", "Busca a los bailarines")
			elif level.delivery_index == 2:
				instruction.text = level.words("Reach the lantern terrace", "Llega a la terraza de los faroles")
		4:
			order.text = level.words("DELIVERED", "ENTREGADAS")
			instruction.text = level.words("Both bouquets", "Las dos flores")
	match cue:
		&"bow": instruction.text = level.words("Move to La Fiesta’s bow", "Ve a la proa de La Fiesta")
		&"wait": instruction.text = level.words("Ride to the flower buoy", "Espera a la boya de flores")
		&"jump": instruction.text = level.words("Double-jump to El Sol!", "¡Doble salto a El Sol!")
		&"lantern_wait": instruction.text = level.words("Ride toward the terrace", "Espera a acercarte a la terraza")
		&"lantern_jump": instruction.text = level.words("Jump to the lanterns!", "¡Salta hacia los faroles!")
	if passed:
		if leg % 2 == 0:
			var target_name: String = level.boats[level.delivery_boat_ids[leg >> 1]].display_name
			instruction.text = level.words("Pull down toward %s", "Palanca abajo hacia %s") % target_name
		else:
			instruction.text = level.words("Pull down toward the basket", "Palanca abajo hacia la canasta")
