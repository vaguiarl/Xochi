extends Control
## Capturing each pad touch from press through release lets a second thumb jump
## without becoming the player script's tap-to-hyper world gesture.
const BODY := preload("res://assets/body.ttf")
const TITLE := preload("res://assets/title.ttf")
const CREAM := Color("fff2d6")
const JADE := Color("12494b")
const HONEY := Color("ffda8f")
const FlowerRunHud := preload("res://scripts/flower_run_hud.gd")

var level
var left: Panel
var right: Panel
var jump: Panel
var hint: Label
var heading: Label
var shade: TextureRect
var menu: Button
var view_button: Button
var lane_key: Label
var lane_key_left := 4.0
var _camera_touches: Dictionary[int, bool] = {}
var _run_touches: Dictionary[int, bool] = {}
var run_button: Button
var race: FlowerRunHud
const CanalStick := preload("res://scripts/canal_stick.gd")
var stick: CanalStick
var stick_finger := -1
var _handoff_axis := Vector2.INF
var _handoff_forward := 0.0
var pads: Array[Panel] = []
var held: Dictionary = {}
var overlay: ColorRect
var status_time := 0.0
var default_hint := ""
var _gesture_origin := Vector2.INF
var _gesture_tip := Vector2.INF

func build(game) -> void:
	level = game
	level.player.one_hand_controls = not level.campaign.button_controls
	if level.flower_delivery:
		race = preload("res://scripts/jade_run_hud.gd").new() if level.auto_run else FlowerRunHud.new()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.53, 1.0])
	gradient.colors = PackedColorArray([Color("092e2bd9"), Color("10332f91"), Color("10332f00")])
	var sky_shade := GradientTexture2D.new()
	sky_shade.gradient = gradient
	sky_shade.fill = GradientTexture2D.FILL_RADIAL
	sky_shade.fill_from = Vector2.ZERO
	sky_shade.fill_to = Vector2(0.87, 0.70)
	shade = TextureRect.new()
	shade.texture = sky_shade
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	heading = _label(level.stage_title, 58, TITLE)
	heading.add_theme_constant_override("outline_size", 2)
	heading.add_theme_color_override("font_outline_color", Color("163d39cc"))
	hint = _label("", 23, BODY)
	hint.add_theme_constant_override("outline_size", 2)
	hint.add_theme_color_override("font_outline_color", Color("193b39"))
	left = _pad("Left", "‹", 68, false)
	right = _pad("Right", "›", 68, false)
	jump = _pad("Jump", "Salta", 30, true)
	menu = _button("", level.toggle_menu)
	menu.draw.connect(_draw_menu_icon)
	menu.name = "Menu"
	menu.tooltip_text = level.words("Pause", "Pausa")
	menu.accessibility_name = menu.tooltip_text
	add_child(menu)
	if level.depth:
		view_button = _button(level.words("Canal view", "Vista del canal"), level.toggle_canal_view)
		view_button.name = "CanalView"
		add_child(view_button)
		lane_key = _label("", 21, BODY)
		lane_key.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		lane_key.add_theme_stylebox_override("normal", _style(Color("123d3fe8"), Color("698f85"), 12))
		lane_key.hide()
		stick = CanalStick.new()
		stick.name = "CanalStick"
		stick.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(stick)
		stick.hide()
	if level.flower_delivery:
		race.name = "FlowerRunHUD"
		add_child(race)
		race.build(game)
		run_button = preload("res://scripts/autorun_button.gd").new()
		run_button.build(game, race.body_font)
		add_child(run_button)
		race.strip.resized.connect(_layout_run_button)
		shade.hide()
		heading.hide()
		hint.hide()
	resized.connect(_layout)
	_layout()
	_show_play_controls()
	show_instruction()

func _hud_font(font: Font) -> Font:
	if race: return race.title_font if font == TITLE else race.body_font
	return font

func _label(caption: String, font_size: int, font: Font) -> Label:
	var label := Label.new()
	label.text = caption
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_override("font", _hud_font(font))
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", CREAM)
	add_child(label)
	return label

