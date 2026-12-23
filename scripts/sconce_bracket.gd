extends Node2D
## Procedural gothic wall sconce: backplate, two scroll arms and two torch bowls.
## Everything is drawn in local coordinates with _draw(). No textures or meshes are used.

const GOLD_DEEP := Color(0.165, 0.085, 0.210, 0.55)
const GOLD_SHADOW := Color(0.290, 0.175, 0.135, 1.0)
const GOLD_DARK := Color(0.420, 0.294, 0.180, 1.0)
const GOLD_MID := Color(0.541, 0.427, 0.231, 1.0)
const GOLD_LIGHT := Color(0.722, 0.549, 0.353, 1.0)
const GOLD_PALE := Color(0.870, 0.720, 0.520, 1.0)
const PLATE_DARK := Color(0.110, 0.050, 0.180, 1.0)
const PLATE_MID := Color(0.196, 0.094, 0.286, 1.0)
const CUP_INNER := Color(0.075, 0.032, 0.125, 1.0)
const GEM_DARK := Color(0.300, 0.100, 0.520, 1.0)
const GEM_MID := Color(0.608, 0.188, 1.000, 1.0)
const GEM_LIGHT := Color(0.850, 0.720, 1.000, 1.0)

func _ready() -> void:
	queue_redraw()

func _draw() -> void:
	_draw_finials()
	_draw_backplate()
	for side: float in [-1.0, 1.0]:
		_draw_arm(side)
		_draw_scrolls(side)
	for side: float in [-1.0, 1.0]:
		_draw_cup(side)

func _draw_finials() -> void:
	# Upper spear finial with a small amethyst cabochon.
	var spear := PackedVector2Array([
		Vector2(0.0, -176.0), Vector2(8.0, -152.0), Vector2(11.0, -136.0),
		Vector2(6.0, -122.0), Vector2(-6.0, -122.0), Vector2(-11.0, -136.0), Vector2(-8.0, -152.0)
	])
	draw_colored_polygon(_translated(spear, Vector2(4.0, 5.0)), GOLD_DEEP)
	draw_colored_polygon(spear, GOLD_MID)
	draw_colored_polygon(PackedVector2Array([
		Vector2(0.0, -176.0), Vector2(8.0, -152.0), Vector2(0.0, -140.0), Vector2(-8.0, -152.0)
	]), GOLD_LIGHT)
	draw_polyline(_closed(spear), GOLD_DARK, 3.5, true)
	draw_circle(Vector2(0.0, -137.0), 5.4, GOLD_DARK, true)
	draw_circle(Vector2(0.0, -137.0), 4.0, GEM_MID, true)
	draw_circle(Vector2(-1.2, -138.4), 1.4, GEM_LIGHT, true)

	# Lower drop finial.
	var drop := PackedVector2Array([
		Vector2(0.0, 112.0), Vector2(9.0, 131.0), Vector2(0.0, 158.0), Vector2(-9.0, 131.0)
	])
	draw_colored_polygon(_translated(drop, Vector2(4.0, 5.0)), GOLD_DEEP)
	draw_colored_polygon(drop, GOLD_MID)
	draw_colored_polygon(PackedVector2Array([
		Vector2(0.0, 112.0), Vector2(9.0, 131.0), Vector2(0.0, 132.0)
	]), GOLD_LIGHT)
	draw_polyline(_closed(drop), GOLD_DARK, 3.5, true)
	draw_circle(Vector2(0.0, 132.0), 3.2, GEM_MID, true)
	draw_circle(Vector2(-0.8, 131.2), 1.2, GEM_LIGHT, true)

