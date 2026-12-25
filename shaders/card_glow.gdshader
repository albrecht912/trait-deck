shader_type canvas_item;
// Glowing outline just outside a card, with two bright streaks circling it. Drawn on a rect `margin` larger than the card.

uniform vec2 card = vec2(150.0, 210.0);
uniform float margin = 30.0;
uniform float corner = 12.0;
uniform vec4 glow : source_color = vec4(1.0, 0.72, 0.16, 1.0);
uniform vec4 streak : source_color = vec4(1.0, 0.98, 0.85, 1.0);
uniform float laps_per_second = 0.35;

void fragment() {
	vec2 p = UV * (card + 2.0 * margin) - card * 0.5 - margin;
	vec2 q = abs(p) - card * 0.5 + corner;
	float d = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - corner;  // distance outside the card's edge
	float around = atan(p.y * card.x / card.y, p.x) / TAU + 0.5;
	float run = pow(fract(2.0 * (around - TIME * laps_per_second)), 5.0);
	float line = smoothstep(-1.0, 0.5, d) * (1.0 - smoothstep(4.0, 6.0, d));
	float halo = smoothstep(-1.0, 0.5, d) * exp(-max(d, 0.0) / mix(7.0, 11.0, run)) * (1.0 - smoothstep(margin * 0.7, margin, d));
	COLOR = vec4(mix(glow.rgb, streak.rgb, run), clamp(line * (0.85 + 0.15 * run) + halo * mix(0.55, 1.0, run), 0.0, 1.0));
}