func _style(color: Color, border: Color, radius: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(radius)
	style.set_border_width_all(2)
	style.border_color = border
	style.content_margin_left = 18
	style.content_margin_right = 18
	return style

func _pad(id: String, caption: String, font_size: int, primary: bool) -> Panel:
	var pad := Panel.new()
	pad.name = id
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pad.add_theme_stylebox_override("panel", _style(Color("174c49eb") if primary else Color("193d3dcc"), HONEY if primary else Color("dacdb09e"), 40))
	var label := Label.new()
	label.text = caption
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font", _hud_font(BODY))
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", HONEY if primary else CREAM)
	add_child(pad)
	pad.add_child(label)
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pads.append(pad)
	return pad

func _button(caption: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = caption
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_override("font", _hud_font(BODY))
	button.add_theme_font_size_override("font_size", 25)
	button.add_theme_color_override("font_color", CREAM)
	button.add_theme_stylebox_override("normal", _style(Color("123d3fec"), Color("d4c49f"), 20))
	button.add_theme_stylebox_override("pressed", _style(JADE, HONEY, 20))
	button.add_theme_stylebox_override("hover", _style(JADE, HONEY, 20))
	button.custom_minimum_size = Vector2(0, 66)
	button.pressed.connect(callback)
	return button

func _draw_menu_icon() -> void:
	var center := menu.size * 0.5
	for y in [-6, 0, 6]:
		menu.draw_line(center + Vector2(-9, y), center + Vector2(9, y), CREAM, 2.5, true)

func _layout() -> void:
	if not is_instance_valid(menu): return
	var safe := Rect2(Vector2.ZERO, size)
	if OS.has_feature("ios") or OS.has_feature("android"):
		var screen := Vector2(DisplayServer.window_get_size())
		var safe_px := DisplayServer.get_display_safe_area()
		if screen.x > 0 and screen.y > 0 and safe_px.size.x > 0:
			safe = Rect2(Vector2(safe_px.position) * size / screen, Vector2(safe_px.size) * size / screen)
	var x := safe.position.x + 34
	var top := safe.position.y + 16
	var bottom := safe.end.y - 24
	shade.size = Vector2(x + 740, top + 194)
	heading.position = Vector2(x, top)
	hint.position = Vector2(x + 2, top + 74)
	left.position = Vector2(x, bottom - 88)
	left.size = Vector2(100, 88)
	right.position = left.position + Vector2(114,0)
	right.size = left.size
	jump.position = Vector2(safe.end.x - 190, bottom - 88)
	jump.size = Vector2(154, 88)
	menu.position = Vector2(safe.end.x - 108, top + 6)
	menu.size = Vector2(76, 66)
	if stick:
		stick.size = Vector2(156,156)
		stick.position = Vector2(x, bottom - stick.size.y)
		# Both destinations keep the same thumb target, including on a notched phone.
		var width := 196.0 if level.locale == "es" else 174.0
		view_button.size = Vector2(width, 88)
		view_button.position = Vector2(menu.position.x - width - 12, top)
		lane_key.reset_size()
		lane_key.position = Vector2(menu.position.x + menu.size.x - lane_key.size.x, top + view_button.size.y + 6)
	if race: race.place(Vector2(x, top + 4), safe)
	if run_button: run_button.place(safe)

func _layout_run_button() -> void:
	if run_button: run_button.refresh(true)

func show_instruction() -> void:
	if race:
		race.refresh()
		return
	default_hint = level.words(level.hint_en, level.hint_es)
	if level.depth and level.player.canal_controls:
		if level.campaign.button_controls:
			default_hint = level.words("Push up to run. Steer toward a deck. Tap Salta twice.", "Empuja hacia arriba, apunta a la cubierta y toca Salta dos veces.")
		else:
			default_hint = level.words("Drag anywhere to steer. Flick up to jump, then again in the air.",
					"Arrastra para guiarte. Desliza rápido hacia arriba para saltar y repite en el aire.")
	elif level.stage_index == 0 and not level.campaign.button_controls:
		default_hint = level.words("Swipe sideways to move. Flick up to jump, then again in the air.",
				"Desliza a los lados para avanzar. Desliza hacia arriba para saltar y repite en el aire.")
	hint.text = default_hint
	status_time = 0

func show_contact_tip(message: String) -> void:
	if race: race.show_contact_tip(message)
	else: announce(message)

func announce(message: String, duration := 2.0) -> void:
	if race: return
	hint.text = message
	status_time = duration

func _process(delta: float) -> void:
	if race and race.visible:
		race.refresh()
		run_button.refresh()
	if lane_key and lane_key.visible:
		lane_key_left -= delta
		if lane_key_left <= 0: lane_key.hide()
	var origin := Vector2.INF
	var tip := Vector2.INF
	if is_instance_valid(level) and level.player.one_hand_controls and level.player.active and level.player._touch_index >= 0:
		origin = level.player._touch_origin
		tip = origin + (level.player._touch_position - origin).limit_length(48)
	if origin != _gesture_origin or tip != _gesture_tip:
		_gesture_origin = origin
		_gesture_tip = tip
		queue_redraw()
	if status_time > 0 and not is_instance_valid(overlay):
		status_time -= delta
		if status_time <= 0:
			hint.text = default_hint

func _draw() -> void:
	if _gesture_origin == Vector2.INF: return
	if _gesture_origin.distance_squared_to(_gesture_tip) > 36.0:
		draw_line(_gesture_origin, _gesture_tip, Color("fff2d682"), 2.5, true)
	draw_circle(_gesture_origin, 5, Color("1746409e"), true, -1, true)
	draw_circle(_gesture_origin, 3, Color("fff2d6c0"), true, -1, true)

func show_perspective() -> void:
	if race:
		race.last_leg = -1
		race.refresh_control_tip()
	_show_play_controls()
	_layout()
	show_instruction()

func _show_play_controls() -> void:
	var buttons: bool = level.campaign.button_controls
	jump.visible = buttons
	left.visible = buttons
	right.visible = buttons
	if not stick: return
	var rear: bool = level.depth.active
	stick.visible = buttons and (rear or level.flower_delivery or level.manual_view)
	stick.side_view = not rear
	stick.accessibility_name = level.words("Steer along or across the canal", "Avanzar o cruzar el canal") if rear else level.words("Move left or right", "Moverse a la izquierda o a la derecha")
	stick.queue_redraw()
	left.visible = buttons and not stick.visible
	right.visible = left.visible
	view_button.text = level.words("Side view", "Vista lateral") if rear else level.words("Canal view", "Vista del canal")
	view_button.accessibility_name = level.words("Switch to side view", "Cambiar a vista lateral") if rear else level.words("Switch to canal view", "Cambiar a vista del canal")
	view_button.show()
	lane_key.text = level.words("Run left or right.\nJump onto the next deck.", "Corre a la izquierda o a la derecha.\nSalta a la siguiente cubierta.")
	if level.player.autorun_enabled:
		lane_key.text = level.words("Xochi runs right.\nPull left to brake.", "Xochi corre a la derecha.\nTira a la izquierda para frenar.")
	var boarding_lesson: bool = level.flower_delivery and level.delivery_index == 0 and level.delivery_leg == 0
	lane_key.visible = level.manual_view and not rear and lane_key_left > 0 and not boarding_lesson

func _pad_at(point: Vector2) -> Panel:
	for pad in pads:
		if pad.visible and pad.get_global_rect().has_point(point):
			return pad
	return null

func _handle_stick(event: InputEvent) -> bool:
	if not stick or not stick.visible: return false
	if event is InputEventScreenTouch:
		if event.pressed and stick_finger == -1 and stick.get_global_rect().has_point(event.position):
			stick_finger = event.index
			if level.auto_run: level.start_auto_run()
			stick.set_point(event.position)
		elif not event.pressed and event.index == stick_finger:
			stick_finger = -1
			_handoff_axis = Vector2.INF
			stick.neutral()
		else:
			return false
	elif event is InputEventScreenDrag and event.index == stick_finger:
		stick.set_point(event.position)
	else:
		return false
	return true

# Each top control owns a touch from down to up. An iOS cancellation or release
# outside its bounds must not change a setting or reach the jump recognizer.
func _button_input(event: InputEvent, button: Button, touches: Dictionary[int, bool]) -> bool:
	if not button: return false
	if event is InputEventScreenDrag:
		if not touches.has(event.index): return false
		if touches[event.index]:
			button.modulate = HONEY if button.get_global_rect().has_point(event.position) else Color.WHITE
		return true
	if not event is InputEventScreenTouch: return false
	var inside := button.is_visible_in_tree() and button.get_global_rect().has_point(event.position)
	if event.pressed and not event.canceled:
		if not inside or is_instance_valid(overlay): return false
		# Mouse clicks already reach the Button through the GUI in desktop play.
		var owns_button: bool = not touches.values().has(true) and event.device != InputEvent.DEVICE_ID_EMULATION and not level.retrying and not level._opening_route
		touches[event.index] = owns_button
		if owns_button: button.modulate = HONEY
		return true
	if not touches.has(event.index): return false
	var was_owner := bool(touches[event.index])
	touches.erase(event.index)
	if was_owner:
		button.modulate = Color.WHITE
		if inside and not event.canceled: button.pressed.emit()
	return true

func _input(event: InputEvent) -> void:
	if _button_input(event, view_button, _camera_touches) or _button_input(event, run_button, _run_touches):
		get_viewport().set_input_as_handled()
		return
	if not is_instance_valid(level) or is_instance_valid(overlay) or not level.campaign.button_controls: return
	if level.auto_run and not level.player.active: return
	if _handle_stick(event):
		refresh_direction()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			var pad := _pad_at(event.position)
			if pad == null: return
			held[event.index] = pad
			if pad == jump and level.player.active:
				level.player.jump_normal()
		elif held.has(event.index):
			held.erase(event.index)
		else: return
	elif event is InputEventScreenDrag and held.has(event.index):
		# Slide between arrows with the same thumb, and neutralize off the pad.
		if held[event.index] != jump:
			var previous: Panel = held[event.index]
			if previous and not previous.visible and previous.get_global_rect().has_point(event.position):
				get_viewport().set_input_as_handled()
				return
			var pad := _pad_at(event.position)
			held[event.index] = pad if pad == left or pad == right else null
	else: return
	refresh_direction()
	get_viewport().set_input_as_handled()

func begin_perspective_handoff() -> void:
	if stick_finger == -1 or stick.axis == Vector2.ZERO: return
	_handoff_forward = _stick_direction().y
	_handoff_axis = stick.axis

func _stick_direction() -> Vector2:
	# In course coordinates x is across the canal and y is down the route.
	var direct := Vector2(stick.axis.x, -stick.axis.y)
	if not level.player.canal_controls:
		direct = Vector2(0, stick.axis.x)
	if _handoff_axis == Vector2.INF: return direct
	var turn := stick.axis.distance_to(_handoff_axis)
	if stick.axis == Vector2.ZERO or turn >= .95:
		_handoff_axis = Vector2.INF
		return direct
	# Keep a planted thumb driving through the camera turn. Rolling it in
	# the new screen direction gives the new axes control without a speed cut.
	return Vector2(0, _handoff_forward).lerp(direct, smoothstep(.12, .95, turn))

func refresh_direction() -> void:
	if not level.campaign.button_controls: return
	var values := held.values()
	if level.player.active:
		if stick and stick.visible:
			var direction := _stick_direction()
			if stick_finger == -1 and (values.has(left) or values.has(right)):
				# A classic Salta arrow can still be held when the canal stick appears.
				direction.y = float(values.has(right)) - float(values.has(left))
			if level.player.canal_controls:
				level.depth.steer(direction.x, direction.y)
			else:
				level.player.set_pad_direction(direction.y)
		else:
			level.player.set_pad_direction(float(values.has(right)) - float(values.has(left)))
	for pad in pads:
		pad.modulate = Color("fff1bf") if values.has(pad) else Color.WHITE

func clear_touches() -> void:
	_camera_touches.clear()
	_run_touches.clear()
	if run_button: run_button.modulate = Color.WHITE
	if view_button: view_button.modulate = Color.WHITE
	held.clear()
	stick_finger = -1
	_handoff_axis = Vector2.INF
	if stick:
		stick.neutral()
		if level.player.canal_controls: level.depth.steer(0.0,0.0)
	refresh_direction()

func _card_column(complete: bool, scenic_finish := false) -> VBoxContainer:
	if is_instance_valid(overlay):
		remove_child(overlay)
		overlay.queue_free()
	clear_touches()
	for pad in pads: pad.hide()
	if stick:
		stick.hide()
		view_button.hide()
		lane_key.hide()
	menu.hide()
	shade.hide()
	heading.hide()
	hint.hide()
	if race:
		race.refresh()
		race.hide()
		run_button.hide()
	overlay = ColorRect.new()
	overlay.name = "Card"
	overlay.color = Color.TRANSPARENT if scenic_finish or (complete and not race) else Color("0a2824b5")
	add_child(overlay)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	overlay.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if scenic_finish:
		center.anchor_bottom = .30
	elif complete and not race:
		# Keep the friends, pennants and Xochi's feet in view at the quay.
		center.anchor_bottom = 0.47
	var panel := PanelContainer.new()
	var panel_style := _style(Color("163d3ff8"), HONEY, 28)
	panel_style.content_margin_left = 40
	panel_style.content_margin_right = 40
	panel_style.content_margin_top = 24
	panel_style.content_margin_bottom = 28
	panel.add_theme_stylebox_override("panel", panel_style)
	center.add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	column.custom_minimum_size.x = 420
	panel.add_child(column)
	return column

func _caption(column: Control, caption: String, font_size: int, font: Font) -> Label:
	var label := _label(caption, font_size, font)
	label.reparent(column)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return label

func _action(parent: Control, id: String, caption: String, callback: Callable) -> Button:
	var button := _button(caption, callback)
	button.name = id
	parent.add_child(button)
	return button

func _race_title(index: int) -> String:
	return level.words("Flower Run", "Reparto de flores") if index == 0 else level.campaign.DELIVERY_TITLES[index]

func _boatman_time() -> String:
	return level.words("Boatman’s time   %.2f s", "Tiempo del trajinero   %.2f s") % level.delivery_express_seconds

func _finish_stat(parent: Control, caption: String, value: String) -> void:
	var stack := VBoxContainer.new()
	stack.custom_minimum_size.x = 175
	stack.add_theme_constant_override("separation", -4)
	parent.add_child(stack)
	var label := _caption(stack, caption, 20, BODY)
	label.add_theme_color_override("font_color", Color("c6d3c6"))
	_caption(stack, value, 37, BODY)

func _race_result(column: VBoxContainer) -> void:
	var won: bool = not level.delivery_timed_out
	var title: String = level.words("Both bouquets delivered!", "¡Entregaste las flores!") if won else level.words("Time’s up!", "¡Se acabó el tiempo!")
	_caption(column, title, 46, TITLE)
	if won:
		var stats := HBoxContainer.new()
		stats.alignment = BoxContainer.ALIGNMENT_CENTER
		stats.add_theme_constant_override("separation", 22)
		column.add_child(stats)
		_finish_stat(stats, level.words("FINISH TIME", "TU TIEMPO"), "%.2f s" % level.delivery_elapsed)
		var best := "%.2f s" % (level.delivery_best_ms * .001) if level.delivery_best_ms > 0 else "—"
		_finish_stat(stats, level.words("LOCAL BEST", "MEJOR TIEMPO"), best)
		var express := roundi(level.delivery_elapsed * 1000.0) < roundi(level.delivery_express_seconds * 1000.0)
		var benchmark := _boatman_time()
		if express: benchmark = level.words("Express delivery", "Entrega exprés") + "   ·   " + benchmark
		_caption(column, benchmark, 23, BODY).add_theme_color_override("font_color", HONEY)
	else:
		_caption(column, level.words("Bouquets delivered   %d / 2", "Flores entregadas   %d / 2") % (int(level.delivery_leg) >> 1), 26, BODY)
	var primary: Button
	var next: int = level.campaign.next_delivery(level.delivery_index)
	if won and next >= 0:
		primary = _action(column, "NextStage", _race_title(next) + "   ›", level.open_next_stage)
	var retry := _action(column, "Replay", level.words("Race again", "Volver a correr"), level.replay)
	if not primary: primary = retry
	for state in ["normal", "hover", "pressed"]:
		var fill := HONEY if state == "normal" else CREAM
		primary.add_theme_stylebox_override(state, _style(fill, CREAM, 20))
		primary.add_theme_color_override("font_color" if state == "normal" else "font_%s_color" % state, JADE)
	var choices := HBoxContainer.new()
	choices.add_theme_constant_override("separation", 12)
	column.add_child(choices)
	_action(choices, "StageSelect", level.words("Canal stages", "Etapas del canal"), show_stage_picker)
	if level.delivery_index == 0 or next < 0:
		_action(choices, "TryJade", level.words("Jade Run   ›", "Carrera de jade   ›"),
				level._open_route.bind("res://jade_run.tscn"))

func _jade_result(column: VBoxContainer) -> void:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	column.add_child(row)
	var delivery := VBoxContainer.new()
	delivery.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(delivery)
	var finish_title: String = level.words("Dahlias delivered!", "¡Entregaste las dalias!")
	if _is_high_water(): finish_title = level.words("High Water cleared!", "¡La Crecida superada!")
	_caption(delivery, finish_title, 31, TITLE)
	var bloom_result: String = level.words("Marigolds   %d / 3", "Flores doradas   %d / 3") % level.bloom_count
	if level.bloom_count == 3:
		bloom_result = level.words("Golden bouquet!   3 / 3", "¡Ramo dorado!   3 / 3")
	_caption(delivery, bloom_result, 22, BODY).add_theme_color_override("font_color", HONEY)
	var jade_helmets := int(level.crows[0].defeated) + int(level.crows[1].defeated)
	var helmet_result: String = level.words("Jade helmets   %d / 2", "Cascos de jade   %d / 2") % jade_helmets
	if jade_helmets == 2 and level.bloom_count == 3:
		helmet_result = level.words("Jade helmets   %d / 2 · Perfect!", "Cascos de jade   %d / 2 · ¡Perfecto!") % jade_helmets
	_caption(delivery, helmet_result, 20, BODY)
	_finish_stat(row, level.words("FINISH TIME", "TU TIEMPO"), "%.2f s" % level.delivery_elapsed)
	var new_best: bool = level.previous_jade_best_ms > 0 and level.jade_best_ms < level.previous_jade_best_ms
	var best_caption: String = level.words("NEW BEST", "NUEVO RÉCORD") if new_best else level.words("LOCAL BEST", "MEJOR TIEMPO")
	_finish_stat(row, best_caption, "%.2f s" % (level.jade_best_ms * .001))
	_action(row, "Replay", level.words("Race again", "Volver a correr"), _replay_jade).custom_minimum_size.y = 86
	_action(row, "StageSelect", level.words("Canal stages", "Etapas del canal"), show_stage_picker).custom_minimum_size.y = 86
	if not _is_high_water():
		_caption(column, level.words("Ready for a harder crossing?", "¿Lista para una crecida más difícil?"), 20, BODY)
		_action(column, "HighWater", level.words("High Water · Hard", "La Crecida · Difícil"),
				level._open_route.bind("res://crecida.tscn"))

	else:
		_ascent_button(column)

func _ascent_button(parent: Control) -> Button:
	return _action(parent, "Ascent", level.words("Sube, Xochi · Climb", "Sube, Xochi · Escapa"),
			level._open_route.bind("res://ascent.tscn"))

func _is_high_water() -> bool:
	return level.auto_run and level.high_water

func _auto_run_title() -> String:
	if _is_high_water():
		return level.words("High Water", "La Crecida")
	return level.words("Jade Run", "Carrera de jade")

func _replay_jade() -> void:
	level.replay()
	level.start_auto_run()

func show_card(complete: bool) -> void:
	var jade_finish: bool = level.auto_run and complete
	var column := _card_column(complete, jade_finish)
	if jade_finish:
		_jade_result(column)
		return
	if race and complete:
		_race_result(column)
		return
	var last: bool = level.next_scene.is_empty()
	var title: String = _race_title(level.delivery_index) if race else level.stage_title
	if level.auto_run: title = _auto_run_title()
	if complete:
		title = "¡Viva Xochi!" if last else "¡Llegaste, Xochi!"
	var heading_label := _caption(column, title, 48, TITLE)
	if complete and last: heading_label.name = "CampaignComplete"
	if complete:
		if level.flower_total > 0:
			_caption(column, level.words("Canopy flowers   %d / %d", "Flores del techo   %d / %d") % [level.roof_flowers.size(), level.flower_total], 25, BODY)
		if not last:
			_action(column, "NextStage", level.campaign.STAGES[level.stage_index + 1] + "   ›", level.open_next_stage)
	else:
		if level.auto_run:
			var mode: String = level.words("Xochi runs forward on her own.", "Xochi corre sola.") if level.player.autorun_enabled else level.words("Hold a drag to run.", "Arrastra y mantén para correr.")
			_caption(column, mode, 25, BODY)
		elif race:
			_caption(column, level.words("%s left   ·   %s delivered", "Quedan %s   ·   %s entregas") % [race.remaining.text, race.delivered.text], 24, BODY)
			_caption(column, _boatman_time(), 23, BODY).add_theme_color_override("font_color", HONEY)
		else:
			_caption(column, level.words("Decks and roofs are safe.", "Las cubiertas y los techos son seguros."), 23, BODY)
		if level.player.tap_to_jump():
			_caption(column, level.words("Tap to jump. Tap again in the air for a double jump.",
					"Toca para saltar. Toca otra vez en el aire para un doble salto."), 23, BODY)
		elif not level.campaign.button_controls:
			_caption(column, level.words("Flick up to jump. Tap for a hyper-jump.",
					"Desliza rápido hacia arriba para saltar. Toca para un hipersalto."), 23, BODY)
		_action(column, "Resume", level.words("Keep playing", "Seguir jugando"), level.toggle_menu)
	var actions: BoxContainer = HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	actions.add_theme_constant_override("separation", 14)
	column.add_child(actions)
	_action(actions, "Replay", level.words("Play again", "Jugar de nuevo"), level.replay)
	_action(actions, "StageSelect", level.words("Canal stages", "Etapas del canal"), show_stage_picker)
	if not complete:
		_action(column, "ControlMode", _control_switch_label(), _switch_controls)
		var more := HBoxContainer.new()
		more.alignment = BoxContainer.ALIGNMENT_CENTER
		more.add_theme_constant_override("separation", 14)
		column.add_child(more)
		_action(more, "Chapters", level.words("Other adventures", "Otras aventuras"), level.open_chapters)
		_action(more, "Help", level.words("Help & privacy", "Ayuda y privacidad"), _show_help)

func _show_help() -> void:
	var column := _card_column(false)
	var help := preload("res://scripts/xochi_help.gd").new()
	column.add_child(help)
	help.build(self)

func _control_switch_label() -> String:
	if level.campaign.button_controls:
		return level.words("Use one-hand gestures", "Usar gestos con una mano")
	return level.words("Use on-screen buttons", "Usar botones en pantalla")

func _switch_controls() -> void:
	level.player.clear_input()
	clear_touches()
	level.player.waiting_for_tap = false
	level.campaign.set_button_controls(not level.campaign.button_controls)
	level.player.one_hand_controls = not level.campaign.button_controls
	if race: race.refresh_control_tip()
	show_card(false)

func show_route_loading() -> void:
	_caption(_card_column(level.finished), level.words("Opening route…", "Abriendo ruta…"), 30, BODY)

func show_route_failure() -> void:
	var column := _card_column(level.finished)
	_caption(column, level.words("Couldn’t open this route.", "No se pudo abrir esta ruta."), 30, BODY)
	_action(column, "StageBack", level.words("Back", "Volver"), show_card.bind(level.finished))

func show_stage_picker() -> void:
	var column := _card_column(false)
	_caption(column, level.words("Canal stages", "Etapas del canal"), 45, TITLE)
	var routes := HBoxContainer.new()
	routes.add_theme_constant_override("separation", 24)
	column.add_child(routes)
	var deliveries := _picker_group(routes, level.words("Flower deliveries", "Repartos de flores"))
	var classics := _picker_group(routes, level.words("Classic crossings", "Travesías clásicas"))
	var ids := ["FlowerRun", "MarketCanal", "LanternCanal", "TrenzaCanal"]
	for i in level.campaign.DELIVERY_ORDER:
		var button := _action(deliveries, ids[i], _race_title(i), level.open_delivery.bind(i))
		button.custom_minimum_size.y = 58
	var jade := _action(deliveries, "JadeRun", level.words("Jade Run · Auto-run", "Carrera de jade · Autocarrera"),
			level._open_route.bind("res://jade_run.tscn"))
	jade.custom_minimum_size.y = 58
	var high_water := _action(deliveries, "HighWater", level.words("High Water · Hard", "La Crecida · Difícil"),
			level._open_route.bind("res://crecida.tscn"))
	high_water.custom_minimum_size.y = 58
	for index in level.campaign.STAGES.size():
		var caption: String = "%d   %s" % [index + 1, level.campaign.STAGES[index]]
		var button := _action(classics, "Stage_%d" % index, caption, level.open_stage.bind(index))
		button.disabled = index > level.campaign.highest_unlocked
		button.custom_minimum_size.y = 55
		if button.disabled: button.modulate = Color("a4b6b5")
	_ascent_button(classics).custom_minimum_size.y = 55
	_action(column, "StageBack", level.words("Back", "Volver"), show_card.bind(level.finished))

func _picker_group(row: HBoxContainer, title: String) -> VBoxContainer:
	var group := VBoxContainer.new()
	group.custom_minimum_size.x = 300
	group.add_theme_constant_override("separation", 8)
	row.add_child(group)
	_caption(group, title, 25, BODY).add_theme_color_override("font_color", HONEY)
	return group

func show_fiesta_dance() -> void:
	clear_touches()
	for pad in pads: pad.hide()
	if stick:
		stick.hide()
		view_button.hide()
		lane_key.hide()
	menu.hide()
	announce(level.words("Rabbitbrije saved you a dance.", "Rabbitbrije te guardó un baile."), 999)
	var finish := _action(self, "FinishFiesta", level.words("Finish fiesta", "Terminar la fiesta"), level.finish_fiesta)
	finish.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	finish.anchor_left = 0.76
	finish.anchor_right = 0.76
	finish.position.y = heading.position.y + 10

func close_card() -> void:
	if is_instance_valid(overlay):
		overlay.hide()
		overlay.queue_free()
		overlay = null
	_show_play_controls()
	menu.show()
	shade.visible = not level.flower_delivery
	heading.visible = not level.flower_delivery
	hint.visible = not level.flower_delivery
	if race:
		race.show()
		race.refresh()
		run_button.refresh(true)
	else:
		show_instruction()
