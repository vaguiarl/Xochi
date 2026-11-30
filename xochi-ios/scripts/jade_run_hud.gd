extends "res://scripts/flower_run_hud.gd"

var last_section := -1

func refresh_control_tip() -> void:
	if level.campaign.button_controls:
		opening_tip = level.words("Steer toward a nearby deck to hop across. Pull down to brake.\nTap Salta for roofs. Tap again in the air.",
				"Acércate a una cubierta para saltar. Tira hacia abajo para frenar.\nToca Salta para subir al techo. Repite en el aire.")
	else:
		opening_tip = level.words("Tap to run. Steer toward a nearby deck and Xochi hops across.\nFlick up for roofs. Flick again in the air. Pull down to brake.",
				"Toca para correr. Guía a Xochi hacia una cubierta cercana y saltará.\nDesliza hacia arriba para subir al techo. Repite en el aire. Tira hacia abajo para frenar.")
	route_tip = level.words("Steer to the right bank for decks, the left bank for the jade crow.",
			"Barcos en la orilla derecha. Cuervo de jade en la izquierda.")
	if not level.player.canal_controls:
		if level.campaign.button_controls:
			opening_tip = level.words("Push right to start. Pull left to brake or back up.\nTap Salta for the roof. Tap again in the air.", "Empuja a la derecha para empezar. Tira a la izquierda para frenar o retroceder.\nToca Salta para subir al techo. Repite en el aire.")
		else:
			opening_tip = level.words("Tap to run. Pull left to brake or back up.\nFlick up for the roof. Flick again in the air.", "Toca para correr. Tira a la izquierda para frenar o retroceder.\nDesliza hacia arriba para subir al techo. Repite en el aire.")
		route_tip = level.words("Jump for Amor’s roof and the dahlias.", "Salta al techo de Amor para recoger las dalias.")
	_set_guide_text(opening_tip)

func refresh() -> void:
	var tenths := floori(level.delivery_elapsed * 10.0)
	if tenths != last_tenth:
		last_tenth = tenths
		remaining.text = "%.1f s" % (tenths * .1)
	var ready: bool = not level.auto_run_started and not level.retrying
	var hit_tip: bool = level.delivery_elapsed < contact_tip_until and not ready
	guide.visible = ready or hit_tip or level.delivery_elapsed < 1.8
	if ready:
		contact_tip_until = -1.0
		_set_guide_text(opening_tip)
	elif hit_tip:
		_set_guide_text(contact_tip)
	elif guide.visible:
		_set_guide_text(route_tip)
	var passed := _passed_target(level.delivery_leg)
	var x: float = level.player.position.x
	var section := 0
	if level.delivery_leg == 3:
		if x >= 7450: section = 4
		elif x >= 4960: section = 3
		elif x >= 3420: section = 2
		else: section = 1
	if level.delivery_leg == last_leg and passed == last_passed and section == last_section: return
	last_section = section
	last_leg = level.delivery_leg
	last_passed = passed
	mark.petals = ROSE
	mark.queue_redraw()
	order.text = level.words("DAHLIAS", "DALIAS")
	if last_leg == 2:
		instruction.text = level.words("Land on Amor’s roof", "Cae en el techo de Amor")
		if passed:
			instruction.text = level.words("Drag down to return to Amor", "Tira hacia abajo para volver a Amor") if level.player.canal_controls else level.words("Pull left to return to Amor", "Tira a la izquierda para volver a Amor")
	else:
		order.text = level.words("CARRY THE DAHLIAS", "LLEVA LAS DALIAS")
		match section:
			1:
				instruction.text = level.words("Follow the boats to the left", "Sigue los barcos a la izquierda") if level.depth.active else level.words("Keep running across the decks", "Sigue corriendo por las cubiertas")
			2:
				instruction.text = level.words("Left deck · right jade crow", "Cubierta izquierda · cuervo derecho") if level.depth.active else level.words("Jump onto the jade crow’s helmet", "Salta sobre el casco del cuervo de jade")
			3:
				instruction.text = level.words("Bear right toward the band", "Ve a la derecha hacia el mariachi") if level.depth.active else level.words("Run along the boats toward the band", "Corre por los barcos hacia el mariachi")
			4: instruction.text = level.words("Jump from the bow to the fiesta", "Salta de la proa a la fiesta")
			_: instruction.text = level.words("Dahlias delivered", "Dalias entregadas")
