extends RefCounted
## A working channel along each bank. Only the six boats nearest this stretch
## are kept. The same hull, cargo and water position feed either camera.
enum Cargo { FLOWERS, ELOTES, MARIACHI }

const WIDTHS := [208.0, 186.0, 240.0]
const FAR_BANK := [Cargo.FLOWERS, Cargo.MARIACHI, Cargo.ELOTES]
const NEAR_BANK := [Cargo.ELOTES, Cargo.FLOWERS, Cargo.MARIACHI]
const SPACING := 1150.0
const LOOP := 3.0 * SPACING
const BEHIND := 1400.0
const WATER := 584.0

class Boat extends RefCounted:
	var kind: int
	var width: float
	var origin: float
	var bank: float
	var facing: float
	var rate: float
	var phase: float
	var along := 0.0
	var lane := 0.0
	var water_y := WATER
	var roll := 0.0
	var stroke := 0.0
	var beat := 0.0
	var speed := 0.0
	var greeting := 0.0
	var active := true

var boats: Array[Boat] = []
var elapsed := 0.0

func build(course: int, start_x: float) -> void:
	# The first two working boats frame the launch. The next far-bank boat is
	# the mariachi trio beside Mercado as Salta reaches its first sung refrain.
	for bank in 2:
		var cargoes: Array = FAR_BANK if bank == 0 else NEAR_BANK
		for berth in 3:
			var boat := Boat.new()
			boat.kind = cargoes[posmod(berth + course, 3)]
			boat.width = WIDTHS[boat.kind]
			boat.bank = 294.0 if bank == 0 else -280.0
			boat.facing = 1.0 if bank == 0 else -1.0
			boat.origin = (475.0 if bank == 0 else 720.0) + berth * SPACING
			boat.rate = 31.0 if bank == 0 else 43.0
			boat.phase = fposmod(.21 + berth * .43 + bank * .58, 1.0)
			boats.append(boat)
	advance(0, start_x, 0)

func advance(delta: float, runner_x: float, song_beat: float) -> void:
	elapsed += delta
	for boat in boats:
		boat.beat = song_beat + boat.phase
		boat.stroke = fposmod(elapsed * .57 + boat.phase, 1.0)
		var stroke_angle := TAU * boat.stroke
		var distance := boat.origin + boat.facing * (boat.rate * elapsed - 2.6 * cos(stroke_angle))
		var next := runner_x + fposmod(distance - runner_x + BEHIND, LOOP) - BEHIND
		# A recycled berth at the horizon belongs to the next stretch.
		if absf(next - boat.along) > LOOP * .5: boat.greeting = 0
		boat.along = next
		boat.active = next > runner_x - 1320.0 and next < runner_x + 1990.0
		boat.speed = boat.rate + 2.6 * TAU * .57 * sin(stroke_angle)
		boat.lane = boat.bank + 9.0 * sin(elapsed * .25 + TAU * boat.phase)
		boat.water_y = WATER + 1.15 * sin(stroke_angle + .6)
		boat.roll = boat.facing * .008 * sin(stroke_angle)
		boat.greeting = maxf(0, boat.greeting - delta / 1.35)

func salute(at_x: float) -> void:
	var nearest: Boat
	var reach := 540.0
	for boat in boats:
		var gap := absf(at_x - boat.along)
		if gap < reach:
			nearest = boat
			reach = gap
	if nearest: nearest.greeting = 1.0
