shader_type canvas_item;

global uniform vec2 player_pos;

uniform float push_radius = 20.0;
uniform float push_strength = 20.0;

uniform vec4 glow_color : source_color = vec4(0.5, 1.0, 0.3, 1.0);
uniform float glow_intensity = 0.4;
uniform float glow_speed = 2.0;
uniform float glow_pulse = 0.2;

// Selisih dari origin CropSprite ke kaki tanaman (pixel).
// Rumus: foot_offset.y = -(Position Y CropSprite). Position Y = 100 -> isi -100.
uniform vec2 foot_offset = vec2(0.0, 0.0);

// Goyang angin kiri-kanan (selalu aktif)
uniform float sway_strength = 2.0;
uniform float sway_speed = 2.0;
uniform float sway_phase_scale = 0.02;

void vertex() {
	vec2 grass_pos = MODEL_MATRIX[3].xy + foot_offset;
	float height = 1.0 - UV.y;

	float dist = distance(grass_pos, player_pos);
	float push = 0.0;
	if (dist < push_radius) {
		float dir = sign(grass_pos.x - player_pos.x);
		push = dir * (1.0 - dist / push_radius) * push_strength;
	}

	float phase = (grass_pos.x + grass_pos.y) * sway_phase_scale;
	float sway = sin(TIME * sway_speed + phase) * sway_strength;

	VERTEX.x += (push + sway) * height * height;
}

void fragment() {
	vec4 tex = texture(TEXTURE, UV);

	// Animasi glow
	float pulse = 1.0 + sin(TIME * glow_speed) * glow_pulse;

	// Campuran warna glow
	vec3 glow = glow_color.rgb * glow_intensity * pulse;

	COLOR = vec4(tex.rgb + glow * tex.a, tex.a) * COLOR;
}