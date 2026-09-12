extends "res://scripts/rescue_main.gd"
## Chapter two: Spanish color clues operate real lanterns; travel stays optional
## guidance plus authoritative touch physics. No inherited rescue lesson gates.
const STOPS := ["home","quay","lupita","garden","blue","reeds","island","frida","landing","pink","bridge","esperanza"]
const POINTS := {"home":Vector2(160,555),"quay":Vector2(410,555),"garden":Vector2(900,555),"blue":Vector2(1170,425),"reeds":Vector2(1360,555),"island":Vector2(1640,475),"landing":Vector2(2240,555),"pink":Vector2(2460,425),"bridge":Vector2(2730,555)}
const SHRINES := ["home","blue","pink"]
const COLOR_NAMES := ["amarillo","azul","rosa"]
const LIGHT_COLORS := [Color("ffd678"),Color("89cfff"),Color("ffadd8")]
var lit: Array[String] = []
var color_buttons: Array[Button] = []
var current_shrine := ""
var last_shrine := ""
var sparkle := 0.0
var wrong_color := -1
var shrine_hint := false
var practice_spoken := 0
var practice_choices := 0

func _ready() -> void:
	super._ready()
	scenery.texture = load("res://assets/canal-moonwake.png")
	music.stop()
	var song = load("res://assets/audio/music/music_night.ogg")
	song.loop = true
	music.stream = song
	music.play()

func _build_world() -> void:
	super._build_world()
	for child in world.get_children():
		if child.get_script()==load("res://scripts/platform.gd"): child.free()
	for spec in [[0,555,460],[850,555,600],[1040,425,250],[1550,475,180],[2150,555,650],[2350,425,230]]:
		var platform = load("res://scripts/platform.gd").new()
		platform.configure(Rect2(spec[0],spec[1],spec[2],20),false)
		platform.modulate = Color("a1b8d5")
		world.add_child(platform)
	var specs := {"lupita":[Vector2(570,530),Vector2(750,530),"La Luna"],"frida":[Vector2(1900,505),Vector2(2070,505),"La Estrella"],"esperanza":[Vector2(2940,555),Vector2(2940,555),"Esperanza"]}
	for id in specs:
		boats[id].start = specs[id][0]
		boats[id].end = specs[id][1]
		boats[id].display_name = specs[id][2]
		boats[id].reset_state()
	for friend in friends.values():
		friend.joined = true
		friend.follow_index = friends.values().find(friend)

func _show_menu() -> void:
	get_tree().paused = false
	current_screen = "menu"
	playing = false
	finished = false
	player.active = false
	guard.active = false
	plan.clear()
	controller.cancel_guidance()
	_new_context()
	if is_instance_valid(hud): hud.hide()
	var column := _center_card(850)
	_copy(column,"La noche de los faroles",54,true)
	_copy(column,tr2("CHAPTER TWO · XOCHIMILCO MOONWAKE","CAPÍTULO DOS · XOCHIMILCO MOONWAKE"),22)
	_copy(column,tr2("The friends are safe, but the fiesta has gone dark.\nCalabrija needs your words to bring back the light.","Los amigos están a salvo, pero la fiesta está a oscuras.\nCalabrija necesita tus palabras para devolver la luz."),27)
	var begin := _button(tr2("Light the way","Ilumina el camino"),_show_intro,true)
	begin.name = "Begin"
	column.add_child(begin)
	column.add_child(_button(tr2("Back to the rescue","Volver al rescate"),_return_to_rescue))

