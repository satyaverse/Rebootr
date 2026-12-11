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

// Translucent: cahaya seolah menembus bagian atas daun
uniform vec4 light_color : source_color = vec4(1.0, 0.95, 0.6, 1.0);
uniform float translucency : hint_range(0.0, 1.0) = 0.4;   // kekuatan efek
uniform float light_start : hint_range(0.0, 1.0) = 0.2;    // mulai dari tinggi berapa
uniform float pulse_speed = 1.5;                           // kecepatan denyut cahaya
uniform float pulse_amount : hint_range(0.0, 1.0) = 0.15;  // seberapa kuat denyutnya
uniform float opacity : hint_range(0.0, 1.0) = 1.0;        // 1 = tidak tembus pandang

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
	vec4 c = COLOR;   // sudah berisi tekstur dikali modulate
	float height = 1.0 - UV.y;

	// Makin ke atas makin tembus cahaya, dengan denyut pelan
	float pulse = 1.0 + sin(TIME * pulse_speed + v_phase) * pulse_amount;
	float glow = translucency * smoothstep(light_start, 1.0, height) * pulse;

	// Bagian terang di gambar menyala lebih kuat (seperti daun tipis disinari dari belakang)
	float lum = dot(c.rgb, vec3(0.299, 0.587, 0.114));
	vec3 lit = c.rgb * light_color.rgb * 1.5 + light_color.rgb * 0.1 * lum;
	c.rgb = mix(c.rgb, lit, clamp(glow, 0.0, 1.0));

	c.a *= opacity;
	COLOR = c;
}