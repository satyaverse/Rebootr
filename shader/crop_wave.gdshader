shader_type canvas_item;

global uniform vec2 player_pos;

// Gelombang cacing (berjalan dari akar ke ujung)
uniform float wave_px = 3.0;        // lebar lekukan (pixel)
uniform float wave_freq = 8.0;      // jumlah lekukan sepanjang tanaman
uniform float wave_speed = 3.0;     // kecepatan gelombang
uniform float wave_phase_scale = 0.02;  // beda fase antar tanaman

// Dorongan player (sama seperti shader sebelumnya)
uniform float push_radius = 30.0;
uniform float push_strength = 30.0;
uniform vec2 foot_offset = vec2(0.0, 0.0);

varying float v_phase;

void vertex() {
	vec2 grass_pos = MODEL_MATRIX[3].xy + foot_offset;
	v_phase = (grass_pos.x + grass_pos.y) * wave_phase_scale;

	float height = 1.0 - UV.y;
	float dist = distance(grass_pos, player_pos);
	float push = 0.0;
	if (dist < push_radius) {
		float dir = sign(grass_pos.x - player_pos.x);
		push = dir * (1.0 - dist / push_radius) * push_strength;
	}
	VERTEX.x += push * height * height;
}

void fragment() {
	float height = 1.0 - UV.y;   // 0 di bawah (akar), 1 di atas
	float wave = sin(height * wave_freq - TIME * wave_speed + v_phase);
	// Akar diam, makin ke atas makin melenggok
	float shift = wave * wave_px * TEXTURE_PIXEL_SIZE.x * height;
	COLOR = texture(TEXTURE, vec2(UV.x + shift, UV.y));
}