func _show_intro() -> void:
	current_screen = "intro"
	var column := _center_card(900)
	_copy(column,tr2("Three lanterns. One way home.","Tres faroles. Un camino a casa."),43,true)
	_copy(column,tr2("Reach each lantern garden. Listen to its Spanish color clue,\nthen choose or say the color to light the way.","Llega a cada jardín de faroles. Escucha la pista de color\ny elige o di el color para iluminar el camino."),27)
	_copy(column,tr2("La Luna and La Estrella carry you over deeper water.\nThe upper gardens need your second jump.","La Luna y La Estrella te cruzan por aguas profundas.\nLos jardines altos necesitan tu segundo salto."),25)
	_copy(column,tr2("A crow still patrols below. Hide by the lanterns,\nor say “mira allá” to send Calabrija to the bell.","Un cuervo patrulla abajo. Escóndete junto a los faroles\no di «mira allá» para llamar a Calabrija a la campana."),25)
	_copy(column,tr2("Swipe to move · Swipe up twice to double-jump\nTap a destination, then Guide · Speak at a refuge", "Desliza para moverte · Desliza arriba dos veces para doble salto\nElige un destino y pulsa Guiar · Habla en un refugio"),22)
	var begin := _button(tr2("Let's wake the lights","Despertemos las luces"),_start_journey,true)
	begin.name = "StartJourney"
	column.add_child(begin)

func _start_journey() -> void:
	lit.clear()
	practice_spoken = 0
	practice_choices = 0
	super._start_journey()
	rescued_ids.assign(["baby_one","rabbit","baby_two"])
	for friend in friends.values():
		friend.joined = true
		friend.follow_index = friends.values().find(friend)
	checkpoint = POINTS.home
	selected = "home"
	_load_night()
	player.reset_at(world.to_global(checkpoint))
	for friend in friends.values(): friend.position = checkpoint-Vector2((friend.follow_index+1)*34,12)
	guard.configure(Vector2(1240,555))
	guard.active = false
	current_shrine = ""
	last_shrine = ""
	_build_hud()
	_status(tr2("Calabrija: The fiesta is dark! Start with the lantern beside us.","Calabrija: ¡La fiesta está a oscuras! Empieza con el farol de aquí."),7)

func _rescue(_id: String) -> void: pass
func _save_rescue() -> void: pass
func _load_rescue() -> void: pass

func _process(delta: float) -> void:
	elapsed += delta
	sparkle = maxf(0,sparkle-delta)
	bell_pulse = maxf(0,bell_pulse-delta)
	example_duck_time = maxf(0,example_duck_time-delta)
	if playing and not finished:
		camera_x = move_toward(camera_x,clampf(player.position.x-490,0,2170),delta*maxf(500,absf(player.position.x-490-camera_x)*4))
		_layout_world()
		scenery.scroll = camera_x
		current_shrine = _near_shrine()
		if current_shrine!=last_shrine:
			last_shrine = current_shrine
			shrine_hint = false
			_build_hud()
		guard.target_hidden = _in_cover()
		guard.active = not lit.is_empty() and not retrying and not departing
		var far_bank: bool = player.position.x>=2150
		if far_bank!=final_guard:
			final_guard = far_bank
			guard.configure(Vector2(2600 if far_bank else 1240,555))
		guard.bank_min = 2150 if final_guard else 850
		guard.bank_max = 2800 if final_guard else 1450
		var busy: bool = voice.listening or voice.requesting or voice.interpreting
		_freeze_encounter(busy)
		if is_instance_valid(mic_button): mic_button.text = tr2("Cancel","Cancelar") if busy else tr2("Speak","Hablar")
		music.volume_db = move_toward(music.volume_db,-80 if not save.data.music else (-19 if busy or example_duck_time>0 else -9),delta*18)
		calabrija.position = calabrija.position.lerp(player.position+Vector2(85,-165) if bell_pulse<=0 else guard.position+Vector2(130,-130),minf(1,delta*3))
		if not retrying and not departing and (player.position.y>765 or player.position.x<10): _retry()
		if not busy and not retrying and not departing: _advance_plan(delta)
		if not departing and _aboard("esperanza"): _begin_departure()
		if departing:
			departure_time += delta
			if departure_time>3.2: _finish()
		_update_markers()
	if status_left>0:
		status_left -= delta
		if status_left<=0:
			status_text = ""
			_refresh_status()
	queue_redraw()

func _near_shrine() -> String:
	if not player.is_on_floor(): return ""
	for id in SHRINES:
		if player.position.distance_to(POINTS[id])<80: return id
	return ""

func _in_cover() -> bool:
	if player.position.x<460: return true
	if not _near_shrine().is_empty(): return true
	for id in ["garden","reeds","island","landing","bridge"]:
		if player.is_on_floor() and player.position.distance_to(POINTS[id])<52: return true
	return false

