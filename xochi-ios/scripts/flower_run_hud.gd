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
var guide_caption: Label
var opening_tip := ""
var route_tip := ""
var contact_tip := ""
var contact_tip_until := -1.0
var guide_anchor := Vector2.ZERO
var last_camera_leg := -1
var turn_tip_until := 0.0
var last_passed := false
var last_ferry_cue: StringName
var body_font := FontVariation.new()
var title_font := FontVariation.new()

func _init() -> void:
	var weight := TextServerManager.get_primary_interface().name_to_tag("wght")
	body_font.base_font = BODY
	# Both turn arrows live in the bundled title face. Use its glyphs when
	# the guide changes direction without asking iOS for another font.
	body_font.fallbacks = [TITLE]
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
	var clock_title: String = level.words("TIME", "TIEMPO") if level.auto_run else level.words("TIME LEFT", "QUEDAN")
	_label(clock_column, clock_title, 18, SAGE)
	remaining = _label(clock_column, "", 34, IVORY)
	remaining.name = "TimeRemaining"
	_divider(row)
	if not level.auto_run:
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
	guide_caption = _label(guide, "", 23, IVORY)
	guide_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	refresh_control_tip()
	refresh()

func refresh_control_tip() -> void:
	var first_tip: String
	if level.campaign.button_controls:
		first_tip = level.words("Steer toward La Fiesta, up and left. Xochi hops aboard.\nTap Salta for a higher jump. Tap again in the air.",
				"Guía a Xochi hacia La Fiesta, arriba a la izquierda. Ella sube de un salto.\nToca Salta para ir más alto. Toca otra vez en el aire.")
	else:
		first_tip = level.words("Drag up-left to board La Fiesta.\nFlick up to jump. Flick again in the air.",
				"Arrastra en diagonal arriba a la izquierda para subir a La Fiesta.\nDesliza rápido hacia arriba para saltar. Repite en el aire.")
	if not level.player.canal_controls:
		if level.campaign.button_controls:
			first_tip = level.words("Move right to board La Fiesta.", "Ve a la derecha para subir a La Fiesta.")
		else:
			first_tip = level.words("Swipe right and hold to board La Fiesta.", "Desliza a la derecha y mantén para subir a La Fiesta.")
	if level.player.autorun_enabled:
		first_tip = level.words("Steer left to La Fiesta. Pull down to brake.", "Guía a Xochi a la izquierda. Tira hacia abajo para frenar.") if level.player.canal_controls else level.words("Xochi boards La Fiesta. Pull left to brake.", "Xochi sube a La Fiesta. Tira a la izquierda para frenar.")
	var tips := [
		first_tip,
		level.words("Mercado flotante\nRide La Fiesta to the flower buoy before you jump.",
				"Mercado flotante\nEspera en La Fiesta hasta la boya de flores para saltar."),
		level.words("Noche de faroles\nBoard La Fiesta first. The dahlias are on Amor’s roof.",
				"Noche de faroles\nSube a La Fiesta primero. Las dalias están en el techo de Amor."),
		level.words("La trenza del canal\nSteer to La Fiesta for the marigolds. Follow the paper arches.",
				"La trenza del canal\nVe a La Fiesta por el cempasúchil. Sigue los arcos de papel.")
	]
	opening_tip = tips[level.delivery_index]
	if level.mixed_delivery and not level.campaign.button_controls:
		opening_tip = level.words("La trenza del canal\nAuto boards La Fiesta. Tap to jump off.",
				"La trenza del canal\nAuto te sube a La Fiesta. Toca para saltar.")
		if level.player.tap_to_jump():
			opening_tip = level.words("Tap when you land on La Fiesta", "Toca al caer en La Fiesta")
	if level.delivery_index == 3: last_camera_leg = -1
	if level.delivery_index != 3 or level.camera_leg == 0 or level.manual_view:
		route_tip = opening_tip
		_set_guide_text(route_tip)

func _set_guide_text(message: String) -> void:
	if guide_caption.text != message:
		guide_caption.text = message
		_place_guide()

func show_contact_tip(message: String) -> void:
	contact_tip = message
	contact_tip_until = level.delivery_elapsed + 1.65
	refresh()

func place(start: Vector2, safe: Rect2) -> void:
	strip.position = start
	guide_anchor = Vector2(safe.get_center().x, safe.end.y - 24)
	_place_guide()

func _place_guide() -> void:
	guide.size = guide.get_combined_minimum_size()
	if level.depth and not level.depth.active:
		# The near decks pass along the bottom edge of the side camera.
		var corner := strip.position + Vector2.DOWN * (strip.get_combined_minimum_size().y + 8)
		var key: Label = level.hud.lane_key
		if key and key.visible and Rect2(corner, guide.size).intersects(key.get_rect()):
			corner.y = key.get_rect().end.y + 8
		guide.position = corner
	else:
		guide.position = guide_anchor - Vector2(guide.size.x * .5, guide.size.y)

