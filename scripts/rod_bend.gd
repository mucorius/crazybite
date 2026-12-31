extends RefCounted

# World coordinates local to the raised rod: right, up, away from the angler.
# The scene is painted, so lift and the width of the water plane are calibrated
# to the game camera. Only the final tangents are projected to the artwork.
const N := 48
var _turns := PackedVector3Array()
var _segments := PackedFloat32Array()
var _mean_turn := Vector3.ZERO
var spine := PackedVector4Array()
var _length := 0.
var _axis := Vector2.UP
var _normal := Vector2.ZERO
var _span_m := 0.
var _heavy := false
var _whip := false
var _bottom := false
var peak := 0.
var lateral := 0.


func configure(length_m: float, grip: float, bottom: bool, heavy := false, whip := false) -> void:
	_span_m = length_m
	_bottom = bottom
	_heavy = heavy
	_whip = whip
	spine.resize(N+1)
	_turns.resize(N+1)
	_segments.resize(N+1)
	_mean_turn = Vector3.ZERO
	for i in N+1:
		var u := float(i)/N
		var t := maxf(0.,(u-grip)/(1.-grip))
		# A loaded whip shares more curvature with the middle section.
		var mid := pow(t,1.48) if whip else t*t
		_turns[i] = Vector3(t*t*t*t,mid,smoothstep(.72,1.,u))
		# The bottom rig has a foreshortened blank. Float artwork already
		# encodes the perspective in the strip's section coordinates.
		_segments[i] = (1.46-.92*(u-.5/N))/N if bottom else 1./N
		if whip and i > 0:
			_mean_turn += (_turns[i-1]+_turns[i])*(.5*_segments[i])


func _load_plane(extent: Vector2, aim: Vector2, entry: Vector2, distance_m: float) -> float:
	var pitch := atan2(_length,extent.y*.366)
	var rise := sin(pitch)
	var reach := cos(pitch)
	var axis3 := Vector3(0.,rise,reach)
	var line := entry-aim
	# Recover a local point on the water. Use the same entry as the
	# visible line, including perspective, shore bearing and float drift.
	var offset := _axis.cross(line)/extent.x
	var range_m := maxf(.5,distance_m)
	var width := (range_m+1.4)*2.65
	if _whip:
		# At short range part of the drop below the tip is depth in
		# perspective. Keep the bend plane responsive to a side run.
		offset = lerpf(offset, line.x/extent.x, .48)
		width = (range_m+1.15)*6.85*minf(1.,2.1*extent.x/extent.y)
	var water := Vector3(offset*width,-.95,range_m+.5)
	var pull := water-axis3*_span_m
	# The axial component cannot create a bending moment. Removing it
	# also makes the plane invariant to translations along the shaft.
	var normal3 := pull.slide(axis3).normalized()
	lateral = normal3.x
	var right := Vector2(-_axis.y,_axis.x)
	_normal = (right*normal3.x+_axis*normal3.y)/rise
	# Leave room for the tip ring when the bend points into the view.
	# At the centre the eye drops in depth, without a sideways flip.
	var allowance := .81+.14*absf(lateral)
	if _whip: allowance += .035
	return pitch*allowance


func solve(extent: Vector2, butt: Vector2, aim: Vector2, entry: Vector2, distance_m: float,
		body: float, quiver: float, immersion: float) -> void:
	_length = butt.distance_to(aim)
	_axis = butt.direction_to(aim)
	var total := absf(body+quiver)
	var share := lerpf(.12,.87,smoothstep(.05,1.10,total))
	if _whip: share = lerpf(.16,.96,smoothstep(.12,.76,total))
	var weights := Vector3(body*(1.-share),body*share,quiver)
	var limit := _load_plane(extent,aim,entry,distance_m)
	if _heavy: limit = minf(limit,.56)
	var response := (.50 if _heavy else .88) if _bottom else 1.
	peak = response*total
	if peak>limit*.74:
		peak = limit*(1.-.26*exp((.74-peak/limit)/.26))
	weights *= peak/maxf(.00001,total)
	if _whip:
		# Brace the grip against part of the predicted sideways tip motion.
		# Rotate the entire bend plane together, leaving one uninterrupted arc.
		var brace := -.82*_mean_turn.dot(weights)*_axis.cross(_normal)
		_axis = _axis.rotated(brace)
		_normal = _normal.rotated(brace)
	var center := butt
	var prev := _axis
	for i in N+1:
		var theta := weights.dot(_turns[i])
		var projected := _axis*cos(theta)+_normal*sin(theta)
		if immersion<1.:
			# The airborne cast has its own swing plane. Hand it off when
			# the rig splashes down, with no sudden change of direction.
			var swing := _axis.rotated(-theta)*(1.-.42*absf(theta))
			projected = swing.lerp(projected,immersion)
		if i>0: center += (prev+projected)*(.5*_length*_segments[i])
		prev = projected
		var tangent := projected.normalized()
		spine[i] = Vector4(center.x,center.y,tangent.x,tangent.y)


func field(u: float) -> Vector4:
	var pos := u*N
	var i := clampi(floori(pos),0,N-1)
	return spine[i].lerp(spine[i+1],pos-i)
