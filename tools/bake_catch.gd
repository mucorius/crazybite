# Run in the project root: godot --headless --script tools/bake_catch.gd
# Bake indexed meshes once. At runtime only one fish and one net are loaded.
extends SceneTree

const Catalog := preload("res://scripts/fish_catalog.gd")
# Per species: lip, half beam as % of length, dorsal and ventral contours
# sampled at 10% intervals along the flank (exclude fin membranes).
const FORMS := {
	"crucian":[59,8.5,[59,43,33,25,21,24,30,40,43,52,53],[59,68,74,79,80,79,75,65,63,53,53]],
	"perch":[62,6.7,[62,49,35,29,30,34,41,50,53,60,61],[62,75,81,82,82,80,74,69,68,61,61]],
	"carp":[60,8.8,[60,43,27,18,16,19,29,41,41,54,54],[60,72,79,82,82,79,73,68,70,55,54]],
	"bream":[58,5.6,[58,47,34,25,23,26,34,43,46,54,55],[58,66,75,82,84,78,67,61,64,55,55]],
	"zander":[59,5.9,[59,47,36,29,28,30,35,43,47,55,55],[59,71,75,76,77,76,72,65,64,56,55]],
	"bullhead":[61,9.3,[61,43,32,25,24,28,30,34,38,33,49],[61,75,81,85,85,78,77,68,66,74,49]],
	"catfish":[46,8.4,[46,29,22,15,14,15,14,11,10,16,40],[46,74,79,82,78,70,59,48,42,38,40]],
	"trout":[57,6.2,[57,43,33,28,26,26,33,38,44,55,55],[57,76,81,84,84,82,80,72,65,56,55]],
	"grayling":[62,5.4,[62,51,42,38,37,39,43,50,57,64,64],[62,77,81,83,82,81,78,72,70,65,64]],
	"chub":[50,6.8,[50,34,25,21,21,23,29,37,40,52,52],[50,71,78,82,83,80,77,68,63,53,52]],
	"barbel":[61,5.9,[61,44,32,26,24,25,29,40,43,55,55],[61,72,74,79,79,78,74,68,67,56,55]],
	"nase":[60,5.5,[60,42,30,24,22,24,31,36,42,53,53],[60,70,76,80,80,78,75,68,63,54,53]],
	"pike":[53,5.3,[53,46,35,30,28,28,28,30,40,51,51],[53,66,70,73,74,74,71,68,62,52,51]],
	"tench":[54,8.7,[54,43,32,26,23,23,29,37,40,53,53],[54,67,73,78,77,75,71,66,65,54,53]],
	"eel":[53,3.8,[53,34,24,28,43,52,33,22,26,40,49],[53,64,66,71,85,81,65,50,51,58,49]],
	"roach":[57,6.6,[57,45,33,26,24,25,30,40,42,51,51],[57,71,78,82,81,79,74,64,61,52,51]],
	"bleak":[44,4.4,[44,36,30,26,26,26,31,37,41,49,49],[44,66,72,76,76,72,66,59,58,50,49]],
}
var points := PackedVector3Array()
var normals := PackedVector3Array()
var uvs := PackedVector2Array()
var colors := PackedColorArray()
var indices := PackedInt32Array()


func _initialize() -> void:
	for id in FORMS:
		if "--%s-only" % id not in OS.get_cmdline_user_args(): continue
		fish(id)
		save_mesh(id)
		quit()
		return
	hook()
	save_mesh("hook")
	if "--hook-only" in OS.get_cmdline_user_args():
		quit()
		return
	for id in Catalog.SPECIES:
		fish(id)
		save_mesh(id)
	for small in [true,false]:
		basket(small)
		save_mesh("landing_small" if small else "landing_large")
	quit()


func save_mesh(id: String) -> void:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	var result := ResourceSaver.save(mesh,"res://assets/landing/"+id+".res",ResourceSaver.FLAG_COMPRESS)
	assert(result == OK)
	points.clear()
	normals.clear()
	uvs.clear()
	colors.clear()
	indices.clear()


func vertex(p: Vector3,n: Vector3,uv: Vector2,color := Color.WHITE) -> void:
	points.append(p)
	normals.append(n.normalized())
	uvs.append(uv)
	colors.append(color)


func bridge(start: int, count: int, loop := true, stride := 0) -> void:
	if not stride: stride = count
	for i in range(count if loop else count-1):
		var a := start+i
		var b := start+(i+1)%count
		indices.append_array(PackedInt32Array([a,b,a+stride,b,b+stride,a+stride]))


func contour(curve: Array,u: float) -> float:
	var i := mini(9,int(u*10.))
	return cubic_interpolate(curve[i],curve[i+1],curve[maxi(0,i-1)],curve[mini(10,i+2)],u*10.-i)*.01


func cut(line: Array,x: float) -> float:
	for i in range(1,line.size()):
		if x <= line[i].x:
			return remap(x,line[i-1].x,line[i].x,line[i-1].y,line[i].y)
	return line.back().y


