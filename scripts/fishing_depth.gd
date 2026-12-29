extends RefCounted

# Game transects. Samples every metre from shore, depths in decimetres.
const PROFILES := {
	"svitiaz": [
		0, 1, 2, 3, 4, 5, 7, 9, 11, 13,  # 0 m
		16, 19, 21, 22, 22, 21, 20, 19, 21, 26,  # 10 m
		32, 37, 40, 41, 43, 45, 47, 49, 51, 52,  # 20 m
		53, 54, 55, 56, 55, 54, 53, 52, 51, 50,  # 30 m
		49, 47, 44, 42, 40, 39, 39, 38, 38, 38,  # 40 m
		39, 41, 43, 44, 48, 53, 58, 63, 67, 69,  # 50 m
		71, 73, 75, 77, 78, 78, 80, 81, 81, 82,  # 60 m
		81, 81, 80, 79, 78, 78, 77, 78, 79, 80,  # 70 m
		81, 84, 88, 92, 96, 100, 103, 105, 108, 111,  # 80 m
		114, 117, 119, 119, 120, 121, 121, 122, 123, 123,  # 90 m
		122, 120, 117, 115, 114, 113, 112, 112, 111, 112,  # 100 m
		113, 114, 115, 116, 117, 119, 122, 126, 130, 133,  # 110 m
		135,  # 120 m
	],
	"dnipro":  [
		0, 4, 8, 12, 16, 19, 21, 23, 22, 20,  # 0 m
		18, 19, 22, 28, 34, 41, 46, 49, 48, 45,  # 10 m
		41, 38, 36, 35, 34, 34, 34, 33, 33, 32,  # 20 m
		31, 30, 28, 27, 26, 26, 25, 24, 24, 25,  # 30 m
		25, 26, 28, 32, 36, 40, 42, 45, 50, 55,  # 40 m
		60, 63, 63, 64, 65, 66, 66, 65, 64, 62,  # 50 m
		61, 60, 59, 57, 53, 49, 47, 47, 46, 46,  # 60 m
		45, 44, 44, 45, 46, 48, 49, 53, 58, 64,  # 70 m
		69, 74, 78, 80, 82, 86, 89, 91, 93, 93,  # 80 m
		94, 95, 96, 97, 97, 96, 95, 93, 92, 91,  # 90 m
		88, 83, 78, 73, 70, 68, 64, 60, 56, 54,  # 100 m
		53, 52, 52, 51, 50, 51, 52, 54, 55, 56,  # 110 m
		57,  # 120 m
	],
	"tisza":   [
		0, 2, 5, 9, 13, 16, 17, 15, 12, 9,  # 0 m
		7, 6, 8, 11, 16, 20, 24, 25, 23, 19,  # 10 m
		14, 10, 8, 6, 4, 4, 3, 4, 5, 6,  # 20 m
		8, 11, 13, 15, 18, 20, 22, 24, 26, 28,  # 30 m
		29, 29, 30, 28, 25, 23, 20, 15, 12, 8,  # 40 m
		4, 2, 0,  # 50–52 m, far bank
	],
}
const MIN_RANGE := 2
const MIN_WATER := 6

# The Tisza profile runs perpendicular to the current. Casts head diagonally
# downstream at 45 degrees. Both the depth sounder and the float use this axis.
const TISZA_WIDTH := 52.0
const TISZA_ANGLE := PI / 4.


static func across(water: String, metres: float) -> float:
	return metres * cos(TISZA_ANGLE) if water == "tisza" else float(metres)


static func max_cast(water: String) -> int:
	if water == "tisza":
		return floori(TISZA_WIDTH / cos(TISZA_ANGLE))
	return PROFILES[water].size() - 1


static func bottom(water: String, metres: int) -> int:
	var profile: Array = PROFILES[water]
	var x := clampf(across(water, metres), 0., profile.size() - 1.)
	return roundi(lerpf(profile[floori(x)], profile[ceili(x)], x - floorf(x)))


# Once the sinkers rest on the bottom the line stops holding the float up.
# At 30 cm of excess drop even the last shot is supported by the bed.
static func slack_fraction(drop_dm: int, bottom_dm: int) -> float:
	return smoothstep(0.,3.,drop_dm-bottom_dm)


# Preserve the same shoreline projection during the cast, runs and retrieval.
static func project(water: String, metres: float) -> Vector2:
	if water == "tisza":
		var t := clampf(across(water,metres) / TISZA_WIDTH,0.,1.)
		var projected := 1.55 * t / (1. + .55 * t)
		return Vector2(.51,.85).lerp(Vector2(.39,.516),projected)
	var fraction := (metres-2.)/(metres+6.)
	# Keep the landing marker, the throw and the line on the same bearing.
	var bearing := lerpf(.504,.548,fraction) if water=="dnipro" else .495
	return Vector2(bearing,lerpf(.778,.514,fraction))

# Bottom rigs are cast a little to the side of the rod. Keep the same
# distance/depth profile, with the braid clear of the blank and its rest.
static func feeder_project(water: String, metres: float) -> Vector2:
	var p := project(water,maxf(float(MIN_RANGE),metres))
	if water=="tisza":
		# The gravel shelf is visible with bottom gear. Project the last
		# few metres into open water without changing the far bank.
		var near := clampf((p.y-.516)/.334,0.,1.)
		p.y -= .078*near*near
	if metres<MIN_RANGE:
		# Stop at the wet edge during the final lift, not under the handle.
		p.y = lerpf(.783 if water=="tisza" else .795,p.y,clampf(metres/MIN_RANGE,0.,1.))
	# Keep the point of entry clear of the two buttons at the near bank.
	var channel := .548 if water=="dnipro" else (.425 if water=="tisza" else .502)
	p.x = lerpf(.508,channel,smoothstep(.35,18.,metres))
	return p
