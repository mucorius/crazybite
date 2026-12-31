extends RefCounted

const Gear := preload("res://scripts/tackle.gd")
enum State { ACTIVE, LANDED, BROKEN, ESCAPED, SCOOPING }
const NET_MIN_G := 1000
const NET_RANGE := 1.8
var net_id := ""
var choosing_net := false
var handle_turns := 0.
const DANGER := .8
const SLACK_WARNING := .42
# A low reading alone is normal for light fish. Only count slack if the
# angler stops taking up line or the loose spool gives it straight back.
var slack := 0.
var loose_drag := false
var lost_to_slack := false
var state := State.ACTIVE
var secret := false
var species: String
var grams: int
var distance: float
var reel: bool
var drag := 7
var pull := 0.
var tension := .15
var sway := 0.
var _side_deflection := 0.
var _side_velocity := 0.
var _bearing := 0.
var _bearing_velocity := 0.
var line_lag := 0.
var _mass_response: float
var _flex_load := 0.
var _tip_response: float
# Effective click spacing on the spool, independent of handle speed.
var clicks_per_metre := 0.
var payout_speed := 0. # Metres of line per second released by the clutch.
var paying_out: bool:
	get: return state == State.ACTIVE and not choosing_net and payout_speed > .06
var _limit: float
var _power: float
var _strength := 1.
var _overload := 0.
var _age := 0.
const FishRuns := preload("res://scripts/fish_runs.gd")
var runs: FishRuns
var hooked_at: int
var _pickup := 0.


func _init(id: String, weight: int, metres: float, gear: Gear, individual_seed := -1) -> void:
	species = id
	grams = weight
	distance = metres
	var rod: Dictionary = Gear.ITEMS[gear.equipped.rod]
	reel = rod.reel
	# The tension gauge is relative to the weakest link. For the animation,
	# scale a pull by the hooked mass relative to this particular blank.
	# Saturation keeps a trophy fish from folding a light rod back on itself.
	var relative := grams*.001/float(rod.load)
	# The fixed-line pole starts working at a much smaller fraction of its
	# rating. This is compliance only, independent of the line-break model.
	var half_load := .12 if gear.equipped.rod == "whip" else .40
	_mass_response = .12+.88*relative/(half_load+relative)
	# Light quiver tips react faster than the solid Wels tip or a long pole.
	_tip_response = 19. if reel else 15.
	if gear.is_feeder():
		_tip_response = 15. if gear.is_heavy() else 24.-2.*Gear.TIPS[gear.tip]
	if reel:
		_pickup = Gear.pickup_m(gear.equipped.reel)
		clicks_per_metre = 5. / Gear.spool_circumference(gear.equipped.reel)
	_limit = minf(rod.load, Gear.ITEMS[gear.equipped.line].load)
	if gear.is_feeder():
		_limit = minf(_limit, Gear.ITEMS[gear.equipped.leader].load)
		_limit = minf(_limit, Gear.ITEMS[gear.equipped.reel].drag)
	_power = pow(grams / 1000., .72) / _limit
	hooked_at = roundi(metres)
	runs = FishRuns.new(id,metres,individual_seed)


func line_load() -> float:
	if state!=State.ACTIVE: return 0.
	return sqrt(clampf(tension,0.,1.))*(1.-smoothstep(.0,1.,slack))


func bend_load() -> float:
	if state!=State.ACTIVE: return 0.
	var load := pow(clampf(tension,0.,1.15), .78 if reel else .55)
	return _mass_response*load*(1.-smoothstep(.0,1.,slack))


# Filter the hand response so a change of state cannot teleport the grip.
# Bottom rigs also have independent springs for the body and quiver tip.
func hand_load(dt: float) -> float:
	_flex_load = lerpf(_flex_load,bend_load(),1.-exp(-_tip_response*dt))
	return _flex_load


