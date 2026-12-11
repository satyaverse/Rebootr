shader_type canvas_item;

uniform vec4 hologram_color : source_color = vec4(0.0, 0.85, 1.0, 1.0);

uniform float scanline_speed = 3.0;
uniform float scanline_density = 150.0;
uniform float flicker_speed = 12.0;
uniform float flicker_intensity = 0.12;
uniform float distortion = 0.008;

void fragment() {
    vec2 uv = UV;

    // Distorsi horizontal
    float noise = sin(UV.y * 80.0 + TIME * 8.0);
    uv.x += noise * distortion * sin(TIME * 3.0);

    // Scanline
    float scanline = sin(UV.y * scanline_density + TIME * scanline_speed);
    float lines = 0.85 + 0.15 * scanline;

    // Flicker
    float flicker = 1.0 - flicker_intensity *
        abs(sin(TIME * flicker_speed));

    // Texture asli
    vec4 tex = texture(TEXTURE, uv);

    // Warna hologram
    vec3 holo = tex.rgb * hologram_color.rgb;

    COLOR = vec4(
        holo * lines * flicker,
        tex.a * hologram_color.a * 0.85
    ) * COLOR;
}