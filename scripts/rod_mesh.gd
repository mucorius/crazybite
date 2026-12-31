extends Polygon2D

# Pre-rendered orthographic artwork. Each pair of vertices is a cross section
# of the same strip. Image landmarks and line anchors use one deformation.
const BOLO := preload("res://assets/tackle/iso/bolo1000.png")
const BOLO_LARGE := preload("res://assets/tackle/iso/bolo2000.png")
const WHIP := preload("res://assets/tackle/iso/whip.png")
const EYES := [Vector2(1010,35),Vector2(1770,28),Vector2(2490,21),Vector2(3160,16),Vector2(3660,12),Vector2(4000,9)]
const SEGMENTS := 192
var _butt: Vector2
var _tip: Vector2
var _curve := preload("res://scripts/rod_bend.gd").new()
var _engage := 0.
var _tip_slope: Vector2
const BODY_SHARE := .16
var _length: float
var _roll: float
var _roller: Vector2
var _turn := 0.
var _reel_mat := ShaderMaterial.new()
var _roller_z := 0.
var _reel_scale := 1.
var _fractions := PackedFloat32Array()
var _points := PackedVector2Array()
var _edges := PackedVector2Array()
var _profile := PackedVector3Array()


func _ready() -> void:
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_points.resize(2*(SEGMENTS+1))
	var faces := []
	for i in SEGMENTS:
		var j := i*2
		faces.append(PackedInt32Array([j,j+1,j+3,j+2]))
	polygons = faces


func configure(bolo: bool, rod_length: float, reel_id: String) -> void:
	texture = (BOLO if reel_id == "reel1000" else BOLO_LARGE) if bolo else WHIP
	if bolo:
		_reel_mat.shader = preload("res://shaders/reel_motion.gdshader")
		_reel_scale = preload("res://scripts/tackle.gd").ITEMS[reel_id].scale
		_reel_mat.set_shader_parameter("frames",load("res://assets/tackle/iso/%s.png" % reel_id))
		material = _reel_mat
		wind(0.)
	else:
		material = null
	_curve.configure(rod_length,GRIP_END,false,false,not bolo)
	_length = rod_length*1000.*sqrt(2./3.)
	var span := 3456. if bolo else 4288.
	_fractions.clear()
	_edges.resize(SEGMENTS+1)
	_profile.resize(SEGMENTS+1)
	var coords := PackedVector2Array()
	for i in SEGMENTS+1:
		var t := float(i)/SEGMENTS
		var u := _fraction((t*span-136.)/_length)
		_fractions.append(u)
		_profile[i] = _section(u)
		# Only the reel needs the full image height. A wide transparent
		# margin folds over the tip on tight turns, hiding entire quads.
		var px := t*texture.get_width()
		var edges := Vector2(-40.,184. if bolo else 152.)
		edges = edges.lerp(Vector2(-20.,42.),smoothstep(560.,750.,px))
		_edges[i] = edges.lerp(Vector2(-11.,20.),smoothstep(1700.,3100.,px))
		coords.append(Vector2(px,40.+_edges[i].x))
		coords.append(Vector2(px,40.+_edges[i].y))
	uv = coords


func _fraction(t: float) -> float:
	# Leave additional room in the foreground for the hand grip and reel.
	if t < .126:
		return t*2.85
	var u := .3591+(t-.126)*(.6409/.874)
	if texture != WHIP:
		# Protect the round eyes from foreshortening. Their centres stay
		# fixed while the exposed tube between fittings is compressed.
		for eye: Vector2 in EYES:
			var offset := t-(eye.x*.8164966-eye.y*.51595)/_length
			if absf(offset)<.034:
				# The squared falloff keeps the strip monotonic at each edge.
				var fade := 1.-absf(offset)/.034
				u += offset*1.08*fade*fade
	return u