func fish(id: String) -> void:
	var item: Dictionary = Catalog.SPECIES[id]
	var shape: Array = FORMS[id]
	var rect: Rect2 = item.bounds
	var ratio := rect.size.y/rect.size.x
	var lip: float = shape[0]*.01
	var atlas: Texture2D = load("res://assets/journal/%s.png" % item.get("atlas","dnipro"))
	var idx := Catalog.WATERS.dnipro.find(id)
	var peduncle := .785
	if id == "eel": peduncle = .96
	if id == "catfish": peduncle = .91
	if id == "pike": peduncle = .84
	const SIDES := 24
	const RINGS := 80
	# Both flanks meet along the spine and belly. From the tail stock
	# onwards they taper into a thin fluted fan.
	for i in RINGS+1:
		var u := float(i)/RINGS
		var top := contour(shape[2],u)
		var bottom := contour(shape[3],u)
		var center := (top+bottom)*.5
		var radius := (bottom-top)*.5
		var beam: float = shape[1]*.01*sqrt(1.-pow(1.-minf(1.,u/.245),2.))
		beam *= 1.-.73*smoothstep(.35 if id!="eel" else .62,peduncle,u)
		beam *= 1.-smoothstep(peduncle,peduncle+.065,u)
		var x := rect.position.x+u*rect.size.x
		var lo := rect.position.y+1.
		var hi := rect.end.y-1.
		if not item.has("atlas"):
			lo = cut(Catalog.CUTS[idx],x)+1.
			hi = cut(Catalog.CUTS[idx+1],x)-1.
		# Extend the median fins from their roots. Atlas cut lines prevent
		# picking up another species in the gaps between fin rays.
		for j in SIDES:
			var a := TAU*j/SIDES
			var y := center-radius*cos(a)
			var z := beam*sin(a)
			var n := Vector3(-.85*(1.-smoothstep(.0,.145,u))+.16*sin(PI*u),cos(a)*.67,sin(a))
			vertex(Vector3(u,ratio*(lip-y),z),n,Vector2(x,rect.position.y+y*rect.size.y)/atlas.get_size())
		for edge in [0,1]:
			var root_y := rect.position.y+(center+(-.78 if edge==0 else .78)*radius)*rect.size.y
			for j in 5:
				var v := j*.25
				var y := lerpf(root_y,lo if edge==0 else hi,v)
				var wave := sin(62.*u+v*2.)*v
				vertex(Vector3(u,(lip*rect.size.y+rect.position.y-y)/rect.size.x,.009*wave),Vector3(-.31*wave,0,1),Vector2(x,y)/atlas.get_size())
		# The body and fins are interleaved by station.
		if i:
			var a := points.size()-2*(SIDES+10)
			bridge(a,SIDES,true,SIDES+10)
			bridge(a+SIDES,5,false,SIDES+10)
			bridge(a+SIDES+5,5,false,SIDES+10)
	# Paired pectoral fins spread away from the torso.
	var root := .27 if id == "bullhead" else (.23 if id!="eel" else .14)
	var y0 := ratio*(lip-lerpf(contour(shape[2],root),contour(shape[3],root),.69))
	for side in [-1.,1.]:
		var tint := {"perch":"d27427","carp":"b67440","roach":"c57939","barbel":"ce894a",
			"tench":"795233","pike":"a17c43","bleak":"b4a694","chub":"b58051",
			"bream":"987355","eel":"65482d","crucian":"b8662d","bullhead":"865933","catfish":"896745","trout":"bb883d"}
		var color := Color(tint.get(id,"a9947b"))
		var span := .068 if id=="eel" else .123
		for i in 25:
			var t := i/24.
			var reach := span*(.60+.40*sin(PI*pow(t,.72)))*(.99 if i%2 else 1.)
			for j in 8:
				var v := j/7.
				var p := Vector3(root+reach*v,y0+(.5-t)*.021-reach*v*(t*.61-.04),
					side*(shape[1]*.0062+v*reach*(.52-.26*t)+.014*sin(PI*v)))
				var light := (.77+.34*sin(PI*v)+.14*v)*(1.08 if i%2 else .85)
				var paint := color.lerp(Color("ecd29b"),.32*v*v)*light
				vertex(p,Vector3(.32-.56*v,.5-t*.36,side),Vector2(-1.-t,v),paint)
			if i: bridge(points.size()-16,8,false)
		if id in ["catfish","barbel","carp"]:
			var whisker := PackedVector3Array()
			var length := .21 if id=="catfish" else .063
			for i in 13:
				var t := i/12.
				whisker.append(Vector3(.028+length*t*t,-length*.52*t,side*(.018+length*.52*sin(2.2*t))))
			tube(whisker, .0032, Color("b18c52"),-1.,5,.0006)