func _safe_planning() -> bool:
	return player.is_on_floor() and (_in_cover() or _aboard("lupita") or _aboard("frida") or _aboard("esperanza"))

func _destination(id: String) -> Vector2:
	if boats.has(id): return boats[id].position
	return POINTS.get(id,player.position)

func _name_for(id: String) -> String:
	if boats.has(id): return boats[id].display_name
	return {"home":"Jardín del alba","quay":"Embarcadero","garden":"Juncos","blue":"Jardín del cielo","reeds":"Refugio","island":"Chinampa","landing":"Muelle","pink":"Jardín de flores","bridge":"Puente"}.get(id,id)

func _next_shrine() -> String:
	for id in SHRINES:
		if id not in lit: return id
	return "esperanza"

func _cue() -> Dictionary:
	var shrine := current_shrine if not current_shrine.is_empty() else _next_shrine()
	if shrine=="esperanza": return {"phrase":"¡A la fiesta! Al bote.","meaning":"To the fiesta! Board Esperanza with your friends."}
	var color_index := SHRINES.find(shrine)
	return {"phrase":"Enciende el farol "+COLOR_NAMES[color_index]+".","meaning":"Light the "+["yellow","blue","pink"][color_index]+" lantern. Reach the garden, then choose its color."}

func submit_intent(intent: String, language := "es", source := "touch", expected_generation := -1) -> bool:
	if not playing or finished or retrying or departing or get_tree().paused: return false
	if expected_generation>=0 and expected_generation!=generation: return false
	if intent.begins_with("light_"):
		return _light(intent.trim_prefix("light_"),language,source)
	if intent in ["luna","estrella"]:
		selected = "lupita" if intent=="luna" else "frida"
		intent = "boat"
	if intent in ["lupita","frida","esperanza"]:
		selected = intent
		intent = "boat"
	if intent=="bridge": selected = "bridge" if player.position.x>2000 else "reeds"
	if intent=="boat" and not boats.has(selected): selected = "lupita" if player.position.x<850 else ("frida" if player.position.x<2150 else "esperanza")
	if intent=="distract":
		if player.position.x<850:
			_status(tr2("The bell is across the water.","La campana está al otro lado."),4)
			return false
		_new_context()
		guard.distract("bell")
		bell_pulse = 1.5
		_status(tr2("Calabrija rings! The crow looks away.","¡Calabrija toca! El cuervo mira hacia allá."),4)
		return true
	_new_context()
	plan.clear()
	controller.wait_here()
	pending_answer.clear()
	if intent in ["wait","behind_boat"]:
		_status(tr2("Espera. Wait here and watch his patrol.","Espera. Quédate aquí y observa su patrulla."),4)
		return true
	if intent not in ["come","boat","jump","now","bridge"]: return false
	_make_plan(selected)
	_status(tr2("Destination: ","Destino: ")+_name_for(selected),4)
	return not plan.is_empty()

func _light(color: String, language: String, source: String) -> bool:
	if current_shrine.is_empty():
		_status(tr2("Reach a lantern garden before choosing a color.","Llega a un jardín de faroles antes de elegir un color."),4)
		return false
	var index := SHRINES.find(current_shrine)
	if color!=COLOR_NAMES[index]:
		shrine_hint = true
		wrong_color = COLOR_NAMES.find(color)
		sparkle = .7
		_status(tr2("That lantern flickers. Listen to the color again; you can retry here.","Ese farol parpadea. Escucha el color otra vez; puedes intentarlo aquí."),5)
		return false
	if current_shrine in lit:
		_status(tr2("This garden is already glowing. On to the next!","Este jardín ya brilla. ¡Al siguiente!"),4)
		return true
	_new_context()
	plan.clear()
	controller.wait_here()
	lit.append(current_shrine)
	checkpoint = POINTS[current_shrine]
	if source=="voice" and language=="es": practice_spoken += 1
	if source=="touch" and not shrine_hint: practice_choices += 1
	save.record("light_"+color,source,language,shrine_hint)
	save.write_save()
	wrong_color = -1
	sparkle = 2
	selected = "lupita" if current_shrine=="home" else ("frida" if current_shrine=="blue" else "esperanza")
	_save_night()
	_build_hud()
	_status(tr2("¡Brilla! The garden wakes · ","¡Brilla! El jardín despierta · ")+str(lit.size())+"/3",5)
	return true

