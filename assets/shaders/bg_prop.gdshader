shader_type canvas_item;
// Art round (28/11): background props (planets, wreck, jellyfish, crystals, nebulae)
// sit BEHIND the action: less saturation, lower value and a pull toward the menu
// navy, so nothing in the sky reads as an enemy, a rock or a pickup. Picture only.

uniform float saturation = 0.45;
uniform float value_mul = 0.55;
/// Share of the colour pulled toward the space navy (#1B1F4B, bible 3).
uniform vec4 sky : source_color = vec4(0.106, 0.122, 0.294, 1.0);
uniform float sky_mix = 0.25;

varying vec4 vcol;

void vertex() {
	vcol = COLOR;
}

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	float l = dot(tex.rgb, vec3(0.299, 0.587, 0.114));
	vec3 rgb = mix(vec3(l), tex.rgb, saturation) * value_mul;
	rgb = mix(rgb, sky.rgb, sky_mix);
	COLOR = vec4(rgb, tex.a) * vcol;
}
