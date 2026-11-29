extends "res://scripts/flower_run_hud.gd"

func refresh_control_tip() -> void:
	if level.campaign.button_controls:
		opening_tip = level.words("Touch the stick to start. Steer sideways, pull down to brake.\nTap Salta to jump. Tap again in the air.",
				"Toca la palanca para empezar. Muévela a los lados o tira hacia abajo para frenar.\nToca Salta para saltar. Repite en el aire.")
	else:
		opening_tip = level.words("Tap to start. Xochi runs. Drag sideways to steer, down to brake.\nFlick up to jump. Flick again in the air.",
				"Toca para empezar. Xochi corre sola. Arrastra a los lados o hacia abajo para frenar.\nDesliza rápido hacia arriba para saltar. Repite en el aire.")
	route_tip = level.words("Decks on the right. Stomp the jade crow on the left.",
			"Cubiertas a la derecha. Cae sobre el cuervo de jade a la izquierda.")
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
