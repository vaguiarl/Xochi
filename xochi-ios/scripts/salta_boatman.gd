extends Node2D
## An articulated trajinero at the stern. Feet stay on the wood; both hands
## grip the same shaft, whose submerged tip stays behind when the hull advances.
const TROUSERS := Color("243d48")
const TROUSER_LIGHT := Color("486269")
const LINEN := Color("f2d7a4")
const SHIRT_SHADE := Color("ad936d")
const SKIN := Color("bf794c")
const SKIN_LIGHT := Color("e8ab72")
const DARK := Color("382f33")

func _physics_process(_delta: float) -> void:
	if not get_parent().frozen: queue_redraw()

func _draw() -> void:
	var boat = get_parent()
	var t: float = boat.stroke_age()
	var idle_tip := Vector2(30.0, -5.0 + sin(boat.clock * 1.8) * 1.5)
	var tip := idle_tip
	var lean := -1.0 + sin(boat.clock * 1.8) * .8
	var bend := 0.0
	var wet := 0.0
	if t < boat.STROKE_END:
		var plant := smoothstep(0, boat.PLANT_SECONDS, t)
		var advance := smoothstep(0, boat.PUSH_SECONDS, t - boat.PLANT_SECONDS)
		var lift := smoothstep(0, .48, t - boat.PLANT_SECONDS - boat.PUSH_SECONDS)
		var recover := smoothstep(.12, 1.05, t - boat.PLANT_SECONDS - boat.PUSH_SECONDS)
		# Forward reach, braced hips, then lift and swing the pole clear of the water.
		tip = idle_tip.lerp(Vector2(29, 18), plant)
		tip.x -= boat.PUSH_DISTANCE * advance
		tip.y -= 15 * lift
		tip = tip.lerp(idle_tip, recover)
		lean = lerpf(lerpf(lean, 8, plant) - 18 * advance, lean, recover)
		bend = (4 * plant + 3 * sin(advance * PI)) * (1 - recover)
		wet = plant * (1 - lift)
		_draw_wake(advance, recover)
	if wet > .02:
		for i in 2:
			var radius := 4.0 + i * 4.0 + fposmod(t * 11, 4)
			draw_set_transform(tip, 0, Vector2(1, .27))
			draw_arc(Vector2.ZERO, radius, .12, PI * 1.85, 14, Color(.80, .99, .94, wet * (.75 - i * .23)), 2.1, true)
		draw_set_transform(Vector2.ZERO)

	var hip := Vector2(lean * .27, -20 + bend * .6)
	var shoulder := Vector2(lean, -39 + bend)
	var head := shoulder + Vector2(1.4, -10.2)
	var grip := shoulder + Vector2(4.0 + lean * .36, .7)
	var shaft := (tip - grip).normalized()
	var top := tip - shaft * 87
	var upper_hand := tip - shaft * 60
	var lower_hand := tip - shaft * 45
	# Back boot, back trouser leg and arm sit behind the waistcoat.
	_leg(hip - Vector2(1,0), Vector2(-9,-12 + bend * .30), Vector2(-12,-1), false)
	_leg(hip + Vector2(2,0), Vector2(10 + lean*.27,-13 + bend * .33), Vector2(10,-1), true)
	_arm(shoulder - Vector2(2,1), (shoulder + upper_hand) *.5 + Vector2(-4, 6), upper_hand, false)

	# A cream work shirt and an indigo sash remain visible against the painted hull.
	draw_colored_polygon(PackedVector2Array([hip+Vector2(-6,1), shoulder+Vector2(-5,-2),
		shoulder+Vector2(4,-3), shoulder+Vector2(9,3), hip+Vector2(6,2)]), SHIRT_SHADE)
	draw_colored_polygon(PackedVector2Array([shoulder+Vector2(-4,-1), shoulder+Vector2(3,-3),
		shoulder+Vector2(7,3), hip+Vector2(5,-2), hip+Vector2(-2,-2)]), LINEN)
	draw_line(shoulder+Vector2(-2,2), hip+Vector2(-1,-4), Color("fceac6"), 1.8, true)
	draw_line(hip+Vector2(-6,0), hip+Vector2(6,1), Color("426883"), 4.5, true)
	draw_colored_polygon(PackedVector2Array([hip+Vector2(-6,0),hip+Vector2(-3,1),
		hip+Vector2(-7,8),hip+Vector2(-9,7)]),Color("527e97"))

	draw_set_transform(head, lean * .018)
	# Face in profile, with a small nose and the cast shadow of a palm hat.
	draw_colored_polygon(PackedVector2Array([Vector2(-5,-5),Vector2(4,-5),Vector2(5,-1),
		Vector2(7,1),Vector2(5,2),Vector2(4,5),Vector2(0,6),Vector2(-4,3)]), SKIN)
	draw_colored_polygon(PackedVector2Array([Vector2(1,-3),Vector2(4,-3),Vector2(5,0),
		Vector2(7,1),Vector2(4,2),Vector2(3.5,4),Vector2(1,4)]), SKIN_LIGHT)
	draw_circle(Vector2(-3,0), 2.8, DARK)
	draw_circle(Vector2(-2,1.5), 1.6, SKIN_LIGHT)
	draw_circle(Vector2(3.6,-1.2), .82, DARK)
	draw_colored_polygon(PackedVector2Array([Vector2(-7,-5),Vector2(-5,-12),Vector2(-2,-14),
		Vector2(3,-13),Vector2(7,-6)]), Color("dfb46c"))
	draw_colored_polygon(PackedVector2Array([Vector2(-2,-13),Vector2(2,-12),Vector2(4,-7),
		Vector2(0,-7)]),Color("ffe4a0"))
	draw_line(Vector2(-6,-7), Vector2(6,-7), Color("865534"), 2.6, true)
	draw_polyline(PackedVector2Array([Vector2(-13,-5),Vector2(-6,-4),Vector2(5,-4),Vector2(13,-6)]),
		Color("915a32"), 4.5, true)
	draw_polyline(PackedVector2Array([Vector2(-13,-6),Vector2(-5,-5),Vector2(6,-5),Vector2(13,-7)]),
		Color("ffe2a0"), 2.4, true)
	draw_set_transform(Vector2.ZERO)

	# Bamboo dark edge, sunlit ridge and the little joints give the pole depth.
	draw_line(top, tip, Color("563d31"), 4.3, true)
	draw_line(top + Vector2(-.8,0), tip + Vector2(-.8,0), Color("eac48b"), 2.0, true)
	for distance in [16, 39, 68]:
		var joint: Vector2 = tip - shaft * distance
		draw_circle(joint, 1.9, Color("ad7845"))
	draw_circle(upper_hand, 2.3, SKIN_LIGHT)
	_arm(shoulder+Vector2(2,1), (shoulder + lower_hand)*.5 + Vector2(3,7), lower_hand, true)

