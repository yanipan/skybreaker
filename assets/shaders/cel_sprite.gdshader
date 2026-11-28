shader_type canvas_item;
// Art round (28/11): pulls the painted in-play sprites (enemies, bosses) toward the
// Arcade Cel look of the menus, Kai and the icon set without touching a file:
// a closed navy outline (#0E1030, bible 1) measured in SCREEN pixels, a little more
// saturation and value, an optional hue turn of the blue / cyan parts away from the
// hero's sky blue (art round item 4).
// Display only: the sprite's node, size and collision never change.

uniform vec4 outline_color : source_color = vec4(0.055, 0.063, 0.188, 1.0);
/// Outline width in screen pixels (fwidth of UV turns it into texture space).
uniform float outline_px = 2.5;
/// Colour flattening: saturation and value multipliers.
uniform float saturation = 1.12;
uniform float value_mul = 1.08;
/// Hue turn (in turns, 0..1) applied only to blue / cyan pixels (hue about 0.45..0.68).
uniform float blue_hue_to = -1.0;

vec3 rgb2hsv(vec3 c) {
	vec4 K = vec4(0.0, -1.0 / 3.0, 2.0 / 3.0, -1.0);
	vec4 p = mix(vec4(c.bg, K.wz), vec4(c.gb, K.xy), step(c.b, c.g));
	vec4 q = mix(vec4(p.xyw, c.r), vec4(c.r, p.yzx), step(p.x, c.r));
	float d = q.x - min(q.w, q.y);
	float e = 1.0e-10;
	return vec3(abs(q.z + (q.w - q.y) / (6.0 * d + e)), d / (q.x + e), q.x);
}

vec3 hsv2rgb(vec3 c) {
	vec4 K = vec4(1.0, 2.0 / 3.0, 1.0 / 3.0, 3.0);
	vec3 p = abs(fract(c.xxx + K.xyz) * 6.0 - K.www);
	return c.z * mix(K.xxx, clamp(p - K.xxx, 0.0, 1.0), c.y);
}

varying vec4 vcol;

void vertex() {
	vcol = COLOR;   // vertex colour x modulate (fragment COLOR already holds the texture)
}

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	float o = 0.0;
	vec2 px = fwidth(UV) * outline_px;   // outside the branch: derivatives need uniform control flow
	// outline taps only where the sprite is not already solid (most of the sprite skips them)
	if (tex.a < 0.99) {
		o = max(o, texture(TEXTURE, UV + vec2(px.x, 0.0)).a);
		o = max(o, texture(TEXTURE, UV - vec2(px.x, 0.0)).a);
		o = max(o, texture(TEXTURE, UV + vec2(0.0, px.y)).a);
		o = max(o, texture(TEXTURE, UV - vec2(0.0, px.y)).a);
	}
	if (tex.a <= 0.003) {
		// empty pixel: outline or nothing, no colour work
		COLOR = vec4(outline_color.rgb, o * outline_color.a) * vcol;
	} else {
		vec3 hsv = rgb2hsv(tex.rgb);
		if (blue_hue_to >= 0.0) {
			// weight: inside the blue / cyan band, and only where there is colour to turn
			float w = smoothstep(0.42, 0.47, hsv.x) * (1.0 - smoothstep(0.68, 0.73, hsv.x)) * smoothstep(0.12, 0.3, hsv.y);
			hsv.x = mix(hsv.x, blue_hue_to, w);
		}
		hsv.y = clamp(hsv.y * saturation, 0.0, 1.0);
		hsv.z = clamp(hsv.z * value_mul, 0.0, 1.0);
		vec3 rgb = hsv2rgb(hsv);
		rgb = mix(outline_color.rgb, rgb, tex.a);
		float a = max(tex.a, o * outline_color.a);
		COLOR = vec4(rgb, a) * vcol;
	}
}
