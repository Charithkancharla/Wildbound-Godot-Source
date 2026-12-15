shader_type canvas_item;

uniform sampler2D streambed : source_color, filter_linear_mipmap, repeat_enable;
uniform vec3 deep_color : source_color = vec3(0.025, 0.20, 0.17);
uniform vec3 shallow_color : source_color = vec3(0.29, 0.63, 0.49);
uniform float half_width = 84.0;
uniform float crossing_y = 824.0;
uniform float crossing_x = 1280.0;
uniform float speed = 1.0;
varying vec2 site;

void vertex() {
	site = VERTEX;
}

void fragment() {
	float river_x = crossing_x + 31.0 * sin((site.y - crossing_y) * 0.006) + 11.0 * sin((site.y - crossing_y) * 0.016);
	float local_x = abs(site.x - river_x) / half_width;
	float broken_bank = sin(site.y * 0.11 + 1.2 * sin(site.y * 0.035)) * 0.049 + sin(site.y * 0.39) * 0.032;
	float shore = smoothstep(0.52, 1.07, local_x + broken_bank);
	float t = TIME * speed;
	vec2 p = site * vec2(0.0075, 0.0045);
	float wave = sin(site.y * 0.137 - t * 3.7 + site.x * 0.062 + sin(site.x * 0.085 + t) * 1.8);
	float ripple = sin(site.y * 0.186 - t * 2.65 - site.x * 0.047 + cos(site.y * 0.073 + t));
	vec2 refraction = vec2(wave * 0.024, ripple * 0.022);
	vec3 stones = texture(streambed, p + refraction - vec2(0.0,t*0.14)).rgb;
	vec3 water = mix(deep_color, shallow_color, shore * 0.61);
	water = mix(water, water * (0.52 + stones * 1.65), 0.33 + shore * 0.25);
	float broken_light = sin(site.y * 0.038 + 2.7 * sin(site.x * 0.099) - t * 0.92);
	float shine = smoothstep(0.66, 0.99, wave * 0.65 + ripple * 0.35) * smoothstep(0.14, 0.91, broken_light);
	float foam = smoothstep(0.94, 1.012, local_x + broken_bank) * smoothstep(0.26, 0.83, ripple);
	water += shallow_color * (shine * 0.45 + foam * 0.44);
	COLOR = vec4(water, (1.0 - smoothstep(0.93, 1.016, local_x + broken_bank)));
}