func _make_plan(id: String) -> void:
	if id not in STOPS: return
	var nearest := -1
	var distance := INF
	for i in STOPS.size():
		var point := _destination(STOPS[i])
		if boats.has(STOPS[i]) and not _aboard(STOPS[i]): continue
		if absf(point.y-player.position.y)>50: continue
		var d := point.distance_to(player.position)
		if d<distance:
			distance = d
			nearest = i
	if nearest<0 or distance>330:
		_guidance_failed("not_ready")
		return
	var target := STOPS.find(id)
	# First regain the nearest grounded refuge if touch stopped between stops.
	if not boats.has(STOPS[nearest]) and distance>12:
		plan.append({"point":_destination(STOPS[nearest]),"jump":absf(_destination(STOPS[nearest]).y-player.position.y)>8})
	var direction := 1 if target>nearest else -1
	while nearest!=target:
		var from: String = STOPS[nearest]
		var to: String = STOPS[nearest+direction]
		if boats.has(to): plan.append({"board":to})
		else:
			if boats.has(from):
				plan.append({"ride":from,"near":boats[from].end if direction>0 else boats[from].start})
			var a := _destination(from)
			var b := _destination(to)
			var jump := boats.has(from) or absf(a.y-b.y)>8 or (from=="reeds" and to=="island") or (from=="island" and to=="reeds")
			plan.append({"point":b,"jump":jump})
		nearest += direction
	if plan.is_empty(): _recommend_destination()

func _recommend_destination() -> void:
	if _aboard("lupita"): selected = "blue"
	elif _aboard("frida"): selected = "pink"
	elif not current_shrine.is_empty() and current_shrine not in lit: selected = current_shrine
	else: selected = _next_shrine()
	_build_hud()

func _finish_interrupted_retry() -> void:
	if not retrying: return
	retrying = false
	for boat in boats.values(): boat.reset_state()
	player.reset_at(world.to_global(checkpoint))
	player.active = true
	final_guard = checkpoint.x>=2150
	guard.configure(Vector2(2600 if final_guard else 1240,555))
	selected = _next_shrine()
	_build_hud()

func _hear() -> void:
	voice.speak_example(_cue().phrase if _next_shrine()!="esperanza" else "Al bote")
	example_duck_time = 3.2
	_status(_cue().phrase,5)
func _meaning() -> void:
	shrine_hint = true
	_status(_cue().meaning,8)

func _begin_departure() -> void:
	if lit.size()!=3:
		if status_left<=0:
			selected = _next_shrine()
			_build_hud()
			_status(tr2("The way is still dark. Return to ","El camino sigue oscuro. Vuelve a ")+_name_for(selected),6)
		return
	super._begin_departure()

func _finish() -> void:
	finished = true
	current_screen = "ending"
	player.active = false
	player.clear_input()
	guard.active = false
	_new_context()
	_save_night()
	scenery.completed = true
	if is_instance_valid(hud): hud.hide()
	var column := _center_card(850)
	_copy(column,"¡Que viva la luz!",55,true)
	_copy(column,tr2("The canal shines again. Rabbitbrije dances,\nthe little ones chirp, and the fiesta finds its song.","El canal vuelve a brillar. Rabbitbrije baila,\nlos pequeños cantan y la fiesta encuentra su canción."),27)
	_copy(column,"Amarillo · Azul · Rosa",34,true)
	_copy(column,tr2("Colors chosen without a translation: ","Colores elegidos sin traducción: ")+str(practice_choices)+"/3\n"+tr2("Spoken Spanish practice: ","Práctica oral en español: ")+str(practice_spoken),24)
	column.add_child(_button(tr2("Another moonlit journey","Otro viaje bajo la luna"),_start_journey,true))
	column.add_child(_button(tr2("Back to chapter one","Volver al capítulo uno"),_return_to_rescue))

