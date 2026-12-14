shader_type canvas_item;

uniform sampler2D ground_map : source_color, filter_linear_mipmap, repeat_enable;
uniform vec3 undertone : source_color = vec3(0.69, 0.76, 0.62);
varying vec2 world_position;

void vertex() {
	world_position = VERTEX;
}

vec2 mirrored(vec2 p) {
	return 1.0 - abs(fract(p * 0.5) * 2.0 - 1.0);
}

void fragment() {
	vec2 p = world_position / 382.0;
	vec2 wobble = vec2(sin(p.y * 2.43), cos(p.x * 2.16)) * 0.048;
	vec3 detailed = texture(ground_map, mirrored(p + wobble)).rgb;
	vec3 blended = texture(ground_map, mirrored(p * vec2(-0.65, 0.79) + vec2(0.43, 1.28))).rgb;
	float large_pattern = 0.54 + 0.32 * sin(p.x * 1.08 + sin(p.y * 1.8));
	vec3 soil = mix(detailed, blended, large_pattern * 0.31);
	float contour = 0.82 + 0.19 * sin(p.x * 1.67 - p.y * 0.81) * cos(p.y * 0.87 + p.x * 0.38);
	COLOR = vec4(soil * mix(vec3(1.0), undertone, 0.47) * contour, 1.0);
}
