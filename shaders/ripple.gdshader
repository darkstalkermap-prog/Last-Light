shader_type canvas_item;
// Breaks a mirrored reflection into rippling horizontal bands.
uniform float strength = 1.0;

void vertex() {
	VERTEX.x += sin(VERTEX.y * 0.09 + TIME * 1.8) * 3.0 * strength;
}

void fragment() {
	float band = sin(FRAGCOORD.y * 0.55 + TIME * 2.4 + sin(FRAGCOORD.x * 0.012 + TIME * 0.6) * 2.2);
	COLOR.a *= mix(1.0, smoothstep(-0.55, 0.45, band), strength);
}
