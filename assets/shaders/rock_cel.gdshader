shader_type canvas_item;
// Art round (28/11): cel light on the drawn rocks (Asteroid, MegaAsteroid). One key
// light from the top-left of the SCREEN (bible 2): a hard-edged shade on the
// bottom-right and a crisp highlight band on the top-left rim. The light stays put
// while the rock turns, with no redraw: the offset from the rock's centre is taken in
// world space in vertex(). Pixels outside the rock (its HP bar) are left alone.
// Display only: the polygon, collision and every random draw stay as they were.

uniform float radius = 40.0;
uniform float shade_mul = 0.62;
uniform vec4 shade_tint : source_color = vec4(0.74, 0.76, 1.0, 1.0);
uniform float lite_add = 0.28;
/// Offsets beyond this (in radii) are not the rock (the mega rock's HP bar).
uniform float inside_r = 1.16;

varying vec2 world_off;

void vertex() {
	world_off = (MODEL_MATRIX * vec4(VERTEX, 0.0, 0.0)).xy;
}

void fragment() {
	vec2 d = world_off / radius;
	float r = length(d);
	vec2 to_light = normalize(vec2(-1.0, -1.15));
	float aa = max(fwidth(r), 0.002) * 1.5;
	// shade: outside a disc shifted toward the light
	float shade = smoothstep(0.92 - aa, 0.92 + aa, length(d - to_light * 0.30));
	// highlight: outer rim on the light side
	float lite = smoothstep(0.80 - aa, 0.80 + aa, length(d + to_light * 0.26)) * step(0.15, dot(d, to_light));
	float inside = 1.0 - step(inside_r, r);
	vec3 rgb = COLOR.rgb;
	rgb = mix(rgb, rgb * shade_mul * shade_tint.rgb, shade * inside);
	rgb = mix(rgb, min(rgb + vec3(lite_add), vec3(1.0)), lite * inside * (1.0 - shade));
	COLOR.rgb = rgb;
}
