extends "res://scripts/salta_hud.gd"
## Reuse the campaign picker and touch targets. This route has no depth pad.
var count: Label
var guide: Button
var prompt: Label

func build(game) -> void:
	level = game
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade = TextureRect.new()
	var gradient := GradientTexture2D.new()
	gradient.gradient = Gradient.new()
	gradient.gradient.colors = PackedColorArray([Color("081e30ed"), Color("0b2736ba"), Color("09283b00")])
	gradient.gradient.offsets = PackedFloat32Array([0.0, .5, 1.0])
	gradient.fill = GradientTexture2D.FILL_RADIAL
	gradient.fill_from = Vector2(0, .22)
	gradient.fill_to = Vector2(.74, .22)
	shade.texture = gradient
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	heading = _label("Sube, Xochi", 56, TITLE)
	hint = _label("", 26, BODY)
	count = _label("", 28, BODY)
	prompt = _label("", 25, BODY)
	for label in [heading, hint, count, prompt]:
		label.add_theme_constant_override("outline_size", 7)
		label.add_theme_color_override("font_outline_color", Color("092434ec"))
		label.add_theme_color_override("font_shadow_color", Color("0d1e39ba"))
		label.add_theme_constant_override("shadow_offset_y", 3)
	heading.add_theme_color_override("font_color", HONEY)
	prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt.add_theme_stylebox_override("normal", _style(Color("0b313fdf"), Color("dbbc74"), 23))
	prompt.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	menu = _action(self, "Menu", "", level.toggle_menu)
	menu.draw.connect(_draw_menu_icon)
	guide = _action(self, "Guide", "", _toggle_guide)
	resized.connect(_layout)
	_layout()

func _layout() -> void:
	if not is_instance_valid(guide): return
	var safe := Rect2(Vector2.ZERO, size)
	if OS.has_feature("ios") or OS.has_feature("android"):
		var screen := Vector2(DisplayServer.window_get_size())
		var pixels := DisplayServer.get_display_safe_area()
		if screen.x > 0 and screen.y > 0 and pixels.size.x > 0:
			safe = Rect2(Vector2(pixels.position) * size / screen, Vector2(pixels.size) * size / screen)
	var left_top := safe.position + Vector2(36, 18)
	shade.size = Vector2(left_top.x + 944, left_top.y + 195)
	heading.position = left_top
	hint.position = left_top + Vector2(0, 76)
	count.position = left_top + Vector2(0, 10)
	menu.position = Vector2(safe.end.x - 112, left_top.y)
	menu.size = Vector2(80, 70)
	# The baby and Rabbitbrije first appear in the upper right.
	guide.position = Vector2(size.x * .5 - 87.5, left_top.y)
	guide.size = Vector2(175, 70)
	prompt.size = Vector2(730, 60)
	prompt.position = Vector2((size.x - prompt.size.x) / 2, safe.end.y - 85)

func _toggle_guide() -> void:
	level.auto_steer = not level.auto_steer
	level.release()
	_refresh()

func _input(_event: InputEvent) -> void:
	pass

func clear_touches() -> void:
	level.release()

func _process(_delta: float) -> void:
	if not is_instance_valid(overlay): _refresh()

