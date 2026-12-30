extends RefCounted

# Ripples lie in the water plane. Break the reflections into irregular
# highlights with a darker edge on the side facing the viewer.
static func ripple(canvas: CanvasItem, at: Vector2, age: float, size: float, alpha: float, aspect := .24) -> void:
	if age <= 0. or age >= 1. or alpha <= .01: return
	var radius := size * (.16 + .84*(1.-(1.-age)*(1.-age)))
	var opacity := alpha * smoothstep(0.,.09,age) * (1.-age)
	var width := clampf(size*.042,1.8,4.)
	canvas.draw_set_transform(at,0.,Vector2(1.,aspect))
	canvas.draw_arc(Vector2(0.,4.),radius,.16,2.77,22,Color(.06,.13,.16,.68*opacity),width+1.,true)
	canvas.draw_arc(Vector2.ZERO,radius,-2.75,-.24,21,Color(.81,.90,.96,.58*opacity),width,true)
	canvas.draw_arc(Vector2.ZERO,radius,.06,1.19,12,Color(.97,.95,.84,opacity),width,true)
	canvas.draw_arc(Vector2.ZERO,radius,1.49,2.96,14,Color(.98,.94,.82,.83*opacity),width,true)
	canvas.draw_set_transform(Vector2.ZERO)


static func spray(canvas: CanvasItem, at: Vector2, age: float, size: float, alpha: float) -> void:
	if age < 0. or age >= 1.: return
	for i in 12:
		var t := age*(1.+.51*absf(cos(i*1.6)))
		if t >= 1.: continue
		var height := .29+.51*absf(sin(i*3.71))
		var pos := at + size*Vector2(cos(i*2.4)*t,.15*t*sin(i*2.4)-4.*t*(1.-t)*height)
		canvas.draw_circle(pos,(1.+size*(.020+.01*(i%3)))*(1.-.55*t),Color(.93,.96,1.,alpha*(1.-t)),true,-1.,true)
