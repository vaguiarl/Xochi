extends "res://scripts/flower_run.gd"
## Both camera turns happen with Xochi's feet on stone. The florist opens the
## side-on crossing, and the bridge opens the braid of boats to the musicians.

# Two dance steps span the 450-unit crossing, about three eighth notes
# of Fiesta de Xochi. A landing is always judged by the moving deck.
const SPRINT := 485.0
const FIRST_BOAT_APPROACH := 450.0
const ARC_SECONDS := 1.27
var camera_leg := 0
var _landing: PhysicsBody2D
var _crossings: Array[PhysicsBody2D]

func _ready() -> void:
	super()
	# Auto takes the running line to El Sol. Lirio remains a foothold
	# for a shorter jump or a manually steered approach.
	_crossings = [boats.fiesta, quays[1], boats.sol, boats.amor, quays[2], boats.luna, boats.cielo, quays.back()]
	player.jump_on_press = true
	player.jumped.connect(_line_up_landing)

func _configure_course() -> void:
	super()
	mixed_delivery = true
	delivery_index = 3
	stage_title = "La trenza del canal"
	# The call to Xochi leads into “salta y se lanza” on a quick Auto run.
	# Keep the song free-running through the turns and every retry.
	song_start = 100.72
	delivery_limit = 36.0
	delivery_express_seconds = 20.0
	course_width = 3990
	finish_x = 3720
	delivery_boat_ids = ["fiesta", "amor"]
	delivery_counters = [Rect2(885, -65, 90, 110), Rect2(finish_x, -12, 100, 104)]
	canal_lanes = {
		"Launch": Vector2(0, 145), "fiesta": Vector2(-83, 49), "Mooring": Vector2(12, 116),
		"lirio": Vector2(-18, 51), "sol": Vector2(16, 49), "amor": Vector2(21, 53),
		"Mooring2": Vector2(5, 125), "luna": Vector2(-103, 47),
		"cielo": Vector2(100, 50), "Arrival": Vector2(25, 127),
	}

func _build_course() -> void:
	_quay("Launch", 0, 550, 366)
	_checkpoint_quay(815, 528, 273, 943)
	_checkpoint_quay(2290, 481, 478, 2590)
	_quay("Arrival", 3635, 521, course_width - 3635)
	_boat("fiesta", "La Fiesta", Vector2(563, 549), Vector2(34, 5), 214, 1, 2.3, false)
	_boat("lirio", "Lirio", Vector2(1250, 552), Vector2(27, 6), 190, 1, 1.1, false)
	_boat("sol", "El Sol", Vector2(1500, 539), Vector2(14, 5), 246, 2, 2.7, false)
	_boat("amor", "Amor", Vector2(1950, 523), Vector2(18, 5), 248, 3, 1.5, false)
	_boat("luna", "Luna", Vector2(3020, 545), Vector2(32, 6), 238, 1, 3.7, false)
	_boat("cielo", "Cielo", Vector2(3440, 536), Vector2(31, 6), 234, 2, 1.2, false)
	# A crow reads the opening jump. The same skull comes into profile
	# along the roof row, then pollen and a second skull braid the last gap.
	_crow(664, 775, 480, 1.55)
	crows.back().home_lane = 86.0
	_calabrija(Vector2(1735, 476), -58, .2)
	_moth(Vector2(2835, 395), 1.3)
	_calabrija(Vector2(3120, 393), 95, 2.2, -1)
	_pennants(Vector2(943, 528))
	_pennants(Vector2(2590, 481))
	_place_reunion(Vector2(3820, 521))

func handoff_area(index: int) -> Rect2:
	# Count a running landing just beyond the basket while still on the quay.
	return delivery_counters[index].grow_individual(0, 0, 82, 0)

func _line_up_landing(hyper: bool) -> void:
	if hyper or not player.autorun_enabled: return
	if not player._air_jump_available:
		if _landing:
			# The second tap adds height. Carry it toward the same boat.
			var target := _landing.position.x + (0.0 if _landing is Boat else 100.0)
			player.landing_speed = clampf((target - player.position.x) * player.flight_rate / ARC_SECONDS, 160, SPRINT)
		return
	var x := player.position.x
	# Pick one landing on takeoff. Keep that lane for the whole flight even
	# if Xochi passes the mast or the camera turns on the way down.
	var aim: float
	_landing = null
	for surface in _crossings:
		var edge: float = surface.position.x - (surface.width * .5 if surface is Boat else 0.0)
		if x < edge:
			_landing = surface
			break
	if not _landing or player.velocity.y > player.JUMP_SPEED: return
	var seconds := ARC_SECONDS / player.flight_rate
	# Aim for the near half so there's still room to run after touching down.
	if _landing is Boat:
		aim = _landing.at_time(_landing.clock + seconds).x - _landing.width * .22
	else:
		aim = _landing.position.x + 100.0
	player.landing_speed = clampf((aim - x) / seconds, 165.0 * player.run_pace, SPRINT * 1.28)

func auto_lane() -> float:
	if _landing and not player.is_on_floor(): return depth.lane_at(_landing)
	var x := player.position.x
	if x < quays[1].position.x: return depth.lane_at(boats.fiesta)
	if x < quays[2].position.x: return depth.lane_at(boats.amor)
	if x < boats.luna.position.x + boats.luna.width * .5: return depth.lane_at(boats.luna)
	if x < quays.back().position.x: return depth.lane_at(boats.cielo)
	return delivery_counters[1].get_center().y

func _course_tick(delta: float) -> void:
	player.run_pace = SPRINT / player.RUN_SPEED if player.position.x > FIRST_BOAT_APPROACH else 1.0
	# Carrying the dahlias through the ribbon gate opens the final orders.
	# A long jump over the bridge cannot cash them in from the wrong bank.
	if camera_leg != 1 or delivery_leg != 3:
		super(delta)
	if finished or not player.is_on_floor(): return
	if camera_leg == 0 and delivery_leg == 2:
		camera_leg = 1
		change_delivery_view(false)
	elif camera_leg == 1 and delivery_leg == 3 and depth.standing_surface() == quays[2] and player.position.x >= 2370:
		camera_leg = 2
		checkpoint = checkpoint_quays[quays[2]]
		ensemble.salute(player.position)
		change_delivery_view(true)

func _can_claim_checkpoint() -> bool:
	# Each new checkpoint belongs to a flower handoff or a completed crossing.
	return false

func _after_retry() -> void:
	_landing = null
	super()

func _on_course_replay() -> void:
	_landing = null
	super()
	camera_leg = 0
	change_delivery_view(true, false)