func _return_to_rescue() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file("res://companion.tscn")

func _save_night() -> void:
	var file := FileAccess.open(save.save_path+".moonwake.tmp",FileAccess.WRITE)
	if file==null: return
	file.store_string(JSON.stringify({"version":1,"lit":lit,"checkpoint":[checkpoint.x,checkpoint.y],"completed":finished,"choices":practice_choices,"spoken":practice_spoken}))
	file.flush()
	file.close()
	DirAccess.rename_absolute(ProjectSettings.globalize_path(save.save_path+".moonwake.tmp"),ProjectSettings.globalize_path(save.save_path+".moonwake"))

func _load_night() -> void:
	var path: String = save.save_path+".moonwake"
	if not FileAccess.file_exists(path): return
	var data = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not data is Dictionary or data.get("version")!=1 or data.get("completed",false): return
	if not data.get("lit") is Array or not data.get("checkpoint") is Array or data.checkpoint.size()!=2: return
	for value in data.checkpoint:
		if not (value is int or value is float): return
	var point := Vector2(float(data.checkpoint[0]),float(data.checkpoint[1]))
	if not point.is_finite(): return
	var valid := false
	for id in SHRINES:
		if point==POINTS[id]: valid = true
	if not valid: return
	for id in data.lit:
		if id in SHRINES and id not in lit: lit.append(id)
	checkpoint = point
	for key in ["choices","spoken"]:
		var value = data.get(key,0)
		if not (value is int or value is float) or value<0 or value>3 or value!=floor(value): data[key] = 0
	practice_choices = int(data.get("choices",0))
	practice_spoken = int(data.get("spoken",0))
	selected = _next_shrine()

func _build_hud() -> void:
	if is_instance_valid(hud):
		ui.remove_child(hud)
		hud.queue_free()
	hud = Control.new()
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(hud)
	var safe := _safe_rect()
	var left := maxf(65,safe.position.x+12)
	var width := safe.end.x-left-65
	var header := PanelContainer.new()
	header.position = Vector2(left,18)
	header.size = Vector2(width-145,134)
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_theme_stylebox_override("panel",_style(Color(.04,.07,.17,.94),18))
	hud.add_child(header)
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_child(column)
	progress_label = _label(tr2("Light the gardens","Ilumina los jardines")+" · "+str(lit.size())+"/3",22,GOLD)
	column.add_child(progress_label)
	phrase_label = _label(_cue().phrase,34,CREAM,true)
	column.add_child(phrase_label)
	column.add_child(_label(tr2("Destination: ","Destino: ")+_name_for(selected),22))
	var pause := _button(tr2("Pause","Pausa"),_pause)
	pause.name = "Pause"
	pause.position = Vector2(left+width-135,18)
	hud.add_child(pause)
	status_label = _label("",22)
	status_label.position = Vector2(left,162)
	status_label.size = Vector2(width,60)
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var backing := Panel.new()
	backing.position = status_label.position-Vector2(8,3)
	backing.size = status_label.size+Vector2(16,6)
	backing.mouse_filter = Control.MOUSE_FILTER_IGNORE
	backing.add_theme_stylebox_override("panel",_style(Color(.04,.07,.17,.94),12))
	hud.add_child(backing)
	hud.add_child(status_label)
	color_buttons.clear()
	if not current_shrine.is_empty() and current_shrine not in lit:
		var colors := HBoxContainer.new()
		colors.position = Vector2(left,238)
		colors.add_theme_constant_override("separation",12)
		hud.add_child(colors)
		for i in 3:
			var button := _button(COLOR_NAMES[i].capitalize(),func(): submit_intent("light_"+COLOR_NAMES[i],"es","touch"))
			button.name = "Color_"+COLOR_NAMES[i]
			button.custom_minimum_size = Vector2(170,70)
			colors.add_child(button)
			color_buttons.append(button)
	var row := HBoxContainer.new()
	row.position = Vector2(left,get_viewport_rect().size.y-108)
	row.size = Vector2(width,90)
	row.add_theme_constant_override("separation",8)
	hud.add_child(row)
	hear_button = _button(tr2("Hear","Oír"),_hear)
	hear_button.name = "Hear"
	row.add_child(hear_button)
	mic_button = _button(tr2("Speak","Hablar"),_toggle_mic)
	mic_button.name = "Speak"
	row.add_child(mic_button)
	choice_buttons.clear()
	for spec in [[tr2("Guide","Guiar"),"come"],["Espera","wait"],["Mira allá","distract"]]:
		var button := _button(spec[0],func(): submit_intent(spec[1],"es","touch"),spec[1]=="come")
		button.name = "Action_"+spec[1]
		row.add_child(button)
		choice_buttons.append(button)
	row.add_child(_button("?",_meaning))
	markers.clear()
	for id in STOPS:
		var marker := _button(_name_for(id),func():
			selected = id
			plan.clear()
			controller.wait_here()
			_new_context()
			_build_hud())
		marker.name = "Destination_"+id
		marker.custom_minimum_size = Vector2(112,50)
		marker.add_theme_font_size_override("font_size",19)
		hud.add_child(marker)
		markers[id] = marker
	_update_markers()
	_refresh_status()

