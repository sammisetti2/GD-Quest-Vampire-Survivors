shader_type canvas_item;

// Pie-shaped cooldown overlay for a hotbar slot.
// `remaining` is the fraction of cooldown left (1 = fully covered, 0 = clear).
uniform float remaining : hint_range(0.0, 1.0) = 0.0;
uniform vec4 shade_color : source_color = vec4(0.03, 0.04, 0.08, 0.72);
uniform vec2 box_size = vec2(92.0, 92.0);
uniform float corner_radius = 11.0;

float rounded_box_sdf(vec2 p, vec2 half_size, float radius) {
	vec2 q = abs(p) - half_size + radius;
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - radius;
}

void fragment() {
	vec2 p = (UV - 0.5) * box_size;
	float shape_alpha = 1.0 - smoothstep(-0.75, 0.75, rounded_box_sdf(p, box_size * 0.5, corner_radius));

	// Angle measured clockwise from the top of the slot.
	vec2 centered = UV - vec2(0.5);
	float angle = atan(centered.x, -centered.y);
	if (angle < 0.0) {
		angle += TAU;
	}

	float covered = step(angle, remaining * TAU);
	COLOR = vec4(shade_color.rgb, shade_color.a * shape_alpha * covered);
}
