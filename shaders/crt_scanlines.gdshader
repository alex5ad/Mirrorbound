// Overlay vechi: acum doar o ușoară vignetă caldă, ca lumina unei torțe
// care cade pe marginea ecranului. Numele fișierului e păstrat pentru compatibilitate.
shader_type canvas_item;
render_mode unshaded;

uniform float line_spacing = 3.0;
uniform float line_intensity : hint_range(0.0, 1.0) = 0.0;
uniform float roll_speed = 0.0;
uniform float vignette : hint_range(0.0, 2.0) = 0.42;
uniform float flicker : hint_range(0.0, 0.2) = 0.012;
uniform vec4 tint : source_color = vec4(0.28, 0.18, 0.08, 1.0);

void fragment() {
	vec2 c = UV - vec2(0.5);
	float vig = smoothstep(0.12, 0.72, dot(c, c)) * vignette;
	float flick = flicker * (0.5 + 0.5 * sin(TIME * 7.0));
	COLOR = vec4(tint.rgb, clamp(vig + flick + line_intensity * 0.0, 0.0, 0.55));
}