# Offset from the unloaded aim in screen widths so resizing keeps the pose.
func follow_line(offset: float, delta: float) -> float:
	var target := clampf(offset,-.27,.27)*line_load()*.83
	# Exact critically damped step. Release pressure quickly on a break.
	var response := 32. if state==State.BROKEN else _tip_response
	var error := _side_deflection-target
	var impulse := (_side_velocity+response*error)*delta
	var decay := exp(-response*delta)
	_side_velocity = (_side_velocity-response*impulse)*decay
	_side_deflection = target+(error+impulse)*decay
	# Let the bend plane follow the same motion as the grip. Filter the
	# direction independently so tension only scales the load once.
	error = _bearing-offset
	impulse = (_bearing_velocity+response*error)*delta
	_bearing_velocity = (_bearing_velocity-response*impulse)*decay
	_bearing = offset+(error+impulse)*decay
	line_lag = offset-_bearing
	return _side_deflection


func needs_net() -> bool:
	return grams >= NET_MIN_G


func required_net() -> String:
	return "landing_large" if grams >= Gear.LARGE_NET_G else "landing_small"


func in_reach() -> bool:
	return state == State.ACTIVE and needs_net() and distance <= NET_RANGE


func scoop(gear: Gear) -> bool:
	if not in_reach(): return false
	net_id = gear.landing_net(grams)
	if net_id.is_empty(): return false
	state = State.SCOOPING
	return true


func advance(delta: float) -> void:
	handle_turns = 0.
	if choosing_net: return
	var left := minf(delta,.25)
	while left > 0. and state == State.ACTIVE:
		var step := minf(left,1./60.)
		_step(step)
		left -= step


func _update_slack(dt: float, force: float, brake: float) -> void:
	loose_drag = reel and drag <= 2 and force > brake - .08
	var risk := 0.
	if loose_drag:
		# A barely engaged clutch can slip even while the handle turns.
		risk = (.21 if drag == 1 else .115) * smoothstep(brake-.08, brake, force)
	if pull <= 0.:
		# A running fish keeps the line taut. Give the player time to let it run.
		risk = maxf(risk, .24 * (1.-smoothstep(.10,.43,tension)))
	if risk > 0.:
		slack = minf(1., slack + dt*risk)
	else:
		# Restoring pressure reverses the risk gradually, so tapping won't reset it.
		slack = maxf(0., slack - dt*(.48 if pull > 0. else .12))


func _step(dt: float) -> void:
	_age += dt
	runs.advance(dt,distance,_strength)
	var run := runs.run
	var force := .06*_strength + _power*runs.pressure
	sway = runs.sway
	var load := force + pull*(.18+.34*minf(1.,_power)*(.42+.58*run))
	# A slipping clutch pays out line even when the handle is moving.
	var brake := .08 + .127*drag if reel else INF
	var slip := maxf(0.,force - brake)
	payout_speed = minf(slip*2.,1.95)
	# Let a correctly set clutch absorb a long run when the angler lets go.
	# Cranking against a slipping spool still loads the weakest link.
	var stress := minf(load,brake) + lerpf(.03,.13,pull)*clampf(load-brake,0.,.86)
	tension = lerpf(tension,stress,1.-exp(-dt*7.))
	# Load slows the handle. Each completed turn still winds the same length.
	var effort := (.26+.74*pull) / (1. + .83*force) if pull > 0. else 0.
	if reel:
		var turns := dt * Gear.HANDLE_RPS * effort * runs.purchase
		handle_turns += turns
		var wound := turns * _pickup
		# When the clutch slips, the spool gives line back even as we wind.
		var grip := clampf((brake - force)/.22,0.,1.)
		payout_speed += (1.-grip) * wound / dt
		distance += dt*payout_speed - wound
	else:
		distance -= dt*1.35*effort
	_strength = maxf(.18,_strength - dt*runs.fatigue*(.024+.046*run)*clampf(tension*2.,.12,1.))
	_overload = maxf(0., _overload + dt*((1.+(tension-1.)*3.) if tension >= 1. else -1.65))
	_update_slack(dt,force,brake)
	if _overload >= .78:
		state = State.BROKEN
	elif slack >= 1.:
		lost_to_slack = true
		state = State.ESCAPED
	elif _age >= 95.:
		state = State.ESCAPED
	elif needs_net():
		distance = maxf(distance,1.05)
	elif distance <= .55:
		state = State.LANDED