func _draw_backplate() -> void:
	var plate := PackedVector2Array([
		Vector2(0.0, -126.0), Vector2(17.0, -108.0), Vector2(25.0, -80.0),
		Vector2(31.0, -30.0), Vector2(26.0, 24.0), Vector2(15.0, 68.0),
		Vector2(0.0, 116.0), Vector2(-15.0, 68.0), Vector2(-26.0, 24.0),
		Vector2(-31.0, -30.0), Vector2(-25.0, -80.0), Vector2(-17.0, -108.0)
	])
	draw_colored_polygon(_translated(plate, Vector2(6.0, 8.0)), GOLD_DEEP)
	draw_colored_polygon(plate, PLATE_MID)
	draw_polyline(_closed(plate), GOLD_DARK, 7.0, true)
	draw_polyline(_closed(plate), GOLD_MID, 3.2, true)

	# Light catches the upper-left half of the plate edge.
	var left_edge := PackedVector2Array([
		Vector2(0.0, -122.0), Vector2(-15.0, -105.0), Vector2(-22.0, -79.0),
		Vector2(-27.0, -30.0), Vector2(-22.0, 22.0), Vector2(-12.0, 63.0)
	])
	draw_polyline(left_edge, GOLD_LIGHT, 2.0, true)

	var inner := _scaled(plate, 0.66)
	draw_colored_polygon(inner, PLATE_DARK)
	draw_polyline(_closed(inner), GOLD_DARK, 2.4, true)
	draw_polyline(_closed(_scaled(plate, 0.58)), GOLD_MID, 1.2, true)

	# Central raised rib.
	draw_line(Vector2(0.0, -108.0), Vector2(0.0, 96.0), GOLD_SHADOW, 9.0, true)
	draw_line(Vector2(0.0, -108.0), Vector2(0.0, 96.0), GOLD_MID, 4.6, true)
	draw_line(Vector2(-1.2, -102.0), Vector2(-1.2, 22.0), GOLD_PALE, 1.6, true)

	# Rivets and a central amethyst.
	for y: float in [-92.0, -58.0, 35.0, 68.0]:
		draw_circle(Vector2(0.0, y), 5.2, GOLD_DARK, true)
		draw_circle(Vector2(0.0, y), 3.2, GOLD_LIGHT, true)
		draw_circle(Vector2(-0.9, y - 1.0), 1.2, GOLD_PALE, true)
	draw_circle(Vector2(0.0, -12.0), 12.0, GOLD_SHADOW, true)
	draw_circle(Vector2(0.0, -12.0), 9.0, GOLD_MID, true)
	draw_circle(Vector2(0.0, -12.0), 6.0, GEM_DARK, true)
	draw_circle(Vector2(-1.5, -13.5), 2.2, GEM_LIGHT, true)

func _draw_arm(side: float) -> void:
	var p0 := Vector2(side * 8.0, 56.0)
	var p1 := Vector2(side * 68.0, 88.0)
	var p2 := Vector2(side * 100.0, 22.0)
	var p3 := Vector2(side * 92.0, -72.0)
	var arm := _bezier(p0, p1, p2, p3, 28)

	draw_polyline(_translated(arm, Vector2(4.0, 6.0)), GOLD_DEEP, 19.0, true)
	draw_polyline(arm, GOLD_SHADOW, 15.0, true)
	draw_polyline(arm, GOLD_DARK, 12.5, true)
	draw_polyline(arm, GOLD_MID, 8.6, true)
	draw_polyline(_translated(arm, Vector2(-1.2, -2.2)), GOLD_LIGHT, 3.1, true)
	# A thin pale highlight along the upper side only.
	draw_polyline(_translated(arm.slice(3, 21), Vector2(-1.8, -3.0)), GOLD_PALE, 1.2, true)

	# Collar where the arm meets the backplate.
	var collar := Vector2(side * 10.0, 56.0)
	draw_circle(collar, 13.0, GOLD_SHADOW, true)
	draw_circle(collar, 10.5, GOLD_MID, true)
	draw_circle(collar, 5.0, GOLD_DARK, true)
	draw_circle(collar + Vector2(-2.0, -2.0), 2.0, GOLD_PALE, true)