func pose(base: Vector2, tip: Vector2, bow: Vector2, time: float, strain: float,
		extent: Vector2, entry: Vector2, distance_m: float, engage: float) -> void:
	_butt = base
	_engage = engage
	# Keep the original free cast and transition into the loaded plane
	# when the angler raises the rod at the strike.
	var camber := bow*.30
	_tip = tip-camber
	_tip_slope = camber/((1.-GRIP_END)*lerpf(.20,1./3.,BODY_SHARE))
	var axis := _tip-_butt
	var demand := (.51*absf(axis.cross(_tip_slope))-axis.dot(_tip_slope))/maxf(1.,axis.length_squared())
	if demand>.84:
		_tip_slope *= (1.-.16*exp(-6.25*(demand-.84)))/demand
	if engage>0.:
		var angle := .085+.89*strain
		if texture==WHIP:
			# The tip yields readily, then the stiffer lower sections take
			# more of the load. Leave some travel for a trophy's last run.
			angle = .10 + strain*(1.75-.55*strain)
		_curve.solve(extent,base,tip,entry,distance_m,angle,0.,1.)
	_roll = 1.39+.015*sin(time*1.52)
	for i in _fractions.size():
		var u := _fractions[i]
		var section := _profile[i]
		var point := _butt.lerp(_tip,u) + _tip_slope*section.x
		var tangent := (axis + _tip_slope*section.y).normalized()
		if engage > 0.:
			var field := _curve.field(u)
			point = point.lerp(Vector2(field.x,field.y),engage)
			tangent = tangent.lerp(Vector2(field.z,field.w),engage).normalized()
		var n := tangent.orthogonal() * (_roll*section.z)
		_points[i*2] = point+n*_edges[i].x
		_points[i*2+1] = point+n*_edges[i].y
	polygon = _points
	var hour := Loc.exact_minutes / 60.
	var warmth := clampf(1.-minf(absf(hour-6.),absf(hour-18.5))*.46,0.,1.)
	var daylight := Color.WHITE.lerp(Color("ffdfc5"),warmth)
	daylight = daylight.lerp(Color("c5d2dc"),Loc.rain_intensity*.62)
	self_modulate = daylight.lerp(Color("758ab2"),Loc.night_factor)


# Slopes t^4 and t^2 share the same tip tangent. The section beyond
# the guide is a straight extension, so the tip fitting stays rigid.
const GRIP_END := .36
func _section(u: float) -> Vector3:
	var t := clampf((u-GRIP_END)/(1.-GRIP_END),0.,1.)
	var area := t*t*t*lerpf(t*t*.20,1./3.,BODY_SHARE)
	var slope := t*t*lerpf(t*t,1.,BODY_SHARE)
	return Vector3((1.-GRIP_END)*area+maxf(0.,u-1.),slope,1.-.41*smoothstep(.22,1.,u))


func _center(u: float) -> Vector2:
	var point := _butt.lerp(_tip,u)+_tip_slope*_section(u).x
	if _engage==0.: return point
	var field := _curve.field(u)
	return point.lerp(Vector2(field.x,field.y),_engage)


func _normal(u: float) -> Vector2:
	var section := _section(u)
	var axis := (_tip-_butt+_tip_slope*section.y).normalized()
	if _engage>0.:
		var field := _curve.field(u)
		axis = axis.lerp(Vector2(field.z,field.w),_engage).normalized()
	return axis.orthogonal()*(_roll*section.z)


func _project(p: Vector2, z := 0.) -> Vector2:
	# Axes of the baked isometric camera, including the slight rod roll.
	var u := _fraction((p.x*.8164966-p.y*.51595+z*.259)/_length)
	return _center(u)+_normal(u)*(p.y*.44875+z*.894)


func guide(index: int) -> Vector2:
	return _project(EYES[index])


func roller() -> Vector2:
	return _project(_roller,_roller_z)


# Same local camera and reel mount as the baked rod. The bail makes
# five revolutions per handle cycle and the line follows its roller.
func wind(turns: float) -> void:
	_turn = fposmod(_turn+turns,1.)
	var frame := roundi(_turn*40.) % 40
	_reel_mat.set_shader_parameter("cell",Vector2(frame%8,floori(frame/8.)))
	var a := TAU*frame/8.
	var radius := 27.*_reel_scale
	_roller = Vector2(449.,103.-radius*cos(a))
	_roller_z = -radius*sin(a)
