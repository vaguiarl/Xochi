extends "res://tests/moonwake_route_spec.gd"
func tap(id: String) -> void:
	if id.begins_with("Action_"):
		game.voice.submit_text({"Action_come":"ven","Action_distract":"look over there","Action_wait":"espera"}[id])
		await ticks(8)
	elif id.begins_with("Color_"):
		game.voice.submit_text({"Color_amarillo":"enciende el farol amarillo","Color_azul":"blue","Color_rosa":"rosa"}[id])
		await ticks(8)
	else: await super.tap(id)
