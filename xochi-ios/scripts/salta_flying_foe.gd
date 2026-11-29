extends Node2D

enum Contact { NONE, STOMP, HIT }

# Test Xochi's feet against the painted torso, expanded by her body size.
# The wings, sword and antennae leave room for a near miss.
const TOP := -16.0
const BOTTOM := 16.0 + 45.0
const REACH := 17.0 + 10.0

var defeated := false
var previous_position := Vector2.ZERO

func reset_flight() -> void:
	defeated = false
	previous_position = position
	show()

func defeat() -> void:
	defeated = true
	hide()

func contact(previous_feet: Vector2, feet: Vector2, falling: bool) -> Contact:
	if defeated: return Contact.NONE
	var start := previous_feet - previous_position
	var finish := feet - position
	if maxf(start.y, finish.y) < TOP or minf(start.y, finish.y) > BOTTOM:
		return Contact.NONE
	var dy := finish.y - start.y
	var enter := 0.0
	var leave := 1.0
	if not is_zero_approx(dy):
		var at_top := (TOP - start.y) / dy
		var at_bottom := (BOTTOM - start.y) / dy
		enter = clampf(minf(at_top, at_bottom), 0.0, 1.0)
		leave = clampf(maxf(at_top, at_bottom), 0.0, 1.0)
		if falling and feet.y > previous_feet.y and start.y <= TOP and dy > 0.0:
			if absf(lerpf(start.x, finish.x, at_top)) <= REACH:
				return Contact.STOMP
	var first_x := lerpf(start.x, finish.x, enter)
	var last_x := lerpf(start.x, finish.x, leave)
	if maxf(first_x, last_x) >= -REACH and minf(first_x, last_x) <= REACH:
		return Contact.HIT
	return Contact.NONE
