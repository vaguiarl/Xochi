extends Button
## The launch button turns into a switch in the top bar after takeoff.
const INK := Color("103f40")
const SUN := Color("ffca62")
const CREAM := Color("fff4db")
var level
var lettering: Font
var launch := true
var running := false
var _safe := Rect2()
var _box := StyleBoxFlat.new()
var _label := ""

func build(game, font: Font) -> void:
	level = game
	lettering = font
	name = "AutoRun"
	focus_mode = Control.FOCUS_NONE
	flat = true
	_box.set_border_width_all(2)
	_box.shadow_color = Color("10282268")
	_box.shadow_offset = Vector2(0, 4)
	_box.shadow_size = 5
	pressed.connect(_switch)

func _switch() -> void:
	level.toggle_autorun()
	level.hud.refresh_direction()
	level.hud.show_perspective()
	refresh()

func place(safe: Rect2) -> void:
	_safe = safe
	refresh(true)

func refresh(force := false) -> void:
	var hud = level.hud
	visible = not level.retrying and not level.finished and not level.menu_open and not level._opening_route
	if not visible: return
	var ready: bool = not level.auto_run_started if level.auto_run else not (level.delivery_started or level.player.autorun_enabled)
	var enabled: bool = level.player.autorun_enabled
	if not force and ready == launch and running == enabled: return
	launch = ready
	running = enabled
	if launch:
		_label = level.words("Auto-run", "Autocarrera")
		accessibility_name = level.words("Start auto-run", "Activar autocarrera")
		size = Vector2(306, 96)
		position = (_safe.get_center() - size * .5 - Vector2(0, _safe.size.y * .14)).round()
	else:
		_label = "Auto"
		accessibility_name = level.words("Turn off auto-run", "Desactivar autocarrera") if enabled else level.words("Turn on auto-run", "Activar autocarrera")
		size = Vector2(148, 78)
		var view: Rect2 = hud.view_button.get_rect()
		position = Vector2(view.position.x - size.x - 12, view.position.y + 5)
		if position.x < hud.race.strip.get_rect().end.x + 6:
			position.y = view.end.y + 10
			position.x = hud.menu.get_rect().end.x - size.x
			if hud.lane_key.visible: position.y = hud.lane_key.get_rect().end.y + 6
	_box.set_corner_radius_all(44 if launch else 24)
	_box.bg_color = SUN if launch or enabled else Color("123d3ff2")
	_box.border_color = CREAM if launch or enabled else Color("aac6b6")
	queue_redraw()

func _draw() -> void:
	if _label.is_empty(): return
	draw_style_box(_box, Rect2(Vector2.ZERO, size))
	var center := size * .5
	var px := 34 if launch else 25
	var width := lettering.get_string_size(_label, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var x := (size.x - width - 60) * .5
	var tint := INK if launch or running else CREAM
	if launch:
		var at := Vector2(x + 21, center.y)
		draw_circle(at, 27, INK, true, -1, true)
		draw_colored_polygon(PackedVector2Array([at + Vector2(-7, -13), at + Vector2(14, 0), at + Vector2(-7, 13)]), CREAM)
		x += 62
	else:
		var start := Vector2(x + width + 25, center.y)
		draw_line(start, start + Vector2(21, 0), tint, 28)
		for edge in [0, 21]: draw_circle(start + Vector2(edge, 0), 14, tint, true, -1, true)
		draw_circle(start + Vector2(21 if running else 0, 0), 10, SUN if running else INK, true, -1, true)
	var baseline := center.y + (lettering.get_ascent(px) - lettering.get_descent(px)) * .5
	draw_string(lettering, Vector2(x, baseline).round(), _label, HORIZONTAL_ALIGNMENT_LEFT, -1, px, tint)