func _leg(hip: Vector2, knee: Vector2, heel: Vector2, near: bool) -> void:
	draw_polyline(PackedVector2Array([hip,knee,heel]), TROUSERS, 6.5, true)
	draw_line(hip+Vector2(1,0), knee+Vector2(1,1), TROUSER_LIGHT, 2.2 if near else 1.1, true)
	draw_line(heel+Vector2(-1,0), heel+Vector2(4.5,0), DARK, 3.6, true)

func _arm(shoulder: Vector2, elbow: Vector2, hand: Vector2, near: bool) -> void:
	var cuff := shoulder.lerp(elbow,.68)
	draw_polyline(PackedVector2Array([cuff,elbow,hand]), SKIN if near else Color("a86645"), 4.4, true)
	draw_line(shoulder, cuff, LINEN if near else SHIRT_SHADE, 7, true)
	draw_line(cuff-Vector2(1,0),cuff+Vector2(2,1), Color("ffedcc"), 2.4, true)
	draw_circle(hand, 2.5, SKIN_LIGHT)

func _draw_wake(advance: float, recover: float) -> void:
	var wake := sin(advance * .5 * PI) * (1 - recover)
	if wake <= .01: return
	for i in 3:
		var start := Vector2(-25 - i * 5, 13 + i * 3)
		var length := wake * (37 - i * 7)
		draw_polyline(PackedVector2Array([start,start+Vector2(-length*.5,2.2),start+Vector2(-length,1.3)]),
			Color(.73, .98, .93, wake * (.80 - i *.17)), 2.2, true)