func _draw_scrolls(side: float) -> void:
	# Large under-scroll, a smaller shoulder scroll and a tiny inner curl.
	_draw_spiral(Vector2(side * 51.0, 50.0), 15.0, 3.2, 1.28, 2.1, side)
	_draw_spiral(Vector2(side * 86.0, 14.0), 12.0, 2.4, 1.18, -0.4, side)
	_draw_spiral(Vector2(side * 25.0, 78.0), 8.0, 2.0, 1.05, 1.2, side)

	# Gold bead in the centre of the large scroll.
	var bead := Vector2(side * 51.0, 50.0)
	draw_circle(bead, 5.0, GOLD_SHADOW, true)
	draw_circle(bead, 3.4, GOLD_MID, true)
	draw_circle(bead + Vector2(-1.0, -1.0), 1.2, GOLD_PALE, true)

func _draw_spiral(center: Vector2, start_radius: float, end_radius: float, turns: float, angle_offset: float, side: float) -> void:
	var points := PackedVector2Array()
	var steps: int = 34
	for i in range(steps + 1):
		var f: float = float(i) / float(steps)
		var angle: float = angle_offset + f * turns * TAU
		var radius: float = lerpf(start_radius, end_radius, f)
		points.append(center + Vector2(cos(angle) * radius * side, sin(angle) * radius))
	draw_polyline(_translated(points, Vector2(3.5, 5.0)), GOLD_DEEP, 8.5, true)
	draw_polyline(points, GOLD_SHADOW, 7.0, true)
	draw_polyline(points, GOLD_DARK, 5.4, true)
	draw_polyline(points, GOLD_MID, 3.2, true)
	draw_polyline(_translated(points, Vector2(-0.8, -1.4)), GOLD_LIGHT, 1.1, true)