func _update_markers() -> void:
	for id in markers:
		var marker: Button = markers[id]
		var point: Vector2 = world.get_global_transform_with_canvas()*_destination(id)
		marker.position = point+Vector2(-marker.size.x/2,-210 if boats.has(id) else -130)
		marker.visible = point.x>100 and point.x<get_viewport_rect().size.x-100 and id!=current_shrine
		marker.modulate = Color("ffe09d") if selected==id else Color.WHITE

func _refresh_status() -> void:
	if is_instance_valid(status_label): status_label.text = status_text if not status_text.is_empty() else tr2("Hear the Spanish clue. Reach the garden, then choose its lantern color. ? reveals the meaning.","Escucha la pista. Llega al jardín y elige el color del farol. ? muestra el significado.")

func _draw() -> void:
	if not is_instance_valid(world): return
	for id in SHRINES:
		var point: Vector2 = POINTS[id]
		var index := SHRINES.find(id)
		var glowing: bool = id in lit
		if glowing:
			for ring in range(6,0,-1):
				draw_circle(point+Vector2(0,-60),ring*24,Color(LIGHT_COLORS[index],.012*(7-ring)))
		for i in 3:
			var p := point+Vector2((i-1)*39,-62)
			draw_line(p+Vector2(0,60),p-Vector2(0,20),Color("626078"),3,true)
			var color: Color = LIGHT_COLORS[i] if glowing and i==index else LIGHT_COLORS[i]*Color(.4,.4,.5,1)
			if id==current_shrine and sparkle>0 and i==wrong_color: color = LIGHT_COLORS[i]*(.5+sin(elapsed*24)*.3)
			draw_style_box(_style(color,7),Rect2(p-Vector2(12,16),Vector2(24,30)))
			# Symbols as well as colors distinguish the lanterns.
			if i==0: draw_circle(p,5,CREAM)
			elif i==1: draw_colored_polygon(PackedVector2Array([p+Vector2(0,-7),p+Vector2(6,5),p+Vector2(-6,5)]),CREAM)
			else: draw_rect(Rect2(p-Vector2(5,5),Vector2(10,10)),CREAM)
		if glowing:
			for i in 14:
				var p := point+Vector2(sin(elapsed+i*2)*65,-30-fposmod(elapsed*24+i*19,145))
				draw_circle(p,2.2,LIGHT_COLORS[index])
	for id in ["garden","reeds","landing","bridge"]:
		var p: Vector2 = POINTS[id]
		for i in 9:
			var bottom := p+Vector2((i-4)*9,5)
			draw_line(bottom,bottom+Vector2(sin(elapsed+i)*4,-58-i%3*9),Color("68897c"),3,true)
	for x in [1390,2750]:
		var p := Vector2(x,390)
		draw_line(p-Vector2(0,25),p+Vector2(0,163),Color("82718d"),4)
		draw_circle(p,16,GOLD)
		draw_string(body_font,p+Vector2(-40,-30),"Mira allá",HORIZONTAL_ALIGNMENT_LEFT,-1,21,CREAM)