# Unit-height bronze hook. Origin at the line eye, +X towards the point.
func hook() -> void:
	var bronze := Color("bd8c57")
	var eye := PackedVector3Array()
	for i in 25:
		eye.append(Vector3(.069*sin(i*TAU/24.),.075*cos(i*TAU/24.),0.))
	tube(eye,.037,bronze,1.,10)
	var wire := PackedVector3Array([Vector3(0,-.053,0),Vector3(0,-.65,0)])
	for j in range(1,25):
		var a := PI*j/24.
		wire.append(Vector3(.25*(1.-cos(a)),-.65-.25*sin(a),0.))
	tube(wire,.052,bronze,1.,12)
	tube([wire[-1],Vector3(.487,-.53,0),Vector3(.415,-.398,0)],.052,bronze,1.,12,.003)
	tube([Vector3(.48,-.53,0),Vector3(.405,-.597,0)],.027,bronze,1.,8,.002)


# Parallel-transport the tube frame to keep the weave and reflections continuous.
func tube(path: PackedVector3Array, radius: float, color: Color, finish: float, sides := 8, end := -1.) -> void:
	var up := Vector3.UP
	var closed := path[0].is_equal_approx(path[-1])
	for i in path.size():
		var before := path[i-1] if i else (path[-2] if closed else path[0])
		var after := path[i+1] if i+1<path.size() else (path[1] if closed else path[-1])
		var tangent := (after-before).normalized()
		if absf(up.dot(tangent))>.995: up = Vector3.RIGHT
		var across := tangent.cross(up).normalized()
		up = across.cross(tangent)
		var r := radius if end<0. else lerpf(radius,end,float(i)/(path.size()-1))
		for j in sides:
			var a := TAU*j/sides
			var n := cos(a)*up+sin(a)*across
			vertex(path[i]+r*n,n,Vector2(finish,a),color)
		if i: bridge(points.size()-2*sides,sides)


var rx: float
var rz: float
var depth: float
var taper: float


func bowl(a: float,t: float) -> Vector3:
	var z := sin(a)*(1.+taper*cos(a)*(1.-t))
	var k := sqrt(maxf(0.,1.-pow(t,4.)))
	return Vector3(rx*cos(a)*k,-t*depth,rz*z*k*(1.-t*.32))


func shaft(x: float, length: float, radius: float, end: float, paint: String, kind := 1.) -> void:
	var p := Vector3.LEFT*(rx+x)
	tube([p,p+Vector3.LEFT*length],radius,Color(paint),kind,24,end)


func basket(small: bool) -> void:
	rx = 251. if small else 304.
	rz = 188. if small else 225.
	depth = 177. if small else 211.
	taper = .135 if small else .32
	var gold := "eda64c" if small else "ffb036"
	var enamel := "bc641a" if small else "12566c"
	var thread := Color("26232a" if small else "132731")
	var knots := 56 if small else 66
	var rows := 20 if small else 24
	for side in [-1,1]:
		for i in knots:
			var path := PackedVector3Array()
			for j in rows+1:
				var t := float(j)/rows
				var a: float = TAU*(i+side*j*.5)/knots
				path.append(bowl(a,sin(t*PI*.5)))
			tube(path,1.08,thread,0.,4,.83)
	# Reinforced seams, binding, two-tone anodized rim, lashing loops.
	for i in 8:
		var path := PackedVector3Array()
		for j in rows+1: path.append(bowl(i*TAU/8,sin(float(j)/rows*PI*.5)))
		tube(path,1.75,thread.lightened(.09),0.,6)
	for band in [[-13.,3.3,"293238"],[-7.,5.,"151a22"],[0.,9.2,enamel],[4.,6.,gold]]:
		var ring := PackedVector3Array()
		for j in 145: ring.append(bowl(j*TAU/144,0.)+Vector3.UP*band[0])
		tube(ring,band[1],Color(band[2]),1.,14)
	for i in knots:
		var angle := i*TAU/knots
		var p := bowl(angle,0.)-Vector3.UP*8.
		var loop := PackedVector3Array()
		var outward := (bowl(angle+.01,0.)-bowl(angle-.01,0.)).cross(Vector3.UP).normalized()
		for j in 11:
			var a := j*TAU/10
			loop.append(p+outward*6.*cos(a)+Vector3.UP*8.*sin(a))
		tube(loop,1.55,Color("be8550" if i%4==0 else "13161a"),.35,5)
	shaft(-8.,920.,12.,16.,"384655",3.)
	shaft(-19.,36.,25.,17.,enamel)
	shaft(-10.,10.,24.,23.,gold)
	shaft(17.,29.,18.,15.,"161f29")
	shaft(34.,4.,16.,16.,gold)
	shaft(61.,6.,15.,20.,"211d22")
	shaft(67.,146.,20.,19.,"d9964d" if small else "1a3444",2. if small else 3.)
	shaft(213.,14.,20.,17.,"20232b")
	shaft(220.,4.,19.,18.,gold)
	for i in 3: shaft(252.+7.*i,3.,14.,14.,enamel)
	for side in [-1,1]:
		var branch := PackedVector3Array([Vector3(-rx-26.,0.,0.)])
		for j in 9: branch.append(bowl(PI+side*(.04+j*.037),0.))
		tube(branch,17.,Color(enamel),1.,12,9.5)
		var pin := Vector3(-rx,19.,side*11.)
		tube([pin,pin+Vector3.UP*5.],5.,Color("ffd695"),1.,12,.4)