func _passed_target(leg: int) -> bool:
	var x: float = level.player.position.x
	match leg:
		0, 2:
			var boat = level.boats[level.delivery_boat_ids[leg >> 1]]
			return x > boat.position.x + boat.width * .5
		1: return x > level.handoff_area(0).end.x
		3:
			if level.delivery_index == 3 and level.camera_leg == 1:
				var bridge = level.quays[2]
				return x > bridge.position.x + bridge.width
			return x > level.handoff_area(1).end.x
	return false

func _guide_for_turn() -> void:
	if level.manual_view:
		if last_camera_leg != -2:
			last_camera_leg = -2
			route_tip = opening_tip
			_set_guide_text(route_tip)
		return
	var section: int = level.camera_leg
	if section != last_camera_leg:
		last_camera_leg = section
		turn_tip_until = level.delivery_elapsed + (2.6 if section > 0 else 0.0)
		match section:
			0: route_tip = opening_tip
			1: route_tip = level.words("Run right along the boats  →", "Corre por los barcos hacia la derecha  →")
			2: route_tip = level.words("Steer up the canal  ↑", "Sigue el canal hacia adelante  ↑")
	if level.player.tap_to_jump():
		if section == 1:
			route_tip = level.words("Tap on each boat  →", "Toca en cada trajinera  →")
		elif section == 2:
			route_tip = level.words("Jump at the arch  ↑", "Salta al llegar al arco  ↑")
	if section > 0: guide.visible = level.delivery_elapsed < turn_tip_until
	if section == 2 and level.player.tap_to_jump():
		var bridge = level.quays[2]
		if level.player.position.x > bridge.position.x + bridge.width: guide.visible = false

func refresh() -> void:
	var tenths := maxi(0, ceili((level.delivery_limit - level.delivery_elapsed) * 10.0 - 0.00001))
	if tenths != last_tenth:
		last_tenth = tenths
		remaining.text = "%.1f s" % (tenths * .1)
		remaining.add_theme_color_override("font_color", ROSE if tenths <= 50 else IVORY)
	guide.visible = not level.delivery_started or (level.delivery_elapsed < 2.0 and level.delivery_leg == 0)
	if level.delivery_index == 3: _guide_for_turn()
	if not level.delivery_started: contact_tip_until = -1.0
	if level.player.waiting_for_tap and not level.retrying:
		guide.visible = true
		_set_guide_text(level.words("Tap to run again", "Toca para volver a correr"))
	elif level.delivery_elapsed < contact_tip_until:
		guide.visible = true
		_set_guide_text(contact_tip)
	elif guide.visible:
		_set_guide_text(route_tip)
	var leg: int = level.delivery_leg
	var passed := _passed_target(leg)
	var cue: StringName = level.ferry_cue()
	if level.delivery_index == 3 and leg == 3:
		cue = &"bridge_arch" if level.camera_leg == 1 else &"bridge_band"
	if leg == last_leg and passed == last_passed and cue == last_ferry_cue: return
	last_ferry_cue = cue
	if last_leg == 0 and leg == 1 and level.delivery_index == 0 and not level.player.canal_controls:
		contact_tip = level.words("Flick up to jump. Flick again in the air.", "Desliza rápido hacia arriba para saltar. Repite en el aire.")
		if level.campaign.button_controls:
			contact_tip = level.words("Tap Salta to jump. Tap again in the air.", "Toca Salta para saltar. Repite en el aire.")
		contact_tip_until = level.delivery_elapsed + 3.0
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
		&"florist": instruction.text = level.words("Slow down by the florist", "Frena junto a la florista")
		&"bridge_arch": instruction.text = level.words("Cross to the paper arch", "Cruza al arco de papel")
		&"bridge_band": instruction.text = level.words("Find the mariachis", "Llega con los mariachis")
		&"bow": instruction.text = level.words("Move to La Fiesta’s bow", "Ve a la proa de La Fiesta")
		&"wait": instruction.text = level.words("Ride to the flower buoy", "Espera a la boya de flores")
		&"jump": instruction.text = level.words("Double-jump to El Sol!", "¡Doble salto a El Sol!")
		&"lantern_wait": instruction.text = level.words("Ride toward the terrace", "Espera a acercarte a la terraza")
		&"lantern_jump": instruction.text = level.words("Jump to the lanterns!", "¡Salta hacia los faroles!")
	if passed:
		if leg % 2 == 0:
			var target_name: String = level.boats[level.delivery_boat_ids[leg >> 1]].display_name
			if level.player.canal_controls:
				instruction.text = level.words("Pull down toward %s", "Retrocede hacia %s") % target_name
			else:
				instruction.text = level.words("Go left toward %s", "Vuelve a la izquierda a %s") % target_name
		elif cue == &"bridge_arch":
			instruction.text = level.words("Pull down toward the paper arch", "Retrocede hacia el arco de papel") if level.player.canal_controls else level.words("Go left to the paper arch", "Vuelve al arco de papel")
		else:
			instruction.text = level.words("Pull down toward the basket", "Retrocede hacia la canasta") if level.player.canal_controls else level.words("Go left to the basket", "Vuelve a la izquierda hasta la canasta")
