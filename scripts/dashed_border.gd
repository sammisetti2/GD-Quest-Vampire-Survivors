class_name DashedBorder
extends Control

## Draws a dashed, rounded-rectangle outline around this control's rect.
## Used on the W hotbar slot to mark it as the follow-up combo button:
## the dashes march around the border and pulse gently while it is visible.

@export var color: Color = Color(1.0, 0.85, 0.25)
@export var line_width: float = 2.5
@export var dash_length: float = 8.0
@export var gap_length: float = 6.0
@export var corner_radius: float = 11.0
## Pixels per second the dashes travel around the border. 0 keeps them still.
@export var march_speed: float = 26.0
## How quickly the border pulses between dim and bright. 0 disables pulsing.
@export var pulse_speed: float = 5.0

const CORNER_STEPS: int = 8

var _time: float = 0.0


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_time += delta
	if march_speed > 0.0 or pulse_speed > 0.0:
		queue_redraw()


func _draw() -> void:
	var outline: PackedVector2Array = _build_outline()
	var total_length: float = 0.0
	for i in outline.size() - 1:
		total_length += outline[i].distance_to(outline[i + 1])
	if total_length <= 0.0:
		return

	var pulse: float = 1.0 - 0.18 * (0.5 - 0.5 * cos(_time * pulse_speed))
	var draw_color := Color(color.r, color.g, color.b, color.a * pulse)
	var glow_color := Color(color.r, color.g, color.b, color.a * pulse * 0.3)
	var period: float = dash_length + gap_length
	var offset: float = fposmod(_time * march_speed, period)

	var dash_start: float = -offset
	while dash_start < total_length:
		_draw_wrapped_dash(outline, total_length, dash_start, dash_start + dash_length, draw_color, glow_color)
		dash_start += period


func _build_outline() -> PackedVector2Array:
	var points := PackedVector2Array()
	var rect_size: Vector2 = size
	var radius: float = minf(corner_radius, minf(rect_size.x, rect_size.y) * 0.5)
	var corners: Array[Vector2] = [
		Vector2(rect_size.x - radius, radius),
		Vector2(rect_size.x - radius, rect_size.y - radius),
		Vector2(radius, rect_size.y - radius),
		Vector2(radius, radius),
	]
	var start_angles: Array[float] = [-PI * 0.5, 0.0, PI * 0.5, PI]
	for i in corners.size():
		var center: Vector2 = corners[i]
		for step in CORNER_STEPS + 1:
			var angle: float = start_angles[i] + PI * 0.5 * float(step) / float(CORNER_STEPS)
			points.append(center + Vector2(cos(angle), sin(angle)) * radius)
	if points.size() > 0:
		points.append(points[0])
	return points


func _draw_wrapped_dash(
	outline: PackedVector2Array,
	total_length: float,
	from_distance: float,
	to_distance: float,
	draw_color: Color,
	glow_color: Color
) -> void:
	var start: float = fposmod(from_distance, total_length)
	var end: float = fposmod(to_distance, total_length)
	if end > start:
		_draw_dash(outline, start, end, draw_color, glow_color)
	else:
		_draw_dash(outline, start, total_length, draw_color, glow_color)
		_draw_dash(outline, 0.0, end, draw_color, glow_color)


func _draw_dash(
	outline: PackedVector2Array,
	from_distance: float,
	to_distance: float,
	draw_color: Color,
	glow_color: Color
) -> void:
	if to_distance <= from_distance:
		return

	var points := PackedVector2Array()
	var travelled: float = 0.0
	for i in outline.size() - 1:
		var point_a: Vector2 = outline[i]
		var point_b: Vector2 = outline[i + 1]
		var segment_length: float = point_a.distance_to(point_b)
		if segment_length > 0.0:
			var segment_start: float = travelled
			var segment_end: float = travelled + segment_length
			if segment_end > from_distance and segment_start < to_distance:
				var t_start: float = clampf((from_distance - segment_start) / segment_length, 0.0, 1.0)
				var t_end: float = clampf((to_distance - segment_start) / segment_length, 0.0, 1.0)
				var dash_a: Vector2 = point_a.lerp(point_b, t_start)
				var dash_b: Vector2 = point_a.lerp(point_b, t_end)
				if points.is_empty() or points[points.size() - 1].distance_to(dash_a) > 0.001:
					points.append(dash_a)
				if points[points.size() - 1].distance_to(dash_b) > 0.001:
					points.append(dash_b)
			travelled = segment_end
			if travelled >= to_distance:
				break

	if points.size() >= 2:
		draw_polyline(points, glow_color, line_width * 2.2, true)
		draw_polyline(points, draw_color, line_width, true)
