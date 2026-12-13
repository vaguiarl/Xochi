extends VBoxContainer
## Only instantiate this reader while paused. The game ships with both font
## licenses and the engine supplies the notices for its bundled libraries.

const POLICY := "https://github.com/vaguiarl/Xochi/blob/codex/ios-one-level-mvp/xochi-ios/ios/PRIVACY.md"
const SUPPORT := "https://github.com/vaguiarl/Xochi/issues"

var hud
var level
var heading := Label.new()
var reader := RichTextLabel.new()
var links := HBoxContainer.new()
var licenses := HBoxContainer.new()

func build(game_hud) -> void:
	hud = game_hud
	level = hud.level
	add_theme_constant_override("separation", 16)
	var header := HBoxContainer.new()
	add_child(header)
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.add_theme_font_override("font", hud._hud_font(hud.TITLE))
	heading.add_theme_font_size_override("font_size", 44)
	heading.add_theme_color_override("font_color", hud.CREAM)
	header.add_child(heading)
	hud._action(header, "HelpBack", level.words("Back", "Volver"), _back).custom_minimum_size.x = 142
	reader.name = "HelpText"
	reader.custom_minimum_size = Vector2(900, 428)
	reader.add_theme_font_override("normal_font", hud._hud_font(hud.BODY))
	reader.add_theme_font_size_override("normal_font_size", 25)
	reader.add_theme_color_override("default_color", hud.CREAM)
	reader.gui_input.connect(_scroll)
	add_child(reader)
	for row in [links, licenses]:
		row.add_theme_constant_override("separation", 12)
		add_child(row)
	_action(links, "Policy", level.words("Privacy policy", "Política de privacidad"), _open.bind(POLICY))
	_action(links, "Support", level.words("GitHub support", "Ayuda en GitHub"), _open.bind(SUPPORT))
	_action(links, "Licenses", level.words("Licenses", "Licencias"), _show_engine)
	_action(licenses, "Engine", "Godot", _show_engine)
	_action(licenses, "Fonts", level.words("Fonts", "Fuentes"), _show_fonts)
	_action(licenses, "Libraries", level.words("Libraries", "Bibliotecas"), _show_libraries)
	_show_help()

func _action(row: HBoxContainer, id: String, caption: String, callback: Callable) -> void:
	hud._action(row, id, caption, callback).size_flags_horizontal = Control.SIZE_EXPAND_FILL

func _scroll(event: InputEvent) -> void:
	# Native touches arrive directly because the game disables mouse emulation.
	if event is InputEventScreenDrag:
		reader.get_v_scroll_bar().value -= event.relative.y
		reader.accept_event()

func _back() -> void:
	if licenses.visible:
		_show_help()
	else:
		hud.show_card(false)

func _open(url: String) -> void:
	if OS.shell_open(url) != OK:
		_page(level.words("Open in your browser", "Abre el enlace en tu navegador"), false)
		reader.add_text(url)

func _page(title: String, show_licenses := true) -> void:
	heading.text = title
	links.visible = not show_licenses
	licenses.visible = show_licenses
	reader.clear()
	reader.get_v_scroll_bar().value = 0

func _section(title: String, text: String) -> void:
	reader.push_color(hud.HONEY)
	reader.add_text(title + "\n")
	reader.pop()
	reader.add_text(text + "\n\n")

func _show_help() -> void:
	_page(level.words("Help & privacy", "Ayuda y privacidad"), false)
	_section(level.words("Contact us", "Contacto"), level.words(
			"Tell us where you got stuck. GitHub reports are public. Leave out private details.",
			"Cuéntanos dónde te atascaste. Los reportes en GitHub son públicos. Evita incluir datos personales."))
	_section(level.words("Your game", "Tu partida"), level.words(
			"We collect no player data. Your progress, settings, best times and practice counts stay on this device until you delete the app.",
			"No recopilamos datos de jugadores. Tus avances, ajustes, récords y prácticas se guardan aquí hasta que elimines la app."))
	_section(level.words("Optional voice controls", "Controles de voz opcionales"), level.words(
			"Speech recognition and Apple Intelligence run on this device. Xochi never saves audio, transcripts or typed phrases. Manage permissions in Settings.",
			"El reconocimiento de voz y Apple Intelligence funcionan aquí. Xochi no guarda audio, transcripciones ni frases escritas. Cambia los permisos en Configuración."))

func _show_engine() -> void:
	_page("Godot Engine")
	reader.add_text(Engine.get_license_text())

func _show_fonts() -> void:
	_page(level.words("Font licenses", "Licencias de fuentes"))
	for font in ["Cormorant", "Nunito"]:
		_section(font, FileAccess.get_file_as_string("res://assets/%s-OFL.txt" % font))

func _show_libraries() -> void:
	_page(level.words("Godot libraries", "Bibliotecas de Godot"))
	var notices := PackedStringArray()
	for component in Engine.get_copyright_info():
		notices.append(component.name)
		for part in component.parts:
			notices.append("\n".join(part.copyright))
			notices.append(part.license)
		notices.append("")
	var terms := Engine.get_license_info()
	for license_name in terms:
		notices.append(license_name)
		notices.append(terms[license_name])
		notices.append("")
	reader.add_text("\n".join(notices))
