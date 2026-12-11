shader_type canvas_item;

global uniform vec2 player_pos;

uniform float push_radius = 0.0;
uniform float push_strength = 0.0;

void vertex() {
    vec2 grass_pos = MODEL_MATRIX[3].xy; // posisi global node rumput
    float height = 1.0 - UV.y;

    float dist = distance(grass_pos, player_pos);
    float push = 0.0;
    if (dist < push_radius) {
        float dir = sign(grass_pos.x - player_pos.x);
        push = dir * (1.0 - dist / push_radius) * push_strength;
    }

    VERTEX.x += push * height * height;
}