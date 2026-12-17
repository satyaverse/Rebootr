shader_type canvas_item;

uniform float foot_y = 16.0;
uniform float phase = 0.0;
// Diisi oleh npc_walker. 0 = diam, 1 = bergerak. Jangan diubah manual.
uniform float moving : hint_range(0.0, 1.0) = 1.0;

// Warna badan slime. Putih = warna asli gambar. Alpha = transparansi badan.
uniform vec4 tint_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);

// --- Gerak slime ---
uniform float move_speed = 2.5;
// Seberapa gepeng/memanjang. 0.15 = 15%.
uniform float squash_amount : hint_range(0.0, 0.5) = 0.15;
// 1.0 = volume dijaga (gepeng = melebar). 0.0 = lebar tidak berubah.
uniform float volume_keep : hint_range(0.0, 1.0) = 1.0;
// Tinggi lompat (piksel). 0 = tidak melompat.
uniform float hop_height = 4.0;
// Goyang samping bagian atas badan. 0 = tidak goyang.
uniform float wobble_amount : hint_range(0.0, 0.3) = 0.05;
uniform float wobble_speed = 1.0;

uniform vec4 outline_color : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform float outline_width : hint_range(0.0, 50.0) = 8.0;
uniform float blur : hint_range(0.0, 6.0) = 0.0;

uniform vec4 shadow_color : source_color = vec4(0.0, 0.0, 0.0, 0.4);
// Titik tengah bayangan dari titik tengah node (piksel, Y positif = ke bawah).
uniform vec2 shadow_center = vec2(0.0, 14.0);
// Setengah lebar dan setengah tinggi elips (piksel).
uniform vec2 shadow_radius = vec2(10.0, 4.0);
uniform float shadow_softness : hint_range(0.01, 1.0) = 0.5;

varying vec4 mod_color;
varying vec2 local_pos;

void vertex() {
	mod_color = COLOR;    // modulate murni, belum dikali tekstur
	local_pos = VERTEX;   // disimpan SEBELUM gerak, supaya bayangan tidak ikut bergerak

	float t = TIME * move_speed + phase;
	float s = sin(t);   // positif = memanjang naik, negatif = gepeng

	// Tinggi bagian badan di atas kaki (dihitung sebelum diubah)
	float above = foot_y - VERTEX.y;

	// Squash and stretch dari titik kaki
	float y_scale = 1.0 + s * squash_amount * moving;
	float x_scale = mix(1.0, 1.0 / y_scale, volume_keep);
	VERTEX.y = foot_y + (VERTEX.y - foot_y) * y_scale;
	VERTEX.x *= x_scale;

	// Goyang jelly: makin ke atas makin bergoyang
	VERTEX.x += above * wobble_amount * moving * sin(t * 2.0 * wobble_speed);

	// Lompat kecil saat memanjang
	VERTEX.y -= max(s, 0.0) * hop_height * moving;
}

void fragment() {
	vec4 base = textureLod(TEXTURE, UV, blur);
	base *= tint_color;   // warna badan
	vec2 size = TEXTURE_PIXEL_SIZE * outline_width;

	float a = 0.0;
	for (int i = 0; i < 16; i++) {
		float ang = float(i) * TAU / 16.0;
		vec2 offset = vec2(cos(ang), sin(ang)) * size;
		a = max(a, textureLod(TEXTURE, UV + offset, blur).a);
	}

	// Sprite + outline
	float out_a = outline_color.a * a;
	float final_a = base.a + out_a * (1.0 - base.a);
	vec3 rgb = (base.rgb * base.a + outline_color.rgb * out_a * (1.0 - base.a)) / max(final_a, 0.0001);

	// Bayangan di belakang semuanya
	vec2 q = (local_pos - shadow_center) / shadow_radius;
	float sa = shadow_color.a * (1.0 - smoothstep(1.0 - shadow_softness, 1.0, length(q)));
	float total_a = final_a + sa * (1.0 - final_a);
	vec3 total_rgb = (rgb * final_a + shadow_color.rgb * sa * (1.0 - final_a)) / max(total_a, 0.0001);

	COLOR = vec4(total_rgb, total_a) * mod_color;
}