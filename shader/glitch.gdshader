shader_type canvas_item;

uniform float glitch_speed = 10.0;
uniform float glitch_intensity = 0.01;
uniform float rgb_offset = 0.008;

float random(float x) {
    return fract(sin(x * 127.1) * 43758.5453);
}

void fragment() {
    vec2 uv = UV;

    float t = floor(TIME * glitch_speed);
    float row = floor(UV.y * 20.0);

    float noise = random(t + row);

    // Distorsi horizontal
    float glitch = step(0.75, noise);
    uv.x += (noise - 0.5) * glitch * glitch_intensity;

    // RGB separation
    float r = texture(TEXTURE, uv + vec2(rgb_offset, 0.0)).r;
    float g = texture(TEXTURE, uv).g;
    float b = texture(TEXTURE, uv - vec2(rgb_offset, 0.0)).b;
    float a = texture(TEXTURE, uv).a;

    COLOR = vec4(r, g, b, a) * COLOR;
}