shader_type canvas_item;

uniform float pulse_speed = 2.0;
uniform float pulse_intensity = 0.3;
uniform float min_brightness = 0.8;

uniform float scale_intensity = 0.05;

void fragment() {
    // Pulse animation
    float pulse = (sin(TIME * pulse_speed) + 1.0) / 2.0;

    // Scale pulse
    float scale = 1.0 + pulse * scale_intensity;

    vec2 uv = (UV - vec2(0.5)) / scale + vec2(0.5);

    // Texture
    vec4 tex = texture(TEXTURE, uv);

    // Brightness pulse
    float brightness = mix(
        min_brightness,
        min_brightness + pulse_intensity,
        pulse
    );

    COLOR = vec4(
        tex.rgb * brightness,
        tex.a
    ) * COLOR;
}