func _draw_cup(side: float) -> void:
	var cx: float = side * 92.0

	# Short stem below the bowl.
	var stem := PackedVector2Array([
		Vector2(cx - 9.0, -56.0), Vector2(cx + 9.0, -56.0), Vector2(cx + 14.0, -36.0),
		Vector2(cx + 8.0, -24.0), Vector2(cx - 8.0, -24.0), Vector2(cx - 14.0, -36.0)
	])
	draw_colored_polygon(_translated(stem, Vector2(3.5, 5.0)), GOLD_DEEP)
	draw_colored_polygon(stem, GOLD_DARK)
	draw_polyline(_closed(stem), GOLD_SHADOW, 4.0, true)
	draw_line(Vector2(cx - 8.0, -45.0), Vector2(cx + 8.0, -45.0), GOLD_LIGHT, 2.6, true)
	draw_line(Vector2(cx - 11.0, -34.0), Vector2(cx + 11.0, -34.0), GOLD_MID, 2.2, true)

	# Bowl: dark silhouette, mid body, lit left plane, shaded right plane.
	var bowl := PackedVector2Array([
		Vector2(cx - 32.0, -81.0), Vector2(cx + 32.0, -81.0), Vector2(cx + 24.0, -60.0),
		Vector2(cx + 11.0, -48.0), Vector2(cx - 11.0, -48.0), Vector2(cx - 24.0, -60.0)
	])
	draw_colored_polygon(_translated(bowl, Vector2(4.0, 6.0)), GOLD_DEEP)
	draw_colored_polygon(bowl, GOLD_DARK)
	draw_colored_polygon(PackedVector2Array([
		Vector2(cx - 30.0, -80.0), Vector2(cx - 5.0, -80.0), Vector2(cx - 5.0, -50.0),
		Vector2(cx - 11.0, -48.0), Vector2(cx - 24.0, -60.0)
	]), GOLD_MID)
	draw_colored_polygon(PackedVector2Array([
		Vector2(cx - 29.0, -80.0), Vector2(cx - 15.0, -80.0), Vector2(cx - 19.0, -62.0),
		Vector2(cx - 24.0, -60.0)
	]), GOLD_LIGHT)
	draw_colored_polygon(PackedVector2Array([
		Vector2(cx + 20.0, -80.0), Vector2(cx + 31.0, -80.0), Vector2(cx + 24.0, -60.0),
		Vector2(cx + 15.0, -52.0)
	]), GOLD_SHADOW)
	draw_polyline(_closed(bowl), Color(0.105, 0.050, 0.165, 1.0), 4.5, true)
	draw_polyline(_closed(bowl), GOLD_DARK, 2.0, true)

	# Small diamond ornament on the front of the bowl.
	var gem := Vector2(cx, -63.0)
	var diamond := PackedVector2Array([
		gem + Vector2(0.0, -8.0), gem + Vector2(6.5, 0.0), gem + Vector2(0.0, 8.0), gem + Vector2(-6.5, 0.0)
	])
	draw_colored_polygon(diamond, GOLD_SHADOW)
	draw_polyline(_closed(diamond), GOLD_PALE, 1.5, true)
	draw_circle(gem + Vector2(-0.6, -0.6), 2.4, GEM_MID, true)
	draw_circle(gem + Vector2(-1.2, -1.2), 0.9, GEM_LIGHT, true)

	# Torch rim: a dark well inside a thick gold ellipse.
	var rim_center := Vector2(cx, -81.0)
	var rim_outer := _ellipse(rim_center, 35.0, 10.5, 34)
	var rim_inner := _ellipse(rim_center + Vector2(0.0, 0.3), 27.0, 6.4, 30)
	draw_colored_polygon(_translated(rim_outer, Vector2(2.0, 4.5)), GOLD_DEEP)
	draw_colored_polygon(rim_outer, GOLD_SHADOW)
	draw_colored_polygon(_ellipse(rim_center, 33.0, 9.0, 34), GOLD_DARK)
	draw_colored_polygon(_ellipse(rim_center + Vector2(-1.0, -2.0), 32.0, 8.3, 34), GOLD_MID)
	draw_colored_polygon(rim_inner, CUP_INNER)
	draw_polyline(_closed(rim_inner), GOLD_SHADOW, 2.4, true)

	# Bright top arc of the rim, where the light from the flame hits the metal.
	var top_arc := _arc_points(rim_center + Vector2(0.0, -1.4), 33.0, 8.8, PI * 1.02, PI * 1.98, 24)
	draw_polyline(top_arc, GOLD_PALE, 2.2, true)
	# Two tiny prongs that hold the torch wick.
	for dx: float in [-9.0, 9.0]:
		draw_line(rim_center + Vector2(dx, -2.0), rim_center + Vector2(dx * 0.8, -8.0), GOLD_LIGHT, 3.0, true)
		draw_circle(rim_center + Vector2(dx * 0.8, -8.0), 2.2, GOLD_PALE, true)

# ---------------------------------------------------------------------------
# Drawing helpers
# ---------------------------------------------------------------------------

func _closed(points: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array(points)
	if out.size() > 0:
		out.append(out[0])
	return out

func _translated(points: PackedVector2Array, offset: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p: Vector2 in points:
		out.append(p + offset)
	return out

func _scaled(points: PackedVector2Array, factor: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p: Vector2 in points:
		out.append(p * factor)
	return out

func _ellipse(center: Vector2, rx: float, ry: float, segments: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in range(segments):
		var angle: float = TAU * float(i) / float(segments)
		out.append(center + Vector2(cos(angle) * rx, sin(angle) * ry))
	return out

func _arc_points(center: Vector2, rx: float, ry: float, start_angle: float, end_angle: float, segments: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in range(segments + 1):
		var f: float = float(i) / float(segments)
		var angle: float = lerpf(start_angle, end_angle, f)
		out.append(center + Vector2(cos(angle) * rx, sin(angle) * ry))
	return out

func _bezier(p0: Vector2, p1: Vector2, p2: Vector2, p3: Vector2, steps: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in range(steps + 1):
		var t: float = float(i) / float(steps)
		var u: float = 1.0 - t
		out.append(p0 * (u * u * u) + p1 * (3.0 * u * u * t) + p2 * (3.0 * u * t * t) + p3 * (t * t * t))
	return out
