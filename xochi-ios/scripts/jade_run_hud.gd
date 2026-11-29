extends "res://scripts/flower_run_hud.gd"

func refresh_control_tip() -> void:
	if level.campaign.button_controls:
		opening_tip = level.words("Steer toward a nearby deck to hop across. Pull down to brake.\nTap Salta for roofs. Tap again in the air.",
				"Acércate a una cubierta para saltar. Tira hacia abajo para frenar.\nToca Salta para subir al techo. Repite en el aire.")
	else:
		opening_tip = level.words("Tap to run. Steer toward a nearby deck and Xochi hops across.\nFlick up for roofs. Flick again in the air. Pull down to brake.",
				"Toca para correr. Guía a Xochi hacia una cubierta cercana y saltará.\nDesliza hacia arriba para subir al techo. Repite en el aire. Tira hacia abajo para frenar.")
	route_tip = level.words("Steer right to hop the decks. Stomp the jade crow on the left.",
			"Ve a la derecha para saltar entre barcos. Cae sobre el cuervo de jade a la izquierda.")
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
	if level.delivery_leg == last_leg and passed == last_passed: return
	last_leg = level.delivery_leg
	last_passed = passed
	mark.petals = ROSE
	mark.queue_redraw()
	order.text = level.words("DAHLIAS", "DALIAS")
	if last_leg == 2:
		instruction.text = level.words("Drag down to return to Amor", "Tira hacia abajo para volver a Amor") if passed else level.words("Land on Amor’s roof", "Cae en el techo de Amor")
	else:
		instruction.text = level.words("Deliver to the fiesta", "Entrega en la fiesta")
