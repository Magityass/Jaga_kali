shader_type canvas_item;

uniform vec4 ripple_color : source_color = vec4(0.75, 0.96, 1.0, 0.28);
uniform float wave_speed : hint_range(0.0, 8.0) = 1.8;
uniform float line_density : hint_range(10.0, 90.0) = 36.0;
uniform float flow_speed : hint_range(-5.0, 5.0) = 0.6;

void fragment() {
	vec2 uv = UV;

	// Garis-garis riak halus yang mengalir
	float r1 = sin((uv.y * line_density) + (uv.x * 6.0) + (TIME * wave_speed));
	float r2 = cos((uv.y * (line_density * 1.45)) - (uv.x * 4.0) - (TIME * (wave_speed * 0.7)));
	float flow = sin((uv.x * 14.0) + (TIME * flow_speed));

	float mask = smoothstep(0.62, 0.96, r1 * 0.55 + r2 * 0.45);
	mask *= (0.65 + 0.35 * flow);

	COLOR = vec4(ripple_color.rgb, ripple_color.a * mask);
}