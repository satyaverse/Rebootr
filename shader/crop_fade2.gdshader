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

// Fade atas permanen (tidak dipakai lagi, dibiarkan supaya nilai di material aman)
uniform float fade_start : hint_range(0.0, 1.0) = 0.5;
uniform float fade_end : hint_range(0.0, 1.0) = 1.0;
uniform float top_alpha : hint_range(0.0, 1.0) = 0.25;

// Pudar di tengah saja
// mid_center: tinggi titik paling pudar (0 = akar, 1 = ujung)
uniform float mid_center : hint_range(0.0, 1.0) = 0.5;
// mid_width: lebar area yang terpengaruh (setengah lebar, dari titik tengah)
uniform float mid_width : hint_range(0.01, 1.0) = 0.25;
// mid_alpha: alpha di titik paling pudar (0 = hilang total, 1 = tidak ada efek)
uniform float mid_alpha : hint_range(0.0, 1.0) = 0.25;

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

	// 1 tepat di mid_center, turun halus ke 0 di jarak mid_width
	float d = abs(height - mid_center) / mid_width;
	float f = 1.0 - smoothstep(0.0, 1.0, d);

	c.a *= mix(1.0, mid_alpha, f);
	COLOR = c;
}