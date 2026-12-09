shader_type canvas_item;
// Darkness closing in from the screen edges. Used for low fuel and for the
// lamp going out, when it shrinks to the lamp room window.
uniform vec2 center = vec2(0.5, 0.5);
uniform float radius = 1.15;
uniform float softness = 0.75;
uniform float strength = 0.55;

void fragment() {
	vec2 d = (UV - center) * vec2(1.7778, 1.0);
	float v = smoothstep(radius - softness, radius, length(d));
	COLOR = vec4(0.0, 0.004, 0.015, v * strength);
}
