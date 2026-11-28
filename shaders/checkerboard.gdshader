// Podea din dale de piatră, cu rosturi și ușoare variații de nuanță.
// rect_size este setat de CheckerFloor.gd.
shader_type canvas_item;

uniform vec4 color_a : source_color = vec4(0.2314, 0.2039, 0.1686, 1.0); // #3b342b
uniform vec4 color_b : source_color = vec4(0.2745, 0.2392, 0.1922, 1.0); // #463d31
uniform vec2 rect_size = vec2(1024.0, 544.0);
uniform float tile_size = 32.0;
uniform float bevel : hint_range(0.0, 1.0) = 0.18;

void fragment() {
	vec2 p = UV * rect_size;
	vec2 cell = floor(p / tile_size);
	float offset = mod(cell.y, 2.0) * 0.5;
	vec2 shifted = vec2(p.x / tile_size + offset, p.y / tile_size);
	vec2 flag = floor(shifted);
	float checker = mod(flag.x + flag.y, 2.0);
	vec4 col = mix(color_a, color_b, checker);
	// rosturi între dale
	vec2 f = fract(shifted) * tile_size;
	float mortar = step(f.x, 1.5) + step(f.y, 1.5);
	col.rgb = mix(col.rgb, col.rgb * 0.55, clamp(mortar, 0.0, 1.0));
	// margine superioară mai luminoasă, ca piatra uzată
	col.rgb *= 1.0 - bevel * step(f.y, 3.0) * 0.5;
	COLOR = col;
}