func _refresh() -> void:
	var first: bool = not level.started
	heading.visible = first
	hint.visible = first
	count.visible = not first
	guide.text = level.words("Auto steer", "Guía auto.") if level.auto_steer else "Manual"
	heading.text = "Sube, Xochi" if level.checkpoint == 0 else level.words("Halfway home", "A medio camino")
	hint.text = level.words("Outclimb the flood. Save the baby!", "¡Rescata al bebé antes de que suba el agua!")
	count.text = level.words("Climb   %d / %d      Flowers   %d / 3", "Ascenso   %d / %d      Flores   %d / 3") % [
			level.tier, level.TOP, _flower_count()]
	prompt.visible = true
	var attack = level.incoming(level.tier)
	if level.last_hit == &"crow":
		prompt.text = level.words("Crowquistador   ·   Jump twice or let him pass", "Crowquistador   ·   Salta dos veces o déjalo pasar")
	elif level.last_hit == &"skull":
		prompt.text = level.words("Calabrija   ·   Tap again early to land on her hat", "Calabrija   ·   Toca antes para caer en su sombrero")
	elif level._spring_to > level.tier:
		prompt.text = level.words("Sombrero spring!   ·   Skip a ledge", "¡Rebote de sombrero!   ·   Salta un nivel")
	elif attack and attack.can_pass_below():
		prompt.visible = level.player.is_on_floor()
		prompt.text = level.words("One jump under Calabrija!", "¡Un salto por debajo de Calabrija!")
	elif attack and not first and attack.skull:
		prompt.text = level.words("Calabrija   ·   Double jump onto her hat", "Calabrija   ·   Doble salto sobre su sombrero")
	elif attack and not first:
		prompt.text = level.words("Crowquistador   ·   Double jump over the dive", "Crowquistador   ·   Doble salto sobre el cuervo")
	elif not level.auto_steer:
		prompt.text = level.words("Tap to jump  ·  Drag left or right to steer", "Toca para saltar  ·  Desliza para moverte")
	elif first:
		prompt.text = level.words("Tap to jump   ·   Tap again in the air", "Toca para saltar   ·   Toca de nuevo en el aire")
	elif level.high_step() and level.player._air_jump_available and level.tier <= 5:
		prompt.text = level.words("Two arrows   ·   Tap again near the peak", "Dos flechas   ·   Toca otra vez en lo más alto")
	elif level.checkpoint and level.elapsed - level.split < 1.2:
		prompt.text = level.words("Halfway   ·   Checkpoint saved", "A medio camino   ·   Punto de control")
	else:
		prompt.visible = false

func _flower_count() -> int:
	var result := 0
	for i in level.blooms.size():
		if level.collected & (1 << i): result += 1
	return result

func _draw() -> void:
	pass

func _card_column(complete: bool, scenic_finish := false) -> VBoxContainer:
	count.hide()
	guide.hide()
	prompt.hide()
	return super(complete, scenic_finish)

func show_card(complete: bool) -> void:
	var column := _card_column(complete)
	if complete:
		_caption(column, level.words("Safe at the bells!", "¡A salvo en el campanario!"), 48, TITLE)
		_caption(column, level.words("Flowers   %d / 3   ·   %.2f s   ·   Falls   %d   ·   Stomps   %d", "Flores   %d / 3   ·   %.2f s   ·   Caídas   %d   ·   Rebotes   %d") % [
				_flower_count(), level.elapsed, level.misses, level.bounces], 25, BODY)
	else:
		_caption(column, "Sube, Xochi", 45, TITLE)
		_caption(column, level.words("One arrow, one tap. Two arrows, jump again near the peak.",
				"Una flecha, un toque. Con dos, vuelve a saltar en lo más alto."), 24, BODY)
		_caption(column, level.words("Drag to steer. Auto lines up the next landing.",
				"Desliza para dirigir. Auto apunta a la siguiente plataforma."), 24, BODY)
		_caption(column, level.words("Stomp from above. A sombrero bounce skips a ledge.",
				"Cae sobre los enemigos. Un rebote de sombrero te sube dos niveles."), 24, BODY)
		_action(column, "Resume", level.words("Resume", "Continuar"), level.toggle_menu)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	column.add_child(row)
	_action(row, "Replay", level.words("Climb again", "Volver a subir"), level.restart)
	_action(row, "StageSelect", level.words("Canal stages", "Etapas del canal"), show_stage_picker)

func close_card() -> void:
	if is_instance_valid(overlay):
		remove_child(overlay)
		overlay.queue_free()
		overlay = null
	shade.show()
	menu.show()
	guide.show()
	_refresh()
