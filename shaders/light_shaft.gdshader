// Soft shaft of warm light from a window, torch or treasure chest.
shader_type canvas_item;
render_mode blend_add, unshaded;

uniform vec4 beam_color : source_color = vec4(0.898, 0.604, 0.271, 1.0); // #e59a45
uniform float core_width : hint_range(0.0, 1.0) = 0.3;
uniform float intensity = 0.9;
uniform float stripe_speed = 0.0;
uniform float bottom_fade : hint_range(0.0, 1.0) = 0.4;

void fragment() {
	float x = abs(UV.x - 0.5) * 2.0;
	float glow = pow(1.0 - clamp(x, 0.0, 1.0), 1.8);
	float core = 1.0 - smoothstep(core_width * 0.5, core_width, x);
	float fade = 1.0 - bottom_fade * smoothstep(0.55, 1.0, UV.y);
	vec3 col = mix(beam_color.rgb, vec3(1.0, 0.92, 0.74), core * 0.7);
	COLOR = vec4(col * glow * intensity * fade * beam_color.a, glow * fade * beam_color.a);
}
