shader_type canvas_item;

global uniform vec2 player_pos;

// Dorongan player
uniform float push_radius = 30.0;
uniform float push_strength = 30.0;
uniform vec2 foot_offset = vec2(0.0, 0.0);

// Sway angin (selalu aktif)
uniform float sway_strength = 2.0;
uniform float sway_speed = 2.0;
uniform float sway_phase_scale = 0.02;

// Fade atas permanen
// fade_start: titik tinggi mulai transparan (0 = dari akar, 1 = hanya paling ujung)
uniform float fade_start : hint_range(0.0, 1.0) = 0.5;
// fade_end: titik tinggi di mana alpha sudah mencapai top_alpha
uniform float fade_end : hint_range(0.0, 1.0) = 1.0;
// top_alpha: alpha paling atas (0 = hilang total, 1 = tidak ada efek)
uniform float top_alpha : hint_range(0.0, 1.0) = 0.25;

varying float v_phase;

void vertex() {
	vec2 grass_pos = MODEL_MATRIX[3].xy + foot_offset;
	v_phase = (grass_pos.x + grass_pos.y) * sway_phase_scale;
	float height = 1.0 - UV.y;   // 0 di akar, 1 di ujung atas

	// Dorongan player
	float dist = distance(grass_pos, player_pos);
	float push = 0.0;
	if (dist < push_radius) {
		float dir = sign(grass_pos.x - player_pos.x);
		push = dir * (1.0 - dist / push_radius) * push_strength;
	}

	// Sway angin
	float sway = sin(TIME * sway_speed + v_phase) * sway_strength;

	// height^2: akar diam, ujung atas paling jauh bergerak
	VERTEX.x += (push + sway) * height * height;
}

void fragment() {
	vec4 c = COLOR;
	float height = 1.0 - UV.y;

	// 0 di bawah fade_start, 1 di atas fade_end, halus di antaranya
	float f = smoothstep(fade_start, max(fade_end, fade_start + 0.001), height);
	c.a *= mix(1.0, top_alpha, f);
	COLOR = c;
}