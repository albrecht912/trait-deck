shader_type spatial;
render_mode unshaded, blend_mix, cull_back, shadows_disabled;

// The objective marker: see-through yellow, clearer in the middle than at the edges, with a
// band of light that swipes down it and then rests. Values above 1 feed the glow effect.

uniform vec3 color : source_color = vec3(1.0, 0.68, 0.0);
uniform float alpha_middle : hint_range(0.0, 1.0) = 0.55;
uniform float alpha_edge : hint_range(0.0, 1.0) = 0.85;
uniform float swipe_time = 2.4;  // seconds from one swipe to the next
instance uniform float base = 0.0;  // this piece's height in the arrow, so the band crosses all of them as one

const float TOP = 2.5;
varying float along;

void vertex() {
	along = VERTEX.y + base + VERTEX.x * 0.4;  // slanted
}

void fragment() {
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 1.5);
	float t = min(fract(TIME / swipe_time) * 1.8, 1.0);
	float band = 1.0 - smoothstep(0.0, 0.35, abs(along - mix(TOP + 0.8, -0.8, t)));
	ALBEDO = mix(color, vec3(2.2, 2.0, 1.3), band);
	ALPHA = clamp(mix(alpha_middle, alpha_edge, edge) + band * 0.6, 0.0, 1.0);
}
