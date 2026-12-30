extends RefCounted

# Typical run and recovery in seconds, sideways travel, cost in stamina.
# These describe the rhythm. The tackle still sets how much load it can take.
const RHYTHM := {
	"bleak":   Vector4(.30, .51, .38, 1.28),
	"roach":   Vector4(.61, .83, .61, 1.12),
	"perch":   Vector4(.46, .52, .78, 1.08),
	"crucian": Vector4(.83, 1.31, .70, 1.04),
	"bream":   Vector4(1.43, 1.95, .53, 1.30),
	"carp":    Vector4(2.04, 1.57, .88, .97),
	"tench":   Vector4(1.72, 1.19, 1., .99),
	"eel":     Vector4(.64, .48, .56, .94),
	"bullhead": Vector4(.75, 1.48, .34, 1.02),
	"trout":   Vector4(.73, .55, 1., 1.03),
	"grayling": Vector4(.76, .77, .87, 1.04),
	"chub":    Vector4(1.22, .87, .84, 1.01),
	"barbel":  Vector4(2.53, 1.07, .60, .91),
	"nase":    Vector4(1.03, .90, .60, 1.04),
	"catfish": Vector4(3.43, 2.26, .44, .87),
}

const AIR_TIME := .57
const ROLL_TIME := 1.24
const CARP_TIME := 1.32
var run := 0.
var sway := 0.
var fatigue: float
var pressure := 1.
var purchase := 1.
var surface_time := -1.
var surface_side := 0.
var _rng := RandomNumberGenerator.new()
var _id: String
var _rhythm: Vector4
var _pace: float
var _drive: float
var _side: float
var _running := false
var _target := 0.
var _heading := 0.
var _until_turn := 0.
var _last_run_at := 0.
var _last_run := false
var _jump_at := -1.
var _time := 0.


func _init(id: String, metres: float, individual_seed := -1) -> void:
	_id = id
	_rhythm = RHYTHM[id]
	# One stream per fish. Drawing the surface, changing FPS or a prolonged
	# fight must never change which fish will bite on the next cast.
	if individual_seed >= 0: _rng.seed = individual_seed
	_pace = _rng.randf_range(.85,1.15)
	_drive = _rng.randf_range(.94,1.06)
	fatigue = _rhythm.w * _rng.randf_range(.92,1.08)
	_side = -1. if _rng.randf() < .5 else 1.
	if id == "carp" and metres > 3.:
		_last_run_at = minf(metres*.55,_rng.randf_range(3.5,5.1))
	if id == "trout" and metres > 3. and _rng.randf() < .70:
		_jump_at = _rng.randf_range(.9,2.4)
	_turn()
	run = _target


func _turn() -> void:
	_running = not _running
	_until_turn += (_rhythm.x if _running else _rhythm.y) * _pace * _rng.randf_range(.66,1.34)
	if _running:
		_target = _rng.randf_range(.70,1.)
		# Tench repeatedly make for the same patch of cover. Trout often
		# cut back across the last run, while a wels holds its course.
		var turn_back := .60
		match _id:
			"tench": turn_back = 0.
			"catfish", "barbel": turn_back = .30
			"trout", "perch", "eel": turn_back = .89
		if _rng.randf() < turn_back: _side = -_side
		_heading = _side * _rng.randf_range(.70,1.)
		if _time == 0. and _id in ["bream","carp","chub"]:
			_target = 1.
	else:
		_target = _rng.randf_range(.01,.19)
		_heading *= .56 if _id == "tench" else .18


func advance(dt: float, metres: float, stamina: float) -> void:
	_time += dt
	_until_turn -= dt
	if _until_turn <= 0.:
		_turn()
		_last_run = false
	if _last_run_at > 0. and metres <= _last_run_at:
		# A carp gets one reserve sprint, even if the clutch gives back line
		# and the fish crosses the same distance several more times.
		_last_run_at = 0.
		_last_run = true
		_running = true
		_target = 1.
		_heading = -_side
		_until_turn = CARP_TIME*_pace
		# During the reserve run the dorsal fin cuts the surface once.
		if metres > 2.:
			surface_side = _heading
			surface_time = 0.
	# Start the turn below the surface so the fish clears the reel and
	# the line already points along the leap at take-off.
	if _jump_at > 0. and surface_side == 0. and _time >= _jump_at-.42:
		surface_side = _side
		_heading = _side
		_until_turn = 1.15
		_target = 1.
	if _jump_at > 0. and _time >= _jump_at:
		_jump_at = -1.
		if metres > 2.25:
			surface_time = 0.
			_running = true
			_until_turn = AIR_TIME+.14
			_heading = surface_side
			_target = 1.
	if _id == "bream" and surface_time < 0. and metres <= 5.3 and stamina < .78:
		surface_time = 0.
		surface_side = _side
	if surface_time >= 0.: surface_time += dt
	var response := clampf(4.2/_rhythm.x,2.,10.)
	run = lerpf(run,_target,1.-exp(-dt*response*1.6))
	var power := stamina
	pressure = .58+.75*run
	match _id:
		"carp":
			if _last_run:
				var surge := smoothstep(.0,.32,CARP_TIME*_pace-_until_turn)*smoothstep(0.,.42,_until_turn)
				power += maxf(0.,.66-power)*surge
			pressure += .09*run
		"catfish":
			# Holding on the bed slows the handle between long pulls.
			pressure = .79+.53*run
			purchase = 1.-.52*stamina*(1.-run)
		"bream":
			# The broad flank rolls over as the fish tires.
			power *= 1.-.42*smoothstep(.08,.51,1.-stamina)
			if surface_time > 0.: power *= 1.-.30*smoothstep(.0,.56,surface_time)
		"tench":
			pressure += .12*(1.-smoothstep(2.,6.,metres))
		"barbel":
			pressure = .72+.56*run
		"trout":
			if surface_time >= 0. and surface_time < AIR_TIME:
				pressure *= 1.-.35*sin(PI*surface_time/AIR_TIME)
	pressure *= _drive*power
	var lateral := _heading*_rhythm.z*power
	sway = lerpf(sway,lateral,1.-exp(-dt*minf(4.,response)))
