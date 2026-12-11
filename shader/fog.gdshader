shader_type canvas_item;

uniform sampler2D noise_a : repeat_enable, filter_linear;
uniform sampler2D noise_b : repeat_enable, filter_linear;

uniform vec4 fog_color : source_color = vec4(0.85, 0.87, 0.9, 1.0);
uniform float density : hint_range(0.0, 1.0) = 0.5;
uniform float threshold : hint_range(0.0, 1.0) = 0.35;
uniform float softness : hint_range(0.01, 1.0) = 0.4;

uniform float scale_a = 1.0;
uniform float scale_b = 1.7;
uniform vec2 speed_a = vec2(0.010, 0.004);
uniform vec2 speed_b = vec2(-0.006, 0.008);

uniform float wave_strength = 0.02;
uniform float wave_speed = 0.3;

// Ukuran satu ulangan noise di dunia (piksel). Makin besar = gumpalan makin besar.
uniform float tile_size = 1024.0;

// Diisi oleh fog.gd
uniform vec2 cam_pos = vec2(0.0);
uniform float cam_zoom = 1.0;
uniform vec2 view_size = vec2(640.0, 360.0);

void fragment() {
	// posisi piksel ini di koordinat dunia
	vec2 world = cam_pos + (UV - 0.5) * view_size / cam_zoom;
	vec2 uv = world / tile_size;

	vec2 warp = vec2(
		sin(uv.y * 6.0 + TIME * wave_speed),
		cos(uv.x * 6.0 + TIME * wave_speed * 0.8)
	) * wave_strength;

	float a = texture(noise_a, uv * scale_a + TIME * speed_a + warp).r;
	float b = texture(noise_b, uv * scale_b + TIME * speed_b - warp).r;

	float n = (a + b) * 0.5;
	float fog = smoothstep(threshold, threshold + softness, n);
	COLOR = vec4(fog_color.rgb, fog * density * fog_color.a);
}