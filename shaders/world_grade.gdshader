shader_type canvas_item;
render_mode unshaded;

uniform sampler2D scene_color : hint_screen_texture, filter_linear;
uniform vec3 air : source_color = vec3(0.80, 0.75, 0.53);
uniform vec3 warmth : source_color = vec3(1.0, 0.91, 0.76);
uniform float haze = 0.17;
uniform float rays = 0.12;
uniform float aspect_ratio = 1.5;

void fragment() {
	vec2 uv = SCREEN_UV;
	vec3 color = texture(scene_color, uv).rgb;
	vec2 centered = (uv - 0.5) * vec2(aspect_ratio, 1.0);
	float edge = smoothstep(0.29, 0.92, length(centered));
	float vapor = (0.38 + 0.26 * sin(uv.x * 5.5 + uv.y * 3.8 + TIME * 0.13)) * (1.0 - smoothstep(0.06, 0.90, uv.y));
	float ray_space = uv.x + uv.y * 0.76;
	float beam = pow(max(0.0, sin(ray_space * 17.8 + 0.22 * sin(TIME * 0.22))), 12.0);
	beam *= (1.0 - smoothstep(0.04, 0.87, uv.y)) * (1.0 - smoothstep(0.19, 1.14, ray_space));
	color = mix(color, color * warmth, 0.26);
	color = (color - 0.43) * 1.075 + 0.43;
	color = mix(color, air, haze * vapor);
	color += air * beam * rays;
	color *= 1.0 - edge * 0.30;
	COLOR = vec4(clamp(color, vec3(0.0), vec3(1.0)), 1.0);
}
